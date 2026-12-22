"""Modela as ruas por onde o ônibus passa na cena 3, até a praça da catedral, e grava:
  - arte/modelos/cenario/cidade/*.gltf: chão, casas, prédios, árvores, carros e postes;
  - cenas/cidade.tscn: tudo no lugar, em peças soltas, para mudar no editor.
As medidas são as da planta da catedral, em metros: x cresce para leste e z para sul.

Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_cidade.py [--so-cena]
  --so-cena  refaz só o chão e a distribuição, sem gravar de novo os modelos das casas."""
import math
import os
import random
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

import construir_casa as base
from construir_casa import Grupo, caixa, gravar, janela, moldura, parede, plano, ponto, telhado, torneado, tubo
from construir_onibus import casco, deitado, para_frente, prisma

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "cidade")
CENA = os.path.join(base.RAIZ, "cenas", "cidade.tscn")
PASTA = "res://arte/modelos/cenario/cidade/"

base.MATERIAIS.update({
    "asfalto": ("clean_asphalt", 4.5, (1, 1, 1), None),
    "remendo": ("clean_asphalt", 3.0, (0.7, 0.7, 0.72), None),
    "passeio": ("concrete_pavement", 2.2, (0.9, 0.96, 1.0), None),
    "entrada": ("concrete_wall_008", 3.2, (0.8, 0.8, 0.8), None),
    "gramado": ("grass_ground", 3.1, (0.58, 1.0, 0.52), None),
    "gramado_2": ("leafy_grass", 4.3, (0.56, 0.94, 0.48), None),
    "gramado_3": ("grass_ground", 3.7, (0.68, 1.0, 0.56), None),
    "terra": ("leafy_grass", 2.6, (0.62, 0.5, 0.38), None),
    "tinta_branca": (None, 0.8, (0.62, 0.62, 0.6), 0.0),
    "tinta_amarela": (None, 0.8, (0.62, 0.45, 0.1), 0.0),
    "ripa_branca": ("white_maple_veneer", 1.2, (0.92, 0.93, 0.93), "u"),
    "ripa_creme": ("white_maple_veneer", 1.2, (0.85, 0.77, 0.6), "u"),
    "ripa_azul": ("white_maple_veneer", 1.2, (0.45, 0.55, 0.64), "u"),
    "ripa_verde": ("white_maple_veneer", 1.2, (0.47, 0.54, 0.43), "u"),
    "ripa_cinza": ("white_maple_veneer", 1.2, (0.55, 0.55, 0.54), "u"),
    "ripa_rosada": ("white_maple_veneer", 1.2, (0.6, 0.38, 0.33), "u"),
    "tijolo_claro": ("brick_wall_006", 3.0, (0.95, 0.9, 0.85), None),
    "tijolo_marrom": ("factory_brick", 1.5, (0.75, 0.68, 0.64), None),
    "tijolo_vermelho": ("red_brick_03", 1.3, (0.9, 0.8, 0.76), None),
    "telha_cinza": ("grey_roof_tiles_02", 1.6, (0.85, 0.85, 0.9), None),
    "telha_marrom_2": ("roof_slates_02", 2.0, (0.72, 0.58, 0.5), None),
    "telha_ardosia": ("roof_slates_03", 3.0, (0.72, 0.76, 0.82), None),
    "telha_escura": ("grey_roof_01", 6.0, (0.95, 0.9, 0.86), None),
    "telha_avermelhada": ("roof_slates_02", 2.0, (0.72, 0.42, 0.34), None),
    "laje": ("tarred_gravel", 2.2, (1, 1, 1), None),
    "laje_clara": ("concrete_floor_02", 3.0, (0.7, 0.69, 0.66), None),
    "cerca": ("weathered_planks", 2.0, (1, 0.95, 0.9), "v"),
    "poste": ("weathered_planks", 1.6, (0.8, 0.72, 0.65), "v"),
    "metal_cinza": (None, 0.45, (0.42, 0.43, 0.44), 0.7),
    "metal_escuro": (None, 0.5, (0.06, 0.065, 0.07), 0.4),
    "vitrine": (None, 0.08, (0.025, 0.03, 0.035), 0.0),
    "toldo_verde": ("hessian_230", 0.6, (0.13, 0.3, 0.2), None),
    "toldo_vinho": ("hessian_230", 0.6, (0.4, 0.1, 0.1), None),
    "pintura_azul": (None, 0.22, (0.06, 0.1, 0.17), 0.2),
    "pintura_prata": (None, 0.25, (0.5, 0.51, 0.52), 0.5),
    "pintura_vinho": (None, 0.22, (0.22, 0.03, 0.03), 0.2),
    "pintura_branca": (None, 0.25, (0.72, 0.72, 0.7), 0.0),
    "vidro_escuro": (None, 0.05, (0.02, 0.024, 0.028), 0.0),
    "rosa": ("FOLHAS", 1.0, (0.62, 0.72, 0.5), None),
})

# Alturas da planta: scripts/cidade.gd e scripts/catedral.gd usam as mesmas.
CHAO = -0.9
RUA = CHAO + 0.03
CALCADA = CHAO + 0.06
MEIO_FIO = CHAO + 0.15  # calçada dos quarteirões por onde ninguém anda na cena
LARGURA_DA_CALCADA = 4.0
QUADRAS = [
    (-150, -75, 68, 158), (-150, 91, 68, 67), (-150, 166, 68, 62), (-150, 236, 68, 59), (-150, 305, 68, 60),
    (-72, 91, 62, 67), (-72, 166, 62, 62), (-72, 236, 62, 59), (-72, 305, 62, 60),
    (-2, 91, 62, 67), (-2, 166, 62, 62), (-2, 236, 62, 59), (-2, 305, 62, 60),
    (-226, 166, 68, 62), (-226, 236, 68, 59), (-226, 305, 68, 60),
    (-302, 166, 68, 62), (-302, 236, 68, 59), (-302, 305, 68, 60),
    (-226, -75, 68, 158), (-226, 91, 68, 67),
]
sorte = random.Random(11)


# ---------------------------------------------------------------- casas (frente para +z, base em y = 0)

def quatro_aguas(x0, x1, z0, z1, y0, subida, material):
    """Telhado de quatro águas, com a cumeeira no lado mais comprido."""
    lx, lz = x1 - x0, z1 - z0
    recuo = min(lx, lz) / 2
    if lx >= lz:
        a, b = (x0 + recuo, y0 + subida, (z0 + z1) / 2), (x1 - recuo, y0 + subida, (z0 + z1) / 2)
        faces = [[(x0, y0, z1), (x1, y0, z1), b, a], [(x1, y0, z0), (x0, y0, z0), a, b], [(x1, y0, z1), (x1, y0, z0), b], [(x0, y0, z0), (x0, y0, z1), a]]
    else:
        a, b = ((x0 + x1) / 2, y0 + subida, z0 + recuo), ((x0 + x1) / 2, y0 + subida, z1 - recuo)
        faces = [[(x1, y0, z1), (x1, y0, z0), a, b], [(x0, y0, z0), (x0, y0, z1), b, a], [(x0, y0, z1), (x1, y0, z1), b], [(x1, y0, z0), (x0, y0, z0), a]]
    for cantos in faces:
        _agua(cantos, material)
        for p, q in zip(cantos, cantos[1:] + cantos[:1]):
            if abs(p[0] - q[0]) > 0.01 and abs(p[2] - q[2]) > 0.01:
                tubo([p, q], 0.07, material, 5)
    if abs(a[0] - b[0]) + abs(a[2] - b[2]) > 0.05:
        tubo([a, b], 0.08, material, 5)
    plano([(x0, y0 - 0.02, z0), (x1, y0 - 0.02, z0), (x1, y0 - 0.02, z1), (x0, y0 - 0.02, z1)], "ripa_branca")
    _beiral(x0, x1, z0, z1, y0)


def _agua(cantos, material):
    """Uma água do telhado, com as telhas acompanhando a beirada (os dois primeiros cantos)."""
    p, q = Vector(cantos[0]), Vector(cantos[1])
    ao_longo = (q - p).normalized()
    normal = (q - p).cross(Vector(cantos[2]) - p).normalized()
    acima = normal.cross(ao_longo)
    if acima.y < 0:
        acima = -acima
    plano(cantos, material, [((Vector(c) - p).dot(ao_longo) + p.x + p.z, (Vector(c) - p).dot(acima)) for c in cantos])


def _beiral(x0, x1, z0, z1, y):
    for a, b, c, d in ((x0 - 0.08, x1 + 0.08, z1, z1 + 0.1), (x0 - 0.08, x1 + 0.08, z0 - 0.1, z0), (x0 - 0.1, x0, z0, z1), (x1, x1 + 0.1, z0, z1)):
        caixa(a, b, y - 0.12, y + 0.02, c, d, "ripa_branca")


def duas_aguas_z(x0, x1, z0, z1, y0, subida, material, parede_mat):
    """Telhado com a cumeeira ao longo de z e a empena para a rua."""
    meio = (x0 + x1) / 2
    topo = y0 + subida
    _agua([(x1, y0, z1), (x1, y0, z0), (meio, topo, z0), (meio, topo, z1)], material)
    _agua([(x0, y0, z0), (x0, y0, z1), (meio, topo, z1), (meio, topo, z0)], material)
    tubo([(meio, topo, z0), (meio, topo, z1)], 0.07, material, 5)
    b = 0.35
    for z, para in ((z1 - b, 1), (z0 + b, -1)):
        s = subida * (1 - b / (meio - x0))
        cantos = [(x0 + b, y0 - 0.1, z), (x1 - b, y0 - 0.1, z), (x1 - b, y0 + subida * b / (meio - x0), z), (meio, topo - 0.05, z), (x0 + b, y0 + subida * b / (meio - x0), z)]
        plano(cantos if para > 0 else cantos[::-1], parede_mat)
    for z in (z0, z1):
        for lado in (-1, 1):
            tubo([(meio, topo - 0.06, z), (meio + lado * (meio - x0), y0 - 0.06, z)], 0.08, "ripa_branca", 4)
    for x in (x0, x1):
        a, c = sorted((x, x + (0.1 if x > meio else -0.1)))
        caixa(a, c, y0 - 0.12, y0 + 0.02, z0, z1, "ripa_branca")
    for x0b, x1b in ((x0, x0 + b), (x1 - b, x1)):
        plano([(x0b, y0 - 0.02, z0), (x1b, y0 - 0.02, z0), (x1b, y0 - 0.02, z1), (x0b, y0 - 0.02, z1)], "ripa_branca")


def corpo(x0, x1, z0, z1, alto, cor, tijolo=False):
    """Paredes de fora, em ripas deitadas ou tijolo, com o embasamento e os cantos."""
    caixa(x0, x1, 0.0, alto, z0, z1, cor, veio="x")
    caixa(x0 - 0.03, x1 + 0.03, -0.3, 0.3, z0 - 0.03, z1 + 0.03, "laje_clara" if tijolo else "tijolo_vermelho")
    if tijolo:
        return
    # Sombra de cada fiada de ripas.
    for y in np.arange(0.5, alto - 0.1, 0.22):
        caixa(x0 - 0.018, x1 + 0.018, y, y + 0.02, z0 - 0.018, z1 + 0.018, cor, veio="x")
    for x in (x0, x1):
        for z in (z0, z1):
            caixa(x - 0.06, x + 0.06, 0.3, alto, z - 0.06, z + 0.06, "ripa_branca")


def fileira(eixo, onde, para, centros, y, largura=1.1, alto=1.4, folhas=None):
    for c in centros:
        janela(eixo, onde, para, c - largura / 2, c + largura / 2, y, y + alto)
        if folhas:
            for s in (-1, 1):
                p, q = sorted((c + s * (largura / 2 + 0.1), c + s * (largura / 2 + 0.42)))
                a, b = sorted((onde, onde + para * 0.045))
                if eixo == "x":
                    caixa(p, q, y, y + alto, a, b, folhas, 0.008, "y")
                else:
                    caixa(a, b, y, y + alto, p, q, folhas, 0.008, "y")


def porta_da_frente(x, z, cor="porta"):
    caixa(x - 0.48, x + 0.48, 0.3, 2.4, z - 0.02, z + 0.05, cor, 0.01)
    moldura("x", z, 1, x - 0.48, x + 0.48, 0.3, 2.4, 0.12, 0.08)


def varanda(x0, x1, z0, z1, telha):
    caixa(x0, x1, 0.0, 0.3, z0, z1, "ripa_cinza", 0.01, "x")
    caixa((x0 + x1) / 2 - 0.8, (x0 + x1) / 2 + 0.8, 0.0, 0.15, z1, z1 + 0.35, "ripa_cinza", 0.01, "x")
    n = max(2, round((x1 - x0) / 2.2) + 1)
    for i in range(n):
        x = x0 + 0.12 + (x1 - x0 - 0.24) * i / (n - 1)
        caixa(x - 0.07, x + 0.07, 0.3, 2.6, z1 - 0.22, z1 - 0.08, "ripa_branca", 0.008)
    meio = (x0 + x1) / 2
    for a, b in ((x0 + 0.1, meio - 0.75), (meio + 0.75, x1 - 0.1)):
        if b - a > 0.4:
            caixa(a, b, 1.1, 1.17, z1 - 0.19, z1 - 0.1, "ripa_branca", 0.01)
            for x in np.arange(a + 0.1, b, 0.16):
                caixa(x - 0.018, x + 0.018, 0.36, 1.1, z1 - 0.165, z1 - 0.13, "ripa_branca")
    caixa(x0 - 0.05, x1 + 0.05, 2.6, 2.78, z1 - 0.25, z1 - 0.02, "ripa_branca")
    _agua([(x0 - 0.2, 2.76, z1 + 0.2), (x1 + 0.2, 2.76, z1 + 0.2), (x1 + 0.2, 3.35, z0), (x0 - 0.2, 3.35, z0)], telha)
    for x, giro in ((x0 - 0.2, 0), (x1 + 0.2, 1)):
        cantos = [(x, 2.7, z0), (x, 2.7, z1 + 0.2), (x, 2.78, z1 + 0.2), (x, 3.36, z0)]
        plano(cantos[::-1] if giro else cantos, "ripa_branca")
    plano([(x0 - 0.2, 2.7, z0), (x1 + 0.2, 2.7, z0), (x1 + 0.2, 2.7, z1 + 0.2), (x0 - 0.2, 2.7, z1 + 0.2)], "ripa_branca")


def chamine(x, z, y0, y1):
    caixa(x - 0.38, x + 0.38, y0, y1, z - 0.28, z + 0.28, "tijolo_vermelho")
    caixa(x - 0.45, x + 0.45, y1, y1 + 0.1, z - 0.35, z + 0.35, "laje_clara", 0.015)
    for d in (-0.16, 0.16):
        torneado((x + d, y1 + 0.1, z), [(0.11, 0), (0.09, 0.28), (0.07, 0.28), (0.07, 0.1), (0, 0.1)], "tijolo_marrom", 12)


def casa_de_empena(nome, cor, telha, folhas):
    """Dois andares, empena para a rua e varanda."""
    g = Grupo(nome)
    corpo(-3.9, 3.9, -5.0, 3.6, 5.6, cor)
    duas_aguas_z(-4.35, 4.35, -5.4, 4.0, 5.6, 3.3, telha, cor)
    varanda(-3.9, 3.9, 3.6, 5.4, telha)
    porta_da_frente(-2.0, 3.6)
    fileira("x", 3.6, 1, (0.6, 2.4), 0.95, folhas=None)
    fileira("x", 3.6, 1, (-2.2, 0, 2.2), 3.6, 1.0, 1.35, folhas)
    fileira("x", 3.65, 1, (0,), 6.4, 0.8, 1.0)
    for lado in (-1, 1):
        fileira("z", lado * 3.9, lado, (-3.4, -0.6, 2.0), 0.95)
        fileira("z", lado * 3.9, lado, (-3.4, -0.6, 2.0), 3.6)
    fileira("x", -5.0, -1, (-2.2, 2.2), 0.95)
    fileira("x", -5.0, -1, (-2.2, 0.4, 2.2), 3.6)
    chamine(2.2, -2.0, 5.5, 9.0)
    return g


def casa_colonial(nome, cor, telha, folhas, tijolo=False):
    """Dois andares, cumeeira paralela à rua, cinco janelas em cima."""
    g = Grupo(nome)
    corpo(-5.2, 5.2, -4.0, 4.0, 5.6, cor, tijolo)
    telhado(-5.6, 5.6, -4.45, 4.45, 5.6, 2.6, telha, "ripa_branca")
    for x, para in ((-5.2, -1), (5.2, 1)):
        cantos = [(x, 5.5, -4.0), (x, 5.5, 4.0), (x, 8.0, 0)]
        plano(cantos if para < 0 else cantos[::-1], cor)
    porta_da_frente(0, 4.0, "tabua_azul")
    caixa(-1.1, 1.1, 0.0, 0.3, 4.0, 5.2, "tijolo_vermelho", 0.01)
    for x in (-0.95, 0.95):
        torneado((x, 0.3, 5.0), [(0.12, 0), (0.12, 0.08), (0.09, 0.1), (0.08, 2.3), (0.12, 2.35), (0.12, 2.42)], "ripa_branca", 14)
    duas_aguas_z(-1.3, 1.3, 4.0, 5.35, 2.72, 0.75, telha, "ripa_branca")
    fileira("x", 4.0, 1, (-3.9, -2.2, 2.2, 3.9), 0.95, 1.0, 1.45, folhas)
    fileira("x", 4.0, 1, (-3.9, -2.0, 0, 2.0, 3.9), 3.6, 1.0, 1.4, folhas)
    for lado in (-1, 1):
        fileira("z", lado * 5.2, lado, (-2.0, 1.6), 0.95)
        fileira("z", lado * 5.2, lado, (-2.0, 1.6), 3.6)
    fileira("x", -4.0, -1, (-3.6, 0.8, 3.6), 0.95)
    fileira("x", -4.0, -1, (-3.6, 0, 3.6), 3.6)
    chamine(-4.4, 0.6, 5.6, 9.2)
    return g


def casa_terrea(nome, cor, telha, folhas, tijolo=False):
    """Um andar comprido com garagem, em L."""
    g = Grupo(nome)
    corpo(-5.8, 2.2, -4.2, 2.6, 2.9, cor, tijolo)
    corpo(2.2, 5.9, -4.0, 4.6, 2.9, cor, tijolo)
    telhado(-6.3, 4.2, -4.7, 3.1, 2.9, 1.75, telha, "ripa_branca")
    x = -5.8
    plano([(x, 2.8, -4.2), (x, 2.8, 2.6), (x, 4.4, -0.8)], cor)
    duas_aguas_z(1.75, 6.35, -4.5, 5.0, 2.9, 1.6, telha, cor)
    caixa(2.7, 5.4, 0.05, 2.35, 4.58, 4.64, "ripa_branca")
    for y in (0.62, 1.2, 1.78):
        caixa(2.72, 5.38, y, y + 0.025, 4.63, 4.65, "escuro")
    moldura("x", 4.6, 1, 2.7, 5.4, 0.05, 2.35, 0.12, 0.08)
    porta_da_frente(0.9, 2.6, "tabua_verde")
    caixa(0.1, 2.1, 0.0, 0.28, 2.6, 4.1, "laje_clara", 0.01)
    fileira("x", 2.6, 1, (-4.3, -1.6), 0.95, 1.7, 1.3, folhas)
    fileira("z", -5.8, -1, (-2.4, 1.0), 0.95)
    fileira("z", 5.9, 1, (-2.0, 1.4), 1.1, 0.9, 1.0)
    fileira("x", -4.2, -1, (-4.0, -0.8), 0.95)
    chamine(-3.0, -1.4, 3.6, 5.6)
    return g


def casa_quadrada(nome, cor, telha, folhas, tijolo=False):
    """Dois andares, telhado de quatro águas, varanda de fora a fora e água-furtada."""
    g = Grupo(nome)
    corpo(-4.4, 4.4, -4.6, 3.6, 5.7, cor, tijolo)
    quatro_aguas(-5.0, 5.0, -5.2, 4.2, 5.7, 2.5, telha)
    varanda(-4.4, 4.4, 3.6, 5.6, telha)
    # Água-furtada.
    caixa(-1.0, 1.0, 6.2, 7.45, 0.6, 2.6, cor, veio="x")
    janela("x", 2.6, 1, -0.55, 0.55, 6.5, 7.25)
    quatro_aguas(-1.25, 1.25, 0.0, 2.9, 7.45, 0.75, telha)
    porta_da_frente(1.6, 3.6)
    fileira("x", 3.6, 1, (-2.4, -0.7), 0.95)
    fileira("x", 3.6, 1, (-2.6, 2.6), 3.65, 1.3, 1.4, folhas)
    for lado in (-1, 1):
        fileira("z", lado * 4.4, lado, (-3.0, -0.2, 2.2), 0.95)
        fileira("z", lado * 4.4, lado, (-3.0, 1.4), 3.65)
    fileira("x", -4.6, -1, (-2.6, 2.6), 0.95)
    fileira("x", -4.6, -1, (-2.6, 0, 2.6), 3.65)
    chamine(3.0, -1.6, 6.0, 9.1)
    return g


def predio(nome, cor, andares, toldo, largura=13.0):
    """Prédio de comércio embaixo e janelas em cima, com laje e platibanda. Encosta no vizinho."""
    g = Grupo(nome)
    m, fundo = largura / 2, -11.0
    alto = 4.0 + 3.3 * (andares - 1)
    parede("x", -0.15, -m, m, 3.9, alto, 0.3, cor)
    for x0, x1 in ((-m, -m + 0.5), (m - 0.5, m), (-0.3, 0.3)):
        caixa(x0, x1, 0, 3.9, -0.3, 0.06, cor)
    caixa(-m, m, 0, alto, fundo, fundo + 0.3, cor)
    for x0, x1 in ((-m, -m + 0.3), (m - 0.3, m)):
        caixa(x0, x1, 0, alto, fundo, -0.3, cor)
    # Vitrines recuadas, base de madeira e letreiro liso.
    for x0, x1 in ((-m + 0.5, -0.3), (0.3, m - 0.5)):
        caixa(x0, x1, 0, 0.6, -0.4, -0.2, "tabua_verde", 0.01)
        caixa(x0, x1, 0.6, 3.1, -0.4, -0.36, "vitrine")
        caixa(x0, x1, 3.1, 3.75, -0.4, 0.04, "tabua_azul" if toldo == "toldo_vinho" else "tabua_verde", 0.02)
        for x in np.linspace(x0, x1, 5):
            caixa(x - 0.035, x + 0.035, 0.6, 3.1, -0.38, -0.28, "ripa_branca")
        caixa(x1 - 1.35, x1 - 0.35, 0.05, 2.5, -0.36, -0.3, "porta", 0.01)
        caixa(x1 - 1.2, x1 - 0.5, 0.9, 2.3, -0.31, -0.29, "vitrine")
        superior = 3.1
        base.superficie(lambda u, v, a=x0, b=x1: (a + 0.1 + (b - a - 0.2) * u, superior - 0.65 * v, 0.02 + 1.25 * v), 2, 1, toldo, x1 - x0, 1.4)
        base.superficie(lambda u, v, a=x0, b=x1: (a + 0.1 + (b - a - 0.2) * (1 - u), superior - 0.04 - 0.65 * v, 0.02 + 1.25 * v), 2, 1, toldo, x1 - x0, 1.4)
        base.superficie(lambda u, v, a=x0, b=x1: (a + 0.1 + (b - a - 0.2) * u, superior - 0.65 - 0.22 * v, 1.27), 2, 1, toldo, x1 - x0, 0.22)
    caixa(-m, m, 3.85, 4.05, -0.3, 0.14, "laje_clara", 0.02)
    centros = np.linspace(-m + 1.5, m - 1.5, 5)
    for andar in range(1, andares):
        y = 4.75 + 3.3 * (andar - 1)
        for c in centros:
            janela("x", 0.0, 1, c - 0.55, c + 0.55, y, y + 1.75)
            caixa(c - 0.75, c + 0.75, y + 1.78, y + 2.0, 0, 0.09, "laje_clara", 0.01)
        fileira("x", fundo, -1, centros[::2], y, 1.0, 1.5)
    # Cornija e platibanda.
    caixa(-m, m, alto, alto + 0.75, -0.3, 0.05, cor)
    for i in range(int(largura / 0.6)):
        caixa(-m + 0.15 + 0.6 * i, -m + 0.35 + 0.6 * i, alto - 0.1, alto + 0.12, 0, 0.22, "laje_clara")
    caixa(-m, m, alto + 0.12, alto + 0.3, -0.05, 0.32, "laje_clara", 0.02)
    caixa(-m - 0.02, m + 0.02, alto + 0.75, alto + 0.85, -0.38, 0.12, "laje_clara", 0.015)
    for x0, x1, z0, z1 in ((-m, -m + 0.3, fundo, -0.3), (m - 0.3, m, fundo, -0.3), (-m, m, fundo, fundo + 0.3)):
        caixa(x0, x1, alto, alto + 0.5, z0, z1, cor)
        caixa(x0 - 0.03, x1 + 0.03, alto + 0.5, alto + 0.57, z0 - 0.03, z1 + 0.03, "laje_clara")
    # Laje, com aparelhos de ar, alçapão e respiros.
    caixa(-m + 0.2, m - 0.2, alto - 0.2, alto + 0.05, fundo + 0.2, -0.2, "laje")
    y = alto + 0.05
    for x, z, t in ((-3.2, -4.2, 1.0), (2.6, -7.6, 1.25)):
        caixa(x - t, x + t, y + 0.12, y + 1.05, z - 0.75, z + 0.75, "metal_cinza", 0.02)
        torneado((x - t * 0.4, y + 1.05, z), [(0.42, 0), (0.42, 0.06), (0.36, 0.06), (0.34, 0.01), (0, 0.01)], "metal_escuro", 24)
        caixa(x + t * 0.3, x + t * 0.9, y + 1.04, y + 1.06, z - 0.55, z + 0.55, "metal_escuro")
        for s in (-1, 1):
            caixa(x - t, x + t, y, y + 0.12, z + s * 0.6 - 0.06, z + s * 0.6 + 0.06, "metal_escuro")
    caixa(3.6, 4.6, y, y + 0.4, -3.4, -2.4, "metal_cinza", 0.02)
    caixa(3.52, 4.68, y + 0.4, y + 0.46, -3.48, -2.32, "metal_escuro", 0.01)
    for x, z in ((-5.0, -8.6), (0.4, -2.4), (-1.2, -9.2)):
        torneado((x, y, z), [(0.09, 0), (0.09, 0.55), (0.16, 0.56), (0.16, 0.66), (0, 0.74)], "metal_cinza", 14)
    return g


# ---------------------------------------------------------------- árvores, carros, postes

def arvore(nome, porte, folhas_por_m2=150):
    g = Grupo(nome)
    altura = 2.3 * porte
    tubo([(0, -0.1, 0), (0.02, 0.3, 0), (0.06 * porte, altura * 0.6, 0.05), (0.02, altura, 0)], 0.19 * porte, "tronco", 12, 0.12 * porte)
    bolas = [(ponto(0, altura + 1.1 * porte, 0), 1.2 * porte)]
    for i in range(8):
        a = math.tau * i / 8 + base.sorte.uniform(-0.3, 0.3)
        d, h = base.sorte.uniform(0.75, 1.1) * porte, base.sorte.uniform(-0.45, 0.7) * porte
        fim = (math.cos(a) * d, altura + porte + h, math.sin(a) * d)
        tubo([(0.02, altura * 0.8, 0), (math.cos(a) * d * 0.45, altura + 0.2, math.sin(a) * d * 0.45), fim], 0.07 * porte, "tronco", 6, 0.015)
        bolas.append((ponto(*fim), base.sorte.uniform(0.6, 0.85) * porte))
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for centro, raio in bolas:
        for _ in range(int(folhas_por_m2 * raio * raio)):
            d = Vector([base.sorte.gauss(0, 1) for _ in range(3)]).normalized()
            virado = (d + Vector((base.sorte.uniform(-0.6, 0.6), base.sorte.uniform(-0.6, 0.6), base.sorte.uniform(-0.2, 0.9)))).normalized()
            base._ramo(bm, camada, centro + d * raio * base.sorte.uniform(0.55, 1.02), virado, base.sorte.uniform(0.42, 0.7))
    g.juntar(bm, "folha", uv_pronto=True)
    return g


def arbusto():
    g = Grupo("arbusto")
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for x, z, r in ((0, 0, 0.55), (0.75, 0.1, 0.45), (-0.7, -0.05, 0.48)):
        torneado((x, 0, z), [(r * 0.7, 0), (r * 0.8, r * 0.7), (r * 0.5, r * 1.3), (0, r * 1.45)], "sombra_da_sebe", 10, vinco=180)
        for _ in range(int(260 * r)):
            d = Vector((base.sorte.gauss(0, 1), base.sorte.gauss(0, 1), abs(base.sorte.gauss(0, 1)))).normalized()
            base._ramo(bm, camada, ponto(x, r * 0.75, z) + d * r * base.sorte.uniform(0.8, 1.05), (d + Vector((0, 0, 0.3))).normalized(), base.sorte.uniform(0.2, 0.34))
    g.juntar(bm, "sebe", uv_pronto=True)
    return g


def carro(nome, pintura):
    """Sedã comum, sem marca. A frente é +z e a origem fica no chão."""
    g = Grupo(nome)

    def secao(z, meia, baixo, cintura, topo):
        lado = [(meia - 0.05, baixo), (meia, baixo + 0.12), (meia, cintura - 0.1), (meia - 0.035, cintura), (meia - 0.16, topo)]
        return [(x, y, z) for x, y in lado + [(-x, y) for x, y in lado[::-1]]]
    casco([secao(-2.22, 0.74, 0.42, 0.78, 0.84), secao(-2.16, 0.82, 0.3, 0.86, 0.93), secao(-1.4, 0.87, 0.22, 0.9, 0.97), secao(0.6, 0.88, 0.2, 0.89, 0.95), secao(1.5, 0.86, 0.22, 0.83, 0.88), secao(2.06, 0.8, 0.28, 0.72, 0.77), secao(2.2, 0.7, 0.36, 0.62, 0.66)], pintura, 42)

    # Cabine: vidros em volta e teto pintado por cima.
    def cabine(y, z0, z1, meia):
        return [(-meia, y, z0), (meia, y, z0), (meia, y, z1), (-meia, y, z1)]
    casco([cabine(0.92, -1.62, 0.95, 0.76), cabine(1.36, -0.98, 0.22, 0.6)], "vidro_escuro", 20)
    casco([cabine(1.345, -1.02, 0.27, 0.615), cabine(1.4, -0.94, 0.16, 0.57), cabine(1.425, -0.8, 0.02, 0.45)], pintura, 50)
    for lado in (-1, 1):
        for (za, zb) in ((0.95, 0.24), (-0.36, -0.36), (-1.62, -1.0)):
            tubo([(lado * 0.765, 0.93, za), (lado * 0.607, 1.37, zb)], 0.032, pintura, 6)
        for z in (-1.32, 1.36):
            torneado((lado * 0.86, 0.32, z), [(0.39, -0.02), (0.385, 0.012), (0.34, 0.014), (0.34, -0.02)], "metal_escuro", 28, deitado(lado))
            torneado((lado * 0.72, 0.32, z), [(0, -0.1), (0.3, -0.1), (0.32, -0.08), (0.32, 0.12), (0.3, 0.14), (0.2, 0.14)], "borracha", 28, deitado(lado))
            torneado((lado * 0.72, 0.32, z), [(0.2, 0.14), (0.19, 0.12), (0.08, 0.135), (0, 0.14)], "cromado", 20, deitado(lado))
        caixa(lado * 0.62 - 0.14, lado * 0.62 + 0.14, 0.58, 0.68, 2.08, 2.17, "farol_do_carro", 0.03)
        caixa(lado * 0.66 - 0.13, lado * 0.66 + 0.13, 0.66, 0.78, -2.225, -2.14, "lanterna", 0.02)
        caixa(lado * 0.93 - 0.07, lado * 0.93 + 0.07, 0.94, 1.05, 0.62, 0.72, pintura, 0.025)
        for z in (-0.42, 0.72):
            caixa(lado * 0.878 - 0.004, lado * 0.878 + 0.004, 0.32, 0.86, z - 0.006, z + 0.006, "metal_escuro")
        caixa(lado * 0.882 - 0.012, lado * 0.882 + 0.012, 0.76, 0.785, -0.32, -0.18, "cromado", 0.004)
    caixa(-0.36, 0.36, 0.42, 0.56, 2.13, 2.195, "metal_escuro", 0.02)
    caixa(-0.78, 0.78, 0.3, 0.36, 2.0, 2.18, "metal_escuro", 0.02)
    caixa(-0.74, 0.74, 0.34, 0.42, -2.24, -2.1, "metal_escuro", 0.02)
    return g


base.MATERIAIS.update({
    "farol_do_carro": (None, 0.06, (0.8, 0.82, 0.85), 0.5),
    "lanterna": (None, 0.15, (0.4, 0.012, 0.01), 0.0),
})


def poste():
    """Poste de madeira com os fios ao longo de z, para se repetir a cada 24 m."""
    g = Grupo("poste")
    tubo([(0, -0.2, 0), (0, 8.6, 0)], 0.14, "poste", 12, 0.1)
    caixa(-1.1, 1.1, 7.9, 8.03, -0.16, -0.06, "poste", 0.01, "x")
    for x in (-0.95, -0.35, 0.95):
        torneado((x, 8.03, -0.11), [(0.03, 0), (0.05, 0.03), (0.05, 0.08), (0.03, 0.12), (0, 0.13)], "louca", 10)
        fio = [(x, 8.15 - 0.55 * (1 - ((i - 6) / 6) ** 2), -0.11 + 24 * i / 12) for i in range(13)]
        tubo(fio, 0.012, "metal_escuro", 4)
    fio = [(0.15, 6.7 - 0.45 * (1 - ((i - 6) / 6) ** 2), 24 * i / 12) for i in range(13)]
    tubo(fio, 0.03, "metal_escuro", 5)
    # Braço com a luminária, virado para a rua (+x).
    tubo([(0.08, 6.9, 0), (0.6, 7.25, 0), (1.5, 7.4, 0)], 0.03, "metal_cinza", 8)
    caixa(1.4, 1.95, 7.33, 7.45, -0.12, 0.12, "metal_cinza", 0.03)
    caixa(1.5, 1.88, 7.31, 7.335, -0.08, 0.08, "lampada")
    return g


# ---------------------------------------------------------------- chão e distribuição

nos = []


def por(modelo, x, y, z, giro=0.0, escala=1.0):
    nos.append((modelo, x, y, z, giro, escala))


def tapete(x0, x1, z0, z1, y, material):
    if x1 - x0 < 0.01 or z1 - z0 < 0.01:
        return
    d = sorte.random() if material.startswith("gramado") else 0.0
    plano([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], material, [(x0 + d, -z1), (x1 + d, -z1), (x1 + d, -z0), (x0 + d, -z0)])


CASAS = ["casa_empena_1", "casa_empena_2", "casa_empena_3", "casa_colonial_1", "casa_colonial_2", "casa_terrea_1", "casa_terrea_2", "casa_quadrada_1", "casa_quadrada_2"]
CARROS = ["carro_azul", "carro_prata", "carro_vinho", "carro_branco"]
PREDIOS = ["predio_1", "predio_2", "predio_3", "predio_4"]
ARVORES = ["arvore_1", "arvore_2", "arvore_3"]
_fila = []


def _sortear(lista):
    """Sorteia sem repetir o vizinho."""
    livres = [c for c in lista if c not in _fila[-min(2, len(lista) - 1):]]
    _fila.append(sorte.choice(livres))
    return _fila[-1]


def lote(x, z, giro, frente, fundo, topo):
    """Casa com jardim. (x, z) é o meio da divisa com a calçada; giro 0 olha para +z."""
    s, c = round(math.sin(math.radians(giro))), round(math.cos(math.radians(giro)))

    def lugar(ao_lado, para_dentro):
        return x + ao_lado * c - para_dentro * s, z - ao_lado * s - para_dentro * c

    def faixa(a0, a1, d0, d1, y, material):
        (xa, za), (xb, zb) = lugar(a0, d0), lugar(a1, d1)
        tapete(min(xa, xb), max(xa, xb), min(za, zb), max(za, zb), y, material)
    m = frente / 2
    faixa(-m, m, 0, fundo, topo + 0.001, sorte.choice(("gramado", "gramado_2", "gramado_3")))
    if sorte.random() < 0.07:
        # Terreno sem casa, com árvores.
        for _ in range(3):
            px, pz = lugar(sorte.uniform(-m + 2.5, m - 2.5), sorte.uniform(4, fundo - 3))
            por(_sortear(ARVORES), px, topo, pz, sorte.uniform(0, 360), sorte.uniform(0.85, 1.15))
        return
    casa = _sortear(CASAS)
    recuo = 9.2 + sorte.uniform(-0.5, 0.6)
    terrea = "terrea" in casa
    px, pz = lugar(-0.7 if not terrea else 0, recuo)
    por(casa, px, topo, pz, giro)
    # Entrada do carro e caminho da porta.
    porta = {"casa_empena": -2.0, "casa_colonial": 0.0, "casa_terrea": 0.9, "casa_quadrada": 1.6}[casa[:-2]] + (0 if terrea else -0.7)
    if terrea:
        faixa(2.6, 5.5, 0, recuo - 4.6, topo + 0.012, "entrada")
        carro_em = (4.05, recuo - 7.4)
        meio = porta
    else:
        faixa(m - 2.75, m - 0.25, 0, recuo + 3, topo + 0.012, "entrada")
        carro_em = (m - 1.5, sorte.uniform(3.2, recuo - 1))
        meio = porta if "colonial" in casa else -0.7
    faixa(meio - 0.6, meio + 0.6, 0, recuo - (4.1 if terrea else 5.2), topo + 0.008, "passeio")
    if sorte.random() < 0.55:
        px, pz = lugar(*carro_em)
        por(sorte.choice(CARROS), px, topo + 0.012, pz, giro + sorte.choice((0, 180)) + sorte.uniform(-2, 2))
    for a in (-m + 1.6, -m + 4.0):
        if sorte.random() < 0.65 and abs(a - meio) > 1.7:
            px, pz = lugar(a, recuo - (3.4 if terrea and a > -6 else 6.4))
            por("arbusto", px, topo, pz, giro + sorte.uniform(-20, 20), sorte.uniform(0.8, 1.2))
    if sorte.random() < 0.6:
        px, pz = lugar(-m + 2.2, 2.9)
        por(_sortear(ARVORES[:2]), px, topo, pz, sorte.uniform(0, 360), sorte.uniform(0.75, 1.0))
    # Quintal: cerca de ripas nas divisas, árvore e barracão.
    d0 = recuo + 5.6
    if fundo - d0 > 3:
        for a in (-m, m):
            (xa, za), (xb, zb) = lugar(a, d0), lugar(a, fundo)
            _cerca(xa, za, xb, zb, topo)
        (xa, za), (xb, zb) = lugar(-m, fundo), lugar(m, fundo)
        _cerca(xa, za, xb, zb, topo)
        for _ in range(sorte.choice((1, 1, 2, 2))):
            px, pz = lugar(sorte.uniform(-m + 2, m - 2), sorte.uniform(d0 + 1, fundo - 1))
            por(_sortear(ARVORES), px, topo, pz, sorte.uniform(0, 360), sorte.uniform(0.85, 1.2))
        if sorte.random() < 0.4:
            px, pz = lugar(-m + 2.0, fundo - 1.9)
            por("barracao", px, topo, pz, giro)
        if sorte.random() < 0.4:
            faixa(1.0, m - 1.0, d0 - 1, d0 + 2, topo + 0.014, "terra")


def _cerca(xa, za, xb, zb, y):
    if abs(xa - xb) > abs(za - zb):
        caixa(min(xa, xb), max(xa, xb), y, y + 1.6, za - 0.025, za + 0.025, "cerca", veio="y")
        caixa(min(xa, xb), max(xa, xb), y + 1.6, y + 1.64, za - 0.05, za + 0.05, "cerca", veio="x")
    else:
        caixa(xa - 0.025, xa + 0.025, y, y + 1.6, min(za, zb), max(za, zb), "cerca", veio="y")
        caixa(xa - 0.05, xa + 0.05, y + 1.6, y + 1.64, min(za, zb), max(za, zb), "cerca", veio="z")


def barracao():
    g = Grupo("barracao")
    caixa(-1.4, 1.4, 0, 2.0, -1.1, 1.1, "ripa_cinza", veio="y")
    telhado(-1.6, 1.6, -1.35, 1.35, 2.05, 0.7, "telha_escura", "ripa_branca")
    for x, para in ((-1.4, -1), (1.4, 1)):
        cantos = [(x, 1.9, -1.1), (x, 1.9, 1.1), (x, 2.55, 0)]
        plano(cantos if para < 0 else cantos[::-1], "ripa_cinza")
    caixa(-0.5, 0.5, 0.05, 1.85, 1.09, 1.13, "ripa_branca", 0.01, "y")
    return g


def quadra(x, z, lx, lz):
    """Calçada em volta, comércio de frente para a avenida da catedral e casas no resto."""
    c = LARGURA_DA_CALCADA
    leste = x == -72  # deste lado a calçada segue na altura em que a turma desce
    topo = MEIO_FIO
    guia = 0.18
    caixa(x, x + lx, CHAO - 0.5, topo, z, z + guia, "entrada", 0.02)
    caixa(x, x + lx, CHAO - 0.5, topo, z + lz - guia, z + lz, "entrada", 0.02)
    caixa(x, x + guia, CHAO - 0.5, topo, z, z + lz, "entrada", 0.02)
    caixa(x + lx - guia, x + lx, CHAO - 0.5, topo, z, z + lz, "entrada", 0.02)
    for a, b, d, e in ((x + guia, x + lx - guia, z + guia, z + c), (x + guia, x + lx - guia, z + lz - c, z + lz - guia), (x + guia, x + c, z + c, z + lz - c), (x + lx - c, x + lx - guia, z + c, z + lz - c)):
        tapete(a, b, d, e, topo - 0.003, "passeio")
    x0, x1, z0, z1 = x + c, x + lx - c, z + c, z + lz - c
    tapete(x0, x1, z0, z1, topo - 0.004, "gramado")
    fundo = 17.0
    meio = (x0 + x1) / 2
    comercio = x == -150 and z < 230
    # Lado oeste e lado leste.
    n = max(1, int((z1 - z0) / 14.0))
    passo = (z1 - z0) / n
    for i in range(n):
        zi = z0 + passo * (i + 0.5)
        lote(x0, zi, -90, passo, fundo, topo)
        if not comercio:
            lote(x1, zi, 90, passo, fundo, topo)
    if comercio:
        n = int((z1 - z0) / 13.0)
        sobra = (z1 - z0 - 13.0 * n) / 2
        tapete(x1 - 16, x1, z0, z1, topo + 0.002, "remendo")
        for i in range(n):
            por(_sortear(PREDIOS), x1, topo, z0 + sobra + 13.0 * (i + 0.5), 90)
            if sorte.random() < 0.6:
                por(sorte.choice(CARROS), x1 - 13.6, topo, z0 + sobra + 13.0 * (i + 0.5) + sorte.uniform(-3, 3), 90 + sorte.uniform(-3, 3))
    # Entre as duas fileiras, casas de frente para as ruas de cima e de baixo.
    livre = x1 - x0 - 2 * fundo
    n = max(1, int(livre / 12.5))
    for i in range(n):
        xi = x0 + fundo + livre * (i + 0.5) / n
        lote(xi, z0, 180, livre / n, min(24.0, (z1 - z0) / 2 - 1), topo)
        lote(xi, z1, 0, livre / n, min(24.0, (z1 - z0) / 2 - 1), topo)
    if lz > 100:
        for zi in np.arange(z0 + 30, z1 - 30, 9):
            por(_sortear(ARVORES), meio + sorte.uniform(-8, 8), topo, zi, sorte.uniform(0, 360), sorte.uniform(0.9, 1.25))
    # Árvores da calçada, só onde a câmera não passa.
    if not leste:
        for zi in np.arange(z0 + 6.5, z1 - 5, 13.0):
            por(_sortear(ARVORES[:2]), x + lx - 1.3, topo, zi, sorte.uniform(0, 360), sorte.uniform(0.62, 0.75))
            tapete(x + lx - 2.0, x + lx - 0.6, zi - 0.7, zi + 0.7, topo + 0.003, "terra")


def ruas():
    tapete(-302, 60, 90, 365, RUA + 0.004, "asfalto")
    tapete(-234, -82, -75, 90, RUA + 0.004, "asfalto")
    # Diante da catedral, por cima da rua lisa que a planta já tem.
    tapete(-82, -72, -75, 90, RUA + 0.004, "asfalto")
    caixa(-72, -71.82, CHAO - 0.3, CALCADA + 0.004, -75, 90, "entrada")
    tapete(-71.82, -68, -75, 90, CALCADA + 0.004, "passeio")
    caixa(-68.03, -67.96, CHAO - 0.1, CALCADA + 0.005, -75, 90, "entrada")
    y = RUA + 0.012
    esquinas_z, esquinas_x = ((83, 91), (158, 166), (228, 236), (295, 305)), ((-82, -72), (-10, -2), (-158, -150), (-234, -226))

    def livre(inicio, esquinas):
        return not any(inicio + 5.0 > a and inicio - 1.0 < b for a, b in esquinas)
    for z in range(93, 362, 9):
        if livre(z, esquinas_z):
            tapete(-77.08, -76.95, z, z + 4, y, "tinta_amarela")
    # As faixas que a planta já traz ficam embaixo destas.
    for z in range(-72, 88, 9):
        tapete(-77.12, -76.88, z - 0.02, z + 4.02, CHAO + 0.054, "tinta_amarela")
    for x in range(-300, 58, 9):
        if livre(x, esquinas_x):
            tapete(x, x + 4, 299.93, 300.07, y, "tinta_amarela")
    # Faixas de pedestres nas esquinas da avenida.
    for i in range(8):
        for z in (86.0, 155.5, 167.5, 225.5, 236.8, 292.0, 305.8):
            tapete(-81.6 + i * 1.2, -81.0 + i * 1.2, z, z + 2.3, y, "tinta_branca")
    for z0, z1 in ((91, 158), (166, 228), (236, 295)):
        for z in np.arange(z0 + 8, z1 - 8, 6.5):
            tapete(-81.95, -80.0, z, z + 0.1, y, "tinta_branca")
    # Remendos e tampas de bueiro.
    for _ in range(14):
        px, pz = sorte.uniform(-81, -74), sorte.uniform(-60, 290)
        lx, lz = sorte.uniform(0.8, 2.4), sorte.uniform(1.2, 5)
        tapete(px, min(px + lx, -72.4), pz, pz + lz, RUA + 0.008, "remendo")
    for _ in range(8):
        px, pz = sorte.uniform(-230, -86), sorte.uniform(295.6, 301)
        tapete(px, px + sorte.uniform(1.5, 6), pz, pz + sorte.uniform(0.8, 2.2), RUA + 0.008, "remendo")
    for px, pz in ((-79, 262), (-75, 214), (-79, 143), (-75, 71), (-78.6, 22), (-75.2, -30), (-190, 298.4), (-139, 301.4), (-108, 297.5)):
        torneado((px, RUA + 0.004, pz), [(0.36, 0), (0.36, 0.01), (0.31, 0.012), (0.3, 0.008), (0, 0.008)], "metal_escuro", 28)


def carros_da_rua():
    """Poucos carros, todos parados: é sábado de manhã cedo."""
    vagas = [(-81, 272, 180), (-81, 214, 180), (-81, 205, 180), (-81, 128, 180), (-81, 40, 180), (-81, -14, 180),
             (-176, 296, -90), (-122, 296, -90), (-30, 304, 90), (-40, 296, -90), (-6, 262, 0)]
    for x, z, giro in vagas:
        por(sorte.choice(CARROS), x, RUA + 0.004, z, giro + sorte.uniform(-1.5, 1.5))


def fim_das_ruas():
    """Árvores que fecham o horizonte no fim das ruas que se veem pela janela do ônibus."""
    for x, z in ((-231, 87), (-307, 162), (-307, 232), (-307, 300)):
        for i in range(4):
            por("arvore_3", x - 2.5 * (i % 2), RUA, z - 6 + 4 * i, 77 * i, 1.35 + 0.1 * (i % 3))
            por("arbusto", x + 2, RUA, z - 6 + 4 * i, 90 + 25 * i, 2.8)


def postes():
    for z in range(-68, 82, 24):
        por("poste", -82.7, MEIO_FIO, z)
    for z0, z1 in ((93, 158), (168, 228), (238, 295)):
        for z in range(z0, z1 - 20, 24):
            por("poste", -82.7, MEIO_FIO, z)
    for x0, x1 in ((-300, -240), (-224, -160), (-148, -90)):
        for x in range(x0, x1 - 20, 24):
            por("poste", x, MEIO_FIO, 294.3, 90)


def chao():
    g = Grupo("chao")
    ruas()
    for i, q in enumerate(QUADRAS):
        g.usar("quadra_%02d" % (i + 1))
        quadra(*q)
    carros_da_rua()
    fim_das_ruas()
    postes()
    return g


def gravar_cena():
    modelos = sorted({n[0] for n in nos} | {"chao"})
    linhas = ["[gd_scene format=3]", "", '[ext_resource type="Script" path="res://scripts/cidade.gd" id="cidade"]']
    linhas += ['[ext_resource type="PackedScene" path="%s%s.gltf" id="%s"]' % (PASTA, m, m) for m in modelos]
    linhas += ["", '[node name="Cidade" type="Node3D"]', 'script = ExtResource("cidade")', "", '[node name="Chao" parent="." instance=ExtResource("chao")]']
    # O céu refletido na lataria e nos vidros. Só o céu: nenhum objeto entra na conta.
    linhas += ["", '[node name="Reflexos" type="ReflectionProbe" parent="."]', "position = Vector3(-185, 12, 145)", "size = Vector3(234, 40, 440)",
               "origin_offset = Vector3(111, 0, -140)", "blend_distance = 0.5", "ambient_mode = 0", "cull_mask = 0"]
    grupos = {"casa": "Casas", "barr": "Casas", "pred": "Predios", "arvo": "Plantas", "arbu": "Plantas", "carr": "Carros", "post": "Postes"}
    for grupo in dict.fromkeys(grupos.values()):
        linhas += ["", '[node name="%s" type="Node3D" parent="."]' % grupo]
    conta = {}
    for modelo, x, y, z, giro, escala in nos:
        conta[modelo] = conta.get(modelo, 0) + 1
        nome = "".join(p.capitalize() for p in modelo.split("_")) + "_%d" % conta[modelo]
        linhas += ["", '[node name="%s" parent="%s" instance=ExtResource("%s")]' % (nome, grupos[modelo[:4]], modelo),
                   "position = Vector3(%.4g, %.4g, %.4g)" % (x, y, z)]
        if abs(giro) > 0.001:
            linhas.append("rotation_degrees = Vector3(0, %.4g, 0)" % giro)
        if escala != 1.0:
            linhas.append("scale = Vector3({0:.3g}, {0:.3g}, {0:.3g})".format(escala))
    with open(CENA, "w", newline="\n") as f:
        f.write("\n".join(linhas) + "\n")
    print("CENA", len(nos), "peças", conta)


MODELOS = [
    lambda: casa_de_empena("casa_empena_1", "ripa_branca", "telha_cinza", "tabua_azul"),
    lambda: casa_de_empena("casa_empena_2", "ripa_creme", "telha_marrom_2", "porta"),
    lambda: casa_de_empena("casa_empena_3", "ripa_azul", "telha_escura", None),
    lambda: casa_colonial("casa_colonial_1", "tijolo_claro", "telha_ardosia", "metal_escuro", True),
    lambda: casa_colonial("casa_colonial_2", "ripa_branca", "telha_avermelhada", "metal_escuro"),
    lambda: casa_terrea("casa_terrea_1", "ripa_verde", "telha_escura", "ripa_branca"),
    lambda: casa_terrea("casa_terrea_2", "tijolo_vermelho", "telha_marrom_2", "ripa_branca", True),
    lambda: casa_quadrada("casa_quadrada_1", "ripa_cinza", "telha_ardosia", None),
    lambda: casa_quadrada("casa_quadrada_2", "ripa_rosada", "telha_cinza", "ripa_branca"),
    lambda: predio("predio_1", "tijolo_vermelho", 3, "toldo_verde"),
    lambda: predio("predio_2", "tijolo_marrom", 2, "toldo_vinho"),
    lambda: predio("predio_3", "tijolo_claro", 3, "toldo_vinho"),
    lambda: predio("predio_4", "ripa_creme", 2, "toldo_verde"),
    lambda: arvore("arvore_1", 1.15), lambda: arvore("arvore_2", 1.45), lambda: arvore("arvore_3", 1.9),
    arbusto, barracao, poste,
    lambda: carro("carro_azul", "pintura_azul"), lambda: carro("carro_prata", "pintura_prata"),
    lambda: carro("carro_vinho", "pintura_vinho"), lambda: carro("carro_branco", "pintura_branca"),
]


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--so-cena" not in sys.argv:
        for i, modelo in enumerate(MODELOS):
            base.sorte.seed("cidade %d" % i)
            gravar(modelo(), SAIDA)
    base.sorte.seed("chao")
    gravar(chao(), SAIDA)
    gravar_cena()


if __name__ == "__main__":
    principal()
