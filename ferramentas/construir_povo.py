"""Modela o povo da Roma antiga (cena S1B, o mercado) e grava arte/modelos/personagens/povo/*.glb.

Usa a mesma base humana CC0 do MakeHuman, o mesmo esqueleto e as mesmas expressões de construir_soldados.py.
Aqui entram os corpos de mulher, de velho e de criança e a roupa civil: túnica até o joelho ou até o tornozelo,
sem a fivela que marcava o soldado, sapato baixo, avental, manto e o véu. O caimento do véu é calculado pelo
simulador de panos do Blender, com a pessoa de pé.

Precisa de: pip install bpy numpy pillow (Python 3.13).
Uso: python ferramentas/construir_povo.py PASTA_DO_MPFB2 [variante ...]"""
import math
import os
import sys

import bpy
import numpy as np
from PIL import Image

import construir_soldados as base
from construir_soldados import (ALTURA_DO_CINTO, JOELHO, NUMERO, OSSOS, Arquivo, Base, Corpo, Malha, OLHOS_ABERTOS,
                                Rosto, convexo, faixa, gola, juntar, manto, olhos, pele, pelo, por_expressoes,
                                raio_do_tronco, ruido, saia, suave, tira, tunica)

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "personagens", "povo")
TAMANHO = 1.6  # metros, para o pano cair com o peso certo

VARIANTES = {
    "homem_a": {"etnia": {"caucasian": 1.0}, "velho": 0.12, "musculo": 0.55, "peso": 0.42, "camadas": 7, "barba": 0.0075, "cabelo": 0.013, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-oval": 0.4, "nose/nose-hump-incr": 0.5, "cheek/l-cheek-bones-incr": 0.3, "cheek/r-cheek-bones-incr": 0.3}},
    "homem_b": {"etnia": {"caucasian": 0.85, "african": 0.15}, "velho": 0.45, "musculo": 0.5, "peso": 0.86, "camadas": 7, "barba": 0.0105, "cabelo": 0.009, "calvo": 0.006,
        "formas": {**OLHOS_ABERTOS, "head/head-round": 0.6, "head/head-fat-incr": 0.35, "nose/nose-scale-horiz-incr": 0.5, "nose/nose-width3-incr": 0.4}},
    "homem_c": {"etnia": {"caucasian": 0.35, "african": 0.65}, "velho": 0.2, "musculo": 0.72, "peso": 0.5, "camadas": 7, "barba": 0.006, "cabelo": 0.0075, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-square": 0.35, "chin/chin-width-incr": 0.4}},
    "velho": {"etnia": {"caucasian": 1.0}, "velho": 0.95, "musculo": 0.4, "peso": 0.36, "camadas": 9, "barba": 0.019, "cabelo": 0.011, "calvo": 0.012,
        "formas": {"head/head-rectangular": 0.5, "nose/nose-hump-incr": 0.5, "nose/nose-scale-vert-incr": 0.3, "cheek/l-cheek-bones-incr": 0.7, "cheek/r-cheek-bones-incr": 0.7}},
    "mulher_a": {"sexo": "female", "etnia": {"caucasian": 1.0}, "velho": 0.06, "musculo": 0.4, "peso": 0.42, "camadas": 7, "cabelo": 0.009, "calvo": 0.0, "avental": False,
        "formas": {"head/head-oval": 0.6}},
    "mulher_b": {"sexo": "female", "etnia": {"caucasian": 0.9, "african": 0.1}, "velho": 0.4, "musculo": 0.5, "peso": 0.74, "camadas": 7, "cabelo": 0.009, "calvo": 0.0,
        "formas": {"head/head-round": 0.45, "head/head-fat-incr": 0.15, "nose/nose-hump-incr": 0.3}},
    "mulher_c": {"sexo": "female", "etnia": {"caucasian": 0.4, "african": 0.6}, "velho": 0.15, "musculo": 0.5, "peso": 0.5, "camadas": 7, "cabelo": 0.009, "calvo": 0.0,
        "formas": {"head/head-oval": 0.3}},
    "velha": {"sexo": "female", "etnia": {"caucasian": 1.0}, "velho": 1.0, "musculo": 0.3, "peso": 0.55, "camadas": 7, "cabelo": 0.008, "calvo": 0.003,
        "formas": {"nose/nose-hump-incr": 0.5, "nose/nose-scale-vert-incr": 0.25, "cheek/l-cheek-bones-incr": 0.5, "cheek/r-cheek-bones-incr": 0.5}},
    "menino": {"crianca": True, "etnia": {"caucasian": 0.9, "african": 0.1}, "velho": 0.0, "musculo": 0.5, "peso": 0.42, "camadas": 7, "cabelo": 0.017, "calvo": 0.0,
        "formas": {}},
    "menina": {"crianca": True, "sexo": "female", "etnia": {"caucasian": 1.0}, "velho": 0.0, "musculo": 0.5, "peso": 0.42, "camadas": 7, "cabelo": 0.009, "calvo": 0.0,
        "formas": {"head/head-round": 0.4}},
}
# Os dois imperadores: os mesmos corpos, com a túnica até o tornozelo.
VARIANTES["diocleciano"] = {**VARIANTES["homem_b"], "longa": True}
VARIANTES["maximiano"] = {**VARIANTES["homem_c"], "longa": True}


# ---------------------------------------------------------------- roupa

def saia_longa(corpo, barra=0.045):
    """Do cinto ao tornozelo. Acompanha a coxa em cima e a canela embaixo."""
    colunas, linhas = 97, 34
    theta = np.linspace(-math.pi, math.pi, colunas)
    s = np.linspace(0, 1, linhas) ** 0.92
    fechar = lambda r: np.append(r, r[0])
    t = theta[:-1]
    cintura = fechar(convexo(t, raio_do_tronco(corpo, ALTURA_DO_CINTO, t, 0.006)))
    quadris = fechar(convexo(t, np.maximum(raio_do_tronco(corpo, 0.47, t, 0.014), raio_do_tronco(corpo, 0.5, t, 0.012))))
    grade = np.zeros((linhas, colunas, 3))
    pesos = np.zeros((linhas, colunas, len(OSSOS)))
    pregas = np.sin(theta * 13 + 0.9 * np.sin(theta * 3 + 1)) * 0.6 + np.sin(theta * 22 + 2 * np.sin(theta * 2)) * 0.4
    for i, a in enumerate(s):
        y = ALTURA_DO_CINTO + 0.004 + (barra - ALTURA_DO_CINTO) * a
        r = cintura + (quadris - cintura) * suave(0, 0.15, a) + 0.02 * suave(0.15, 1, a) + pregas * (0.0015 + 0.0095 * suave(0, 0.7, a))
        grade[i] = np.stack([np.sin(theta) * r, y + 0.003 * pregas * a, -np.cos(theta) * r * (1.03 + 0.12 * a)], -1)
        coxa = 0.86 * suave(0.02, 0.42, a)
        canela = suave(JOELHO + 0.05, JOELHO - 0.07, y)
        direita = suave(-0.05, 0.05, grade[i, :, 0])
        for lado, parte in (("D", direita), ("E", 1 - direita)):
            pesos[i, :, NUMERO["Coxa" + lado]] = coxa * parte * (1 - canela)
            pesos[i, :, NUMERO["Joelho" + lado]] = coxa * parte * canela
        pesos[i, :, 0] = 1 - coxa
    uv = np.stack([np.broadcast_to(theta * 0.13 * 1.75, (linhas, colunas)), grade[:, :, 1] * 1.75], -1)
    m = tira(grade, pesos, uv, True, grade[:, :, :2].copy())
    a = (ALTURA_DO_CINTO - m.v[:, 1]) / (ALTURA_DO_CINTO - barra)
    fundo = np.broadcast_to(pregas, (linhas, colunas)).reshape(-1)
    m.cor = np.stack([np.clip(0.68 + 0.38 * fundo * suave(0, 0.3, a), 0, 1), np.zeros(len(m.v)), np.clip(a, 0, 1)], 1)
    return m


def avental(corpo, saia_):
    """Pano amarrado na cintura, por cima da saia."""
    colunas, linhas = 41, 22
    theta = np.linspace(-1.02, 1.02, colunas)
    alto, baixo = ALTURA_DO_CINTO + 0.012, 0.27
    fora = np.arctan2(saia_.v[:, 0], -saia_.v[:, 2])
    raio = np.hypot(saia_.v[:, 0], saia_.v[:, 2])
    grade = np.zeros((linhas, colunas, 3))
    pesos = np.zeros((linhas, colunas, len(OSSOS)))
    for i, a in enumerate(np.linspace(0, 1, linhas)):
        y = alto + (baixo - alto) * a
        perto = np.abs(saia_.v[:, 1] - min(y, ALTURA_DO_CINTO)) < 0.02
        # O avental apoia nas cristas da saia.
        r = np.array([raio[perto & (np.abs(fora - t) < 0.13)].max() for t in theta])
        r = np.convolve(np.pad(r, 3, "edge"), np.ones(7) / 7, "valid") + 0.0045 + 0.004 * a + 0.004 * a * np.sin(theta * 9)
        grade[i] = np.stack([np.sin(theta) * r, np.full(colunas, y), -np.cos(theta) * r], -1)
        peso = 0.82 * suave(0.03, 0.75, a)
        direita = suave(-0.045, 0.045, grade[i, :, 0])
        pesos[i, :, NUMERO["CoxaD"]], pesos[i, :, NUMERO["CoxaE"]], pesos[i, :, 0] = peso * direita, peso * (1 - direita), 1 - peso
    uv = np.stack([np.broadcast_to(theta * 0.13 * 1.75, (linhas, colunas)), grade[:, :, 1] * 1.75], -1)
    m = tira(grade, pesos, uv, False, grade[:, :, :2].copy())
    a = (alto - m.v[:, 1]) / (alto - baixo)
    m.cor = np.stack([0.66 + 0.14 * np.sin(np.arctan2(m.v[:, 0], -m.v[:, 2]) * 9) * a, np.zeros(len(m.v)), np.clip(a, 0, 1) * 0.9], 1)
    cos, _ = faixa(corpo, ALTURA_DO_CINTO + 0.004, 0.007, 0.0185)
    cos.uv2 = np.broadcast_to([0.0, 0.53], cos.uv.shape).copy()
    cos.cor = np.tile([0.7, 0, 0], (len(cos.v), 1)).astype(float)
    return juntar([m, cos])


def sapatos(corpo, ate=0.062):
    """Sapato baixo de couro, com a sola."""
    f, v = corpo.base.faces["helper-tights"], corpo.v
    perna = corpo.pesos[:, [NUMERO[o] for o in ("JoelhoE", "PeE", "JoelhoD", "PeD")]].sum(1) > 0.4
    m = Malha.da_base(corpo, f[(perna & (v[:, 1] < ate))[f[:, :, 0]].all(1)])
    m.alisar(2, 0.4, m.bordas())
    m.dividir()
    m.alisar(1, 0.5, m.bordas())
    a = m.v[:, 1]
    m.v = m.v + m.normais() * (0.0062 + 0.0012 * ruido(m.v * 21, 7) + 0.0025 * suave(ate - 0.016, ate - 0.004, a))[:, None]
    m.v[:, 1] = np.maximum(m.v[:, 1], 0.0)
    c = m.v[m.f]
    m.uv = np.stack([(np.abs(c[:, :, 0]) + c[:, :, 2]) * 1.75, c[:, :, 1] * 1.75], -1)
    return m


def canelas(corpo, ate):
    f, v = corpo.base.faces["body"], corpo.v
    perna = corpo.pesos[:, [NUMERO[o] for o in ("CoxaE", "JoelhoE", "PeE", "CoxaD", "JoelhoD", "PeD")]].sum(1) > 0.5
    serve = perna & (v[:, 1] < ate) & (v[:, 1] > 0.04)
    return Malha.da_base(corpo, f[serve[f[:, :, 0]].any(1) & perna[f[:, :, 0]].all(1)])


def coque(rosto, corpo):
    """Trança enrolada e presa atrás da cabeça, em camadas de fios."""
    cab = corpo.v[np.unique(corpo.base.faces["body"][:, :, 0])]
    cab = cab[(np.abs(cab[:, 1] - rosto.olho[1] - 0.012) < 0.02) & (cab[:, 1] > 0.88)]
    centro = np.array([0, rosto.olho[1] + 0.012, cab[:, 2].max() + 0.008])
    t, u = np.meshgrid(np.linspace(0, math.tau, 41), np.linspace(0, math.tau, 11))
    partes = []
    for volta, (raio, grosso, z) in enumerate(((0.0235, 0.0115, 0.0), (0.0095, 0.0105, 0.008))):
        for k in range(7):
            h = (k + 0.6) / 7
            # Os gomos da trança.
            g = grosso * (0.86 + 0.14 * np.abs(np.sin(t * (7 if volta == 0 else 4) + u))) + 0.0035 * h
            grade = np.stack([centro[0] + np.cos(t) * (raio + g * np.cos(u)), centro[1] + np.sin(t) * (raio + g * np.cos(u)), centro[2] + z + g * np.sin(u)], -1)
            m = tira(grade, base.so("Cabeca", grade.shape[:2]), np.stack([t * raio * 2.2, u * grosso * 2.2], -1))
            c = m.v[m.f]
            n = np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1])
            if n[c.mean(1)[:, 2].argmax()][2] < 0:
                m.f, m.uv = m.f[:, ::-1], m.uv[:, ::-1]
            m.cor = np.stack([np.full(len(m.v), h), np.ones(len(m.v)), np.zeros(len(m.v))], 1)
            partes.append(m)
    return juntar(partes)


def veu(corpo, rosto, semente=0):
    """Pano comprido posto na cabeça. Cai pelos ombros e pelas costas, calculado pelo simulador do Blender."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena = bpy.context.scene
    para_blender = lambda p: np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1) * TAMANHO

    def objeto(nome, v, f):
        malha = bpy.data.meshes.new(nome)
        malha.from_pydata(para_blender(v).tolist(), [], [list(dict.fromkeys(q)) for q in f.tolist()])
        o = bpy.data.objects.new(nome, malha)
        cena.collection.objects.link(o)
        return o
    corpo_so = Malha.da_base(corpo, corpo.base.faces["body"])
    pano = tunica(corpo)
    for nome, m, folga in (("pele", corpo_so, 0.0035), ("tunica", pano, 0.002), ("saia", saia_longa(corpo), 0.002), ("coque", coque(rosto, corpo), 0.001)):
        o = objeto(nome, m.v + m.normais() * folga, m.f)
        o.modifiers.new("Collision", "COLLISION")
        o.collision.thickness_outer = 0.004
        o.collision.cloth_friction = 22
        o.collision.damping = 0.6
    largura, comprido = 0.92, 0.74
    colunas, linhas = 91, 74
    u, w = np.meshgrid(np.linspace(-0.5, 0.5, colunas), np.linspace(0, 1, linhas))
    topo = corpo.v[np.unique(corpo.base.faces["body"][:, :, 0])][:, 1].max()
    linha = corpo.v[np.unique(corpo.base.faces["body"][:, :, 0])]
    frente = linha[(np.abs(linha[:, 0]) < 0.006) & (linha[:, 1] > rosto.olho[1] + 0.052)][:, 2].min()
    z0 = frente + 0.012
    r = np.random.default_rng(semente)
    # As pontas já descem pelos lados do rosto, com ondas que viram pregas.
    x = u * largura * 0.72 + 0.01 * r.uniform(-1, 1)
    # Começa já dobrado por cima da cabeça, para cair depressa.
    y = topo + 0.012 - 0.95 * np.maximum(np.abs(x) - 0.045, 0) + 0.0015 * r.normal(size=x.shape)
    v = np.stack([x, y, z0 + w * comprido + 0.012 * np.sin(u * 34 + 1) * np.minimum(np.abs(u) * 5, 1)], -1).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(linhas - 1), np.arange(colunas - 1), indexing="ij")
    k = (i * colunas + j).reshape(-1)
    f = np.stack([k, k + 1, k + colunas + 1, k + colunas], 1)
    o = objeto("veu", v, f)
    presos = o.vertex_groups.new(name="preso")
    presos.add([int(a) for a in np.flatnonzero((np.abs(v[:, 0]) < 0.022) & (v[:, 2] < z0 + 0.012))], 1.0, "REPLACE")
    c = o.modifiers.new("Cloth", "CLOTH")
    s = c.settings
    s.quality, s.mass, s.air_damping = 10, 0.45, 1.0
    s.tension_stiffness = s.compression_stiffness = 9
    s.shear_stiffness, s.bending_stiffness = 1.5, 0.04
    s.tension_damping = s.compression_damping = s.shear_damping = 5
    s.bending_damping = 0.4
    s.vertex_group_mass = "preso"
    c.collision_settings.collision_quality = 4
    c.collision_settings.distance_min = 0.004
    c.collision_settings.use_self_collision = True
    c.collision_settings.self_distance_min = 0.004
    c.point_cache.frame_end = 170
    cena.frame_end = 170
    for quadro in range(1, 171):
        cena.frame_set(quadro)
    pronto = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    q = np.array([p.co for p in pronto.vertices]) / TAMANHO
    v = np.stack([q[:, 0], q[:, 2], -q[:, 1]], 1).reshape(linhas, colunas, 3)
    # Tira os dentes que o simulador deixa, sobretudo nas bordas.
    for volta in range(12):
        novo = v.copy()
        novo[0, 1:-1] += 0.5 * ((v[0, :-2] + v[0, 2:]) / 2 - v[0, 1:-1])
        novo[-1, 1:-1] += 0.5 * ((v[-1, :-2] + v[-1, 2:]) / 2 - v[-1, 1:-1])
        for lado in (0, -1):
            novo[1:-1, lado] += 0.5 * ((v[:-2, lado] + v[2:, lado]) / 2 - v[1:-1, lado])
        if volta < 3:
            novo[1:-1, 1:-1] += 0.5 * ((v[:-2, 1:-1] + v[2:, 1:-1] + v[1:-1, :-2] + v[1:-1, 2:]) / 4 - v[1:-1, 1:-1])
        v = novo
    v = v.reshape(-1, 3)
    # Pesos: a cabeça leva a parte de cima, e o resto segue o corpo mais próximo.
    alvo = np.concatenate([corpo_so.v, pano.v])
    dele = np.concatenate([corpo_so.w, pano.w])
    pesos = np.zeros((len(v), len(OSSOS)))
    for a in range(0, len(v), 400):
        d = ((v[a:a + 400, None] - alvo[None]) ** 2).sum(2)
        perto = np.argpartition(d, 12, 1)[:, :12]
        g = 1 / (np.take_along_axis(d, perto, 1) + 1e-5)
        pesos[a:a + 400] = (dele[perto] * g[..., None]).sum(1) / g.sum(1)[:, None]
    grade = pesos.reshape(linhas, colunas, -1)
    for _ in range(14):
        b = np.pad(grade, ((1, 1), (1, 1), (0, 0)), "edge")
        grade = (b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:] + 2 * grade) / 6
    pesos = grade.reshape(-1, len(OSSOS))
    na_cabeca = suave(0.835, 0.895, v[:, 1])
    pesos[:, NUMERO["Cabeca"]] = 0
    # O antebraço passa por baixo do pano sem levar tudo com ele.
    for L in "ED":
        do_braco = pesos[:, NUMERO["Braco" + L]] + pesos[:, NUMERO["Cotovelo" + L]]
        pesos[:, NUMERO["Braco" + L]] = 0.62 * do_braco
        pesos[:, 0] += 0.38 * do_braco
        pesos[:, NUMERO["Cotovelo" + L]] = 0
        pesos[:, NUMERO["Coxa" + L]] *= 0.5
        pesos[:, NUMERO["Joelho" + L]] = 0
    pesos[:, 0] += 1e-4
    pesos *= ((1 - na_cabeca) / pesos.sum(1))[:, None]
    pesos[:, NUMERO["Cabeca"]] = na_cabeca
    uv = np.stack([u * largura * 1.75, -w * comprido * 1.75], -1)
    m = tira(v.reshape(linhas, colunas, 3), pesos.reshape(linhas, colunas, -1), uv, False, np.stack([u, w], -1))
    n = m.normais()
    # Fundo das dobras: onde a superfície é côncava.
    vg = m.v.reshape(linhas, colunas, 3)
    b = np.pad(vg, ((3, 3), (3, 3), (0, 0)), "edge")
    media = (b[:-6, 3:-3] + b[6:, 3:-3] + b[3:-3, :-6] + b[3:-3, 6:]) / 4
    curva = ((vg - media).reshape(-1, 3) * n).sum(1)
    borda = np.maximum(np.abs(u) * 2, np.abs(w * 2 - 1)).reshape(-1)
    m.cor = np.stack([np.clip(0.66 + curva * 40, 0.1, 1), np.zeros(len(m.v)), suave(0.955, 0.965, borda) * suave(1.0, 0.985, borda)], 1)
    return m


# ---------------------------------------------------------------- pessoas

def pessoa(humana, nome):
    ficha = VARIANTES[nome]
    mulher = ficha.get("sexo") == "female"
    crianca = ficha.get("crianca", False)
    cru = humana.montar(ficha)
    corpo = Corpo(humana, cru)
    rosto = Rosto(corpo)
    deltas = {}
    for expressao, formas in base.EXPRESSOES.items():
        deltas[expressao] = corpo.transformar(cru + sum(a * humana.forma(n) for n, a in formas.items())) - corpo.v
    a = Arquivo()
    da_pele = "pele_lisa" if mulher or crianca else "pele"
    cabeca, maos = pele(corpo)
    dentes = juntar([Malha.da_base(corpo, humana.faces["helper-upper-teeth"]), Malha.da_base(corpo, humana.faces["helper-lower-teeth"])])
    partes = [(da_pele, cabeca), ("olho", olhos(corpo)), ("dente", dentes), ("lingua", Malha.da_base(corpo, humana.faces["helper-tongue"]))]
    por_expressoes(partes, deltas)
    tris = a.malha("Rosto", partes)

    def para_a_frente(p):
        d = np.stack([p[:, 0] * 4, np.full(len(p), -0.5), np.where(p[:, 1] > rosto.olho[1] + 0.03, -1.0, 0.3)], 1)
        return d / np.linalg.norm(d, axis=1)[:, None]

    def para_tras(p):
        return np.tile([0, 0.1, 1.0], (len(p), 1))
    fios = pelo(corpo, lambda p: rosto.cabelo(p, ficha["calvo"]), rosto.altura_do_cabelo if not mulher else (lambda p: np.full(len(p), 0.8)), ficha["cabelo"], ficha["camadas"], para_tras if mulher else para_a_frente)
    tris += a.malha("Cabelo", [("cabelo", fios)])
    if mulher:
        tris += a.malha("Coque", [("cabelo", coque(rosto, corpo))])
    elif not crianca:
        barba = [("cabelo", pelo(corpo, rosto.barba, rosto.altura_da_barba, ficha["barba"], ficha["camadas"], lambda p: np.tile([0, -1.0, -0.2], (len(p), 1))))]
        por_expressoes(barba, deltas)
        tris += a.malha("Barba", barba)
    pano = tunica(corpo)
    de_baixo = saia_longa(corpo) if mulher or ficha.get("longa") else saia(corpo, 0.25)
    cordao, _ = faixa(corpo, ALTURA_DO_CINTO, 0.005, 0.0125)
    roupa = [("tunica_civil", pano), ("tunica_civil", gola(corpo, pano)), ("tunica_civil", de_baixo), ("corda", cordao)]
    tris += a.malha("Corpo", [(da_pele, maos), (da_pele, canelas(corpo, 0.13 if mulher or ficha.get("longa") else 0.33))] + roupa + [("sapato", sapatos(corpo))])
    if not crianca:
        tris += a.malha("Avental", [("avental", avental(corpo, de_baixo))])
    if mulher:
        tris += a.malha("Veu", [("veu", veu(corpo, rosto, len(nome)))])
    elif not crianca:
        tris += a.malha("Manto", manto(corpo))
    os.makedirs(SAIDA, exist_ok=True)
    caminho = os.path.join(SAIDA, nome + ".glb")
    a.gravar(caminho, "Pessoa")
    print("GRAVADO", nome, tris, "triangulos", os.path.getsize(caminho) // 1024, "KB |", rosto, flush=True)
    return corpo, rosto


def olho_cego():
    """O mesmo olho, com a íris coberta por uma névoa branca."""
    olho = np.asarray(Image.open(os.path.join(base.SAIDA, "olho_cor.png")).convert("RGB"), float) / 255
    lado = len(olho)
    y, x = np.mgrid[0:lado, 0:lado] / (lado - 1) * 2 - 1
    r = np.hypot(x, y)
    nevoa = 0.86 * suave(0.5, 0.36, r)[..., None]
    cor = olho * (1 - nevoa) + np.array([0.62, 0.66, 0.67]) * nevoa
    Image.fromarray((np.clip(cor, 0, 1) * 255).astype("u1")).save(os.path.join(SAIDA, "olho_cego.png"))


def principal():
    humana = Base(sys.argv[1])
    for nome in sys.argv[2:] or list(VARIANTES):
        corpo, rosto = pessoa(humana, nome)
        if nome == "mulher_a":
            base.mapa_da_pele(corpo, rosto, arquivo=os.path.join(SAIDA, "pele_mapa_lisa.png"), com_barba=False)
            olho_cego()


if __name__ == "__main__":
    principal()
