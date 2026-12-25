"""Recebe as vozes baixadas do Artlist, do ElevenLabs ou de um microfone e as põe no jogo.

Uso: python ferramentas/receber_vozes.py PASTA_COM_OS_AUDIOS

Cada arquivo precisa ter no nome o código da lista (audio/vozes/lista.json), como "SEB-01.mp3" ou "seb_01 final.wav".
Um arquivo com várias falas seguidas da mesma voz leva o primeiro e o último código: "SEB-01 a SEB-10.mp3". O programa
o divide nas pausas, comparando a duração de cada pedaço com o tamanho do texto. Convém ouvir as falas divididas.
O programa corta o silêncio das pontas, deixa todas as vozes no mesmo volume e grava em audio/vozes/<cena>/<fala>.ogg.
Com duas gravações do mesmo código, vale a mais nova. No fim, diz o que ainda falta. Precisa de numpy e do ffmpeg.
"""
import json
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parent.parent / "audio" / "vozes"
TAXA = 48000
TIPOS = {".mp3", ".wav", ".ogg", ".m4a", ".flac", ".aac", ".mp4"}
VOLUME = -20.0  # dBFS médio de quem fala; "volume" na lista soma ou tira (gritos e sussurros)
PICO = -1.5
SILENCIO = -42.0  # abaixo do pico: é silêncio
SOBRA = 0.06  # segundos guardados antes e depois da voz


def ler(caminho):
    cru = subprocess.run(["ffmpeg", "-v", "error", "-i", str(caminho), "-ac", "1", "-ar", str(TAXA), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(cru, np.float32).copy()


def preparar(som, volume):
    quadro = TAXA // 100
    if len(som) < quadro * 5 or np.abs(som).max() < 1e-4:
        raise ValueError("áudio vazio")
    forca = np.sqrt(np.mean(som[: len(som) // quadro * quadro].reshape(-1, quadro) ** 2, axis=1)) + 1e-9
    com_voz = np.flatnonzero(forca > forca.max() * 10 ** (SILENCIO / 20))
    sobra = int(SOBRA * TAXA)
    inicio = max(com_voz[0] * quadro - sobra, 0)
    fim = min((com_voz[-1] + 1) * quadro + sobra, len(som))
    ativos = forca[forca > forca.max() * 0.1]
    ganho = 10 ** ((VOLUME + volume) / 20) / np.sqrt(np.mean(ativos ** 2))
    som = som[inicio:fim] * ganho
    teto = 10 ** (PICO / 20)
    # Só os picos passam por um limite macio; o resto fica intacto.
    joelho = teto * 0.7
    alto = np.abs(som) > joelho
    som[alto] = np.sign(som[alto]) * (joelho + (teto - joelho) * np.tanh((np.abs(som[alto]) - joelho) / (teto - joelho)))
    borda = int(0.008 * TAXA)
    som[:borda] *= np.linspace(0, 1, borda)
    som[-borda:] *= np.linspace(1, 0, borda)
    return som.astype(np.float32)


def dividir(som, letras):
    """Corta uma gravação com várias falas. Escolhe as pausas mais longas que dão a cada texto uma duração plausível."""
    quadro = TAXA // 100
    forca = np.sqrt(np.mean(som[: len(som) // quadro * quadro].reshape(-1, quadro) ** 2, axis=1))
    voz = np.flatnonzero(forca > forca.max() * 10 ** (SILENCIO / 20))
    if not len(voz):
        raise ValueError("áudio vazio")
    saltos = np.flatnonzero(np.diff(voz) > 15)
    if len(saltos) < len(letras) - 1:
        raise ValueError("só %d pausas para %d falas" % (len(saltos), len(letras)))
    # Cada trecho começa em inicios[i] e termina em fins[i]; uma fala junta um ou mais trechos vizinhos.
    inicios = np.concatenate([[voz[0]], voz[saltos + 1]])
    fins = np.concatenate([voz[saltos], [voz[-1]]]) + 1
    pausas = np.concatenate([(inicios[1:] - fins[:-1]) / 100, [0.0]])
    esperado = np.array(letras, float) + 5
    esperado *= sum(fins - inicios) / 100 / esperado.sum()
    n, m = len(letras), len(inicios)
    custo = np.full((n + 1, m + 1), np.inf)
    veio = np.zeros((n + 1, m + 1), int)
    custo[0, 0] = 0.0
    for fala in range(1, n + 1):
        for fim in range(fala, m + 1):
            comecos = np.arange(fala - 1, fim)
            duracao = (fins[fim - 1] - inicios[comecos]) / 100
            contas = custo[fala - 1, comecos] + 4 * np.log(duracao / esperado[fala - 1]) ** 2 - 2 * min(pausas[fim - 1], 1.5)
            melhor = int(np.argmin(contas))
            custo[fala, fim], veio[fala, fim] = contas[melhor], comecos[melhor]
    cortes, fim = [], m
    for fala in range(n, 0, -1):
        comeco = veio[fala, fim]
        cortes.append((inicios[comeco], fins[fim - 1]))
        fim = comeco
    folga = 7
    return [som[max(a - folga, 0) * quadro : (b + folga) * quadro].copy() for a, b in reversed(cortes)]


def gravar(som, destino):
    destino.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(TAXA), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", str(destino)], input=som.tobytes(), check=True)


def abrir(arquivo, falas):
    """O som de cada fala do arquivo."""
    som = ler(arquivo)
    return [som] if len(falas) == 1 else dividir(som, [len(fala["dizer"]) for fala in falas])


def receber(fala, arquivo, som):
    """Devolve o que foi feito e o que conferir."""
    try:
        som = preparar(som, fala.get("volume", 0))
        gravar(som, RAIZ / (fala["chave"] + ".ogg"))
    except (ValueError, subprocess.CalledProcessError) as erro:
        return "", "%s: %s" % (arquivo.name, erro)
    segundos = len(som) / TAXA
    letras = len(fala["dizer"])
    # Uma voz normal diz de 8 a 25 letras por segundo. Fora disso, talvez seja o texto errado.
    problema = ""
    if letras > 25 and not 7 < letras / segundos < 26:
        problema = "%s: %.1f s para %d letras. Conferir se é o texto certo." % (arquivo.name, segundos, letras)
    return "%s -> %s (%.1f s)" % (fala["codigo"], fala["chave"], segundos), problema


def main(pasta):
    falas = {fala["codigo"]: fala for fala in json.loads((RAIZ / "lista.json").read_text(encoding="utf-8"))["falas"]}
    escolhidos = {}
    problemas = []
    arquivos = [a for a in Path(pasta).rglob("*") if a.suffix.lower() in TIPOS]
    codigos = list(falas)
    for arquivo in sorted(arquivos, key=lambda a: a.stat().st_mtime):
        achados = ["%s-%s" % (voz.upper(), numero) for voz, numero in
                   re.findall(r"(?<![A-Za-z])([A-Za-z]{3})[-_ ]?(\d{2})(?!\d)", arquivo.stem)]
        achados = [codigo for codigo in achados if codigo in falas]
        if not achados:
            problemas.append("%s: o nome não tem um código da lista" % arquivo.name)
            continue
        voz = achados[0][:3]
        bloco = [c for c in codigos if c[:3] == voz and achados[0] <= c <= achados[-1]]
        if achados[-1][:3] != voz or not bloco:
            problemas.append("%s: os dois códigos precisam ser da mesma voz, em ordem" % arquivo.name)
            continue
        try:
            for codigo, som in zip(bloco, abrir(arquivo, [falas[c] for c in bloco])):
                escolhidos[codigo] = (arquivo, som)
        except (ValueError, subprocess.CalledProcessError) as erro:
            problemas.append("%s: %s" % (arquivo.name, erro))
    with ThreadPoolExecutor() as grupo:
        for linha, problema in grupo.map(lambda par: receber(falas[par[0]], *par[1]), sorted(escolhidos.items())):
            if linha:
                print(linha)
            if problema:
                problemas.append(problema)
    faltam = [f["codigo"] for f in falas.values() if not (RAIZ / (f["chave"] + ".ogg")).exists()]
    print("\nProntas: %d de %d" % (len(falas) - len(faltam), len(falas)))
    if faltam:
        print("Faltam: " + ", ".join(faltam))
    if problemas:
        print("\nConferir:\n" + "\n".join(problemas))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
