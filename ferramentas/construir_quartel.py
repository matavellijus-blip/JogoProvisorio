"""Modela o quartel dos pretorianos (cena S1, "O treino") e grava arte/modelos/cenario/quartel/*.gltf.
As medidas são as dos blocos cinzas aprovados, em metros e nas coordenadas do Godot:
x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.

A muralha mostra a obra antiga, de cerca de 4,7 m, com as ameias tapadas pela parede mais nova de cima. A
fileira de quartos abobadados, de 3 m de altura e 3,6 m de largura, fica encostada nela, com a ronda em cima.
Medidas da descrição em https://www.ancient-history-sites.com/?p=263474 (Castra Praetoria).
O pórtico de pilares de tijolo segue o quartel dos vigias de Óstia: https://ostia-antica.org/regio2/5/5-1.htm

Os materiais recebem no jogo os desgastes de scripts/quartel.gd, pelo nome.
Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_quartel.py [nome do modelo ...]"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

import construir_casa as base
from construir_casa import Grupo, caixa, gravar, parede, plano, ponto, superficie, torneado, tubo

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "quartel")

base.MATERIAIS.update({
    "tijolo_velho": ("brick_wall_12", 1.7, (0.95, 0.72, 0.58), None),
    "tijolo_novo": ("brick_wall_07", 2.1, (0.95, 0.8, 0.7), None),
    "arco_de_tijolo": ("brick_wall_12", 1.7, (0.9, 0.6, 0.46), None),
    "reboco": ("rough_plaster_broken", 3.4, (1, 0.96, 0.9), None),
    "vermelho": ("red_plaster_weathered", 2.4, (0.9, 0.6, 0.52), None),
    "telha": ("red_plaster_weathered", 1.1, (1, 0.72, 0.55), None),
    "viga": ("rough_wood", 1.3, (0.62, 0.47, 0.36), "v"),
    "porta_velha": ("weathered_planks", 1.7, (0.95, 0.75, 0.6), "v"),
    "tabua_solta": ("rough_wood", 1.2, (0.85, 0.72, 0.6), "v"),
    "poste": ("rough_wood", 0.9, (0.75, 0.56, 0.4), "v"),
    "treliça": ("rough_wood", 0.6, (1.0, 0.82, 0.6), "v"),
    "marmore": ("white_stucco", 1.2, (0.86, 0.84, 0.8), None),
    "travertino": ("concrete_floor_02", 1.6, (0.9, 0.84, 0.74), None),
    "palha": ("thatch_roof_angled", 1.4, (1, 0.9, 0.66), None),
    "pano_vermelho": ("rough_linen", 0.7, (0.62, 0.13, 0.08), None),
    "corda": ("hessian_230", 0.2, (0.8, 0.66, 0.46), None),
    "vime": ("hessian_230", 0.32, (0.72, 0.5, 0.3), None),
    "couro": ("brown_leather", 0.5, (0.8, 0.7, 0.6), None),
    "barro": ("red_plaster_weathered", 0.9, (0.95, 0.66, 0.46), None),
    "ferro": (None, 0.55, (0.16, 0.15, 0.15), 0.8),
    "bronze": (None, 0.38, (0.55, 0.36, 0.15), 1.0),
    "cinza": (None, 1.0, (0.08, 0.07, 0.065), 0.0),
    "breu": (None, 1.0, (0.018, 0.015, 0.013), 0.0),
    "tinta_clara": (None, 0.85, (0.72, 0.66, 0.54), 0.0),
    "pinheiro": ("FOLHAS", 1.0, (0.2, 0.3, 0.19), None),
    "cipreste": ("FOLHAS", 1.0, (0.2, 0.3, 0.18), None),
})
base.MATERIAIS["trelica"] = base.MATERIAIS.pop("treliça")

ALTURA_VELHA = 4.7
ALTURA_NOVA = 7.4
sorte = random.Random(3)


def girar(eixo, graus):
    """Giro nas coordenadas do Blender: X é o x do Godot, Y é o -z e Z é o y."""
    return Matrix.Rotation(math.radians(graus), 4, eixo)


def viga(de, ate, largura, altura, material, quina=0.008):
    """Peça reta de madeira entre dois pontos quaisquer."""
    a, b = ponto(*de), ponto(*ate)
    comprimento = (b - a).length
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((largura, altura, comprimento, 1)), verts=bm.verts)
    if quina:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=quina, segments=1, affect="EDGES")
    base._grupo.juntar(bm, material, 2)
    # A textura é posta com a peça em pé; só depois ela gira para o lugar.
    novos = base._grupo.bm.verts[-(24 if quina else 8):]
    giro = (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.transform(base._grupo.bm, matrix=Matrix.Translation((a + b) / 2) @ giro, verts=novos)


# ---------------------------------------------------------------- telhado

def telhado(x0, x1, z_beira, y_beira, z_topo, y_topo, para):
    """Uma água de telhas romanas: placas com as canas redondas por cima das juntas. "para" é o lado da beira."""
    passo, fiada = 0.46, 0.5
    fundo, subida = abs(z_topo - z_beira), y_topo - y_beira
    agua = math.hypot(fundo, subida)
    angulo = math.degrees(math.atan2(subida, fundo)) * para
    colunas, fiadas = round((x1 - x0) / passo), math.ceil(agua / fiada)
    passo = (x1 - x0) / colunas
    fiada = agua / fiadas
    for j in range(fiadas):
        meio = (j + 0.5) / fiadas
        y, z = y_beira + subida * meio, z_beira + (z_topo - z_beira) * meio
        for i in range(colunas):
            x = x0 + (i + 0.5) * passo + sorte.uniform(-0.006, 0.006)
            torta = girar("Z", sorte.uniform(-1.0, 1.0)) @ girar("X", angulo - 2.5 * para)
            caixa(x - passo * 0.48, x + passo * 0.48, y - 0.014, y + 0.014, z - fiada * 0.54, z + fiada * 0.54, "telha", giro=torta)
        for i in range(colunas + 1):
            x = x0 + i * passo + sorte.uniform(-0.01, 0.01)
            _cana(x, y + 0.02, z, fiada * 1.12, angulo - 2.0 * para, para, j == 0)


def _cana(x, y, z, comprimento, angulo, para, na_beira, raio=0.085):
    bm = bmesh.new()
    lados = 6
    aneis = []
    for ponta in (-1, 1):
        # A ponta de baixo é mais larga, para uma cana encaixar na outra.
        r = raio * (1.1 if ponta * para < 0 else 0.86)
        aneis.append([bm.verts.new((math.cos(math.pi * k / lados) * r, ponta * comprimento / 2, math.sin(math.pi * k / lados) * r)) for k in range(lados + 1)])
    for k in range(lados):
        bm.faces.new([aneis[0][k + 1], aneis[0][k], aneis[1][k], aneis[1][k + 1]]).smooth = True
    if na_beira:
        # Tampa da frente (antefixa).
        anel = aneis[0] if para > 0 else aneis[1]
        bm.faces.new([bm.verts.new(v.co) for v in (anel if para < 0 else anel[::-1])])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for face in bm.faces:
        if face.normal.z < -0.05:
            face.normal_flip()
    onde = Matrix.Translation(ponto(x, y, z)) @ girar("Z", sorte.uniform(-1.6, 1.6)) @ girar("X", angulo)
    base._grupo.juntar(bm, "telha", 1, matriz=onde)


def cumeeira(x0, x1, y, z):
    x = x0
    while x < x1:
        bm = bmesh.new()
        lados = 8
        aneis = [[bm.verts.new((s * 0.27, math.cos(math.pi * k / lados) * r, math.sin(math.pi * k / lados) * r)) for k in range(lados + 1)] for s, r in ((-1, 0.15), (1, 0.13))]
        for k in range(lados):
            bm.faces.new([aneis[0][k], aneis[0][k + 1], aneis[1][k + 1], aneis[1][k]]).smooth = True
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum(f.normal.z for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        base._grupo.juntar(bm, "telha", 0, matriz=Matrix.Translation(ponto(x + 0.25, y - 0.03 + sorte.uniform(-0.008, 0.008), z)))
        x += 0.5


# ---------------------------------------------------------------- arcos

def arcada(x0, quantos, passo, z, alto, vao, nasce, fundo, frente, volta=None):
    """Parede com arcos iguais e, atrás de cada um, um quarto abobadado escuro."""
    raio = vao / 2
    partes = 14
    for i in range(quantos):
        a, b = x0 + i * passo, x0 + (i + 1) * passo
        meio = (a + b) / 2
        for s0, s1 in ((a, meio - raio), (meio + raio, b)):
            plano([(s0, 0, z), (s1, 0, z), (s1, alto, z), (s0, alto, z)], frente, [(s0, 0), (s1, 0), (s1, alto), (s0, alto)])
        curva = [(meio - raio * math.cos(math.pi * k / partes), nasce + raio * math.sin(math.pi * k / partes)) for k in range(partes + 1)]
        for (xa, ya), (xb, yb) in zip(curva, curva[1:]):
            plano([(xa, ya, z), (xb, yb, z), (xb, alto, z), (xa, alto, z)], frente, [(xa, ya), (xb, yb), (xb, alto), (xa, alto)])
        contorno = [(meio - raio, 0)] + curva + [(meio + raio, 0)]
        dentro = z - 0.45
        for (xa, ya), (xb, yb) in zip(contorno, contorno[1:]):
            d = math.hypot(xb - xa, yb - ya)
            plano([(xb, yb, z), (xa, ya, z), (xa, ya, dentro), (xb, yb, dentro)], "arco_de_tijolo", [(0, d + ya), (0, ya), (0.45, ya), (0.45, d + ya)])
            plano([(xb, yb, dentro), (xa, ya, dentro), (xa, ya, z - fundo), (xb, yb, z - fundo)], "reboco", [(0, d + ya), (0, ya), (fundo, ya), (fundo, d + ya)])
        plano([(meio - raio, 0, z - fundo), (meio + raio, 0, z - fundo), (meio + raio, nasce + raio, z - fundo), (meio - raio, nasce + raio, z - fundo)], "breu")
        _aduelas(meio, nasce, raio, z)


def _aduelas(x, y, raio, z, largura=0.34, partes=22, saliencia=0.025):
    """Tijolos em leque em volta do arco."""
    for k in range(partes):
        a, b = math.pi * k / partes, math.pi * (k + 0.94) / partes
        r1 = raio + largura * sorte.uniform(0.96, 1.04)
        cantos = [(x - math.cos(t) * r, y + math.sin(t) * r) for t, r in ((a, raio), (b, raio), (b, r1), (a, r1))]
        s = sorte.random()
        plano([(px, py, z + saliencia) for px, py in cantos], "arco_de_tijolo", [(0, s), (0, s + 0.11), (largura, s + 0.11), (largura, s)])
        for (xa, ya), (xb, yb) in ((cantos[3], cantos[2]), (cantos[1], cantos[0])):
            plano([(xa, ya, z + saliencia), (xb, yb, z + saliencia), (xb, yb, z), (xa, ya, z)], "arco_de_tijolo")


# ---------------------------------------------------------------- muralha

def _pano_de_muro(eixo, onde, para, de, ate, alto, grossura, ameias=True):
    """Muro com a obra velha embaixo, as ameias antigas tapadas e a parede nova em cima."""
    def peca(s0, s1, y0, y1, fora, material, quina=0.0):
        a, b = sorted((onde - para * grossura, onde + para * fora))
        if eixo == "x":
            caixa(s0, s1, y0, y1, a, b, material, quina)
        else:
            caixa(a, b, y0, y1, s0, s1, material, quina)
    velha = min(ALTURA_VELHA, alto - 1.5)
    peca(de, ate, 0, velha - 0.85, 0.0, "tijolo_velho")
    peca(de, ate, 0, 0.55, 0.07, "tijolo_velho", 0.02)
    # Fiadas de placas largas, de tempo em tempo.
    for y in (1.75, 3.05):
        if y < velha - 0.9:
            peca(de, ate, y, y + 0.06, 0.018, "arco_de_tijolo")
    peca(de, ate, velha - 0.85, alto, -0.035, "tijolo_novo")
    s = de + 0.3
    while s < ate - 1.0:
        peca(s, min(s + 1.15, ate), velha - 0.86, velha + sorte.uniform(-0.1, 0.03), 0.0, "tijolo_velho")
        s += 1.95
    s = de + 1.4
    while s < ate:
        # Seteira.
        a, b = sorted((onde - para * 0.1, onde - para * 0.03))
        if eixo == "x":
            caixa(s - 0.07, s + 0.07, 5.35, 6.35, a, b, "breu")
        else:
            caixa(a, b, 5.35, 6.35, s - 0.07, s + 0.07, "breu")
        s += 3.9
    peca(de, ate, alto - 0.12, alto, 0.05, "arco_de_tijolo", 0.01)
    if ameias:
        s = de
        while s < ate - 0.5:
            a, b = sorted((onde - para * 0.45, onde + para * 0.02))
            for y0, y1, folga, mat in ((alto, alto + 0.82, 0.0, "tijolo_novo"), (alto + 0.82, alto + 0.92, 0.05, "travertino")):
                q = 0.015 if folga else 0.0
                if eixo == "x":
                    caixa(s - folga, s + 1.1 + folga, y0, y1, a - folga, b + folga, mat, q)
                else:
                    caixa(a - folga, b + folga, y0, y1, s - folga, s + 1.1 + folga, mat, q)
            s += 2.0


def muralha():
    g = Grupo("muralha")
    _pano_de_muro("x", -18.2, 1, -34, 84, ALTURA_NOVA, 1.8)
    return g


def quartos_da_muralha():
    """Quartos abobadados encostados na muralha, com o caminho de ronda em cima."""
    g = Grupo("quartos_da_muralha")
    for x0, quantos in ((36.0, 5), (1.3, 2)):
        x1 = x0 + quantos * 3.6
        arcada(x0, quantos, 3.6, -14.9, 3.35, 2.1, 1.45, 3.0, "reboco")
        for x, para in ((x0, -1), (x1, 1)):
            cantos = [(x, 0, -14.9), (x, 0, -18.2), (x, 3.35, -18.2), (x, 3.35, -14.9)]
            plano(cantos if para > 0 else cantos[::-1], "reboco")
        for i in range(quantos + 1):
            x = x0 + i * 3.6
            caixa(x - 0.27, x + 0.27, 0, 3.3, -14.95, -14.82, "tijolo_velho", 0.012)
            caixa(x - 0.31, x + 0.31, 1.38, 1.5, -14.95, -14.78, "travertino", 0.012)
        caixa(x0 - 0.1, x1 + 0.1, 3.3, 3.48, -18.2, -14.72, "travertino", 0.02)
        caixa(x0 - 0.05, x1 + 0.05, 0, 0.12, -14.95, -14.6, "travertino", 0.02)
        # Guarda de madeira na ronda.
        n = quantos * 2
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            viga((x, 3.45, -14.86), (x, 4.4, -14.86), 0.08, 0.08, "viga")
        for y in (3.95, 4.36):
            viga((x0, y, -14.86), (x1, y, -14.86), 0.07, 0.06, "viga")
    return g


def torre():
    """Zero no meio da frente, no chão."""
    g = Grupo("torre")
    l, f = 2.5, 3.4
    for y0, y1, mat, folga in ((0, 6.1, "tijolo_velho", 0), (6.1, 10.2, "tijolo_novo", -0.02), (0, 0.9, "tijolo_velho", 0.09), (4.6, 4.72, "travertino", 0.06), (6.05, 6.2, "travertino", 0.07), (9.7, 9.85, "arco_de_tijolo", 0.06), (9.85, 10.0, "arco_de_tijolo", 0.13), (10.0, 10.25, "travertino", 0.22)):
        caixa(-l - folga, l + folga, y0, y1, -f, folga, mat, 0.015 if folga > 0 else 0)
    for s in range(3):
        x = -l - 0.15 + s * 2.1
        for z0, z1 in ((-0.35, 0.15), (-f, -f + 0.5)):
            caixa(x, x + 1.1, 10.25, 11.05, z0, z1, "tijolo_novo")
            caixa(x - 0.05, x + 1.15, 11.05, 11.15, z0 - 0.05, z1 + 0.05, "travertino", 0.015)
    for x in (-l - 0.15, l - 0.35):
        caixa(x, x + 0.5, 10.25, 11.05, -2.1, -1.1, "tijolo_novo")
    # Três janelas em arco em cima e uma seteira embaixo.
    for x in (-1.3, 0, 1.3):
        _janela_em_arco(x, 7.1, 0.35, 0.85, -0.02)
    caixa(-0.08, 0.08, 2.6, 3.7, -0.05, 0.004, "breu")
    return g


def _janela_em_arco(x, y, raio, reto, z):
    curva = [(x + raio, y)] + [(x + raio * math.cos(math.pi * k / 12), y + reto + raio * math.sin(math.pi * k / 12)) for k in range(13)] + [(x - raio, y)]
    plano([(px, py, z + 0.006) for px, py in curva], "breu")
    _aduelas(x, y + reto, raio, z, 0.22, 13, 0.03)
    for s in (-1, 1):
        a, b = sorted((x + s * raio, x + s * (raio + 0.2)))
        caixa(a, b, y, y + reto, z - 0.01, z + 0.03, "arco_de_tijolo")
    caixa(x - raio - 0.25, x + raio + 0.25, y - 0.12, y, z - 0.01, z + 0.09, "travertino", 0.012)


def portao():
    """Muro do portão, que vem da muralha até perto do caminho, e o pilar da ponta."""
    g = Grupo("portao")
    x = 54.0
    _pano_de_muro("z", x, -1, -18.2, -3.7, 6.2, 1.6)
    a, b, c, d = 53.5, 56.1, -3.6, -1.6
    for y0, y1, mat, folga in ((0, 7.4, "tijolo_velho", 0), (0, 0.6, "travertino", 0.12), (0.6, 0.72, "travertino", 0.06), (3.55, 3.7, "travertino", 0.07), (3.7, 3.9, "travertino", 0.14), (6.9, 7.05, "arco_de_tijolo", 0.05), (7.05, 7.2, "arco_de_tijolo", 0.12), (7.2, 7.45, "travertino", 0.22)):
        caixa(a - folga, b + folga, y0, y1, c - folga, d + folga, mat, 0.018 if folga else 0)
    for px in (a - 0.12, b - 0.93):
        caixa(px, px + 1.05, 7.45, 8.2, c - 0.1, d + 0.1, "tijolo_novo")
        caixa(px - 0.05, px + 1.1, 8.2, 8.3, c - 0.15, d + 0.15, "travertino", 0.015)
    # Folha do portão aberta, encostada no muro: tábuas, travessas e cravos de ferro.
    x1 = x - 0.12
    for i in range(9):
        z = -6.75 + i * 0.32
        caixa(x1 - 0.09, x1, 0.06, 4.1 + sorte.uniform(-0.01, 0.01), z, z + 0.312, "porta_velha", 0.008, "y")
    for y in (0.45, 1.6, 2.8, 3.75):
        caixa(x1 - 0.17, x1 - 0.09, y - 0.13, y + 0.13, -6.77, -3.86, "viga", 0.012, "z")
        caixa(x1 - 0.182, x1 - 0.17, y - 0.045, y + 0.045, -6.6, -3.86, "ferro", 0.004)
        for i in range(9):
            torneado((x1 - 0.18, y, -6.59 + i * 0.32), [(0.035, 0), (0.028, 0.016), (0, 0.025)], "bronze", 10, girar("Y", -90), 80)
    # Argola.
    centro = (x1 - 0.2, 1.95, -6.3)
    tubo([(centro[0], centro[1] + 0.13 * math.cos(t), centro[2] + 0.13 * math.sin(t)) for t in [math.tau * k / 20 for k in range(21)]], 0.014, "bronze", 8)
    return g


# ---------------------------------------------------------------- alojamentos

def _alojamento(nome, x0, x1, fundo, frente, alto, quartos, portico):
    g = Grupo(nome)
    passo = (x1 - x0) / quartos
    centros = [x0 + (i + 0.5) * passo for i in range(quartos)]
    portas = [(c - 0.5, c + 0.5, 0.0, 2.15) for c in centros]
    janelas = [(c + 1.0, c + 1.6, 1.3, 1.95) for c in centros]
    vaos = portas + janelas
    parede("x", frente - 0.18, x0, x1, 0, alto, 0.36, "reboco", vaos)
    for x in (x0 + 0.18, x1 - 0.18):
        parede("z", x, fundo, frente - 0.36, 0, alto, 0.36, "reboco")
    # Barra pintada de vermelho, com um friso.
    trechos, cursor = [], x0
    for a, b, _, _ in portas:
        trechos.append((cursor, a - 0.12))
        cursor = b + 0.12
    trechos.append((cursor, x1))
    for a, b in trechos:
        caixa(a, b, 0, 0.98, frente - 0.02, frente + 0.012, "vermelho")
        caixa(a, b, 1.03, 1.055, frente - 0.02, frente + 0.008, "vermelho")
    for x, para in ((x1, 1), (x0, -1)):
        a, b = sorted((x - para * 0.02, x + para * 0.012))
        caixa(a, b, 0, 0.98, fundo, frente + 0.012, "vermelho")
    caixa(x0 + 0.4, x1 - 0.4, 0, alto - 0.1, frente - 1.5, frente - 1.45, "breu")
    caixa(x0 - 0.04, x1 + 0.04, 0, 0.14, frente - 0.1, frente + (1.55 if portico else 0.09), "travertino", 0.02)
    for i, c in enumerate(centros):
        _porta(c, frente, fechada=i % 2 == 1, abertura=35 + 40 * sorte.random())
        _janela(c + 1.3, frente, fechada=i % 2 == 1)
    # Telhado de duas águas.
    meio = (fundo + frente) / 2
    beira = frente + (1.75 if portico else 0.95)
    y_beira = 3.02 if portico else 3.28
    y_topo = y_beira + (beira - meio) * 0.37
    telhado(x0 - 0.3, x1 + 0.3, beira, y_beira, meio, y_topo, 1)
    telhado(x0 - 0.3, x1 + 0.3, 2 * meio - beira, y_beira, meio, y_topo, -1)
    cumeeira(x0 - 0.35, x1 + 0.3, y_topo + 0.06, meio)
    for x, para in ((x0, -1), (x1, 1)):
        y_na_parede = y_beira + (beira - frente) * 0.37 - 0.06
        cantos = [(x, alto - 0.6, frente), (x, alto - 0.6, fundo), (x, y_na_parede, fundo), (x, y_topo - 0.06, meio), (x, y_na_parede, frente)]
        plano(cantos if para > 0 else cantos[::-1], "reboco")
    # Forro de tábuas e caibros aparentes na beira.
    x = x0 - 0.2
    while x < x1 + 0.25:
        viga((x, y_beira - 0.11, beira - 0.04), (x, y_topo - 0.13, meio), 0.09, 0.12, "viga")
        x += 0.62
    y_forro = lambda z: y_beira - 0.035 + (beira - z) * 0.37
    plano([(x0 - 0.28, y_forro(beira), beira), (x0 - 0.28, y_forro(meio), meio), (x1 + 0.28, y_forro(meio), meio), (x1 + 0.28, y_forro(beira), beira)], "porta_velha")
    if portico:
        z = frente + 1.25
        for i in range(quartos + 1):
            x = min(max(x0 + i * passo, x0 + 0.25), x1 - 0.25)
            _pilar(x, z, 2.86)
        viga((x0 - 0.15, 2.95, z), (x1 + 0.15, 2.95, z), 0.2, 0.18, "viga", 0.012)
    return g


def _pilar(x, z, alto):
    caixa(x - 0.25, x + 0.25, 0.1, alto, z - 0.25, z + 0.25, "tijolo_velho", 0.012, "y")
    for y0, y1, f in ((0.0, 0.26, 0.07), (0.26, 0.33, 0.035), (alto - 0.2, alto - 0.12, 0.035), (alto - 0.12, alto, 0.08)):
        caixa(x - 0.25 - f, x + 0.25 + f, y0, y1, z - 0.25 - f, z + 0.25 + f, "travertino", 0.014)
    caixa(x - 0.262, x + 0.262, 0.33, 1.2, z - 0.262, z + 0.262, "vermelho", 0.01)


def _porta(c, frente, fechada, abertura):
    for x in (c - 0.56, c + 0.56):
        caixa(x - 0.07, x + 0.07, 0.1, 2.2, frente - 0.2, frente + 0.05, "viga", 0.01, "y")
    caixa(c - 0.78, c + 0.78, 2.15, 2.36, frente - 0.2, frente + 0.07, "viga", 0.014, "x")
    caixa(c - 0.62, c + 0.62, 0, 0.17, frente - 0.3, frente + 0.16, "travertino", 0.02)
    if fechada:
        for i in range(5):
            x = c - 0.49 + i * 0.196
            caixa(x, x + 0.19, 0.17, 2.15, frente - 0.12, frente - 0.08, "porta_velha", 0.005, "y")
        for k, y in enumerate((0.62, 1.2, 1.8)):
            t = sorte.uniform(-9, 9)
            caixa(c - 0.72, c + 0.72, y - 0.085, y + 0.085, frente + 0.052, frente + 0.085, "tabua_solta", 0.006, "x", girar("Y", t))
            for s in (-0.6, 0.6):
                torneado((c + s, y - s * math.tan(math.radians(t)), frente + 0.085), [(0.014, 0), (0.01, 0.006), (0, 0.008)], "ferro", 8, girar("X", 90), 80)
    else:
        # Folha entreaberta para dentro, presa no batente da esquerda.
        t = math.radians(abertura)
        for i in range(5):
            s0, s1 = i * 0.196, i * 0.196 + 0.19
            m = (s0 + s1) / 2
            x, z = c - 0.49 + math.cos(t) * m, frente - 0.12 - math.sin(t) * m
            caixa(x - 0.095, x + 0.095, 0.17, 2.13, z - 0.02, z + 0.02, "porta_velha", 0.005, "y", girar("Z", abertura))


def _janela(c, frente, fechada):
    y0, y1 = 1.3, 1.95
    for x in (c - 0.33, c + 0.33):
        caixa(x - 0.04, x + 0.04, y0 - 0.05, y1 + 0.05, frente - 0.1, frente + 0.035, "viga", 0.007, "y")
    for y in (y0 - 0.03, y1 + 0.03):
        caixa(c - 0.42, c + 0.42, y - 0.04, y + 0.04, frente - 0.1, frente + 0.05, "viga", 0.007, "x")
    if fechada:
        for i in range(3):
            caixa(c - 0.29 + i * 0.196, c - 0.1 + i * 0.196, y0, y1, frente - 0.07, frente - 0.035, "porta_velha", 0.004, "y")
    else:
        for i in range(3):
            caixa(c - 0.16 + i * 0.16 - 0.012, c - 0.16 + i * 0.16 + 0.012, y0, y1, frente - 0.06, frente - 0.036, "ferro", 0.004, "y")


def alojamento_perto():
    return _alojamento("alojamento_perto", -13.0, 4.5, -8.5, -3.5, 3.62, 4, False)


def alojamento_fundo():
    return _alojamento("alojamento_fundo", 8.5, 34.5, -15.5, -11.5, 3.62, 7, True)


# ---------------------------------------------------------------- peças do pátio (zero no chão, no meio)

def poste_de_treino():
    g = Grupo("poste_de_treino")
    perfil = [(0.13, 0)] + [(0.128 + 0.006 * math.sin(k * 2.1), 0.12 * k) for k in range(1, 16)] + [(0.12, 1.88), (0.09, 1.93), (0, 1.95)]
    torneado((0, 0, 0), perfil, "poste", 14, vinco=50)
    viga((0, 1.38, -0.5), (0, 1.38, 0.5), 0.13, 0.13, "poste", 0.02)
    # Marcas de golpe.
    for _ in range(16):
        y, a = sorte.uniform(0.7, 1.75), sorte.uniform(110, 250)
        r = 0.127
        caixa(r * math.cos(math.radians(a)) - 0.012, r * math.cos(math.radians(a)) + 0.012, y - 0.008, y + 0.008, r * math.sin(math.radians(a)) - 0.045, r * math.sin(math.radians(a)) + 0.045, "tabua_solta", 0.003, "z", girar("X", sorte.uniform(-25, 25)))
    # Onde se corta: braços e pernas, enrolados em pano vermelho e corda.
    for lado in (-1, 1):
        _enrolado((0, 1.38, 0.33 * lado), 0.115, 0.26, "X")
    _enrolado((0, 0.45, 0), 0.185, 0.42, None)
    torneado((0, 1.3, 0), [(0.135, 0), (0.155, 0.02), (0.155, 0.13), (0.135, 0.16)], "corda", 14, vinco=70)
    return g


def _enrolado(centro, raio, comprimento, deitado):
    voltas = 7
    perfil = [(raio * 0.7, -comprimento / 2)]
    for k in range(voltas):
        y = -comprimento / 2 + comprimento * k / voltas
        perfil += [(raio * 0.95, y + 0.002), (raio * sorte.uniform(1.0, 1.07), y + comprimento / voltas * 0.5), (raio * 0.96, y + comprimento / voltas * 0.96)]
    perfil.append((raio * 0.7, comprimento / 2))
    giro = girar("X", 90) if deitado else None
    torneado(centro, perfil, "pano_vermelho", 18, giro, 75)
    for y in (-comprimento * 0.36, comprimento * 0.36):
        faixa = [(raio * 1.0, y - 0.014), (raio * 1.12, y - 0.007), (raio * 1.12, y + 0.007), (raio * 1.0, y + 0.014)]
        torneado(centro, faixa, "corda", 18, giro, 90)


def altar():
    """Altar de mármore com base e tampo moldurados e a bacia de bronze do fogo."""
    g = Grupo("altar")
    caixa(-0.75, 0.75, 0, 0.18, -0.6, 0.6, "travertino", 0.02)
    for f, y0, y1 in ((0.1, 0.18, 0.27), (0.07, 0.27, 0.31), (0.035, 0.31, 0.35), (0.0, 0.35, 0.9), (0.03, 0.9, 0.93), (0.065, 0.93, 0.97), (0.1, 0.97, 1.05)):
        caixa(-0.38 - f, 0.38 + f, y0, y1, -0.32 - f, 0.32 + f, "marmore", 0.012)
    # Painel rebaixado e coroa de folhas na frente.
    for a, b, y0, y1 in ((-0.33, 0.33, 0.81, 0.85), (-0.33, 0.33, 0.4, 0.44), (-0.33, -0.29, 0.44, 0.81), (0.29, 0.33, 0.44, 0.81)):
        caixa(a, b, y0, y1, 0.31, 0.334, "marmore", 0.006)
    for k in range(18):
        t = math.tau * k / 18
        for r, inclina in ((0.105, 28), (0.128, -28)):
            x, y = r * math.sin(t), 0.625 + r * math.cos(t)
            torneado((x, y, 0.322), [(0, -0.032), (0.013, -0.01), (0.013, 0.006), (0, 0.034)], "marmore", 6, girar("Y", math.degrees(t) + 90 + inclina), 180)
    # Rolos dos lados do tampo.
    for x in (-0.4, 0.4):
        torneado((x, 1.1, 0), [(0, -0.4), (0.06, -0.4), (0.07, -0.385), (0.055, -0.34), (0.05, 0), (0.055, 0.34), (0.07, 0.385), (0.06, 0.4), (0, 0.4)], "marmore", 18, girar("X", 90), 50)
    torneado((0, 1.05, 0), [(0.1, 0), (0.12, 0.012), (0.07, 0.03), (0.2, 0.075), (0.27, 0.12), (0.28, 0.128), (0.265, 0.128), (0.19, 0.092), (0, 0.082)], "bronze", 28)
    for _ in range(26):
        t, r = sorte.uniform(0, math.tau), 0.17 * math.sqrt(sorte.random())
        s = sorte.uniform(0.018, 0.038)
        x, z = r * math.cos(t), r * math.sin(t)
        caixa(x - s, x + s, 1.14, 1.14 + s * 1.5, z - s, z + s, "cinza", 0.006, None, girar("Z", sorte.uniform(0, 90)))
    return g


def alvo_de_palha():
    """Alvo redondo de palha trançada num tripé, virado para +z."""
    g = Grupo("alvo_de_palha")
    deitado = girar("X", 78)
    perfil = [(0, 0.1)]
    for k in range(8):
        r = 0.07 * k
        perfil += [(r + 0.012, 0.085), (r + 0.036, 0.105), (r + 0.06, 0.085)]
    perfil += [(0.6, 0.05), (0.6, -0.05), (0.55, -0.09), (0, -0.09)]
    torneado((0, 1.05, 0), perfil, "palha", 30, deitado, 80)
    for r in (0.17, 0.42):
        torneado((0, 1.05, 0.0), [(r - 0.022, 0.107), (r + 0.022, 0.107)], "pano_vermelho", 30, deitado)
    for de, ate in (((-0.5, 0, 0.28), (0, 2.0, -0.2)), ((0.5, 0, 0.28), (0, 2.0, -0.2)), ((0, 0, -0.75), (0, 2.0, -0.2))):
        viga(de, ate, 0.06, 0.05, "viga")
    viga((-0.42, 0.46, 0.15), (0.42, 0.46, 0.15), 0.05, 0.05, "viga")
    return g


def _espada_de_madeira(x, y, z, giro):
    m = Matrix.Translation(ponto(x, y, z)) @ giro
    for perfil in ([(0, -0.02), (0.022, -0.012), (0.022, 0.012), (0, 0.024)],):
        torneado((0, 0, 0), perfil, "trelica", 10, m)
    for x0, x1, y0, y1, l in ((-0.013, 0.013, 0.02, 0.13, 0.013), (-0.045, 0.045, 0.13, 0.165, 0.02), (-0.022, 0.022, 0.165, 0.85, 0.009)):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0, (y0 + y1) / 2)) @ Matrix.Diagonal((x1 - x0, l * 2, y1 - y0, 1)), verts=bm.verts)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.004, segments=1, affect="EDGES")
        base._grupo.juntar(bm, "trelica", 2, matriz=m)


def _escudo_de_vime(x, y, z, giro):
    """Escudo de treino, oval e trançado, virado para +z."""
    m = Matrix.Translation(ponto(x, y, z)) @ giro @ Matrix.Diagonal((0.72, 1, 1.05, 1)) @ girar("X", 90)
    torneado((0, 0, 0), [(0, 0.075), (0.2, 0.062), (0.36, 0.036), (0.47, 0.0), (0.47, -0.014), (0.36, 0.02), (0, 0.055)], "vime", 28, m, 60)
    torneado((0, 0, 0), [(0.455, -0.022), (0.488, -0.018), (0.492, 0.004), (0.47, 0.014), (0.452, 0.006)], "couro", 28, m, 60)
    torneado((0, 0, 0), [(0.1, 0.066), (0.098, 0.076), (0.066, 0.1), (0.03, 0.118), (0, 0.122)], "trelica", 18, m, 60)


def cavalete():
    """Cavalete com espadas de madeira e escudos de vime encostados."""
    g = Grupo("cavalete")
    for x in (-0.95, 0.95):
        viga((x, 0, 0.32), (x, 1.12, 0), 0.065, 0.055, "viga")
        viga((x, 0, -0.32), (x, 1.12, 0), 0.065, 0.055, "viga")
        viga((x, 0.35, -0.24), (x, 0.35, 0.24), 0.05, 0.04, "viga")
    viga((-1.08, 1.05, 0), (1.08, 1.05, 0), 0.085, 0.075, "viga", 0.012)
    viga((-1.0, 0.35, 0.05), (1.0, 0.35, 0.05), 0.05, 0.04, "viga")
    for i in range(6):
        _espada_de_madeira(-0.75 + i * 0.3 + sorte.uniform(-0.03, 0.03), 0.27, 0.27 + sorte.uniform(-0.02, 0.02), girar("X", 17 + sorte.uniform(-2, 2)) @ girar("Y", sorte.uniform(-4, 4)))
    _escudo_de_vime(-1.35, 0.5, 0.2, girar("X", 15) @ girar("Y", 6))
    _escudo_de_vime(-1.62, 0.49, 0.34, girar("X", 18) @ girar("Y", -9))
    return g


def banco():
    g = Grupo("banco")
    caixa(-0.8, 0.8, 0.47, 0.54, -0.21, 0.21, "tabua_solta", 0.014, "x")
    for x in (-0.6, 0.6):
        for z in (-0.13, 0.13):
            viga((x * 1.12, 0, z * 1.4), (x, 0.49, z), 0.06, 0.06, "viga")
        viga((x * 1.06, 0.22, -0.15), (x * 1.06, 0.22, 0.15), 0.04, 0.035, "viga")
    return g


def anforas():
    """Três ânforas encostadas, de barro."""
    g = Grupo("anforas")
    perfil = [(0, 0), (0.03, 0.01), (0.035, 0.1), (0.08, 0.2), (0.15, 0.36), (0.175, 0.52), (0.165, 0.66), (0.1, 0.76), (0.05, 0.81), (0.045, 0.96), (0.062, 0.98), (0.062, 1.01), (0.045, 1.015), (0.036, 0.97), (0.036, 0.88)]
    for x, z, gx, gy in ((-0.34, 0, 14, 4), (0.03, 0.03, 17, -5), (0.42, -0.02, 13, 9)):
        m = girar("X", gx) @ girar("Y", gy)
        torneado((x, 0, z), perfil, "barro", 24, m, 60)
        for s in (-1, 1):
            alca = [(s * 0.047, 0.93), (s * 0.1, 0.94), (s * 0.125, 0.9), (s * 0.125, 0.8), (s * 0.105, 0.735)]
            pontos = [Matrix.Translation(ponto(x, 0, z)) @ m @ Vector((a, 0, b)) for a, b in alca]
            tubo([(p.x, p.z, -p.y) for p in pontos], 0.015, "barro", 8)
    return g


def tanque():
    """Tanque de água de tijolo, rebocado por dentro."""
    g = Grupo("tanque")
    for x0, x1, z0, z1 in ((-1.1, 1.1, 0.42, 0.6), (-1.1, 1.1, -0.6, -0.42), (-1.1, -0.92, -0.42, 0.42), (0.92, 1.1, -0.42, 0.42)):
        caixa(x0, x1, 0, 0.62, z0, z1, "tijolo_velho")
        caixa(x0 - 0.03, x1 + 0.03, 0.62, 0.7, z0 - 0.03, z1 + 0.03, "travertino", 0.014)
    g.usar("agua")
    plano([(-0.93, 0.53, 0.43), (0.93, 0.53, 0.43), (0.93, 0.53, -0.43), (-0.93, 0.53, -0.43)], "breu")
    return g


def estandarte():
    """Vexilo: haste com ponta, travessa e o pano, que balança no jogo."""
    g = Grupo("estandarte")
    torneado((0, 0, 0), [(0.035, 0), (0.032, 4.1), (0.0, 4.12)], "viga", 12, vinco=60)
    torneado((0, 4.08, 0), [(0.045, 0), (0.05, 0.03), (0.03, 0.06), (0.05, 0.1), (0.055, 0.16), (0.03, 0.27), (0, 0.42)], "bronze", 12, Matrix.Diagonal((1, 0.45, 1, 1)), 60)
    viga((-0.5, 3.85, 0.06), (0.5, 3.85, 0.06), 0.045, 0.045, "viga")
    for x in (-0.5, 0.5):
        torneado((x, 3.85, 0.06), [(0, -0.05), (0.035, -0.02), (0.035, 0.02), (0, 0.05)], "bronze", 12, girar("Y", 90))
    torneado((0, 3.78, 0.02), [(0.05, 0), (0.06, 0.02), (0.06, 0.12), (0.05, 0.14)], "corda", 12)
    caixa(-0.42, 0.42, 0, 0.18, -0.3, 0.3, "travertino", 0.02)
    g.usar("pano")
    largura, altura = 0.86, 1.05
    superficie(lambda u, v: (largura * (u - 0.5), 3.83 - altura * v, 0.095), 18, 22, "pano_vermelho", largura, -altura)
    return g


def lenha():
    g = Grupo("lenha")
    for fila in range(4):
        for i in range(7 - fila):
            x = (i - (6 - fila) / 2) * 0.17 + sorte.uniform(-0.012, 0.012)
            r, meio = sorte.uniform(0.065, 0.085), sorte.uniform(0.38, 0.44)
            torneado((x, 0.08 + fila * 0.145, sorte.uniform(-0.03, 0.03)), [(0, -meio), (r * 0.95, -meio), (r, -meio + 0.02), (r * 0.97, meio - 0.02), (r * 0.93, meio), (0, meio)], "tronco", 9, girar("X", 90) @ girar("Y", sorte.uniform(-3, 3)), 50)
    return g


def pedrinhas():
    """Pedras soltas do chão, em três tamanhos, para espalhar pela cena."""
    g = Grupo("pedrinhas")
    for i in range(3):
        g.usar("pedra_%d" % i)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.05)
        for v in bm.verts:
            v.co = Vector((v.co.x * 1.2, v.co.y, v.co.z * 0.62)) * sorte.uniform(0.86, 1.12)
        for f in bm.faces:
            f.smooth = True
        base._grupo.juntar(bm, "travertino")
    return g


# ---------------------------------------------------------------- árvores do lado de fora

def pinheiro():
    """Pinheiro-manso, de copa em guarda-chuva. Só é visto de longe, por cima da muralha."""
    g = Grupo("pinheiro")
    alto = 13.0
    tubo([(0, 0, 0), (0.15, 4, 0.1), (0.05, 8, 0), (0.2, alto - 1.5, 0)], 0.32, "tronco", 10, 0.17)
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for i in range(11):
        a = math.tau * i / 11 + sorte.uniform(-0.2, 0.2)
        d = sorte.uniform(1.6, 3.6)
        fim = (0.2 + math.cos(a) * d, alto + sorte.uniform(-0.2, 0.35) - 0.06 * d * d, math.sin(a) * d)
        tubo([(0.1, alto - 3.4 + sorte.random(), 0), (math.cos(a) * d * 0.55, alto - 1.1, math.sin(a) * d * 0.55), fim], 0.12, "tronco", 6, 0.03)
        _copa(bm, camada, fim, 1.6, 0.42, 620, (0.16, 0.3))
    _copa(bm, camada, (0.2, alto + 0.35, 0), 2.5, 0.5, 1300, (0.16, 0.3))
    base._grupo.juntar(bm, "pinheiro", uv_pronto=True)
    return g


def _copa(bm, camada, centro, raio, achatada, quantos, tamanho=(0.35, 0.6)):
    c = ponto(*centro)
    for _ in range(quantos):
        d = Vector((sorte.gauss(0, 1), sorte.gauss(0, 1), sorte.gauss(0, 1))).normalized()
        if d.z < -0.35:
            d.z *= -0.4
        r = raio * sorte.uniform(0.6, 1.02)
        onde = c + Vector((d.x * r, d.y * r, d.z * r * achatada))
        virado = (d + Vector((sorte.uniform(-0.6, 0.6), sorte.uniform(-0.6, 0.6), sorte.uniform(0, 0.9)))).normalized()
        base._ramo(bm, camada, onde, virado, sorte.uniform(*tamanho))


def cipreste():
    g = Grupo("cipreste")
    torneado((0, 0, 0), [(0.2, 0), (0.16, 2.0)], "tronco", 8)
    torneado((0, 1.0, 0), [(0, 0), (0.75, 1.2), (0.85, 4), (0.55, 8.5), (0, 11.6)], "sombra_da_sebe", 10, vinco=180)
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for _ in range(2600):
        t = sorte.random() ** 0.8
        y = 1.0 + 12.0 * t
        r = 1.0 * math.sin(math.pi * min(0.16 + 0.84 * t, 1)) ** 0.6 * sorte.uniform(0.85, 1.08)
        a = sorte.uniform(0, math.tau)
        n = Vector((math.cos(a), math.sin(a), sorte.uniform(0.2, 1.4))).normalized()
        base._ramo(bm, camada, Vector((math.cos(a) * r, math.sin(a) * r, y)), n, sorte.uniform(0.3, 0.5))
    base._grupo.juntar(bm, "cipreste", uv_pronto=True)
    return g


MODELOS = (muralha, quartos_da_muralha, torre, portao, alojamento_perto, alojamento_fundo, poste_de_treino, altar,
           alvo_de_palha, cavalete, banco, anforas, tanque, estandarte, lenha, pedrinhas, pinheiro, cipreste)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pedidos = sys.argv[1:]
    for modelo in MODELOS:
        if not pedidos or modelo.__name__ in pedidos:
            sorte.seed(modelo.__name__)
            base.sorte.seed(modelo.__name__)
            gravar(modelo(), SAIDA)


if __name__ == "__main__":
    principal()
