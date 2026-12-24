"""Modela a rua do mercado (cena S1B, "Um grão de incenso") e grava arte/modelos/cenario/mercado/*.gltf.
As medidas são as dos blocos cinzas aprovados, em metros e nas coordenadas do Godot:
x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0. A parede das casas fica em z = -5.

Referências (as mesmas do roteiro da fase): prédios de tijolo com lojas embaixo, arcos de descarga e balcões, e o vão
da loja fechado por tábuas verticais, como em Óstia (https://ostia-antica.org/dict/topics/shops/shops.htm);
fonte de lajes com um bloco de pé, a cara esculpida e a bica, como em Pompeia; o moinho em ampulheta; o pão redondo
riscado em oito; e o calçamento de pedras escuras de muitos lados.

Os rostos da fonte e da estatueta saem dos corpos de construir_povo.py (rode aquele antes).
Os materiais recebem no jogo os desgastes de scripts/mercado.gd, pelo nome.
Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_mercado.py [nome do modelo ...]"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

import construir_casa as base
import construir_quartel as quartel
from construir_casa import Grupo, caixa, gravar, parede, plano, ponto, superficie, torneado, tubo
from construir_quartel import girar, telhado, viga

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "mercado")
POVO = os.path.join(base.RAIZ, "arte", "modelos", "personagens", "povo")

base.MATERIAIS.update({
    "basalto": (None, 0.7, (0.2, 0.2, 0.21), 0.0),
    "entre_pedras": ("stony_dirt_path", 1.6, (0.5, 0.46, 0.42), None),
    "reboco_ocre": ("rough_plaster_broken", 3.4, (0.86, 0.66, 0.42), None),
    "reboco_rosado": ("rough_plaster_broken", 3.4, (0.8, 0.55, 0.45), None),
    "reboco_claro": ("rough_plaster_broken", 3.4, (0.92, 0.85, 0.74), None),
    "reboco_de_dentro": ("clay_plaster", 2.0, (0.72, 0.6, 0.48), None),
    "marmore_gasto": ("marble_01", 3.0, (0.9, 0.86, 0.8), None),
    "pedra_do_moinho": ("rock_boulder_dry", 1.4, (0.36, 0.34, 0.33), None),
    "pedra_da_fonte": ("rock_boulder_dry", 1.8, (0.78, 0.74, 0.66), None),
    "toldo": ("rough_linen", 0.9, (0.8, 0.7, 0.5), None),
    "saco": ("hessian_230", 0.28, (0.86, 0.72, 0.5), None),
    "trigo": ("thatch_roof_angled", 0.3, (1, 0.85, 0.55), None),
    "crosta": ("white_stucco", 0.3, (0.5, 0.25, 0.09), None),
    "miolo_do_pao": ("white_stucco", 0.25, (0.88, 0.76, 0.56), None),
    "brasa": (None, 0.9, (1.0, 0.32, 0.06), 0.0),
    "cera": (None, 0.35, (0.03, 0.025, 0.022), 0.0),
    "folha_de_couve": (None, 0.6, (0.28, 0.42, 0.17), 0.0),
    "talo_branco": (None, 0.5, (0.82, 0.83, 0.68), 0.0),
    "agua": (None, 0.05, (0.1, 0.16, 0.17), 0.0),
    "mata": ("FOLHAS", 1.0, (0.16, 0.24, 0.15), None),
    "colina": ("dirt_floor", 6.0, (0.5, 0.5, 0.3), None),
})

ESQUERDA, DIREITA, FACHADA = -16.0, 72.0, -5.0
TERREO, ANDAR = 3.9, 2.9
GALERIA = (19.4, 27.6, -5.0, 0.6, 3.3)
sorte = random.Random(3)


def usar_sorte(nome):
    for r in (sorte, base.sorte, quartel.sorte):
        r.seed(nome)


# ---------------------------------------------------------------- chão

def _celula(meio, vizinhos, folga):
    """Polígono de tudo o que fica mais perto deste ponto do que dos vizinhos."""
    cantos = [(meio[0] + a * 1.2, meio[1] + b * 1.2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for vx, vz in vizinhos:
        nx, nz = vx - meio[0], vz - meio[1]
        d = math.hypot(nx, nz)
        nx, nz = nx / d, nz / d
        limite = d / 2 - folga
        novos = []
        for i, a in enumerate(cantos):
            b = cantos[(i + 1) % len(cantos)]
            da = (a[0] - meio[0]) * nx + (a[1] - meio[1]) * nz - limite
            db = (b[0] - meio[0]) * nx + (b[1] - meio[1]) * nz - limite
            if da <= 0:
                novos.append(a)
            if da * db < 0:
                t = da / (da - db)
                novos.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        cantos = novos
        if len(cantos) < 3:
            return []
    return cantos


def _arredondar(cantos, quanto=0.16):
    """Cada quina vira dois pontos."""
    saida = []
    for i, c in enumerate(cantos):
        a, b = cantos[i - 1], cantos[(i + 1) % len(cantos)]
        for t in (quanto * 0.6, -quanto * 0.6):
            de = a if t > 0 else b
            s = abs(t)
            q = 0.22 * (1 - s / quanto)
            meio = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            p = (c[0] + (de[0] - c[0]) * s, c[1] + (de[1] - c[1]) * s)
            saida.append((p[0] + (meio[0] - p[0]) * q * quanto, p[1] + (meio[1] - p[1]) * q * quanto))
    return saida


def assentar(cantos, sulco):
    """Põe no chão uma pedra com este contorno, um pouco torta e com a borda arredondada."""
    contorno = _arredondar(cantos)
    cx = sum(p[0] for p in contorno) / len(contorno)
    cz = sum(p[1] for p in contorno) / len(contorno)
    alto = sorte.uniform(-0.013, 0.003) - sulco
    inclina = (sorte.uniform(-0.012, 0.012), sorte.uniform(-0.012, 0.012))
    tom = sorte.random()
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    aneis = []
    for encolhe, y, borda in ((0.0, -0.045, 1.0), (0.014, -0.01, 0.8), (0.06, 0.002, 0.0)):
        anel = []
        for x, z in contorno:
            d = math.hypot(x - cx, z - cz)
            f = max(1 - encolhe / max(d, 1e-6), 0.2)
            px, pz = cx + (x - cx) * f, cz + (z - cz) * f
            anel.append((bm.verts.new(ponto(px, alto + y + inclina[0] * (px - cx) + inclina[1] * (pz - cz), pz)), borda))
        aneis.append(anel)
    n = len(contorno)
    faces = []
    for a, b in zip(aneis, aneis[1:]):
        for k in range(n):
            faces.append([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])
    faces.append(aneis[-1])
    for cantos_ in faces:
        face = bm.faces.new([v for v, _ in cantos_])
        face.smooth = True
        valores = {v: b for v, b in cantos_}
        for canto in face.loops:
            canto[camada].uv = (tom, valores[canto.vert])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    base._grupo.juntar(bm, "basalto", uv_pronto=True)


def calcamento():
    """Pedras de basalto de muitos lados. A imagem da pedra vem do lugar no mundo; a UV leva a sorte de cada pedra e a distância da borda."""
    g = Grupo("calcamento")
    passo = 0.66
    pontos = {}
    linhas, colunas = range(-1, 20), range(-2, int((DIREITA - ESQUERDA) / passo) + 3)
    for j in linhas:
        for i in colunas:
            x = ESQUERDA + (i + 0.5 * (j % 2)) * passo + sorte.uniform(-0.21, 0.21)
            pontos[i, j] = (x, -4.1 + j * passo * 0.86 + sorte.uniform(-0.19, 0.19))
    for (i, j), meio in pontos.items():
        if j < 0 or j > 18:
            continue
        vizinhos = [pontos[k] for k in ((i + a, j + b) for a in range(-2, 3) for b in range(-2, 3) if a or b) if k in pontos]
        cantos = _celula(meio, vizinhos, sorte.uniform(0.009, 0.017))
        if len(cantos) < 3:
            continue
        cantos = [(x, max(z, -3.87)) for x, z in cantos]
        if max(z for _, z in cantos) < -3.7:
            continue
        g.usar("trecho_%d" % min(max(int((meio[0] - ESQUERDA) / 11), 0), 7))
        cz = sum(p[1] for p in cantos) / len(cantos)
        # Trilhas gastas pelas rodas, na frente e atrás de quem anda.
        sulco = 0.012 * max(math.exp(-((cz - 2.35) / 0.17) ** 2), math.exp(-((cz - 3.75) / 0.17) ** 2))
        assentar(cantos, sulco)
    return g


def calcada():
    """Lajes claras junto das casas, com o meio-fio."""
    g = Grupo("calcada")
    x = ESQUERDA
    while x < DIREITA:
        l = sorte.uniform(0.7, 1.15)
        for z0, z1 in ((-5.05, -4.56), (-4.55, -4.12)):
            caixa(x + 0.006, x + l - 0.006, -0.05, 0.018 + sorte.uniform(-0.006, 0.004), z0 + 0.005, z1 - 0.005, "travertino", 0.012, giro=girar("X", sorte.uniform(-0.4, 0.4)))
        caixa(x + 0.006, x + l - 0.006, -0.08, 0.026 + sorte.uniform(-0.007, 0.004), -4.11, -3.88, "travertino", 0.022, giro=girar("Z", sorte.uniform(-0.5, 0.5)))
        x += l
    return g


# ---------------------------------------------------------------- prédios

def arco_abatido(x, y, vao, z, largura=0.36, subida=0.12, saliencia=0.022):
    """Tijolos em leque por cima de um vão reto."""
    corda = vao + 0.3
    raio = (corda * corda / 4 + subida * subida) / (2 * subida)
    abre = math.asin(corda / 2 / raio)
    centro = y + subida - raio
    partes = max(7, round(corda / 0.075))
    for k in range(partes):
        a, b = -abre + 2 * abre * k / partes, -abre + 2 * abre * (k + 0.9) / partes
        fora = raio + largura * sorte.uniform(0.97, 1.03)
        cantos = [(x + math.sin(t) * r, centro + math.cos(t) * r) for t, r in ((a, raio), (b, raio), (b, fora), (a, fora))]
        s = sorte.random()
        plano([(px, py, z + saliencia) for px, py in cantos], "arco_de_tijolo", [(0, s), (0, s + 0.07), (largura, s + 0.07), (largura, s)])
        for i, j in ((3, 2), (1, 0)):
            (xa, ya), (xb, yb) = cantos[i], cantos[j]
            plano([(xa, ya, z + saliencia), (xb, yb, z + saliencia), (xb, yb, z), (xa, ya, z)], "arco_de_tijolo")


def _janela(x, y, jeito, material_da_parede):
    """jeito: 0 = folhas abertas, 1 = uma folha aberta, 2 = fechada."""
    l, h, z = 0.38, 1.15, FACHADA
    plano([(x - l, y, z - 0.3), (x + l, y, z - 0.3), (x + l, y + h, z - 0.3), (x - l, y + h, z - 0.3)], "breu")
    for s in (-1, 1):
        a, b = sorted((x + s * l, x + s * (l - 0.06)))
        caixa(a, b, y, y + h, z - 0.24, z - 0.1, "viga", 0.006, "y")
    for h0, h1 in ((y, y + 0.05), (y + h - 0.06, y + h)):
        caixa(x - l, x + l, h0, h1, z - 0.24, z - 0.1, "viga", 0.006, "x")
    caixa(x - l - 0.14, x + l + 0.14, y - 0.09, y, z - 0.2, z + 0.1, "travertino", 0.014)
    arco_abatido(x, y + h + 0.02, l * 2, z, 0.3, 0.08)
    for s in (-1, 1):
        aberta = jeito == 0 or (jeito == 1 and s > 0)
        if aberta:
            _folha(x + s * (l + 0.2), y, h, z + 0.035, girar("Z", s * sorte.uniform(2, 14)))
        elif jeito:
            _folha(x + s * l / 2, y, h, z - 0.1, None)


def _folha(x, y, h, z, giro):
    """Folha de janela: três tábuas e duas travessas."""
    m = giro or Matrix.Identity(4)
    for k in range(3):
        d = m @ Vector((-0.125 + k * 0.125, 0, 0))
        caixa(x + d.x - 0.06, x + d.x + 0.06, y - 0.02, y + h + 0.02, z - d.y - 0.014, z - d.y + 0.014, "porta_velha", 0.004, "y", giro)
    for t in (0.22, 0.8):
        d = m @ Vector((0, -0.024, 0))
        caixa(x - 0.18, x + 0.18, y + h * t - 0.045, y + h * t + 0.045, z - d.y - 0.012, z - d.y + 0.012, "viga", 0.004, "x", giro)


def _porta(x):
    """Porta da casa, sempre aberta para o escuro: é por ela que o povo entra e sai."""
    z = FACHADA
    for s in (-1, 1):
        a, b = sorted((x + s * 0.48, x + s * 0.66))
        caixa(a, b, 0.0, 2.42, z - 0.2, z + 0.055, "travertino", 0.014, "y")
    caixa(x - 0.76, x + 0.76, 2.38, 2.62, z - 0.2, z + 0.08, "travertino", 0.016, "x")
    arco_abatido(x, 2.64, 1.3, z, 0.36, 0.14)
    plano([(x - 0.5, 0, z - 0.02), (x + 0.5, 0, z - 0.02), (x + 0.5, 2.4, z - 0.02), (x - 0.5, 2.4, z - 0.02)], "breu")
    caixa(x - 0.6, x + 0.6, -0.03, 0.03, z - 0.05, z + 0.24, "travertino", 0.012)


def _vao_de_loja(x, largura):
    z = FACHADA
    for s in (-1, 1):
        a, b = sorted((x + s * largura / 2, x + s * (largura / 2 + 0.2)))
        caixa(a, b, 0.0, 3.0, z - 0.45, z + 0.045, "travertino", 0.014, "y")
    caixa(x - largura / 2 - 0.26, x + largura / 2 + 0.26, 2.95, 3.14, z - 0.45, z + 0.06, "viga", 0.02, "x")
    arco_abatido(x, 3.16, largura, z, 0.42, 0.16)
    # Soleira com a canaleta das tábuas.
    caixa(x - largura / 2, x + largura / 2, -0.04, 0.03, z - 0.42, z + 0.02, "travertino", 0.012)
    caixa(x - largura / 2 + 0.1, x + largura / 2 - 0.1, 0.028, 0.034, z - 0.26, z - 0.19, "breu")


def _loja_aberta(x, largura, fundo=3.4):
    """A sala atrás do vão: paredes, teto de vigas, prateleiras e as tábuas da noite encostadas do lado de fora."""
    _vao_de_loja(x, largura)
    z0, z1 = FACHADA - fundo, FACHADA - 0.45
    a, b, alto = x - largura / 2 - 0.25, x + largura / 2 + 0.25, 3.35
    plano([(a, 0, z0), (b, 0, z0), (b, alto, z0), (a, alto, z0)], "reboco_de_dentro")
    plano([(a, 0, z1), (a, 0, z0), (a, alto, z0), (a, alto, z1)], "reboco_de_dentro")
    plano([(b, 0, z0), (b, 0, z1), (b, alto, z1), (b, alto, z0)], "reboco_de_dentro")
    plano([(a, 0.0, z1), (b, 0.0, z1), (b, 0.0, z0), (a, 0.0, z0)], "travertino")
    plano([(a, alto, z0), (b, alto, z0), (b, alto, z1), (a, alto, z1)], "porta_velha")
    for s, de, ate in ((a, z0, z1), (b, z0, z1)):
        caixa(min(s, s + 0.012 * (1 if s == a else -1)), max(s, s + 0.012 * (1 if s == a else -1)), 0, 1.1, de, ate, "vermelho")
    caixa(a, b, 0, 1.1, z0, z0 + 0.012, "vermelho")
    k = a + 0.3
    while k < b:
        viga((k, alto - 0.1, z0), (k, alto - 0.1, z1), 0.13, 0.17, "viga", 0.01)
        k += 0.62
    for i in range(5):
        caixa(x + largura / 2 + 0.26 + i * 0.15, x + largura / 2 + 0.39 + i * 0.15, 0.03, 2.72 + sorte.uniform(-0.03, 0.03), FACHADA + 0.12, FACHADA + 0.16, "porta_velha", 0.006, "y", girar("X", -5 + sorte.uniform(-1, 1)))


def _loja_fechada(x, largura):
    """Vão fechado: tábuas de pé encaixadas umas nas outras, a porta estreita no canto e a tranca."""
    _vao_de_loja(x, largura)
    z = FACHADA - 0.22
    n = round(largura / 0.27)
    passo = largura / n
    for i in range(n):
        a = x - largura / 2 + i * passo
        fora = 0.025 * (i % 2) + (0.03 if i >= n - 3 else 0)
        caixa(a + 0.004, a + passo - 0.004, 0.03, 2.95, z - 0.03 + fora, z + 0.012 + fora, "porta_velha", 0.006, "y")
    for y in (0.75, 2.2):
        caixa(x - largura / 2, x + largura / 2 - 3 * passo, y - 0.05, y + 0.05, z + 0.03, z + 0.075, "viga", 0.008, "x")
    a = x + largura / 2 - 3 * passo
    for y in (0.5, 1.4, 2.4):
        caixa(a + 0.03, x + largura / 2 - 0.03, y - 0.05, y + 0.05, z + 0.065, z + 0.095, "viga", 0.006, "x")
    torneado((a + 0.12, 1.12, z + 0.1), [(0.055, 0), (0.055, 0.012), (0.03, 0.02), (0, 0.022)], "ferro", 14, girar("X", 90), 60)
    plano([(x - largura / 2, 0, z - 0.06), (x + largura / 2, 0, z - 0.06), (x + largura / 2, 3, z - 0.06), (x - largura / 2, 3, z - 0.06)], "breu")


def _balcao(x0, x1):
    """Sacada de madeira no primeiro andar, sobre mísulas."""
    y, z0, z1 = TERREO, FACHADA, FACHADA + 1.0
    x = x0 + 0.1
    while x < x1:
        viga((x, y - 0.13, z0 - 0.1), (x, y - 0.13, z1 + 0.06), 0.11, 0.14, "viga", 0.012)
        viga((x, y - 0.75, z0 + 0.03), (x, y - 0.2, z1 - 0.35), 0.08, 0.08, "viga", 0.01)
        x += (x1 - x0 - 0.2) / max(round((x1 - x0) / 1.3), 1)
    for k in range(5):
        caixa(x0, x1, y - 0.055, y - 0.02 + sorte.uniform(-0.003, 0.003), z0 + k * 0.2 + 0.004, z0 + k * 0.2 + 0.196, "tabua_solta", 0.006, "x")
    n = max(round((x1 - x0) / 0.24), 2)
    for i in range(n + 1):
        px = x0 + 0.04 + (x1 - x0 - 0.08) * i / n
        grosso = 0.075 if i % 5 == 0 or i == n else 0.038
        caixa(px - grosso / 2, px + grosso / 2, y - 0.02, y + 0.84, z1 - 0.06 - grosso / 2, z1 - 0.06 + grosso / 2, "viga", 0.006, "y")
    for px in (x0 + 0.04, x1 - 0.04):
        for k in range(1, 4):
            caixa(px - 0.019, px + 0.019, y - 0.02, y + 0.84, z0 + k * 0.23, z0 + k * 0.23 + 0.038, "viga", 0.006, "y")
        caixa(px - 0.035, px + 0.035, y + 0.82, y + 0.88, z0, z1, "viga", 0.01, "z")
    caixa(x0 - 0.03, x1 + 0.03, y + 0.82, y + 0.885, z1 - 0.105, z1 - 0.02, "viga", 0.012, "x")


def predio(nome, x, largura, andares, cor, vaos, sem_janela=()):
    """Prédio de apartamentos: lojas no térreo, janelas pequenas em cima e beiral de telha.
    vaos: ("porta", x), ("aberta", x, largura) ou ("fechada", x, largura)."""
    g = Grupo(nome)
    x1, alto = x + largura, TERREO + ANDAR * (andares - 1)
    buracos = [(v[1] - 0.5, v[1] + 0.5, 0.0, 2.4) if v[0] == "porta" else (v[1] - v[2] / 2, v[1] + v[2] / 2, 0.0, 3.0) for v in vaos]
    parede("x", FACHADA - 0.225, x, x1, 0, TERREO, 0.45, "tijolo_velho", buracos)
    for v in vaos:
        {"porta": lambda: _porta(v[1]), "aberta": lambda: _loja_aberta(v[1], v[2]), "fechada": lambda: _loja_fechada(v[1], v[2])}[v[0]]()
    # Barra de baixo rebocada e pintada, entre os vãos.
    cursor = x
    for a, b, _, _ in sorted(buracos) + [(x1 + 0.22, 0, 0, 0)]:
        if a - 0.22 - cursor > 0.15:
            caixa(cursor, a - 0.22, 0, 1.15, FACHADA - 0.01, FACHADA + 0.016, "vermelho")
        cursor = b + 0.22
    g.usar("andares")
    n = int(largura / 2.1)
    janelas = []
    for andar in range(1, andares):
        y = TERREO + ANDAR * (andar - 1) + 0.9
        for i in range(n):
            janelas.append((x + (i + 0.5) * largura / n, y, andar, i))
    janelas = [j for j in janelas if not any(a < j[0] < b and j[2] == andar for a, b, andar in sem_janela)]
    furos = [(px - 0.38, px + 0.38, y, y + 1.15) for px, y, _, _ in janelas] + [(a, b, TERREO - 0.4, TERREO + 1.75) for a, b, andar in sem_janela if andar == 1 and b - a < 1.2]
    # Um andar por vez, para a parede ter menos recortes.
    for andar in range(1, andares):
        y0 = TERREO + ANDAR * (andar - 1)
        parede("x", FACHADA - 0.225, x, x1, y0, y0 + ANDAR, 0.45, cor, [f for f in furos if y0 - 0.5 < f[2] < y0 + ANDAR])
    for px, y, andar, i in janelas:
        _janela(px, y, 0 if (i + andar) % 3 else sorte.choice((1, 2, 2)), cor)
    # Cornijas de tijolo: uma no térreo e outra embaixo do beiral.
    for y in (TERREO - 0.2, alto - 0.55):
        for k, (h, fora) in enumerate(((0.06, 0.04), (0.06, 0.09), (0.07, 0.14))):
            y0 = y + k * 0.065
            if k == 1:
                m = round(largura / 0.24)
                for i in range(m):
                    caixa(x + (i + 0.15) * largura / m, x + (i + 0.68) * largura / m, y0, y0 + h, FACHADA - 0.02, FACHADA + fora, "arco_de_tijolo")
            else:
                caixa(x, x1, y0, y0 + h, FACHADA - 0.02, FACHADA + fora, "arco_de_tijolo", 0.008)
    if andares == 5:
        _balcao(x + 0.6, x1 - 0.6)
    # Lados, telhado e beiral.
    g.usar("lados")
    for s, para in ((x, -1), (x1, 1)):
        cantos = [(s, 0, -13), (s, 0, FACHADA - 0.02), (s, alto, FACHADA - 0.02), (s, alto, -13)]
        plano(cantos if para > 0 else cantos[::-1], "tijolo_velho" if cor == "tijolo_novo" else cor, [(c[2], c[1]) for c in (cantos if para > 0 else cantos[::-1])])
    beira, topo = FACHADA + 0.62, -9.0
    y_beira, y_topo = alto + 0.02, alto + 1.65
    telhado(x - 0.12, x1 + 0.12, beira, y_beira, topo, y_topo, 1)
    plano([(x - 0.1, y_topo, topo), (x1 + 0.1, y_topo, topo), (x1 + 0.1, alto, -13.2), (x - 0.1, alto, -13.2)], "telha")
    sobe = (y_topo - y_beira) / (beira - topo)
    k = x + 0.12
    while k < x1:
        viga((k, y_beira - 0.12, beira - 0.05), (k, y_beira - 0.12 + sobe * 1.4, beira - 1.45), 0.09, 0.12, "viga")
        k += 0.58
    plano([(x - 0.1, y_beira - 0.05, beira), (x - 0.1, y_beira - 0.05 + sobe * 1.5, beira - 1.5), (x1 + 0.1, y_beira - 0.05 + sobe * 1.5, beira - 1.5), (x1 + 0.1, y_beira - 0.05, beira)], "porta_velha")
    plano([(x, alto - 0.01, FACHADA - 0.46), (x1, alto - 0.01, FACHADA - 0.46), (x1, alto + 1.4, FACHADA - 0.46), (x, alto + 1.4, FACHADA - 0.46)], "breu")
    return g


def predio_1():
    return predio("predio_1", -16.0, 9.6, 5, "reboco_claro", [("fechada", -13.2, 3.0), ("porta", -9.6)])


def predio_2():
    return predio("predio_2", -6.2, 9.0, 4, "tijolo_novo", [("fechada", -3.6, 2.8), ("porta", 0.9)])


def predio_3():
    return predio("predio_3", 3.0, 7.6, 5, "reboco_ocre", [("porta", 4.2), ("aberta", 7.4, 3.0)])


def predio_4():
    return predio("predio_4", 10.8, 8.4, 4, "reboco_claro", [("porta", 12.3), ("aberta", 15.6, 4.2)])


def predio_5():
    # No primeiro andar, a porta que dá para a galeria.
    g = predio("predio_5", 19.4, 11.0, 5, "tijolo_novo", [("aberta", 23.6, 2.4), ("porta", 28.4)], [(18.0, 24.75, 9), (24.8, 25.8, 1), (18.0, 22.0, 9)])
    x, y, z = 25.3, GALERIA[4], FACHADA
    plano([(x - 0.5, y, z - 0.03), (x + 0.5, y, z - 0.03), (x + 0.5, y + 2.4, z - 0.03), (x - 0.5, y + 2.4, z - 0.03)], "breu")
    for s in (-1, 1):
        a, b = sorted((x + s * 0.45, x + s * 0.58))
        caixa(a, b, y, y + 2.2, z - 0.1, z + 0.04, "viga", 0.01, "y")
    caixa(x - 0.66, x + 0.66, y + 2.16, y + 2.32, z - 0.1, z + 0.06, "viga", 0.012, "x")
    return g


def predio_6():
    return predio("predio_6", 35.0, 9.4, 5, "reboco_rosado", [("porta", 38.4), ("fechada", 41.9, 3.0)])


def predio_7():
    return predio("predio_7", 44.6, 9.1, 4, "reboco_claro", [("fechada", 46.6, 2.4), ("porta", 49.3), ("aberta", 51.9, 2.7)])


def predio_8():
    return predio("predio_8", 53.9, 7.7, 5, "reboco_ocre", [("porta", 56.0), ("fechada", 59.0, 2.8)])


def predio_9():
    return predio("predio_9", 61.8, 10.2, 4, "tijolo_novo", [("fechada", 64.8, 3.0), ("porta", 68.6)])


# ---------------------------------------------------------------- ao longe

def ao_longe():
    """A colina com o palácio, e os telhados das casas entre a rua e ela."""
    g = Grupo("ao_longe")
    g.usar("colina")
    superficie(lambda u, v: (-60 + 190 * u, 13.0 * math.sin(math.pi * min(v * 1.25, 1) / 2) * (0.75 + 0.25 * math.sin(u * 9 + 1)) * math.sin(math.pi * min(max(u, 0.02), 0.98)) ** 0.4 - 0.5, -50 - 45 * v), 40, 14, "colina", 190, 45)
    g.usar("palacio")
    caixa(6, 76, 6.0, 13.0, -95, -77, "tijolo_velho")
    for i in range(17):
        x = 8 + i * 4.1
        caixa(x, x + 2.6, 7.2, 11.4, -77.05, -76.95, "breu")
        quartel._aduelas(x + 1.3, 11.2, 1.3, -76.94, 0.5, 13)
    caixa(5.6, 76.4, 13.0, 13.5, -95, -76.6, "travertino")
    caixa(18, 52, 13.5, 25.0, -92, -81, "reboco_claro")
    for i in range(10):
        torneado((19.2 + i * 3.5, 13.5, -78.2), [(0.75, 0), (0.75, 0.4), (0.6, 0.55), (0.52, 9.6), (0.75, 10.2), (0.8, 10.7)], "marmore", 14)
    caixa(17.4, 52.6, 24.2, 25.6, -92, -77.2, "marmore")
    telhado(17.2, 52.8, -76.8, 25.6, -84.5, 28.6, 1)
    g.usar("casas")
    x = -30.0
    while x < 95:
        l, h, z = sorte.uniform(7, 11), sorte.uniform(6.5, 12.5), sorte.uniform(-34, -24)
        cor = sorte.choice(("reboco_ocre", "reboco_claro", "reboco_rosado", "tijolo_novo"))
        caixa(x, x + l, 0, h, z - 8, z, cor)
        for i in range(int(l / 2)):
            for k in range(int(h / 2.9)):
                caixa(x + 0.7 + i * 2, x + 1.35 + i * 2, 1.4 + k * 2.9, 2.5 + k * 2.9, z, z + 0.03, "breu")
        meio = z - 4
        for a, b in ((z + 0.6, meio), (z - 8.6, meio)):
            cantos = [(x - 0.4, h - 0.1, a), (x + l + 0.4, h - 0.1, a), (x + l + 0.4, h + 1.7, b), (x - 0.4, h + 1.7, b)]
            plano(cantos if a > b else cantos[::-1], "telha")
        for s, para in ((x, -1), (x + l, 1)):
            cantos = [(s, h, z), (s, h, z - 8), (s, h + 1.6, meio)]
            plano(cantos if para > 0 else cantos[::-1], cor)
        x += l + sorte.uniform(-0.5, 2.5)
    return g


# ---------------------------------------------------------------- galeria, depósito, carroça e obra

def galeria():
    """Varanda de tábuas em cima do depósito, com parapeito, e a cobertura leve de madeira."""
    g = Grupo("galeria")
    x0, x1, z0, z1, y = GALERIA
    for i in range(round((x1 - x0) / 0.24)):
        a = x0 + i * 0.24
        caixa(a + 0.003, min(a + 0.237, x1), y - 0.06, y + sorte.uniform(-0.004, 0.003), z0, z1 + sorte.uniform(-0.03, 0.02), "tabua_solta", 0.007, "z")
    for z in (0.42, -1.1, -2.2, -3.6):
        viga((x0 - 0.12, y - 0.15, z), (x1 + 0.12, y - 0.15, z), 0.13, 0.17, "viga", 0.014)
    for i in range(6):
        x = x0 + 0.15 + i * (x1 - x0 - 0.3) / 5
        viga((x, y - 0.31, z0), (x, y - 0.31, z1 - 0.02), 0.12, 0.14, "viga", 0.012)
    for x in (x0 + 0.15, x1 - 0.15):
        for z in (0.45, -2.2):
            caixa(x - 0.085, x + 0.085, 0.1, y - 0.38, z - 0.085, z + 0.085, "viga", 0.016, "y")
            caixa(x - 0.17, x + 0.17, -0.03, 0.13, z - 0.17, z + 0.17, "travertino", 0.02)
            for s in (-1, 1):
                if x0 < x + s * 0.6 < x1:
                    viga((x, y - 1.15, z), (x + s * 0.62, y - 0.42, z), 0.08, 0.08, "viga", 0.01)
            viga((x, y - 1.15, z), (x, y - 0.42, z - 0.6), 0.08, 0.08, "viga", 0.01)
    # Parapeito nas pontas e travessa baixa atrás; a frente fica livre para a escada.
    for x in (x0 + 0.05, x1 - 0.05):
        for z in (-4.9, -3.4, -1.6, 0.42):
            caixa(x - 0.045, x + 0.045, y, y + 0.95, z - 0.045, z + 0.045, "viga", 0.01, "y")
        for h in (0.45, 0.92):
            viga((x, y + h, -4.95), (x, y + h, 0.5), 0.06, 0.07, "viga", 0.01)
    # Tanque da lavadeira.
    a, b, c, d, t = 22.1, 23.4, -2.6, -1.8, 0.09
    for px0, px1, pz0, pz1 in ((a, b, c, c + t), (a, b, d - t, d), (a, a + t, c + t, d - t), (b - t, b, c + t, d - t)):
        caixa(px0, px1, y, y + 0.56, pz0, pz1, "pedra_da_fonte", 0.018)
    caixa(a + 0.02, b - 0.02, y, y + 0.08, c + 0.02, d - 0.02, "pedra_da_fonte")
    g.usar("agua")
    plano([(a + t, y + 0.46, d - t), (b - t, y + 0.46, d - t), (b - t, y + 0.46, c + t), (a + t, y + 0.46, c + t)], "agua")
    g.usar("fixo")
    # Pano molhado na borda.
    superficie(lambda u, v: (22.5 + 0.5 * u, y + 0.575 - (0.32 * max(v - 0.4, 0) / 0.6) - 0.05 * max(0.25 - v, 0) * 4, d - 0.1 + 0.12 * min(v / 0.4, 1) + 0.012 * math.sin(u * 21) * v), 14, 12, "toldo", 0.5, 0.5)
    # Estrado onde os sacos são largados.
    for i in range(6):
        caixa(22.7 + i * 0.3, 22.99 + i * 0.3, 0.06, 0.1, -2.0, -0.9, "tabua_solta", 0.006, "z")
    for z in (-1.85, -1.45, -1.05):
        caixa(22.7, 24.5, 0.0, 0.06, z - 0.04, z + 0.04, "viga", 0.006, "x")
    return g


def escada_de_mao():
    """A mesma da galeria: 3,3 m até o piso, mais a sobra para segurar."""
    g = Grupo("escada_de_mao")
    for s in (-0.35, 0.35):
        tubo([(s, 0, -0.6), (s + 0.01, 1.4, -0.605), (s * 0.97, 2.9, -0.6), (s * 0.96, 4.1, -0.6)], 0.046, "poste", 9, 0.036)
    for i in range(9):
        y = 0.3 + i * 0.4
        tubo([(-0.4, y + 0.004, -0.6), (0, y, -0.602), (0.4, y - 0.004, -0.6)], 0.025, "poste", 7)
        for s in (-0.35, 0.35):
            torneado((s, y, -0.6), [(0.05, -0.035), (0.058, -0.02), (0.058, 0.02), (0.05, 0.035)], "corda", 10, None, 80)
    return g


def _roda(x, y, z, raio=0.55):
    """Roda de raios com aro de ferro."""
    def pos(r, t):
        return (x + r * math.cos(t), y + r * math.sin(t), z)
    volta = [math.tau * k / 28 for k in range(29)]
    m = girar("X", 90)
    torneado((x, y, z), [(raio - 0.075, -0.035), (raio - 0.012, -0.035), (raio - 0.012, 0.035), (raio - 0.075, 0.035), (raio - 0.075, -0.035)], "viga", 30, m, 60)
    torneado((x, y, z), [(raio - 0.012, -0.03), (raio, -0.028), (raio, 0.028), (raio - 0.012, 0.03)], "ferro", 30, m, 60)
    torneado((x, y, z), [(0, -0.11), (0.06, -0.11), (0.075, -0.07), (0.09, -0.04), (0.09, 0.04), (0.075, 0.07), (0.06, 0.11), (0, 0.11)], "poste", 16, m, 50)
    for r in (0.068, ):
        for h in (-0.085, 0.085):
            torneado((x, y, z), [(r, h - 0.01), (r + 0.012, h - 0.01), (r + 0.012, h + 0.01), (r, h + 0.01)], "ferro", 16, m, 60)
    for k in range(10):
        t = math.tau * k / 10 + 0.1
        viga(pos(0.07, t), pos(raio - 0.06, t), 0.042, 0.036, "poste", 0.008)


def carroca():
    """Carroça de duas rodas, com os varais no chão. Zero no meio, entre as rodas."""
    g = Grupo("carroca")
    z = -1.65
    for k in range(6):
        caixa(-0.95, 0.95, 0.66, 0.72 + sorte.uniform(-0.004, 0.002), z - 0.65 + k * 0.217 + 0.003, z - 0.65 + k * 0.217 + 0.214, "tabua_solta", 0.006, "x")
    for pz in (z - 0.62, z + 0.62):
        viga((-1.0, 0.6, pz), (1.0, 0.6, pz), 0.09, 0.1, "viga", 0.012)
    for x in (-0.8, 0.0, 0.8):
        viga((x, 0.6, z - 0.6), (x, 0.6, z + 0.6), 0.08, 0.08, "viga", 0.01)
    # Grade de trás.
    for y in (0.86, 1.04):
        viga((-0.95, y, z - 0.63), (0.95, y, z - 0.63), 0.035, 0.09, "tabua_solta", 0.008)
    for x in (-0.9, -0.3, 0.3, 0.9):
        caixa(x - 0.03, x + 0.03, 0.62, 1.14, z - 0.68, z - 0.645, "viga", 0.008, "y")
    viga((0, 0.55, z - 0.86), (0, 0.55, z + 0.86), 0.09, 0.09, "viga", 0.012)
    for pz in (z - 0.78, z + 0.78):
        _roda(0, 0.55, pz)
    for pz in (z - 0.4, z + 0.4):
        viga((0.85, 0.6, pz), (2.5, 0.06, pz), 0.075, 0.07, "poste", 0.014)
    viga((2.2, 0.17, z - 0.46), (2.2, 0.17, z + 0.46), 0.06, 0.06, "poste", 0.01)
    # Calço de pedra.
    caixa(-0.72, -0.5, 0, 0.12, z + 0.7, z + 0.88, "travertino", 0.03, giro=girar("Z", 12))
    return g


def obra():
    """Parede em conserto: o miolo de concreto romano com pedras, a casca de tijolo, o andaime e o monte de tijolos."""
    g = Grupo("obra")
    for i in range(9):
        a = 30.45 + i * 0.51
        alto = 2.7 - 0.13 * i + sorte.uniform(-0.12, 0.12) if i < 4 else 1.75 + sorte.uniform(-0.15, 0.1)
        caixa(a, a + 0.515, 0, alto, -5.72, -5.2, "tijolo_novo")
        caixa(a, a + 0.515, 0, alto - 0.18, -6.2, -5.7, "reboco_de_dentro", 0.03)
        for _ in range(5):
            r = sorte.uniform(0.05, 0.1)
            _pedra(a + sorte.uniform(0.05, 0.45), alto - 0.17, -5.95 + sorte.uniform(-0.2, 0.2), r)
        for k in range(2):
            caixa(a + 0.02 + k * 0.25, a + 0.25 + k * 0.25, alto, alto + 0.045, -5.7, -5.42, "arco_de_tijolo", 0.005, giro=girar("Z", sorte.uniform(-6, 6))) if sorte.random() < 0.7 else None
    for x in (32.2, 34.7):
        for z in (-4.95, -4.05):
            tubo([(x, 0, z), (x + 0.02, 2.0, z + 0.01), (x + 0.01, 4.3, z)], 0.055, "poste", 9, 0.042)
        for y in (1.86, 3.55):
            tubo([(x, y, -5.3), (x, y, -3.85)], 0.04, "poste", 8)
            for z in (-4.95, -4.05):
                torneado((x, y, z), [(0.055, -0.06), (0.066, -0.04), (0.066, 0.04), (0.055, 0.06)], "corda", 10, None, 80)
    for z in (-4.98, -4.02):
        tubo([(31.9, 1.8, z), (35.0, 1.8, z)], 0.04, "poste", 8)
    viga((32.25, 0.2, -4.0), (34.7, 1.7, -4.0), 0.05, 0.05, "poste")
    for k in range(4):
        caixa(31.95, 34.95, 1.9, 1.935, -4.93 + k * 0.23, -4.71 + k * 0.23, "tabua_solta", 0.006, "x")
    # Tijolos empilhados, e alguns soltos.
    for fila in range(5):
        for i in range(4 if fila < 4 else 2):
            for z in (-2.76, -2.44):
                caixa(34.32 + 0.24 * i, 34.55 + 0.24 * i, fila * 0.062, fila * 0.062 + 0.058, z - 0.15, z + 0.15, "arco_de_tijolo", 0.005, giro=girar("Z", sorte.uniform(-4, 4)))
    for x, z, a in ((34.0, -2.35, 30), (35.5, -2.3, 75), (35.42, -2.72, 10)):
        caixa(x - 0.115, x + 0.115, 0, 0.055, z - 0.15, z + 0.15, "arco_de_tijolo", 0.006, giro=girar("Z", a))
    # Masseira com argamassa e a enxada.
    for a, b, c, d in ((31.95, 32.85, -2.75, -2.71), (31.95, 32.85, -2.14, -2.1), (31.95, 31.99, -2.71, -2.14), (32.81, 32.85, -2.71, -2.14)):
        caixa(a, b, 0.02, 0.24, c, d, "tabua_solta", 0.008)
    superficie(lambda u, v: (31.98 + 0.84 * u, 0.13 + 0.05 * math.sin(u * 5 + 1) * math.sin(v * 4) + 0.012 * math.sin(u * 23 + v * 9), -2.72 + 0.59 * (1 - v)), 16, 12, "reboco_claro", 0.8, 0.6)
    tubo([(32.6, 0.15, -2.4), (33.05, 1.35, -3.6)], 0.018, "poste", 8)
    # Areia com pedriscos.
    superficie(lambda u, v: (31.1 + 0.62 * v * math.cos(u * math.tau), 0.34 * (1 - v) ** 1.3 + 0.012 * math.sin(u * 40 + v * 9) * v, -4.35 - 0.5 * v * math.sin(u * math.tau)), 28, 9, "entre_pedras", 2, 0.7)
    return g


def _pedra(x, y, z, r, material="travertino"):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * 1.2, v.co.y, v.co.z * 0.75)) * sorte.uniform(0.82, 1.15)
    for f in bm.faces:
        f.smooth = True
    base._grupo.juntar(bm, material, matriz=Matrix.Translation(ponto(x, y, z)) @ girar("Z", sorte.uniform(0, 360)))


# ---------------------------------------------------------------- lojas

def _toldo(nome, largura):
    """Toldo de pano sobre dois paus, preso na parede. Zero no meio do vão, na linha da parede."""
    g = Grupo(nome)
    l, sai = largura / 2 + 0.35, 2.15
    for s in (-1, 1):
        tubo([(s * (l - 0.08), 0, sai - 0.1), (s * (l - 0.075), 1.4, sai - 0.09), (s * (l - 0.08), 2.86, sai - 0.1)], 0.036, "poste", 9, 0.03)
        torneado((s * (l - 0.08), 2.78, sai - 0.1), [(0.034, -0.05), (0.048, -0.03), (0.048, 0.03), (0.034, 0.05)], "corda", 10, None, 80)
        # Corda esticada até a rua não: vai de volta à parede, para não atrapalhar quem passa.
        tubo([(s * (l - 0.08), 2.82, sai - 0.1), (s * (l + 0.05), 3.35, 0.02)], 0.008, "corda", 5)
    tubo([(-l, 2.82, sai - 0.1), (0, 2.79, sai - 0.1), (l, 2.82, sai - 0.1)], 0.03, "poste", 8)
    caixa(-l, l, 3.24, 3.31, 0, 0.05, "viga", 0.008, "x")
    g.usar("pano")

    def forma(u, v):
        x = (u - 0.5) * 2 * l
        barriga = 0.17 * math.sin(math.pi * v) * (0.55 + 0.45 * abs(math.sin(u * math.pi * 3)))
        ondas = 0.018 * math.sin(u * 38) * v + 0.01 * math.sin(u * 17 + v * 6)
        if v < 0.88:
            t = v / 0.88
            return (x, 3.29 - 0.43 * t - barriga + ondas, 0.03 + (sai - 0.1) * t)
        t = (v - 0.88) / 0.12
        return (x, 2.86 - 0.26 * t - barriga * (1 - t) + ondas * 0.6, sai - 0.05 + 0.03 * math.sin(u * 38) * t + 0.02 * t)
    superficie(forma, 60, 26, "toldo", 2 * l, 2.6)
    return g


def toldo_da_verdura():
    return _toldo("toldo_da_verdura", 3.0)


def toldo_da_padaria():
    return _toldo("toldo_da_padaria", 4.2)


def toldo_do_oleiro():
    return _toldo("toldo_do_oleiro", 2.7)


def bancada():
    """Mesa de tábuas sobre cavaletes, com a borda da frente baixa. 3,1 m por 0,75 m, 0,88 m de altura. Zero no meio, no chão."""
    g = Grupo("bancada")
    for k in range(4):
        caixa(-1.55, 1.55 + sorte.uniform(-0.03, 0.03), 0.845, 0.88 + sorte.uniform(-0.003, 0.002), -0.375 + k * 0.188 + 0.002, -0.375 + k * 0.188 + 0.186, "tabua_solta", 0.007, "x")
    for x in (-1.2, 0.0, 1.2):
        for s in (-1, 1):
            viga((x, 0, s * 0.33), (x, 0.8, s * 0.2), 0.065, 0.06, "viga", 0.01)
        viga((x, 0.8, -0.34), (x, 0.8, 0.34), 0.07, 0.08, "viga", 0.01)
        viga((x, 0.3, -0.28), (x, 0.3, 0.28), 0.05, 0.04, "viga")
    viga((-1.25, 0.32, 0.0), (1.25, 0.32, 0.0), 0.05, 0.05, "viga")
    return g


def caixote():
    """Caixa rasa de tábuas, inclinada para o freguês. Zero no meio do fundo."""
    g = Grupo("caixote")
    l, f, h, t = 0.32, 0.27, 0.15, 0.016
    for k in range(4):
        caixa(-l, l, 0, t, -f + k * f / 2 + 0.003, -f + (k + 1) * f / 2 - 0.003, "tabua_solta", 0.003, "x")
    for z in (-f, f - t):
        for y in (0.004, 0.08):
            caixa(-l, l, y, y + 0.066, z, z + t, "tabua_solta", 0.004, "x")
    for x in (-l, l - t):
        caixa(x, x + t, 0.004, h, -f + t, f - t, "tabua_solta", 0.004, "z")
    for x in (-l + t, l - 2.6 * t):
        for z in (-f + t, f - 2.6 * t):
            caixa(x, x + t * 1.6, 0, h + 0.015, z, z + t * 1.6, "viga", 0.003, "y")
    return g


def repolho():
    """Couve fechada, em folhas curvas."""
    g = Grupo("repolho")
    torneado((0, 0.065, 0), [(0, -0.06), (0.045, -0.05), (0.07, -0.01), (0.066, 0.03), (0.035, 0.062), (0, 0.068)], "folha_de_couve", 14, None, 180)
    for k in range(9):
        a = k * 2.4 + sorte.uniform(-0.2, 0.2)
        abre = 0.35 + 0.075 * k
        raio = 0.072 + 0.0035 * k

        def folha(u, v, a=a, abre=abre, raio=raio):
            t = (u - 0.5) * 1.75 * math.sin(math.pi * min(v * 0.8 + 0.2, 1)) ** 0.5
            sobe = -1.2 + 2.0 * v
            r = raio * (1 + abre * v * v * 0.65) + 0.004 * math.sin(u * 22) * v
            c = math.cos(sobe * 0.9)
            return (math.sin(a + t) * r * c, 0.065 + math.sin(sobe * 0.9) * raio * (1.05 - abre * 0.35 * v), math.cos(a + t) * r * c)
        superficie(folha, 8, 6, "folha_de_couve", 0.2, 0.2)
    return g


def alho_poro():
    """Maço de alho-poró amarrado, deitado ao longo de x."""
    g = Grupo("alho_poro")
    for k in range(6):
        y, z = 0.022 + 0.032 * (k // 3), (k % 3 - 1) * 0.036 + 0.018 * (k // 3)
        tubo([(-0.2, y, z), (-0.05, y, z), (0.06, y + 0.004, z)], 0.0145, "talo_branco", 8)
        for f in range(4):
            s = (f - 1.5) * 0.035
            superficie(lambda u, v, y=y, z=z, s=s: (0.05 + 0.24 * v, y + 0.01 + (f - 1.5) * 0.004 + 0.03 * v * (1 - v) - 0.012 * v, z + s * v + (u - 0.5) * 0.026 * (1 - v * 0.75)), 2, 6, "folha_de_couve", 0.05, 0.25)
    torneado((-0.02, 0.036, 0.004), [(0.058, -0.008), (0.063, 0), (0.058, 0.008)], "corda", 14, girar("Y", 90) @ Matrix.Diagonal((0.7, 1, 1, 1)))
    return g


def balcao_da_padaria():
    """Balcão de alvenaria com tampo de mármore em pedaços, como os das lojas de Óstia e Pompeia."""
    g = Grupo("balcao_da_padaria")
    caixa(-1.65, 1.65, 0, 0.95, -0.4, 0.4, "tijolo_novo")
    caixa(-1.66, 1.66, 0.0, 0.93, 0.4, 0.415, "vermelho")
    for a, b in ((-1.665, -1.65), (1.65, 1.665)):
        caixa(a, b, 0.0, 0.93, -0.4, 0.41, "vermelho")
    for a, b in ((-1.5, -0.58), (-0.46, 0.46), (0.58, 1.5)):
        for x0, x1, y0, y1 in ((a, b, 0.2, 0.225), (a, b, 0.755, 0.78), (a, a + 0.025, 0.2, 0.78), (b - 0.025, b, 0.2, 0.78)):
            caixa(x0, x1, y0, y1, 0.41, 0.42, "tinta_clara")
    x = -1.75
    while x < 1.74:
        l = min(sorte.uniform(0.35, 0.8), 1.75 - x)
        if 1.75 - x - l < 0.2:
            l = 1.75 - x
        caixa(x + 0.002, x + l - 0.002, 0.95, 1.03 + sorte.uniform(-0.002, 0.0), -0.45, 0.45, sorte.choice(("marmore_gasto", "marmore", "travertino")), 0.012)
        x += l
    return g


def pao():
    """Pão romano: redondo, com a cinta no meio e oito gomos. Zero no meio de baixo."""
    g = Grupo("pao")
    _massa(0.115, 0.095, "crosta")
    return g


def _massa(raio, alto, material, de=0.0, ate=math.tau, fechar=False):
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    perfil = [(0.0, 0.0), (0.72, 0.0), (0.93, 0.06), (1.0, 0.24), (0.985, 0.38), (0.93, 0.46), (0.965, 0.56), (0.9, 0.74), (0.72, 0.89), (0.45, 0.97), (0.0, 1.0)]
    lados = 48
    voltas = [de + (ate - de) * k / lados for k in range(lados + 1)]
    grade = []
    for r, h in perfil:
        linha = []
        for t in voltas:
            corte = abs(math.sin(t * 4)) ** 0.45
            baixo = (1 - corte) * max(h - 0.45, 0) * 1.1 * min(r * 2.4 + 0.25, 1)
            rr = raio * r * (1 - 0.05 * (1 - corte)) * (1 + 0.012 * math.sin(t * 3 + 1))
            linha.append(bm.verts.new((rr * math.cos(t), rr * math.sin(t), alto * (h - baixo * 0.42))))
        grade.append(linha)
    for a, b in zip(range(len(perfil)), range(1, len(perfil))):
        for k in range(lados):
            face = bm.faces.new([grade[a][k], grade[a][k + 1], grade[b][k + 1], grade[b][k]])
            face.smooth = True
            for canto in face.loops:
                co = canto.vert.co
                canto[camada].uv = (co.x / 0.3 + 0.5, co.y / 0.3 + co.z / 0.3)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    base._grupo.juntar(bm, material, uv_pronto=True)
    if fechar:
        # O miolo, no plano do corte.
        borda = [(raio * r, alto * h) for r, h in perfil]
        cantos = [(x, y, 0.0) for x, y in borda] + [(-x, y, 0.0) for x, y in borda[::-1][1:-1]]
        plano(cantos, "miolo_do_pao")


def meio_pao():
    """Metade de um pão partido, com o miolo virado para +z."""
    g = Grupo("meio_pao")
    _massa(0.115, 0.095, "crosta", 0.0, math.pi, True)
    return g


def forno():
    """Forno em cúpula, com a boca em arco. A brasa fica acesa lá dentro. Zero no meio da frente, no chão."""
    g = Grupo("forno")
    caixa(-0.95, 0.95, 0, 0.92, -1.35, 0, "tijolo_velho", 0.012)
    caixa(-1.0, 1.0, 0.92, 0.99, -1.38, 0.05, "travertino", 0.014)
    # Nicho da lenha.
    quartel._aduelas(0, 0.34, 0.33, 0.0, 0.15, 11, 0.02)
    curva = [(0.33 * math.cos(math.pi * k / 12), 0.34 + 0.33 * math.sin(math.pi * k / 12)) for k in range(13)]
    plano([(0.33, 0, 0.012)] + [(x, y, 0.012) for x, y in curva] + [(-0.33, 0, 0.012)], "breu")
    for k in range(5):
        torneado((-0.2 + 0.1 * k, 0.05, 0.02), [(0, -0.12), (0.045, -0.12), (0.045, 0.12), (0, 0.12)], "poste", 9, girar("X", 90))
    torneado((0, 0.97, -0.66), [(0.88, 0), (0.88, 0.2), (0.82, 0.45), (0.68, 0.68), (0.46, 0.85), (0.2, 0.95), (0, 0.98)], "reboco_de_dentro", 30, Matrix.Diagonal((1, 0.75, 1, 1)), 180)
    # Boca.
    caixa(-0.46, 0.46, 0.99, 1.72, -0.35, -0.02, "tijolo_novo", 0.01)
    quartel._aduelas(0, 1.26, 0.27, -0.02, 0.17, 11, 0.03)
    curva = [(0.27 * math.cos(math.pi * k / 12), 1.26 + 0.27 * math.sin(math.pi * k / 12)) for k in range(13)]
    plano([(0.27, 0.99, 0.0)] + [(x, y, 0.0) for x, y in curva] + [(-0.27, 0.99, 0.0)], "breu")
    g.usar("brasa")
    for _ in range(34):
        s = sorte.uniform(0.018, 0.04)
        x = sorte.uniform(-0.2, 0.2)
        caixa(x - s, x + s, 0.99, 0.99 + s * 1.4, 0.003, 0.02 + s, "brasa", 0.006, giro=girar("Z", sorte.uniform(0, 90)))
    g.usar("fixo")
    # Pá de tirar pão, encostada.
    tubo([(1.08, 0.02, 0.18), (1.16, 1.75, -0.02)], 0.017, "poste", 8)
    caixa(1.03, 1.29, 1.72, 2.08, -0.05, -0.03, "tabua_solta", 0.008, "y")
    return g


def moinho():
    """Moinho de pedra em ampulheta, com a trave de empurrar."""
    g = Grupo("moinho")
    torneado((0, 0, 0), [(0.62, 0), (0.64, 0.05), (0.62, 0.32), (0.56, 0.36), (0.5, 0.3), (0, 0.28)], "tijolo_velho", 26, None, 40)
    torneado((0, 0, 0), [(0.42, 0.3), (0.4, 0.36), (0.24, 0.72), (0.16, 0.9)], "pedra_do_moinho", 26, None, 60)
    torneado((0, 0, 0), [(0.4, 0.42), (0.435, 0.44), (0.4, 0.56), (0.25, 0.82), (0.215, 0.92), (0.25, 1.03), (0.36, 1.28), (0.395, 1.36), (0.36, 1.375), (0.3, 1.33), (0.14, 1.02), (0, 1.0)], "pedra_do_moinho", 28, None, 45)
    for s in (-1, 1):
        caixa(min(s * 0.2, s * 0.34), max(s * 0.2, s * 0.34), 0.84, 1.0, -0.07, 0.07, "pedra_do_moinho", 0.015)
    viga((-0.95, 0.92, 0), (-0.26, 0.92, 0), 0.075, 0.075, "poste", 0.012)
    viga((0.26, 0.92, 0), (0.95, 0.92, 0), 0.075, 0.075, "poste", 0.012)
    for s in (-1, 1):
        viga((s * 0.36, 0.92, 0), (s * 0.3, 1.5, 0), 0.055, 0.055, "viga")
    viga((-0.36, 1.5, 0), (0.36, 1.5, 0), 0.06, 0.06, "viga")
    torneado((0, 0, 0), [(0.13, 1.28), (0.31, 1.31), (0.2, 1.36), (0, 1.41)], "trigo", 20, None, 180)
    torneado((0, 0, 0), [(0.41, 0.345), (0.55, 0.345), (0.5, 0.4), (0.42, 0.43)], "miolo_do_pao", 24, None, 180)
    return g


def prateleira():
    """Prateleiras de parede, três tábuas. 1,5 m de largura; zero no meio, na parede, no chão."""
    g = Grupo("prateleira")
    for y in (1.05, 1.5, 1.95):
        caixa(-0.75, 0.75, y - 0.035, y, 0, 0.34, "tabua_solta", 0.006, "x")
        for x in (-0.55, 0.55):
            viga((x, y - 0.05, 0.28), (x, y - 0.3, 0.02), 0.04, 0.04, "viga")
            caixa(x - 0.022, x + 0.022, y - 0.32, y - 0.035, 0, 0.035, "viga", 0.004, "y")
    return g


# ---------------------------------------------------------------- fonte, banco e altar

def _do_povo(nome, objeto, poses=None, formas=None):
    """Traz uma pessoa pronta, com pose e expressão, como malha parada em coordenadas do Blender."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(POVO, nome + ".glb"))
    novos = [o for o in bpy.data.objects if o not in antes]
    ossos = next(o for o in novos if o.type == "ARMATURE")
    for osso, (eixo, graus) in (poses or {}).items():
        pb = ossos.pose.bones[osso]
        repouso = pb.bone.matrix_local.to_3x3()
        giro = Matrix.Rotation(math.radians(graus), 3, eixo)
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (repouso.inverted() @ giro @ repouso).to_quaternion()
    for o in novos:
        if o.type == "MESH" and o.data.shape_keys:
            for forma, valor in (formas or {}).items():
                if forma in o.data.shape_keys.key_blocks:
                    o.data.shape_keys.key_blocks[forma].value = valor
    bpy.context.view_layer.update()
    grafo = bpy.context.evaluated_depsgraph_get()
    junto = bmesh.new()
    for o in novos:
        if o.type == "MESH" and o.name.split(".")[0] in objeto:
            pronto = o.evaluated_get(grafo)
            malha = pronto.to_mesh()
            pedaco = bmesh.new()
            pedaco.from_mesh(malha)
            bmesh.ops.transform(pedaco, matrix=o.matrix_world, verts=pedaco.verts)
            tmp = bpy.data.meshes.new("tmp")
            pedaco.to_mesh(tmp)
            junto.from_mesh(tmp)
            pedaco.free()
            bpy.data.meshes.remove(tmp)
            pronto.to_mesh_clear()
    for o in novos:
        bpy.data.objects.remove(o)
    for camada in list(junto.loops.layers.uv):
        junto.loops.layers.uv.remove(camada)
    return junto


def _enxugar(bm, triangulos):
    """Diminui a malha pelo modificador do Blender."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    malha = bpy.data.meshes.new("enxugar")
    bm.to_mesh(malha)
    bm.free()
    o = bpy.data.objects.new("enxugar", malha)
    bpy.context.scene.collection.objects.link(o)
    total = sum(len(p.vertices) - 2 for p in malha.polygons)
    m = o.modifiers.new("menos", "DECIMATE")
    m.ratio = min(1.0, triangulos / total)
    novo = bmesh.new()
    novo.from_mesh(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data)
    bpy.data.objects.remove(o)
    vistas, repetidas = set(), []
    for f in novo.faces:
        f.smooth = True
        f.material_index = 0
        quem = frozenset(v.index for v in f.verts)
        if quem in vistas:
            repetidas.append(f)
        vistas.add(quem)
    bmesh.ops.delete(novo, geom=repetidas, context="FACES_ONLY")
    return novo


def fonte():
    """Tanque de lajes presas com grampos de ferro e o bloco de pé com a cara de um deus-rio e a bica. Zero no meio, no chão."""
    g = Grupo("fonte")
    m = "pedra_da_fonte"
    for a, b, c, d in ((-0.95, -0.81, -0.7, 0.7), (0.81, 0.95, -0.7, 0.7)):
        caixa(a, b, 0, 0.82, c, d, m, 0.03)
    for c, d in ((-0.7, -0.57), (0.57, 0.7)):
        caixa(-0.808, 0.808, 0, 0.805, c, d, m, 0.03)
    # A borda da frente, gasta pelas mãos e pelos jarros.
    caixa(-0.85, 0.85, 0.0, 0.1, -0.6, 0.6, m)
    for s in (-1, 1):
        for z in (-0.62, 0.62):
            caixa(min(s * 0.72, s * 0.9), max(s * 0.72, s * 0.9), 0.812, 0.826, z - 0.02, z + 0.02, "ferro", 0.004)
    for x0, x1, z0, z1 in ((-1.12, 1.12, 0.7, 0.92), (-1.12, -0.95, -0.7, 0.7), (0.95, 1.12, -0.7, 0.7)):
        caixa(x0, x1, -0.03, 0.03, z0, z1, "travertino", 0.012)
    # Bloco da bica.
    caixa(-0.31, 0.31, 0, 1.5, -1.07, -0.66, m, 0.035)
    caixa(-0.35, 0.35, 1.44, 1.58, -1.1, -0.62, m, 0.03)
    torneado((0, 1.21, -0.66), [(0.225, 0), (0.225, 0.02), (0.205, 0.035), (0.19, 0.02), (0, 0.018)], m, 32, girar("X", 90) @ Matrix.Diagonal((1, 1, 1, 1)), 40)
    cara = _enxugar(_do_povo("velho", ("Rosto", "Barba"), None, {"fala": 1.0, "bravo": 0.6}), 5200)
    # Só a máscara da frente: o Rosto olha para +y no Blender.
    olho = 0.91
    bmesh.ops.delete(cara, geom=[v for v in cara.verts if v.co.z < olho - 0.085 or v.co.y < 0.005], context="VERTS")
    base._grupo.juntar(cara, m, matriz=Matrix.Translation(ponto(0, 1.225, -0.655)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Diagonal((2.35, 1.5, 2.35, 1)) @ Matrix.Translation((0, -0.02, -olho + 0.012)))
    tubo([(0, 1.13, -0.56), (0, 1.128, -0.5), (0, 1.115, -0.46)], 0.02, "bronze", 12)
    return g


def banco_de_pedra():
    g = Grupo("banco_de_pedra")
    caixa(-0.77, 0.77, 0.4, 0.5, -0.24, 0.24, "travertino", 0.025)
    for x in (-0.52, 0.52):
        caixa(x - 0.1, x + 0.1, 0, 0.42, -0.18, 0.18, "travertino", 0.03)
        caixa(x - 0.13, x + 0.13, 0, 0.07, -0.21, 0.21, "travertino", 0.018)
    return g


def altar_de_rua():
    """Cipo de mármore com base e tampo moldurados, a bacia do fogo e o lugar da imagem. O fogo fica em (0.06, 1.0, 0.02)."""
    g = Grupo("altar_de_rua")
    for f, y0, y1 in ((0.105, 0, 0.09), (0.085, 0.09, 0.13), (0.05, 0.13, 0.165), (0.02, 0.165, 0.19), (0.0, 0.19, 0.74), (0.02, 0.74, 0.765), (0.05, 0.765, 0.8), (0.085, 0.8, 0.865), (0.07, 0.865, 0.9)):
        caixa(-0.16 - f, 0.16 + f, y0, y1, -0.12 - f, 0.12 + f, "marmore", 0.009)
    for a, b, y0, y1 in ((-0.13, 0.13, 0.68, 0.7), (-0.13, 0.13, 0.24, 0.26), (-0.13, -0.11, 0.26, 0.68), (0.11, 0.13, 0.26, 0.68)):
        caixa(a, b, y0, y1, 0.115, 0.13, "marmore", 0.004)
    # Coroa de folhas esculpida.
    for k in range(16):
        t = math.tau * k / 16
        for r, inclina in ((0.062, 28), (0.078, -28)):
            torneado((r * math.sin(t), 0.47 + r * math.cos(t), 0.122), [(0, -0.021), (0.0085, -0.006), (0.0085, 0.004), (0, 0.022)], "marmore", 6, girar("Y", math.degrees(t) + 90 + inclina), 180)
    # Fuligem e pingos de cera não: só a bacia, com cinza e brasa.
    torneado((0.06, 0.9, 0.02), [(0.045, 0), (0.05, 0.008), (0.03, 0.02), (0.075, 0.045), (0.1, 0.075), (0.104, 0.08), (0.097, 0.08), (0.07, 0.056), (0, 0.05)], "bronze", 24)
    for i in range(20):
        t, r = sorte.uniform(0, math.tau), 0.068 * math.sqrt(sorte.random())
        s = sorte.uniform(0.007, 0.014)
        x, z = 0.06 + r * math.cos(t), 0.02 + r * math.sin(t)
        caixa(x - s, x + s, 0.952, 0.952 + s * 1.6, z - s, z + s, "brasa" if i % 3 == 0 else "cinza", 0.003, giro=girar("Z", sorte.uniform(0, 90)))
    return g


def estatueta():
    """Imagem de bronze de um deus barbudo, de braço erguido, com 30 cm. Zero nos pés."""
    g = Grupo("estatueta")
    torneado((0, 0, 0), [(0.052, 0), (0.054, 0.006), (0.046, 0.014), (0.05, 0.026), (0.044, 0.03), (0, 0.03)], "bronze", 20)
    corpo = _do_povo("velho", ("Rosto", "Barba", "Corpo", "Manto"), {"BracoD": ("X", 150), "CotoveloD": ("X", 25), "BracoE": ("X", 25), "CotoveloE": ("X", 55), "CoxaE": ("X", 7), "Cabeca": ("X", 4)})
    corpo = _enxugar(corpo, 7000)
    escala = 0.27
    base._grupo.juntar(corpo, "bronze", matriz=Matrix.Translation(ponto(0, 0.03, 0)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(escala, 4))
    return g


# ---------------------------------------------------------------- objetos de mão e de barro

def _alca(g, pontos, raio, material="barro"):
    tubo(pontos, raio, material, 8)


def jarro():
    """Jarro de água de duas alças. Zero no fundo, 33 cm de altura."""
    g = Grupo("jarro")
    torneado((0, 0, 0), [(0, 0.004), (0.055, 0), (0.062, 0.012), (0.068, 0.03), (0.105, 0.085), (0.13, 0.15), (0.127, 0.2), (0.095, 0.25), (0.06, 0.275), (0.052, 0.29), (0.056, 0.315), (0.074, 0.333), (0.076, 0.341), (0.068, 0.341), (0.048, 0.31), (0.044, 0.28), (0.09, 0.235), (0, 0.2)], "barro", 32, None, 55)
    for y in (0.2, 0.215):
        torneado((0, y, 0), [(0.1235 if y < 0.21 else 0.117, 0), (0.127 if y < 0.21 else 0.12, 0.003), (0.1235 if y < 0.21 else 0.115, 0.006)], "tinta_clara", 32)
    for s in (-1, 1):
        _alca(g, [(s * 0.055, 0.315, 0), (s * 0.1, 0.32, 0), (s * 0.128, 0.29, 0), (s * 0.128, 0.24, 0), (s * 0.108, 0.215, 0)], 0.0095)
    g.usar("Agua")
    torneado((0, 0.322, 0), [(0.056, 0), (0, 0.0005)], "agua", 20)
    return g


def saco():
    """Saco de trigo deitado ao longo de z, com a boca amarrada. Zero no meio de baixo."""
    g = Grupo("saco")

    def corpo(u, v):
        t = u * math.tau
        z = -0.27 + 0.56 * v
        cheio = math.sin(math.pi * min(max((v + 0.06) / 1.02, 0), 1)) ** 0.42
        aperta = 1 - 0.8 * math.exp(-((v - 0.955) / 0.05) ** 2)
        r = cheio * aperta
        dobra = 1 + 0.05 * math.sin(t * 5 + v * 7) * abs(v - 0.45) * 2 + 0.03 * math.sin(t * 9 - v * 11)
        x = 0.155 * r * dobra * math.copysign(abs(math.cos(t)) ** 0.8, math.cos(t))
        y = 0.115 + 0.115 * r * dobra * math.copysign(abs(math.sin(t)) ** 0.85, math.sin(t)) - 0.012 * math.sin(math.pi * v)
        return (x, max(y, 0.004 + 0.004 * math.sin(t * 3)), z)
    superficie(corpo, 36, 30, "saco", 0.9, 0.56)
    for t in range(5):
        a = math.tau * t / 5
        superficie(lambda u, v, a=a: (0.03 * (0.4 + v) * math.cos(a + (u - 0.5) * 1.5) * 1.3, 0.115 + 0.03 * (0.4 + v) * math.sin(a + (u - 0.5) * 1.5) * 1.3, 0.275 + 0.055 * v), 5, 4, "saco", 0.08, 0.06)
    torneado((0, 0.113, 0.272), [(0.026, -0.008), (0.035, 0), (0.026, 0.008)], "corda", 14, girar("X", 90))
    return g


def bastao():
    """Bastão de quem fiscaliza. Zero onde a mão segura."""
    g = Grupo("bastao")
    torneado((0, 0, 0), [(0, -0.84), (0.014, -0.84), (0.016, -0.8), (0.0155, 0), (0.0145, 0.68)], "poste", 12, None, 60)
    torneado((0, 0, 0), [(0.018, 0.66), (0.022, 0.67), (0.017, 0.7), (0.03, 0.725), (0.034, 0.75), (0.026, 0.775), (0.012, 0.785), (0, 0.79)], "bronze", 16, None, 50)
    torneado((0, 0, 0), [(0, -0.86), (0.017, -0.855), (0.02, -0.8), (0.0165, -0.78)], "bronze", 14, None, 60)
    return g


def bengala():
    """Vara torta de velho. Zero onde a mão segura."""
    g = Grupo("bengala")
    tubo([(0.0, 0.14, -0.012), (0.004, 0.1, 0.0), (0, 0, 0), (0.006, -0.25, 0.006), (-0.004, -0.55, -0.004), (0.002, -0.82, 0)], 0.0165, "poste", 10, 0.011)
    torneado((0, 0.14, -0.012), [(0.014, -0.01), (0.022, 0.0), (0.023, 0.012), (0.014, 0.026), (0, 0.03)], "poste", 12, None, 180)
    return g


def tabua_de_cera():
    """Tábuas de escrever, abertas: moldura de madeira e a cera escura com linhas riscadas."""
    g = Grupo("tabua_de_cera")
    for a, b, c, d in ((-0.1, 0.1, -0.13, -0.112), (-0.1, 0.1, 0.112, 0.13), (-0.1, -0.082, -0.112, 0.112), (0.082, 0.1, -0.112, 0.112)):
        caixa(a, b, -0.01, 0.01, c, d, "tabua_solta", 0.003)
    caixa(-0.085, 0.085, -0.01, 0.004, -0.115, 0.115, "cera")
    for i in range(7):
        z = -0.09 + i * 0.028
        x = -0.07
        while x < 0.065:
            l = sorte.uniform(0.008, 0.03)
            caixa(x, min(x + l, 0.07), 0.004, 0.0046, z - 0.0018, z + 0.0018, "tinta_clara")
            x += l + 0.009
    return g


def vaso_a():
    g = Grupo("vaso_a")
    torneado((0, 0, 0), [(0, 0), (0.06, 0), (0.07, 0.01), (0.115, 0.08), (0.13, 0.16), (0.105, 0.235), (0.062, 0.27), (0.06, 0.29), (0.085, 0.31), (0.08, 0.316), (0.05, 0.29), (0.05, 0.2)], "barro", 28, None, 55)
    return g


def vaso_b():
    """Panela de barro com tampa."""
    g = Grupo("vaso_b")
    torneado((0, 0, 0), [(0, 0), (0.05, 0.002), (0.1, 0.03), (0.122, 0.08), (0.11, 0.13), (0.1, 0.145), (0.12, 0.155), (0.118, 0.163), (0.08, 0.18), (0.03, 0.195), (0.014, 0.2), (0.024, 0.215), (0.02, 0.228), (0, 0.23)], "barro", 28, None, 55)
    return g


def vaso_c():
    """Garrafa de gargalo fino, com uma alça."""
    g = Grupo("vaso_c")
    torneado((0, 0, 0), [(0, 0), (0.045, 0), (0.05, 0.012), (0.082, 0.06), (0.09, 0.11), (0.07, 0.165), (0.03, 0.205), (0.022, 0.25), (0.022, 0.29), (0.036, 0.305), (0.034, 0.312), (0.015, 0.3)], "barro", 26, None, 55)
    tubo([(0.022, 0.285, 0), (0.055, 0.29, 0), (0.07, 0.25, 0), (0.066, 0.17, 0)], 0.007, "barro", 7)
    return g


def tigelas():
    """Pilha de tigelas vermelhas."""
    g = Grupo("tigelas")
    for k in range(6):
        torneado((sorte.uniform(-0.004, 0.004), k * 0.022, sorte.uniform(-0.004, 0.004)), [(0, 0.004), (0.035, 0), (0.037, 0.008), (0.075, 0.03), (0.088, 0.058), (0.084, 0.059), (0.07, 0.035), (0, 0.014)], "telha", 26, girar("Z", sorte.uniform(0, 90)), 50)
    return g


def roda_do_oleiro():
    """Roda de oleiro, com um vaso por terminar."""
    g = Grupo("roda_do_oleiro")
    torneado((0, 0, 0), [(0, 0), (0.42, 0), (0.42, 0.07), (0.06, 0.085), (0.05, 0.5), (0.2, 0.52), (0.21, 0.56), (0, 0.565)], "tabua_solta", 26, None, 40)
    torneado((0, 0.565, 0), [(0, 0), (0.07, 0), (0.1, 0.06), (0.095, 0.12), (0.075, 0.16), (0.07, 0.16), (0.08, 0.1), (0, 0.02)], "reboco_de_dentro", 24, None, 70)
    return g


MODELOS = (calcamento, calcada, predio_1, predio_2, predio_3, predio_4, predio_5, predio_6, predio_7, predio_8, predio_9,
           ao_longe, galeria, escada_de_mao, carroca, obra, toldo_da_verdura, toldo_da_padaria, toldo_do_oleiro, bancada,
           caixote, repolho, alho_poro, balcao_da_padaria, pao, meio_pao, forno, moinho, prateleira, fonte,
           banco_de_pedra, altar_de_rua, estatueta, jarro, saco, bastao, bengala, tabua_de_cera, vaso_a, vaso_b, vaso_c,
           tigelas, roda_do_oleiro)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pedidos = sys.argv[1:]
    for modelo in MODELOS:
        if not pedidos or modelo.__name__ in pedidos:
            usar_sorte(modelo.__name__)
            gravar(modelo(), SAIDA)


if __name__ == "__main__":
    principal()
