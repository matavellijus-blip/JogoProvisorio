"""Modela o ônibus da turma (fim da cena 2 e cena 3) e grava os arquivos .gltf que o Godot usa.
As medidas estão em metros. A origem fica no chão, no meio do ônibus; a frente é +z e a porta fica em -x.

Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_onibus.py [--tinta]
  --tinta  refaz as imagens da lataria (arte/texturas/lataria_*.jpg)."""
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

import construir_casa as base
from construir_casa import Grupo, caixa, gravar, ponto, superficie, torneado, tubo

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "onibus")
TEXTURAS = os.path.join(base.RAIZ, "arte", "texturas")

base.MATERIAIS.update({
    "amarelo": ("lataria", 2.6, (0.86, 0.5, 0.05), None),
    "por_dentro": ("lataria", 2.6, (0.62, 0.66, 0.62), None),
    "forro": ("lataria", 2.6, (0.8, 0.81, 0.77), None),
    "friso": (None, 0.45, (0.025, 0.025, 0.027), 0.0),
    "chao_onibus": ("rubber_tiles", 1.6, (1, 1, 1), None),
    "napa": ("leather_white", 0.5, (0.17, 0.27, 0.24), None),
    "napa_escura": ("leather_white", 0.5, (0.09, 0.095, 0.1), None),
    "pneu": (None, 0.85, (0.022, 0.022, 0.023), 0.0),
    "aro": (None, 0.45, (0.75, 0.74, 0.7), 0.2),
    "aluminio": (None, 0.35, (0.62, 0.63, 0.64), 1.0),
    "lente_vermelha": (None, 0.15, (0.45, 0.012, 0.01), 0.0),
    "lente_ambar": (None, 0.15, (0.8, 0.25, 0.01), 0.0),
    "farol": (None, 0.06, (0.75, 0.77, 0.8), 0.6),
    "espelho": (None, 0.03, (0.7, 0.75, 0.8), 1.0),
    "vidro_onibus": (None, 0.05, (0.2, 0.26, 0.25, 0.1), 0.0),
})

# Medidas que scripts/onibus.gd também usa.
PISO = 0.8
EIXO_FRENTE, EIXO_TRAS = 5.6, -1.7
RAIO = 0.48
PORTA = (3.92, 4.78)

LADO = 1.2  # metade da largura, por fora
SAIA = 0.5
PEITORIL, VERGA = 1.6, 2.65
FUNDO, FRENTE = -5.36, 5.36
COLUNAS = [-5.26, -3.44, -1.62, 0.2, 2.02, 3.84]
ARCO = 0.58


def recorte(z):
    """Altura da borda de baixo da lataria, que sobe em volta das rodas."""
    alto = SAIA
    for eixo in (EIXO_FRENTE, EIXO_TRAS):
        if abs(z - eixo) < ARCO:
            alto = max(alto, RAIO + math.sqrt(ARCO ** 2 - (z - eixo) ** 2))
    return alto


def prisma(contorno, eixo, de, ate, material, quina=0.0, vinco=40):
    """Contorno fechado que se estende em linha reta. eixo "x": pontos (z, y); eixo "z": pontos (x, y)."""
    bm = bmesh.new()
    pontas = []
    for onde in (de, ate):
        pontas.append([bm.verts.new(ponto(onde, b, a) if eixo == "x" else ponto(a, b, onde)) for a, b in contorno])
    n = len(contorno)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([pontas[0][i], pontas[0][j], pontas[1][j], pontas[1][i]])
    bm.faces.new(pontas[0])
    bm.faces.new(pontas[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if quina:
        duras = [a for a in bm.edges if a.calc_face_angle(0) > math.radians(vinco)]
        bmesh.ops.bevel(bm, geom=duras, offset=quina, segments=2, profile=0.6, affect="EDGES", clamp_overlap=True)
    for face in bm.faces:
        face.smooth = True
    base.marcar_vincos(bm, vinco)
    base._grupo.juntar(bm, material)


def casco(secoes, material, vinco=40, tampas=True, aberto=False, por_dentro=False):
    """Pele que liga várias seções com o mesmo número de pontos (coordenadas do Godot).
    "por_dentro" vira a pele para quem está dentro dela, como em um teto."""
    bm = bmesh.new()
    aneis = [[bm.verts.new(ponto(*p)) for p in secao] for secao in secoes]
    n = len(aneis[0])
    for a, b in zip(aneis, aneis[1:]):
        for i in range(n - 1 if aberto else n):
            j = (i + 1) % n
            bm.faces.new([a[i], a[j], b[j], b[i]])
    if tampas:
        bm.faces.new(aneis[0])
        bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if aberto:
        meio = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
        para_fora = sum((f.calc_center_median() - meio).dot(f.normal) for f in bm.faces) > 0
        if para_fora == por_dentro:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    for face in bm.faces:
        face.smooth = True
    base.marcar_vincos(bm, vinco)
    base._grupo.juntar(bm, material)


def curva_do_teto(largura, base_y, alto, n=18):
    """Do lado +x ao lado -x, com os cantos bem arredondados."""
    pontos = []
    for i in range(n + 1):
        a = math.pi * i / n
        c, s = math.cos(a), math.sin(a)
        pontos.append((largura * math.copysign(abs(c) ** 0.5, c), base_y + alto * abs(s) ** 0.62))
    return pontos


def deitado(lado):
    """Faz um torneado apontar para +x ou -x."""
    return Matrix.Rotation(math.radians(90 * lado), 4, "Y")


def para_frente(lado):
    """Faz um torneado apontar para +z (lado 1) ou -z (lado -1)."""
    return Matrix.Rotation(math.radians(90 * lado), 4, "X")


# ---------------------------------------------------------------- lataria

def carroceria():
    g = Grupo("onibus")
    g.usar("lataria")
    _laterais()
    _traseira()
    _teto()
    _nariz()
    _frisos()
    g.usar("interior")
    _interior()
    g.usar("detalhes")
    _luzes()
    _retrovisores()
    g.usar("vidros")
    _vidros()
    return g


def _laterais():
    for lado in (-1, 1):
        a, b = sorted((lado * LADO, lado * (LADO - 0.035)))
        trechos = [(FUNDO, FRENTE)] if lado > 0 else [(FUNDO, PORTA[0]), (PORTA[1], FRENTE)]
        for z0, z1 in trechos:
            zs = sorted({z0, z1, *[z for eixo in (EIXO_FRENTE, EIXO_TRAS) for z in np.linspace(eixo - ARCO, eixo + ARCO, 25) if z0 < z < z1]})
            prisma([(z, recorte(z)) for z in zs] + [(z1, PEITORIL), (z0, PEITORIL)], "x", a, b, "amarelo")
        # Caixa de roda, vista por baixo da lataria.
        n = 14
        volta = [(EIXO_TRAS + (ARCO + 0.01) * math.cos(math.pi * i / n), RAIO + (ARCO + 0.01) * math.sin(math.pi * i / n)) for i in range(n + 1)]
        casco([[(lado * 1.17, y, z) for z, y in volta], [(lado * 0.72, y, z) for z, y in volta]], "friso", 60, tampas=False, aberto=True, por_dentro=True)
        # Faixa acima das janelas.
        caixa(a, b, VERGA, 2.82, FUNDO, FRENTE, "amarelo")
        for z in COLUNAS:
            caixa(a, b, PEITORIL, VERGA, z - 0.05, z + 0.05, "friso", 0.006, "y")
        caixa(a, b, PEITORIL, VERGA, FRENTE - 0.1, FRENTE, "amarelo", 0, "y")
        caixa(a, b, PEITORIL, VERGA, FUNDO, COLUNAS[0] - 0.04, "amarelo", 0, "y")
        if lado < 0:
            # Batente da porta, de cima a baixo.
            for z0, z1 in ((PORTA[0] - 0.04, PORTA[0]), (PORTA[1], PORTA[1] + 0.05)):
                caixa(a - 0.004, b, SAIA, 2.68, z0, z1, "friso", 0.004, "y")
            caixa(a, b, PEITORIL, VERGA, PORTA[1] + 0.05, PORTA[1] + 0.09, "amarelo", 0, "y")


def _traseira():
    vaos = [(-0.42, 0.42, 1.72, 2.5), (-1.04, -0.58, 1.72, 2.5), (0.58, 1.04, 1.72, 2.5)]
    base.parede("x", FUNDO + 0.02, -LADO + 0.004, LADO - 0.004, SAIA, 2.82, 0.04, "amarelo", vaos)
    for x0, x1, y0, y1 in vaos:
        base.moldura("x", FUNDO, -1, x0, x1, y0, y1, 0.035, 0.012, "friso", True)
        _borracha(x0, x1, y0, y1, FUNDO, FUNDO + 0.062)
    # Porta de emergência: contorno e maçaneta.
    for x0, x1, y0, y1 in ((-0.56, -0.545, 0.72, 2.66), (0.545, 0.56, 0.72, 2.66), (-0.56, 0.56, 2.645, 2.66), (-0.56, 0.56, 0.72, 0.735)):
        caixa(x0, x1, y0, y1, FUNDO - 0.012, FUNDO + 0.01, "friso", 0.003)
    caixa(0.3, 0.48, 1.4, 1.43, FUNDO - 0.05, FUNDO - 0.02, "aluminio", 0.008)
    caixa(0.44, 0.48, 1.38, 1.45, FUNDO - 0.03, FUNDO, "aluminio", 0.004)
    caixa(-1.16, 1.16, 0.4, 0.64, FUNDO - 0.13, FUNDO + 0.02, "friso", 0.03)


def _borracha(x0, x1, y0, y1, z0, z1):
    """Forra a espessura do vão de uma janela, por dentro."""
    g = 0.014
    for a, b, c, d in ((x0, x0 + g, y0, y1), (x1 - g, x1, y0, y1), (x0, x1, y0, y0 + g), (x0, x1, y1 - g, y1)):
        caixa(a, b, c, d, z0, z1, "friso")


def _teto():
    # Casca de fora, que fecha arredondada na frente e atrás.
    secoes = []
    for z, menos, desce in ((FUNDO - 0.02, 0.05, 0.12), (FUNDO + 0.03, 0.015, 0.05), (FUNDO + 0.14, 0, 0.012), (FUNDO + 0.35, 0, 0), (FRENTE - 0.35, 0, 0), (FRENTE - 0.14, 0, 0.012), (FRENTE - 0.02, 0.015, 0.05), (FRENTE + 0.05, 0.05, 0.12)):
        secoes.append([(x, y, z) for x, y in curva_do_teto(LADO - menos, 2.76, 0.37 - desce)])
    casco(secoes, "amarelo", 50, aberto=True)
    # Costelas do teto, com uma emenda a cada janela.
    for z in np.linspace(FUNDO + 0.3, FRENTE - 0.3, 12):
        por_fora = curva_do_teto(LADO + 0.006, 2.76, 0.377)
        casco([[(x, y, z - 0.028) for x, y in por_fora], [(x, y, z + 0.028) for x, y in por_fora]], "amarelo", 50, tampas=False, aberto=True)
    # Saídas de emergência no teto.
    for z in (-3.1, 1.9):
        caixa(-0.36, 0.36, 3.12, 3.16, z - 0.36, z + 0.36, "amarelo", 0.014)
        caixa(-0.3, 0.3, 3.15, 3.185, z - 0.3, z + 0.3, "forro", 0.016)
        caixa(-0.05, 0.05, 3.18, 3.2, z + 0.2, z + 0.23, "friso", 0.004)
    # Antena e respiro.
    torneado((0.5, 3.1, 3.4), [(0.09, 0), (0.09, 0.04), (0.13, 0.05), (0.13, 0.075), (0, 0.1)], "aluminio", 24)
    # Forro por dentro.
    dentro = curva_do_teto(LADO - 0.05, 2.66, 0.36, 18)
    casco([[(x, y, FUNDO + 0.05) for x, y in dentro], [(x, y, FRENTE - 0.04) for x, y in dentro]], "forro", 50, tampas=False, aberto=True, por_dentro=True)
    for z in np.linspace(FUNDO + 0.3, FRENTE - 0.3, 12):
        nervura = curva_do_teto(LADO - 0.058, 2.66, 0.352, 18)
        casco([[(x, y, z - 0.035) for x, y in nervura], [(x, y, z + 0.035) for x, y in nervura]], "por_dentro", 50, tampas=False, aberto=True, por_dentro=True)


def _nariz():
    # Parede da frente, com o para-brisa em duas folhas.
    base.parede("x", FRENTE - 0.02, -LADO + 0.004, LADO - 0.004, 0.62, 2.82, 0.04, "amarelo", [(-1.1, -0.025, 1.68, 2.62), (0.025, 1.1, 1.68, 2.62)])
    for x0, x1 in ((-1.1, -0.025), (0.025, 1.1)):
        base.moldura("x", FRENTE, 1, x0, x1, 1.68, 2.62, 0.03, 0.012, "friso", True)
        _borracha(x0, x1, 1.68, 2.62, FRENTE - 0.062, FRENTE)
    # Capô: desce e estreita até a grade.
    def secao(z, meia, topo, baixo):
        lados = [(-meia, baixo), (-meia, topo - 0.17), (-meia + 0.03, topo - 0.08), (-meia + 0.11, topo - 0.025), (-meia * 0.5, topo)]
        return [(x, y, z) for x, y in lados + [(-x, y) for x, y in lados[::-1]]]
    casco([secao(FRENTE - 0.01, 0.92, 1.62, 0.62), secao(5.9, 0.9, 1.56, 0.62), secao(6.45, 0.86, 1.47, 0.6), secao(6.66, 0.84, 1.4, 0.6), secao(6.73, 0.81, 1.3, 0.62)], "amarelo", 38)
    # Vinco no meio do capô e as dobradiças.
    casco([[(-0.13, 1.6, 5.4), (0.13, 1.6, 5.4), (0.09, 1.645, 5.4), (-0.09, 1.645, 5.4)], [(-0.1, 1.42, 6.62), (0.1, 1.42, 6.62), (0.07, 1.45, 6.6), (-0.07, 1.45, 6.6)]], "amarelo", 30)
    # Para-lamas em volta das rodas da frente.
    n = 18
    dentro = [(EIXO_FRENTE + ARCO * math.cos(math.pi * i / n), RAIO + ARCO * math.sin(math.pi * i / n)) for i in range(n + 1)]
    fora = [(5.3, 0.5), (5.3, 1.17), (6.2, 1.14), (6.38, 1.08), (6.5, 0.97), (6.56, 0.8), (6.56, 0.5)]
    for lado in (-1, 1):
        a, b = sorted((lado * 0.8, lado * (LADO - 0.015)))
        prisma(dentro + fora, "x", a, b, "amarelo", 0.03, 25)
        casco([[(lado * 1.15, y, z) for z, y in dentro], [(lado * 0.72, y, z) for z, y in dentro]], "friso", 60, tampas=False, aberto=True, por_dentro=True)
        # Faróis redondos dentro de um aro.
        torneado((lado * 0.67, 1.08, 6.71), [(0, 0.03), (0.115, 0.02), (0.125, 0.045), (0.14, 0.04), (0.145, 0)], "aluminio", 32, para_frente(1))
        torneado((lado * 0.67, 1.08, 6.715), [(0.113, 0.02), (0.08, 0.045), (0, 0.055)], "farol", 28, para_frente(1), 180)
        torneado((lado * 0.67, 0.86, 6.715), [(0.06, 0), (0.055, 0.025), (0, 0.035)], "lente_ambar", 20, para_frente(1))
        caixa(lado * 0.62 - 0.03, lado * 0.62 + 0.03, 1.52, 1.54, 5.42, 5.9, "friso", 0.005)
    # Grade
    caixa(-0.46, 0.46, 0.76, 1.26, 6.7, 6.735, "friso", 0.006)
    for i in range(9):
        y = 0.79 + 0.055 * i
        caixa(-0.45, 0.45, y, y + 0.022, 6.73, 6.752, "aluminio", 0.005)
    for x0, x1, y0, y1 in ((-0.49, -0.45, 0.73, 1.29), (0.45, 0.49, 0.73, 1.29), (-0.49, 0.49, 1.26, 1.3), (-0.49, 0.49, 0.72, 0.76)):
        caixa(x0, x1, y0, y1, 6.71, 6.76, "aluminio", 0.006)
    caixa(-1.17, 1.17, 0.4, 0.64, 6.72, 6.88, "friso", 0.035)
    # Limpadores
    for x in (-0.95, 0.2):
        tubo([(x, 1.66, 5.39), (x + 0.5, 1.95, 5.385)], 0.008, "friso", 6)
        caixa(x + 0.2, x + 0.72, 1.83, 1.845, 5.375, 5.39, "friso", giro=Matrix.Rotation(-0.3, 4, "Y"))


def _frisos():
    for y0, y1 in ((0.56, 0.63), (1.12, 1.17), (1.5, 1.56)):
        for lado in (-1, 1):
            a, b = sorted((lado * (LADO - 0.005), lado * (LADO + 0.014)))
            trechos = [(FUNDO + 0.02, FRENTE - 0.02)] if lado > 0 else [(FUNDO + 0.02, PORTA[0] - 0.05), (PORTA[1] + 0.06, FRENTE - 0.02)]
            for z0, z1 in trechos:
                if y0 < 1.0:
                    for eixo in (EIXO_TRAS, EIXO_FRENTE):
                        if z0 < eixo - ARCO < z1:
                            caixa(a, b, y0, y1, z0, eixo - ARCO, "friso", 0.006)
                            z0 = eixo + ARCO
                    if z0 >= z1:
                        continue
                caixa(a, b, y0, y1, z0, z1, "friso", 0.006)
        if y0 > 1.0:
            for x0, x1 in ((-LADO, -0.57), (0.57, LADO)):
                caixa(x0, x1, y0, y1, FUNDO - 0.014, FUNDO + 0.005, "friso", 0.006)
    # Emendas verticais das chapas, com rebites.
    for lado in (-1, 1):
        for z in (-4.35, -2.53, -0.71, 1.11, 2.93):
            a, b = sorted((lado * (LADO - 0.002), lado * (LADO + 0.004)))
            caixa(a, b, max(0.64, recorte(z)), 1.12, z - 0.02, z + 0.02, "amarelo", 0.001)
            for y in np.arange(max(0.7, recorte(z) + 0.05), 1.1, 0.09):
                torneado((lado * (LADO + 0.003), y, z), [(0.007, 0), (0.005, 0.003), (0, 0.004)], "amarelo", 8, deitado(lado), 180)
    # Tampa do tanque e do compartimento da bateria.
    caixa(LADO - 0.01, LADO + 0.006, 0.68, 1.06, 2.2, 2.75, "amarelo", 0.008)
    caixa(LADO, LADO + 0.014, 0.85, 0.88, 2.28, 2.34, "aluminio", 0.004)
    caixa(-LADO - 0.006, -LADO + 0.01, 0.68, 1.06, 1.6, 2.1, "amarelo", 0.008)
    caixa(-LADO - 0.014, -LADO, 0.85, 0.88, 1.98, 2.04, "aluminio", 0.004)
    # Fundo escuro, para o sol não passar por baixo do piso.
    caixa(-1.12, 1.12, 0.52, 0.6, FUNDO + 0.05, EIXO_TRAS - ARCO, "friso")
    caixa(-0.7, 0.7, 0.45, 0.6, EIXO_TRAS - ARCO, EIXO_TRAS + ARCO, "friso")
    caixa(-0.98, 1.12, 0.52, 0.6, EIXO_TRAS + ARCO, 5.0, "friso")
    caixa(-0.7, 0.7, 0.45, 0.6, 5.0, 6.5, "friso")
    for eixo in (EIXO_FRENTE, EIXO_TRAS):
        tubo([(-0.95, RAIO, eixo), (0.95, RAIO, eixo)], 0.06, "friso", 12)


def _luzes():
    for sentido, z in ((1, FRENTE + 0.02), (-1, FUNDO - 0.005)):
        for x, cor in ((-0.93, "lente_vermelha"), (0.93, "lente_vermelha"), (-0.68, "lente_ambar"), (0.68, "lente_ambar")):
            torneado((x, 2.78 if sentido > 0 else 2.72, z), [(0.1, 0), (0.1, 0.03), (0.088, 0.032), (0.085, 0.0)], "friso", 28, para_frente(sentido))
            torneado((x, 2.78 if sentido > 0 else 2.72, z), [(0.086, 0.01), (0.06, 0.03), (0, 0.038)], cor, 24, para_frente(sentido), 180)
    for x in (-0.18, 0, 0.18):
        torneado((x, 3.0, FRENTE + 0.02), [(0.035, 0), (0.03, 0.03), (0, 0.04)], "lente_ambar", 14, para_frente(1))
        torneado((x, 2.97, FUNDO + 0.01), [(0.035, 0), (0.03, 0.03), (0, 0.04)], "lente_vermelha", 14, para_frente(-1))
    for lado in (-1, 1):
        for y, raio, cor in ((1.33, 0.08, "lente_vermelha"), (0.95, 0.07, "lente_ambar")):
            torneado((lado * 0.92, y, FUNDO - 0.003), [(raio + 0.012, 0), (raio + 0.012, 0.018), (raio, 0.02)], "friso", 24, para_frente(-1))
            torneado((lado * 0.92, y, FUNDO - 0.003), [(raio, 0.012), (raio * 0.7, 0.03), (0, 0.036)], cor, 24, para_frente(-1), 180)
        # Sinaleiras laterais.
        torneado((lado * (LADO + 0.01), 0.87, -4.9), [(0.035, 0), (0.028, 0.02), (0, 0.026)], "lente_vermelha", 14, deitado(lado))
        torneado((lado * (LADO + 0.01), 1.34, 5.0), [(0.035, 0), (0.028, 0.02), (0, 0.026)], "lente_ambar", 14, deitado(lado))


def _retrovisores():
    for lado in (-1, 1):
        x = lado * 1.47
        tubo([(lado * 1.19, 2.6, 5.3), (lado * 1.4, 2.62, 5.5), (x, 2.5, 5.52), (x, 1.75, 5.52), (lado * 1.4, 1.65, 5.5), (lado * 1.19, 1.66, 5.3)], 0.012, "friso", 8)
        caixa(x - 0.1, x + 0.1, 2.02, 2.4, 5.52, 5.57, "friso", 0.018)
        caixa(x - 0.085, x + 0.085, 2.04, 2.38, 5.515, 5.521, "espelho")
        torneado((x, 1.88, 5.56), [(0.1, 0), (0.1, 0.02), (0.07, 0.05), (0, 0.06)], "friso", 20, para_frente(1))
        torneado((x, 1.88, 5.56), [(0.092, 0.002), (0.05, 0.02), (0, 0.025)], "espelho", 20, para_frente(-1), 180)
        # Espelhos redondos na ponta do capô.
        tubo([(lado * 0.8, 1.35, 6.35), (lado * 1.0, 1.72, 6.5)], 0.009, "friso", 8)
        torneado((lado * 1.0, 1.77, 6.5), [(0, -0.09), (0.07, -0.06), (0.095, 0), (0.07, 0.06), (0, 0.09)], "friso", 20, vinco=180)


def _vidros():
    vao = [(a + 0.05, b - 0.05) for a, b in zip(COLUNAS, COLUNAS[1:])]
    for lado in (-1, 1):
        x = lado * (LADO - 0.018)
        for z0, z1 in vao + ([(3.89, FRENTE - 0.1)] if lado > 0 else []):
            base._grupo.usar("vidros")
            caixa(x - 0.003, x + 0.003, PEITORIL, VERGA, z0, z1, "vidro_onibus")
            base._grupo.usar("caixilhos")
            a, b = x - 0.022, x + 0.022
            for y0, y1 in ((PEITORIL, PEITORIL + 0.035), (VERGA - 0.03, VERGA), (2.37, 2.4)):
                caixa(a, b, y0, y1, z0, z1, "friso", 0.006)
            for z in (z0, z1 - 0.022):
                caixa(a, b, PEITORIL, VERGA, z, z + 0.022, "friso", 0.006, "y")
            for z in (z0 + 0.25, z1 - 0.29):
                caixa(x - lado * 0.035 - 0.015, x - lado * 0.035 + 0.015, 2.36, 2.38, z, z + 0.04, "aluminio", 0.004)
    base._grupo.usar("vidros")
    for x0, x1, y0, y1 in ((-0.42, 0.42, 1.72, 2.5), (-1.04, -0.58, 1.72, 2.5), (0.58, 1.04, 1.72, 2.5)):
        caixa(x0, x1, y0, y1, FUNDO + 0.015, FUNDO + 0.021, "vidro_onibus")
    for x0, x1 in ((-1.1, -0.025), (0.025, 1.1)):
        caixa(x0, x1, 1.68, 2.62, FRENTE - 0.021, FRENTE - 0.015, "vidro_onibus")


# ---------------------------------------------------------------- por dentro

def _interior():
    d = LADO - 0.05
    caixa(-0.98, d, 0.6, PISO, FUNDO + 0.04, FRENTE - 0.04, "chao_onibus")
    for z0, z1 in ((FUNDO + 0.04, PORTA[0]), (PORTA[1], FRENTE - 0.04)):
        caixa(-d, -0.98, 0.6, PISO, z0, z1, "chao_onibus")
    # Degraus da porta.
    caixa(-LADO, -0.98, 0.46, 0.55, PORTA[0], PORTA[1], "chao_onibus", 0.006)
    for y, x in ((0.55, -LADO), (PISO, -0.98)):
        caixa(x - 0.012, x + 0.03, y - 0.02, y + 0.006, PORTA[0], PORTA[1], "aluminio", 0.004)
    # Corredor com frisos de borracha.
    for i in range(9):
        x = -0.24 + 0.06 * i
        caixa(x - 0.012, x + 0.012, PISO, PISO + 0.006, FUNDO + 0.1, 4.95, "friso", 0.003)
    for x in (-0.29, 0.29):
        caixa(x - 0.012, x + 0.012, PISO, PISO + 0.008, FUNDO + 0.06, 3.7, "aluminio", 0.003)
    # Chapa abaixo das janelas, com rodapé e parapeito.
    for lado in (-1, 1):
        trechos = [(FUNDO + 0.04, FRENTE - 0.04)] if lado > 0 else [(FUNDO + 0.04, PORTA[0] - 0.02), (PORTA[1] + 0.03, FRENTE - 0.04)]
        for z0, z1 in trechos:
            a, b = sorted((lado * d, lado * (LADO - 0.035)))
            zs = sorted({z0, z1, *[z for eixo in (EIXO_FRENTE, EIXO_TRAS) for z in np.linspace(eixo - ARCO, eixo + ARCO, 25) if z0 < z < z1]})
            prisma([(z, max(PISO, recorte(z))) for z in zs] + [(z1, PEITORIL), (z0, PEITORIL)], "x", a, b, "por_dentro")
            a, b = sorted((lado * (d - 0.012), lado * LADO * 0.985))
            caixa(a, b, PEITORIL - 0.03, PEITORIL + 0.004, z0, z1, "aluminio", 0.004)
            a, b = sorted((lado * (d - 0.01), lado * d))
            caixa(a, b, PISO, PISO + 0.1, z0, z1, "friso", 0.004)
            caixa(a, b, 1.2, 1.225, z0, z1, "aluminio", 0.004)
        a, b = sorted((lado * (d - 0.01), lado * (LADO - 0.035)))
        caixa(a, b, VERGA, 2.72, FUNDO + 0.04, FRENTE - 0.04, "por_dentro")
        # Colunas por dentro.
        for z in COLUNAS:
            a, b = sorted((lado * (d - 0.02), lado * (LADO - 0.03)))
            caixa(a, b, PEITORIL, VERGA + 0.02, z - 0.055, z + 0.055, "por_dentro", 0.01, "y")
        # Caixa da roda de trás, que aparece sob os bancos.
        a, b = sorted((lado * 0.74, lado * d))
        n = 12
        arco = [(EIXO_TRAS + 0.62 * math.cos(math.pi * i / n), PISO - 0.02 + 0.3 * math.sin(math.pi * i / n) ** 0.5) for i in range(n + 1)]
        prisma(arco, "x", a, b, "friso", 0.0, 60)
    # Fundo, por dentro.
    base.parede("x", FUNDO + 0.05, -d, d, PISO, 2.75, 0.02, "por_dentro", [(-0.42, 0.42, 1.72, 2.5), (-1.04, -0.58, 1.72, 2.5), (0.58, 1.04, 1.72, 2.5)])
    base.parede("x", FRENTE - 0.05, -d, d, PISO, 2.75, 0.02, "por_dentro", [(-1.1, -0.025, 1.68, 2.62), (0.025, 1.1, 1.68, 2.62)])
    # Fecha o vão entre as duas paredes e o forro curvo.
    for z in (FUNDO + 0.05, FRENTE - 0.05):
        prisma([(-d, 2.6), (d, 2.6)] + curva_do_teto(d, 2.66, 0.355), "z", z - 0.012, z + 0.012, "por_dentro")
    # Luminárias do teto e barras de apoio.
    for z in (-4.2, -1.9, 0.4, 2.7):
        for x in (-0.55, 0.55):
            caixa(x - 0.07, x + 0.07, 2.945, 2.985, z - 0.2, z + 0.2, "lampada", 0.012)
            caixa(x - 0.085, x + 0.085, 2.962, 2.992, z - 0.215, z + 0.215, "aluminio", 0.006)
    # Anteparos acolchoados na frente da primeira fila.
    for lado in (-1, 1):
        caixa(min(lado * 0.32, lado * 1.12), max(lado * 0.32, lado * 1.12), 1.02, 1.82, 3.66, 3.71, "napa", 0.022, "y")
        tubo([(lado * 0.36, PISO, 3.685), (lado * 0.36, 1.05, 3.685)], 0.016, "aluminio", 10)
        tubo([(lado * 1.05, PISO, 3.685), (lado * 1.05, 1.05, 3.685)], 0.016, "aluminio", 10)
    tubo([(-0.4, PISO, 3.8), (-0.4, 1.7, 3.8), (-0.45, 1.78, 3.8), (-0.9, 1.78, 3.8), (-0.95, 1.7, 3.8), (-0.95, 0.85, 3.8)], 0.017, "aluminio", 12)
    # Posto do motorista.
    prisma([(5.32, PISO), (5.32, 1.66), (5.08, 1.64), (4.96, 1.5), (5.02, 1.35), (5.1, PISO)], "x", -0.75, 1.13, "napa_escura", 0.02)
    aro = [(0.6 + 0.225 * math.cos(a), 1.6 + 0.225 * math.sin(a) * 0.62, 4.86 + 0.225 * math.sin(a) * 0.78) for a in np.linspace(0, math.tau, 29)]
    tubo(aro, 0.014, "friso", 8)
    tubo([(0.6, 1.45, 5.02), (0.6, 1.59, 4.87)], 0.03, "friso", 10)
    for a in (0.5, 2.64, 4.71):
        tubo([(0.6, 1.585, 4.87), (0.6 + 0.22 * math.cos(a), 1.6 + 0.22 * math.sin(a) * 0.62, 4.86 + 0.22 * math.sin(a) * 0.78)], 0.011, "friso", 6)
    caixa(0.34, 0.86, 1.12, 1.25, 4.17, 4.63, "napa_escura", 0.04, "x")
    prisma([(4.16, 1.2), (4.06, 1.24), (3.98, 1.95), (4.0, 2.05), (4.07, 2.06), (4.12, 1.98), (4.2, 1.28)], "x", 0.36, 0.84, "napa_escura", 0.03)
    torneado((0.6, PISO, 4.4), [(0.16, 0), (0.15, 0.03), (0.06, 0.06), (0.06, 0.34)], "friso", 20)
    # Espelho por onde o motorista vê a turma.
    caixa(-0.25, 0.5, 2.62, 2.76, 5.24, 5.26, "friso", 0.008)
    caixa(-0.235, 0.485, 2.632, 2.748, 5.232, 5.241, "espelho")


def banco():
    """Banco de dois lugares. A origem fica no chão do ônibus, no meio do assento; o passageiro olha para +z."""
    g = Grupo("banco")
    alto = 1.25 - PISO
    # Assento com a frente caída e encosto alto, um pouco reclinado.
    prisma([(-0.22, alto - 0.13), (0.17, alto - 0.12), (0.225, alto - 0.09), (0.23, alto - 0.03), (0.2, alto), (-0.2, alto - 0.01)], "x", -0.4, 0.4, "napa", 0.018, 25)
    prisma([(-0.2, alto - 0.08), (-0.165, alto + 0.05), (-0.2, 0.98), (-0.225, 1.03), (-0.265, 1.035), (-0.29, 0.99), (-0.275, alto - 0.08)], "x", -0.4, 0.4, "napa", 0.018, 25)
    # Costuras e vivo.
    for x in (-0.385, 0.385):
        tubo([(x, alto + 0.05, -0.163), (x, 0.96, -0.196), (x, 1.032, -0.245)], 0.005, "napa_escura", 6)
        tubo([(x, alto - 0.003, -0.14), (x, alto + 0.002, 0.19), (x, alto - 0.05, 0.232)], 0.005, "napa_escura", 6)
    for y, z in ((0.8, -0.187), (0.62, -0.177)):
        tubo([(-0.395, y, z), (0.395, y, z)], 0.0035, "napa_escura", 6)
    tubo([(0, alto - 0.004, -0.14), (0, alto + 0.001, 0.2)], 0.0035, "napa_escura", 6)
    # Pés
    for x in (-0.3, 0.3):
        for z in (-0.17, 0.14):
            tubo([(x, 0, z), (x, alto - 0.1, z)], 0.014, "friso", 8)
        tubo([(x, 0.012, -0.2), (x, 0.012, 0.17)], 0.014, "friso", 8)
    caixa(-0.36, 0.36, alto - 0.145, alto - 0.115, -0.19, 0.18, "friso", 0.006)
    return g


def folha_da_porta():
    """Metade da porta. A origem é a dobradiça, no chão; a folha se estende para +z."""
    g = Grupo("folha_porta")
    y0, y1, largura = 0.5, 2.62, (PORTA[1] - PORTA[0]) / 2 - 0.004
    for z0, z1 in ((0.0, 0.05), (largura - 0.045, largura)):
        caixa(-0.018, 0.018, y0, y1, z0, z1, "friso", 0.006, "y")
    for a, b in ((y0, y0 + 0.08), (1.3, 1.36), (y1 - 0.07, y1)):
        caixa(-0.018, 0.018, a, b, 0.05, largura - 0.045, "friso", 0.004)
    g.usar("vidros")
    for a, b in ((y0 + 0.08, 1.3), (1.36, y1 - 0.07)):
        caixa(-0.003, 0.003, a, b, 0.05, largura - 0.045, "vidro_onibus")
    return g


def degrau():
    """Degrau de fora, que sai de baixo do ônibus quando a porta abre."""
    g = Grupo("degrau")
    caixa(-1.5, -LADO, 0.24, 0.29, PORTA[0] + 0.03, PORTA[1] - 0.03, "aluminio", 0.008)
    for i in range(5):
        x = -1.46 + 0.05 * i
        caixa(x - 0.012, x + 0.012, 0.285, 0.295, PORTA[0] + 0.06, PORTA[1] - 0.06, "friso", 0.003)
    return g


def roda(nome, dupla):
    """Roda com o eixo em x, virada para +x. A origem é o centro. As de trás são duplas."""
    g = Grupo(nome)
    lado = deitado(1)
    perfil = [(0.27, -0.12), (0.3, -0.13), (0.44, -0.125), (RAIO - 0.005, -0.1), (RAIO, -0.07), (RAIO, 0.07), (RAIO - 0.005, 0.1), (0.44, 0.125), (0.3, 0.13), (0.27, 0.12)]
    for x in ([0, -0.3] if dupla else [0]):
        torneado((x, 0, 0), perfil, "pneu", 40, lado, 50)
        for s in (-0.045, 0, 0.045):
            torneado((x + s, 0, 0), [(RAIO + 0.001, -0.006), (RAIO + 0.001, 0.006)], "friso", 40, lado)
    # Aro: o de trás é fundo, o da frente é saltado.
    fundo = -0.1 if dupla else 0.06
    torneado((0, 0, 0), [(0.285, 0.115), (0.285, 0.13), (0.265, 0.13), (0.25, 0.09), (0.22, fundo + 0.01), (0.15, fundo), (0.13, fundo + 0.03), (0.1, fundo + 0.09), (0.05, fundo + 0.1), (0, fundo + 0.1)], "aro", 36, lado, 40)
    for i in range(8):
        a = math.tau * i / 8
        torneado((fundo, 0.175 * math.sin(a), 0.175 * math.cos(a)), [(0.016, 0), (0.016, 0.03), (0.008, 0.04), (0, 0.04)], "friso", 6, lado)
    torneado((-0.05, 0, 0), [(0.0, -0.2 if dupla else -0.05), (0.27, -0.2 if dupla else -0.05)], "friso", 24, lado)
    return g


# ---------------------------------------------------------------- tinta

def _ruido(lado, celulas, acaso):
    """Manchas suaves que se repetem sem emenda."""
    grade = acaso.random((celulas, celulas))
    eixo = np.arange(lado) * celulas / lado
    i = eixo.astype(int)
    f = eixo - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % celulas
    linhas = grade[i] * (1 - f[:, None]) + grade[j] * f[:, None]
    return linhas[:, i] * (1 - f) + linhas[:, j] * f


def pintar_lataria():
    """Tinta quase lisa, com manchas leves, pó e pequenos riscos. Tudo desenhado por código."""
    n = 1024
    acaso = np.random.default_rng(5)
    manchas = sum(_ruido(n, c, acaso) * p for c, p in ((4, 0.4), (9, 0.25), (23, 0.2), (61, 0.15)))
    fino = _ruido(n, 256, acaso) * 0.6 + acaso.random((n, n)) * 0.4
    riscos = np.zeros((n, n))
    for _ in range(90):
        x, y, a, c = acaso.random() * n, acaso.random() * n, acaso.normal(0, 0.25), acaso.integers(15, 90)
        t = np.arange(c)
        riscos[(y + t * math.sin(a)).astype(int) % n, (x + t * math.cos(a)).astype(int) % n] = acaso.uniform(0.3, 1)
    po = np.clip((manchas - 0.52) * 4, 0, 1)
    cor = 0.93 + 0.06 * manchas - 0.05 * po + 0.015 * (fino - 0.5) - 0.05 * riscos
    rugoso = 0.3 + 0.16 * po + 0.06 * (fino - 0.5) + 0.2 * riscos
    altura = _ruido(n, 24, acaso) * 0.35 + _ruido(n, 128, acaso) * 0.05 - riscos * 0.25
    dx = np.roll(altura, -1, 1) - np.roll(altura, 1, 1)
    dy = np.roll(altura, -1, 0) - np.roll(altura, 1, 0)
    z = 1 / np.sqrt(dx * dx + dy * dy + 1)
    um = np.ones_like(cor)
    _salvar("lataria_cor.jpg", (cor * um, cor * (1 - 0.01 * po), cor * (1 - 0.04 * po)))
    _salvar("lataria_arm.jpg", (um, rugoso, 0 * um))
    _salvar("lataria_relevo.jpg", (0.5 - dx * z / 2, 0.5 - dy * z / 2, 0.5 + z / 2))


def _salvar(nome, canais):
    lado = canais[0].shape[0]
    imagem = bpy.data.images.new(nome, lado, lado, is_data=True)
    imagem.pixels = np.dstack([*canais, np.ones((lado, lado))]).clip(0, 1).astype(np.float32).ravel()
    imagem.filepath_raw = os.path.join(TEXTURAS, nome)
    imagem.file_format = "JPEG"
    imagem.save(quality=92)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--tinta" in sys.argv:
        pintar_lataria()
    base.sorte.seed("onibus")
    gravar(carroceria(), SAIDA)
    gravar(banco(), SAIDA)
    gravar(folha_da_porta(), SAIDA)
    gravar(degrau(), SAIDA)
    gravar(roda("roda_frente", False), SAIDA)
    gravar(roda("roda_tras", True), SAIDA)


if __name__ == "__main__":
    principal()
