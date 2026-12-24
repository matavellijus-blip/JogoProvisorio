"""Modela as armas dos soldados e grava arte/modelos/armas/*.gltf.
Medidas em metros, nas coordenadas do Godot, com a origem que scripts/combatente.gd já usava nos blocos:
a espada aponta para -Z com a mão no zero, e a frente do escudo olha para -Z.
Os materiais finais são postos no jogo pelo nome (arte/materiais/soldado/*.tres).
Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_armas.py [nome do modelo ...]"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Matrix

import construir_casa as base
from construir_casa import Grupo, caixa, gravar, ponto, torneado, tubo

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "armas")
base.MATERIAIS.update({
    "lamina": ("rough_wood", 0.5, (0.8, 0.7, 0.55), "v"),
    "cabo": ("rough_wood", 0.4, (0.6, 0.45, 0.32), "v"),
    "couro": ("brown_leather", 0.5, (0.8, 0.7, 0.6), None),
    "corda": ("hessian_230", 0.1, (0.8, 0.66, 0.46), None),
    "escudo": ("rough_wood", 1.0, (0.8, 0.7, 0.55), None),
    "avesso": ("weathered_planks", 0.9, (0.9, 0.75, 0.6), "v"),
    "bronze": (None, 0.36, (0.66, 0.46, 0.2), 0.9),
    "ferro": (None, 0.4, (0.4, 0.4, 0.42), 0.9),
    "pena": (None, 0.9, (0.75, 0.7, 0.62), 0.0),
    "pano": ("rough_linen", 0.3, (0.8, 0.75, 0.65), None),
})


def barra(secoes, material, vinco=25, comprimento_uv=1.0):
    """Liga contornos [(x, y), ...] postos em cada z e fecha as duas pontas. A textura corre ao longo de z."""
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    aneis = [[bm.verts.new(ponto(x, y, z)) for x, y in contorno] for z, contorno in secoes]
    n = len(aneis[0])
    onde = {v: secoes[i][0] for i, anel in enumerate(aneis) for v in anel}
    for a, b in zip(aneis, aneis[1:]):
        for k in range(n):
            face = bm.faces.new([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])
            face.smooth = True
            for canto in face.loops:
                v = canto.vert
                canto[camada].uv = (v.co.z + v.co.x * 0.5, onde[v] * comprimento_uv)
    for anel in (aneis[0], aneis[-1]):
        face = bm.faces.new(anel)
        for canto in face.loops:
            canto[camada].uv = (canto.vert.co.x, canto.vert.co.z)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    base.marcar_vincos(bm, vinco)
    base._grupo.juntar(bm, material, uv_pronto=True)


def oval(rx, ry, n=16):
    return [(rx * math.cos(math.tau * k / n), ry * math.sin(math.tau * k / n)) for k in range(n)]


def deitado():
    """Põe de lado uma peça torneada, com a altura dela virada para -Z."""
    return Matrix.Rotation(math.radians(-90), 4, "X")


def cabo_enrolado(z0, z1, rx, ry, voltas, material):
    """Punho com sulcos para os dedos."""
    secoes = []
    passos = voltas * 6
    for i in range(passos + 1):
        t = i / passos
        r = 1 + 0.07 * math.cos(t * voltas * math.tau) + 0.1 * math.sin(t * math.pi)
        secoes.append((z0 + (z1 - z0) * t, oval(rx * r, ry * r, 12)))
    barra(secoes, material, 180)


def espada_de_madeira():
    """Espada de treino, de uma peça só, com o punho enrolado em couro."""
    g = Grupo("espada_de_madeira")

    def corte(meia, grossa):
        return [(0, -meia), (grossa * 0.8, -meia * 0.62), (grossa, 0), (grossa * 0.8, meia * 0.62), (0, meia), (-grossa * 0.8, meia * 0.62), (-grossa, 0), (-grossa * 0.8, -meia * 0.62)]
    barra([(-0.085, corte(0.027, 0.0125)), (-0.3, corte(0.028, 0.012)), (-0.55, corte(0.0265, 0.011)), (-0.74, corte(0.0235, 0.010)),
           (-0.81, corte(0.018, 0.0085)), (-0.848, corte(0.009, 0.006)), (-0.86, corte(0.003, 0.003))], "lamina", 40)
    barra([(-0.092, oval(0.014, 0.03)), (-0.09, oval(0.02, 0.052)), (-0.066, oval(0.021, 0.054)), (-0.062, oval(0.016, 0.036))], "cabo", 50)
    cabo_enrolado(-0.064, 0.06, 0.0128, 0.0165, 9, "couro")
    barra([(0.056, oval(0.014, 0.018)), (0.062, oval(0.022, 0.026)), (0.08, oval(0.026, 0.03)), (0.096, oval(0.02, 0.023)), (0.103, oval(0.008, 0.009))], "cabo", 60)
    return g


def espata():
    """Spatha: lâmina longa de dois gumes, com sulco, e punho de madeira e osso."""
    g = Grupo("espata")

    def corte(meia, grossa, sulco=0.55):
        return [(0, -meia), (grossa, -meia * 0.5), (grossa * sulco, -meia * 0.3), (grossa * sulco, meia * 0.3), (grossa, meia * 0.5), (0, meia),
                (-grossa, meia * 0.5), (-grossa * sulco, meia * 0.3), (-grossa * sulco, -meia * 0.3), (-grossa, -meia * 0.5)]
    barra([(-0.085, corte(0.026, 0.0035)), (-0.5, corte(0.0245, 0.0032)), (-0.72, corte(0.0225, 0.003, 0.8)), (-0.79, corte(0.0195, 0.0028, 1.0)),
           (-0.84, corte(0.009, 0.002, 1.0)), (-0.862, corte(0.0008, 0.0006, 1.0))], "lamina", 12)
    barra([(-0.093, oval(0.014, 0.03)), (-0.09, oval(0.018, 0.046)), (-0.07, oval(0.02, 0.048)), (-0.062, oval(0.014, 0.03))], "cabo", 50)
    barra([(-0.0965, oval(0.015, 0.04)), (-0.0925, oval(0.0155, 0.041))], "bronze", 50)
    cabo_enrolado(-0.064, 0.055, 0.0125, 0.0155, 4, "couro")
    barra([(0.05, oval(0.013, 0.017)), (0.056, oval(0.022, 0.03)), (0.074, oval(0.026, 0.035)), (0.09, oval(0.02, 0.026)), (0.098, oval(0.007, 0.009))], "cabo", 60)
    torneado((0, 0, 0.096), [(0, 0.006), (0.006, 0.005), (0.007, 0)], "bronze", 12, deitado() @ Matrix.Rotation(math.pi, 4, "X"))
    return g


MEIO_X, MEIO_Y = 0.36, 0.52


def _casca(r):
    """O escudo é abaulado: o meio fica mais à frente que a borda."""
    return -0.055 + 0.085 * r * r


def _disco_abaulado(material, desvio, voltas=14, lados=48):
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    aneis = [[bm.verts.new(ponto(0, 0, _casca(0) + desvio))]]
    for j in range(1, voltas + 1):
        r = j / voltas
        aneis.append([bm.verts.new(ponto(MEIO_X * r * math.cos(math.tau * k / lados), MEIO_Y * r * math.sin(math.tau * k / lados), _casca(r) + desvio)) for k in range(lados)])
    for a, b in zip(aneis, aneis[1:]):
        for k in range(lados):
            cantos = list(dict.fromkeys([a[k % len(a)], a[(k + 1) % len(a)], b[(k + 1) % lados], b[k]]))
            face = bm.faces.new(cantos)
            face.smooth = True
            for canto in face.loops:
                c = canto.vert.co
                # O meio da imagem é o meio do escudo, e a borda fica no círculo de raio 0,5.
                canto[camada].uv = (0.5 + 0.5 * c.x / MEIO_X, 0.5 - 0.5 * c.z / MEIO_Y)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    frente = sum(f.normal.y for f in bm.faces) > 0
    if frente != (desvio == 0):
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    base._grupo.juntar(bm, material, uv_pronto=True)


def escudo():
    """Escudo oval de tábuas, abaulado, com a borda de couro cru e o umbo de metal no meio."""
    g = Grupo("escudo")
    _disco_abaulado("escudo", 0.0)
    _disco_abaulado("avesso", 0.011)
    borda = [(MEIO_X * math.cos(math.tau * k / 64), MEIO_Y * math.sin(math.tau * k / 64), _casca(1.0) + 0.005) for k in range(65)]
    tubo(borda, 0.0105, "couro", 8)
    for k in range(28):
        a = math.tau * k / 28
        torneado((MEIO_X * 0.965 * math.cos(a), MEIO_Y * 0.975 * math.sin(a), _casca(0.97) - 0.001), [(0, 0.004), (0.004, 0.003), (0.0055, 0)], "ferro", 8, deitado())
    umbo = [(0, 0.082), (0.012, 0.08), (0.032, 0.071), (0.05, 0.053), (0.061, 0.028), (0.066, 0.010), (0.069, 0.007), (0.098, 0.004), (0.1, 0.0)]
    torneado((0, 0, _casca(0) - 0.002), umbo, "bronze", 40, deitado(), 35)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        torneado((0.084 * math.cos(a), 0.084 * math.sin(a), _casca(0.2) - 0.006), [(0, 0.006), (0.005, 0.005), (0.008, 0)], "ferro", 10, deitado())
    # Atrás: a travessa que a mão segura e as tiras de couro que prendem as tábuas.
    caixa(-0.31, 0.31, -0.016, 0.016, 0.035, 0.055, "cabo", 0.006)
    cabo = [(x, 0, 0.045) for x in (-0.055, -0.03, 0.0, 0.03, 0.055)]
    tubo(cabo, 0.017, "couro", 12)
    for y in (-0.27, 0.27):
        caixa(-0.27, 0.27, y - 0.014, y + 0.014, 0.031, 0.041, "cabo", 0.004)
    return g


def arco():
    """Arco recurvo de madeira, chifre e tendão, com o meio enrolado em couro. A corda é feita no jogo."""
    g = Grupo("arco")
    for lado in (-1, 1):
        caminho = [(0.0, -0.055), (0.09, -0.06), (0.2, -0.045), (0.32, 0.005), (0.42, 0.075), (0.49, 0.125), (0.53, 0.135), (0.56, 0.12)]
        secoes = []
        for i, (y, z) in enumerate(caminho):
            t = i / (len(caminho) - 1)
            largo, grosso = 0.0155 - 0.0085 * t, 0.0105 - 0.0045 * t
            secoes.append((y * lado, z, largo, grosso))
        _varrer(secoes, "lamina_do_arco")
    tubo([(0, -0.075, -0.0585), (0, -0.04, -0.056), (0, 0, -0.055), (0, 0.04, -0.056), (0, 0.075, -0.0585)], 0.0165, "couro", 12)
    for lado in (-1, 1):
        tubo([(0, lado * 0.075, -0.0585), (0, lado * 0.09, -0.0595)], 0.0155, "corda", 10)
        tubo([(0, lado * 0.515, 0.134), (0, lado * 0.535, 0.134)], 0.0085, "corda", 8)
    return g


base.MATERIAIS["lamina_do_arco"] = ("rough_wood", 0.4, (0.5, 0.33, 0.2), "v")


def _varrer(secoes, material):
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    aneis = []
    for i, (y, z, largo, grosso) in enumerate(secoes):
        antes, depois = secoes[max(i - 1, 0)], secoes[min(i + 1, len(secoes) - 1)]
        dy, dz = depois[0] - antes[0], depois[1] - antes[1]
        tamanho = math.hypot(dy, dz)
        ny, nz = -dz / tamanho, dy / tamanho
        aneis.append([bm.verts.new(ponto(largo * c, y + ny * grosso * s, z + nz * grosso * s)) for c, s in oval(1, 1, 10)])
    for j, (a, b) in enumerate(zip(aneis, aneis[1:])):
        for k in range(10):
            face = bm.faces.new([a[k], a[(k + 1) % 10], b[(k + 1) % 10], b[k]])
            face.smooth = True
            for canto in face.loops:
                canto[camada].uv = (canto.vert.co.x * 2 + 0.3, canto.vert.co.z * 2)
    bm.faces.new(aneis[0])
    bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    base._grupo.juntar(bm, material, uv_pronto=True)


def flecha():
    """Flecha de treino: haste fina, três penas e a ponta coberta por um chumaço de pano amarrado."""
    g = Grupo("flecha")
    barra([(0.075, oval(0.0045, 0.0045, 8)), (-0.64, oval(0.0045, 0.0045, 8))], "cabo", 180)
    for k in range(3):
        a = math.tau * k / 3 + math.pi / 2
        contorno = [(0.055, 0.004), (0.05, 0.02), (0.02, 0.021), (-0.07, 0.004)]
        bm = bmesh.new()
        for vira in (1, -1):
            face = bm.faces.new([bm.verts.new(ponto(r * math.cos(a) + vira * 0.0004, r * math.sin(a), z)) for z, r in contorno][::vira])
        base._grupo.juntar(bm, "pena", 0)
    chumaco = [(0, 0.052), (0.018, 0.049), (0.033, 0.036), (0.04, 0.012), (0.036, -0.014), (0.022, -0.034), (0.011, -0.044), (0.016, -0.058), (0.012, -0.066), (0, -0.066)]
    torneado((0, 0, -0.665), chumaco, "pano", 14, deitado(), 180)
    torneado((0, 0, -0.665), [(0.0, -0.05), (0.0125, -0.049), (0.0145, -0.045), (0.0125, -0.041), (0, -0.04)], "corda", 12, deitado(), 180)
    return g


def bainha():
    """Bainha de couro com as peças de metal. O punho da espada aparece na boca dela."""
    g = Grupo("bainha")

    def corte(meia, grossa):
        return oval(grossa, meia, 12)
    barra([(-0.1, corte(0.032, 0.0135)), (0.3, corte(0.031, 0.013)), (0.56, corte(0.029, 0.012)), (0.6, corte(0.02, 0.011))], "couro", 50)
    barra([(-0.112, corte(0.034, 0.0155)), (-0.07, corte(0.0345, 0.0157))], "bronze", 50)
    barra([(0.06, corte(0.0335, 0.0155)), (0.085, corte(0.0335, 0.0155))], "bronze", 50)
    torneado((0, 0, 0.6), [(0, -0.004), (0.034, -0.004), (0.036, 0.0), (0.034, 0.005), (0.012, 0.009), (0, 0.01)], "bronze", 24, Matrix.Rotation(math.radians(90), 4, "Y"))
    barra([(-0.133, oval(0.018, 0.046)), (-0.115, oval(0.018, 0.046))], "cabo", 50)
    cabo_enrolado(-0.25, -0.13, 0.0125, 0.0155, 4, "cabo")
    barra([(-0.29, oval(0.007, 0.009)), (-0.28, oval(0.02, 0.026)), (-0.265, oval(0.026, 0.035)), (-0.25, oval(0.022, 0.03))], "cabo", 60)
    return g


MODELOS = (espada_de_madeira, espata, escudo, arco, flecha, bainha)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pedidos = sys.argv[1:]
    for modelo in MODELOS:
        if not pedidos or modelo.__name__ in pedidos:
            base.sorte.seed(modelo.__name__)
            gravar(modelo(), SAIDA)


if __name__ == "__main__":
    principal()
