"""Modela a casa da família (cena 1) e grava os arquivos .gltf que o Godot usa.
As medidas estão em metros e nas coordenadas do Godot (y para cima, z para o sul).
As texturas ficam em arte/texturas/ e são só citadas pelos modelos, sem cópias.

Precisa de: pip install bpy numpy (Python 3.13).
Uso: python ferramentas/construir_casa.py [--luz]
  --luz  recalcula a luz indireta da cozinha (arte/modelos/cenario/casa/luz_cozinha.png), alguns minutos."""
import json
import math
import os
import random
import sys

import bpy  # antes do bmesh, que só existe depois dele
import bmesh
import numpy as np
from mathutils import Matrix, Vector

# Objetos que recebem a luz indireta calculada: piso, paredes, teto e lambri. O resto usa a luz do Godot.
COM_LUZ = ("superficies",)
LUZ = "luz_cozinha.png"
LADO_DA_LUZ = 1024

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "arte", "modelos", "cenario", "casa")

# nome: (textura, metros que a imagem cobre, cor que multiplica, sentido do veio na imagem)
# Sem textura: (None, rugosidade, cor, metálico)
MATERIAIS = {
    "piso": ("old_wooden_floor_01", 2.0, (0.78, 0.66, 0.56), "u"),
    "parede": ("white_stucco", 2.0, (0.98, 0.87, 0.66), None),
    "teto": ("white_stucco", 2.0, (1, 0.98, 0.94), None),
    "lambri": ("white_planks_clean", 1.8, (0.93, 0.91, 0.84), "v"),
    "branco": ("white_maple_veneer", 1.2, (0.98, 0.98, 1.0), "u"),
    "armario": ("white_maple_veneer", 1.2, (0.42, 0.56, 0.46), "u"),
    "tampo": ("wooden_floor_02", 1.4, (0.86, 0.72, 0.58), "u"),
    "azulejo": ("long_white_tiles", 1.27, (1, 1, 0.97), None),
    "mesa": ("walnut_veneer", 1.3, (0.86, 0.66, 0.5), "v"),
    "madeira": ("walnut_veneer", 1.3, (0.6, 0.42, 0.3), "v"),
    "porta": ("walnut_veneer", 1.3, (0.66, 0.4, 0.27), "v"),
    "degrau": ("stair_planks", 1.6, (0.9, 0.85, 0.8), "v"),
    "porao": ("concrete_wall_008", 2.5, (0.8, 0.8, 0.8), None),
    "xadrez": ("gingham_check", 0.284, (1, 1, 1), None),
    "capacho": ("hessian_230", 0.35, (0.75, 0.6, 0.45), None),
    "tabua": ("white_maple_veneer", 1.2, (0.93, 0.95, 0.96), "u"),
    "telha": ("grey_roof_tiles_02", 1.5, (0.85, 0.8, 0.8), None),
    "tijolo": ("red_brick_03", 1.3, (1, 0.95, 0.92), None),
    "tabua_azul": ("white_maple_veneer", 1.2, (0.5, 0.6, 0.68), "u"),
    "tabua_bege": ("white_maple_veneer", 1.2, (0.78, 0.7, 0.56), "u"),
    "tabua_verde": ("white_maple_veneer", 1.2, (0.52, 0.58, 0.48), "u"),
    "telha_marrom": ("roof_slates_02", 2.0, (0.8, 0.68, 0.6), None),
    "grama": ("grass_ground", 2.5, (0.78, 1.0, 0.6), None),
    "grama_clara": ("leafy_grass", 3.7, (0.72, 0.95, 0.55), None),
    "rua": ("clean_asphalt", 3.0, (1, 1, 1), None),
    "calcada": ("concrete_pavement", 1.8, (1, 1, 1), None),
    "pedra": ("concrete_floor_02", 2.0, (1, 0.98, 0.94), None),
    "tronco": ("bark_brown_02", 1.2, (0.8, 0.75, 0.7), "v"),
    "esmalte": (None, 0.22, (0.86, 0.87, 0.82), 0.0),
    "louca": (None, 0.12, (0.72, 0.71, 0.68), 0.0),
    "louca_azul": (None, 0.15, (0.12, 0.2, 0.42), 0.0),
    "cromado": (None, 0.16, (0.8, 0.8, 0.82), 1.0),
    "latao": (None, 0.3, (0.72, 0.5, 0.22), 1.0),
    "borracha": (None, 0.7, (0.05, 0.05, 0.05), 0.0),
    "escuro": (None, 0.35, (0.03, 0.035, 0.04), 0.0),
    "suco": (None, 0.1, (0.9, 0.42, 0.04), 0.0),
    "cafe": (None, 0.08, (0.06, 0.025, 0.012), 0.0),
    "clara": (None, 0.3, (0.95, 0.94, 0.88), 0.0),
    "gema": (None, 0.18, (0.95, 0.5, 0.05), 0.0),
    "miolo": ("white_stucco", 0.25, (0.93, 0.7, 0.4), None),
    "casca": ("white_stucco", 0.25, (0.45, 0.2, 0.07), None),
    "tinta_rua": (None, 0.8, (0.62, 0.5, 0.16), 0.0),
    "vidro": (None, 0.04, (0.85, 0.93, 0.95, 0.14), 0.0),
    "lampada": (None, 0.3, (1, 0.93, 0.8), 0.0),
    "folha": ("FOLHAS", 1.0, (1, 1, 1), None),
    "sebe": ("FOLHAS", 1.0, (0.7, 0.85, 0.7), None),
    "sombra_da_sebe": (None, 0.95, (0.025, 0.045, 0.018), 0.0),
}

sorte = random.Random(7)
_grupo = None


def ponto(x, y, z):
    """Godot -> Blender."""
    return Vector((x, -z, y))


class Grupo:
    """Tudo o que vai para um mesmo arquivo. Uma malha por objeto, com vários materiais."""

    def __init__(self, nome):
        global _grupo
        self.nome = nome
        self.objetos = {}
        self.usar("fixo")
        _grupo = self

    def usar(self, objeto):
        """Peças seguintes vão para este objeto do arquivo."""
        if objeto not in self.objetos:
            bm = bmesh.new()
            bm.loops.layers.uv.new("UVMap")
            self.objetos[objeto] = (bm, [])
        self.bm, self.lista = self.objetos[objeto]

    def material(self, nome):
        if nome not in self.lista:
            self.lista.append(nome)
        return self.lista.index(nome)

    def juntar(self, peca, material, veio=None, uv_pronto=False, matriz=None):
        """Copia uma malha pequena para a malha do objeto, com a textura em escala real."""
        if matriz is not None:
            bmesh.ops.transform(peca, matrix=matriz, verts=peca.verts)
        indice = self.material(material)
        ficha = MATERIAIS[material]
        camada = peca.loops.layers.uv.verify()
        if not uv_pronto:
            peca.normal_update()
            escala = ficha[1] if ficha[0] else 1.0
            sentido = ficha[3] if ficha[0] else None
            # Cada tábua pega um pedaço diferente da imagem.
            desvio = (sorte.random(), sorte.random()) if sentido else (0.0, 0.0)
            for face in peca.faces:
                n = [abs(c) for c in face.normal]
                fora = n.index(max(n))
                if fora == 2:
                    u, v = 0, 1
                elif fora == 1:
                    u, v = 0, 2
                else:
                    u, v = 1, 2
                if sentido and veio is not None:
                    if (veio == u and sentido == "v") or (veio == v and sentido == "u"):
                        u, v = v, u
                for canto in face.loops:
                    co = canto.vert.co
                    canto[camada].uv = (co[u] / escala + desvio[0], co[v] / escala + desvio[1])
        novos = {}
        destino = self.bm.loops.layers.uv.active
        for vert in peca.verts:
            novos[vert] = self.bm.verts.new(vert.co)
        for face in peca.faces:
            nova = self.bm.faces.new([novos[c.vert] for c in face.loops])
            nova.material_index = indice
            nova.smooth = face.smooth
            for de, para in zip(face.loops, nova.loops):
                para[destino].uv = de[camada].uv
        peca.free()

    def criar_objetos(self):
        prontos = []
        for nome, (bm, lista) in self.objetos.items():
            if not bm.faces:
                continue
            malha = bpy.data.meshes.new(nome)
            bm.to_mesh(malha)
            for material in lista:
                malha.materials.append(bpy.data.materials.get(material) or bpy.data.materials.new(material))
            objeto = bpy.data.objects.new(nome, malha)
            bpy.context.scene.collection.objects.link(objeto)
            suave = objeto.modifiers.new("normais", "WEIGHTED_NORMAL")
            suave.keep_sharp = True
            prontos.append(objeto)
        return prontos


EIXO = {"x": 0, "z": 1, "y": 2}


def caixa(x0, x1, y0, y1, z0, z1, material, quina=0.0, veio=None, giro=None):
    """Caixa pelos limites. "quina" arredonda as bordas; "veio" é o eixo das fibras da madeira."""
    tamanho = {"x": x1 - x0, "y": y1 - y0, "z": z1 - z0}
    if veio is None:
        veio = max(tamanho, key=tamanho.get)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    centro = ponto((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((tamanho["x"], tamanho["z"], tamanho["y"], 1)), verts=bm.verts)
    if quina > 0:
        quina = min(quina, min(tamanho.values()) * 0.45)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=quina, segments=2, profile=0.6, affect="EDGES")
        for face in bm.faces:
            face.smooth = True
    matriz = Matrix.Translation(centro)
    if giro:
        matriz = matriz @ giro
    _grupo.juntar(bm, material, EIXO[veio], matriz=matriz)


def torneado(centro, perfil, material, lados=32, matriz=None, vinco=40):
    """Gira um perfil [(raio, altura)] em volta da vertical: pratos, copos, puxadores."""
    bm = bmesh.new()
    aneis = []
    for raio, altura in perfil:
        if raio < 1e-6:
            aneis.append([bm.verts.new((0, 0, altura))])
        else:
            aneis.append([bm.verts.new((raio * math.cos(math.tau * i / lados), raio * math.sin(math.tau * i / lados), altura)) for i in range(lados)])
    for a, b in zip(aneis, aneis[1:]):
        for i in range(lados):
            j = (i + 1) % lados
            cantos = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            unicos = list(dict.fromkeys(cantos))
            if len(unicos) > 2:
                bm.faces.new(unicos).smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    marcar_vincos(bm, vinco)
    onde = Matrix.Translation(ponto(*centro))
    _grupo.juntar(bm, material, matriz=onde @ matriz if matriz else onde)


def marcar_vincos(bm, graus):
    duras = [a for a in bm.edges if len(a.link_faces) == 2 and a.calc_face_angle(0) > math.radians(graus)]
    if duras:
        bmesh.ops.split_edges(bm, edges=duras)


def tubo(caminho, raio, material, lados=10, raio_fim=None):
    """Cano que passa pelos pontos (coordenadas do Godot)."""
    pontos = [ponto(*p) for p in caminho]
    raio_fim = raio if raio_fim is None else raio_fim
    bm = bmesh.new()
    aneis = []
    lado = None
    for i, p in enumerate(pontos):
        direcao = (pontos[min(i + 1, len(pontos) - 1)] - pontos[max(i - 1, 0)]).normalized()
        if lado is None:
            lado = direcao.orthogonal().normalized()
        lado = (lado - direcao * lado.dot(direcao)).normalized()
        outro = direcao.cross(lado)
        r = raio + (raio_fim - raio) * i / (len(pontos) - 1)
        aneis.append([bm.verts.new(p + (lado * math.cos(math.tau * k / lados) + outro * math.sin(math.tau * k / lados)) * r) for k in range(lados)])
    for a, b in zip(aneis, aneis[1:]):
        for k in range(lados):
            bm.faces.new([a[k], a[(k + 1) % lados], b[(k + 1) % lados], b[k]]).smooth = True
    bm.faces.new(aneis[0][::-1])
    bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _grupo.juntar(bm, material, 2)


def plano(cantos, material, uvs=None, suave=False):
    """Polígono solto, com a textura nos pontos dados (em metros) ou projetada."""
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    face = bm.faces.new([bm.verts.new(ponto(*c)) for c in cantos])
    face.smooth = suave
    if uvs:
        escala = MATERIAIS[material][1] if MATERIAIS[material][0] else 1.0
        for canto, uv in zip(face.loops, uvs):
            canto[camada].uv = (uv[0] / escala, uv[1] / escala)
    _grupo.juntar(bm, material, 0, uv_pronto=uvs is not None)


def superficie(funcao, nu, nv, material, largura, altura):
    """Tecido: grade de nu x nv quadros com a posição dada por funcao(u, v)."""
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    escala = MATERIAIS[material][1]
    grade = [[bm.verts.new(ponto(*funcao(i / nu, j / nv))) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            cantos = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            face = bm.faces.new([grade[b][a] for a, b in cantos])
            face.smooth = True
            for canto, (a, b) in zip(face.loops, cantos):
                canto[camada].uv = (a / nu * largura / escala, b / nv * altura / escala)
    _grupo.juntar(bm, material, uv_pronto=True)


def parede(eixo, onde, de, ate, y0, y1, espessura, material, vaos=()):
    """Parede ao longo de x ou de z, com vãos (de, ate, y0, y1). "onde" é o centro na outra direção."""
    cortes = sorted({de, ate, *[v for vao in vaos for v in vao[:2]]})
    for a, b in zip(cortes, cortes[1:]):
        faixas = [(y0, y1)]
        for vao in vaos:
            if vao[0] <= a and vao[1] >= b:
                faixas = [f for f in ((y0, vao[2]), (vao[3], y1)) if f[1] - f[0] > 0.001]
        for baixo, alto in faixas:
            if eixo == "x":
                caixa(a, b, baixo, alto, onde - espessura / 2, onde + espessura / 2, material)
            else:
                caixa(onde - espessura / 2, onde + espessura / 2, baixo, alto, a, b, material)


def tabuas(eixo, onde, de, ate, y0, y1, para, material, vaos=(), topo=None, passo=0.16):
    """Tábuas sobrepostas do lado de fora. "para" é +1 ou -1; "topo" dá a altura em cada ponto (empena)."""
    y = y0
    while y < y1 - 0.01:
        alto = min(y + passo, y1)
        a, b = de, ate
        if topo:
            a, b = topo(alto)
            if b - a < 0.05:
                break
        trechos = [(a, b)]
        for vao in vaos:
            if vao[2] < alto - 0.01 and vao[3] > y + 0.01:
                trechos = [t for ta, tb in trechos for t in ((ta, min(tb, vao[0])), (max(ta, vao[1]), tb)) if t[1] - t[0] > 0.01]
        for ta, tb in trechos:
            sx = sorte.random() * 3
            fundo, frente = onde + para * 0.004, onde + para * 0.026
            quadro = [(ta, y, frente), (tb, y, frente), (tb, alto, fundo), (ta, alto, fundo)]
            baixo = [(ta, y, onde), (tb, y, onde), (tb, y, frente), (ta, y, frente)]
            for cantos in (quadro, baixo):
                if eixo == "x":
                    pontos = [(s, h, w) for s, h, w in cantos]
                    virar = para < 0
                else:
                    pontos = [(w, h, s) for s, h, w in cantos]
                    virar = para > 0
                uvs = [(s + sx, h + sx + (w - onde)) for s, h, w in cantos]
                if virar:
                    pontos, uvs = pontos[::-1], uvs[::-1]
                plano(pontos, material, uvs)
        y = alto


def telhado(x0, x1, z0, z1, y0, subida, material, forro="branco"):
    """Duas águas, com a cumeeira ao longo de x."""
    meio = (z0 + z1) / 2
    agua = math.hypot(meio - z0, subida)
    g = 0.14
    for lado in (-1, 1):
        beira = z0 if lado < 0 else z1
        topo = [(x0, y0, beira), (x1, y0, beira), (x1, y0 + subida, meio), (x0, y0 + subida, meio)]
        uvs = [(x0, 0), (x1, 0), (x1, agua), (x0, agua)]
        if lado > 0:
            plano(topo, material, uvs)
        else:
            plano(topo[::-1], material, uvs[::-1])
        baixo = [(x, y - g, z) for x, y, z in topo]
        plano(baixo[::-1] if lado > 0 else baixo, forro)
        for x, fora in ((x0, -1), (x1, 1)):
            cantos = [(x, y0 - g, beira), (x, y0, beira), (x, y0 + subida, meio), (x, y0 + subida - g, meio)]
            plano(cantos if lado * fora < 0 else cantos[::-1], "branco")
        # Calha
        caixa(x0, x1, y0 - g - 0.02, y0 + 0.01, min(beira, beira + lado * 0.1), max(beira, beira + lado * 0.1), "branco", 0.02)
    caixa(x0, x1, y0 + subida - 0.04, y0 + subida + 0.03, meio - 0.12, meio + 0.12, material)


def moldura(eixo, onde, para, de, ate, y0, y1, largura=0.09, grossura=0.025, material="branco", embaixo=False):
    """Guarnição em volta de uma porta ou janela."""
    a, b = sorted((onde, onde + para * grossura))

    def peca(s0, s1, h0, h1, veio):
        if eixo == "x":
            caixa(s0, s1, h0, h1, a, b, material, 0.004, veio)
        else:
            caixa(a, b, h0, h1, s0, s1, material, 0.004, veio)
    lado = "x" if eixo == "x" else "z"
    peca(de - largura, de, y0, y1, "y")
    peca(ate, ate + largura, y0, y1, "y")
    peca(de - largura - 0.015, ate + largura + 0.015, y1, y1 + largura, lado)
    if embaixo:
        peca(de - largura - 0.015, ate + largura + 0.015, y0 - largura, y0, lado)


def janela(eixo, onde, para, de, ate, y0, y1, fundo=0.15):
    """Janela vista de fora: moldura, caixilho em cruz e vidro escuro. Para casas só vistas de longe."""
    moldura(eixo, onde, para, de, ate, y0, y1, embaixo=True, grossura=0.04)
    meio = (de + ate) / 2
    for s0, s1, h0, h1, mat, g in ((de, ate, y0, y1, "escuro", 0.012), (meio - 0.02, meio + 0.02, y0, y1, "branco", 0.03), (de, ate, (y0 + y1) / 2 - 0.02, (y0 + y1) / 2 + 0.02, "branco", 0.03)):
        a, b = sorted((onde, onde + para * g))
        if eixo == "x":
            caixa(s0, s1, h0, h1, a, b, mat)
        else:
            caixa(a, b, h0, h1, s0, s1, mat)


# ---------------------------------------------------------------- cozinha

JANELA = (-0.9, 0.9, 1.05, 2.05)
PORTA = (-1.75, -0.85, 0.0, 2.1)
ESCADA = (-1.2, 1.8, 2.0, 3.0)  # buraco no piso: x0, x1, z0, z1
TETO = 2.6


def cozinha():
    g = Grupo("casa")
    g.usar("superficies")
    # Piso de tábuas em volta do buraco da escada. As faces são grandes, e a textura já traz as tábuas.
    for x0, x1, z0, z1 in ((-3.5, 3.65, -3.0, 2.0), (-3.5, ESCADA[0], 2.0, 3.0), (ESCADA[1], 3.5, 2.0, 3.0)):
        caixa(x0, x1, -0.2, 0.0, z0, z1, "piso", veio="x")
    parede("z", -3.575, -3.15, 3.15, 0, TETO + 0.1, 0.15, "parede")
    parede("z", 3.575, -3.15, 3.15, 0, TETO + 0.1, 0.15, "parede", [PORTA])
    parede("x", -3.075, -3.5, 3.5, 0, TETO + 0.1, 0.15, "parede", [JANELA])
    parede("x", 3.075, -3.5, 3.5, 0, TETO + 0.1, 0.15, "parede")
    caixa(-3.5, 3.5, TETO, TETO + 0.1, -3, 3, "teto")
    _lambri_e_rodape()
    g.usar("interior")
    _escada()
    _janela_da_cozinha()
    moldura("z", 3.5, -1, PORTA[0], PORTA[1], 0, PORTA[3])
    # Batente, por dentro do vão.
    caixa(3.5, 3.65, PORTA[3], PORTA[3] + 0.012, PORTA[0], PORTA[1], "branco")
    for z0 in (PORTA[0] - 0.012, PORTA[1]):
        caixa(3.5, 3.65, 0, PORTA[3], z0, z0 + 0.012, "branco")
    _armarios()
    g.usar("pecas")
    _pia()
    _geladeira()
    _cortinas()
    _mesa()
    _coifa()
    caixa(2.72, 3.22, 0.001, 0.012, -1.66, -0.86, "capacho", 0.006)
    # Luminária de teto.
    torneado((0, TETO, 0.2), [(0, 0), (0.075, 0), (0.07, -0.02), (0.02, -0.035), (0.012, -0.04), (0.012, -0.13), (0.055, -0.14), (0.06, -0.17), (0.05, -0.18)], "latao")
    g.usar("luminaria")
    torneado((0, TETO - 0.17, 0.2), [(0.05, 0), (0.09, -0.02), (0.145, -0.075), (0.16, -0.13), (0.14, -0.19), (0.09, -0.235), (0, -0.25)], "lampada", vinco=180)
    g.usar("vidros")
    caixa(JANELA[0], JANELA[1], JANELA[2], JANELA[3], -3.078, -3.072, "vidro")
    _por_fora(g)
    return g


def _lambri_e_rodape():
    alto = 0.92
    trechos = [
        ("z", -3.5, 1, -3.0, 3.0),
        ("z", 3.5, -1, -3.0, PORTA[0] - 0.09), ("z", 3.5, -1, PORTA[1] + 0.09, 3.0),
        ("x", 3.0, -1, -3.5, 3.5), ("x", -3.0, 1, 2.38, 3.5), ("x", -3.0, 1, 1.42, 1.62),
    ]
    for eixo, onde, para, de, ate in trechos:
        # As tábuas ficam com as paredes; o rodapé e a régua, com as molduras.
        for y0, y1, fora, material, quina in ((0, alto, 0.014, "lambri", 0), (0, 0.13, 0.03, "branco", 0.006), (alto, alto + 0.045, 0.04, "branco", 0.008)):
            _grupo.usar("superficies" if material == "lambri" else "interior")
            a, b = sorted((onde, onde + para * fora))
            if eixo == "x":
                caixa(de, ate, y0, y1, a, b, material, quina, "y" if material == "lambri" else "x")
            else:
                caixa(a, b, y0, y1, de, ate, material, quina, "y" if material == "lambri" else "z")
    _grupo.usar("interior")
    # Roda-teto
    for h, fora in ((0.09, 0.03), (0.045, 0.065)):
        caixa(-3.5, 3.5, TETO - h, TETO, 3 - fora, 3, "branco", 0.008)
        caixa(-3.5, 3.5, TETO - h, TETO, -3, -3 + fora, "branco", 0.008)
        caixa(-3.5, -3.5 + fora, TETO - h, TETO, -3, 3, "branco", 0.008)
        caixa(3.5 - fora, 3.5, TETO - h, TETO, -3, 3, "branco", 0.008)


def _escada():
    x0, x1, z0, z1 = ESCADA
    caixa(x0 - 0.15, x0, -2.4, -0.2, z0, z1, "porao")
    caixa(x0, x1, -2.4, -0.2, z0 - 0.1, z0, "porao")
    caixa(x0, x1, -2.4, 0, z1, z1 + 0.1, "porao")
    caixa(x1, x1 + 0.1, -2.4, -0.2, z0, z1, "porao")
    caixa(x0, x1, -2.6, -2.4, z0, z1, "porao")
    # Borda do piso em volta do buraco.
    caixa(x0, x1, -0.2, 0.002, z0 - 0.09, z0 + 0.012, "madeira", 0.004)
    caixa(x0 - 0.09, x0 + 0.012, -0.2, 0.002, z0, z1, "madeira", 0.004)
    for i in range(12):
        x = -1.2 + 0.25 * i
        y = -2.2 + 0.2 * i
        caixa(x - 0.025, x + 0.25, y - 0.035, y - (0.002 if i == 11 else 0), z0 + 0.012, z1, "degrau", 0.008, "z")
        caixa(x, x + 0.02, y - 0.2, y - 0.035, z0 + 0.012, z1, "branco", 0, "z")
    # Guarda-corpo
    for x in (x0 - 0.02, x1 - 0.02):
        caixa(x - 0.045, x + 0.045, 0, 1.0, 1.91, 2.0, "madeira", 0.006, "y")
        caixa(x - 0.058, x + 0.058, 1.0, 1.02, 1.897, 2.013, "madeira", 0.005, "x")
        torneado((x, 1.02, 1.955), [(0.03, 0), (0.024, 0.01), (0.04, 0.035), (0.045, 0.055), (0.035, 0.08), (0, 0.092)], "madeira", 20, vinco=70)
    caixa(x0, x1, 0.86, 0.905, 1.92, 1.99, "madeira", 0.014)
    caixa(x0, x1, 0.06, 0.09, 1.935, 1.975, "madeira", 0.005)
    n = 21
    for i in range(1, n):
        x = x0 + (x1 - x0) * i / n
        torneado((x, 0.09, 1.955), [(0.014, 0), (0.014, 0.12), (0.019, 0.14), (0.012, 0.16), (0.018, 0.36), (0.011, 0.6), (0.017, 0.63), (0.013, 0.65), (0.013, 0.775)], "branco", 10, vinco=60)


def _janela_da_cozinha():
    x0, x1, y0, y1 = JANELA
    moldura("x", -3.0, 1, x0, x1, y0, y1)
    # Peitoril
    caixa(x0 - 0.13, x1 + 0.13, y0 - 0.035, y0, -3.15, -2.9, "branco", 0.008)
    for z0, z1 in ((-3.105, -3.045),):
        for a, b in ((x0, x0 + 0.045), (-0.03, 0.03), (x1 - 0.045, x1)):
            caixa(a, b, y0, y1, z0, z1, "branco", 0.004)
        for a, b in ((y0, y0 + 0.05), (y0 + 0.49, y0 + 0.525), (y1 - 0.045, y1)):
            caixa(x0, x1, a, b, z0 + 0.004, z1 - 0.004, "branco", 0.004)
    for a, b, c, d in ((x0, x0 + 0.01, y0, y1), (x1 - 0.01, x1, y0, y1), (x0, x1, y1 - 0.01, y1)):
        caixa(a, b, c, d, -3.15, -3.0, "branco")


def _porta_de_armario(x0, x1, y0, y1, z, puxador):
    """Porta com almofada rebaixada, virada para o sul. "puxador": -1 à esquerda, 1 à direita, 0 no meio (gaveta)."""
    f = 0.003
    x0, x1, y0, y1 = x0 + f, x1 - f, y0 + f, y1 - f
    aro = min(0.065, (y1 - y0) * 0.27)
    caixa(x0 + aro - 0.002, x1 - aro + 0.002, y0 + aro - 0.002, y1 - aro + 0.002, z, z + 0.01, "armario", 0, "y")
    for a, b in ((x0, x0 + aro), (x1 - aro, x1)):
        caixa(a, b, y0, y1, z, z + 0.021, "armario", 0.0025, "y")
    for a, b in ((y0, y0 + aro), (y1 - aro, y1)):
        caixa(x0 + aro, x1 - aro, a, b, z, z + 0.021, "armario", 0.0025, "x")
    px = (x0 + x1) / 2 if puxador == 0 else (x0 + aro / 2 if puxador < 0 else x1 - aro / 2)
    if puxador == 0:
        py = (y0 + y1) / 2
    else:
        py = y1 - 0.1 if y0 < 1 else y0 + 0.1
    deitado = Matrix.Rotation(math.radians(90), 4, "X")
    torneado((px, py, z + 0.021), [(0.007, 0), (0.006, 0.012), (0.015, 0.018), (0.016, 0.024), (0.011, 0.029), (0, 0.031)], "latao", 18, deitado, 80)


def _armarios():
    frente = -2.44
    # Embaixo: um módulo à esquerda do fogão e cinco à direita, com a pia sob a janela.
    for x0, x1 in ((-3.47, -2.72), (-2.08, 1.4)):
        caixa(x0, x1, 0.0, 0.1, -3.0, frente - 0.06, "escuro")
        caixa(x0, x1, 0.1, 0.88, -3.0, frente, "armario", 0.002, "y")
    modulos = [(-3.45, -2.74, 1, True), (-2.06, -1.53, 1, True), (-1.53, -1.0, -1, True), (-1.0, -0.47, 1, True), (-0.47, 0.0, 1, False), (0.0, 0.47, -1, False), (0.47, 0.93, 1, True), (0.93, 1.39, -1, True)]
    for x0, x1, lado, gaveta in modulos:
        if gaveta:
            _porta_de_armario(x0, x1, 0.71, 0.87, frente, 0)
            _porta_de_armario(x0, x1, 0.11, 0.705, frente, lado)
        else:
            _porta_de_armario(x0, x1, 0.11, 0.70, frente, lado)
    _porta_de_armario(-0.47, 0.47, 0.71, 0.87, frente, 0)
    # Tampo de madeira, aberto onde entra a cuba.
    for x0, x1, z0, z1 in ((-3.49, -2.71, -3.0, -2.38), (-2.09, -0.36, -3.0, -2.38), (0.36, 1.45, -3.0, -2.38), (-0.36, 0.36, -3.0, -2.9), (-0.36, 0.36, -2.49, -2.38)):
        inteiro = x0 != -0.36
        caixa(x0, x1, 0.88, 0.925, z0, z1, "tampo", 0.005 if inteiro else 0.0, "x")
    # Azulejo entre o tampo e os armários de cima.
    for x0, x1, y1 in ((-3.5, -1.005, 1.5), (-1.005, 1.005, 1.015), (1.005, 1.58, 1.5)):
        caixa(x0, x1, 0.925, y1, -3.0, -2.99, "azulejo")
    caixa(-2.75, -2.05, 1.5, 1.86, -3.0, -2.99, "azulejo")
    # Em cima.
    fundo = -2.65
    for x0, x1, y0 in ((-3.47, -2.75, 1.5), (-2.75, -2.05, 1.86), (-2.05, -1.1, 1.5), (1.1, 2.3, 1.5)):
        caixa(x0, x1, y0, 2.3, -3.0, fundo, "armario", 0.002, "y")
    for x0, x1, y0, lado in ((-3.46, -2.755, 1.51, 1), (-2.745, -2.4, 1.87, 1), (-2.4, -2.055, 1.87, -1), (-2.045, -1.575, 1.51, 1), (-1.575, -1.105, 1.51, -1), (1.105, 1.5, 1.51, 1), (1.5, 1.895, 1.51, -1), (1.895, 2.29, 1.51, 1)):
        _porta_de_armario(x0, x1, y0, 2.29, fundo, lado)
    for x0, x1 in ((-3.49, -1.07), (1.07, 2.33)):
        caixa(x0, x1, 2.3, 2.33, -3.0, fundo + 0.05, "armario", 0.006)
        caixa(x0, x1, 2.33, 2.36, -3.0, fundo + 0.075, "armario", 0.01)


def _coifa():
    caixa(-2.73, -2.07, 1.76, 1.858, -3.0, -2.52, "esmalte", 0.012)
    caixa(-2.68, -2.12, 1.752, 1.762, -2.95, -2.57, "escuro")


def _pia():
    # Cuba: paredes por dentro do recorte do tampo.
    x0, x1, z0, z1 = -0.36, 0.36, -2.9, -2.49
    caixa(x0, x1, 0.70, 0.715, z0, z1, "esmalte")
    caixa(x0, x0 + 0.02, 0.70, 0.935, z0, z1, "esmalte", 0.006)
    caixa(x1 - 0.02, x1, 0.70, 0.935, z0, z1, "esmalte", 0.006)
    caixa(x0, x1, 0.70, 0.935, z0, z0 + 0.02, "esmalte", 0.006)
    caixa(x0, x1, 0.70, 0.935, z1 - 0.02, z1, "esmalte", 0.006)
    torneado((0, 0.716, -2.7), [(0.04, 0), (0.035, 0.004), (0.02, 0.001), (0, 0.001)], "cromado", 20)
    # Torneira em arco, com dois registros.
    torneado((0, 0.925, -2.945), [(0.028, 0), (0.028, 0.012), (0.016, 0.02), (0.014, 0.05)], "cromado", 20)
    arco = [(0, 0.97, -2.945), (0, 1.1, -2.945)] + [(0, 1.1 + 0.075 * math.sin(a), -2.87 - 0.075 * math.cos(a)) for a in np.linspace(0.3, math.pi, 10)] + [(0, 1.06, -2.795)]
    tubo(arco, 0.0105, "cromado", 14)
    for x in (-0.1, 0.1):
        torneado((x, 0.925, -2.945), [(0.022, 0), (0.022, 0.008), (0.011, 0.016), (0.011, 0.045), (0.016, 0.05), (0.014, 0.062), (0, 0.064)], "cromado", 18)
        caixa(x - 0.032, x + 0.032, 0.972, 0.98, -2.95, -2.94, "cromado", 0.003)


def _geladeira():
    x0, x1, z0, z1 = 1.61, 2.35, -2.98, -2.36
    caixa(x0, x1, 0.05, 1.45, z0, z1, "esmalte", 0.035)
    caixa(x0 + 0.03, x1 - 0.03, 0.0, 0.06, z0 + 0.03, z1 - 0.04, "borracha")
    caixa(x0 + 0.012, x1 - 0.012, 0.075, 1.435, z1 - 0.002, z1 + 0.008, "borracha")
    caixa(x0 + 0.004, x1 - 0.004, 1.055, 1.445, z1 + 0.006, z1 + 0.07, "esmalte", 0.028)
    caixa(x0 + 0.004, x1 - 0.004, 0.07, 1.045, z1 + 0.006, z1 + 0.07, "esmalte", 0.028)
    for y0, y1 in ((1.12, 1.33), (0.72, 0.98)):
        x = x0 + 0.07
        tubo([(x, y0, z1 + 0.066), (x, y0 + 0.015, z1 + 0.105), (x, y0 + 0.04, z1 + 0.115), (x, y1 - 0.04, z1 + 0.115), (x, y1 - 0.015, z1 + 0.105), (x, y1, z1 + 0.066)], 0.01, "cromado", 12)
    caixa(x1 - 0.2, x1 - 0.07, 1.36, 1.385, z1 + 0.069, z1 + 0.075, "cromado", 0.002)


def _cortinas():
    x0, x1, y0, y1 = JANELA
    z = -2.925
    tubo([(x0 - 0.2, y1 + 0.16, z), (x1 + 0.2 - 0.04, y1 + 0.16, z)], 0.009, "latao", 12)
    for x in (x0 - 0.2, x1 + 0.16):
        torneado((x, y1 + 0.16, z), [(0, -0.02), (0.018, -0.01), (0.02, 0), (0.018, 0.01), (0, 0.02)], "latao", 14, vinco=180)

    def pano(a, b, topo, base, ondas, fundura):
        def f(u, v):
            onda = math.sin(u * ondas * math.tau) + 0.3 * math.sin(u * ondas * 2.3 * math.tau + 1.7)
            folga = 0.35 + 0.65 * v
            return (a + (b - a) * u, topo + (base - topo) * v + 0.006 * math.sin(u * ondas * math.tau * 0.5) * v, z + 0.004 + fundura * onda * folga)
        superficie(f, int(ondas * 12), 10, "xadrez", abs(b - a) * 1.5, -(topo - base))
    pano(x0 - 0.14, x1 + 0.12, y1 + 0.172, y1 - 0.13, 17, 0.013)
    pano(x0 - 0.13, x0 + 0.2, y1 + 0.16, y0 + 0.03, 4, 0.02)
    pano(x1 - 0.2, x1 + 0.12, y1 + 0.16, y0 + 0.03, 4, 0.02)


def _mesa():
    # Tampo de cinco tábuas, saia e pés que afinam. Mede o mesmo que a mesa de blocos.
    for i in range(5):
        z = -0.25 + 0.18 * i
        caixa(-1.2, 1.2, 0.715, 0.75, z, z + 0.1795, "mesa", 0.0025, "x")
    for z in (-0.19, 0.57):
        caixa(-1.1, 1.1, 0.62, 0.715, z, z + 0.022, "mesa", 0.003)
    for x in (-1.13, 1.108):
        caixa(x, x + 0.022, 0.62, 0.715, -0.19, 0.59, "mesa", 0.003)
    for x in (-1.085, 1.085):
        for z in (-0.135, 0.535):
            caixa(x - 0.042, x + 0.042, 0.56, 0.715, z - 0.042, z + 0.042, "mesa", 0.004, "y")
            torneado((x, 0, z), [(0, 0), (0.02, 0), (0.024, 0.02), (0.02, 0.05), (0.034, 0.4), (0.028, 0.47), (0.04, 0.49), (0.034, 0.51), (0.041, 0.54), (0.036, 0.562)], "mesa", 20, vinco=70)


# ---------------------------------------------------------------- lado de fora

def _por_fora(g):
    """Resto da casa: só existe por fora. A cozinha é a ponta leste."""
    g.usar("fora")
    oeste, leste, norte, sul = -9.3, 3.65, -3.15, 3.15
    alto = 2.72
    subida = 1.95
    parede("x", norte + 0.05, oeste, -3.65, -0.15, alto, 0.1, "branco")
    parede("x", sul - 0.05, oeste, -3.65, -0.15, alto, 0.1, "branco")
    parede("z", oeste + 0.05, norte, sul, -0.15, alto, 0.1, "branco")
    def empena(y):
        meia = (sul + 0.0) * (1 - max(y - alto, 0) / (subida * 0.86))
        return (-meia, meia)
    vao_porta = (PORTA[0] - 0.09, PORTA[1] + 0.09, -0.2, PORTA[3] + 0.09)
    vao_janela = (JANELA[0] - 0.09, JANELA[1] + 0.09, JANELA[2] - 0.09, JANELA[3] + 0.09)
    tabuas("z", leste, norte, sul, 0.05, alto, 1, "tabua", [vao_porta])
    tabuas("z", leste, norte, sul, alto, alto + subida, 1, "tabua", topo=empena)
    tabuas("z", oeste, norte, sul, 0.05, alto, -1, "tabua")
    tabuas("z", oeste, norte, sul, alto, alto + subida, -1, "tabua", topo=empena)
    tabuas("x", norte, oeste, leste, 0.05, alto, -1, "tabua", [vao_janela])
    tabuas("x", sul, oeste, leste, 0.05, alto, 1, "tabua")
    for x, para in ((leste, 1), (oeste, -1)):
        cantos = [(x, alto - 0.05, norte), (x, alto - 0.05, sul), (x, alto + subida * 0.86, 0)]
        plano(cantos if para < 0 else cantos[::-1], "tabua")
    caixa(oeste - 0.02, leste + 0.02, -0.2, 0.05, sul - 0.02, sul + 0.03, "tijolo")
    caixa(oeste - 0.02, leste + 0.02, -0.2, 0.05, norte - 0.03, norte + 0.02, "tijolo")
    for z0, z1 in ((norte, PORTA[0]), (PORTA[1], sul)):
        caixa(leste - 0.02, leste + 0.03, -0.2, 0.05, z0, z1, "tijolo")
    for x in (oeste, leste):
        for z in (norte, sul):
            caixa(x - 0.05, x + 0.05, 0.05, alto, z - 0.05, z + 0.05, "branco", 0.004)
    moldura("z", leste, 1, PORTA[0], PORTA[1], 0, PORTA[3], grossura=0.05)
    moldura("x", norte, -1, JANELA[0], JANELA[1], JANELA[2], JANELA[3], grossura=0.045, embaixo=True)
    for x in (-8.0, -5.6):
        janela("x", sul, 1, x, x + 1.1, 1.0, 2.1)
        janela("x", norte, -1, x, x + 1.1, 1.0, 2.1)
    janela("x", sul, 1, -3.0, -1.9, 1.0, 2.1)
    telhado(oeste - 0.4, 4.0, -3.7, 3.7, 2.66, subida, "telha")
    caixa(-4.6, -3.9, 3.0, 5.3, 0.5, 1.1, "tijolo")
    caixa(-4.66, -3.84, 5.3, 5.38, 0.44, 1.16, "pedra", 0.01)
    torneado((-4.25, 5.38, 0.8), [(0.13, 0), (0.12, 0.25), (0.1, 0.25), (0.1, 0.0)], "tijolo", 16)
    # Luz ao lado da porta.
    torneado((leste + 0.07, 1.75, -0.6), [(0, 0), (0.05, 0), (0.06, 0.16), (0.08, 0.17), (0.02, 0.24), (0, 0.24)], "latao", 12)


def porta():
    """Porta da rua, com seis almofadas. A origem é a dobradiça; ela se estende para +z."""
    g = Grupo("porta")
    x, y0, y1, z1 = 0.022, 0.016, 2.09, 0.9
    b, meio = 0.115, z1 / 2
    alturas = [y0, 0.24, 0.92, 1.05, 1.62, 1.74, 1.98, y1]
    caixa(-0.012, 0.012, y0 + 0.02, y1 - 0.02, 0.02, z1 - 0.02, "porta", 0, "y")
    for z0, z2 in ((0.004, b), (z1 - b, z1 - 0.004), (meio - 0.05, meio + 0.05)):
        caixa(-x, x, y0, y1, z0, z2, "porta", 0.004, "y")
    for i in (0, 2, 4, 6):
        for z0, z2 in ((b, meio - 0.05), (meio + 0.05, z1 - b)):
            caixa(-x, x, alturas[i], alturas[i + 1], z0, z2, "porta", 0.004, "z")
    for i in (1, 3, 5):
        for z0, z2 in ((b, meio - 0.05), (meio + 0.05, z1 - b)):
            caixa(-0.018, 0.018, alturas[i] + 0.028, alturas[i + 1] - 0.028, z0 + 0.028, z2 - 0.028, "porta", 0.007, "y")
    for lado in (-1, 1):
        fora = Matrix.Rotation(math.radians(90 * lado), 4, "Y")
        torneado((lado * x, 1.02, 0.83), [(0.03, 0), (0.028, 0.008), (0.011, 0.012), (0.011, 0.035), (0.026, 0.045), (0.029, 0.06), (0.022, 0.075), (0, 0.08)], "latao", 24, fora, 70)
        torneado((lado * x, 1.17, 0.83), [(0.024, 0), (0.022, 0.01), (0.008, 0.012), (0, 0.012)], "latao", 20, fora)
    return g


# ---------------------------------------------------------------- mesa posta (origem no centro da base)

PRATO = [(0, 0.004), (0.07, 0.004), (0.074, 0.0), (0.08, 0.001), (0.09, 0.006), (0.128, 0.019), (0.131, 0.021), (0.129, 0.0225), (0.092, 0.011), (0.08, 0.0075), (0, 0.0075)]


def _um_prato():
    torneado((0, 0, 0), PRATO, "louca", 56, vinco=75)
    torneado((0, 0, 0), [(0.118, 0.0193), (0.1235, 0.0212)], "louca_azul", 56)


def prato():
    g = Grupo("prato")
    _um_prato()
    return g


def prato_de_raphael():
    """Prato com torrada e dois ovos fritos. Ninguém encosta nele."""
    g = Grupo("prato_de_raphael")
    _um_prato()
    for i, (x, z, giro) in enumerate(((-0.045, -0.03, 0.35), (-0.03, -0.022, 0.12))):
        matriz = Matrix.Translation(ponto(x, 0.018 + 0.015 * i, z)) @ Matrix.Rotation(giro, 4, "Z") @ Matrix.Rotation(0.05 * i + 0.03, 4, "X")
        _torrada(matriz)
    for x, z, raio in ((0.05, 0.045, 0.04), (0.035, -0.062, 0.036)):
        semente = sorte.random() * 6
        bm = bmesh.new()
        aneis = []
        for r, h in ((0.35, 0.0065), (0.75, 0.005), (0.95, 0.003), (1.0, 0.0)):
            aneis.append([bm.verts.new((math.cos(a) * r * raio * (1 + 0.13 * math.sin(3 * a + semente) + 0.05 * math.sin(7 * a)), math.sin(a) * r * raio * (1 + 0.13 * math.sin(3 * a + semente)), h)) for a in np.linspace(0, math.tau, 36, endpoint=False)])
        bm.faces.new(aneis[0]).smooth = True
        for a, b in zip(aneis, aneis[1:]):
            for i in range(36):
                bm.faces.new([a[i - 1], b[i - 1], b[i], a[i]]).smooth = True
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        g.juntar(bm, "clara", matriz=Matrix.Translation(ponto(x, 0.0085, z)))
        torneado((x, 0.013, z), [(0.0165, 0), (0.015, 0.006), (0.009, 0.0095), (0, 0.011)], "gema", 24, vinco=180)
    return g


def _torrada(matriz):
    contorno = []
    for x, y in ((-0.048, -0.05), (0.048, -0.05), (0.05, 0.01), (0.056, 0.03), (0.048, 0.048), (0.025, 0.055), (-0.025, 0.055), (-0.048, 0.048), (-0.056, 0.03), (-0.05, 0.01)):
        contorno.append((x, y))
    for material, escala, h0, h1 in (("casca", 1.0, 0.0, 0.0125), ("miolo", 0.93, -0.0006, 0.0131)):
        bm = bmesh.new()
        base = bm.faces.new([bm.verts.new((x * escala, y * escala, h0)) for x, y in contorno])
        novo = bmesh.ops.extrude_face_region(bm, geom=[base])
        bmesh.ops.translate(bm, vec=(0, 0, h1 - h0), verts=[v for v in novo["geom"] if isinstance(v, bmesh.types.BMVert)])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.002, segments=2, affect="EDGES")
        for face in bm.faces:
            face.smooth = True
        _grupo.juntar(bm, material, matriz=matriz)


def caneca():
    g = Grupo("caneca")
    torneado((0, 0, 0), [(0, 0.003), (0.03, 0.003), (0.032, 0), (0.037, 0.004), (0.041, 0.02), (0.041, 0.092), (0.0395, 0.0945), (0.0375, 0.092), (0.037, 0.02), (0.03, 0.008), (0, 0.007)], "louca", 40, vinco=75)
    torneado((0, 0, 0), [(0.0413, 0.078), (0.0413, 0.084)], "louca_azul", 40)
    torneado((0, 0.074, 0), [(0.0372, 0), (0, 0)], "cafe", 32)
    tubo([(0.039, 0.078, 0)] + [(0.045 + 0.027 * math.sin(a), 0.05 + 0.03 * math.cos(a), 0) for a in np.linspace(0.25, math.pi - 0.25, 10)] + [(0.039, 0.022, 0)], 0.0052, "louca", 12)
    return g


def copo():
    g = Grupo("copo")
    g.usar("suco")
    torneado((0, 0, 0), [(0, 0.008), (0.028, 0.008), (0.0325, 0.082), (0, 0.082)], "suco", 32)
    g.usar("vidro")
    torneado((0, 0, 0), [(0, 0), (0.031, 0), (0.0375, 0.115), (0.035, 0.115), (0.0288, 0.007), (0, 0.007)], "vidro", 32)
    return g


def talheres():
    """Garfo e faca lado a lado, ao longo de z, com o cabo para +z."""
    g = Grupo("talheres")
    for x, tipo in ((-0.016, "garfo"), (0.016, "faca")):
        caixa(x - 0.005, x + 0.005, 0.001, 0.004, -0.005, 0.095, "cromado", 0.0014)
        caixa(x - 0.0035, x + 0.0035, 0.0015, 0.0042, -0.045, -0.003, "cromado", 0.001)
        if tipo == "garfo":
            caixa(x - 0.011, x + 0.011, 0.0015, 0.0042, -0.06, -0.043, "cromado", 0.0012)
            for i in range(4):
                d = x - 0.0095 + 0.00633 * i
                caixa(d - 0.0013, d + 0.0013, 0.0018, 0.004, -0.098, -0.058, "cromado", 0.0006)
        else:
            caixa(x - 0.0075, x + 0.0055, 0.0015, 0.0032, -0.105, -0.043, "cromado", 0.0008)
    return g


def jogo_americano():
    g = Grupo("jogo_americano")
    caixa(-0.2, 0.2, 0.0, 0.0025, -0.14, 0.14, "xadrez", 0.001)
    return g


def guardanapo():
    g = Grupo("guardanapo")
    for i in range(3):
        caixa(-0.055 + 0.001 * i, 0.055, 0.0022 * i, 0.0022 * (i + 1), -0.075, 0.075 - 0.001 * i, "xadrez", 0.001)
    return g


# ---------------------------------------------------------------- quintal e rua

def quintal():
    g = Grupo("quintal")
    g.usar("chao")
    topo = -0.15

    def tapete(x0, x1, z0, z1, y, material):
        plano([(x0, y, z1), (x1, y, z1), (x1, y, z0), (x0, y, z0)], material, [(x0, -z1), (x1, -z1), (x1, -z0), (x0, -z0)])
    tapete(3.6, 10, -30, 30, topo, "grama")
    tapete(-30, -9.25, -30, 30, topo, "grama")
    tapete(-9.25, 3.6, -30, -3.1, topo, "grama")
    tapete(-9.25, 3.6, 3.1, 30, topo, "grama")
    tapete(21.7, 50, -60, 60, topo, "grama_clara")
    for x0, x1, meio_fio in ((10.0, 11.75, 11.6), (20.0, 21.7, 20.15)):
        caixa(x0, x1, -0.35, -0.1, -60, 60, "calcada")
        a, b = sorted((meio_fio, x1 if meio_fio > (x0 + x1) / 2 else x0))
        caixa(a - 0.002, b + 0.002, -0.36, -0.096, -60, 60, "pedra", 0.015)
    tapete(11.7, 20.1, -60, 60, -0.2, "rua")
    for i in range(-10, 11):
        z = -0.5 + 6 * i
        caixa(15.8, 15.95, -0.201, -0.196, z - 1.5, z + 1.5, "tinta_rua")
    # Degrau da porta e pedras do caminho, nos mesmos lugares dos blocos.
    caixa(3.65, 4.7, -0.35, -0.02, -2.0, -0.6, "pedra", 0.02)
    for i in range(7):
        x, z = 5.2571 + 0.71429 * i, -0.9357 + 0.52857 * i
        _pedra(x, z)
    for z0, z1 in ((-14, 1.6), (5.2, 14)):
        _sebe(9.3, 9.8, z0, z1)
    g.usar("arvores")
    for x, z, porte in ((6.6, -6, 1.0), (7.2, 7.4, 1.2), (-1, 8.5, 1.3), (26, -5, 1.3), (25, 6, 1.1), (-5.5, -8, 1.2)):
        _arvore(x, z, porte)
    g.usar("vizinhos")
    casas = ((-3, -15.5, 12, 9, "tabua_azul", "telha"), (-3, 17, 12, 8, "tabua_bege", "telha_marrom"), (32.5, -11.5, 11, 9, "tabua_verde", "telha_marrom"), (32.5, 5.5, 11, 9, "tabua", "telha"), (32.5, 21, 11, 10, "tabua_azul", "telha_marrom"))
    for x, z, lx, lz, cor, telha in casas:
        _vizinho(x, z, lx, lz, cor, telha)
    return g


def _pedra(x, z):
    bm = bmesh.new()
    lados = 9
    contorno = []
    for i in range(lados):
        a = math.tau * i / lados + sorte.uniform(-0.12, 0.12)
        contorno.append(bm.verts.new((math.cos(a) * 0.33 * sorte.uniform(0.9, 1.08), math.sin(a) * 0.36 * sorte.uniform(0.9, 1.08), -0.1)))
    base = bm.faces.new(contorno)
    novo = bmesh.ops.extrude_face_region(bm, geom=[base])
    bmesh.ops.translate(bm, vec=(0, 0, 0.12), verts=[v for v in novo["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.018, segments=2, affect="EDGES")
    for face in bm.faces:
        face.smooth = True
    _grupo.juntar(bm, "pedra", matriz=Matrix.Translation(ponto(x, -0.15, z)))


def _ramo(bm, camada, centro, normal, tamanho):
    """Um quadrado com a imagem de um raminho."""
    giro = normal.to_track_quat("Z", "Y").to_matrix() @ Matrix.Rotation(sorte.random() * math.tau, 3, "Z")
    cantos = [centro + giro @ Vector((a * tamanho / 2, b * tamanho / 2, 0)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    face = bm.faces.new([bm.verts.new(c) for c in cantos])
    qual = (sorte.randrange(2) / 2, sorte.randrange(2) / 2)
    for canto, uv in zip(face.loops, ((0, 0), (0.5, 0), (0.5, 0.5), (0, 0.5))):
        canto[camada].uv = (uv[0] + qual[0], uv[1] + qual[1])


def _arvore(x, z, porte):
    chao = -0.2
    altura = 2.0 * porte
    tubo([(x, chao, z), (x + 0.02, chao + 0.3, z), (x + 0.05 * porte, chao + altura * 0.6, z + 0.04), (x + 0.02, chao + altura, z)], 0.17 * porte, "tronco", 14, 0.11 * porte)
    copa = Vector((x, z, chao + altura + 1.0 * porte))
    bolas = [(ponto(copa.x, copa.z, copa.y), 1.15 * porte)]
    for i in range(7):
        a = math.tau * i / 7 + sorte.uniform(-0.3, 0.3)
        d = sorte.uniform(0.75, 1.0) * porte
        h = sorte.uniform(-0.45, 0.6) * porte
        fim = (x + math.cos(a) * d, copa.z + h, z + math.sin(a) * d)
        tubo([(x + 0.02, chao + altura * 0.85, z), (x + math.cos(a) * d * 0.45, chao + altura + 0.15, z + math.sin(a) * d * 0.45), fim], 0.06 * porte, "tronco", 8, 0.015)
        bolas.append((ponto(*fim), sorte.uniform(0.6, 0.85) * porte))
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    for centro, raio in bolas:
        for _ in range(int(330 * raio * raio)):
            d = Vector((sorte.gauss(0, 1), sorte.gauss(0, 1), sorte.gauss(0, 1))).normalized()
            r = raio * sorte.uniform(0.55, 1.02)
            virado = (d + Vector((sorte.uniform(-0.6, 0.6), sorte.uniform(-0.6, 0.6), sorte.uniform(-0.2, 0.9)))).normalized()
            _ramo(bm, camada, centro + d * r, virado, sorte.uniform(0.3, 0.48))
    _grupo.juntar(bm, "folha", uv_pronto=True)


def _sebe(x0, x1, z0, z1):
    topo, base = 0.55, -0.15
    caixa(x0 + 0.08, x1 - 0.08, base, topo - 0.08, z0 + 0.08, z1 - 0.08, "sombra_da_sebe")
    bm = bmesh.new()
    camada = bm.loops.layers.uv.verify()
    faces = (((x1 - x0) * (z1 - z0), "y"), ((topo - base) * (z1 - z0), "x0"), ((topo - base) * (z1 - z0), "x1"), ((x1 - x0) * (topo - base), "z0"), ((x1 - x0) * (topo - base), "z1"))
    for area, lado in faces:
        for _ in range(int(area * 85)):
            x, y, z = sorte.uniform(x0, x1), sorte.uniform(base, topo), sorte.uniform(z0, z1)
            d = sorte.uniform(-0.05, 0.04)
            if lado == "y":
                y, n = topo + d, (0, 1, 0)
            elif lado[0] == "x":
                x, n = (x0 - d, (-1, 0, 0)) if lado == "x0" else (x1 + d, (1, 0, 0))
            else:
                z, n = (z0 - d, (0, 0, -1)) if lado == "z0" else (z1 + d, (0, 0, 1))
            virado = (ponto(*n) + Vector((sorte.uniform(-0.6, 0.6), sorte.uniform(-0.6, 0.6), sorte.uniform(-0.3, 0.7)))).normalized()
            _ramo(bm, camada, ponto(x, y, z), virado, sorte.uniform(0.17, 0.26))
    _grupo.juntar(bm, "sebe", uv_pronto=True)


def _vizinho(x, z, lx, lz, cor, telha):
    x0, x1, z0, z1 = x - lx / 2, x + lx / 2, z - lz / 2, z + lz / 2
    alto, subida = 2.8, lz * 0.27
    for eixo, onde, de, ate, para in (("x", z0, x0, x1, -1), ("x", z1, x0, x1, 1), ("z", x0, z0, z1, -1), ("z", x1, z0, z1, 1)):
        parede(eixo, onde - para * 0.05, de, ate, -0.15, alto, 0.1, "branco")
        tabuas(eixo, onde, de, ate, -0.1, alto, para, cor, passo=0.2)
    meio, meia = z, lz / 2
    for onde, para in ((x0, -1), (x1, 1)):
        tabuas("z", onde, 0, 0, alto, alto + subida, para, cor, passo=0.2,
               topo=lambda y: (meio - meia * (1 - (y - alto) / (subida * 0.9)), meio + meia * (1 - (y - alto) / (subida * 0.9))))
        cantos = [(onde, alto - 0.05, z0), (onde, alto - 0.05, z1), (onde, alto + subida * 0.9, meio)]
        plano(cantos if para < 0 else cantos[::-1], cor)
        for c in (meio - lz * 0.27, meio + lz * 0.12):
            janela("z", onde, para, c, c + 1.3, 0.85, 2.05)
        caixa(min(onde, onde + para * 0.05), max(onde, onde + para * 0.05), -0.1, 1.95, meio - 0.75, meio + 0.15, "porta", 0.01)
        moldura("z", onde, para, meio - 0.75, meio + 0.15, -0.1, 1.95, grossura=0.07)
    for onde, para in ((z0, -1), (z1, 1)):
        for c in (x - lx * 0.33, x - lx * 0.05, x + lx * 0.22):
            janela("x", onde, para, c, c + 1.3, 0.85, 2.05)
    telhado(x0 - 0.35, x1 + 0.35, z0 - 0.4, z1 + 0.4, alto - 0.05, subida, telha)


# ---------------------------------------------------------------- gravação

def gravar(grupo, pasta=SAIDA, luz=None):
    objetos = grupo.criar_objetos()
    bpy.ops.object.select_all(action="DESELECT")
    for objeto in objetos:
        objeto.select_set(True)
    if luz:
        luz(objetos)
    os.makedirs(pasta, exist_ok=True)
    arquivo = os.path.join(pasta, grupo.nome + ".gltf")
    bpy.ops.export_scene.gltf(filepath=arquivo, export_format="GLTF_SEPARATE", use_selection=True, export_apply=True,
                              export_materials="EXPORT", export_image_format="NONE", export_animations=False, export_yup=True)
    _ligar_texturas(arquivo)
    triangulos = sum(len(p.vertices) - 2 for o in objetos for p in o.data.polygons)
    print("GRAVADO", grupo.nome, triangulos, "triangulos", os.path.getsize(arquivo.replace(".gltf", ".bin")) // 1024, "KB")
    for objeto in objetos:
        bpy.data.objects.remove(objeto)


def _ligar_texturas(arquivo):
    with open(arquivo) as f:
        dados = json.load(f)
    dados.pop("images", None)
    dados.pop("textures", None)
    imagens, texturas = [], []

    def textura(caminho, pasta=os.path.join(RAIZ, "arte", "texturas")):
        uri = os.path.relpath(os.path.join(pasta, caminho), os.path.dirname(arquivo)).replace("\\", "/")
        if uri not in imagens:
            imagens.append(uri)
            texturas.append({"sampler": 0, "source": len(imagens) - 1})
        return {"index": imagens.index(uri)}
    for i, material in enumerate(dados.get("materials", [])):
        com_luz = material["name"].endswith("_COM_LUZ")
        nome = material["name"].removesuffix("_COM_LUZ")
        ficha = MATERIAIS[nome]
        cor = list(ficha[2]) + ([1.0] if len(ficha[2]) == 3 else [])
        pbr = {"baseColorFactor": cor}
        novo = {"name": material["name"], "pbrMetallicRoughness": pbr}
        if ficha[0] == "FOLHAS":
            pbr.update(baseColorTexture=textura("folhas_cor.png"), metallicFactor=0.0, roughnessFactor=0.75)
            novo.update(alphaMode="MASK", alphaCutoff=0.4, doubleSided=True)
        elif ficha[0]:
            pbr["baseColorTexture"] = textura(ficha[0] + "_cor.jpg")
            pbr["metallicRoughnessTexture"] = textura(ficha[0] + "_arm.jpg")
            pbr["metallicFactor"] = 0.0
            novo["normalTexture"] = textura(ficha[0] + "_relevo.jpg")
            if nome in ("xadrez", "grama", "grama_clara"):
                novo["doubleSided"] = nome == "xadrez"
        else:
            pbr.update(roughnessFactor=ficha[1], metallicFactor=ficha[3])
            if len(ficha[2]) == 4:
                novo["alphaMode"] = "BLEND"
            if nome == "lampada":
                novo["emissiveFactor"] = [1.0, 0.86, 0.62]
        if com_luz:
            novo["occlusionTexture"] = dict(textura(LUZ, os.path.dirname(arquivo)), texCoord=1)
        dados["materials"][i] = novo
    if imagens:
        dados["images"] = [{"uri": u} for u in imagens]
        dados["textures"] = texturas
        dados["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    with open(arquivo, "w") as f:
        json.dump(dados, f, separators=(",", ":"))


def preparar_luz(objetos):
    """Segundo mapa de texturas da cozinha, onde fica a luz indireta. Com --luz, calcula essa luz."""
    fixos = [o for o in objetos if o.name in COM_LUZ]
    for objeto in fixos:
        bpy.context.view_layer.objects.active = objeto
        bpy.ops.object.modifier_apply(modifier="normais")
        for vaga in objeto.material_slots:
            nome = vaga.material.name + "_COM_LUZ"
            vaga.material = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
        objeto.data.uv_layers.new(name="luz")
        objeto.data.uv_layers["luz"].active = True
    bpy.ops.object.select_all(action="DESELECT")
    for objeto in fixos:
        objeto.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0015, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    if "--luz" in sys.argv:
        _calcular_luz(objetos, fixos)
    for objeto in objetos:
        if objeto in fixos:
            objeto.data.uv_layers["UVMap"].active = True
        objeto.select_set(True)


def _pontos_de_dentro(fixos):
    centro = ponto(0, 1.3, 0)
    pontos = []
    for objeto in fixos:
        mapa = objeto.data.uv_layers["luz"].data
        for face in objeto.data.polygons:
            c = face.center
            if face.area > 0.3 and abs(c.x) < 3.51 and abs(c.y) < 3.01 and -0.01 < c.z < 2.61 and face.normal.dot(centro - c) > 0.05:
                uv = sum((mapa[i].uv for i in face.loop_indices), Vector((0, 0))) / len(face.loop_indices)
                pontos.append((int(uv.y * LADO_DA_LUZ), int(uv.x * LADO_DA_LUZ)))
    return pontos


def _mascara(fixos):
    """Número da face que ocupa cada ponto da imagem, ou -1. As faces daqui são todas retangulares."""
    dono = np.full((LADO_DA_LUZ, LADO_DA_LUZ), -1, dtype=np.int32)
    conta = 0
    for objeto in fixos:
        mapa = objeto.data.uv_layers["luz"].data
        for face in objeto.data.polygons:
            uvs = np.array([mapa[i].uv for i in face.loop_indices]) * LADO_DA_LUZ
            (u0, v0), (u1, v1) = np.floor(uvs.min(axis=0)).astype(int), np.ceil(uvs.max(axis=0)).astype(int)
            dono[max(v0, 0):v1, max(u0, 0):u1] = conta
            conta += 1
    return dono


def _alisar(luz, dono, raio=5):
    """Média dos vizinhos da mesma face: tira o chuvisco sem misturar superfícies diferentes."""
    total, peso = np.zeros_like(luz), np.zeros_like(luz)
    for dy in range(-raio, raio + 1):
        for dx in range(-raio, raio + 1):
            igual = np.roll(dono, (dy, dx), (0, 1)) == dono
            forca = math.exp(-(dx * dx + dy * dy) / (raio * raio / 2)) * igual
            total += np.roll(luz, (dy, dx), (0, 1)) * forca
            peso += forca
    return total / peso


def _calcular_luz(objetos, fixos):
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.samples = 96
    cena.cycles.max_bounces = 6
    imagem = bpy.data.images.new("luz", LADO_DA_LUZ, LADO_DA_LUZ, float_buffer=True, is_data=True)
    for material in bpy.data.materials:
        ficha = MATERIAIS[material.name.removesuffix("_COM_LUZ")]
        material.use_nodes = True
        nos = material.node_tree.nodes
        nos.clear()
        fim = nos.new("ShaderNodeOutputMaterial")
        difuso = nos.new("ShaderNodeBsdfDiffuse")
        claro = 0.65 if ficha[0] else 0.9
        if ficha[0] in ("old_wooden_floor_01", "walnut_veneer", "stair_planks"):
            claro = 0.3
        difuso.inputs["Color"].default_value = [c * claro for c in ficha[2][:3]] + [1]
        material.node_tree.links.new(difuso.outputs[0], fim.inputs[0])
        alvo = nos.new("ShaderNodeTexImage")
        alvo.image = imagem
        nos.active = alvo
    # Vidros e luminária não podem fazer sombra; a porta fica fechada.
    for objeto in objetos:
        if objeto.name.split(".")[0] in ("vidros", "luminaria"):
            objeto.hide_render = True
    _grupo_da_porta = porta()
    folhas = _grupo_da_porta.criar_objetos()
    for folha in folhas:
        folha.location = ponto(3.575, 0, PORTA[0])
        for vaga in folha.material_slots:
            vaga.material = fixos[0].material_slots[0].material
    # A claridade do céu é uma placa de luz do tamanho da janela, virada para dentro.
    ceu = bpy.data.objects.new("ceu", bpy.data.lights.new("ceu", "AREA"))
    ceu.data.shape = "RECTANGLE"
    ceu.data.size, ceu.data.size_y = JANELA[1] - JANELA[0], JANELA[3] - JANELA[2]
    ceu.location = ponto((JANELA[0] + JANELA[1]) / 2, (JANELA[2] + JANELA[3]) / 2, -3.16)
    ceu.rotation_euler = (math.radians(-90), 0, 0)
    cena.collection.objects.link(ceu)
    lampada = bpy.data.objects.new("lampada", bpy.data.lights.new("lampada", "POINT"))
    lampada.data.shadow_soft_size = 0.12
    lampada.location = ponto(0, 2.28, 0.2)
    cena.collection.objects.link(lampada)
    cena.render.bake.margin = 6
    soma = None
    # O céu entra pela janela, direta e refletida. Da lâmpada, só o que reflete: a luz direta é do Godot.
    for do_ceu, da_lampada, passes in ((60.0, 0.0, {"DIRECT", "INDIRECT"}), (0.0, 60.0, {"INDIRECT"})):
        ceu.data.energy = do_ceu
        lampada.data.energy = da_lampada
        bpy.ops.object.select_all(action="DESELECT")
        for objeto in fixos:
            objeto.select_set(True)
        bpy.context.view_layer.objects.active = fixos[0]
        bpy.ops.object.bake(type="DIFFUSE", pass_filter=passes, use_clear=True)
        parte = np.array(imagem.pixels[:], dtype=np.float32).reshape(LADO_DA_LUZ, LADO_DA_LUZ, 4)[..., :3].mean(axis=2)
        # Mede a luz no meio das superfícies grandes de dentro, para as duas partes valerem o mesmo.
        meio = np.median([parte[linha - 1:linha + 2, coluna - 1:coluna + 2].mean() for linha, coluna in _pontos_de_dentro(fixos)])
        print("LUZ", sorted(passes), meio)
        parte = parte / meio
        soma = parte if soma is None else soma + parte
    soma = np.clip(1.0 - np.exp(-soma / 2 * 0.9), 0.02, 1.0)
    soma = _alisar(soma, _mascara(fixos))
    saida = bpy.data.images.new("saida", LADO_DA_LUZ, LADO_DA_LUZ, is_data=True)
    saida.pixels = np.dstack([soma, soma, soma, np.ones_like(soma)]).ravel().tolist()
    saida.filepath_raw = os.path.join(SAIDA, LUZ)
    saida.file_format = "PNG"
    saida.save()
    for objeto in folhas + [lampada, ceu]:
        bpy.data.objects.remove(objeto)


def principal():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for modelo in (cozinha, porta, prato, prato_de_raphael, caneca, copo, talheres, jogo_americano, guardanapo, quintal):
        sorte.seed(modelo.__name__)
        gravar(modelo(), luz=preparar_luz if modelo is cozinha else None)


if __name__ == "__main__":
    principal()
