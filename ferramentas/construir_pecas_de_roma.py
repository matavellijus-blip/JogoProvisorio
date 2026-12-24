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
from construir_casa import Grupo, caixa, gravar, plano, ponto, torneado, tubo
from construir_quartel import cumeeira, girar, telhado, viga

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "roma")

base.MATERIAIS.update({
    "janela_acesa": (None, 0.8, (1.0, 0.62, 0.28), 0.0),
    "ferro_batido": (None, 0.6, (0.12, 0.11, 0.105), 0.7),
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


MODELOS = [coluna, janela_aberta, janela_meio_aberta, janela_fechada, janela_acesa, porta_de_predio, telhas, beira, cumeeira_de_telhas,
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
