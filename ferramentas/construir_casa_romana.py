"""Modela a casa de Nicóstrato (cena S2, "Sob o manto") e grava arte/modelos/cenario/casa_romana/*.gltf.
As medidas são as de scripts/casa_de_nicostrato.gd, em metros e nas coordenadas do Godot: x cresce para a direita da
tela, z cresce para a câmera, e o santo anda em z = 0. A casa é cortada em z = 1.7, como uma casa de bonecas.

Referências (as mesmas do roteiro da fase): em Óstia, do século III ao V, a casa vai da entrada ao vestíbulo e ao pátio
com pórtico, com poucas janelas para a rua (https://ostia-antica.org/dict/topics/houses/houses-intro.htm); paredes de
linhas vermelhas e verdes (https://ostia-antica.org/dict/topics/paintings/mols.htm).

As pinturas vêm de pintar_casa_romana.py; as paredes recebem no jogo os materiais de arte/materiais/casa_romana.
Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_casa_romana.py [nome do modelo ...]"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

import construir_casa as base
import construir_mercado as mercado
import construir_quartel as quartel
from construir_casa import Grupo, caixa, gravar, parede, plano, ponto, superficie, torneado, tubo
from construir_mercado import _pedra
from construir_quartel import girar, telhado, viga

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "casa_romana")

base.MATERIAIS.update({
    "afresco_claro": ("rough_plaster_broken", 3.4, (0.9, 0.86, 0.78), None),
    "afresco_do_patio": ("rough_plaster_broken", 3.4, (0.9, 0.86, 0.78), None),
    "afresco_do_nicho": ("rough_plaster_broken", 3.4, (0.9, 0.86, 0.78), None),
    "reboco_do_quarto": ("clay_plaster", 2.0, (0.6, 0.52, 0.42), None),
    "reboco_de_fora": ("rough_plaster_broken", 3.4, (0.86, 0.66, 0.42), None),
    "mosaico": ("mosaico", 1.2, (1, 1, 1), None),
    "chao_de_caco": ("red_plaster_weathered", 1.9, (0.62, 0.42, 0.34), None),
    "terra_do_corte": ("dirt_floor", 1.4, (0.3, 0.23, 0.17), None),
    "miolo_da_parede": ("rock_boulder_dry", 0.9, (0.2, 0.17, 0.145), None),
    "madeira_escura": ("rough_wood", 1.1, (0.42, 0.3, 0.22), "v"),
    "papiro": ("rough_linen", 0.5, (0.86, 0.76, 0.54), None),
    "ferro_velho": (None, 0.6, (0.17, 0.13, 0.11), 0.75),
    "faixa_azul": (None, 0.8, (0.2, 0.27, 0.33), 0.0),
})

FRENTE, BATENTE = 1.7, -0.8
PE_DIREITO, ANDAR_DE_CIMA = 3.3, 6.6
X_DO_PATIO, X_DO_CORREDOR, X_DO_QUARTO, X_DO_FIM = 5.0, 16.0, 19.5, 31.0
FUNDO_DO_VESTIBULO, PORTICO, FUNDO_DO_PATIO, FUNDO_DO_CORREDOR, FUNDO_DO_QUARTO = -2.6, -2.3, -4.6, -1.5, -3.3
X_DO_POCO, X_DA_MESA, X_DA_JANELA, X_DOS_GEMEOS = 11.4, 14.0, 24.2, 28.5
sorte = random.Random(5)


def usar_sorte(nome):
    mercado.usar_sorte(nome)
    sorte.seed(nome)


class Virado:
    """O que for feito dentro dele gira em volta da vertical e muda de lugar."""

    def __init__(self, graus, x=0.0, y=0.0, z=0.0):
        self.matriz = Matrix.Translation(ponto(x, y, z)) @ girar("Z", graus)

    def __enter__(self):
        self.bm = base._grupo.bm
        self.ja = len(self.bm.verts)

    def __exit__(self, *_):
        self.bm.verts.ensure_lookup_table()
        bmesh.ops.transform(self.bm, matrix=self.matriz, verts=self.bm.verts[self.ja:])


# ---------------------------------------------------------------- rua

def pedras_da_rua():
    """O mesmo basalto do mercado, agora em uma rua que vai para o fundo da tela."""
    g = Grupo("pedras_da_rua")
    passo, x0, x1, z0, z1 = 0.66, -14.3, -1.25, -40.0, 6.2
    linhas, colunas = range(int((z1 - z0) / passo / 0.86) + 3), range(int((x1 - x0) / passo) + 3)
    pontos = {(i, j): (x0 + (i - 1 + 0.5 * (j % 2)) * passo + sorte.uniform(-0.2, 0.2), z0 + (j - 1) * passo * 0.86 + sorte.uniform(-0.18, 0.18)) for i in colunas for j in linhas}
    for (i, j), meio in pontos.items():
        vizinhos = [pontos[k] for k in ((i + a, j + b) for a in range(-2, 3) for b in range(-2, 3) if a or b) if k in pontos]
        cantos = mercado._celula(meio, vizinhos, sorte.uniform(0.009, 0.017))
        cantos = [(min(max(x, x0), x1), min(z, z1)) for x, z in cantos]
        if len(cantos) < 3 or max(c[0] for c in cantos) - min(c[0] for c in cantos) < 0.1 or max(c[1] for c in cantos) - min(c[1] for c in cantos) < 0.1:
            continue
        g.usar("trecho_%d" % min(max(int((meio[1] - z0) / 11.6), 0), 3))
        mercado.assentar(cantos, 0.0)
    return g


def calcadas_da_rua():
    g = Grupo("calcadas_da_rua")
    # A terra entre as pedras, e o terreno do outro lado do muro.
    plano([(-15.6, -0.035, 6.2), (0.0, -0.035, 6.2), (0.0, -0.035, -46), (-15.6, -0.035, -46)], "entre_pedras")
    plano([(-60, 0.0, 6.2), (-15.7, 0.0, 6.2), (-15.7, 0.0, -60), (-60, 0.0, -60)], "entre_pedras")
    for x0, x1, fio in ((-1.02, -0.2, -1.22), (-15.5, -14.55, -14.52)):
        z = -40.0
        while z < 6.0:
            l = min(sorte.uniform(0.7, 1.2), 6.0 - z)
            meio = (x0 + x1) / 2 + sorte.uniform(-0.1, 0.1)
            for a, b in ((x0, meio), (meio, x1)):
                caixa(a + 0.005, b - 0.005, -0.06, 0.018 + sorte.uniform(-0.006, 0.003), z + 0.006, z + l - 0.006, "travertino", 0.012, giro=girar("Y", sorte.uniform(-0.4, 0.4)))
            caixa(fio, fio + 0.2, -0.1, 0.024 + sorte.uniform(-0.007, 0.003), z + 0.006, z + l - 0.006, "travertino", 0.022, giro=girar("Z", sorte.uniform(-0.4, 0.4)))
            z += l
    return g


def muro_da_rua():
    """O muro baixo do outro lado, com a capa de telhas."""
    g = Grupo("muro_da_rua")
    parede("z", -15.75, -40.0, 6.0, 0, 2.3, 0.5, "reboco_de_fora")
    caixa(-15.52, -15.485, 0, 0.55, -40, 6.0, "vermelho")
    caixa(-16.08, -15.42, 2.3, 2.37, -40, 6.0, "arco_de_tijolo", 0.01)
    with Virado(90, -15.75, 0, 0):
        telhado(-6.0, 40.0, 0.4, 2.4, 0.0, 2.58, 1)
        telhado(-6.0, 40.0, -0.4, 2.4, 0.0, 2.58, -1)
        quartel.cumeeira(-6.0, 40.0, 2.62, 0.0)
    return g


# ---------------------------------------------------------------- partes que se repetem

def _corte(x0, x1, y0, y1, material="miolo_da_parede", z=FRENTE):
    """Face da parede cortada: o miolo de argamassa e pedra, com a beira de tijolo."""
    plano([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], material)


def _divisoria(x, esquerda, direita, fundo, alto=PE_DIREITO):
    """Parede atravessada, com o vão do lado da câmera. As duas caras podem ter pinturas diferentes."""
    for cara, m in ((-1, esquerda), (1, direita)):
        xx = x + 0.15 * cara
        for z0, z1, y0 in ((fundo, BATENTE, 0.0), (BATENTE, FRENTE, 2.35)):
            c = [(xx, y0, z1), (xx, y0, z0), (xx, alto, z0), (xx, alto, z1)]
            plano(c[::-1] if cara < 0 else c, m)
    _corte(x - 0.15, x + 0.15, 2.35, alto)
    # Batente e verga de madeira, com a soleira de pedra.
    for a, b in ((x - 0.2, x - 0.13), (x + 0.13, x + 0.2)):
        caixa(a, b, 0.0, 2.35, BATENTE - 0.13, BATENTE + 0.02, "madeira_escura", 0.012, "y")
        caixa(a, b, 2.25, 2.42, BATENTE - 0.13, FRENTE + 0.01, "madeira_escura", 0.012, "z")
    caixa(x - 0.14, x + 0.14, 0.0, 2.35, BATENTE - 0.1, BATENTE - 0.01, "madeira_escura", 0.006, "y")
    caixa(x - 0.14, x + 0.14, 2.3, 2.36, BATENTE - 0.1, FRENTE, "madeira_escura", 0.0, "z")
    caixa(x - 0.21, x + 0.21, -0.1, 0.012, BATENTE - 0.13, FRENTE, "travertino", 0.012)


def _parede_da_camera(x0, x1, alto, material):
    """O lado da câmera: um plano virado para dentro, que a câmera de fora não vê."""
    z = FRENTE - 0.02
    plano([(x1, 0, z), (x0, 0, z), (x0, alto, z), (x1, alto, z)], material)


def _teto(x0, x1, fundo, passo=0.62):
    """Vigas e tábuas por baixo; na frente, a laje cortada."""
    plano([(x0, PE_DIREITO, fundo), (x1, PE_DIREITO, fundo), (x1, PE_DIREITO, FRENTE), (x0, PE_DIREITO, FRENTE)], "porta_velha", [(z, x) for x, z in ((x0, fundo), (x1, fundo), (x1, FRENTE), (x0, FRENTE))])
    n = max(round((x1 - x0) / passo), 1)
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        a = sorte.uniform(-0.008, 0.008)
        viga((x, PE_DIREITO - 0.085 + a, fundo - 0.05), (x, PE_DIREITO - 0.085 + a, FRENTE - 0.03), 0.13 + sorte.uniform(-0.01, 0.012), 0.17, "madeira_escura", 0.014)
    caixa(x0, x1, PE_DIREITO, PE_DIREITO + 0.05, FRENTE - 0.03, FRENTE + 0.012, "madeira_escura", 0.006, "x")
    _corte(x0, x1, PE_DIREITO + 0.05, PE_DIREITO + 0.25, z=FRENTE + 0.004)


def _chao(x0, x1, z0, z1, material, y=0.004):
    plano([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], material)


def porta_de_quarto(x, z, aberta=0.0):
    """Porta de tábuas de um quarto da casa, com moldura."""
    for s in (-1, 1):
        a, b = sorted((x + s * 0.44, x + s * 0.57))
        caixa(a, b, 0, 2.16, z - 0.06, z + 0.05, "madeira_escura", 0.012, "y")
    caixa(x - 0.63, x + 0.63, 2.1, 2.25, z - 0.06, z + 0.07, "madeira_escura", 0.014, "x")
    caixa(x - 0.6, x + 0.6, -0.04, 0.025, z - 0.05, z + 0.16, "travertino", 0.012)
    plano([(x - 0.45, 0.02, z + 0.004), (x + 0.45, 0.02, z + 0.004), (x + 0.45, 2.12, z + 0.004), (x - 0.45, 2.12, z + 0.004)], "breu")
    if aberta:
        return
    for s in (-1, 1):
        for i in range(3):
            a = x + s * (0.012 + i * 0.142)
            a, b = sorted((a, a + s * 0.137))
            caixa(a, b, 0.03, 2.1, z + 0.008, z + 0.03, "porta_velha", 0.004, "y")
        a, b = sorted((x + s * 0.02, x + s * 0.43))
        for y in (0.35, 1.05, 1.8):
            caixa(a, b, y - 0.05, y + 0.05, z + 0.028, z + 0.05, "madeira_escura", 0.006, "x")
            for k in range(3):
                torneado((x + s * (0.08 + k * 0.145), y, z + 0.05), [(0.013, 0), (0.01, 0.007), (0, 0.009)], "bronze", 8, girar("X", 90), 80)
        torneado((x + s * 0.06, 1.2, z + 0.055), [(0.032, 0.0), (0.04, 0.005), (0.032, 0.01), (0.026, 0.005), (0.032, 0)], "bronze", 16, girar("X", 90), 80)


# ---------------------------------------------------------------- vestíbulo

def fachada():
    """A frente da casa, para a rua: reboco ocre, barra vermelha e o portal de travertino."""
    g = Grupo("fachada")
    parede("z", 0.0, -10.4, BATENTE - 0.2, 0, PE_DIREITO + 0.25, 0.4, "reboco_de_fora", [(-4.6, -4.1, 2.1, 2.7)])
    caixa(-0.2, 0.2, 2.55, PE_DIREITO + 0.25, BATENTE - 0.2, FRENTE - 0.004, "reboco_de_fora")
    _corte(-0.2, 0.2, 2.55, PE_DIREITO + 0.25)
    caixa(-0.225, -0.19, 0, 0.95, -10.4, BATENTE - 0.24, "vermelho")
    # Janelinha com grade.
    for a, b, c, d in ((-4.68, -4.02, 2.02, 2.1), (-4.68, -4.02, 2.7, 2.78)):
        caixa(-0.25, -0.1, c, d, a, b, "travertino", 0.01)
    for z in (-4.47, -4.35, -4.23):
        caixa(-0.13, -0.108, 2.1, 2.7, z - 0.011, z + 0.011, "ferro_velho", 0.004, "y")
    plano([(0.0, 2.1, -4.6), (0.0, 2.1, -4.1), (0.0, 2.7, -4.1), (0.0, 2.7, -4.6)], "breu")
    # Portal: ombreira com molduras, verga e cornija.
    for f, a, b in ((0.0, BATENTE - 0.21, BATENTE), (0.035, BATENTE - 0.17, BATENTE - 0.05)):
        caixa(-0.3 - f, 0.28, 0.0, 2.37, a, b, "travertino", 0.014, "y")
    caixa(-0.36, 0.3, 0.0, 0.22, BATENTE - 0.26, BATENTE + 0.02, "travertino", 0.02)
    caixa(-0.31, 0.29, 2.35, 2.56, BATENTE - 0.21, FRENTE + 0.004, "travertino", 0.014, "z")
    caixa(-0.36, 0.3, 2.56, 2.62, BATENTE - 0.27, FRENTE + 0.006, "travertino", 0.012, "z")
    caixa(-0.43, 0.3, 2.62, 2.7, BATENTE - 0.34, FRENTE + 0.008, "travertino", 0.016, "z")
    caixa(-0.62, 0.34, -0.12, 0.016, BATENTE - 0.12, FRENTE, "travertino", 0.014)
    # Beiral de vigas curtas.
    z = -10.2
    while z < FRENTE:
        viga((-0.5, PE_DIREITO + 0.2, z), (0.3, PE_DIREITO + 0.28, z), 0.09, 0.11, "madeira_escura", 0.008)
        z += 0.62
    return g


def vestibulo():
    g = Grupo("vestibulo")
    z = FUNDO_DO_VESTIBULO
    plano([(0.2, 0, z), (4.85, 0, z), (4.85, PE_DIREITO, z), (0.2, PE_DIREITO, z)], "afresco_claro")
    c = [(0.206, 0, BATENTE - 0.2), (0.206, 0, z), (0.206, PE_DIREITO, z), (0.206, PE_DIREITO, BATENTE - 0.2)]
    plano(c, "afresco_claro")
    plano([(0.206, 2.55, FRENTE), (0.206, 2.55, BATENTE - 0.2), (0.206, PE_DIREITO, BATENTE - 0.2), (0.206, PE_DIREITO, FRENTE)], "afresco_claro")
    _divisoria(X_DO_PATIO, "afresco_claro", "afresco_do_patio", FUNDO_DO_PATIO)
    _parede_da_camera(0.2, X_DO_PATIO - 0.15, PE_DIREITO, "afresco_claro")
    _chao(0.2, X_DO_PATIO - 0.14, z, FRENTE, "mosaico")
    _teto(-0.2, X_DO_PATIO + 0.15, z)
    # Bancos de pedra, para quem espera ser recebido.
    for k in range(3):
        a = 1.4 + k * 0.868
        caixa(a + 0.004, a + 0.862, 0.36, 0.46, z, z + 0.52, "travertino", 0.018)
    for x in (1.62, 2.7, 3.78):
        caixa(x - 0.1, x + 0.1, 0, 0.37, z + 0.03, z + 0.45, "travertino", 0.02)
        caixa(x - 0.13, x + 0.13, 0.3, 0.37, z + 0.02, z + 0.48, "travertino", 0.02)
    # Telhado de uma água, que cai para o pátio, e a parede do vizinho atrás.
    g.usar("telhado")
    with Virado(90, 0, 0, 0):
        # Girado: o x daqui é o -z da casa, e o z daqui é o x dela.
        telhado(-FRENTE - 0.02, 10.4, 5.35, PE_DIREITO + 0.24, -0.55, PE_DIREITO + 1.0, 1)
    plano([(-0.55, PE_DIREITO + 0.92, FRENTE), (-0.55, PE_DIREITO + 0.92, -10.4), (5.35, PE_DIREITO + 0.16, -10.4), (5.35, PE_DIREITO + 0.16, FRENTE)][::-1], "madeira_escura")
    _corte_do_telhado(-0.2, 5.0)
    return g


def _corte_do_telhado(x0, x1):
    z = FRENTE - 0.01
    def alto(x):
        return PE_DIREITO + 0.9 - (x + 0.55) / 5.9 * 0.76
    plano([(x0, PE_DIREITO + 0.2, z), (x1, PE_DIREITO + 0.2, z), (x1, alto(x1), z), (x0, alto(x0), z)], "breu")
    # A armação do telhado, com as ripas e a linha de baixo.
    viga((-0.5, alto(-0.5) - 0.02, z), (5.3, alto(5.3) - 0.02, z), 0.1, 0.13, "viga", 0.01)
    viga((x0, PE_DIREITO + 0.3, z), (x1, PE_DIREITO + 0.3, z), 0.1, 0.12, "viga", 0.01)
    for x in (0.0, 1.55, 3.1):
        viga((x, PE_DIREITO + 0.35, z), (x, alto(x) - 0.05, z), 0.09, 0.09, "viga", 0.01)


# ---------------------------------------------------------------- pátio

def _coluna(x, z, alto):
    """Coluna toscana de mármore gasto, em três tambores."""
    caixa(x - 0.24, x + 0.24, 0, 0.09, z - 0.24, z + 0.24, "marmore", 0.012)
    torneado((x, 0.09, z), [(0.225, 0), (0.235, 0.025), (0.222, 0.05), (0.195, 0.056), (0.19, 0.07), (0.172, 0.085)], "marmore", 32, None, 60)
    topo = alto - 0.16
    fuste = topo - 0.2 - 0.17
    cortes = [0.0, 0.36, 0.71, 1.0]
    for a, b in zip(cortes, cortes[1:]):
        def raio(t):
            return 0.17 - 0.028 * t ** 1.7
        passos = [a + (b - a) * k / 5 for k in range(6)]
        perfil = [(raio(a) - 0.005, a * fuste)] + [(raio(t), t * fuste + (0.006 if t == a else -0.006 if t == b else 0)) for t in passos] + [(raio(b) - 0.005, b * fuste)]
        torneado((x, 0.17, z), perfil, "marmore", 32, girar("Z", sorte.uniform(0, 360)), 70)
    y = 0.17 + fuste
    torneado((x, y, z), [(0.142, 0), (0.158, 0.008), (0.158, 0.026), (0.144, 0.034), (0.145, 0.07), (0.165, 0.082), (0.205, 0.12)], "marmore", 32, None, 60)
    caixa(x - 0.22, x + 0.22, y + 0.12, topo + 0.005, z - 0.22, z + 0.22, "marmore", 0.01)


def patio():
    g = Grupo("patio")
    a, b, fundo = X_DO_PATIO + 0.15, X_DO_CORREDOR - 0.15, FUNDO_DO_PATIO
    plano([(a, 0, fundo), (b, 0, fundo), (b, PE_DIREITO, fundo), (a, PE_DIREITO, fundo)], "afresco_do_patio")
    # Portas dos quartos da casa, atrás do pórtico.
    for x, aberta in ((6.9, 0), (10.2, 0), (12.6, 1)):
        porta_de_quarto(x, fundo, aberta)
    _parede_da_camera(a, b, PE_DIREITO, "afresco_do_patio")
    z = FRENTE - 0.02
    plano([(b, PE_DIREITO, z), (a, PE_DIREITO, z), (a, ANDAR_DE_CIMA, z), (b, ANDAR_DE_CIMA, z)], "reboco_claro")
    # Lajes do pátio aberto e, debaixo do pórtico, o chão de caco de telha.
    _chao(a, b, fundo, PORTICO - 0.24, "chao_de_caco", 0.012)
    g.usar("lajes")
    z = PORTICO + 0.26
    while z < FRENTE - 0.01:
        fim = min(z + sorte.uniform(0.52, 0.74), FRENTE)
        if FRENTE - fim < 0.3:
            fim = FRENTE
        x = a - 0.1
        while x < b + 0.05:
            l = sorte.uniform(0.6, 1.15)
            ate = min(x + l, b + 0.1)
            if b + 0.1 - ate < 0.3:
                ate = b + 0.1
            caixa(x + 0.005, ate - 0.005, -0.1, 0.006 + sorte.uniform(-0.006, 0.004), z + 0.005, fim - 0.005, "travertino", 0.012, giro=girar("X", sorte.uniform(-0.3, 0.3)))
            x = ate
        z = fim
    # O degrau do pórtico, com a canaleta da chuva.
    x = a - 0.1
    while x < b:
        ate = min(x + sorte.uniform(0.9, 1.5), b + 0.1)
        caixa(x + 0.004, ate - 0.004, -0.1, 0.02 + sorte.uniform(-0.004, 0.003), PORTICO - 0.26, PORTICO + 0.25, "travertino", 0.014)
        x = ate
    _chao(a, b, PORTICO, FRENTE, "terra_do_corte", -0.03)
    g.usar("portico")
    for x in (5.6, 8.6, 12.4, 15.4):
        _coluna(x, PORTICO, PE_DIREITO)
    # Viga mestra, barrotes e o assoalho do andar de cima.
    for za, zb in ((PORTICO - 0.19, PORTICO - 0.01), (PORTICO + 0.01, PORTICO + 0.19)):
        caixa(a - 0.1, b + 0.1, PE_DIREITO - 0.16, PE_DIREITO + 0.06, za, zb, "viga", 0.014, "x")
    x = a + 0.2
    while x < b:
        viga((x, PE_DIREITO + 0.13, fundo), (x, PE_DIREITO + 0.13, PORTICO + 0.3), 0.11, 0.14, "viga", 0.012)
        x += 0.52
    plano([(a, PE_DIREITO + 0.2, fundo), (b, PE_DIREITO + 0.2, fundo), (b, PE_DIREITO + 0.2, PORTICO + 0.24), (a, PE_DIREITO + 0.2, PORTICO + 0.24)], "porta_velha", [(q, p) for p, q in ((a, fundo), (b, fundo), (b, PORTICO + 0.24), (a, PORTICO + 0.24))])
    caixa(a - 0.1, b + 0.1, PE_DIREITO + 0.2, PE_DIREITO + 0.27, PORTICO - 0.1, PORTICO + 0.26, "viga", 0.01, "x")
    # Andar de cima.
    g.usar("andar_de_cima")
    janelas = (7.1, 10.5, 13.9)
    parede("x", PORTICO, a - 0.1, b + 0.1, PE_DIREITO + 0.27, ANDAR_DE_CIMA, 0.16, "reboco_claro", [(x - 0.42, x + 0.42, 4.35, 5.5) for x in janelas])
    caixa(a - 0.1, b + 0.1, PE_DIREITO + 0.27, 4.02, PORTICO + 0.075, PORTICO + 0.095, "vermelho")
    frente = PORTICO + 0.08
    for x, jeito in zip(janelas, (0, 1, 0)):
        for s in (-1, 1):
            p, q = sorted((x + s * 0.42, x + s * 0.35))
            caixa(p, q, 4.35, 5.5, PORTICO - 0.06, frente + 0.015, "viga", 0.008, "y")
            if jeito == 0 or s > 0:
                mercado._folha(x + s * 0.63, 4.35, 1.15, frente + 0.04, girar("Z", s * sorte.uniform(3, 13)))
            else:
                mercado._folha(x + s * 0.18, 4.35, 1.15, PORTICO, None)
        caixa(x - 0.52, x + 0.52, 4.27, 4.35, PORTICO - 0.06, frente + 0.09, "travertino", 0.012)
        caixa(x - 0.5, x + 0.5, 5.5, 5.62, PORTICO - 0.06, frente + 0.04, "viga", 0.01, "x")
        plano([(x - 0.42, 4.35, PORTICO - 0.05), (x + 0.42, 4.35, PORTICO - 0.05), (x + 0.42, 5.5, PORTICO - 0.05), (x - 0.42, 5.5, PORTICO - 0.05)], "breu")
    g.usar("telhado")
    telhado(a - 0.35, b + 0.6, PORTICO + 0.62, ANDAR_DE_CIMA + 0.02, FUNDO_DO_PATIO - 0.6, ANDAR_DE_CIMA + 1.0, 1)
    x = a
    while x < b + 0.4:
        viga((x, ANDAR_DE_CIMA - 0.08, PORTICO + 0.55), (x, ANDAR_DE_CIMA + 0.22, PORTICO - 0.5), 0.08, 0.1, "viga", 0.008)
        x += 0.55
    plano([(a - 0.3, ANDAR_DE_CIMA - 0.02, PORTICO + 0.6), (a - 0.3, ANDAR_DE_CIMA + 0.33, PORTICO - 0.6), (b + 0.5, ANDAR_DE_CIMA + 0.33, PORTICO - 0.6), (b + 0.5, ANDAR_DE_CIMA - 0.02, PORTICO + 0.6)], "porta_velha")
    return g


def poco():
    """Boca de poço de mármore, com os sulcos da corda, a armação e a roldana. Zero no chão, no meio do poço."""
    g = Grupo("poco")
    torneado((0, 0, 0), [(0.54, 0), (0.54, 0.06), (0.5, 0.075), (0.48, 0.1), (0.455, 0.13), (0.445, 0.36), (0.45, 0.58), (0.47, 0.62), (0.505, 0.65), (0.51, 0.7), (0.49, 0.725), (0.4, 0.725), (0.375, 0.7), (0.365, 0.6), (0.365, 0.2)], "marmore_gasto", 44, None, 50)
    for k in range(5):
        t = math.radians(62 + k * 14)
        tubo([(0.505 * math.cos(t), 0.66, 0.505 * math.sin(t)), (0.485 * math.cos(t), 0.728, 0.485 * math.sin(t)), (0.38 * math.cos(t), 0.722, 0.38 * math.sin(t)), (0.366 * math.cos(t), 0.64, 0.366 * math.sin(t))], 0.008, "miolo_da_parede", 6)
    plano([(0.37 * math.cos(-math.tau * k / 20), 0.3, 0.37 * math.sin(-math.tau * k / 20)) for k in range(20)], "agua")
    for s in (-1, 1):
        viga((s * 0.6, 0, -0.02), (s * 0.545, 1.78, -0.02), 0.09, 0.09, "viga", 0.012)
        viga((s * 0.56, 1.35, -0.02), (s * 0.3, 1.72, -0.02), 0.05, 0.05, "viga", 0.008)
    viga((-0.72, 1.76, -0.02), (0.72, 1.76, -0.02), 0.1, 0.1, "viga", 0.014)
    caixa(-0.02, 0.02, 1.52, 1.71, -0.07, -0.055, "ferro_velho", 0.004)
    caixa(-0.02, 0.02, 1.52, 1.71, 0.015, 0.03, "ferro_velho", 0.004)
    torneado((0, 1.54, -0.02), [(0, -0.025), (0.085, -0.025), (0.085, -0.016), (0.066, 0), (0.085, 0.016), (0.085, 0.025), (0, 0.025)], "madeira_escura", 22, girar("X", 90), 50)
    tubo([(0.07, 1.53, -0.02), (0.071, 1.2, -0.02), (0.07, 0.86, -0.02)], 0.011, "corda", 7)
    tubo([(-0.07, 1.53, -0.02), (-0.09, 1.1, 0.05), (-0.3, 0.76, 0.3), (-0.42, 0.72, 0.36), (-0.52, 0.45, 0.42), (-0.56, 0.05, 0.42), (-0.62, 0.018, 0.5)], 0.011, "corda", 7)
    for k in range(3):
        n = 26
        tubo([(-0.72 + (0.12 + 0.012 * k) * math.cos(math.tau * i / n), 0.018 + 0.019 * k, 0.54 + (0.11 + 0.01 * k) * math.sin(math.tau * i / n)) for i in range(n + 1)], 0.011, "corda", 6)
    return g


def altar_da_casa():
    """Nicho dos deuses da casa: moldura de estuque com um frontão, a pintura no fundo e um degrau. Zero na parede, no
    meio, com o piso do nicho em y = 1.1."""
    g = Grupo("altar_da_casa")
    plano([(-0.4, 1.1, 0.015), (0.4, 1.1, 0.015), (0.4, 1.85, 0.015), (-0.4, 1.85, 0.015)], "afresco_do_nicho", [(0, 0), (1, 0), (1, 1), (0, 1)])
    caixa(-0.52, 0.52, 1.02, 1.1, 0, 0.27, "marmore", 0.012)
    caixa(-0.47, 0.47, 0.97, 1.02, 0, 0.22, "marmore", 0.01)
    for s in (-1, 1):
        caixa(s * 0.36 - 0.05, s * 0.36 + 0.05, 0.8, 0.97, 0, 0.12, "marmore", 0.02)
        torneado((s * 0.43, 1.1, 0.17), [(0.045, 0), (0.05, 0.012), (0.036, 0.028), (0.032, 0.03), (0.027, 0.62), (0.036, 0.63), (0.036, 0.645), (0.045, 0.68), (0.048, 0.7), (0, 0.7)], "marmore", 18, None, 50)
        caixa(s * 0.43 - 0.035, s * 0.43 + 0.035, 1.1, 1.8, 0.0, 0.05, "marmore", 0.005)
    caixa(-0.52, 0.52, 1.8, 1.87, 0, 0.24, "marmore", 0.01)
    caixa(-0.55, 0.55, 1.87, 1.91, 0, 0.27, "marmore", 0.01)
    bm = bmesh.new()
    frente = [bm.verts.new(ponto(x, y, 0.21)) for x, y in ((-0.5, 1.91), (0.5, 1.91), (0.0, 2.13))]
    bm.faces.new(frente)
    base._grupo.juntar(bm, "vermelho")
    for s in (-1, 1):
        viga((s * 0.57, 1.915, 0.135), (0, 2.165, 0.135), 0.27, 0.05, "marmore", 0.008)
    return g


def mesa_de_trabalho():
    """Mesa de Nicóstrato. Zero no meio, no chão."""
    g = Grupo("mesa_de_trabalho")
    for k in range(4):
        caixa(-0.77, 0.77, 0.715, 0.76, -0.32 + k * 0.16 + 0.002, -0.32 + k * 0.16 + 0.158, "tabua_solta", 0.007, "x")
    for x in (-0.62, 0.62):
        caixa(x - 0.035, x + 0.035, 0.62, 0.715, -0.29, 0.29, "viga", 0.01, "z")
        for s in (-1, 1):
            viga((x * 1.07, 0, s * 0.27), (x, 0.66, s * 0.2), 0.06, 0.07, "viga", 0.012)
    viga((-0.64, 0.2, 0), (0.64, 0.2, 0), 0.04, 0.06, "viga", 0.008)
    for x in (-0.64, 0.64):
        viga((x, 0.2, -0.25), (x, 0.2, 0.25), 0.04, 0.05, "viga", 0.008)
    # Um rolo aberto, com as linhas escritas, e os fechados.
    g.usar("papeis")
    superficie(lambda u, v: (0.02 + 0.4 * u, 0.7655 + 0.05 * abs(2 * u - 1) ** 9, -0.13 + 0.26 * v + 0.01 * u), 30, 4, "papiro", 0.4, 0.26)
    for x in (0.02, 0.42):
        torneado((x, 0.79, 0.0), [(0, -0.145), (0.024, -0.145), (0.024, 0.145), (0, 0.145)], "papiro", 18, girar("X", 90) @ girar("Z", 0), 60)
        torneado((x, 0.79, 0.0), [(0, -0.175), (0.009, -0.175), (0.009, 0.175), (0, 0.175)], "madeira_escura", 10, girar("X", 90), 60)
    for coluna in (0.09, 0.24):
        for i in range(11):
            z, x = -0.105 + i * 0.02, coluna
            while x < coluna + 0.115:
                l = sorte.uniform(0.006, 0.024)
                caixa(x, min(x + l, coluna + 0.12), 0.7665, 0.7672, z - 0.0016, z + 0.0016, "cera")
                x += l + 0.005
    for x, y, z, a in ((0.6, 0.787, -0.08, 6), (0.655, 0.787, -0.07, -3), (0.63, 0.83, -0.08, 2)):
        torneado((x, y, z), [(0, -0.14), (0.026, -0.14), (0.026, 0.14), (0, 0.14)], "papiro", 16, girar("Z", a) @ girar("X", 90), 60)
        torneado((x, y, z), [(0.0275, -0.012), (0.0285, 0), (0.0275, 0.012)], "pano_vermelho", 14, girar("Z", a) @ girar("X", 90), 80)
    # Tinteiro e pena de caniço.
    torneado((-0.08, 0.76, -0.12), [(0, 0), (0.028, 0), (0.031, 0.008), (0.03, 0.045), (0.02, 0.052), (0.014, 0.052), (0.012, 0.03), (0, 0.03)], "bronze", 18, None, 50)
    tubo([(-0.075, 0.8, -0.118), (-0.03, 0.9, -0.16)], 0.004, "poste", 6)
    return g


def banqueta():
    """Banqueta de quem escreve. Zero no meio, no chão, com 48 cm."""
    g = Grupo("banqueta")
    caixa(-0.3, 0.3, 0.42, 0.48, -0.225, 0.225, "tabua_solta", 0.014, "x")
    for x in (-1, 1):
        for z in (-1, 1):
            viga((x * 0.27, 0, z * 0.2), (x * 0.23, 0.43, z * 0.165), 0.05, 0.05, "viga", 0.01)
        viga((x * 0.255, 0.17, -0.19), (x * 0.255, 0.17, 0.19), 0.03, 0.04, "viga", 0.006)
    return g


# ---------------------------------------------------------------- corredor e quarto

def corredor():
    g = Grupo("corredor")
    a, b, z = X_DO_CORREDOR + 0.15, X_DO_QUARTO - 0.15, FUNDO_DO_CORREDOR
    _divisoria(X_DO_CORREDOR, "afresco_do_patio", "afresco_claro", FUNDO_DO_PATIO)
    plano([(a, 0, z), (b, 0, z), (b, PE_DIREITO, z), (a, PE_DIREITO, z)], "afresco_claro")
    _parede_da_camera(a, b, PE_DIREITO, "afresco_claro")
    _chao(a - 0.02, b + 0.02, z, FRENTE, "mosaico")
    _teto(X_DO_CORREDOR - 0.15, X_DO_QUARTO, z)
    # Suporte de ferro com a lamparina: a luz fica em (16.8, 1.8, -1.2).
    tubo([(16.8, 1.98, z), (16.8, 1.98, z + 0.22), (16.8, 1.95, z + 0.28)], 0.009, "ferro_velho", 7)
    torneado((16.8, 1.98, z), [(0.04, 0), (0.035, 0.008), (0, 0.01)], "ferro_velho", 12, girar("X", 90), 60)
    for s in (-1, 1):
        tubo([(16.8, 1.95, z + 0.28), (16.8 + s * 0.05, 1.8, z + 0.28)], 0.003, "ferro_velho", 5)
    _lamparina(16.8, 1.76, z + 0.28)
    # Parede do andar de cima, vista do pátio.
    g.usar("andar_de_cima")
    xx = X_DO_CORREDOR - 0.15
    plano([(xx, PE_DIREITO, FUNDO_DO_PATIO), (xx, PE_DIREITO, FRENTE), (xx, ANDAR_DE_CIMA + 0.9, FRENTE), (xx, ANDAR_DE_CIMA + 0.9, FUNDO_DO_PATIO)], "reboco_claro")
    caixa(xx - 0.02, xx, PE_DIREITO + 0.27, 4.02, PORTICO + 0.1, FRENTE, "vermelho")
    for z0, z1 in ((-1.95, -1.85), (-1.05, -0.95)):
        caixa(xx - 0.04, xx + 0.02, 4.25, 5.55, z0, z1, "viga", 0.008, "y")
    for y0, y1 in ((4.22, 4.3), (5.5, 5.62)):
        caixa(xx - 0.07, xx + 0.02, y0, y1, -2.0, -0.9, "viga", 0.008, "z")
    plano([(xx - 0.006, 4.3, -1.85), (xx - 0.006, 4.3, -1.05), (xx - 0.006, 5.5, -1.05), (xx - 0.006, 5.5, -1.85)], "breu")
    # O que a faca cortou, daqui até o fim da tela.
    _corte(xx, X_DO_FIM + 9, PE_DIREITO + 0.25, ANDAR_DE_CIMA + 0.9)
    return g


def _lamparina(x, y, z, giro=0.0):
    """Lamparina de barro com bico, para uma chama. O bico fica 7 cm para o lado da câmera."""
    m = girar("Z", giro)
    torneado((x, y, z), [(0, 0), (0.03, 0), (0.052, 0.016), (0.054, 0.026), (0.042, 0.036), (0.034, 0.033), (0.012, 0.031), (0.008, 0.024), (0, 0.024)], "barro", 22, m, 50)
    bico = m @ Vector((0, -0.066, 0))
    torneado((x + bico.x, y + 0.004, z - bico.y), [(0, 0), (0.016, 0.002), (0.02, 0.014), (0.017, 0.026), (0.009, 0.027), (0, 0.018)], "barro", 14, None, 60)
    alca = [m @ Vector((0, 0.05 + 0.02 * math.sin(t), 0)) for t in (0.2, 1.2, 2.2, 3.0)]
    tubo([(x + p.x, y + 0.012 + 0.012 * k, z - p.y) for k, p in enumerate(alca)], 0.006, "barro", 7)


def quarto():
    """O quarto do fundo, que virou prisão: reboco nu, a janela alta com grade e um banco."""
    g = Grupo("quarto")
    a, b, fundo = X_DO_QUARTO + 0.15, X_DO_FIM, FUNDO_DO_QUARTO
    m = "reboco_do_quarto"
    jx, y0, y1 = X_DA_JANELA, 2.2, 2.85
    for x0, x1, baixo, alto in ((a, jx - 0.45, 0, PE_DIREITO), (jx + 0.45, b, 0, PE_DIREITO), (jx - 0.45, jx + 0.45, 0, y0 - 0.1), (jx - 0.45, jx + 0.45, y1, PE_DIREITO)):
        plano([(x0, baixo, fundo), (x1, baixo, fundo), (x1, alto, fundo), (x0, alto, fundo)], m)
    # O vão alarga para dentro, e o peitoril desce.
    f = fundo - 0.3
    dentro = [(jx - 0.45, y0 - 0.1, fundo), (jx + 0.45, y0 - 0.1, fundo), (jx + 0.45, y1, fundo), (jx - 0.45, y1, fundo)]
    fora = [(jx - 0.36, y0 + 0.03, f), (jx + 0.36, y0 + 0.03, f), (jx + 0.36, y1 - 0.04, f), (jx - 0.36, y1 - 0.04, f)]
    for k in range(4):
        j = (k + 1) % 4
        plano([dentro[k], dentro[j], fora[j], fora[k]], m)
    for i in range(4):
        x = jx - 0.27 + 0.18 * i
        torneado((x, y0 - 0.06, f + 0.1), [(0.0125, 0), (0.0125, 0.9)], "ferro_velho", 10)
    for y in (y0 + 0.2, y0 + 0.44):
        caixa(jx - 0.42, jx + 0.42, y - 0.014, y + 0.014, f + 0.085, f + 0.115, "ferro_velho", 0.004, "x")
    # Por fora, para o sol não entrar pela parede.
    g.usar("de_fora")
    parede("x", f - 0.02, a - 0.3, b + 9, 0, ANDAR_DE_CIMA, 0.02, "miolo_da_parede", [(jx - 0.38, jx + 0.38, y0, y1 - 0.02)])
    caixa(a - 0.3, b + 9, PE_DIREITO + 0.02, PE_DIREITO + 0.2, f, FRENTE - 0.03, "miolo_da_parede")
    g.usar("fixo")
    plano([(b, 0, fundo), (b, 0, FRENTE), (b, PE_DIREITO, FRENTE), (b, PE_DIREITO, fundo)], m)
    _corte(b, b + 9, -0.1, PE_DIREITO + 0.25)
    _parede_da_camera(a, b, PE_DIREITO, m)
    _divisoria(X_DO_QUARTO, "afresco_claro", m, fundo)
    _chao(a - 0.02, b, fundo, FRENTE, "chao_de_caco")
    _teto(X_DO_QUARTO, X_DO_FIM, fundo)
    viga((X_DO_QUARTO + 0.1, PE_DIREITO - 0.26, -0.9), (X_DO_FIM, PE_DIREITO - 0.26, -0.9), 0.2, 0.2, "madeira_escura", 0.02)
    # Anéis das correntes, chumbados na parede.
    for s in (-1, 1):
        x = X_DOS_GEMEOS + 1.5 * s
        caixa(x - 0.07, x + 0.07, 0.95, 1.09, fundo, fundo + 0.012, "ferro_velho", 0.004)
        for px, py in ((-0.05, 0.97), (0.05, 0.97), (-0.05, 1.07), (0.05, 1.07)):
            torneado((x + px, py, fundo + 0.012), [(0.009, 0), (0.007, 0.005), (0, 0.007)], "ferro_velho", 8, girar("X", 90), 80)
        n = 18
        tubo([(x + 0.016 * math.cos(math.tau * i / n), 1.035 + 0.02 * math.sin(math.tau * i / n), fundo + 0.03 + 0.002 * i / n) for i in range(n + 1)], 0.006, "ferro_velho", 7)
        tubo([(x + 0.042 * math.sin(math.tau * i / n), 0.985 + 0.042 * math.cos(math.tau * i / n), fundo + 0.045 + 0.022 * math.cos(math.tau * i / n)) for i in range(n + 1)], 0.0075, "ferro_velho", 8)
    # Riscos de quem contou os dias.
    for i in range(17):
        x, y = 30.2 + (i % 6) * 0.035, 1.62 - (i // 6) * 0.13
        plano([(x, y, fundo + 0.003), (x + 0.005, y, fundo + 0.003), (x + 0.012, y + 0.085, fundo + 0.003), (x + 0.007, y + 0.085, fundo + 0.003)], "marmore")
    return g


def resto_da_parede():
    """O pedaço da divisória do lado da câmera, que só aparece nas tomadas feitas dentro da casa."""
    g = Grupo("resto_da_parede")
    x, de, ate = X_DO_QUARTO, 0.5, 2.1
    plano([(x - 0.152, 0, de), (x - 0.152, 0, ate), (x - 0.152, PE_DIREITO, ate), (x - 0.152, PE_DIREITO, de)], "afresco_claro")
    plano([(x + 0.152, 0, ate), (x + 0.152, 0, de), (x + 0.152, PE_DIREITO, de), (x + 0.152, PE_DIREITO, ate)], "reboco_do_quarto")
    for a, b in ((x - 0.2, x - 0.13), (x + 0.13, x + 0.2)):
        caixa(a, b, 0.0, 2.35, de - 0.01, de + 0.13, "madeira_escura", 0.012, "y")
    caixa(x - 0.14, x + 0.14, 0.0, 2.35, de, de + 0.09, "madeira_escura", 0.006, "y")
    return g


def banco_do_quarto():
    """Banco comprido de tábuas grossas. Zero no meio, na parede."""
    g = Grupo("banco_do_quarto")
    for z0, z1 in ((0.0, 0.3), (0.305, 0.62)):
        caixa(-1.36, 1.36, 0.4, 0.47, z0 + 0.003, z1, "tabua_solta", 0.012, "x")
    for x in (-1.12, 0.0, 1.12):
        caixa(x - 0.045, x + 0.045, 0.32, 0.4, 0.03, 0.58, "viga", 0.01, "z")
        for z0, z1 in ((0.07, 0.03), (0.52, 0.57)):
            viga((x, 0, z1), (x, 0.36, z0), 0.075, 0.075, "viga", 0.014)
    viga((-1.12, 0.16, 0.3), (1.12, 0.16, 0.3), 0.045, 0.06, "viga", 0.01)
    return g


def bau():
    """Arca com cintas de ferro. Zero no meio, na parede."""
    g = Grupo("bau")
    for k in range(3):
        caixa(-0.55, 0.55, 0.05 + k * 0.168, 0.05 + k * 0.168 + 0.165, 0.5, 0.55, "porta_velha", 0.006, "x")
    for x in (-0.55, 0.51):
        caixa(x, x + 0.04, 0.05, 0.555, 0.05, 0.52, "porta_velha", 0.006, "z")
    caixa(-0.52, 0.52, 0.05, 0.1, 0.05, 0.52, "breu")
    for x in (-0.56, 0.46):
        for z in (0.03, 0.46):
            caixa(x, x + 0.1, 0, 0.555, z, z + 0.1, "viga", 0.012, "y")
    caixa(-0.6, 0.6, 0.555, 0.625, 0.02, 0.62, "porta_velha", 0.016, "x")
    for x in (-0.33, 0.33):
        caixa(x - 0.025, x + 0.025, 0.05, 0.56, 0.55, 0.557, "ferro_velho", 0.003)
        caixa(x - 0.025, x + 0.025, 0.56, 0.633, 0.01, 0.628, "ferro_velho", 0.004)
        for y in (0.12, 0.3, 0.48):
            torneado((x, y, 0.557), [(0.012, 0), (0.009, 0.006), (0, 0.008)], "ferro_velho", 8, girar("X", 90), 80)
    caixa(-0.06, 0.06, 0.4, 0.55, 0.55, 0.562, "ferro_velho", 0.004)
    caixa(-0.02, 0.02, 0.48, 0.63, 0.562, 0.574, "ferro_velho", 0.004)
    return g


def talha():
    """Talha de barro para água ou grão, com tampa de madeira. Zero no fundo, 68 cm."""
    g = Grupo("talha")
    torneado((0, 0, 0), [(0, 0), (0.11, 0), (0.125, 0.015), (0.16, 0.1), (0.205, 0.24), (0.222, 0.36), (0.205, 0.47), (0.16, 0.56), (0.13, 0.6), (0.128, 0.625), (0.15, 0.645), (0.152, 0.66), (0.12, 0.662), (0.11, 0.62)], "barro", 34, None, 50)
    for y, r in ((0.4, 0.2215), (0.425, 0.2175)):
        torneado((0, y, 0), [(r - 0.002, 0), (r + 0.003, 0.004), (r - 0.003, 0.01)], "barro", 34, None, 80)
    torneado((0, 0.66, 0), [(0, 0), (0.145, 0), (0.148, 0.012), (0.14, 0.02), (0.02, 0.022), (0.018, 0.045), (0.028, 0.055), (0, 0.06)], "tabua_solta", 26, None, 50)
    return g


def candeeiro():
    """Pé de lamparina de bronze, com três patas e o prato. O bico fica virado para a câmera."""
    g = Grupo("candeeiro")
    for k in range(3):
        t = math.radians(90 + 120 * k)
        c, s = math.cos(t), math.sin(t)
        tubo([(0.018 * c, 0.13, 0.018 * s), (0.07 * c, 0.12, 0.07 * s), (0.13 * c, 0.06, 0.13 * s), (0.15 * c, 0.012, 0.15 * s), (0.175 * c, 0.01, 0.175 * s)], 0.012, "bronze", 9, 0.009)
        torneado((0.175 * c, 0, 0.175 * s), [(0, 0), (0.017, 0.002), (0.019, 0.012), (0.01, 0.022), (0, 0.024)], "bronze", 12, None, 80)
    torneado((0, 0, 0), [(0, 0.1), (0.022, 0.11), (0.03, 0.135), (0.018, 0.16), (0.014, 0.2), (0.0115, 0.6), (0.0105, 1.06), (0.02, 1.075), (0.022, 1.09), (0.013, 1.1), (0.03, 1.135), (0.085, 1.165), (0.1, 1.17), (0.102, 1.18), (0.085, 1.18), (0, 1.176)], "bronze", 26, None, 45)
    _lamparina(0, 1.18, 0)
    return g


def vaso_com_louro():
    """Loureiro podado em um vaso de barro. Zero no chão, com 1,35 m."""
    g = Grupo("vaso_com_louro")
    torneado((0, 0, 0), [(0, 0), (0.17, 0), (0.175, 0.02), (0.215, 0.2), (0.245, 0.36), (0.275, 0.37), (0.28, 0.41), (0.265, 0.425), (0.24, 0.42), (0.225, 0.37), (0, 0.365)], "barro", 32, None, 45)
    torneado((0, 0.21, 0), [(0.217, 0), (0.224, 0.008), (0.22, 0.02)], "barro", 32, None, 80)
    torneado((0, 0.366, 0), [(0.228, 0), (0.12, 0.012), (0, 0.02)], "terra_do_corte", 18, None, 180)
    tubo([(0, 0.37, 0), (0.02, 0.62, 0.01), (-0.01, 0.9, 0)], 0.022, "viga", 8, 0.014)
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for i in range(7):
        a = math.tau * i / 7
        fim = (0.17 * math.cos(a), 0.86 + 0.09 * (i % 3), 0.17 * math.sin(a))
        tubo([(0.01, 0.66, 0), (fim[0] * 0.6, 0.78, fim[2] * 0.6), fim], 0.009, "viga", 5, 0.004)
        quartel._copa(bm, camada, fim, 0.17, 0.95, 70, (0.09, 0.15))
    quartel._copa(bm, camada, (0, 1.08, 0), 0.25, 0.95, 260, (0.09, 0.15))
    base._grupo.juntar(bm, "mata", uv_pronto=True)
    return g


def palha_do_chao():
    """Palha espalhada, mais junta perto do banco. No lugar certo da casa."""
    g = Grupo("palha_do_chao")
    for i in range(520):
        if i < 330:
            x, z = sorte.gauss(28.7, 0.85), -2.9 + abs(sorte.gauss(0, 0.55))
        else:
            x, z = sorte.uniform(22.0, 30.8), sorte.uniform(-3.2, 1.5)
        if not (21 < x < 30.95 and z < 1.6):
            continue
        l, t, y = sorte.uniform(0.05, 0.2), sorte.uniform(0, math.pi), sorte.uniform(0.006, 0.022)
        dx, dz = l * math.cos(t), l * math.sin(t)
        w = 0.0022
        nx, nz = -math.sin(t) * w, math.cos(t) * w
        q = [(x + nx, y, z + nz), (x + dx + nx, y + sorte.uniform(-0.004, 0.01), z + dz + nz), (x + dx - nx, y, z + dz - nz), (x - nx, y, z - nz)]
        n = (Vector(ponto(*q[1])) - Vector(ponto(*q[0]))).cross(Vector(ponto(*q[2])) - Vector(ponto(*q[0])))
        plano(q if n.z > 0 else q[::-1], "palha")
    return g


def terra():
    """O chão da casa e da rua, visto no corte: piso, entulho e terra com pedras."""
    g = Grupo("terra")
    z = FRENTE + 0.004
    _corte(-0.05, X_DO_FIM + 9, -6.0, -0.3, "terra_do_corte", z)
    _corte(-0.05, X_DO_FIM + 9, -0.32, -0.09, "miolo_da_parede", z + 0.002)
    for x0, x1, m in ((0.2, 4.95, "arco_de_tijolo"), (16.1, X_DO_FIM, "arco_de_tijolo")):
        x = x0
        while x < x1:
            l = min(sorte.uniform(0.27, 0.32), x1 - x)
            caixa(x + 0.004, x + l - 0.004, -0.09, -0.03, FRENTE - 0.05, z + 0.012, m, 0.005)
            x += l
        caixa(x0, x1, -0.03, 0.004, FRENTE - 0.05, z + 0.006, "marmore")
    for i in range(900):
        x, y = sorte.uniform(0, X_DO_FIM + 1), -0.1 - 1.7 * sorte.random() ** 1.8
        r = sorte.uniform(0.02, 0.075) * (1.25 if y > -0.32 else 1)
        _pedra(x, y, z - 0.012, r, "miolo_da_parede" if sorte.random() < 0.7 else "travertino")
    # Camadas de terra mais clara, cada uma com a sua ondulação.
    for y, m in ((-0.62, "travertino"), (-1.15, "miolo_da_parede")):
        x = 0.0
        while x < X_DO_FIM + 9:
            l = sorte.uniform(0.5, 1.4)
            a, b_ = y + 0.05 * math.sin(x * 0.9), y + 0.05 * math.sin((x + l) * 0.9)
            e = sorte.uniform(0.01, 0.045)
            plano([(x, a - e, z + 0.003), (x + l, b_ - e * 0.7, z + 0.003), (x + l * 0.98, b_ + e * 0.6, z + 0.003), (x, a + e * 0.4, z + 0.003)], m)
            x += l * sorte.uniform(1.0, 1.7)
    # O lado da rua: a face que dá para a câmera e a que dá para a casa cortada.
    plano([(-34, -6, 6.2), (0, -6, 6.2), (0, -0.05, 6.2), (-34, -0.05, 6.2)], "terra_do_corte")
    plano([(-0.05, -6, 6.2), (-0.05, -6, FRENTE), (-0.05, 0.0, FRENTE), (-0.05, 0.0, 6.2)], "terra_do_corte")
    return g


# ---------------------------------------------------------------- peças soltas

def porta():
    """Folha de porta: tábuas, travessas, cravos, a argola e a tranca. O eixo fica no zero; a folha vai de 0 a 1,3 em z e
    tem 2,2 de altura."""
    g = Grupo("porta")
    for i in range(6):
        a = i * 1.3 / 6
        caixa(-0.026, 0.026, 0.015, 2.2 - sorte.uniform(0, 0.006), a + 0.003, a + 1.3 / 6 - 0.003, "porta_velha", 0.007, "y")
    for y in (0.3, 1.1, 1.9):
        for s in (-1, 1):
            a, b = sorted((s * 0.026, s * 0.052))
            caixa(a, b, y - 0.075, y + 0.075, 0.02, 1.28, "madeira_escura", 0.01, "z")
            for k in range(6):
                for dy in (-0.035, 0.035):
                    torneado((s * 0.052, y + dy, (k + 0.5) * 1.3 / 6), [(0.016, 0), (0.013, 0.007), (0.006, 0.011), (0, 0.012)], "ferro_velho", 9, girar("Y", 90 * s), 80)
    for y in (0.3, 1.9):
        torneado((0, y - 0.07, -0.005), [(0, 0), (0.022, 0), (0.022, 0.14), (0, 0.14)], "ferro_velho", 12, None, 50)
    for s in (-1, 1):
        torneado((s * 0.027, 1.02 + 0.32, 1.16), [(0.045, 0), (0.042, 0.008), (0.018, 0.012), (0, 0.022)], "ferro_velho", 16, girar("Y", 90 * s), 50)
        n = 20
        tubo([(s * (0.05 + 0.012 * math.cos(math.tau * i / n)), 1.29 + 0.052 * math.cos(math.tau * i / n), 1.16 + 0.052 * math.sin(math.tau * i / n)) for i in range(n + 1)], 0.0065, "ferro_velho", 8)
    caixa(-0.075, -0.05, 0.8, 0.86, 0.75, 1.27, "madeira_escura", 0.008, "z")
    for z in (0.83, 1.1):
        caixa(-0.09, -0.05, 0.775, 0.885, z - 0.02, z + 0.02, "ferro_velho", 0.004)
    return g


def _anel(raio_a, raio_b, grosso, material="ferro_velho", voltas=14):
    """Elo oval ao longo de z."""
    tubo([(raio_b * math.cos(math.tau * i / voltas), 0, raio_a * math.sin(math.tau * i / voltas)) for i in range(voltas + 1)], grosso, material, 6)


def elo():
    """Elo da corrente, com 7,4 cm, para um passo de 5,2 cm. Zero no meio, ao longo de z."""
    g = Grupo("elo")
    _anel(0.031, 0.0155, 0.0052)
    return g


def algema():
    """Argola de ferro em volta do pulso, com a dobradiça e o fecho. Zero no meio; o braço passa por y."""
    g = Grupo("algema")
    torneado((0, 0, 0), [(0.042, -0.021), (0.047, -0.021), (0.049, -0.017), (0.049, 0.017), (0.047, 0.021), (0.042, 0.021), (0.042, -0.021)], "ferro_velho", 28, Matrix.Diagonal((0.95, 0.86, 1, 1)), 40)
    caixa(0.036, 0.062, -0.019, 0.019, -0.011, 0.011, "ferro_velho", 0.004)
    torneado((0.056, -0.024, 0), [(0, 0), (0.006, 0), (0.006, 0.048), (0, 0.048)], "ferro_velho", 9)
    torneado((-0.047, -0.021, 0), [(0, 0), (0.008, 0), (0.008, 0.042), (0, 0.042)], "ferro_velho", 10)
    n = 16
    tubo([(0.0, 0.017 * math.cos(math.tau * i / n), 0.052 + 0.014 * math.sin(math.tau * i / n)) for i in range(n + 1)], 0.0045, "ferro_velho", 7)
    return g


def lanca():
    """Lança de infantaria: ferro largo com alvado e o conto embaixo. Zero onde a mão segura."""
    g = Grupo("lanca")
    torneado((0, 0, 0), [(0.0135, -0.84), (0.0155, -0.5), (0.0155, 0.5), (0.0135, 1.02)], "poste", 12, None, 60)
    torneado((0, 0, 0), [(0, -0.95), (0.012, -0.88), (0.0175, -0.82), (0.0175, -0.77), (0.0145, -0.768)], "ferro_velho", 14, None, 50)
    torneado((0, 0, 0), [(0.0145, 0.96), (0.0185, 0.97), (0.017, 1.0), (0.012, 1.1)], "aco", 14, None, 50)
    bm = bmesh.new()
    perfil = [(1.07, 0.011, 0.009), (1.1, 0.026, 0.01), (1.14, 0.034, 0.01), (1.2, 0.031, 0.009), (1.29, 0.017, 0.006), (1.36, 0.0, 0.0)]
    aneis = [[bm.verts.new((sx * l, sy * e, y)) for sx, sy in ((1, 0), (0, 1), (-1, 0), (0, -1))] if l else [bm.verts.new((0, 0, y))] for y, l, e in perfil]
    for p, q in zip(aneis, aneis[1:]):
        for k in range(4):
            c = [p[k], p[(k + 1) % 4], q[(k + 1) % len(q)], q[k % len(q)]]
            bm.faces.new(list(dict.fromkeys(c)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    base._grupo.juntar(bm, "aco")
    for y in (-0.13, 0.13):
        torneado((0, y, 0), [(0.0155, -0.012), (0.018, -0.008), (0.018, 0.008), (0.0155, 0.012)], "couro", 14, None, 60)
    torneado((0, 0, 0), [(0.0165, -0.12), (0.0175, -0.115), (0.0175, 0.115), (0.0165, 0.12)], "couro", 14, None, 60)
    return g


def dado():
    """Dado de osso, com 1,6 cm, de quinas gastas e olhos em volta de um ponto. Zero embaixo."""
    g = Grupo("dado")
    m = 0.008
    caixa(-m, m, 0, 2 * m, -m, m, "osso", 0.0022)
    olhos = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}
    for n, giro in ((5, Matrix.Identity(4)), (2, girar("X", 180)), (1, girar("X", 90)), (6, girar("X", -90)), (3, girar("Y", 90)), (4, girar("Y", -90))):
        for a, b in olhos[n]:
            onde = Matrix.Translation(ponto(0, m, 0)) @ giro @ Matrix.Translation((a * 0.0042, b * 0.0042, m + 0.0001))
            torneado((0, 0, 0), [(0.0014, 0), (0, 0.0001)], "breu", 8, onde)
    return g


def bebe():
    """Bebê enrolado em faixas de linho, deitado ao longo de x, com a cabeça para +x. Zero nas mãos de quem o segura."""
    g = Grupo("bebe")

    def corpo(u, v):
        t = u * math.tau
        s = -0.215 + 0.35 * v
        r = 0.088 * math.sin(math.pi * min(0.06 + v * 0.83, 1)) ** 0.5 * (0.72 + 0.4 * v)
        faixa = 0.0035 * abs(math.sin(v * 21 + math.cos(t) * 1.4))
        return (s, 0.05 + (r + faixa) * 0.86 * math.sin(t), (r + faixa) * math.cos(t))
    superficie(lambda u, v: corpo(1 - u, v), 30, 46, "linho_do_bebe", 0.55, 0.36)
    # Cabeça de criança pequena, do corpo do menino, com o pano em volta.
    cabeca = mercado._enxugar(mercado._do_povo("menino", ("Rosto",)), 3400)
    topo = max(v.co.z for v in cabeca.verts)
    bmesh.ops.delete(cabeca, geom=[v for v in cabeca.verts if v.co.z < topo - 0.23], context="VERTS")
    meio = Vector((sum(v.co.x for v in cabeca.verts), sum(v.co.y for v in cabeca.verts), sum(v.co.z for v in cabeca.verts))) / len(cabeca.verts)
    # O rosto olha para +y no Blender: deita de costas, com o alto da cabeça para +x.
    deita = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    base._grupo.juntar(cabeca, "pele_do_bebe", matriz=Matrix.Translation(ponto(0.165, 0.075, 0)) @ girar("Y", -14) @ deita @ Matrix.Scale(0.62, 4) @ Matrix.Translation(-meio))

    def touca(u, v):
        t = math.radians(-138 + 276 * u) - math.pi / 2
        a = math.radians(1 + 125 * v)
        r = 0.077 + 0.0025 * math.sin(u * 19)
        return (0.15 + r * math.cos(a) * 1.22, 0.07 + r * math.sin(a) * math.sin(t) * 1.0, r * math.sin(a) * math.cos(t) * 0.93)
    superficie(lambda u, v: touca(1 - u, v), 26, 14, "linho_do_bebe", 0.3, 0.2)
    return g


base.MATERIAIS.update({
    "aco": (None, 0.38, (0.52, 0.52, 0.53), 1.0),
    "osso": (None, 0.5, (0.8, 0.72, 0.56), 0.0),
    "linho_do_bebe": ("rough_linen", 0.4, (0.86, 0.8, 0.7), None),
    "pele_do_bebe": (None, 0.6, (0.74, 0.52, 0.43), 0.0),
})

MODELOS = (pedras_da_rua, calcadas_da_rua, muro_da_rua, fachada, vestibulo, patio, poco, altar_da_casa, mesa_de_trabalho,
           banqueta, corredor, quarto, resto_da_parede, banco_do_quarto, bau, talha, candeeiro, vaso_com_louro, palha_do_chao, terra, porta, elo, algema,
           lanca, dado, bebe)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pedidos = sys.argv[1:]
    for modelo in MODELOS:
        if not pedidos or modelo.__name__ in pedidos:
            usar_sorte(modelo.__name__)
            gravar(modelo(), SAIDA)


if __name__ == "__main__":
    principal()
