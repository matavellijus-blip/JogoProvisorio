"""Modela a casa de Cromácio (cena S2B, "A casa do prefeito") e grava arte/modelos/cenario/casa_do_prefeito/*.gltf.
As medidas são as de scripts/casa_de_cromacio.gd, em metros e nas coordenadas do Godot: x cresce para a direita da tela,
z cresce para a câmera, e o santo anda em z = 0. A casa é cortada em z = 1.7, como uma casa de bonecas.

Referências (as mesmas do roteiro da fase): nas casas ricas de Óstia dos séculos III e IV, a entrada leva a um pátio com
colunas e, no fundo, a uma sala principal revestida de mármore, com estátuas pela casa
(https://ostia-antica.org/dict/topics/houses/houses-intro.htm).

As pinturas e os pisos vêm de pintar_casa_do_prefeito.py; as estátuas, de esculpir_deuses.py.
Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_casa_do_prefeito.py [nome do modelo ...]"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

import construir_casa as base
import construir_casa_romana as romana
from construir_casa import Grupo, caixa, gravar, parede, plano, ponto, superficie, torneado, tubo
from construir_casa_romana import _anel, _corte
from construir_mercado import _pedra
from construir_quartel import girar, telhado, viga

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "casa_do_prefeito")

base.MATERIAIS.update({
    "afresco_da_galeria": ("white_stucco", 3.4, (0.8, 0.74, 0.63), None),
    "afresco_da_sala": ("white_stucco", 3.4, (0.8, 0.74, 0.63), None),
    "afresco_do_peristilo": ("white_stucco", 3.4, (0.8, 0.74, 0.63), None),
    "piso_de_marmore": ("piso_de_marmore", 2.2, (0.8, 0.8, 0.8), None),
    "placas_de_marmore": ("placas_de_marmore", 2.4, (0.8, 0.8, 0.8), None),
    "marmore_polido": ("marble_01", 1.4, (0.82, 0.78, 0.7), None),
    "marmore_amarelo": ("marble_01", 1.1, (0.66, 0.45, 0.24), None),
    "marmore_roxo": ("marble_01", 0.9, (0.26, 0.1, 0.11), None),
    "ouro_velho": (None, 0.35, (0.62, 0.42, 0.16), 1.0),
    "almofada": ("rough_linen", 0.5, (0.36, 0.05, 0.06), None),
    "madeira_nobre": ("walnut_veneer", 0.8, (0.4, 0.27, 0.19), "v"),
    "marfim": (None, 0.45, (0.8, 0.72, 0.57), 0.0),
})

FRENTE, BATENTE, PORTAS = 1.7, -1.0, 2.75
X_DA_SALA, X_DA_GALERIA, X_DO_FIM = 15.0, 24.0, 43.0
COLUNAS, FUNDO_DO_PATIO, FUNDO_DA_SALA, FUNDO_DA_GALERIA = -3.0, -5.0, -4.4, -3.2
ALTO_DO_PATIO, ALTO_DA_SALA, ALTO_DE_CIMA = 3.7, 4.3, 6.4
BARRA = 0.8
sorte = random.Random(5)


def usar_sorte(nome):
    romana.usar_sorte(nome)
    sorte.seed(nome)


# ---------------------------------------------------------------- peças que se repetem

def cornija(eixo, onde, para, de, ate, y, perfil, material="marmore_polido"):
    """Moldura corrida: o perfil [(sai da parede, altura)] ao longo de x ou de z."""
    pontos = []
    comprido = 0.0
    for i, (s, h) in enumerate(perfil):
        if i:
            comprido += math.hypot(s - perfil[i - 1][0], h - perfil[i - 1][1])
        pontos.append((s, h, comprido))
    for (s0, h0, u0), (s1, h1, u1) in zip(pontos, pontos[1:]):
        if eixo == "x":
            c = [(de, y + h0, onde + para * s0), (ate, y + h0, onde + para * s0), (ate, y + h1, onde + para * s1), (de, y + h1, onde + para * s1)]
        else:
            c = [(onde + para * s0, y + h0, de), (onde + para * s0, y + h0, ate), (onde + para * s1, y + h1, ate), (onde + para * s1, y + h1, de)]
        uv = [(de, u0), (ate, u0), (ate, u1), (de, u1)]
        vira = (para > 0) == (eixo == "x")
        plano(c if vira else c[::-1], material, uv if vira else uv[::-1])


RODAPE = [(0.045, 0), (0.045, 0.11), (0.038, 0.125), (0.028, 0.13), (0.028, 0.142), (0.02, 0.15), (0.0, 0.152)]
BARRA_DE_CIMA = [(0.0, 0), (0.022, 0.004), (0.022, 0.016), (0.038, 0.03), (0.05, 0.05), (0.05, 0.068), (0.034, 0.076), (0.0, 0.08)]
CIMALHA = [(0.0, 0), (0.02, 0.0), (0.02, 0.03), (0.05, 0.045), (0.075, 0.075), (0.085, 0.11), (0.11, 0.115), (0.11, 0.15), (0.13, 0.165), (0.14, 0.2), (0.14, 0.215)]


def parede_nobre(eixo, onde, para, de, ate, pintura, alto, y0=0.0):
    """Barra de placas de mármore com rodapé, e a pintura em cima. "para" é o lado de quem olha."""
    def c(a, b, ya, yb, fora=0.0):
        o = onde + para * fora
        q = [(a, ya, o), (b, ya, o), (b, yb, o), (a, yb, o)] if eixo == "x" else [(o, ya, a), (o, ya, b), (o, yb, b), (o, yb, a)]
        return q if (para > 0) == (eixo == "x") else q[::-1]
    plano(c(de, ate, max(y0, BARRA), alto), pintura)
    if y0 < BARRA:
        q = [(de, 0.0), (ate, 0.0), (ate, BARRA), (de, BARRA)]
        plano(c(de, ate, 0.0, BARRA, 0.012), "placas_de_marmore", q if (para > 0) == (eixo == "x") else q[::-1])
        cornija(eixo, onde + para * 0.012, para, de, ate, 0.0, RODAPE, "marmore_roxo")
        cornija(eixo, onde + para * 0.012, para, de, ate, BARRA, BARRA_DE_CIMA)


def _moldura_do_vao(x, meia):
    """Ombreira e verga de mármore de uma passagem, com molduras dos dois lados e a cornija."""
    for f, s, h in ((0.03, 0.2, PORTAS + 0.02), (0.055, 0.145, PORTAS - 0.03), (0.075, 0.06, PORTAS - 0.1)):
        caixa(x - meia - f, x + meia + f, 0.0, h, BATENTE - s, BATENTE + 0.0, "marmore_polido", 0.008, "y")
    caixa(x - meia - 0.095, x + meia + 0.095, 0.0, 0.2, BATENTE - 0.24, BATENTE + 0.012, "marmore_polido", 0.012)
    for f, a, b in ((0.03, PORTAS - 0.02, PORTAS + 0.18), (0.05, PORTAS + 0.02, PORTAS + 0.13), (0.09, PORTAS + 0.18, PORTAS + 0.215), (0.13, PORTAS + 0.215, PORTAS + 0.265)):
        caixa(x - meia - f, x + meia + f, a, b, BATENTE - 0.2 - f, FRENTE + 0.004 + f * 0.05, "marmore_polido", 0.007, "z")
    # Dentículos por baixo da cornija.
    z = BATENTE - 0.18
    while z < FRENTE - 0.05:
        for s in (-1, 1):
            a, b = sorted((x + s * (meia + 0.048), x + s * (meia + 0.085)))
            caixa(a, b, PORTAS + 0.14, PORTAS + 0.18, z, z + 0.045, "marmore_polido", 0.003)
        z += 0.085
    caixa(x - meia - 0.1, x + meia + 0.1, -0.1, 0.01, BATENTE - 0.2, FRENTE, "marmore_polido", 0.006)


def _divisoria(x, esquerda, direita, fundo_e, fundo_d, alto_e, alto_d):
    """Parede atravessada, com a passagem do lado da câmera. Cada lado: (pintura, fundo, altura)."""
    for s, pintura, fundo, alto in ((-1, esquerda, fundo_e, alto_e), (1, direita, fundo_d, alto_d)):
        parede_nobre("z", x + 0.18 * s, s, fundo, BATENTE - 0.2, pintura, alto)
        parede_nobre("z", x + 0.18 * s, s, BATENTE - 0.2, FRENTE, pintura, alto, PORTAS + 0.18)
        cornija("z", x + 0.18 * s, s, fundo, FRENTE, alto - 0.215, CIMALHA)
    alto = max(alto_e, alto_d)
    z = FRENTE - 0.02
    plano([(x + 0.2, 0, z), (x - 0.2, 0, z), (x - 0.2, PORTAS, z), (x + 0.2, PORTAS, z)], "marmore_polido")
    _corte(x - 0.18, x + 0.18, PORTAS + 0.2, alto)
    _moldura_do_vao(x, 0.18)


def _parede_da_camera(x0, x1, alto, pintura):
    """O lado da câmera: planos virados para dentro, que a câmera de fora não vê."""
    parede_nobre("x", FRENTE - 0.02, -1, x0, x1, pintura, alto)


def _teto_de_caixotes(x0, x1, fundo, alto, passo=1.18):
    """Teto de madeira em caixotes, com florões dourados."""
    plano([(x0, alto + 0.02, fundo), (x1, alto + 0.02, fundo), (x1, alto + 0.02, FRENTE), (x0, alto + 0.02, FRENTE)], "madeira_nobre", [(z, x) for x, z in ((x0, fundo), (x1, fundo), (x1, FRENTE), (x0, FRENTE))])
    n = max(round((x1 - x0) / passo), 1)
    m = max(round((FRENTE - fundo) / passo), 1)
    dx, dz = (x1 - x0) / n, (FRENTE - fundo) / m
    for i in range(n + 1):
        x = x0 + i * dx
        viga((x, alto - 0.07, fundo), (x, alto - 0.07, FRENTE - 0.02), 0.2, 0.18, "madeira_nobre", 0.012)
        viga((x, alto - 0.168, fundo), (x, alto - 0.168, FRENTE - 0.02), 0.09, 0.03, "madeira_nobre", 0.008)
    for j in range(m + 1):
        z = min(fundo + j * dz, FRENTE - 0.1)
        viga((x0, alto - 0.065, z), (x1, alto - 0.065, z), 0.18, 0.16, "madeira_nobre", 0.012)
    for i in range(n):
        for j in range(m):
            x, z = x0 + (i + 0.5) * dx, fundo + (j + 0.5) * dz
            for k in range(8):
                a = math.tau * k / 8
                d = Vector((math.cos(a), -math.sin(a), 0))
                # Pétala: uma folha curva que desce do forro.
                lado = Vector((-d.y, d.x, 0))

                def petala(u, v, d=d, lado=lado, x=x, z=z):
                    larga = 0.035 * math.sin(math.pi * min(v * 0.85 + 0.12, 1))
                    p = d * (0.02 + 0.13 * v) + lado * (u - 0.5) * 2 * larga
                    return (x + p.x, alto + 0.012 - 0.035 * math.sin(math.pi * v) - 0.008 * (1 - abs(u - 0.5) * 2), z - p.y)
                superficie(petala, 2, 4, "ouro_velho", 0.05, 0.1)
            torneado((x, alto - 0.025, z), [(0, 0), (0.02, 0.006), (0.03, 0.02), (0.026, 0.04)], "ouro_velho", 12, None, 80)
    # A laje cortada.
    caixa(x0, x1, alto, alto + 0.06, FRENTE - 0.03, FRENTE + 0.012, "madeira_nobre", 0.006, "x")
    _corte(x0, x1, alto + 0.06, alto + 0.32, z=FRENTE + 0.004)


def _piso(x0, x1, z0, z1, material, y=0.005):
    plano([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], material, [(x0, -z1), (x1, -z1), (x1, -z0), (x0, -z0)])


def _regua(x0, x1, z0, z1, material="marmore_roxo"):
    """Moldura do piso, rente ao chão."""
    larga = 0.16
    for a, b, c, d in ((x0, x1, z0, z0 + larga), (x0, x0 + larga, z0 + larga, z1), (x1 - larga, x1, z0 + larga, z1)):
        _piso(a, b, c, d, material, 0.0075)


def _folha_de_acanto(meio, giro_, alto, raio, larga, dobra, material="marmore_polido"):
    """Uma folha do capitel: sobe encostada no cesto e a ponta dobra para fora."""
    c, s = math.cos(giro_), math.sin(giro_)

    def f(u, v):
        q = (u - 0.5) * 2
        recorte = 1 - 0.16 * abs(math.sin(v * 15)) * abs(q)
        w = larga * (0.75 + 0.45 * math.sin(math.pi * min(v * 1.1, 1))) * (1 - 0.75 * max(v - 0.72, 0) / 0.28) * recorte
        fora = raio + 0.012 * (1 - q * q) + 0.01 * v + dobra * max(v - 0.62, 0) ** 1.6 * 4.6 - 0.007 * abs(math.sin(q * 6))
        h = alto * (v - 0.55 * max(v - 0.86, 0) / 0.14 * 0.16)
        x, z = q * w, fora
        return (meio[0] + c * x + s * z, meio[1] + h, meio[2] - s * x + c * z)
    superficie(f, 6, 9, material, larga * 2, alto)


def _coluna(x, z, alto, fuste_material="marmore_amarelo"):
    """Coluna coríntia: base ática branca, fuste canelado de mármore amarelo e capitel de folhas."""
    m = "marmore_polido"
    caixa(x - 0.27, x + 0.27, 0, 0.09, z - 0.27, z + 0.27, m, 0.008)
    torneado((x, 0.09, z), [(0.24, 0), (0.262, 0.012), (0.268, 0.034), (0.258, 0.056), (0.236, 0.064), (0.222, 0.07), (0.214, 0.088), (0.22, 0.104), (0.232, 0.11), (0.24, 0.124), (0.23, 0.142), (0.208, 0.15), (0.202, 0.16)], m, 32, None, 60)
    topo = alto - 0.3
    y0, y1 = 0.25, topo - 0.42
    # Fuste com 20 caneluras; o terço de baixo é cheio.
    lados, partes = 100, 9
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    aneis = []
    fuste = y1 - y0
    for j in range(partes + 1):
        t = j / partes
        r0 = 0.192 - 0.026 * t ** 1.7
        if j == 0:
            r0 += 0.008
        funda = 0.0 if j in (0, partes) else (0.004 if t < 0.34 else 0.013)
        anel = []
        for k in range(lados):
            a = math.tau * k / lados
            r = r0 - funda * abs(math.sin(a * 10)) ** 0.7
            anel.append(bm.verts.new((r * math.cos(a), r * math.sin(a), t * fuste)))
        aneis.append(anel)
    for j in range(partes):
        for k in range(lados):
            q = (k + 1) % lados
            face = bm.faces.new([aneis[j][k], aneis[j][q], aneis[j + 1][q], aneis[j + 1][k]])
            face.smooth = True
            for laco, (kk, jj) in zip(face.loops, ((k, j), (k + 1, j), (k + 1, j + 1), (k, j + 1))):
                laco[camada].uv = (kk / lados * 1.2 / 1.1 + x * 0.37, jj / partes * fuste / 1.1)
    base._grupo.juntar(bm, fuste_material, uv_pronto=True, matriz=Matrix.Translation(ponto(x, y0, z)))
    # Capitel.
    torneado((x, y1, z), [(0.166, 0), (0.182, 0.008), (0.182, 0.024), (0.166, 0.032), (0.16, 0.04), (0.158, 0.22), (0.176, 0.32), (0.205, 0.36), (0, 0.36)], m, 24, None, 60)
    for k in range(8):
        a = math.tau * k / 8
        _folha_de_acanto((x, y1 + 0.03, z), a, 0.17, 0.158, 0.058, 0.055)
        _folha_de_acanto((x, y1 + 0.04, z), a + math.tau / 16, 0.29, 0.158, 0.05, 0.07)
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        d = (math.sin(a), math.cos(a))
        for l in (-1, 1):
            # Voluta do canto.
            volta = []
            for i in range(13):
                t = i / 12
                r = 0.036 * (1 - t * 0.75)
                g_ = 2.2 - t * 8.5
                volta.append((0.252 + r * math.cos(g_), 0.335 + r * math.sin(g_)))
            caminho = [(0.165, 0.2), (0.19, 0.29), *volta]
            tubo([(x + d[0] * p + d[1] * l * 0.016 * (1 - i / 16), y1 + h, z + d[1] * p - d[0] * l * 0.016 * (1 - i / 16)) for i, (p, h) in enumerate(caminho)], 0.0125, m, 6, 0.007)
    for f, a, b in ((0.0, 0.365, 0.395), (0.018, 0.395, 0.425)):
        # Ábaco de lados côncavos.
        bm = bmesh.new()
        borda = []
        for k in range(4):
            a0, a1 = math.tau * (k + 0.5) / 4, math.tau * (k + 1.5) / 4
            for i in range(6):
                t = i / 6
                r = (0.305 + f) * (1 - 0.33 * math.sin(math.pi * t))
                aa = a0 + (a1 - a0) * (0.06 + 0.88 * t if i else 0.0)
                borda.append((r * math.sin(aa), -r * math.cos(aa)))
        baixo = [bm.verts.new((p, q, a)) for p, q in borda]
        cima = [bm.verts.new((p, q, b)) for p, q in borda]
        bm.faces.new(baixo)
        bm.faces.new(cima)
        for i in range(len(borda)):
            j = (i + 1) % len(borda)
            bm.faces.new([baixo[i], baixo[j], cima[j], cima[i]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        base._grupo.juntar(bm, m, matriz=Matrix.Translation(ponto(x, y1, z)))


# ---------------------------------------------------------------- fachada e pátio

def fachada():
    """A frente para a rua: reboco vermelho, embasamento de travertino e o portal de mármore com pilastras."""
    g = Grupo("fachada")
    alto = ALTO_DO_PATIO + 0.5
    parede("z", 0.0, -11.0, BATENTE - 0.2, 0, alto, 0.48, "reboco_de_fora")
    caixa(-0.24, 0.24, PORTAS + 0.18, alto, BATENTE - 0.2, FRENTE - 0.004, "reboco_de_fora")
    _corte(-0.24, 0.24, PORTAS + 0.18, alto)
    z = -11.0
    while z < BATENTE - 0.5:
        ate = min(z + sorte.uniform(0.8, 1.3), BATENTE - 0.42)
        caixa(-0.29, -0.2, 0, 0.62, z + 0.004, ate - 0.004, "travertino", 0.012)
        z = ate
    caixa(-0.32, -0.2, 0.62, 0.72, -11.0, BATENTE - 0.42, "travertino", 0.014, "z")
    _moldura_do_vao(0.0, 0.24)
    # Pilastra e entablamento, para o portão de quem manda na cidade.
    caixa(-0.42, -0.22, 0.0, 0.3, BATENTE - 0.62, BATENTE - 0.24, "marmore_polido", 0.014)
    caixa(-0.38, -0.22, 0.3, 3.05, BATENTE - 0.58, BATENTE - 0.28, "marmore_polido", 0.01, "y")
    for k in range(4):
        zz = BATENTE - 0.54 + 0.068 * k
        caixa(-0.392, -0.37, 0.42, 2.9, zz, zz + 0.03, "marmore_polido", 0.008, "y")
    for f, a, b in ((0.02, 3.05, 3.1), (0.045, 3.1, 3.2), (0.08, 3.2, 3.26)):
        caixa(-0.38 - f, -0.2, a, b, BATENTE - 0.58 - f, BATENTE - 0.28 + f, "marmore_polido", 0.01)
    for f, a, b in ((0.06, 3.26, 3.4), (0.045, 3.4, 3.62), (0.12, 3.62, 3.68), (0.2, 3.68, 3.75), (0.24, 3.75, 3.8)):
        caixa(-0.24 - f, 0.24, a, b, BATENTE - 0.72 - f, FRENTE + 0.003, "marmore_polido", 0.008, "z")
    z = BATENTE - 0.8
    while z < FRENTE - 0.05:
        caixa(-0.4, -0.3, 3.63, 3.68, z, z + 0.055, "marmore_polido", 0.004)
        z += 0.11
    caixa(-0.75, 0.2, -0.12, 0.016, BATENTE - 0.5, FRENTE, "travertino", 0.014)
    z = -10.8
    while z < FRENTE:
        viga((-0.55, alto - 0.06, z), (0.3, alto + 0.02, z), 0.09, 0.11, "madeira_escura", 0.008)
        z += 0.62
    g.usar("telhado")
    with romana.Virado(90, 0, 0, 0):
        telhado(-FRENTE - 0.02, 11.0, -0.65, alto + 0.03, 0.55, alto + 0.32, -1)
    return g


def _porta_nobre(x, z):
    """Porta de duas folhas almofadadas, com a moldura de mármore."""
    for s in (-1, 1):
        a, b = sorted((x + s * 0.55, x + s * 0.7))
        caixa(a, b, 0, 2.32, z - 0.02, z + 0.07, "marmore_polido", 0.01, "y")
        a, b = sorted((x + s * 0.55, x + s * 0.62))
        caixa(a, b, 0, 2.32, z - 0.02, z + 0.09, "marmore_polido", 0.008, "y")
    caixa(x - 0.7, x + 0.7, 2.3, 2.46, z - 0.02, z + 0.07, "marmore_polido", 0.01, "x")
    caixa(x - 0.76, x + 0.76, 2.46, 2.53, z - 0.02, z + 0.13, "marmore_polido", 0.01, "x")
    caixa(x - 0.68, x + 0.68, -0.04, 0.03, z - 0.02, z + 0.16, "marmore_polido", 0.01)
    for s in (-1, 1):
        a, b = sorted((x + s * 0.004, x + s * 0.55))
        caixa(a, b, 0.03, 2.3, z + 0.002, z + 0.022, "madeira_nobre", 0.0, "y")
        for p, q in ((a, a + 0.085), (b - 0.085, b)):
            caixa(p, q, 0.03, 2.3, z + 0.02, z + 0.045, "madeira_nobre", 0.005, "y")
        for ya, yb in ((0.03, 0.18), (0.78, 0.9), (1.32, 1.44), (2.17, 2.3)):
            caixa(a + 0.08, b - 0.08, ya, yb, z + 0.02, z + 0.044, "madeira_nobre", 0.005, "x")
        for ya, yb in ((0.18, 0.78), (0.9, 1.32), (1.44, 2.17)):
            caixa(a + 0.125, b - 0.125, ya + 0.045, yb - 0.045, z + 0.018, z + 0.038, "madeira_nobre", 0.012, "y")
        for y in (0.1, 0.84, 1.38, 2.24):
            for k in range(4):
                torneado((a + 0.1 + k * (b - a - 0.2) / 3, y, z + 0.044), [(0.014, 0), (0.011, 0.007), (0, 0.01)], "ouro_velho", 8, girar("X", 90), 80)
        torneado((x + s * 0.09, 1.11, z + 0.05), [(0.034, 0.0), (0.043, 0.006), (0.034, 0.012), (0.027, 0.006), (0.034, 0)], "ouro_velho", 16, girar("X", 90), 80)


def patio():
    """O pátio cercado de colunas, com o mosaico no meio e o andar de cima atrás do telhado."""
    g = Grupo("patio")
    a, b, fundo = 0.24, X_DA_SALA - 0.18, FUNDO_DO_PATIO
    parede_nobre("x", fundo, 1, a, b, "afresco_do_peristilo", ALTO_DO_PATIO)
    parede_nobre("z", 0.24, 1, fundo, BATENTE - 0.2, "afresco_do_peristilo", ALTO_DO_PATIO)
    parede_nobre("z", 0.24, 1, BATENTE - 0.2, FRENTE, "afresco_do_peristilo", ALTO_DO_PATIO, PORTAS + 0.18)
    for x in (2.6, 9.0):
        _porta_nobre(x, fundo + 0.03)
    parede_nobre("x", FRENTE - 0.02, -1, a, b, "afresco_do_peristilo", ALTO_DO_PATIO)
    z = FRENTE - 0.02
    plano([(b, ALTO_DO_PATIO, z), (a, ALTO_DO_PATIO, z), (a, ALTO_DE_CIMA, z), (b, ALTO_DE_CIMA, z)], "reboco_claro")
    # Chão: mosaico no pátio, placas no pórtico e o degrau entre os dois.
    _piso(a, b, COLUNAS + 0.3, FRENTE, "mosaico", 0.004)
    _piso(a, b, fundo, COLUNAS - 0.28, "piso_de_marmore", 0.014)
    x = a
    while x < b:
        ate = min(x + sorte.uniform(1.0, 1.6), b)
        caixa(x + 0.002, ate - 0.002, -0.05, 0.02, COLUNAS - 0.3, COLUNAS + 0.34, "marmore_polido", 0.006)
        x = ate
    _regua(a + 0.55, b - 0.3, COLUNAS + 0.42, FRENTE, "marmore_roxo")
    g.usar("colunas")
    for i in range(6):
        _coluna(1.1 + 2.55 * i, COLUNAS, ALTO_DO_PATIO)
    # Arquitrave, friso e cornija.
    topo = ALTO_DO_PATIO - 0.3
    for f, y0, y1 in ((0.0, 0.0, 0.09), (0.012, 0.09, 0.19), (0.03, 0.19, 0.22)):
        caixa(a - 0.05, b + 0.05, topo + y0, topo + y1, COLUNAS - 0.19 - f, COLUNAS + 0.19 + f, "marmore_polido", 0.004, "x")
    cornija("x", COLUNAS + 0.2, 1, a, b, topo + 0.22, [(0.0, 0), (0.0, 0.02), (0.05, 0.05), (0.05, 0.07), (0.14, 0.08), (0.14, 0.13), (0.17, 0.15), (0.18, 0.18), (0.0, 0.2)])
    x = a + 0.05
    while x < b:
        caixa(x, x + 0.05, topo + 0.24, topo + 0.29, COLUNAS + 0.2, COLUNAS + 0.27, "marmore_polido", 0.003)
        x += 0.1
    plano([(a, topo + 0.21, fundo), (b, topo + 0.21, fundo), (b, topo + 0.21, COLUNAS - 0.19), (a, topo + 0.21, COLUNAS - 0.19)], "madeira_nobre", [(q, p) for p, q in ((a, fundo), (b, fundo), (b, COLUNAS), (a, COLUNAS))])
    x = a + 0.4
    while x < b:
        viga((x, topo + 0.15, fundo), (x, topo + 0.15, COLUNAS - 0.18), 0.12, 0.14, "madeira_nobre", 0.012)
        x += 0.85
    # Andar de cima, com janelas de treliça.
    g.usar("andar_de_cima")
    fz = fundo - 0.02
    janelas = (2.0, 5.2, 8.4, 11.6)
    parede("x", fz - 0.15, a - 0.4, b + 0.2, ALTO_DO_PATIO, ALTO_DE_CIMA, 0.3, "reboco_claro", [(x - 0.38, x + 0.38, 4.75, 5.75) for x in janelas])
    caixa(a - 0.4, b + 0.2, ALTO_DE_CIMA - 0.22, ALTO_DE_CIMA, fz - 0.05, fz + 0.09, "travertino", 0.012, "x")
    for x in janelas:
        plano([(x - 0.38, 4.75, fz - 0.14), (x + 0.38, 4.75, fz - 0.14), (x + 0.38, 5.75, fz - 0.14), (x - 0.38, 5.75, fz - 0.14)], "breu")
        for y0, y1, f in ((4.66, 4.75, 0.09), (5.75, 5.85, 0.06)):
            caixa(x - 0.47, x + 0.47, y0, y1, fz - 0.1, fz + f, "travertino", 0.01)
        for k in range(5):
            for s in (-1, 1):
                xx = x - 0.38 + 0.19 * k
                viga((max(min(xx, x + 0.38), x - 0.38), 4.75, fz - 0.05 + 0.01 * s), (max(min(xx + s * 0.38, x + 0.38), x - 0.38), 5.75, fz - 0.05 + 0.01 * s), 0.022, 0.018, "madeira_escura", 0.0)
    g.usar("telhado")
    telhado(a - 0.2, b + 0.25, COLUNAS + 0.62, ALTO_DO_PATIO - 0.02, fundo + 0.02, ALTO_DO_PATIO + 0.72, 1)
    telhado(a - 0.6, b + 0.4, fz + 0.45, ALTO_DE_CIMA + 0.02, fz - 1.8, ALTO_DE_CIMA + 0.75, 1)
    return g


def vasos_do_patio():
    """Três vasos de mármore com loureiros, nos lugares das medidas da casa."""
    g = Grupo("vaso_nobre")
    torneado((0, 0, 0), [(0.0, 0), (0.17, 0), (0.17, 0.05), (0.13, 0.06), (0.085, 0.09), (0.075, 0.12), (0.095, 0.135), (0.09, 0.15), (0.17, 0.19), (0.235, 0.26), (0.265, 0.35), (0.255, 0.42), (0.262, 0.44), (0.31, 0.47), (0.315, 0.495), (0.29, 0.5), (0.24, 0.46), (0, 0.45)], "marmore_polido", 36, None, 45)
    for k in range(20):
        a = math.tau * k / 20
        c, s = math.cos(a), math.sin(a)
        tubo([(c * r, y, s * r) for r, y in ((0.12, 0.165), (0.18, 0.195), (0.237, 0.255), (0.268, 0.345))], 0.012, "marmore_polido", 6, 0.017)
    for s in (-1, 1):
        tubo([(s * r, y, 0) for r, y in ((0.25, 0.27), (0.33, 0.29), (0.36, 0.37), (0.33, 0.44), (0.28, 0.45))], 0.015, "marmore_polido", 8)
    torneado((0, 0.445, 0), [(0.245, 0), (0.12, 0.012), (0, 0.02)], "terra_do_corte", 18, None, 180)
    from construir_quartel import _copa
    tubo([(0, 0.45, 0), (0.015, 0.7, 0.01), (-0.01, 0.9, 0)], 0.024, "viga", 8, 0.015)
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for i in range(7):
        a = math.tau * i / 7
        fim = (0.17 * math.cos(a), 0.9 + 0.1 * (i % 3), 0.17 * math.sin(a))
        tubo([(0.01, 0.72, 0), (fim[0] * 0.6, 0.82, fim[2] * 0.6), fim], 0.009, "viga", 5, 0.004)
        _copa(bm, camada, fim, 0.18, 0.95, 74, (0.09, 0.15))
    _copa(bm, camada, (0, 1.17, 0), 0.27, 0.95, 270, (0.09, 0.15))
    base._grupo.juntar(bm, "mata", uv_pronto=True)
    return g


def degrau():
    """O degrau de mármore da porta da sala, onde o prefeito se senta. Zero no chão, no meio."""
    g = Grupo("degrau")
    caixa(-0.65, 0.8, 0.0, 0.4, -0.31, 0.27, "marmore_polido", 0.01)
    caixa(-0.69, 0.84, 0.4, 0.46, -0.31, 0.31, "marmore_polido", 0.014)
    caixa(-0.67, 0.82, 0.0, 0.06, -0.31, 0.29, "marmore_polido", 0.012)
    caixa(-0.52, 0.67, 0.12, 0.34, 0.262, 0.276, "marmore_roxo", 0.004)
    return g


# ---------------------------------------------------------------- sala e galeria

def sala():
    g = Grupo("sala")
    a, b, fundo = X_DA_SALA + 0.18, X_DA_GALERIA - 0.18, FUNDO_DA_SALA
    _divisoria(X_DA_SALA, "afresco_do_peristilo", "afresco_da_sala", FUNDO_DO_PATIO, fundo, ALTO_DO_PATIO, ALTO_DA_SALA)
    _corte(X_DA_SALA - 0.18, X_DA_SALA + 0.18, ALTO_DA_SALA, ALTO_DE_CIMA)
    plano([(X_DA_SALA - 0.18, ALTO_DO_PATIO, FRENTE), (X_DA_SALA - 0.18, ALTO_DO_PATIO, FUNDO_DO_PATIO), (X_DA_SALA - 0.18, ALTO_DE_CIMA, FUNDO_DO_PATIO), (X_DA_SALA - 0.18, ALTO_DE_CIMA, FRENTE)], "reboco_claro")
    parede_nobre("x", fundo, 1, a, b, "afresco_da_sala", ALTO_DA_SALA)
    cornija("x", fundo, 1, a, b, ALTO_DA_SALA - 0.215, CIMALHA)
    _parede_da_camera(a, b, ALTO_DA_SALA, "afresco_da_sala")
    _piso(a - 0.02, b + 0.02, fundo, FRENTE, "piso_de_marmore")
    _regua(a, b, fundo, FRENTE)
    _teto_de_caixotes(a, b, fundo, ALTO_DA_SALA)
    # Pilastras, para a parede não ser um plano só.
    for x in (a + 0.1, 18.0, 23.2, b - 0.1):
        _pilastra(x, fundo, ALTO_DA_SALA)
    return g


def _pilastra(x, fundo, alto, meia=0.13):
    caixa(x - meia - 0.04, x + meia + 0.04, 0, 0.18, fundo, fundo + 0.13, "marmore_polido", 0.01)
    caixa(x - meia, x + meia, 0.18, alto - 0.5, fundo, fundo + 0.08, "marmore_amarelo", 0.006, "y")
    for f, y0, y1 in ((0.015, 0.5, 0.47), (0.0, 0.47, 0.3), (0.03, 0.3, 0.26), (0.05, 0.26, 0.215)):
        caixa(x - meia - f, x + meia + f, alto - y0, alto - y1, fundo, fundo + 0.09 + f, "marmore_polido", 0.006)
    for k in range(3):
        _folha_de_acanto((x - 0.085 + 0.085 * k, alto - 0.475, fundo + 0.075), 0.0, 0.17, 0.0, 0.038, 0.04)


def galeria():
    """O corredor dos deuses, com a porta que ninguém abre no fim."""
    g = Grupo("galeria")
    a, b, fundo = X_DA_GALERIA + 0.18, X_DO_FIM, FUNDO_DA_GALERIA
    _divisoria(X_DA_GALERIA, "afresco_da_sala", "afresco_da_galeria", FUNDO_DA_SALA, fundo, ALTO_DA_SALA, ALTO_DA_SALA)
    parede_nobre("x", fundo, 1, a, b, "afresco_da_galeria", ALTO_DA_SALA)
    cornija("x", fundo, 1, a, b, ALTO_DA_SALA - 0.215, CIMALHA)
    _parede_da_camera(a, b, ALTO_DA_SALA, "afresco_da_galeria")
    _piso(a - 0.02, b, fundo, FRENTE, "piso_de_marmore")
    _regua(a, b, fundo, FRENTE)
    g.usar("teto")
    _teto_de_caixotes(a, b, fundo, ALTO_DA_SALA)
    g.usar("pilastras")
    # Uma de cada lado de cada estátua, como a moldura de um nicho.
    for x in (24.42, 28.6, 33.2, 37.55, 41.6):
        _pilastra(x, fundo, ALTO_DA_SALA)
    # A parede do fim: metade parede, metade corte.
    g.usar("fim")
    x = X_DO_FIM
    for z0, z1, y0 in ((fundo, -2.02, 0.0), (-0.38, FRENTE, 0.0), (-2.02, -0.38, 2.5)):
        parede_nobre("z", x, -1, z0, z1, "afresco_da_galeria", ALTO_DA_SALA, y0)
    cornija("z", x, -1, fundo, FRENTE, ALTO_DA_SALA - 0.215, CIMALHA)
    _corte(x, x + 9, -0.1, ALTO_DA_SALA + 0.32)
    # Porta de bronze, com a moldura de mármore.
    for f, s in ((0.05, 0.0), (0.075, 0.05), (0.1, 0.1)):
        for z in (-2.07, -0.33):
            lado = -1 if z < -1 else 1
            p, q = sorted((z - lado * (0.13 - s), z + lado * 0.02))
            caixa(x - f, x + 0.05, 0.0, 2.42 + 0.0 * s, p, q, "marmore_polido", 0.006, "y")
    for f, y0, y1 in ((0.05, 2.4, 2.56), (0.1, 2.42, 2.5), (0.14, 2.56, 2.61), (0.18, 2.61, 2.67)):
        caixa(x - f, x + 0.05, y0, y1, -2.1 - f * 0.4, -0.3 + f * 0.4, "marmore_polido", 0.008, "z")
    for s in (-1, 1):
        p, q = sorted((-1.2 + s * 0.006, -1.2 + s * 0.75))
        caixa(x - 0.03, x + 0.03, 0.012, 2.4, p, q, "bronze", 0.0)
        for zz0, zz1 in ((p, p + 0.08), (q - 0.08, q)):
            caixa(x - 0.06, x - 0.025, 0.012, 2.4, zz0, zz1, "bronze", 0.006, "y")
        for y0, y1 in ((0.012, 0.16), (1.12, 1.28), (2.26, 2.4)):
            caixa(x - 0.06, x - 0.025, y0, y1, p + 0.07, q - 0.07, "bronze", 0.006, "z")
        for y0, y1 in ((0.16, 1.12), (1.28, 2.26)):
            caixa(x - 0.05, x - 0.025, y0 + 0.07, y1 - 0.07, p + 0.14, q - 0.14, "bronze", 0.014)
            m = girar("Y", -90)
            torneado((x - 0.048, (y0 + y1) / 2, (p + q) / 2), [(0.12, 0.0), (0.125, 0.008), (0.1, 0.012), (0.09, 0.008), (0.05, 0.01), (0.035, 0.026), (0, 0.032)], "ouro_velho", 28, m, 50)
        for y in (0.085, 1.2, 2.33):
            for k in range(6):
                torneado((x - 0.058, y, p + 0.06 + k * 0.125), [(0.02, 0), (0.017, 0.009), (0.008, 0.017), (0, 0.018)], "ouro_velho", 10, girar("Y", -90), 80)
        zz = -1.2 + s * 0.12
        torneado((x - 0.06, 1.2, zz), [(0.04, 0), (0.036, 0.012), (0, 0.022)], "ouro_velho", 16, girar("Y", -90), 70)
        n = 20
        tubo([(x - 0.088 - 0.012 * math.sin(math.pi * i / n) ** 2, 1.13 + 0.07 * math.cos(math.tau * i / n), zz + 0.07 * math.sin(math.tau * i / n)) for i in range(n + 1)], 0.0085, "ouro_velho", 8)
    return g


def terra():
    """O que fica embaixo da casa, visto no corte."""
    g = Grupo("terra")
    z, fim = FRENTE + 0.004, X_DO_FIM + 9
    _corte(-0.05, fim, -6.0, -0.3, "terra_do_corte", z)
    _corte(-0.05, fim, -0.32, -0.09, "miolo_da_parede", z + 0.002)
    x = 0.2
    while x < X_DO_FIM:
        l = min(sorte.uniform(0.27, 0.32), X_DO_FIM - x)
        caixa(x + 0.004, x + l - 0.004, -0.09, -0.03, FRENTE - 0.05, z + 0.012, "arco_de_tijolo", 0.005)
        x += l
    caixa(0.2, X_DO_FIM, -0.03, 0.005, FRENTE - 0.05, z + 0.006, "marmore_polido")
    for _ in range(1100):
        x, y = sorte.uniform(0, X_DO_FIM + 1), -0.1 - 1.7 * sorte.random() ** 1.8
        _pedra(x, y, z - 0.012, sorte.uniform(0.02, 0.075) * (1.25 if y > -0.32 else 1), "miolo_da_parede" if sorte.random() < 0.7 else "travertino")
    for y, m in ((-0.62, "travertino"), (-1.15, "miolo_da_parede")):
        x = 0.0
        while x < fim:
            l = sorte.uniform(0.5, 1.4)
            p, q = y + 0.05 * math.sin(x * 0.9), y + 0.05 * math.sin((x + l) * 0.9)
            e = sorte.uniform(0.01, 0.045)
            plano([(x, p - e, z + 0.003), (x + l, q - e * 0.7, z + 0.003), (x + l * 0.98, q + e * 0.6, z + 0.003), (x, p + e * 0.4, z + 0.003)], m)
            x += l * sorte.uniform(1.0, 1.7)
    plano([(-34, -6, 6.2), (0, -6, 6.2), (0, -0.05, 6.2), (-34, -0.05, 6.2)], "terra_do_corte")
    plano([(-0.05, -6, 6.2), (-0.05, -6, FRENTE), (-0.05, 0.0, FRENTE), (-0.05, 0.0, 6.2)], "terra_do_corte")
    return g


# ---------------------------------------------------------------- móveis (zero no chão, no meio da peça)

def cadeira():
    """Cadeira alta do prefeito, de madeira escura com marfim e bronze, sobre um estrado baixo. A frente é +Z."""
    g = Grupo("cadeira")
    w = "madeira_nobre"
    for s in (-1, 1):
        a, b = sorted((s * 0.29, s * 0.35))
        # Pés torneados.
        for z in (0.26, -0.27):
            torneado((s * 0.32, 0, z), [(0, 0), (0.03, 0), (0.034, 0.03), (0.02, 0.05), (0.036, 0.09), (0.04, 0.14), (0.024, 0.19), (0.03, 0.22), (0.034, 0.3), (0.028, 0.36)], w, 18, None, 45)
            torneado((s * 0.32, 0.045, z), [(0.024, 0), (0.028, 0.006), (0.024, 0.012)], "ouro_velho", 18, None, 80)
            torneado((s * 0.32, 0.185, z), [(0.027, 0), (0.033, 0.008), (0.027, 0.016)], "ouro_velho", 18, None, 80)
        caixa(a, b, 0.46, 0.68, 0.23, 0.29, w, 0.008, "y")
        caixa(a - 0.01, b + 0.01, 0.68, 0.725, -0.3, 0.32, w, 0.014, "z")
        torneado((s * 0.32, 0.7, 0.325), [(0.0, 0.0), (0.03, 0.0), (0.034, 0.012), (0.02, 0.022), (0, 0.026)], "ouro_velho", 18, girar("X", 90), 60)
        caixa(a, b, 0.36, 1.52, -0.36, -0.29, w, 0.008, "y")
        torneado((s * 0.32, 1.52, -0.325), [(0.02, 0), (0.04, 0.03), (0.038, 0.06), (0.018, 0.09), (0.008, 0.12), (0, 0.125)], "ouro_velho", 18, None, 60)
        for y in (0.52, 0.62):
            caixa(a + 0.012, b - 0.012, y - 0.008, y + 0.008, -0.29, 0.23, w, 0.004, "z")
    caixa(-0.35, 0.35, 0.36, 0.42, -0.33, 0.3, w, 0.01, "x")
    for k in range(9):
        x = -0.28 + 0.07 * k
        torneado((x, 0.39, 0.3), [(0.018, 0), (0.014, 0.006), (0, 0.009)], "marfim", 10, girar("X", 90), 80)
    # Encosto: painel com moldura e um medalhão.
    caixa(-0.3, 0.3, 0.5, 1.42, -0.345, -0.315, w, 0.0, "y")
    caixa(-0.35, 0.35, 1.42, 1.53, -0.36, -0.29, w, 0.012, "x")
    for x0, x1, y0, y1 in ((-0.27, 0.27, 0.56, 0.585), (-0.27, 0.27, 1.345, 1.37), (-0.27, -0.245, 0.56, 1.37), (0.245, 0.27, 0.56, 1.37)):
        caixa(x0, x1, y0, y1, -0.318, -0.302, "marfim", 0.003)
    torneado((0, 1.16, -0.315), [(0.1, 0.0), (0.105, 0.01), (0.09, 0.016), (0.08, 0.01), (0.045, 0.012), (0.03, 0.022), (0, 0.026)], "ouro_velho", 28, girar("X", 90), 50)

    def pano(u, v):
        q = (u - 0.5) * 2
        gordo = 0.045 * (1 - abs(q) ** 5) * (1 - abs(v * 2 - 1) ** 5)
        return (q * 0.285, 0.415 + gordo, 0.28 - 0.57 * v)
    superficie(pano, 14, 14, "almofada", 0.6, 0.6)
    return g


def estrado():
    g = Grupo("estrado")
    caixa(-1.1, 1.1, 0.0, 0.004, -0.65, 1.0, "marmore_roxo", 0.0)
    return g


def mesa_do_cargo():
    """Mesa de tampo de mármore com pés de bronze em forma de pata, os rolos, a caixa de tintas e a tabuinha."""
    g = Grupo("mesa_do_cargo")
    caixa(-0.62, 0.62, 0.755, 0.8, -0.32, 0.32, "marmore_polido", 0.014)
    caixa(-0.57, 0.57, 0.735, 0.757, -0.27, 0.27, "marmore_polido", 0.006)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * 0.48, sz * 0.2
            tubo([(x, 0.74, z), (x + sx * 0.025, 0.62, z + sz * 0.02), (x + sx * 0.012, 0.42, z + sz * 0.01), (x - sx * 0.01, 0.2, z), (x + sx * 0.012, 0.07, z + sz * 0.01), (x + sx * 0.03, 0.03, z + sz * 0.02)], 0.026, "bronze", 12, 0.016)
            for k in (-1, 0, 1):
                tubo([(x + sx * 0.02, 0.04, z + sz * 0.012 + k * 0.015), (x + sx * 0.05, 0.026, z + sz * 0.02 + k * 0.018), (x + sx * 0.066, 0.01, z + sz * 0.02 + k * 0.02)], 0.013, "bronze", 8, 0.008)
            torneado((x + sx * 0.01, 0.4, z + sz * 0.008), [(0.026, 0), (0.034, 0.01), (0.034, 0.02), (0.026, 0.03)], "ouro_velho", 14, None, 80)
    for sz in (-1, 1):
        tubo([(-0.48, 0.24, sz * 0.2), (0, 0.27, sz * 0.02), (0.48, 0.24, -sz * 0.2)], 0.011, "bronze", 8)
    # Rolos de papiro, uns fechados e um meio aberto.
    for i, (x, z, t) in enumerate(((-0.4, -0.1, 4), (-0.33, -0.1, -3), (-0.365, -0.1, 1))):
        y = 0.8 + (0.03 if i < 2 else 0.083)
        m = girar("Z", t) @ girar("X", 90)
        torneado((x, y, z + 0.2), [(0, 0.0), (0.012, 0.0), (0.03, 0.002), (0.031, 0.01), (0.031, 0.39), (0.03, 0.398), (0.012, 0.4), (0, 0.4)], "papiro", 18, m, 50)
        for k in (0.0, 0.4):
            fim = m @ Vector((0, 0, k + (0.02 if k else -0.02)))
            torneado((x + fim.x, y + fim.z, z + 0.2 - fim.y), [(0, -0.006), (0.012, -0.004), (0.012, 0.004), (0, 0.006)], "marfim", 10, m, 80)

    def folha(u, v):
        return (-0.17 + 0.4 * u, 0.803 + 0.035 * max(0, abs(u - 0.5) * 2 - 0.82) / 0.18, 0.15 - 0.27 * v)
    superficie(folha, 24, 2, "papiro", 0.4, 0.27)
    for x in (-0.19, 0.25):
        torneado((x, 0.829, 0.15), [(0, 0.0), (0.024, 0.0), (0.027, 0.005), (0.027, 0.265), (0.024, 0.27), (0, 0.27)], "papiro", 16, girar("X", 90), 50)
    for l in range(7):
        x = -0.1
        while x < 0.17:
            w = sorte.uniform(0.012, 0.035)
            zz = 0.11 - 0.03 * l
            plano([(x, 0.8045, zz), (x + w, 0.8045, zz), (x + w, 0.8045, zz - 0.007), (x, 0.8045, zz - 0.007)], "ferro_velho")
            x += w + 0.01
    caixa(0.36, 0.54, 0.8, 0.86, -0.18, -0.02, "madeira_nobre", 0.006, "x")
    torneado((0.45, 0.86, -0.1), [(0, 0), (0.03, 0), (0.034, 0.02), (0.022, 0.04), (0.024, 0.048), (0.012, 0.048), (0.01, 0.03), (0, 0.03)], "bronze", 18, None, 50)
    tubo([(0.36, 0.808, 0.13), (0.55, 0.808, 0.07)], 0.004, "bronze", 6, 0.002)
    return g


def banco_de_marmore():
    """Banco da galeria: assento de mármore sobre dois pés em forma de leão alado, muito simplificados."""
    g = Grupo("banco_de_marmore")
    caixa(-0.75, 0.75, 0.38, 0.46, -0.25, 0.25, "marmore_polido", 0.016)
    caixa(-0.71, 0.71, 0.355, 0.385, -0.215, 0.215, "marmore_polido", 0.01)
    for s in (-1, 1):
        x = s * 0.53
        caixa(x - 0.1, x + 0.1, 0.0, 0.05, -0.23, 0.23, "marmore_polido", 0.012)
        # Pé recortado, com volutas em cima e patas embaixo.
        perfil = [(0.21, 0.05), (0.215, 0.09), (0.17, 0.12), (0.13, 0.17), (0.135, 0.23), (0.18, 0.29), (0.2, 0.36)]
        bm = bmesh.new()
        contorno = [(-z, y) for z, y in perfil] + [(z, y) for z, y in reversed(perfil)]
        for lado in (-1, 1):
            bm.faces.new([bm.verts.new(ponto(x + lado * 0.07, y, z)) for z, y in contorno])
        bm.verts.ensure_lookup_table()
        n = len(contorno)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([bm.verts[i], bm.verts[j], bm.verts[n + j], bm.verts[n + i]])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        base._grupo.juntar(bm, "marmore_polido")
        for sz in (-1, 1):
            torneado((x - 0.085, 0.315, sz * 0.165), [(0, 0.0), (0.03, 0.0), (0.036, 0.008), (0.036, 0.162), (0.03, 0.17), (0, 0.17)], "marmore_polido", 20, girar("Y", 90), 50)
            for k in (-1, 0, 1):
                torneado((x + k * 0.04, 0.045, sz * 0.2), [(0, 0), (0.024, 0.004), (0.028, 0.02), (0.018, 0.04), (0, 0.045)], "marmore_polido", 12, None, 80)
    return g


def candelabro():
    """Pé alto de bronze com a lamparina de dois bicos. A chama fica 7 cm para o lado da câmera."""
    g = Grupo("candelabro")
    for k in range(3):
        t = math.radians(90 + 120 * k)
        c, s = math.cos(t), math.sin(t)
        tubo([(0.015 * c, 0.17, 0.015 * s), (0.06 * c, 0.175, 0.06 * s), (0.115 * c, 0.1, 0.115 * s), (0.13 * c, 0.035, 0.13 * s), (0.17 * c, 0.02, 0.17 * s)], 0.014, "bronze", 10, 0.011)
        for d in (-0.35, 0, 0.35):
            cc, ss = math.cos(t + d), math.sin(t + d)
            tubo([(0.155 * c, 0.022, 0.155 * s), (0.155 * c + 0.03 * cc, 0.018, 0.155 * s + 0.03 * ss), (0.155 * c + 0.042 * cc, 0.006, 0.155 * s + 0.042 * ss)], 0.0085, "bronze", 7, 0.005)
        torneado((0.09 * c, 0.145, 0.09 * s), [(0, 0), (0.014, 0.005), (0.018, 0.018), (0.01, 0.03), (0, 0.032)], "ouro_velho", 10, None, 80)
    torneado((0, 0, 0), [(0, 0.12), (0.03, 0.13), (0.045, 0.16), (0.03, 0.19), (0.02, 0.2), (0.03, 0.225), (0.022, 0.25)], "bronze", 24, None, 45)
    # Haste canelada.
    n = 16
    for k in range(n // 2):
        a = math.tau * k / (n // 2)
        tubo([(0.0125 * math.cos(a), 0.25, 0.0125 * math.sin(a)), (0.0095 * math.cos(a), 1.27, 0.0095 * math.sin(a))], 0.0062, "bronze", 6, 0.005)
    torneado((0, 1.26, 0), [(0.014, 0), (0.026, 0.01), (0.02, 0.025), (0.03, 0.045), (0.034, 0.075), (0.018, 0.1), (0.024, 0.11), (0.06, 0.135), (0.105, 0.15), (0.11, 0.16), (0.09, 0.162), (0, 0.158)], "bronze", 28, None, 45)
    for y in (0.62, 0.95):
        torneado((0, y, 0), [(0.014, 0), (0.024, 0.008), (0.024, 0.018), (0.014, 0.026)], "ouro_velho", 18, None, 80)
    # Lamparina de bronze.
    torneado((0, 1.42, 0), [(0, 0), (0.03, 0), (0.054, 0.018), (0.056, 0.03), (0.042, 0.042), (0.018, 0.046), (0.014, 0.06), (0, 0.066)], "bronze", 24, None, 50)
    torneado((0, 1.428, 0.07), [(0, 0), (0.017, 0.002), (0.021, 0.014), (0.018, 0.026), (0.009, 0.027), (0, 0.018)], "bronze", 14, None, 60)
    tubo([(0, 1.44, 0.03), (0, 1.44, 0.07)], 0.018, "bronze", 10)
    tubo([(0, 1.445 + 0.04 * math.sin(t), -0.05 - 0.028 * (1 - math.cos(t))) for t in [k * 0.5 for k in range(7)]], 0.006, "bronze", 8)
    return g


def pedestal():
    """O pedestal de cada estátua, com 0,95 m. A frente é +Z."""
    g = Grupo("pedestal")
    m = "marmore_polido"
    for f, y0, y1 in ((0.43, 0.0, 0.08), (0.41, 0.08, 0.105), (0.385, 0.105, 0.125), (0.365, 0.125, 0.14)):
        caixa(-f, f, y0, y1, -f + 0.04, f - 0.04, m, 0.007)
    for x in (-0.31, 0.31):
        for z in (-0.27, 0.27):
            caixa(x - 0.04, x + 0.04, 0.14, 0.81, z - 0.04, z + 0.04, m, 0.004, "y")
    for y in (0.17, 0.78):
        caixa(-0.35, 0.35, y - 0.03, y + 0.03, -0.31, 0.31, m, 0.004, "x")
    caixa(-0.335, 0.335, 0.14, 0.81, -0.295, 0.295, "marmore_roxo", 0.0)
    for f, y0, y1 in ((0.365, 0.81, 0.828), (0.385, 0.828, 0.85), (0.405, 0.85, 0.875), (0.42, 0.875, 0.93), (0.41, 0.93, 0.95)):
        caixa(-f, f, y0, y1, -f + 0.04, f - 0.04, m, 0.006)
    # Coroa de louro na frente.
    for lado in (-1, 1):
        for k in range(9):
            a = -1.35 + 2.7 * k / 8
            x, y = lado * 0.13 * math.cos(a), 0.475 + 0.15 * math.sin(a)
            torneado((x, y, 0.294), [(0.022, 0), (0.017, 0.008), (0, 0.013)], "ouro_velho", 8, girar("X", 90) @ Matrix.Rotation(-(a + 1.2) * lado, 4, "Z") @ Matrix.Diagonal((0.55, 1.7, 1, 1)), 80)
    return g


def escudo():
    """Escudo oval de bronze da estátua de Marte: 72 cm por 1,04 m. A frente é +Z, e o zero fica no meio."""
    g = Grupo("escudo")
    a, b = 0.36, 0.52

    def frente(u, v, fora=0.0):
        r, t = v, u * math.tau
        return (a * r * math.cos(t), b * r * math.sin(t), 0.055 * (1 - r * r) + fora)

    def rosto(u, v):
        r = 0.1 + 0.9 * v
        t = u * math.tau
        rel = 0.0045 * math.exp(-((r - 0.9) / 0.018) ** 2) + 0.004 * math.exp(-((r - 0.42) / 0.02) ** 2)
        raio = max(0.0, math.cos(t * 12)) ** 3 * math.exp(-((r - 0.65) / 0.13) ** 2) * 0.007
        return frente(u, r, rel + raio)
    superficie(rosto, 144, 34, "bronze", 1.4, 0.45)
    superficie(lambda u, v: (lambda p: (p[0], p[1], p[2] - 0.012))(frente(1 - u, v)), 48, 4, "couro", 1.4, 0.45)
    n = 48
    tubo([((a + 0.004) * math.cos(math.tau * k / n), (b + 0.004) * math.sin(math.tau * k / n), -0.002) for k in range(n + 1)], 0.0125, "ouro_velho", 8)
    torneado((0, 0, 0.045), [(0.14, 0.0), (0.142, 0.008), (0.118, 0.014), (0.105, 0.02), (0.098, 0.05), (0.075, 0.078), (0.04, 0.092), (0.018, 0.096), (0.012, 0.115), (0, 0.118)], "ouro_velho", 32, girar("X", 90) @ Matrix.Identity(4), 45)
    for k in range(20):
        t = math.tau * k / 20
        torneado((a * 0.955 * math.cos(t), b * 0.965 * math.sin(t), 0.006), [(0.009, 0), (0.007, 0.006), (0, 0.009)], "ouro_velho", 8, girar("X", 90), 80)
    for y in (-0.16, 0.12):
        tubo([(-0.12, y, 0.02), (-0.07, y, -0.035), (0.07, y, -0.035), (0.12, y, 0.02)], 0.013, "couro", 8)
    return g


def bengala_nobre():
    """A bengala de Cromácio: madeira escura, ponteira de bronze e o castão de marfim. Zero na ponta, 86 cm."""
    g = Grupo("bengala_nobre")
    torneado((0, 0, 0), [(0, 0), (0.01, 0.001), (0.0125, 0.012), (0.013, 0.05), (0.0115, 0.056)], "bronze", 16, None, 50)
    torneado((0, 0, 0), [(0.0112, 0.055), (0.0125, 0.3), (0.0145, 0.6), (0.0155, 0.8)], "madeira_nobre", 16, None, 60)
    for y in (0.3, 0.56):
        torneado((0, y, 0), [(0.013, 0), (0.0175, 0.006), (0.0175, 0.014), (0.013, 0.02)], "madeira_nobre", 16, None, 70)
    torneado((0, 0.79, 0), [(0.0155, 0), (0.02, 0.006), (0.0175, 0.014), (0.0175, 0.03), (0.021, 0.036), (0.017, 0.045)], "ouro_velho", 18, None, 50)
    tubo([(0, 0.82, 0.002), (0, 0.848, 0.0), (0, 0.861, -0.02), (0, 0.864, -0.05), (0, 0.856, -0.078)], 0.0155, "marfim", 14, 0.011)
    tubo([(0, 0.848, 0.0), (0, 0.862, 0.02), (0, 0.866, 0.045), (0, 0.861, 0.066)], 0.0155, "marfim", 14, 0.013)
    for z, r in ((-0.078, 0.0135), (0.068, 0.016)):
        torneado((0, 0.858 if z < 0 else 0.861, z), [(0, -r), (r * 0.7, -r * 0.7), (r, 0), (r * 0.7, r * 0.7), (0, r)], "marfim", 14, None, 180)
    return g


def por_tras():
    """Paredes e lajes que a câmera nunca vê, para o luar não atravessar a casa."""
    g = Grupo("por_tras")
    caixa(0.0, X_DA_SALA, 0, ALTO_DO_PATIO + 0.1, FUNDO_DO_PATIO - 0.4, FUNDO_DO_PATIO - 0.05, "miolo_da_parede")
    caixa(X_DA_SALA - 0.1, X_DO_FIM + 9, 0, ALTO_DA_SALA + 0.4, FUNDO_DA_SALA - 0.4, FUNDO_DA_SALA - 0.05, "miolo_da_parede")
    caixa(X_DA_GALERIA, X_DO_FIM + 9, 0, ALTO_DA_SALA + 0.4, FUNDO_DA_SALA - 0.05, FUNDO_DA_GALERIA - 0.05, "miolo_da_parede")
    caixa(X_DA_SALA - 0.1, X_DO_FIM + 9, ALTO_DA_SALA + 0.05, ALTO_DA_SALA + 0.3, FUNDO_DA_SALA - 0.4, FRENTE - 0.04, "miolo_da_parede")
    caixa(X_DA_SALA - 0.1, X_DA_SALA + 0.1, ALTO_DA_SALA, ALTO_DE_CIMA, FUNDO_DO_PATIO - 0.4, FRENTE - 0.04, "miolo_da_parede")
    return g


MODELOS = (bengala_nobre, por_tras, fachada, patio, vasos_do_patio, degrau, sala, galeria, terra, cadeira, estrado, mesa_do_cargo, banco_de_marmore, candelabro, pedestal, escudo)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pedidos = sys.argv[1:]
    for modelo in MODELOS:
        if not pedidos or modelo.__name__ in pedidos:
            usar_sorte(modelo.__name__)
            gravar(modelo(), SAIDA)


if __name__ == "__main__":
    principal()
