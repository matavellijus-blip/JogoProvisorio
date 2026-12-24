"""Modela as peças soltas que se repetem nas ruas, telhados e salas da fase de São Sebastião, do esconderijo até Lucina.
Quem as põe no lugar é scripts/roma_em_blocos.gd. As medidas estão em metros e nas coordenadas do Godot.

Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_pecas_de_roma.py [nome ...]"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

import construir_casa as base
import construir_casa_do_prefeito as prefeito
import construir_mercado as mercado
from construir_casa import Grupo, caixa, gravar, plano, ponto, superficie, torneado, tubo
from construir_quartel import cumeeira, girar, telhado, viga

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "roma")

base.MATERIAIS.update({
    "janela_acesa": (None, 0.8, (1.0, 0.62, 0.28), 0.0),
    "ferro_batido": (None, 0.6, (0.12, 0.11, 0.105), 0.7),
    "capim": (None, 0.9, (0.5, 0.42, 0.22), 0.0),
    "linho_cru": ("rough_linen", 0.4, (0.8, 0.75, 0.64), None),
    "erva_seca": (None, 0.9, (0.3, 0.33, 0.17), 0.0),
    "pedra_da_cloaca": ("rock_boulder_dry", 1.3, (0.36, 0.35, 0.33), None),
    "limo": (None, 0.35, (0.1, 0.14, 0.05), 0.0),
    "tufo": ("clay_plaster", 1.5, (0.5, 0.38, 0.27), None),
    "argamassa": ("white_stucco", 0.6, (0.6, 0.54, 0.45), None),
    "telha_de_tumulo": ("clay_plaster", 0.7, (0.62, 0.36, 0.24), None),
    "afresco_do_portico": ("white_stucco", 3.4, (0.8, 0.74, 0.63), None),
    "purpura": ("rough_linen", 0.5, (0.27, 0.045, 0.12), None),
    "marmore_verde": ("marble_01", 1.6, (0.24, 0.36, 0.28), None),
    "ceu_na_janela": (None, 0.9, (0.85, 0.92, 1.0), 0.0),
    "brasa": (None, 0.9, (1.0, 0.32, 0.08), 0.0),
    "estopa": ("hessian_230", 0.2, (0.16, 0.11, 0.08), None),
})

sorte = random.Random(9)
# As janelas e os arcos do mercado são feitos no plano da fachada; aqui ela fica em z = 0.
mercado.FACHADA = 0.0


def coluna():
    """Coríntia, com 3,6 m; as maiores são esta, aumentada."""
    g = Grupo("coluna")
    prefeito._coluna(0, 0, 3.6)
    return g


def _janela(nome, jeito, acesa=False):
    g = Grupo(nome)
    mercado._janela(0, 0, jeito, "reboco_claro")
    if acesa:
        plano([(-0.36, 0.02, -0.27), (0.36, 0.02, -0.27), (0.36, 1.13, -0.27), (-0.36, 1.13, -0.27)], "janela_acesa")
        for i in range(1, 4):
            x = -0.36 + 0.18 * i
            caixa(x - 0.012, x + 0.012, 0, 1.15, -0.2, -0.175, "viga", 0.003, "y")
        for i in range(1, 5):
            y = 0.23 * i
            caixa(-0.36, 0.36, y - 0.012, y + 0.012, -0.178, -0.155, "viga", 0.003, "x")
    # Os lados do vão, na grossura da parede.
    for s in (-1, 1):
        plano([(s * 0.38, 0, 0), (s * 0.38, 0, -0.3), (s * 0.38, 1.15, -0.3), (s * 0.38, 1.15, 0)][::s], "reboco_de_dentro")
    plano([(-0.38, 1.15, -0.3), (0.38, 1.15, -0.3), (0.38, 1.15, 0), (-0.38, 1.15, 0)], "reboco_de_dentro")
    return g


def janela_aberta():
    return _janela("janela_aberta", 0)


def janela_meio_aberta():
    return _janela("janela_meio_aberta", 1)


def janela_fechada():
    return _janela("janela_fechada", 2)


def janela_acesa():
    return _janela("janela_acesa", 0, True)


def _folha_de_porta(x0, x1, alto, z):
    """Tábuas em pé, travessas com pregos e uma argola."""
    quantas = 3
    larga = (x1 - x0) / quantas
    for i in range(quantas):
        caixa(x0 + larga * i + 0.003, x0 + larga * (i + 1) - 0.003, 0.03, alto, z, z + 0.035 + sorte.uniform(0, 0.005), "porta_velha", 0.005, "y")
    for y in (0.36, 1.14, alto - 0.3):
        caixa(x0 + 0.02, x1 - 0.02, y - 0.055, y + 0.055, z + 0.036, z + 0.062, "viga", 0.006, "x")
        for i in range(quantas):
            torneado((x0 + larga * (i + 0.5), y, z + 0.062), [(0.015, 0), (0.012, 0.008), (0, 0.011)], "ferro_batido", 8, girar("X", 90), 80)


def porta_de_predio():
    """Vão fundo de porta, com lugar para alguém se encostar no escuro; a porta fica lá no fundo."""
    g = Grupo("porta_de_predio")
    l, h, f = 0.65, 2.3, 0.9
    for s in (-1, 1):
        a, b = sorted((s * l, s * (l + 0.2)))
        caixa(a, b, 0, h + 0.02, -0.24, 0.05, "travertino", 0.016, "y")
        caixa(a - 0.03, b + 0.03, 0, 0.22, -0.24, 0.085, "travertino", 0.016, "x")
        plano([(s * l, 0, -0.2), (s * l, 0, -f), (s * l, h, -f), (s * l, h, -0.2)][::s], "reboco_de_dentro")
    caixa(-l - 0.28, l + 0.28, h, h + 0.27, -0.24, 0.08, "travertino", 0.018, "x")
    caixa(-l - 0.34, l + 0.34, h + 0.27, h + 0.35, -0.2, 0.15, "travertino", 0.016, "x")
    plano([(-l, h, -f), (l, h, -f), (l, h, -0.2), (-l, h, -0.2)], "viga")
    plano([(-l, 0, -f + 0.005), (l, 0, -f + 0.005), (l, h, -f + 0.005), (-l, h, -f + 0.005)], "breu")
    caixa(-l, l, -0.05, 0.035, -f, 0.06, "travertino", 0.014, "x")
    for s in (-1, 1):
        a, b = sorted((s * (l - 0.09), s * l))
        caixa(a, b, 0.03, h, -f + 0.01, -f + 0.12, "viga", 0.01, "y")
    caixa(-l, l, h - 0.11, h, -f + 0.01, -f + 0.12, "viga", 0.01, "x")
    _folha_de_porta(-l + 0.095, -0.006, h - 0.12, -f + 0.025)
    _folha_de_porta(0.006, l - 0.095, h - 0.12, -f + 0.025)
    torneado((0.08, 1.16, -f + 0.1), [(0.045, 0), (0.054, 0.007), (0.045, 0.014), (0.037, 0.007), (0.045, 0)], "ferro_batido", 18, girar("X", 90), 80)
    return g


def telhas():
    """Três metros de telhado; a beira olha para a câmera."""
    g = Grupo("telhas")
    telhado(0, 3, 0, 0, -3, 1.0, 1)
    return g


def beira():
    """A ponta de um telhado baixo visto de lado: uma fileira de telhas e a tábua que as segura."""
    g = Grupo("beira")
    telhado(0, 3, 0.09, -0.08, -0.38, 0.06, 1)
    caixa(0, 3, -0.2, -0.1, -0.12, 0.0, "viga", 0.01, "x")
    return g


def cumeeira_de_telhas():
    g = Grupo("cumeeira_de_telhas")
    cumeeira(0, 3, 0, 0)
    return g


def calcamento():
    """Um pedaço de rua que se repete sem emenda: o desenho de um lado continua no outro."""
    g = Grupo("calcamento")
    passo, n = 0.66, 12
    tremor = {(i, j): (sorte.uniform(-0.2, 0.2), sorte.uniform(-0.18, 0.18)) for i in range(n) for j in range(-1, 9)}
    pontos = {}
    for j in range(-1, 9):
        for i in range(-3, n + 3):
            dx, dz = tremor[i % n, j]
            pontos[i, j] = ((i + 0.5 * (j % 2)) * passo + dx, -1.35 + j * passo * 0.86 + dz)
    for (i, j), meio in pontos.items():
        if not (0 <= i < n and 0 <= j < 8):
            continue
        vizinhos = [pontos[k] for k in ((i + a, j + b) for a in range(-2, 3) for b in range(-2, 3) if a or b) if k in pontos]
        cantos = mercado._celula(meio, vizinhos, sorte.uniform(0.009, 0.017))
        cantos = [(x, min(max(z, -0.86), 1.69)) for x, z in cantos]
        if len(cantos) < 3 or max(z for _, z in cantos) < -0.72 or min(z for _, z in cantos) > 1.6:
            continue
        mercado.assentar(cantos, 0.0)
    plano([(0, -0.03, 1.7), (n * passo, -0.03, 1.7), (n * passo, -0.03, -1.3), (0, -0.03, -1.3)], "entre_pedras")
    # A calçada estreita, junto da parede.
    x = 0.0
    while x < n * passo - 0.01:
        l = min(sorte.uniform(0.75, 1.1), n * passo - x)
        if n * passo - x - l < 0.4:
            l = n * passo - x
        caixa(x + 0.005, x + l - 0.005, -0.06, 0.035 + sorte.uniform(-0.005, 0.004), -1.26, -0.88, "travertino", 0.016, giro=girar("X", sorte.uniform(-0.4, 0.4)))
        x += l
    return g


def tocha():
    """Tocha em um braço de ferro. A parede fica em z = -0.2 e a chama nasce na origem."""
    g = Grupo("tocha")
    m = girar("X", 12)
    torneado((0, -0.52, -0.1), [(0, 0), (0.016, 0.0), (0.021, 0.2), (0.026, 0.42), (0.024, 0.44), (0, 0.44)], "viga", 12, m)
    torneado((0, -0.13, -0.017), [(0.02, 0), (0.04, 0.015), (0.05, 0.06), (0.046, 0.11), (0.03, 0.135), (0, 0.14)], "estopa", 14, m)
    # Aro que segura o cabo, braço e a chapa na parede.
    for y, z in ((-0.2, -0.032), (-0.42, -0.079)):
        torneado((0, y, z), [(0.026, 0), (0.036, 0), (0.036, 0.022), (0.026, 0.022), (0.026, 0)], "ferro_batido", 16, m, 50)
        tubo([(0, y + 0.01, z - 0.03), (0, y - 0.015, z - 0.09), (0, y - 0.01, -0.2)], 0.009, "ferro_batido", 8)
    caixa(-0.035, 0.035, -0.5, -0.12, -0.2, -0.185, "ferro_batido", 0.005, "y")
    for y in (-0.16, -0.46):
        torneado((0, y, -0.185), [(0.012, 0), (0.009, 0.007), (0, 0.009)], "ferro_batido", 8, girar("X", 90), 80)
    return g


def _alcas(pontos, raio, m):
    for s in (-1, 1):
        lugares = [m @ Vector((s * a, 0, b)) for a, b in pontos]
        tubo([(p.x, p.z, -p.y) for p in lugares], raio, "barro", 8)


def anfora():
    """De vinho, de fundo em ponta, encostada na parede."""
    g = Grupo("anfora")
    m = girar("X", 9)
    torneado((0, 0, 0), [(0, 0), (0.022, 0.008), (0.028, 0.07), (0.07, 0.17), (0.125, 0.32), (0.148, 0.46), (0.14, 0.57), (0.085, 0.66), (0.044, 0.7), (0.038, 0.82), (0.052, 0.84), (0.052, 0.865), (0.038, 0.87), (0.03, 0.83), (0.03, 0.76)], "barro", 24, m, 60)
    _alcas([(0.04, 0.8), (0.085, 0.81), (0.108, 0.775), (0.108, 0.69), (0.09, 0.63)], 0.013, m)
    return g


def anfora_bojuda():
    """De azeite, redonda e baixa, com uma rolha de cortiça."""
    g = Grupo("anfora_bojuda")
    m = girar("X", 5)
    torneado((0, 0, 0), [(0, 0), (0.05, 0.004), (0.12, 0.06), (0.185, 0.17), (0.205, 0.3), (0.18, 0.42), (0.11, 0.5), (0.055, 0.53), (0.05, 0.6), (0.066, 0.615), (0.066, 0.64), (0.05, 0.645)], "barro", 28, m, 60)
    torneado((0, 0, 0), [(0, 0.66), (0.035, 0.655), (0.046, 0.62)], "estopa", 16, m, 60)
    _alcas([(0.052, 0.585), (0.1, 0.6), (0.135, 0.565), (0.14, 0.49), (0.125, 0.465)], 0.016, m)
    return g


def chamine():
    """A caixa de ar do telhado, de tijolo, com o chapéu de telhas. Tem a medida de quem se esconde atrás dela."""
    g = Grupo("chamine")
    caixa(-0.55, 0.55, 0, 1.62, -0.25, 0.25, "tijolo_velho", 0.012, "x")
    caixa(-0.62, 0.62, 0, 0.12, -0.31, 0.31, "travertino", 0.014, "x")
    caixa(-0.6, 0.6, 1.5, 1.57, -0.3, 0.3, "arco_de_tijolo", 0.01, "x")
    caixa(-0.65, 0.65, 1.57, 1.64, -0.35, 0.35, "arco_de_tijolo", 0.01, "x")
    for x in (-0.3, 0.0, 0.3):
        caixa(x - 0.06, x + 0.06, 1.18, 1.42, 0.24, 0.256, "breu", 0.0, "y")
    telhado(-0.7, 0.7, 0.42, 1.66, 0.0, 1.86, 1)
    telhado(-0.7, 0.7, -0.42, 1.66, 0.0, 1.86, -1)
    cumeeira(-0.7, 0.7, 1.89, 0)
    return g


def viga_do_telhado():
    """Esteio, mão francesa e caibro do sótão."""
    g = Grupo("viga_do_telhado")
    caixa(-0.08, 0.08, 0, 2.62, -2.12, -1.97, "viga", 0.014, "y")
    viga((0, 2.5, -2.3), (0, 2.92, 1.1), 0.16, 0.2, "viga", 0.014)
    viga((0, 1.95, -2.02), (0, 2.6, -1.35), 0.1, 0.12, "viga", 0.01)
    for y in (0.0,):
        caixa(-0.14, 0.14, y, y + 0.07, -2.18, -1.91, "travertino", 0.012, "x")
    return g


def lampada_de_barro():
    """Lâmpada de azeite: corpo redondo com um disco em relevo, bico e alça. O bico aponta para +x."""
    g = Grupo("lampada_de_barro")
    torneado((0, 0, 0), [(0, 0.002), (0.03, 0.0), (0.034, 0.003), (0.047, 0.014), (0.051, 0.024), (0.046, 0.034), (0.036, 0.037), (0.033, 0.033), (0.02, 0.031), (0.008, 0.032), (0.006, 0.026), (0, 0.026)], "barro", 28, None, 55)
    bm = bmesh.new()
    aneis = []
    for x, r, y in ((0.034, 0.02, 0.018), (0.055, 0.016, 0.02), (0.076, 0.0165, 0.024), (0.088, 0.014, 0.027), (0.092, 0.006, 0.029)):
        aneis.append([bm.verts.new(ponto(x, y + 0.85 * r * math.sin(math.tau * k / 14), r * math.cos(math.tau * k / 14))) for k in range(14)])
    for a, b in zip(aneis, aneis[1:]):
        for k in range(14):
            bm.faces.new([a[k], a[(k + 1) % 14], b[(k + 1) % 14], b[k]]).smooth = True
    bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    base._grupo.juntar(bm, "barro")
    torneado((0.078, 0.036, 0), [(0.0085, 0), (0.0095, 0.004), (0.006, 0.003), (0.0, 0.002)], "breu", 12, None, 60)
    tubo([(0.076, 0.036, 0), (0.081, 0.043, 0), (0.088, 0.047, 0)], 0.0028, "estopa", 6)
    tubo([(-0.044, 0.028, 0), (-0.066, 0.036, 0), (-0.07, 0.022, 0), (-0.046, 0.013, 0)], 0.0055, "barro", 8)
    return g


def casa_vazia():
    """A galeria de Cromácio depois da noite das estátuas, sem elas (cena S3): vai de x = -6 até a porta da rua, em x = 11."""
    g = Grupo("casa_vazia")
    a, b, fundo, alto = -6.0, 11.0, -3.2, 4.2
    pintura = "afresco_da_galeria"
    prefeito.parede_nobre("x", fundo, 1, a, b - 0.18, pintura, alto)
    prefeito.cornija("x", fundo, 1, a, b - 0.18, alto - 0.215, prefeito.CIMALHA)
    prefeito._parede_da_camera(a, b - 0.18, alto, pintura)
    prefeito.parede_nobre("z", a, 1, fundo, prefeito.FRENTE, pintura, alto)
    prefeito.cornija("z", a, 1, fundo, prefeito.FRENTE, alto - 0.215, prefeito.CIMALHA)
    prefeito._corte(a - 7, a, -0.1, alto + 0.32)
    prefeito._divisoria(b, pintura, "afresco_do_peristilo", fundo, fundo, alto, alto)
    prefeito._piso(a, b, fundo, prefeito.FRENTE, "piso_de_marmore", 0.006)
    prefeito._regua(a, b - 0.18, fundo, prefeito.FRENTE)
    g.usar("teto")
    prefeito._teto_de_caixotes(a, b - 0.18, fundo, alto)
    g.usar("pilastras")
    for x in (a + 0.12, -0.75, 2.75, 6.25, b - 0.32):
        prefeito._pilastra(x, fundo, alto)
    return g


def _painel(x0, x1, y0, y1, z, miolo, larga=0.16):
    """Placa de mármore de cor dentro de uma moldura branca em degraus."""
    for f, s in ((0.0, 0.05), (larga * 0.45, 0.075), (larga * 0.8, 0.04)):
        g = larga * 0.36 if f else larga * 0.5
        for a, b, c, d in ((x0 + f, x1 - f, y0 + f, y0 + f + g), (x0 + f, x1 - f, y1 - f - g, y1 - f), (x0 + f, x0 + f + g, y0 + f + g, y1 - f - g), (x1 - f - g, x1 - f, y0 + f + g, y1 - f - g)):
            caixa(a, b, c, d, z - 0.01, z + s, "marmore_polido", 0.01)
    a, b, c, d = x0 + larga, x1 - larga, y0 + larga, y1 - larga
    plano([(a, c, z + 0.02), (b, c, z + 0.02), (b, d, z + 0.02), (a, d, z + 0.02)], miolo)


def _perfil(perfil, k):
    return [(s * k, h * k) for s, h in perfil]


def tramo_de_palacio():
    """Dez metros da parede da sala de audiências (cena S5): um nicho, um painel de mármores e as janelas altas. Colunas à parte, em x = 0 e x = 5."""
    g = Grupo("tramo_de_palacio")
    z = -7.0
    alto = 11.0
    meio, raio, nasce, base_ = 2.5, 1.12, 5.2, 1.5
    # Parede lisa, com o buraco do nicho e os das janelas.
    def liso(x0, x1, y0, y1, m="marmore_polido"):
        plano([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], m)
    liso(0, 10, 7.7, 8.75)
    liso(0, 10, 10.55, alto)
    for x0, x1 in ((0, 1.5), (3.5, 6.5), (8.5, 10)):
        liso(x0, x1, 8.75, 10.55)
    liso(0, meio - raio, base_, 7.7)
    liso(meio + raio, 10, base_, 7.7)
    n = 24
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        p = [(meio - raio * math.cos(a), nasce + raio * math.sin(a)) for a in (a0, a1)]
        plano([(p[0][0], p[0][1], z), (p[1][0], p[1][1], z), (p[1][0], 7.7, z), (p[0][0], 7.7, z)], "marmore_polido")
    # O nicho: meio cilindro, meia cúpula em concha.
    fundo = 0.95
    superficie(lambda u, v: (meio - raio * math.cos(math.pi * u), base_ + (nasce - base_) * v, z - fundo * math.sin(math.pi * u)), 24, 1, "marmore_roxo", 3.2, nasce - base_)

    def concha(u, v):
        a, b = math.pi * u, math.pi / 2 * v
        gomo = 1 - 0.05 * abs(math.sin(9 * a)) * math.sin(math.pi * min(v * 1.2, 1))
        r = math.cos(b) * gomo
        return (meio - raio * r * math.cos(a), nasce + raio * math.sin(b) * (0.5 + 0.5 * gomo), z - fundo * r * math.sin(a))
    superficie(concha, 72, 14, "marmore_polido", 3.2, 1.6)
    m = 20
    tubo([(meio - raio * math.cos(math.pi * i / m), nasce, z + 0.02 - fundo * math.sin(math.pi * i / m)) for i in range(m + 1)], 0.045, "marmore_polido", 8)
    # Arco, colunelas e frontão.
    for r, s in ((0.02, 0.05), (0.12, 0.085)):
        for i in range(n):
            a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
            q0, q1 = raio + r, raio + r + 0.1
            c = [(meio - q * math.cos(a), nasce + q * math.sin(a)) for q, a in ((q0, a0), (q0, a1), (q1, a1), (q1, a0))]
            plano([(x, y, z + s) for x, y in c][::-1], "marmore_polido")
            plano([(c[3][0], c[3][1], z + s), (c[3][0], c[3][1], z), (c[2][0], c[2][1], z), (c[2][0], c[2][1], z + s)], "marmore_polido")
            plano([(c[0][0], c[0][1], z), (c[0][0], c[0][1], z + s), (c[1][0], c[1][1], z + s), (c[1][0], c[1][1], z)], "marmore_polido")
    for s in (-1, 1):
        x = meio + s * 1.42
        caixa(x - 0.2, x + 0.2, base_, base_ + 0.25, z, z + 0.42, "marmore_polido", 0.015)
        torneado((x, base_ + 0.25, z + 0.22), [(0.17, 0), (0.18, 0.03), (0.165, 0.06), (0.14, 0.075), (0.155, 0.1), (0.13, 0.13), (0.128, 1.2), (0.112, 3.9), (0.125, 3.92), (0.112, 3.96), (0.12, 4.05), (0.17, 4.28), (0.19, 4.32)], "marmore_amarelo", 24, None, 35)
        for k in range(8):
            a = math.tau * k / 8
            prefeito._folha_de_acanto((x + 0.105 * math.sin(a), base_ + 4.24, z + 0.22 + 0.105 * math.cos(a)), a, 0.27, 0.05, 0.05, 0.07)
        caixa(x - 0.2, x + 0.2, base_ + 4.57, base_ + 4.63, z, z + 0.42, "marmore_polido", 0.01)
    y = base_ + 4.63
    for f, a, b in ((0.0, 0.0, 0.14), (0.03, 0.14, 0.27), (0.1, 0.27, 0.34), (0.15, 0.34, 0.41)):
        for x0, x1 in ((meio - 1.64 - f, meio - 1.2), (meio + 1.2, meio + 1.64 + f)):
            caixa(x0, x1, y + a, y + b, z, z + 0.42 + f, "marmore_polido", 0.008, "x")
    for s in (-1, 1):
        viga((meio + s * 1.78, y + 0.44, z + 0.24), (meio, y + 1.18, z + 0.24), 0.5, 0.13, "marmore_polido", 0.012)
        viga((meio + s * 1.7, y + 0.38, z + 0.2), (meio, y + 1.08, z + 0.2), 0.38, 0.1, "marmore_polido", 0.01)
    # Pedestal da estátua, dentro do nicho e avançado.
    for f, a, b in ((0.06, base_, base_ + 0.12), (0.0, base_ + 0.12, base_ + 0.5), (0.05, base_ + 0.5, base_ + 0.58)):
        caixa(meio - 0.66 - f, meio + 0.66 + f, a, b, z - 0.7, z + 0.26 + f, "marmore_polido" if f else "marmore_amarelo", 0.012)
    caixa(0, 10, base_ - 0.02, base_ + 0.02, z - 1.0, z, "marmore_polido", 0.0)
    # O painel entre as colunas, em três alturas.
    _painel(5.85, 9.15, 1.75, 5.6, z, "marmore_verde", 0.2)
    _painel(6.45, 8.55, 2.3, 5.05, z + 0.02, "marmore_amarelo", 0.14)
    _painel(5.85, 9.15, 5.85, 7.3, z, "marmore_roxo", 0.16)
    torneado((7.5, 6.575, z + 0.02), [(0.46, 0), (0.48, 0.03), (0.44, 0.05), (0.4, 0.035), (0.39, 0.02), (0, 0.02)], "marmore_amarelo", 40, girar("X", 90), 40)
    # Barra de baixo.
    q = [(0, 0), (6.6, 0), (6.6, 0.95), (0, 0.95)]
    plano([(0, 0, z + 0.05), (10, 0, z + 0.05), (10, 1.42, z + 0.05), (0, 1.42, z + 0.05)], "placas_de_marmore", q)
    prefeito.cornija("x", z + 0.05, 1, 0, 10, 0, _perfil(prefeito.RODAPE, 1.7), "marmore_roxo")
    prefeito.cornija("x", z + 0.05, 1, 0, 10, 1.4, _perfil(prefeito.BARRA_DE_CIMA, 1.6))
    # Entablamento em cima das colunas: friso roxo, dentículos e cornija.
    caixa(0, 10, 7.6, 7.74, z, z + 1.36, "marmore_polido", 0.0)
    caixa(0, 10, 7.74, 7.9, z, z + 1.4, "marmore_polido", 0.0)
    caixa(0, 10, 7.9, 8.18, z, z + 1.36, "marmore_roxo", 0.0)
    prefeito.cornija("x", z + 1.36, 1, 0, 10, 8.18, _perfil(prefeito.CIMALHA, 2.0))
    plano([(0, 8.6, z + 1.64), (10, 8.6, z + 1.64), (10, 8.6, z), (0, 8.6, z)], "marmore_polido")
    x = 0.09
    while x < 10:
        caixa(x - 0.055, x + 0.055, 8.22, 8.36, z + 1.36, z + 1.49, "marmore_polido", 0.006)
        x += 0.18
    for x in range(20):
        torneado((0.25 + 0.5 * x, 8.04, z + 1.36), [(0.1, 0), (0.105, 0.012), (0.08, 0.02), (0.05, 0.012), (0.03, 0.028), (0, 0.034)], "ouro_velho", 20, girar("X", 90), 60)
    # Janelas altas, com a grade de pedra recortada.
    for c in (2.5, 7.5):
        plano([(c - 1, 8.75, z - 0.35), (c + 1, 8.75, z - 0.35), (c + 1, 10.55, z - 0.35), (c - 1, 10.55, z - 0.35)], "ceu_na_janela")
        for s in (-1, 1):
            plano([(c + s, 8.75, z), (c + s, 8.75, z - 0.35), (c + s, 10.55, z - 0.35), (c + s, 10.55, z)][::s], "marmore_polido")
        plano([(c - 1, 8.75, z), (c + 1, 8.75, z), (c + 1, 8.75, z - 0.35), (c - 1, 8.75, z - 0.35)], "marmore_polido")
        for i in range(1, 8):
            caixa(c - 1 + 0.25 * i - 0.022, c - 1 + 0.25 * i + 0.022, 8.75, 10.55, z - 0.22, z - 0.15, "marmore_polido", 0.0)
        for i in range(1, 7):
            caixa(c - 1, c + 1, 8.75 + 0.257 * i - 0.022, 8.75 + 0.257 * i + 0.022, z - 0.22, z - 0.15, "marmore_polido", 0.0)
        for a, b, d, e in ((c - 1.16, c + 1.16, 8.6, 8.77), (c - 1.16, c + 1.16, 10.53, 10.7), (c - 1.16, c - 0.98, 8.77, 10.53), (c + 0.98, c + 1.16, 8.77, 10.53)):
            caixa(a, b, d, e, z, z + 0.08, "marmore_polido", 0.012)
    prefeito.cornija("x", z, 1, 0, 10, alto - 0.32, _perfil(prefeito.CIMALHA, 1.5))
    return g


def forro_de_palacio():
    """Dez metros do forro em caixotes, de z = -7 a z = 6,6, na altura zero."""
    g = Grupo("forro_de_palacio")
    n, m = 5, 7
    dx, dz = 10 / n, 13.6 / m
    plano([(0, 0.35, -7), (10, 0.35, -7), (10, 0.35, 6.6), (0, 0.35, 6.6)], "madeira_nobre", [(-7, 0), (-7, 10), (6.6, 10), (6.6, 0)])
    for i in range(n):
        viga((dx * i, 0.15, -7), (dx * i, 0.15, 6.6), 0.42, 0.42, "madeira_nobre", 0.02)
        viga((dx * i, -0.07, -7), (dx * i, -0.07, 6.6), 0.16, 0.05, "ouro_velho", 0.01)
    for j in range(m + 1):
        z = -7 + dz * j
        viga((0, 0.15, z), (10, 0.15, z), 0.4, 0.4, "madeira_nobre", 0.02)
    for i in range(n):
        for j in range(m):
            torneado((dx * (i + 0.5), 0.34, -7 + dz * (j + 0.5)), [(0.42, 0), (0.44, 0.03), (0.36, 0.05), (0.3, 0.03), (0.16, 0.05), (0.08, 0.12), (0, 0.14)], "ouro_velho", 24, girar("X", 180), 50)
    return g


def _pano_caido(x0, x1, z0, z1, y0, y1, material, dobras, funda=0.05, aperta=None):
    """Cortina com pregas. "aperta" = (altura de 0 a 1, para que lado de 0 a 1): onde ela é amarrada."""
    def f(u, v):
        largo, centro = 1.0, 0.0
        if aperta:
            t = math.exp(-((v - aperta[0]) / 0.17) ** 2) * 0.72 + 0.28 * (v < aperta[0]) * 0.8
            largo, centro = 1 - t, aperta[1] * t
        w = centro + u * largo
        o = funda * math.sin(math.tau * dobras * u) * (0.6 + 0.4 * (1 - v)) + 0.4 * funda * math.sin(math.tau * dobras * 2.3 * u + 3 * v)
        dx, dz = x1 - x0, z1 - z0
        c = math.hypot(dx, dz)
        return (x0 + dx * w - dz / c * o, y0 + (y1 - y0) * v, z0 + dz * w + dx / c * o)
    superficie(f, 80, 26, material, math.hypot(x1 - x0, z1 - z0) * 1.4, y1 - y0)


def trono():
    """Trono e dossel de Diocleciano. Olha para -x; o assento fica a 0,44 do estrado."""
    g = Grupo("trono")
    o, w = "ouro_velho", "marfim"
    for s in (-1, 1):
        z = s * 0.54
        # Pés de leão na frente e montantes atrás.
        torneado((-0.29, 0, z), [(0, 0), (0.05, 0), (0.06, 0.03), (0.05, 0.06), (0.03, 0.08), (0.045, 0.13), (0.052, 0.2), (0.034, 0.28), (0.044, 0.31), (0.05, 0.38), (0.05, 0.44)], o, 24, None, 45)
        for k in (-1, 0, 1):
            torneado((-0.345, 0.0, z + 0.026 * k), [(0, 0), (0.017, 0.004), (0.02, 0.018), (0.014, 0.034), (0, 0.04)], o, 10, None, 80)
        caixa(-0.34, -0.25, 0.44, 0.66, z - 0.045, z + 0.045, w, 0.01, "y")
        caixa(-0.38, 0.44, 0.64, 0.705, z - 0.06, z + 0.06, o, 0.02, "x")
        # Cabeça de carneiro simplificada na ponta do braço: voluta.
        torneado((-0.39, 0.655, z - 0.062), [(0.0, 0), (0.075, 0.0), (0.085, 0.02), (0.07, 0.035), (0.085, 0.062), (0.07, 0.09), (0.085, 0.104), (0.075, 0.124), (0, 0.124)], o, 24, girar("X", 90), 50)
        for k in range(5):
            caixa(-0.18 + 0.115 * k - 0.012, -0.18 + 0.115 * k + 0.012, 0.44, 0.65, z - 0.012, z + 0.012, o, 0.004)
        caixa(0.38, 0.5, 0.0, 1.78, z - 0.06, z + 0.06, w, 0.012, "y")
        for y in (0.06, 0.42, 1.2, 1.7):
            caixa(0.365, 0.515, y, y + 0.05, z - 0.075, z + 0.075, o, 0.012)
        torneado((0.44, 1.78, z), [(0.05, 0), (0.07, 0.02), (0.035, 0.04), (0.075, 0.1), (0.078, 0.14), (0.05, 0.19), (0.014, 0.215), (0.01, 0.25), (0, 0.255)], o, 24, None, 50)
    caixa(-0.36, 0.46, 0.33, 0.44, -0.54, 0.54, w, 0.014, "z")
    caixa(-0.375, -0.355, 0.35, 0.42, -0.5, 0.5, o, 0.006)
    for k in range(11):
        torneado((-0.375, 0.385, -0.45 + 0.09 * k), [(0.022, 0), (0.018, 0.008), (0, 0.013)], w, 12, girar("Y", -90), 70)
    superficie(lambda u, v: (-0.36 + 0.76 * u, 0.445 + 0.085 * (1 - abs(2 * u - 1) ** 6) * (1 - abs(2 * v - 1) ** 6), 0.47 - 0.94 * v), 16, 20, "purpura", 0.8, 0.95)
    # Encosto estofado, com moldura e a águia resumida a uma coroa de louros.
    caixa(0.4, 0.48, 0.5, 1.72, -0.5, 0.5, w, 0.01, "y")
    superficie(lambda u, v: (0.4 - 0.05 * (1 - abs(2 * u - 1) ** 8) * (1 - abs(2 * v - 1) ** 8), 0.56 + 0.84 * v, -0.42 + 0.84 * u), 24, 20, "purpura", 0.84, 0.84)
    for a, b, c, d in ((0.52, 0.56, -0.46, 0.46), (1.4, 1.44, -0.46, 0.46), (0.52, 1.44, -0.46, -0.42), (0.52, 1.44, 0.42, 0.46)):
        caixa(0.375, 0.41, a, b, c, d, o, 0.008)
    for k in range(22):
        a = math.tau * (k + 0.5) / 22
        if abs(a - math.pi / 2) < 0.2:
            continue
        torneado((0.392, 1.58 + 0.095 * math.sin(a), 0.095 * math.cos(a)), [(0.0, 0), (0.017, 0.004), (0.012, 0.012), (0, 0.016)], o, 8, girar("Y", -90), 80)
    # Frontão curvo do encosto.
    m = 24
    for r, e in ((0.0, 0.05), (0.07, 0.034)):
        tubo([(0.44, 1.72 + (0.34 - r) * math.sin(math.pi * i / m), -(0.5 - r) * math.cos(math.pi * i / m)) for i in range(m + 1)], e, o, 10)
    superficie(lambda u, v: (0.43, 1.72 + 0.33 * v * math.sin(math.pi * u), -0.49 * math.cos(math.pi * u)), 24, 2, "purpura", 1.0, 0.3)
    # Escabelo.
    caixa(-0.86, -0.5, 0.0, 0.12, -0.36, 0.36, o, 0.02)
    caixa(-0.84, -0.52, 0.12, 0.15, -0.33, 0.33, "purpura", 0.014)
    # O dossel: quatro hastes, o céu de pano com franja e as cortinas.
    for x in (-0.5, 1.8):
        for z in (-1.42, 1.34):
            if x < 0 and z > 0:
                continue
            torneado((x, 0, z), [(0.16, 0), (0.17, 0.06), (0.1, 0.1), (0.12, 0.16), (0.06, 0.2), (0.055, 1.9), (0.075, 1.94), (0.055, 1.98), (0.05, 3.8), (0.09, 3.86), (0.06, 3.9), (0.11, 3.98), (0.12, 4.02), (0.0, 4.03)], o, 20, None, 45)
    caixa(-0.62, 1.95, 4.0, 4.1, -1.55, 1.47, o, 0.02)
    caixa(-0.66, 1.99, 4.3, 4.38, -1.59, 1.51, o, 0.025)
    caixa(-0.58, 1.91, 4.1, 4.3, -1.51, 1.43, "purpura", 0.0)
    superficie(lambda u, v: (-0.6 + 2.5 * u, 4.02 - 0.22 * math.sin(math.pi * v) * (0.5 + 0.5 * math.cos(math.tau * 3 * u) ** 2), -1.5 + 2.92 * v), 60, 16, "purpura", 2.5, 3.0)
    for x0, z0, x1, z1 in ((-0.63, -1.55, -0.63, 1.47), (-0.63, 1.48, 1.95, 1.48)):
        def babado(u, v, x0=x0, z0=z0, x1=x1, z1=z1):
            o_ = 0.02 * math.sin(math.tau * 14 * u)
            y = 4.05 - v * (0.24 + 0.1 * abs(math.sin(math.pi * 5 * u)))
            return (x0 + (x1 - x0) * u + (o_ if x0 == x1 else 0), y, z0 + (z1 - z0) * u + (o_ if z0 == z1 else 0))
        superficie(babado, 110, 4, "purpura", 3.0, 0.3)
        n = 40
        tubo([babado(i / (n * 3), 1.0) for i in range(n * 3 + 1)], 0.014, o, 6)
    _pano_caido(1.84, 1.84, -1.42, 1.34, 0.02, 4.05, "purpura", 13, 0.06)
    _pano_caido(-0.5, 1.7, -1.42, -1.42, 0.02, 4.02, "purpura", 11, 0.055, (0.36, 1.0))
    tubo([(1.12 + 0.42 * math.cos(a), 1.47, -1.42 + 0.13 * math.sin(a)) for a in [math.tau * i / 24 for i in range(25)]], 0.025, o, 8)
    return g


def braseiro():
    """Braseiro de bronze de três pés, com a brasa."""
    g = Grupo("braseiro")
    for k in range(3):
        a = math.tau * k / 3
        c, s = math.cos(a), math.sin(a)
        tubo([(0.2 * c, 0.0, 0.2 * s), (0.17 * c, 0.05, 0.17 * s), (0.2 * c, 0.2, 0.2 * s), (0.13 * c, 0.6, 0.13 * s), (0.17 * c, 0.95, 0.17 * s), (0.25 * c, 1.05, 0.25 * s)], 0.018, "bronze", 10)
        torneado((0.2 * c, 0, 0.2 * s), [(0, 0), (0.035, 0), (0.038, 0.02), (0.02, 0.045), (0, 0.05)], "bronze", 12, None, 50)
    for y, r in ((0.3, 0.18), (0.62, 0.13)):
        tubo([(r * math.cos(math.tau * i / 24), y, r * math.sin(math.tau * i / 24)) for i in range(25)], 0.01, "bronze", 6)
    torneado((0, 1.0, 0), [(0, 0), (0.12, 0.0), (0.24, 0.07), (0.29, 0.17), (0.32, 0.18), (0.32, 0.2), (0.28, 0.2), (0.24, 0.12), (0, 0.12)], "bronze", 36, None, 50)
    for k in range(70):
        r, a = 0.25 * math.sqrt(sorte.random()), sorte.random() * math.tau
        t = 0.02 + 0.022 * sorte.random()
        x, z, y = r * math.cos(a), r * math.sin(a), 1.13 + 0.05 * (1 - r / 0.25) + 0.01 * sorte.random()
        caixa(x - t, x + t, y, y + t, z - t, z + t, "brasa" if sorte.random() < 0.55 else "breu", 0.006)
    return g


def _tufo(nome, quantas, alto, aberto, larga=0.0045):
    """Lâminas curvas que saem do mesmo pé. A textura leva a altura, para o vento."""
    g = Grupo(nome)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.verify()
    for _ in range(quantas):
        a, h = sorte.random() * math.tau, alto * sorte.uniform(0.55, 1.0)
        r, cai = sorte.random() ** 0.6 * 0.09, aberto * sorte.uniform(0.3, 1.0)
        px, pz, c, s = r * math.cos(a), r * math.sin(a), math.cos(a + sorte.uniform(-0.6, 0.6)), math.sin(a + sorte.uniform(-0.6, 0.6))
        antes = None
        for k in range(4):
            v = k / 3
            f, y, w = cai * v * v * h, h * (v - 0.25 * cai * v * v), larga * (1 - v ** 2)
            par = [bm.verts.new(ponto(px + c * f - s * w * t, y, pz + s * f + c * w * t)) for t in ((-1, 1) if k < 3 else (0,))]
            if antes:
                face = bm.faces.new(antes + par[::-1])
                face.smooth = True
                for laco in face.loops:
                    laco[uv].uv = (0.5, v if laco.vert in par else (k - 1) / 3)
            antes = par
    g.juntar(bm, "capim")
    return g


def tufo_de_capim():
    return _tufo("tufo_de_capim", 15, 0.27, 0.8)


def tufo_alto():
    return _tufo("tufo_alto", 18, 0.6, 0.7, 0.0055)


def estaca():
    """Tronco mal aparado, fincado no chão, com pedras calçando o pé. Mede 2,5 m."""
    g = Grupo("estaca")
    lados = 14

    def f(u, v):
        a = math.tau * u
        r = 0.088 + 0.007 * math.sin(3 * a + 5 * v) + 0.005 * math.sin(7 * a - 9 * v) + 0.004 * math.sin(23 * v + 2 * a) - 0.008 * v
        return (r * math.cos(a) + 0.012 * math.sin(3 * v), -0.1 + 2.6 * v, -0.155 - r * math.sin(a))
    superficie(f, lados * 2, 26, "viga", 0.6, 2.6)
    torneado((0.002, 2.49, -0.155), [(0.082, 0.0), (0.07, 0.018), (0.035, 0.03), (0, 0.022)], "viga", 28, None, 40)
    for k in range(9):
        a = math.tau * k / 9 + sorte.uniform(-0.2, 0.2)
        t = sorte.uniform(0.05, 0.085)
        r = 0.15 + sorte.uniform(0, 0.05)
        m = Matrix.Rotation(sorte.random() * 3, 4, "Z") @ Matrix.Rotation(sorte.uniform(-0.3, 0.3), 4, "X")
        torneado((r * math.cos(a), -0.02, -0.155 + r * math.sin(a)), [(0, 0), (t, 0.0), (t * 1.05, t * 0.4), (t * 0.75, t * 0.85), (t * 0.3, t), (0, t)], "pedra_da_fonte", 7, m, 25)
    return g


def arco_do_aqueduto():
    """Um vão de aqueduto, para o horizonte: 9 m de largura por 17 de altura, com o canal em cima."""
    g = Grupo("arco_do_aqueduto")
    p, r = 1.35, 3.15
    for x0, x1 in ((0, p), (9 - p, 9)):
        caixa(x0, x1, -4, 10.6, -1.5, 1.5, "tijolo_velho", 0.0)
        caixa(x0 - 0.0, x1, 10.4, 10.8, -1.75, 1.75, "travertino", 0.0)
    n = 14
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        c = [(4.5 - r * math.cos(a), 10.8 + r * math.sin(a)) for a in (a0, a1)]
        for z, s in ((1.5, 1), (-1.5, -1)):
            plano([(c[0][0], c[0][1], z), (c[1][0], c[1][1], z), (c[1][0], 14.6, z), (c[0][0], 14.6, z)][::s], "tijolo_velho")
        plano([(c[0][0], c[0][1], -1.5), (c[1][0], c[1][1], -1.5), (c[1][0], c[1][1], 1.5), (c[0][0], c[0][1], 1.5)], "tijolo_velho")
    for x0, x1 in ((0, p), (9 - p, 9)):
        caixa(x0, x1, 10.8, 14.6, -1.5, 1.5, "tijolo_velho", 0.0)
    caixa(0, 9, 14.6, 15.0, -1.8, 1.8, "travertino", 0.0)
    caixa(0, 9, 15.0, 16.6, -1.3, 1.3, "tijolo_velho", 0.0)
    caixa(0, 9, 16.6, 16.95, -1.55, 1.55, "travertino", 0.0)
    return g


def cama():
    """Cama de madeira com correias, colchão de palha, lençol e travesseiro. A cabeceira fica em -x; o corpo deita a 0,42."""
    g = Grupo("cama")
    w = "viga"
    for x, alto in ((-1.16, 0.82), (1.12, 0.5)):
        for z in (-0.47, 0.47):
            torneado((x, 0, z), [(0, 0), (0.035, 0), (0.04, 0.02), (0.028, 0.05), (0.042, 0.1), (0.045, 0.2), (0.045, 0.34), (0.034, 0.38), (0.042, 0.42), (0.032, alto - 0.08), (0.044, alto - 0.05), (0.036, alto - 0.01), (0, alto)], w, 18, None, 40)
        viga((x, 0.27, -0.47), (x, 0.27, 0.47), 0.05, 0.1, w, 0.01)
    for z in (-0.47, 0.47):
        viga((-1.16, 0.27, z), (1.12, 0.27, z), 0.05, 0.1, w, 0.01)
    for k in range(7):
        viga((-1.16, 0.45 + 0.0, -0.4 + 0.1333 * k), (-1.16, 0.7, -0.4 + 0.1333 * k), 0.022, 0.022, w, 0.004)
    viga((-1.16, 0.72, -0.47), (-1.16, 0.72, 0.47), 0.045, 0.07, w, 0.012)
    viga((-1.16, 0.45, -0.47), (-1.16, 0.45, 0.47), 0.035, 0.04, w, 0.008)
    for k in range(15):
        caixa(-1.05 + 0.15 * k, -1.0 + 0.15 * k, 0.285, 0.295, -0.46, 0.46, "estopa", 0.0)

    def almofadado(x0, x1, z0, z1, y0, y1, material, gordo, rugas, nu=40, nv=22):
        def cima(u, v):
            q, r = abs(2 * u - 1), abs(2 * v - 1)
            borda = (1 - q ** gordo) * (1 - r ** gordo)
            y = y0 + (y1 - y0) * (0.35 + 0.65 * borda ** 0.35 if borda > 0 else 0.35)
            y += rugas * borda * (math.sin(9 * u + 5 * v) + 0.6 * math.sin(17 * u - 11 * v) + 0.4 * math.sin(31 * v + 6 * u))
            return (x0 + (x1 - x0) * u, y, z1 + (z0 - z1) * v)
        superficie(cima, nu, nv, material, x1 - x0, z1 - z0)
        meio = y0 + (y1 - y0) * 0.35
        volta = [(x0, z1), (x1, z1), (x1, z0), (x0, z0), (x0, z1)]
        for (ax, az), (bx, bz) in zip(volta, volta[1:]):
            superficie(lambda u, v: (ax + (bx - ax) * u, y0 + (meio - y0) * v, az + (bz - az) * u), 8, 1, material, 1.0, 0.1)
    almofadado(-1.1, 1.08, -0.44, 0.44, 0.29, 0.392, "estopa", 10, 0.003)
    almofadado(-1.02, -0.68, -0.32, 0.32, 0.4, 0.5, "linho_cru", 3.5, 0.005, 20, 26)

    # O lençol passa por cima e cai do lado da câmera.
    def lencol(u, v):
        x = -0.62 + 1.66 * u + 0.012 * math.sin(20 * v + 3 * u)
        cai = max(v - 0.72, 0) / 0.28
        z = -0.42 + 0.945 * min(v / 0.72, 1) + 0.02 * cai + 0.018 * math.sin(25 * u + 2) * cai
        y = 0.418 - 0.24 * cai + 0.004 * math.sin(13 * u + 9 * v) + 0.004 * math.sin(29 * u - 6 * v) + 0.02 * math.sin(5 * u) * cai
        return (x, y, z)
    superficie(lambda u, v: lencol(1 - u, v), 60, 40, "linho_cru", 1.66, 1.2)
    return g


def fogareiro():
    """Fogão de tijolo rebocado, com a boca da lenha, as brasas e a panela na trempe."""
    g = Grupo("fogareiro")
    r = "reboco_claro"
    for x0, x1, y0, y1 in ((-0.52, -0.24, 0, 0.7), (0.24, 0.52, 0, 0.7), (-0.24, 0.24, 0.46, 0.7)):
        caixa(x0, x1, y0, y1, -0.32, 0.3, "tijolo_velho", 0.012)
    caixa(-0.24, 0.24, 0, 0.46, -0.32, -0.26, "breu", 0.0)
    caixa(-0.55, 0.55, 0.7, 0.755, -0.34, 0.33, "tijolo_novo", 0.012)
    for x0, x1, z0, z1 in ((-0.34, 0.34, -0.24, -0.19), (-0.34, 0.34, 0.17, 0.22), (-0.34, -0.29, -0.19, 0.17), (0.29, 0.34, -0.19, 0.17)):
        caixa(x0, x1, 0.75, 0.82, z0, z1, "tijolo_velho", 0.012)
    for k in range(80):
        x, z, t = sorte.uniform(-0.27, 0.27), sorte.uniform(-0.17, 0.15), sorte.uniform(0.016, 0.034)
        y = 0.755 + sorte.uniform(0, 0.02)
        caixa(x - t, x + t, y, y + t * 1.4, z - t, z + t, "brasa" if sorte.random() < 0.5 else "breu", 0.005)
    for s in (-1, 1):
        tubo([(0.2 * s, 0.76, -0.15), (0.2 * s, 0.88, -0.15), (0.2 * s, 0.88, 0.13), (0.2 * s, 0.76, 0.13)], 0.01, "ferro_batido", 6)
        tubo([(-0.2, 0.88, 0.06 * s), (0.2, 0.88, 0.06 * s)], 0.008, "ferro_batido", 6)
    torneado((0, 0.888, 0), [(0, 0), (0.08, 0.002), (0.135, 0.03), (0.155, 0.075), (0.145, 0.12), (0.125, 0.145), (0.145, 0.165), (0.135, 0.168), (0.115, 0.148), (0.13, 0.12), (0.12, 0.09), (0, 0.09)], "barro", 32, None, 50)
    for k in range(4):
        x = -0.17 + 0.11 * k
        torneado((x, 0.05 + 0.05 * (k % 2), 0.0), [(0, -0.22), (0.04, -0.22), (0.045, 0), (0.04, 0.22), (0, 0.22)], "viga", 9, girar("X", 90), 40)
    return g


def ervas():
    """Molhos de ervas secando num varão de madeira. O varão fica na altura zero."""
    g = Grupo("ervas")
    viga((-0.95, 0, 0), (0.95, 0, 0), 0.025, 0.025, "viga", 0.005)
    for s in (-0.8, 0.8):
        tubo([(s, 0.0, 0), (s, 0.02, 0), (s, 0.66, 0)], 0.005, "estopa", 5)
    for k in range(7):
        x = -0.78 + 0.26 * k
        tubo([(x, 0.01, 0), (x, -0.07, 0.01)], 0.006, "estopa", 5)
        bm = bmesh.new()
        uv = bm.loops.layers.uv.verify()
        for _ in range(46):
            a, abre, h = sorte.random() * math.tau, sorte.uniform(0.02, 0.16), sorte.uniform(0.16, 0.34)
            c, s_ = math.cos(a), math.sin(a)
            t = 0.009
            p = [(x - s_ * t * 0.4, -0.07, c * t * 0.4), (x + s_ * t * 0.4, -0.07, -c * t * 0.4), (x + c * abre * 0.6 + s_ * t, -0.07 - h * 0.6, s_ * abre * 0.6 - c * t), (x + c * abre, -0.07 - h, s_ * abre), (x + c * abre * 0.6 - s_ * t, -0.07 - h * 0.6, s_ * abre * 0.6 + c * t)]
            f = bm.faces.new([bm.verts.new(ponto(*q)) for q in p])
            for laco, v in zip(f.loops, (0.0, 0.0, 0.55, 0.9, 0.55)):
                laco[uv].uv = (0.5, v)
        g.juntar(bm, "erva_seca", uv_pronto=True)
    return g


def prateleira_da_casa():
    """Duas tábuas na parede com potes de barro, tigelas e panos dobrados."""
    g = Grupo("prateleira_da_casa")
    for y in (0.0, 0.42):
        caixa(-0.75, 0.75, y, y + 0.035, 0.0, 0.26, "viga", 0.006, "x")
        for x in (-0.6, 0.6):
            viga((x, y - 0.16, 0.02), (x, y - 0.005, 0.2), 0.035, 0.03, "viga", 0.005)
    jarros = [(0.06, 0.16), (0.045, 0.2), (0.07, 0.12), (0.05, 0.17), (0.065, 0.14), (0.04, 0.22)]
    for i, (r, h) in enumerate(jarros):
        torneado((-0.62 + 0.17 * i, 0.455, 0.13), [(0, 0), (r * 0.6, 0), (r * 0.95, h * 0.3), (r, h * 0.55), (r * 0.6, h * 0.85), (r * 0.62, h * 0.95), (r * 0.75, h), (r * 0.6, h * 0.99), (r * 0.5, h * 0.88), (0, h * 0.8)], "barro", 24, None, 50)
    for i in range(4):
        torneado((-0.55, 0.035 + 0.022 * i, 0.13), [(0, 0), (0.04, 0), (0.085, 0.035), (0.092, 0.05), (0.085, 0.05), (0.04, 0.01), (0, 0.01)], "barro", 28, None, 50)
    for i in range(3):
        caixa(-0.3, 0.02, 0.036 + 0.036 * i, 0.069 + 0.036 * i, 0.03, 0.23, "linho_cru", 0.014)
    torneado((0.3, 0.035, 0.13), [(0, 0), (0.07, 0), (0.11, 0.06), (0.1, 0.13), (0.06, 0.17), (0.07, 0.19), (0.05, 0.19), (0, 0.15)], "barro", 28, None, 50)
    return g


def frontao():
    """O que fica em cima das oito colunas do templo (cenas S8 e S9): x = 0 no meio, z = 0 no eixo delas, y = 0 no alto dos capitéis."""
    g = Grupo("frontao")
    m = "marmore_polido"
    larga, frente, tras = 10.0, 0.62, -7.0
    for f, a, b in ((0.0, 0.0, 0.22), (0.04, 0.22, 0.46), (0.08, 0.46, 0.7)):
        caixa(-larga - f, larga + f, a, b, tras, frente + f, m, 0.01, "x")
    caixa(-larga, larga, 0.7, 1.24, tras, frente, "marmore_roxo", 0.0, "x")
    # Friso: guirlandas e medalhões dourados.
    n = 13
    passo = 2 * larga / n
    for i in range(n):
        x = -larga + passo * (i + 0.5)
        torneado((x, 0.99, frente), [(0.15, 0), (0.155, 0.02), (0.12, 0.03), (0.08, 0.02), (0.05, 0.04), (0, 0.05)], "ouro_velho", 20, girar("X", 90), 50)
        if i < n - 1:
            tubo([(x + 0.18 + (passo - 0.36) * k / 14, 1.08 - 0.22 * math.sin(math.pi * k / 14), frente + 0.045) for k in range(15)], 0.05, m, 8)
    y = 1.24
    x = -larga - 0.1
    while x < larga + 0.1:
        caixa(x, x + 0.13, y, y + 0.17, frente, frente + 0.2, m, 0.008)
        x += 0.25
    for f, a, b in ((0.06, 0.17, 0.25), (0.42, 0.25, 0.42), (0.5, 0.42, 0.52)):
        caixa(-larga - f, larga + f, y + a, y + b, tras, frente + f, m, 0.012, "x")
    base_, topo, meia = y + 0.52, y + 0.52 + 3.1, larga + 0.5
    # Tímpano, com um grande medalhão entre dois ramos.
    plano([(-meia, base_, frente - 0.1), (meia, base_, frente - 0.1), (0, topo, frente - 0.1)], m)
    torneado((0, base_ + 1.12, frente - 0.1), [(0.82, 0), (0.86, 0.08), (0.76, 0.14), (0.68, 0.1), (0.66, 0.05), (0, 0.05)], "ouro_velho", 40, girar("X", 90), 40)
    for k in range(16):
        a = math.tau * k / 16
        c, s_ = math.cos(a), math.sin(a)
        superficie(lambda u, v: (((0.2 + 0.4 * v) * c - (u - 0.5) * 0.16 * (1 - v) * s_), base_ + 1.12 + (0.2 + 0.4 * v) * s_ + (u - 0.5) * 0.16 * (1 - v) * c, frente - 0.03 + 0.05 * (1 - abs(2 * u - 1))), 2, 1, "ouro_velho", 0.2, 0.4)
    torneado((0, base_ + 1.12, frente - 0.06), [(0.2, 0), (0.18, 0.08), (0.1, 0.14), (0, 0.16)], "ouro_velho", 24, girar("X", 90), 60)
    for s in (-1, 1):
        for k in range(26):
            t = k / 25
            x = s * (1.2 + 5.2 * t)
            y2 = base_ + 0.42 + (0.75 - 0.72 * t) * 0.9 + 0.14 * math.sin(7 * t)
            for lado in (-1, 1):
                prefeito._folha_de_acanto((x, y2 + 0.02 * lado, frente - 0.12), s * lado * 0.5, 0.34 * (1 - 0.45 * t), 0.02, 0.09 * (1 - 0.4 * t), 0.05)
    for s in (-1, 1):
        for d, alto, fora in ((0.0, 0.16, 0.12), (0.15, 0.16, 0.34), (0.31, 0.12, 0.46)):
            viga((s * meia, base_ + d + 0.02, (tras + frente + fora) / 2), (0, topo + d + 0.02, (tras + frente + fora) / 2), frente + fora - tras, alto, m, 0.01)
        n = 34
        for k in range(1, n):
            t = k / n
            x = s * meia * (1 - t)
            caixa(x - 0.06, x + 0.06, base_ + (topo - base_) * t - 0.16, base_ + (topo - base_) * t - 0.02, frente, frente + 0.12, m, 0.0)
    # Enfeites nas três pontas.
    for x, y2, e in ((0, topo + 0.42, 1.25), (-meia + 0.2, base_ + 0.42, 0.9), (meia - 0.2, base_ + 0.42, 0.9)):
        for k in range(7):
            a = -1.2 + 0.4 * k
            prefeito._folha_de_acanto((x + 0.25 * e * math.sin(a) * 0.4, y2 + 0.05, frente), 0.0, e * (1 - 0.35 * abs(a)), 0.02, 0.12 * e, 0.12)
        caixa(x - 0.3 * e, x + 0.3 * e, y2 - 0.12, y2 + 0.08, frente - 0.3, frente + 0.2, m, 0.02)
    return g


def porta_do_templo():
    """Porta de bronze de duas folhas, com 2,8 m por 6,4, na moldura de mármore. A parede fica em z = 0."""
    g = Grupo("porta_do_templo")
    m, b = "marmore_polido", "bronze"
    for f, s in ((0.36, 0.1), (0.24, 0.16), (0.12, 0.22)):
        for lado in (-1, 1):
            x0, x1 = sorted((lado * 1.4, lado * (1.4 + f)))
            caixa(x0, x1, 0, 6.4, 0, s, m, 0.012, "y")
        caixa(-1.4 - f, 1.4 + f, 6.4, 6.4 + f, 0, s, m, 0.012, "x")
    for f, a, c in ((0.45, 6.78, 6.95), (0.6, 6.95, 7.07)):
        caixa(-1.4 - f, 1.4 + f, a, c, 0, f * 0.8, m, 0.015, "x")
    for lado in (-1, 1):
        x0, x1 = sorted((lado * 0.01, lado * 1.4))
        caixa(x0, x1, 0, 6.4, 0.02, 0.06, b, 0.0)
        for y0, y1 in ((0.2, 1.9), (2.1, 4.1), (4.3, 6.2)):
            for f, z in ((0.14, 0.09), (0.2, 0.115), (0.3, 0.09)):
                _moldura(x0 + f, x1 - f, y0 + f - 0.1, y1 - f + 0.1, 0.05, z, b)
        for k in range(5):
            for y in (0.1, 2.0, 4.2, 6.3):
                torneado((x0 + 0.15 + 0.27 * k, y, 0.055), [(0.045, 0), (0.038, 0.02), (0, 0.04)], "ouro_velho", 12, girar("X", 90), 60)
        x = lado * 0.3
        torneado((x, 3.1, 0.06), [(0.11, 0), (0.1, 0.04), (0.05, 0.08), (0, 0.09)], "ouro_velho", 20, girar("X", 90), 60)
        tubo([(x + 0.13 * math.sin(math.tau * k / 24), 2.95 - 0.13 * math.cos(math.tau * k / 24), 0.15) for k in range(25)], 0.018, "ouro_velho", 8)
    return g


def _moldura(x0, x1, y0, y1, z0, z1, material):
    e = 0.05
    for a, b, c, d in ((x0, x1, y0, y0 + e), (x0, x1, y1 - e, y1), (x0, x0 + e, y0 + e, y1 - e), (x1 - e, x1, y0 + e, y1 - e)):
        caixa(a, b, c, d, z0, z1, material, 0.006)


def vao_do_portico():
    """Um vão de 3,2 m do pórtico do jardim do palácio: arco de tijolo, cornija, telhado e a parede de trás com nicho e janela. De z = -13 a z = -9,6."""
    g = Grupo("vao_do_portico")
    t, m = "tijolo_velho", "marmore_polido"
    frente, meio, raio, nasce = -9.6, 1.6, 1.2, 2.55
    for lado in (-1, 1):
        x0, x1 = (0.0, 0.4) if lado < 0 else (2.8, 3.2)
        caixa(x0, x1, 0, 4.3, frente - 0.6, frente, t, 0.0)
        a, b = (0.0, 0.46) if lado < 0 else (2.74, 3.2)
        caixa(a, b, nasce - 0.12, nasce, frente - 0.63, frente + 0.05, m, 0.01)
        caixa(a, b, 0.0, 0.28, frente - 0.64, frente + 0.06, "travertino", 0.015)
    # Meia coluna na frente de cada pilar.
    for x in (0.0,):
        torneado((x, 0.28, frente + 0.06), [(0, 0), (0.24, 0), (0.25, 0.04), (0.23, 0.08), (0.19, 0.1), (0.21, 0.14), (0.17, 0.17), (0.165, 1.4), (0.145, 3.3), (0.16, 3.32), (0.145, 3.36), (0.2, 3.55), (0.24, 3.6), (0, 3.6)], m, 24, None, 35)
        caixa(x - 0.26, x + 0.26, 3.88, 3.98, frente - 0.1, frente + 0.33, m, 0.012)
    n = 18
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        c = [(meio - raio * math.cos(a), nasce + raio * math.sin(a)) for a in (a0, a1)]
        plano([(c[0][0], c[0][1], frente), (c[1][0], c[1][1], frente), (c[1][0], 4.3, frente), (c[0][0], 4.3, frente)], t)
        plano([(c[0][0], c[0][1], frente - 0.6), (c[1][0], c[1][1], frente - 0.6), (c[1][0], c[1][1], frente), (c[0][0], c[0][1], frente)], t)
        for r, s in ((0.0, 0.05), (0.14, 0.03)):
            q = [(meio - (raio + e) * math.cos(a), nasce + (raio + e) * math.sin(a), frente + s) for e, a in ((r, a0), (r, a1), (r + 0.12, a1), (r + 0.12, a0))]
            plano(q[::-1], m)
    for f, a, b in ((0.05, 3.98, 4.12), (0.12, 4.12, 4.22), (0.3, 4.22, 4.34), (0.36, 4.34, 4.42)):
        caixa(0, 3.2, a, b, frente - 0.6, frente + f, m, 0.0, "x")
    # Parede de trás: barra de mármore, reboco e um nicho pintado.
    z = -13.0
    plano([(0, 0, z), (3.2, 0, z), (3.2, 1.1, z), (0, 1.1, z)], "placas_de_marmore", [(0, 0), (3.2, 0), (3.2, 0.95), (0, 0.95)])
    plano([(0, 1.1, z), (3.2, 1.1, z), (3.2, 4.3, z), (0, 4.3, z)], "afresco_do_portico")
    prefeito.cornija("x", z, 1, 0, 3.2, 1.08, prefeito.BARRA_DE_CIMA)
    caixa(0, 3.2, 4.2, 4.3, z, frente - 0.6, "madeira_nobre", 0.0)
    # O andar de cima, recuado, com uma janela de frontão.
    for a, b, c, d in ((0, 0.95, 5.2, 9.0), (2.25, 3.2, 5.2, 9.0), (0.95, 2.25, 5.2, 5.75), (0.95, 2.25, 7.9, 9.0)):
        plano([(a, c, z), (b, c, z), (b, d, z), (a, d, z)], t)
    plano([(0.95, 5.75, z - 0.35), (2.25, 5.75, z - 0.35), (2.25, 7.9, z - 0.35), (0.95, 7.9, z - 0.35)], "breu")
    for s in (-1, 1):
        x = 1.6 + s * 0.65
        plano([(x, 5.75, z), (x, 5.75, z - 0.35), (x, 7.9, z - 0.35), (x, 7.9, z)][::s], t)
        caixa(min(x, x + s * 0.16), max(x, x + s * 0.16), 5.7, 7.95, z, z + 0.1, m, 0.01, "y")
        viga((1.6 + s * 1.0, 8.16, z + 0.12), (1.6, 8.56, z + 0.12), 0.26, 0.1, m, 0.01)
    caixa(0.7, 2.5, 5.6, 5.75, z, z + 0.18, m, 0.012, "x")
    caixa(0.6, 2.6, 7.95, 8.13, z, z + 0.22, m, 0.012, "x")
    for i in range(1, 4):
        caixa(0.95 + 0.325 * i - 0.02, 0.95 + 0.325 * i + 0.02, 5.75, 7.9, z - 0.22, z - 0.17, "viga", 0.0)
    for i in range(1, 5):
        caixa(0.95, 2.25, 5.75 + 0.43 * i - 0.02, 5.75 + 0.43 * i + 0.02, z - 0.22, z - 0.17, "viga", 0.0)
    for f, a, b in ((0.1, 8.8, 8.95), (0.28, 8.95, 9.08), (0.34, 9.08, 9.16)):
        caixa(0, 3.2, a, b, z, z + f, m, 0.0, "x")
    return g


def _verde(bm, camada, onde, normal, tamanho):
    base._ramo(bm, camada, ponto(*onde), Vector((normal[0], -normal[2], normal[1])).normalized(), tamanho)


def sebe():
    """Sebe de buxo aparada: 3,6 m por 1,1, com 0,75 de altura."""
    g = Grupo("sebe")
    caixa(-1.72, 1.72, 0, 0.62, -0.47, 0.47, "sombra_da_sebe", 0.0)
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for _ in range(1500):
        x, z, y = sorte.uniform(-1.76, 1.76), sorte.uniform(-0.5, 0.5), sorte.uniform(0.03, 0.66)
        q = sorte.random()
        if q < 0.42:
            onde, n = (x, 0.66 + sorte.uniform(-0.03, 0.03), z), (0, 1, 0)
        elif q < 0.85:
            onde, n = (x, y, 0.5 if q < 0.68 else -0.5), (0, 0.3, 1 if q < 0.68 else -1)
        else:
            onde, n = (1.76 if q < 0.93 else -1.76, y, z), (1 if q < 0.93 else -1, 0.3, 0)
        n = tuple(c + sorte.uniform(-0.45, 0.45) for c in n)
        _verde(bm, camada, onde, n, sorte.uniform(0.13, 0.2))
    g.juntar(bm, "cipreste", uv_pronto=True)
    return g


def _quarteirao(nome, larga, funda, andares, parede, por_andar, telhado_dele=True):
    """Prédio visto de longe: poucos triângulos, mas com vãos fundos, cornijas e telhado. A frente fica em z = 0, virada para +z."""
    g = Grupo(nome)
    alto = 3.1 * andares + 1.0
    passo = larga / por_andar
    ys = [0.0]
    for a in range(andares):
        y0 = 3.1 * a + 1.3
        plano([(0, ys[-1], 0), (larga, ys[-1], 0), (larga, y0, 0), (0, y0, 0)], parede)
        x = 0.0
        for k in range(por_andar):
            c, w = passo * (k + 0.5), 0.45
            plano([(x, y0, 0), (c - w, y0, 0), (c - w, y0 + 1.5, 0), (x, y0 + 1.5, 0)], parede)
            plano([(c - w, y0, -0.3), (c + w, y0, -0.3), (c + w, y0 + 1.5, -0.3), (c - w, y0 + 1.5, -0.3)], "breu")
            plano([(c - w, y0, 0), (c - w, y0, -0.3), (c - w, y0 + 1.5, -0.3), (c - w, y0 + 1.5, 0)], parede)
            plano([(c + w, y0, 0), (c + w, y0 + 1.5, 0), (c + w, y0 + 1.5, -0.3), (c + w, y0, -0.3)], parede)
            plano([(c - w, y0, 0), (c + w, y0, 0), (c + w, y0, -0.3), (c - w, y0, -0.3)], "travertino")
            caixa(c - w - 0.1, c + w + 0.1, y0 - 0.12, y0, 0, 0.1, "travertino", 0.0)
            if sorte.random() < 0.6:
                e = sorte.choice((-1, 1))
                caixa(min(c + e * w, c + e * (w + 0.42)), max(c + e * w, c + e * (w + 0.42)), y0, y0 + 1.48, 0.0, 0.05, "viga", 0.0)
            x = c + w
        plano([(x, y0, 0), (larga, y0, 0), (larga, y0 + 1.5, 0), (x, y0 + 1.5, 0)], parede)
        caixa(0, larga, y0 - 0.55, y0 - 0.42, 0, 0.12, "travertino", 0.0)
        ys.append(y0 + 1.5)
    plano([(0, ys[-1], 0), (larga, ys[-1], 0), (larga, alto, 0), (0, alto, 0)], parede)
    for x, s in ((0, 1), (larga, -1)):
        plano([(x, 0, -funda), (x, 0, 0), (x, alto, 0), (x, alto, -funda)][::s], parede)
    caixa(-0.15, larga + 0.15, alto, alto + 0.2, -funda, 0.35, "travertino", 0.0)
    if telhado_dele:
        telhado(-0.2, larga + 0.2, 0.55, alto + 0.2, -funda / 2, alto + 0.2 + funda * 0.17, 1)
    return g


def quarteirao_a():
    return _quarteirao("quarteirao_a", 9.4, 7.0, 4, "tijolo_velho", 4)


def quarteirao_b():
    return _quarteirao("quarteirao_b", 8.6, 7.0, 3, "reboco_claro", 3)


def quarteirao_c():
    return _quarteirao("quarteirao_c", 10.2, 7.0, 5, "reboco_ocre", 5)


def balaustre_do_patamar():
    """Parapeito de mármore de 2 m, com grade de pedra em xadrez. A frente fica em z = 0."""
    g = Grupo("balaustre_do_patamar")
    m = "marmore_polido"
    caixa(0, 2, 0, 0.16, -0.2, 0.02, m, 0.012, "x")
    caixa(0, 2, 0.9, 1.05, -0.24, 0.05, m, 0.02, "x")
    caixa(0, 0.14, 0.16, 0.9, -0.19, 0.0, m, 0.01, "y")
    for i in range(4):
        x0 = 0.14 + 0.465 * i
        for a, b in (((x0, 0.18), (x0 + 0.465, 0.88)), ((x0, 0.88), (x0 + 0.465, 0.18))):
            viga((a[0], a[1], -0.09), (b[0], b[1], -0.09), 0.06, 0.055, m, 0.006)
        caixa(x0 + 0.44, x0 + 0.49, 0.16, 0.9, -0.12, -0.06, m, 0.006, "y")
    return g


def tramo_da_cloaca():
    """Oito metros da Cloaca Máxima: parede de blocos, abóbada em aduelas e o passeio gasto. Cada pedra é uma peça."""
    g = Grupo("tramo_da_cloaca")
    p = "pedra_da_cloaca"

    def pedra(x0, x1, y0, y1, z0, z1, giro=None):
        d = lambda q: sorte.uniform(-q, q)
        caixa(x0 + 0.006, x1 - 0.006, y0 + 0.006, y1 - 0.006, z0 + d(0.012), z1 + d(0.018), p, 0.028, None, giro)
    # Parede do fundo, com a face em z = -2,8.
    y = -1.6
    fila = 0
    while y < 2.38:
        alto = 0.57
        x = -0.6 * (fila % 2)
        while x < 8:
            c = sorte.uniform(0.95, 1.35)
            pedra(max(x, 0), min(x + c, 8) if 8 - x - c > 0.3 else 8, y, y + alto, -3.25, -2.8)
            x += c if 8 - x - c > 0.3 else 9
        y += alto
        fila += 1
    # Abóbada: centro em y = 2,4, z = -0,55; elipse de 2,3 por 1,65.
    n = 11
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
        x = -0.5 * (k % 2)
        while x < 8:
            c = sorte.uniform(0.9, 1.3)
            x0, x1 = max(x, 0), (min(x + c, 8) if 8 - x - c > 0.3 else 8)
            r = 1 + sorte.uniform(-0.008, 0.012)
            q = [(-0.55 - 2.3 * r * math.cos(a), 2.4 + 1.65 * r * math.sin(a)) for a in (a0 + 0.004, a1 - 0.004)]
            f = [(-0.55 - 2.75 * math.cos(a), 2.4 + 2.1 * math.sin(a)) for a in (a0, a1)]
            bm = bmesh.new()
            v = [bm.verts.new(ponto(xx, yy, zz)) for xx in (x0 + 0.006, x1 - 0.006) for zz, yy in (q[0], q[1], f[1], f[0])]
            for face in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
                bm.faces.new([v[i] for i in face])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.028, segments=1, affect="EDGES")
            g.juntar(bm, p)
            x += c if 8 - x - c > 0.3 else 9
    # Fios de limo que escorrem nas juntas.
    for _ in range(26):
        x, topo = sorte.uniform(0.1, 7.9), sorte.uniform(0.2, 2.2)
        tubo([(x + 0.02 * math.sin(k * 1.7), topo - 0.09 * k, -2.785) for k in range(8)], sorte.uniform(0.006, 0.016), "limo", 5, 0.003)
    return g


def vao_da_catacumba():
    """2,3 m da parede da catacumba, com três sepulturas fechadas. A parede fica em z = 0 e olha para +z; x = 0 é o meio."""
    g = Grupo("vao_da_catacumba")
    from mathutils import noise
    nichos = [(y, y + 0.6) for y in (0.5, 1.3, 2.05)]

    def fundo(x, y):
        borda = 1.0
        for a, b in nichos:
            dx, dy = max(abs(x) - 0.92, 0), max(a - y, y - b, 0)
            borda = min(borda, math.hypot(dx, dy) / 0.03)
        cava = 1 - min(max(borda, 0), 1)
        n = noise.noise(Vector((x * 3.1, y * 3.1, 4.0))) * 0.03 + noise.noise(Vector((x * 11, y * 11, 1.0))) * 0.012
        q = min(1.15 - abs(x), 0.12) / 0.12  # as pontas casam com o vão vizinho
        golpe = 0.007 * math.sin(38 * (y + 0.35 * x) + 2 * math.sin(9 * x))
        return 0.012 + (n + golpe) * q - 0.1 * cava
    superficie(lambda u, v: (-1.15 + 2.3 * u, 2.72 * v, fundo(-1.15 + 2.3 * u, 2.72 * v)), 58, 68, "tufo", 2.3, 2.72)
    for i, (a, b) in enumerate(nichos):
        # Lajes ou telhas fechando, com a argamassa em volta.
        partes = 3 if i != 1 else 1
        w = 1.84 / partes
        for k in range(partes):
            x0 = -0.92 + w * k
            caixa(x0 + 0.012, x0 + w - 0.012, a + 0.012, b - 0.012, -0.08, 0.004 + sorte.uniform(-0.006, 0.004), "marmore_gasto" if partes == 1 else "telha_de_tumulo", 0.007)
        for k in range(partes + 1):
            x = -0.92 + w * k
            tubo([(x + 0.006 * math.sin(3 * j), a + 0.6 * j / 8, 0.0) for j in range(9)], 0.011, "argamassa", 6)
        for y in (a, b):
            tubo([(-0.92 + 1.84 * j / 20, y + 0.006 * math.sin(2.3 * j), 0.0) for j in range(21)], 0.013, "argamassa", 6)
    return g


def prato_de_barro():
    """Prato fundo de barro vermelho. O fundo fica na altura zero."""
    g = Grupo("prato_de_barro")
    torneado((0, 0, 0), [(0, 0.004), (0.055, 0.004), (0.058, 0), (0.066, 0.0), (0.07, 0.009), (0.11, 0.02), (0.13, 0.036), (0.128, 0.04), (0.122, 0.039), (0.104, 0.027), (0.07, 0.017), (0, 0.014)], "telha", 36, None, 50)
    return g


MODELOS = [prato_de_barro, casa_vazia, frontao, porta_do_templo, vao_do_portico, sebe, quarteirao_a, quarteirao_b, quarteirao_c, balaustre_do_patamar, tramo_da_cloaca, vao_da_catacumba, cama, fogareiro, ervas, prateleira_da_casa, tufo_de_capim, tufo_alto, estaca, arco_do_aqueduto, tramo_de_palacio, forro_de_palacio, trono, braseiro, coluna, janela_aberta, janela_meio_aberta, janela_fechada, janela_acesa, porta_de_predio, telhas, beira, cumeeira_de_telhas,
           calcamento, tocha, anfora, anfora_bojuda, chamine, viga_do_telhado, lampada_de_barro]


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pedidos = sys.argv[1:]
    for modelo in MODELOS:
        if not pedidos or modelo.__name__ in pedidos:
            prefeito.usar_sorte(modelo.__name__)
            mercado.usar_sorte(modelo.__name__)
            sorte.seed(modelo.__name__)
            gravar(modelo(), SAIDA)


if __name__ == "__main__":
    principal()
