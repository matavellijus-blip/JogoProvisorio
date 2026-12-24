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


MODELOS = [casa_vazia, tramo_de_palacio, forro_de_palacio, trono, braseiro, coluna, janela_aberta, janela_meio_aberta, janela_fechada, janela_acesa, porta_de_predio, telhas, beira, cumeeira_de_telhas,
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
