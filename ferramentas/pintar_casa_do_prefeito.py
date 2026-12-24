"""Pinta as paredes e monta os pisos de mármore da casa de Cromácio (cena S2B): arte/texturas/afresco_da_sala.png,
afresco_da_galeria.png, afresco_do_peristilo.png, piso_de_marmore_*.jpg e placas_de_marmore_*.jpg.

O piso segue o "opus sectile", placas de mármores coloridos cortadas em desenho, como nas salas principais das casas
ricas de Óstia (https://ostia-antica.org/dict/topics/houses/houses-intro.htm). Os desenhos daqui são criação, não cópia.
O veio das placas vem de marble_01 (Poly Haven, CC0), tingido.
Uso: python ferramentas/pintar_casa_do_prefeito.py (precisa de pillow e numpy)."""
import math
import os

import numpy as np
from PIL import Image

import pintar_casa_romana as pintor
from pintar_casa_romana import CREME, OCRE, SAIDA, VERDE, VERMELHO, VINHO, Parede

OURO, AZUL_NOITE, PETROLEO, PRETO = (206, 158, 72), (34, 46, 62), (36, 66, 70), (30, 25, 26)
CINABRIO = (150, 34, 22)
# Mármores que Roma trazia de longe: branco, amarelo da Numídia, verde da Tessália, roxo do Egito e cinza.
PEDRAS = {"branco": ((214, 206, 192), 1.0), "amarelo": ((206, 152, 82), 1.2), "verde": ((60, 88, 68), 1.6), "roxo": ((98, 40, 44), 0.8), "cinza": ((98, 98, 104), 1.4)}


def candelabro(p, x, y0, y1, cor=OURO):
    """Haste pintada com folhas e discos, que separa os painéis."""
    p.linha([(x, y0), (x, y1)], 0.012, cor)
    p.mancha(x, y0 + 0.02, 0.045, 0.022, 0, cor)
    n = int((y1 - y0) / 0.2)
    for i in range(1, n):
        y = y0 + (y1 - y0) * i / n
        if i % 3 == 0:
            p.mancha(x, y, 0.036, 0.013, 0, cor)
            p.mancha(x, y + 0.026, 0.02, 0.017, 0, CREME)
        else:
            for l in (-1, 1):
                p.mancha(x + l * 0.026, y, 0.034, 0.0095, l * 0.7 if l > 0 else math.pi - 0.7, cor)


def ramo_em_voltas(p, x0, x1, y, cor=OURO, folha=VERDE):
    n = max(round((x1 - x0) / 0.24), 1)
    passo = (x1 - x0) / n
    for i in range(n):
        c, s = x0 + passo * (i + 0.5), 1 if i % 2 else -1
        espiral = [(c + (0.012 + 0.0115 * k) * math.cos(k * 0.62 * s + 1), y + (0.008 + 0.0052 * k) * math.sin(k * 0.62 * s + 1)) for k in range(9)]
        p.linha(espiral, 0.0085, cor)
        p.linha([(c - passo / 2, y - 0.03 * s), (c, y + 0.046 * s), (c + passo / 2, y + 0.03 * s)], 0.008, cor)
        for d in (-0.3, 0.3):
            p.mancha(c + d * passo, y + 0.036 * s, 0.022, 0.0085, d * 3 * s, folha)


def painel(p, x0, x1, y0, y1, cor, meio):
    p.faixa(x0, x1, y0, y1, cor)
    p.moldura(x0 + 0.03, x1 - 0.03, y0 + 0.03, y1 - 0.03, 0.014, OURO)
    p.moldura(x0 + 0.1, x1 - 0.1, y0 + 0.1, y1 - 0.1, 0.005, CREME)
    n = int((x1 - x0 - 0.26) / 0.06)
    for i in range(n + 1):
        x = x0 + 0.13 + (x1 - x0 - 0.26) * i / n
        for y, s in ((y0 + 0.1, 1), (y1 - 0.1, -1)):
            p.mancha(x, y + 0.018 * s, 0.007, 0.012, 0, OURO, 200)
    meio((x0 + x1) / 2, (y0 + y1) / 2)


def alta(nome, largura, altura, fundo, paineis, barra, friso):
    """Parede de sala nobre: barra de placas pintadas, painéis grandes e friso de ramos."""
    p = Parede(largura, altura, 400)
    p.faixa(0, largura, 0.98, altura, fundo)
    n = len(paineis)
    cada = largura / n
    for i, (cor, meio) in enumerate(paineis):
        painel(p, i * cada + 0.17, (i + 1) * cada - 0.17, 1.12, friso - 0.12, cor, lambda x, y, meio=meio: meio(p, x, y))
    for i in range(n + 1):
        candelabro(p, i * cada, 1.02, friso - 0.02)
    p.faixa(0, largura, friso, friso + 0.05, OURO)
    p.faixa(0, largura, friso + 0.05, friso + 0.31, barra)
    ramo_em_voltas(p, 0, largura, friso + 0.18)
    p.faixa(0, largura, friso + 0.31, friso + 0.35, OURO)
    p.linha([(0, friso + 0.41), (largura, friso + 0.41)], 0.012, CREME)
    p.gravar(nome)
    # Casa de rico: a tinta cobre bem, sem o branco do reboco aparecendo entre as cerdas.
    caminho = os.path.join(SAIDA, nome + ".png")
    folha = np.asarray(Image.open(caminho)).astype(np.float32)
    folha[..., 3] = np.clip(folha[..., 3] * 1.5, 0, 255)
    Image.fromarray(folha.astype(np.uint8)).save(caminho)


def afrescos():
    passaro = lambda p, x, y: (p.passaro(x, y + 0.1, 1.5), p.guirlanda(x - 0.36, x + 0.36, y + 0.78, 0.15, (120, 140, 92)))
    vaso = lambda p, x, y: (p.taca(x, y, 1.9), p.guirlanda(x - 0.36, x + 0.36, y + 0.78, 0.15, (120, 140, 92)))
    alta("afresco_da_galeria", 4.7, 4.3, PRETO, [(CINABRIO, passaro), (CINABRIO, vaso)], VINHO, 3.62)
    alta("afresco_da_sala", 4.4, 4.3, (24, 38, 42), [(PETROLEO, passaro), ((146, 100, 42), vaso)], AZUL_NOITE, 3.62)
    alta("afresco_do_peristilo", 4.92, 3.7, (206, 184, 146), [(CINABRIO, vaso), ((186, 130, 54), passaro)], VINHO, 3.12)


# ---------------------------------------------------------------- mármores

def pedra_de(cor, contraste, lado, semente):
    """Um pedaço do veio de marble_01, girado e tingido."""
    veio = Image.open(os.path.join(SAIDA, "marble_01_cor.jpg")).convert("L")
    r = np.random.default_rng(semente)
    veio = veio.rotate(int(r.integers(0, 4)) * 90).resize((lado, lado), Image.LANCZOS)
    v = np.asarray(veio).astype(np.float32)
    v = np.roll(v, tuple(r.integers(0, lado, 2)), (0, 1))
    v = (v - v.mean()) / max(v.std(), 1)
    nuvem = np.asarray(Image.fromarray((r.random((20, 20)) * 255).astype(np.uint8)).resize((lado, lado), Image.BICUBIC)).astype(np.float32) / 255 - 0.5
    claro = 1 + 0.13 * contraste * np.clip(v, -2.5, 2.5) + 0.3 * nuvem
    base = np.array(cor, np.float32) * claro[..., None]
    if contraste > 1.3:
        # Lascas claras, como no verde da Tessália.
        lasca = np.clip((v - 1.0) * 1.2, 0, 1)[..., None]
        base = base * (1 - 0.5 * lasca) + np.array([206, 210, 196]) * 0.5 * lasca
    return base


def assentar(nome, dono, junta, lado, metros):
    """dono: qual pedra em cada ponto. junta: distância à emenda, em metros. Cada peça ganha um tom próprio."""
    pedras, peca = dono
    cor = np.zeros((lado, lado, 3), np.float32)
    r = np.random.default_rng(3)
    nomes = list(PEDRAS)
    for i, n in enumerate(nomes):
        a, b = pedra_de(*PEDRAS[n], lado, i), pedra_de(*PEDRAS[n], lado, i + 20)
        qual = (r.random(peca.max() + 1) < 0.5)[peca]
        cor = np.where((pedras == i)[..., None], np.where(qual[..., None], a, b), cor)
    cor *= r.uniform(0.86, 1.1, peca.max() + 1)[peca][..., None]
    fenda = np.clip(junta / 0.0022, 0, 1)
    cor = cor * fenda[..., None] + np.array([74, 62, 48]) * (1 - fenda[..., None])
    ax, ay = (r.uniform(-1, 1, peca.max() + 1)[peca] for _ in range(2))
    alto = np.clip(junta / 0.005, 0, 1) ** 0.5
    nx = (np.roll(alto, 1, 1) - np.roll(alto, -1, 1)) * 1.1 + ax * 0.018
    ny = (np.roll(alto, -1, 0) - np.roll(alto, 1, 0)) * 1.1 + ay * 0.018
    normal = np.dstack([nx, ny, np.ones_like(nx)])
    normal = normal / np.linalg.norm(normal, axis=2, keepdims=True) * 0.5 + 0.5
    gasto = np.asarray(Image.fromarray((r.random((48, 48)) * 255).astype(np.uint8)).resize((lado, lado), Image.BICUBIC)).astype(np.float32) / 255
    arm = np.dstack([0.6 + 0.4 * fenda, 0.14 + 0.2 * gasto + 0.6 * (1 - fenda), np.zeros_like(fenda)])
    for sufixo, dados in (("cor", cor), ("relevo", normal * 255), ("arm", arm * 255)):
        Image.fromarray(np.clip(dados, 0, 255).astype(np.uint8)).save(os.path.join(SAIDA, f"{nome}_{sufixo}.jpg"), quality=92)
    print("PINTADO", nome)


def piso():
    """Quadros de 1,1 m: um losango dentro do quadrado, com um disco no meio, trocando as pedras de um para o outro."""
    lado, metros = 2048, 2.2
    y, x = np.mgrid[0:lado, 0:lado] / lado * metros
    m = metros / 2
    i, j = (x // m).astype(int), (y // m).astype(int)
    u, v = x % m - m / 2, y % m - m / 2
    troca = (i + j) % 2
    a, b = np.abs(u), np.abs(v)
    borda = m / 2 - np.maximum(a, b)
    faixa = 0.085
    dentro = m / 2 - faixa
    los = (dentro - (a + b)) / math.sqrt(2)
    raio = np.hypot(u, v)
    disco = 0.17 - raio
    anel = 0.215 - raio
    canto = (u > 0) * 1 + (v > 0) * 2
    regiao = np.select([borda < faixa, disco > 0, anel > 0, los > 0], [0, 1, 2, 3], 4)
    nomes = list(PEDRAS)
    escolha = np.array([[nomes.index(n) for n in l] for l in (("branco", "roxo", "branco", "amarelo", "verde"), ("branco", "verde", "branco", "cinza", "roxo"))])
    pedras = escolha[troca, regiao]
    junta = np.minimum.reduce([np.abs(borda - faixa), np.abs(disco), np.abs(anel), np.where((raio > 0.215) & (borda > faixa), np.abs(los), 9), borda])
    # A faixa branca é feita de réguas, com emenda em esquadria.
    na_faixa = borda < faixa
    junta = np.where(na_faixa, np.minimum(junta, np.abs(a - b) / 1.414), junta)
    lado_da_faixa = np.where(a > b, (u > 0) * 1, 2 + (v > 0) * 1)
    peca = (i * 2 + j) * 16 + np.where(na_faixa, lado_da_faixa, np.where(regiao == 4, 4 + canto, 8 + regiao))
    assentar("piso_de_marmore", (pedras, peca), junta, lado, metros)


def placas():
    """Revestimento da barra das paredes: placas altas de pedra escura entre réguas claras. 2,4 m por 0,9 m, em 2048 por 768."""
    lado, metros = 2048, 2.4
    y, x = np.mgrid[0:lado, 0:lado] / lado * metros
    m = 0.8
    i = (x // m).astype(int)
    u = np.abs(x % m - m / 2)
    regua = 0.075
    # Só os 0,8 m de baixo são usados; o desenho se repete para cima.
    h = 0.8
    v = y % h
    j = (y // h).astype(int)
    dentro_v = np.minimum(v, h - v)
    borda = np.minimum(m / 2 - u, dentro_v)
    miolo = borda - regua - 0.05
    regiao = np.select([borda < regua, miolo < 0], [0, 1], 2)
    nomes = list(PEDRAS)
    ordem = np.array([nomes.index(n) for n in ("verde", "roxo", "amarelo")])
    pedras = np.select([regiao == 0, regiao == 1], [nomes.index("branco"), nomes.index("amarelo")], ordem[(i + j) % 3])
    pedras = np.where((regiao == 1) & (ordem[(i + j) % 3] == nomes.index("amarelo")), nomes.index("roxo"), pedras)
    junta = np.minimum.reduce([np.abs(borda - regua), np.abs(miolo), m / 2 - u, dentro_v])
    peca = (i * 4 + j) * 4 + regiao
    assentar("placas_de_marmore", (pedras, peca), junta, lado, metros)


if __name__ == "__main__":
    pintor.sorte.seed(21)
    afrescos()
    piso()
    placas()
