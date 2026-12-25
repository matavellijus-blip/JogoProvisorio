"""Assenta o pescoço do Sebastião de túnica dentro da gola: a nuca sobrava para trás e deixava ver o vazio dentro da roupa.
O pescoço vira um tubo que desce por dentro do pano, e a parte de baixo dele acompanha o tronco, e não a cabeça.
Rodar uma vez depois de vestir_sebastiao.py: python ferramentas/assentar_pescoco.py CAMINHO.glb"""
import sys

import numpy as np

from afinar_coxas import coluna, gravar, ler

MARCA = "pescoco_assentado"
ALTO = 0.872
ESTICAR = 2.3
MEIO_Z = -0.006


def suave(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def juntar(j, binario, dados, tipo, componente, alvo, limites=False):
    """Põe uma coluna nova no fim do binário e devolve o número dela."""
    binario += b"\0" * (-len(binario) % 4)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(binario), "byteLength": dados.nbytes, "target": alvo})
    binario += dados.tobytes()
    j["buffers"][0]["byteLength"] = len(binario)
    nova = {"bufferView": len(j["bufferViews"]) - 1, "componentType": componente, "count": len(dados), "type": tipo}
    if limites:
        nova["min"], nova["max"] = dados.min(axis=0).tolist(), dados.max(axis=0).tolist()
    j["accessors"].append(nova)
    return len(j["accessors"]) - 1


def forro(j, binario, rosto, uv, material, juntas):
    """Um pescoço liso por dentro do outro, que tapa os rasgos da beirada e desce até o peito."""
    voltas, aneis = 40, 10
    angulo = np.linspace(0, 2 * np.pi, voltas, endpoint=False)
    pontos, normais = [], []
    # Logo por dentro da pele, à mesma distância em todas as direções.
    pele = rosto[rosto[:, 1] < 0.875]
    direcao = np.arctan2(pele[:, 2] - MEIO_Z, pele[:, 0])
    raio = np.hypot(pele[:, 0], pele[:, 2] - MEIO_Z)
    for alto in np.linspace(0.745, 0.862, aneis):
        perto = abs(pele[:, 1] - max(alto, 0.815)) < 0.012
        fora = []
        for a in angulo:
            dali = perto & (abs(np.angle(np.exp(1j * (direcao - a)))) < 0.22)
            fora.append(np.percentile(raio[dali], 15) if dali.sum() > 3 else np.nan)
        fora = np.array(fora)
        fora = np.where(np.isnan(fora), np.nanmedian(fora), fora)
        fora = np.minimum((fora + np.roll(fora, 1) + np.roll(fora, -1)) / 3 - 0.0025, 0.043)
        pontos += [[r * np.cos(a), alto, MEIO_Z + r * np.sin(a)] for a, r in zip(angulo, fora)]
        normais += [[np.cos(a), 0, np.sin(a)] for a in angulo]
    pontos, normais = np.array(pontos, "<f4"), np.array(normais, "<f4")
    faces = []
    for anel in range(aneis - 1):
        for i in range(voltas):
            a, b = anel * voltas + i, anel * voltas + (i + 1) % voltas
            faces += [a, a + voltas, b, b, a + voltas, b + voltas]
    # A cor da pele sai de um ponto só, no lado do pescoço.
    modelo = np.argmin(((rosto - [0.02, 0.85, 0.035]) ** 2).sum(axis=1))
    cor = np.repeat(uv[modelo][None].astype("<f4"), len(pontos), axis=0)
    cabeca = suave((pontos[:, 1] - 0.795) / 0.07)
    osso = np.zeros((len(pontos), 4), "u1")
    osso[:, 0], osso[:, 1] = juntas.index("Cabeca"), juntas.index("Quadril")
    peso = np.zeros((len(pontos), 4), "<f4")
    peso[:, 0], peso[:, 1] = cabeca, 1 - cabeca
    corpo = next(m for m in j["meshes"] if m["name"] == "Corpo")
    corpo["primitives"].append({"material": material, "indices": juntar(j, binario, np.array(faces, "<u4"), "SCALAR", 5125, 34963), "attributes": {
        "POSITION": juntar(j, binario, pontos, "VEC3", 5126, 34962, True), "NORMAL": juntar(j, binario, normais, "VEC3", 5126, 34962),
        "TEXCOORD_0": juntar(j, binario, cor, "VEC2", 5126, 34962), "JOINTS_0": juntar(j, binario, osso, "VEC4", 5121, 34962),
        "WEIGHTS_0": juntar(j, binario, peso, "VEC4", 5126, 34962)}})


def assentar(caminho):
    j, binario = ler(caminho)
    if j["asset"].get("extras", {}).get(MARCA):
        return "já estava"
    p = next(m for m in j["meshes"] if m["name"] == "Rosto")["primitives"][0]
    v = coluna(j, binario, p["attributes"]["POSITION"])
    n = coluna(j, binario, p["attributes"]["NORMAL"])
    antes = v.astype(float).copy()
    y = antes[:, 1]
    # Só o pescoço: o queixo fica à frente dele, na mesma altura.
    baixo = (y < ALTO) & (antes[:, 2] > -0.07)
    faixas = np.arange(0.812, ALTO + 0.004, 0.004)
    limites = []
    for alto in faixas:
        perto = antes[baixo & (abs(y - alto) < 0.005)]
        limites.append([perto[:, 2].min(), perto[:, 2].max(), abs(perto[:, 0]).max()])
    limites = np.array(limites)
    frente, nuca, lado = (np.interp(y, faixas, limites[:, i]) for i in range(3))
    quanto = suave((ALTO - y) / 0.03)
    desce = np.clip((ALTO - y) / 0.05, 0, 1)
    meio, fundo = (frente + nuca) / 2, (nuca - frente) / 2
    z = MEIO_Z + (antes[:, 2] - meio) / fundo * (0.05 - 0.014 * desce)
    x = antes[:, 0] / lado * 0.043
    novo = antes.copy()
    novo[:, 2] += (z - antes[:, 2]) * quanto
    novo[:, 0] += (x - antes[:, 0]) * quanto
    novo[:, 1] = np.where(y < 0.86, 0.86 - (0.86 - y) * (1 + (ESTICAR - 1) * suave((0.86 - y) / 0.02)), y)
    v[baixo] = novo[baixo]
    # A luz do que mudou de lugar, com os pontos repetidos da costura juntos.
    f = coluna(j, binario, p["indices"]).reshape(-1, 3).astype(int)
    _, igual = np.unique(antes.round(5), axis=0, return_inverse=True)
    igual = igual.ravel()
    q = v.astype(float)
    face = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
    soma = np.zeros((igual.max() + 1, 3))
    for canto in range(3):
        np.add.at(soma, igual[f[:, canto]], face)
    nova = soma[igual]
    nova /= np.linalg.norm(nova, axis=1, keepdims=True) + 1e-12
    mistura = n + (nova - n) * quanto[:, None]
    n[baixo] = (mistura / np.linalg.norm(mistura, axis=1, keepdims=True))[baixo]
    juntas = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]]
    osso = coluna(j, binario, p["attributes"]["JOINTS_0"])
    peso = coluna(j, binario, p["attributes"]["WEIGHTS_0"])
    cheio = 1.0 if peso.dtype.kind == "f" else np.iinfo(peso.dtype).max
    cabeca = suave((v[:, 1] - 0.795) / 0.07)
    osso[baixo] = [juntas.index("Cabeca"), juntas.index("Quadril"), 0, 0]
    dela = np.zeros((len(v), 4))
    dela[:, 0] = np.round(cabeca * cheio) if cheio > 1 else cabeca
    dela[:, 1] = cheio - dela[:, 0]
    peso[baixo] = dela[baixo].astype(peso.dtype)
    v, uv = v.copy(), coluna(j, binario, p["attributes"]["TEXCOORD_0"]).copy()
    # Sem vistas abertas, o binário pode crescer.
    n = osso = peso = None
    a = j["accessors"][p["attributes"]["POSITION"]]
    a["min"], a["max"] = v.min(axis=0).tolist(), v.max(axis=0).tolist()
    forro(j, binario, v, uv, p["material"], juntas)
    j["asset"].setdefault("extras", {})[MARCA] = True
    gravar(caminho, j, binario)
    return "%d pontos" % baixo.sum()


if __name__ == "__main__":
    for caminho in sys.argv[1:]:
        print(caminho, assentar(caminho))
