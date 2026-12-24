"""Transforma o modelo de São Sebastião feito pelo Rafael (Artlist, Referencias/sao_sebastiao.glb) em personagem do jogo.

O original é uma peça só, sem ossos e de braços abertos. Aqui ele ganha o mesmo esqueleto dos soldados
(ver construir_soldados.py), os braços descem, o manto vira peça separada, as costas da couraça são feitas
(no original, o manto está colado nelas) e o rosto passa para a cabeça que fala, pisca e muda de expressão.

Precisa de: pip install numpy pillow scipy bpy, e a pasta do MPFB2 (CC0)
Uso: python ferramentas/vestir_sebastiao.py PASTA_DO_MPFB2 sao_sebastiao.glb [tunica]
Com "tunica", só refaz o corpo sem couraça."""
import io
import json
import math
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
from scipy.sparse import coo_matrix, diags
from scipy.sparse.linalg import factorized
from scipy.spatial import cKDTree

import construir_soldados as cs
from construir_soldados import NUMERO, OSSOS, Malha, suave

TEXTURAS = os.path.join(cs.RAIZ, "arte", "texturas", "sebastiao")
TRIANGULOS = 90000
TAMANHO_DA_CABECA = 0.93
OMBRO_DO_MODELO = np.array([0.118, 0.772])
# A couraça é larga: os braços ficam mais para fora que os dos outros soldados. O jogo lê isso no esqueleto.
OMBRO_DE_COURACA = 0.134


# ---------------------------------------------------------------- o modelo original

def abrir(caminho):
    """Devolve pontos, texturas (u, v), triângulos e as três imagens. Altura 1, frente em -Z."""
    b = open(caminho, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, resto = json.loads(b[20:20 + n]), b[28 + n:]

    def leitor(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t, c = {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(resto, t, a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)
    p = j["meshes"][0]["primitives"][0]
    v, uv, f = (leitor(p["attributes"]["POSITION"]).astype(float), leitor(p["attributes"]["TEXCOORD_0"]).astype(float), leitor(p["indices"]).reshape(-1, 3).astype(int))
    k = 1 / (v[:, 1].max() - v[:, 1].min())
    v = np.stack([-v[:, 0] * k, (v[:, 1] - v[:, 1].min()) * k, -v[:, 2] * k - 0.01], 1)
    imagens = {}
    for i in j["images"]:
        w = j["bufferViews"][i["bufferView"]]
        nome = {"texture_normal": "relevo", "texture_diffuse": "cor"}.get(i["name"], "orm")
        imagens[nome] = Image.open(io.BytesIO(resto[w["byteOffset"]:w["byteOffset"] + w["byteLength"]])).convert("RGB")
    return v, uv, f, imagens


def simplificar(v, uv, f, quantos):
    """Junta os pontos repetidos e reduz os triângulos. Devolve pontos, triângulos e textura por canto."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = bpy.data.meshes.new("m")
    m.from_pydata(v.tolist(), [], f.tolist())
    m.uv_layers.new().data.foreach_set("uv", uv[f].reshape(-1))
    o = bpy.data.objects.new("m", m)
    bpy.context.scene.collection.objects.link(o)
    solda = o.modifiers.new("solda", "WELD")
    solda.merge_threshold = 1e-5
    reduz = o.modifiers.new("reduz", "DECIMATE")
    reduz.ratio = quantos / len(f)
    r = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    r.calc_loop_triangles()
    nv = np.zeros(len(r.vertices) * 3)
    r.vertices.foreach_get("co", nv)
    nf, cantos = np.zeros(len(r.loop_triangles) * 3, int), np.zeros(len(r.loop_triangles) * 3, int)
    r.loop_triangles.foreach_get("vertices", nf)
    r.loop_triangles.foreach_get("loops", cantos)
    nuv = np.zeros(len(r.loops) * 2)
    r.uv_layers[0].data.foreach_get("uv", nuv)
    return nv.reshape(-1, 3), nf.reshape(-1, 3), nuv.reshape(-1, 2)[cantos].reshape(-1, 3, 2)


def amostra(imagem, uv):
    a = np.asarray(imagem)
    h, w = a.shape[:2]
    return a[np.clip((uv[..., 1] * h).astype(int), 0, h - 1), np.clip((uv[..., 0] * w).astype(int), 0, w - 1)].astype(float)


def triangulos(v, f, uv, w):
    """Malha do construtor a partir de triângulos (o quarto canto repete o terceiro), só com os pontos usados."""
    usados, novo = np.unique(f, return_inverse=True)
    novo = novo.reshape(-1, 3)
    quatro = [0, 1, 2, 2]
    return Malha(v[usados], novo[:, quatro], w[usados], uv[:, quatro])


def vizinhos(f, n):
    a = np.concatenate([f[:, [k, (k + 1) % f.shape[1]]] for k in range(f.shape[1])])
    a = np.unique(np.sort(a, 1), axis=0)
    a = a[a[:, 0] != a[:, 1]]
    m = coo_matrix((np.ones(len(a)), (a[:, 0], a[:, 1])), (n, n)).tocsr()
    return m + m.T


def media(viz, x, vezes):
    grau = np.maximum(np.asarray(viz.sum(1)).ravel(), 1)
    for _ in range(vezes):
        x = 0.5 * x + 0.5 * ((viz @ x).T / grau).T
    return x


# ---------------------------------------------------------------- corpo

def descer_bracos(v, w):
    """Do braço aberto para o braço ao lado do corpo. Cada ponto gira conforme o quanto é do braço."""
    v = v.copy()
    for lado, osso in ((-1, "BracoE"), (1, "BracoD")):
        a = -lado * w[:, NUMERO[osso]] * math.pi / 2
        d = v[:, :2] - OMBRO_DO_MODELO * [lado, 1]
        c, s = np.cos(a), np.sin(a)
        novo = np.stack([c * d[:, 0] - s * d[:, 1], s * d[:, 0] + c * d[:, 1]], 1)
        # A manga larga do modelo chega mais perto do braço.
        aperta = 1 - 0.2 * w[:, NUMERO[osso]] * suave(0.0, -0.05, novo[:, 1])
        novo[:, 0] *= aperta
        v[:, 2] = np.where(w[:, NUMERO[osso]] > 0, v[:, 2] * aperta, v[:, 2])
        novo += OMBRO_DO_MODELO * [lado, 1] + np.outer(w[:, NUMERO[osso]], [lado * (OMBRO_DE_COURACA - OMBRO_DO_MODELO[0]), 0])
        v[:, :2] = np.where((w[:, NUMERO[osso]] > 0)[:, None], novo, v[:, :2])
    return v


def corpo_e_manto(v, f, uv, cor):
    n = len(v)
    viz = vizinhos(f, n)
    tom = amostra(cor, uv.mean(1))
    azul_da_face = (tom[:, 2] > tom[:, 0] + 8).astype(float)
    soma, quantas = np.zeros(n), np.zeros(n)
    pele_da_face = ((tom[:, 0] > 150) & (tom[:, 1] > 95) & (tom[:, 0] > tom[:, 2] + 25)).astype(float)
    da_pele = np.zeros(n)
    for k in range(3):
        np.add.at(soma, f[:, k], azul_da_face)
        np.add.at(quantas, f[:, k], 1)
        np.add.at(da_pele, f[:, k], pele_da_face)
    x, y, z = v.T
    azul = media(viz, soma / np.maximum(quantas, 1), 6)
    # As costas do pescoço para baixo são manto, mesmo onde a imagem veio desbotada.
    azul[(z > 0.055) & (y < 0.86) & (y > 0.42) & (np.abs(x) < 0.16)] = 1
    azul[(y > 0.86) | (np.abs(x) > 0.27)] = 0
    pele = media(viz, da_pele / np.maximum(quantas, 1), 3) > 0.5
    azul_f = azul[f].mean(1) > 0.5
    cy, cx = v[f][:, :, 1].mean(1), v[f][:, :, 0].mean(1)

    # As tiras de couro abrem menos, para caberem as mãos ao lado.
    solto = v
    v = v.copy()
    v[:, 0] *= np.where(y > 0.318, 1 - 0.13 * suave(0.60, 0.50, y), 1)
    x = v[:, 0]

    # Pesos do corpo
    w = np.zeros((n, len(OSSOS)))
    braco = suave(0.098, 0.138, np.abs(x)) * (y > 0.66)
    w[:, NUMERO["BracoE"]], w[:, NUMERO["BracoD"]] = braco * (x < 0), braco * (x > 0)
    perna = (y < 0.322) | (pele & (y < 0.5))
    direita = suave(-0.006, 0.006, x)
    joelho, pe = suave(0.262, 0.222, y), suave(0.06, 0.04, y)
    a = np.clip((0.53 - y) / (0.53 - 0.325), 0, 1)
    pano = 0.8 * suave(0.05, 0.95, a)
    lado_do_pano = suave(-0.045, 0.045, x)
    for lado, qual, dela in (("E", 1 - direita, 1 - lado_do_pano), ("D", direita, lado_do_pano)):
        w[:, NUMERO["Coxa" + lado]] = np.where(perna, qual * (1 - joelho), pano * dela * (1 - braco))
        w[:, NUMERO["Joelho" + lado]] = np.where(perna, qual * joelho * (1 - pe), 0)
        w[:, NUMERO["Pe" + lado]] = np.where(perna, qual * pe, 0)
    w[:, 0] = np.maximum(1 - w[:, 1:].sum(1), 0)

    # Manto: do ombro para baixo, passa do tronco para os dois ossos que balançam.
    s = np.clip((0.86 - y) / (0.86 - 0.19), 0, 1)
    w1, w2 = suave(0.14, 0.42, s), suave(0.40, 0.85, s)
    wm = np.zeros_like(w)
    wm[:, 0], wm[:, NUMERO["Manto1"]], wm[:, NUMERO["Manto2"]] = 1 - w1, w1 * (1 - w2), w1 * w2

    colarinho = pele[f].mean(1) > 0.5
    cz = v[f][:, :, 2].mean(1)
    # Ficam de fora o pescoço, a cabeça e os braços nus, que vêm do corpo que se mexe melhor, e os restos do manto colado.
    fora = (cy > 0.847) | ((cy > 0.822) & (cz > -0.018)) | (colarinho & (cy > 0.765) & (np.abs(cx) < 0.1)) | (colarinho & (np.abs(cx) > 0.13) & (cy > 0.6))
    resto = (azul[f].max(1) > 0.35) | ((cz > 0.04) & (cy > 0.335) & (np.abs(cx) < 0.12)) | (tom[:, 2] > tom[:, 0] - 2)
    manto = triangulos(solto, f[azul_f & ~fora], uv[azul_f & ~fora], wm)
    alisar_borda(manto, 12)
    frente = ~azul_f & ~fora & ~(resto & (cy > 0.32))
    # As mangas do original rasgam na axila quando o braço desce; a túnica feita aqui fica no lugar.
    baixou = descer_bracos(v, w)
    lados = lambda p: np.linalg.norm(p[f] - p[np.roll(f, 1, 1)], axis=2).max(1)
    frente &= ~((tom[:, 0] > 2.3 * tom[:, 1]) & (np.abs(cx) > 0.08) & (cy > 0.66)) & ~((lados(baixou) > 3 * lados(v)) & (lados(baixou) > 0.01))
    # As ombreiras também: no lugar delas entram as tiras de ombreiras().
    frente &= ~(w[f][:, :, [NUMERO["BracoE"], NUMERO["BracoD"]]].sum(2).max(1) > 0.45)
    corpo = triangulos(baixou, f[frente], uv[frente], w)
    alisar_borda(corpo, 6)
    return corpo, manto, costas(v, f, w, frente, uv)


def alisar_borda(m, vezes):
    """Tira os dentes das bordas recortadas."""
    a = np.stack([m.f[:, :3], np.roll(m.f[:, :3], -1, 1)], -1).reshape(-1, 2)
    a, quantas = np.unique(np.sort(a, 1), axis=0, return_counts=True)
    a = a[quantas == 1]
    n = np.bincount(a.ravel(), minlength=len(m.v))
    for _ in range(vezes):
        soma = np.zeros_like(m.v)
        np.add.at(soma, a[:, 0], m.v[a[:, 1]])
        np.add.at(soma, a[:, 1], m.v[a[:, 0]])
        m.v = np.where((n == 2)[:, None], m.v * 0.4 + 0.3 * soma, m.v)


def plano(v, f):
    """Textura vista de trás, para o que é feito aqui."""
    return np.stack([v[f][:, :, 0] / 0.5 + 0.5, (0.9 - v[f][:, :, 1]) / 0.5], -1)


def costas(v, f, w, frente, uv):
    """O que o manto esconde: costas da couraça e tiras."""
    partes = []
    p = v[f].mean(1)
    giro, wg = v * [-1, 1, -1], w.copy()
    for a in ("Coxa", "Joelho", "Pe"):
        wg[:, [NUMERO[a + "E"], NUMERO[a + "D"]]] = w[:, [NUMERO[a + "D"], NUMERO[a + "E"]]]
    # Couraça: o contorno da frente, sem os músculos, virado para trás.
    c = v[np.unique(f[frente])]
    c = c[(np.abs(c[:, 0]) < 0.125) & (c[:, 2] < 0.045) & (c[:, 1] > 0.4)]
    ys, theta = np.linspace(0.840, 0.475, 40), np.linspace(-math.pi * 0.62, math.pi * 0.62, 49)
    t = np.arctan2(c[:, 0], -(c[:, 2] - 0.0))
    r = np.hypot(c[:, 0], c[:, 2])
    grade = np.zeros((len(ys), len(theta)))
    for i, y in enumerate(ys):
        perto = np.abs(c[:, 1] - y) < 0.008
        for k, q in enumerate(theta):
            quais = r[perto & (np.abs(np.abs(t) - min(abs(q), 1.45)) < 0.09)]
            grade[i, k] = np.quantile(quais, 0.8) if len(quais) else np.nan
        bons = ~np.isnan(grade[i])
        grade[i] = np.interp(theta, theta[bons], grade[i][bons]) if bons.any() else grade[i - 1]
    grade = gaussian_filter(grade, (2.2, 4), mode="nearest")
    # Espinha funda e omoplatas, como nas couraças que copiam o corpo.
    yy, tt = np.meshgrid(ys, theta, indexing="ij")
    grade -= 0.006 * np.exp(-(tt / 0.13) ** 2) * suave(0.5, 0.56, yy) + 0.001
    grade += 0.005 * np.exp(-((np.abs(tt) - 0.55) / 0.26) ** 2 - ((yy - 0.715) / 0.035) ** 2)
    # No alto, ela fecha em volta do pescoço.
    grade += (0.061 - grade) * suave(0.80, 0.840, yy)
    yy = yy - 0.03 * np.sin(np.minimum(np.abs(tt), math.pi / 2)) ** 2 * suave(0.74, 0.840, yy)
    pontos = np.stack([np.sin(tt) * grade, yy, np.cos(tt) * grade * 0.93], -1)
    b = cs.tira(pontos, cs.so("Quadril", yy.shape), np.zeros((*yy.shape, 2)))
    b.uv = plano(b.v, b.f)
    partes.append(("sebastiao_costas", b))
    # Entre o pescoço e as ombreiras.
    volta = np.linspace(-math.pi, math.pi, 49)
    aneis = [(0.838, 0.047, 0.056), (0.833, 0.055, 0.060), (0.820, 0.076, 0.058), (0.798, 0.090, 0.042), (0.765, 0.080, 0.025)]
    desce = 0.075 * suave(0.1, 0.75, np.cos(volta)) + 0.006 * np.sin(volta) ** 2
    alto = np.stack([cs.anel(volta, rx, np.where(np.cos(volta) > 0, rz * 0.8, rz), y - desce, 0.004) for y, rx, rz in aneis])
    b = cs.tira(alto, cs.so("Quadril", alto.shape[:2]), np.zeros((*alto.shape[:2], 2)))
    b.uv = plano(b.v, b.f)
    partes.append(("sebastiao_costas", b))
    # Tiras de couro: também as da frente.
    tiras = frente & (p[:, 1] < 0.572) & (p[:, 1] > 0.312) & (p[:, 2] < 0.01) & (w[f][:, :, [NUMERO["JoelhoE"], NUMERO["JoelhoD"]]].sum((1, 2)) == 0)
    m = triangulos(giro * [0.985, 1, 0.985], f[tiras], uv[tiras], wg)
    alisar_borda(m, 8)
    partes.append(("sebastiao", m))
    return partes


def pintar_costas(imagens, lado=1024):
    """Metal da couraça visto de trás, com a mesma cor e o mesmo brilho da frente."""
    r = np.random.default_rng(3)
    mancha = sum(gaussian_filter(r.normal(size=(lado, lado)), s, mode="wrap") * s for s in (2, 7, 22, 60)) * 0.9
    y = (0.9 - (np.arange(lado) + 0.5) / lado * 0.5)[:, None]
    bronze = np.array([113, 96, 73.0]) * (1 + 0.12 * mancha)[..., None]
    risca = np.exp(-((y - 0.505) / 0.004) ** 2) + np.exp(-((y - 0.829) / 0.003) ** 2)
    bronze *= 1 + 0.3 * risca[..., None]
    orm = np.stack([np.full((lado, lado), 255.0), (0.5 + 0.06 * mancha) * 255, np.full((lado, lado), 190.0)], -1)
    return Image.fromarray(np.clip(bronze, 0, 255).astype("u1")), Image.fromarray(np.clip(orm, 0, 255).astype("u1"))


def limpar_manto(imagens, manto):
    """No original, o alto das costas do manto veio desbotado e com cor de metal. Aqui ele fica todo azul."""
    lado = imagens["cor"].width
    p = manto.v[manto.f].mean(1)
    alto = (p[:, 2] > 0.045) & (p[:, 1] > 0.60)
    mascara = Image.new("L", (lado, lado))
    traco = ImageDraw.Draw(mascara)
    for t in manto.uv[alto][:, :3] * lado:
        traco.polygon([tuple(c) for c in t], fill=255, outline=255)
    onde = np.asarray(mascara.filter(ImageFilter.MaxFilter(5))) > 0
    cor = np.asarray(imagens["cor"]).astype(float)
    luz = cor.mean(2)
    azul = cor[onde & (cor[..., 2] > cor[..., 0] + 25)]
    alvo = np.median(azul, 0)
    ruim = suave(26, 12, cor[..., 2] - cor[..., 0]) * onde
    ruim = np.clip(gaussian_filter(ruim, 5) * 1.6, 0, 1) * onde
    fino = np.clip(luz / np.maximum(gaussian_filter(luz, 6), 1), 0.8, 1.2)
    cor = cor * (1 - ruim[..., None]) + alvo * fino[..., None] * ruim[..., None]
    # Manto velho de soldado: azul mais fechado e com poeira.
    velho = suave(8, 26, cor[..., 2] - cor[..., 0])[..., None]
    cor = cor * (1 - velho) + (cor * [0.70, 0.72, 0.80] + [6, 4, 0]) * velho
    orm = np.asarray(imagens["orm"]).astype(float)
    orm = orm * (1 - ruim[..., None]) + np.array([255, 215, 0.0]) * ruim[..., None]
    imagens["cor"], imagens["orm"] = (Image.fromarray(np.clip(i, 0, 255).astype("u1")) for i in (cor, orm))


def bronzear(imagem):
    """A pele do original é clara demais para o sol da cena: fica no tom dos outros soldados."""
    a = np.asarray(imagem).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pele = gaussian_filter(suave(18, 40, r - b) * suave(95, 135, g) * suave(1.75, 1.5, r / np.maximum(g, 1)), 2)[..., None]
    return Image.fromarray(np.clip(a * (1 - pele) + a * [0.73, 0.69, 0.62] * pele, 0, 255).astype("u1"))


def tunica(corpo):
    """O pano que aparece entre as peças da couraça: ombros e mangas inteiras."""
    m = cs.tunica(corpo)
    braco = m.w[:, [NUMERO[o] for o in ("BracoE", "CotoveloE", "BracoD", "CotoveloD")]].sum(1)
    y, x = m.v[:, 1], np.abs(m.v[:, 0])
    fica = np.where(braco > 0.5, y > 0.688, (y > 0.76) & (x > 0.035) & ((m.v[:, 2] > 0.0) | ((y > 0.79) & (x < 0.06))) | ((x > 0.084) & (y > 0.70) & (y < 0.80)))
    f = m.f[fica[m.f].all(1)]
    uv = m.uv[fica[m.f].all(1)]
    usados, novo = np.unique(f, return_inverse=True)
    n = Malha(m.v[usados], novo.reshape(-1, 4), m.w[usados], uv * 6.5)
    n.alisar_borda(lambda p: p[:, 1] < 0.84, 40)
    lado = np.sign(n.v[:, 0])
    abre = suave(0.05, 0.10, np.abs(n.v[:, 0])) * (OMBRO_DE_COURACA - cs.X_DO_OMBRO)
    n.v[:, 0] += lado * abre
    # Por baixo das ombreiras: só aparece onde elas não cobrem.
    b = n.w[:, [NUMERO[o] for o in ("BracoE", "CotoveloE", "BracoD", "CotoveloD")]].sum(1)
    afunda = 0.002 + 0.004 * b + (0.018 * (1 - b) + 0.012 * suave(0.765, 0.80, n.v[:, 1])) * suave(0.03, 0.0, n.v[:, 2])
    n.v -= n.normais() * afunda[:, None]
    return n


# ---------------------------------------------------------------- rosto

# Pares de pontos (x, y, frente) na cabeça que se mexe e no modelo. Sem o terceiro número, é o ponto da pele nesse lugar.
MARCOS = [
    ((0.0245, 0.914), (0.0290, 0.9245)), ((0.0115, 0.913), (0.0112, 0.9232)), ((0.018, 0.9225), (0.020, 0.9335)),
    ((0.006, 0.921), (0.006, 0.932)), ((0.030, 0.921), (0.037, 0.931)), ((0.0, 0.917), (0.0, 0.9275)),
    ((0.0, 0.888), (0.0, 0.9045)), ((0.0, 0.8805), (0.0, 0.8945)), ((0.0100, 0.887), (0.0120, 0.9015)),
    ((0.014, 0.8725), (0.0185, 0.8795)), ((0.0, 0.877), (0.0, 0.8885)), ((0.0, 0.867), (0.0, 0.8735)), ((0.0, 0.858), (0.0, 0.862)),
    ((0.0, 0.851, 0.080), (0.0, 0.853, 0.045)), ((0.0, 0.940), (0.0, 0.955)),
    ((0.0, 0.981, 0.025), (0.0, 1.000, -0.010)), ((0.0, 0.925, -0.026), (0.0, 0.945, -0.084)),
    ((0.049, 0.9185, 0.030), (0.056, 0.931, -0.028)), ((0.0455, 0.8895, 0.034), (0.048, 0.892, -0.012)),
    ((0.050, 0.910, 0.0205), (0.059, 0.915, -0.0385)), ((0.043, 0.902, 0.036), (0.050, 0.912, -0.008)),
    ((0.0, 0.870, -0.010), (0.0, 0.872, -0.057)), ((0.0, 0.843, 0.054), (0.0, 0.845, 0.017)), ((0.033, 0.855, 0.020), (0.042, 0.860, -0.020)),
    ((0.0, 0.820, 0.045), (0.0, 0.822, 0.010)), ((0.045, 0.825, 0.010), (0.052, 0.830, -0.030)), ((0.0, 0.830, -0.030), (0.0, 0.835, -0.075)),
]


def ponto_da_frente(v, x, y):
    perto = np.hypot(v[:, 0] - x, v[:, 1] - y) < 0.0022
    q = v[perto]
    q = q[q[:, 2] < q[:, 2].min() + 0.004]
    return np.array([x, y, q[:, 2].mean()])


def marcos(alvo, v, qual, recuo):
    pontos = []
    for par in alvo:
        p = par[qual]
        for lado in ((1, -1) if p[0] else (1,)):
            pontos.append(np.array([p[0] * lado, p[1], recuo - p[2]]) if len(p) == 3 else ponto_da_frente(v, p[0] * lado, p[1]))
    return np.array(pontos)


def dobrar_espaco(de, para, macio=1e-4):
    """Leva os pontos "de" para "para" e o resto do espaço junto, sem quinas."""
    n = len(de)
    P = np.concatenate([np.ones((n, 1)), de], 1)
    K = np.linalg.norm(de[:, None] - de[None], axis=2) + np.eye(n) * macio
    A = np.block([[K, P], [P.T, np.zeros((4, 4))]])
    c = np.linalg.solve(A, np.concatenate([para, np.zeros((4, 3))]))
    return lambda p: np.linalg.norm(p[:, None] - de[None], axis=2) @ c[:n] + np.concatenate([np.ones((len(p), 1)), p], 1) @ c[n:]


def corrigir_nariz(v):
    """De perfil, o nariz do modelo sai comprido demais: a ponta recua."""
    v = v.copy()
    x, y = np.abs(v[:, 0]), v[:, 1]
    base = np.interp(y, [0.885, 0.895, 0.928, 0.94], [-0.0735, -0.0725, -0.0725, -0.076])
    passa = np.maximum(base - v[:, 2], 0)
    onde = suave(0.024, 0.014, x) * suave(0.888, 0.896, y) * suave(0.936, 0.928, y)
    v[:, 2] += passa * 0.42 * onde
    # E a ponta sobe um pouco, para não pender.
    return v


def normais(v, f):
    t = v[f]
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    s = np.zeros_like(v)
    for k in range(3):
        np.add.at(s, f[:, k], n)
    return s / np.maximum(np.linalg.norm(s, axis=1), 1e-12)[:, None]


def dividir(m):
    """Cada quadrilátero vira quatro, com textura e expressões."""
    n = len(m.v)
    lados = np.sort(np.stack([m.f, np.roll(m.f, -1, 1)], 2).reshape(-1, 2), 1)
    unicos, qual = np.unique(lados, axis=0, return_inverse=True)
    meio, centro = n + qual.reshape(-1, 4), n + len(unicos) + np.arange(len(m.f))
    junta = lambda x: np.concatenate([x, x[unicos].mean(1), x[m.f].mean(1)])
    uv, meio_uv = m.uv, (m.uv + np.roll(m.uv, -1, 1)) / 2
    f = np.concatenate([np.stack([m.f[:, k], meio[:, k], centro, meio[:, k - 1]], 1) for k in range(4)])
    nuv = np.concatenate([np.stack([uv[:, k], meio_uv[:, k], uv.mean(1), meio_uv[:, k - 1]], 1) for k in range(4)])
    nova = Malha(junta(m.v), f, junta(m.w), nuv)
    nova.formas = {a: junta(d) for a, d in m.formas.items()}
    return nova


def encostar(m, v0, sv, sn, preso, voltas):
    """A malha chega à superfície do modelo aos poucos, sem amassar."""
    viz = vizinhos(m.f, len(m.v))
    L = diags(np.asarray(viz.sum(1)).ravel()) - viz
    LL = (L.T @ L).tocsc()
    arvore = cKDTree(sv)
    for dureza in voltas:
        n = m.normais()
        d, i = arvore.query(m.v, 6)
        # Entre os seis mais próximos, distância até o plano de cada um.
        alinhado = (sn[i] * n[:, None]).sum(2)
        peso = np.exp(-(d / 0.003) ** 2) * (alinhado > 0.3) + 1e-9
        alvo = (sv[i] * peso[..., None]).sum(1) / peso.sum(1)[:, None]
        alvo = m.v + n * ((alvo - m.v) * n).sum(1)[:, None]
        w = (alinhado.max(1) > 0.45) * (d[:, 0] < 0.016) * (1 - preso)
        A = (diags(w + 1e-5) + dureza * LL).tocsc()
        resolve = factorized(A)
        b = (alvo - m.v) * w[:, None]
        m.v = m.v + np.stack([resolve(b[:, k]) for k in range(3)], 1)


def rosto(base, sv, sf, suv, cor):
    """A cabeça do MakeHuman toma a forma do modelo e recebe a imagem dele."""
    ficha = dict(cs.VARIANTES["sebastiao"])
    cru = base.montar(ficha)
    corpo = cs.Corpo(base, cru)
    ref = cs.Rosto(corpo)
    sv = corrigir_nariz(sv)
    sn = normais(sv, sf)
    cab = sv[:, 1] > 0.80
    de, para = marcos(MARCOS, corpo.v[np.unique(base.faces["body"][:, :, 0])], 0, 0.0), marcos(MARCOS, sv[cab], 1, -0.01)
    leva = dobrar_espaco(de, para)
    deltas = {e: corpo.transformar(cru + sum(a * base.forma(n) for n, a in formas.items())) - corpo.v for e, formas in cs.EXPRESSOES.items()}

    f = base.faces["body"]
    v = corpo.v
    qual = (corpo.pesos[:, 1] > 0.02) & ((np.hypot(v[:, 0], v[:, 2]) < 0.095) | (v[:, 1] > 0.846)) | ((np.hypot(v[:, 0], v[:, 2]) < 0.07) & (v[:, 1] > 0.79))
    m = Malha.da_base(corpo, f[qual[f[:, :, 0]].all(1)])
    origem = m.origem
    antes = m.v.copy()
    olho = [np.unique(base.faces[f"helper-{l}-eye"][:, :, 0]) for l in "lr"]
    centros = [(v[i].min(0) + v[i].max(0)) / 2 for i in olho]
    raio = (v[olho[0]].max(0) - v[olho[0]].min(0))[1] / 2
    # Pálpebras, dentro da boca e das narinas seguem os vizinhos.
    perto_do_olho = np.max([suave(1.9, 1.25, np.linalg.norm(antes - c, axis=1) / raio) for c in centros], 0)
    labio = suave(1.5, 1.0, np.hypot(antes[:, 0] / 0.015, (antes[:, 1] - ref.boca_y) / 0.0025)) * (antes[:, 2] < ref.nariz[2] + 0.035)
    n0 = m.normais()
    fundo = np.zeros(len(antes))
    fundo[(np.abs(antes[:, 0]) < 0.02) & (antes[:, 2] < ref.nariz[2] + 0.05) & (np.abs(antes[:, 1] - ref.boca_y) < 0.02) & (n0[:, 2] > 0.2)] = 1
    fundo[(np.abs(antes[:, 0]) < 0.012) & (np.abs(antes[:, 1] - ref.nariz[1] + 0.005) < 0.005) & (n0[:, 1] < -0.5)] = 0.8
    baixo = suave(0.835, 0.825, antes[:, 1])
    orelha = 0.6 * (np.hypot((antes[:, 2] - ref.orelha[2]) / 0.02, (antes[:, 1] - ref.orelha[1]) / 0.022) < 1) * (np.abs(antes[:, 0]) > 0.04)
    preso = np.clip(np.max([perto_do_olho, labio, fundo, baixo, orelha], 0), 0, 1)
    preso = np.maximum(media(vizinhos(m.f, len(m.v)), preso, 3), np.maximum(perto_do_olho, labio))
    m.v = leva(m.v)
    encostar(m, antes, sv[cab], sn[cab], preso, (30, 10, 4, 2, 1, 0.5, 0.5))
    # As expressões crescem junto com o pedaço do rosto em que estão.
    viz = vizinhos(m.f, len(m.v)).tocoo()
    razao = np.linalg.norm(m.v[viz.row] - m.v[viz.col], axis=1) / np.maximum(np.linalg.norm(antes[viz.row] - antes[viz.col], axis=1), 1e-9)
    escala = np.bincount(viz.row, razao, len(m.v)) / np.maximum(np.bincount(viz.row, minlength=len(m.v)), 1)
    escala = media(vizinhos(m.f, len(m.v)), np.clip(escala, 0.7, 1.9), 8)
    m.v -= deltas["fala"][origem] * 0.12  # os lábios se encostam
    m.formas = {e: d[origem] * escala[:, None] for e, d in deltas.items()}

    # Olhos, dentes e língua: cada um muda de lugar e de tamanho sem entortar.
    arvore = cKDTree(antes)

    def acompanhar(peca, centro, alcance):
        _, i = arvore.query(centro, alcance)
        a, b = antes[i], m.v[i]
        k = np.linalg.norm(b - b.mean(0), axis=1).sum() / np.linalg.norm(a - a.mean(0), axis=1).sum()
        return (peca - a.mean(0)) * k + b.mean(0), k
    olhos = cs.olhos(corpo)
    meio = len(olhos.v) // 2
    for lado, c in enumerate(centros):
        s = slice(lado * meio, (lado + 1) * meio)
        olhos.v[s], k = acompanhar(olhos.v[s], c, 60)
    dentes = cs.juntar([Malha.da_base(corpo, base.faces["helper-upper-teeth"]), Malha.da_base(corpo, base.faces["helper-lower-teeth"])])
    lingua = Malha.da_base(corpo, base.faces["helper-tongue"])
    boca = np.array([0, ref.boca_y, ref.nariz[2] + 0.012])
    for p in (dentes, lingua):
        p.v, k = acompanhar(p.v, boca, 120)
        meio_da_boca = p.v.mean(0)
        p.v = (p.v - meio_da_boca) * 0.7 + meio_da_boca + [0, 0, 0.005]
        p.formas = {e: d[p.origem] * k for e, d in deltas.items()}
    for p in (m, dentes, lingua):
        p.formas["fala"] = p.formas["fala"] * 0.8
    olhos.formas = {e: d[olhos.origem] * 0 for e, d in deltas.items()}

    # Da gola para baixo, o pescoço desce reto e some dentro da couraça.
    baixo = suave(0.868, 0.856, m.v[:, 1]) * ((m.v[:, 2] > -0.02) | (m.v[:, 1] < 0.84))
    longe = np.hypot(m.v[:, 0] / 0.047, m.v[:, 2] / np.where(m.v[:, 2] > 0, 0.050, 0.045))
    aperta = 1 - baixo * (1 - 1 / np.maximum(longe, 1))
    m.v[:, [0, 2]] *= aperta[:, None]
    c = m.v[m.f].mean(1)
    dentro = (c[:, 1] > 0.795) & ((c[:, 1] > 0.814) | (c[:, 2] > -0.005))
    m.f, m.uv = m.f[dentro], m.uv[dentro]
    m = dividir(m)
    preso2 = np.concatenate([preso, np.zeros(len(m.v) - len(preso))])
    preso2 = media(vizinhos(m.f, len(m.v)), np.where(np.arange(len(m.v)) < len(preso), preso2, 1), 0)
    # Nos pontos novos, o quanto ficam presos é a média dos vizinhos antigos.
    arv = cKDTree(m.v[:len(preso)])
    preso2[len(preso):] = preso[arv.query(m.v[len(preso):], 2)[1]].max(1)
    encostar(m, None, sv[cab], sn[cab], preso2, (2, 1, 1))
    mapas = mapas_do_rosto(m, preso2, sv, sf, suv, cor, [olhos.v[:meio], olhos.v[meio:]])

    # Cabeça na proporção do corpo, presa ao mesmo pescoço.
    pivo = np.array([0, cs.CABECA, 0.0])
    for p in (m, olhos, dentes, lingua):
        p.v = (p.v - pivo) * TAMANHO_DA_CABECA + pivo
        p.formas = {e: d * TAMANHO_DA_CABECA for e, d in p.formas.items()}
    return corpo, [("sebastiao_pele", m), ("olho", olhos), ("dente", dentes), ("lingua", lingua)], mapas


def espalhar(m, valores, lado):
    """Desenha valores, dados por canto de cada face, no mapa da textura."""
    saida = np.full((lado, lado, valores.shape[2]), np.nan)
    for q in range(len(m.f)):
        for tri in ((0, 1, 2), (0, 2, 3)):
            t = m.uv[q, tri] * lado
            x0, y0 = np.floor(t.min(0)).astype(int) - 1
            x1, y1 = np.ceil(t.max(0)).astype(int) + 2
            d = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
            if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            b = ((xs - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (ys - t[0, 1])) / d
            c = ((t[1, 0] - t[0, 0]) * (ys - t[0, 1]) - (xs - t[0, 0]) * (t[1, 1] - t[0, 1])) / d
            dentro = (b > -0.15) & (c > -0.15) & (b + c < 1.15)
            p = valores[q, list(tri)]
            r = p[0] + b[..., None] * (p[1] - p[0]) + c[..., None] * (p[2] - p[0])
            # A imagem se repete: o que passa de uma borda continua na outra.
            saida[np.floor(ys[dentro]).astype(int) % lado, np.floor(xs[dentro]).astype(int) % lado] = r[dentro]
    return saida


def tangentes(m, n):
    """Para que lado cresce a horizontal da textura, por canto de face."""
    c, uv = m.v[m.f], m.uv
    a, b = c[:, 2] - c[:, 0], c[:, 3] - c[:, 1]
    ua, ub = uv[:, 2] - uv[:, 0], uv[:, 3] - uv[:, 1]
    det = ua[:, 0] * ub[:, 1] - ub[:, 0] * ua[:, 1]
    sinal = np.sign(det)
    t = (a * ub[:, 1:] - b * ua[:, 1:]) * sinal[:, None]
    chave = np.concatenate([m.f.reshape(-1, 1), uv.reshape(-1, 2).round(5)], 1)
    _, qual = np.unique(chave, axis=0, return_inverse=True)
    qual = qual.ravel()
    soma = np.zeros((qual.max() + 1, 3))
    np.add.at(soma, qual, np.repeat(t, 4, 0))
    t = soma[qual].reshape(-1, 4, 3)
    nn = n[m.f]
    t -= nn * (t * nn).sum(2, keepdims=True)
    t /= np.maximum(np.linalg.norm(t, axis=2, keepdims=True), 1e-12)
    # No arquivo a vertical da textura cresce para baixo; no relevo, o verde aponta para cima.
    return t, np.cross(nn, t) * -sinal[:, None, None]


def mapas_do_rosto(m, preso, sv, sf, suv, cor, olhos, lado=1024):
    """Cor e relevo do modelo, no mapa da cabeça que se mexe."""
    n = m.normais()
    tg, bt = tangentes(m, n)
    d = espalhar(m, np.concatenate([np.concatenate([m.v, n, preso[:, None]], 1)[m.f], tg, bt], 2), lado)
    vale = ~np.isnan(d[..., 0])
    p, pn = d[vale][:, :3], d[vale][:, 3:6]
    pn /= np.maximum(np.linalg.norm(pn, axis=1), 1e-9)[:, None]
    # Pontos espalhados na superfície do modelo, bem mais juntos que os vértices.
    f = sf[sv[sf][:, :, 1].min(1) > 0.80]
    fuv = suv[sv[sf][:, :, 1].min(1) > 0.80]
    pesos = np.array([[a, b, 3 - a - b] for a in range(4) for b in range(4 - a)]) / 3 * 0.94 + 0.02
    nuvem = np.einsum("kc,ncd->knd", pesos, sv[f]).reshape(-1, 3)
    nuvem_uv = np.einsum("kc,ncd->knd", pesos, fuv).reshape(-1, 2)
    fn = np.cross(sv[f][:, 1] - sv[f][:, 0], sv[f][:, 2] - sv[f][:, 0])
    fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]
    nuvem_n = np.tile(fn, (len(pesos), 1))
    dist, i = cKDTree(nuvem).query(p, 8)
    bom = ((nuvem_n[i] * pn[:, None]).sum(2) > 0.1) * np.exp(-((dist - dist[:, :1]) / 0.0005) ** 2) + 1e-6
    bom /= bom.sum(1)[:, None]
    tom = (amostra(cor, nuvem_uv[i]) * bom[..., None]).sum(1)
    fina = (np.einsum("kc,ncd->knd", pesos, normais(sv, sf)[f]).reshape(-1, 3)[i] * bom[..., None]).sum(1)

    def limpo(valor, quem, passo):
        """Cor dos lugares bons, espalhada para os outros."""
        img, peso = np.zeros((lado, lado, valor.shape[1])), np.zeros((lado, lado))
        img[vale], peso[vale] = valor * quem[:, None], quem
        a = np.stack([gaussian_filter(img[..., k], passo) for k in range(valor.shape[1])], -1)
        return a / np.maximum(gaussian_filter(peso, passo), 1e-6)[..., None]
    # Os olhos pintados no modelo dão lugar aos olhos de verdade: em volta deles fica a cor da pele vizinha.
    no_olho = np.zeros(len(p))
    for o in olhos:
        c, r = (o.min(0) + o.max(0)) / 2, (o.max(0) - o.min(0))[1] / 2
        no_olho = np.maximum(no_olho, suave(1.35, 1.0, np.hypot((p[:, 0] - c[0]) / (r * 1.25), (p[:, 1] - c[1]) / (r * 0.62))) * (p[:, 2] < -0.02))
    # No pescoço, o que veio da gola e do manto vira pele.
    e_pele = (tom[:, 0] > tom[:, 2] + 22) & (tom[:, 0] > 135) & (tom[:, 0] < tom[:, 1] * 1.55)
    resto = ((p[:, 1] < 0.862) & ~e_pele).astype(float)
    tom = np.where((resto > 0)[:, None], limpo(tom, (1 - resto) * (p[:, 1] < 0.88) * e_pele + 1e-5, 25)[vale], tom)
    vizinha = limpo(tom, (1 - no_olho) ** 3 + 1e-4, 14)[vale]
    tom = tom * (1 - no_olho[:, None]) + vizinha * 0.93 * no_olho[:, None]
    na_boca = suave(1.3, 0.8, np.hypot(p[:, 0] / 0.024, (p[:, 1] - 0.886) / 0.013)) * (p[:, 2] < -0.02)
    quanto = ((1 - no_olho) * (1 - d[vale][:, 6]) * (1 - 0.85 * na_boca))[:, None]
    fina = pn * (1 - quanto) + fina * quanto
    altura = np.stack([(fina * d[vale][:, 7:10]).sum(1), (fina * d[vale][:, 10:13]).sum(1), np.maximum((fina * pn).sum(1), 0.3)], 1)
    altura /= np.linalg.norm(altura, axis=1)[:, None]
    imagem, relevo = np.zeros((lado, lado, 3)), np.tile([0, 0, 1.0], (lado, lado, 1))
    imagem[vale], relevo[vale] = tom, altura
    cheio = limpo(tom, np.ones(len(p)), 5)
    imagem[~vale] = cheio[~vale]
    return Image.fromarray(np.clip(imagem, 0, 255).astype("u1")), Image.fromarray(np.clip(relevo * 127.5 + 127.5, 0, 255).astype("u1"))


def remendo(manto):
    """O pedaço do manto por baixo do pano costurado, com a textura do pano. Assim ele segue todas as dobras."""
    centro, fora = np.array([0.190, 0.50, 0.083]), np.array([0.80, 0.0, 0.60])
    lado = np.array([fora[2], 0, -fora[0]])
    d = manto.v - centro
    p = np.stack([d @ lado / (0.17 / 1.76), -d[:, 1] / (0.2 / 1.76)], 1)
    serve = (np.abs(p) < 0.6).all(1) & (np.abs(d @ fora) < 0.05)
    f = manto.f[serve[manto.f].all(1)]
    c = manto.v[f]
    f = f[np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]) @ fora > 0]
    n = manto.normais()
    return Malha(manto.v + n * 0.0022, f, manto.w, p[f] + 0.5)


def ombreiras():
    """Tiras de couro com tachas de bronze, presas numa capa que cobre o ombro."""
    partes = []
    # De cima para baixo: altura e distância do meio do braço.
    perfil = np.array([(0.830, 0.0), (0.828, 0.016), (0.822, 0.029), (0.811, 0.040), (0.795, 0.048), (0.770, 0.0525), (0.740, 0.055), (0.705, 0.058)])
    for lado, osso in ((-1, "BracoE"), (1, "BracoD")):
        def pontos(angulo, altura, folga):
            r = np.interp(-altura, -perfil[:, 0], perfil[:, 1]) + folga
            return np.stack([lado * (OMBRO_DE_COURACA + np.cos(angulo) * r), altura, np.sin(angulo) * r * 1.05], -1)

        def folha(a0, a1, y0, y1, folga, linhas, colunas, ponta=0.0):
            a, y = np.meshgrid(np.linspace(a0, a1, colunas), np.linspace(y0, y1, linhas))
            u = np.linspace(-1, 1, colunas)
            y = y - ponta * (1 - u ** 2) * np.linspace(0, 1, linhas)[:, None] ** 4
            # O meio de cada tira é mais alto que as bordas.
            g = pontos(a, y, folga + 0.0022 * (1 - np.abs(u) ** 4))
            m = cs.tira(g, cs.so(osso, g.shape[:2]), np.stack([a * 0.1, y * 1.75], -1))
            fora = m.v[m.f].mean(1) - [lado * OMBRO_DE_COURACA, 0.77, 0]
            c = m.v[m.f]
            if (np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1]) * fora).sum() < 0:
                m.f, m.uv = m.f[:, ::-1], m.uv[:, ::-1]
            return m
        meia = math.radians(10.4)
        for k in range(-5, 6):
            a = k * math.radians(25.5)
            partes.append(("sebastiao_couro", folha(a - meia, a + meia, 0.808, 0.706, 0.001, 9, 7, 0.006)))
            t = cs.disco((0, 0, 0), 0.0058, 0.0032, 10)
            # A tacha nasce virada para a frente e gira até a sua tira.
            fora = np.array([lado * math.cos(a), 0, math.sin(a)])
            t.v = t.v[:, :1] * np.array([-fora[2], 0, fora[0]]) + t.v[:, 1:2] * np.array([0, 1.0, 0]) - t.v[:, 2:] * fora + pontos(np.array(a), np.array(0.712), 0.0028)
            c = t.v[t.f]
            if (np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1]) @ fora).sum() < 0:
                t.f, t.uv = t.f[:, ::-1], t.uv[:, ::-1]
            t.w = cs.so(osso, (len(t.v),))
            partes.append(("bronze", t))
        partes.append(("sebastiao_couro", folha(-math.pi, math.pi, 0.830, 0.792, 0.0025, 14, 49)))
    juntas = {}
    for nome, m in partes:
        juntas.setdefault(nome, []).append(m)
    return [(nome, cs.juntar(l)) for nome, l in juntas.items()]


def cinto(corpo):
    """Cinto de couro com fivela, por cima da barra da couraça: é o que ele fecha na abertura da cena."""
    altura = 0.548
    p = corpo.v[(np.abs(corpo.v[:, 1] - altura) < 0.014) & (np.abs(corpo.v[:, 0]) < 0.125) & (np.abs(corpo.v[:, 2]) < 0.12)]
    p = np.concatenate([p, p * [1, 1, -1]])
    volta = np.linspace(-math.pi, math.pi, 73)
    direcoes = np.stack([np.sin(volta[:-1]), -np.cos(volta[:-1])], -1)
    r = cs.convexo(volta[:-1], np.max(p[:, [0, 2]] @ direcoes.T, 0) + 0.002)
    r = np.append(r, r[0])
    perfil = [(-0.004, 1), (0.001, 0.86), (0.0015, 0), (0.001, -0.86), (-0.004, -1)]
    grade = np.stack([np.stack([np.sin(volta) * (r + d), np.full(73, altura + h * 0.0115), -np.cos(volta) * (r + d)], -1) for d, h in perfil])
    m = cs.tira(grade, cs.so("Quadril", grade.shape[:2]), np.stack([np.broadcast_to(volta * 0.19, grade.shape[:2]), grade[:, :, 1] * 1.75], -1), True)
    return [("couro", m), ("bronze", cs.toro((0, altura, -r[36] - 0.003), 0.0135, 0.0032))]


def bracos(corpo):
    f, v = corpo.base.faces["body"], corpo.v
    dele = corpo.pesos[:, [NUMERO[o] for o in ("BracoE", "CotoveloE", "BracoD", "CotoveloD")]].sum(1) > 0.7
    m = Malha.da_base(corpo, f[(dele & (v[:, 1] < 0.755))[f[:, :, 0]].all(1)])
    # Braços de quem carrega escudo, no lugar dos ombros da couraça. A mão não muda de tamanho.
    lado = np.sign(m.v[:, 0])
    forte = 1 + 0.16 * suave(cs.PUNHO + 0.01, cs.PUNHO + 0.07, m.v[:, 1]) * suave(0.735, 0.69, m.v[:, 1])
    m.v[:, 0] = (m.v[:, 0] - lado * cs.X_DO_OMBRO) * forte + lado * OMBRO_DE_COURACA
    m.v[:, 2] *= forte
    return m


def de_tunica(pessoa, cabeca):
    """Ele depois de preso (cenas S6 em diante): a túnica de linho com um cordão, as pernas de fora e sapatos."""
    # Só aqui, porque o outro construtor também muda a tabela de variantes.
    import construir_povo as povo
    pano = cs.tunica(pessoa)
    cordao, _ = cs.faixa(pessoa, povo.ALTURA_DO_CINTO, 0.005, 0.0125)
    roupa = [("tunica_de_preso", pano), ("tunica_de_preso", cs.gola(pessoa, pano)), ("tunica_de_preso", cs.saia(pessoa, 0.25)), ("corda", cordao)]
    a = cs.Arquivo()
    tris = a.malha("Rosto", cabeca)
    tris += a.malha("Corpo", [("pele", cs.pele(pessoa)[1]), ("pele", povo.canelas(pessoa, 0.33))] + roupa + [("sapato", povo.sapatos(pessoa))])
    caminho = os.path.join(cs.SAIDA, "sebastiao_de_tunica.glb")
    a.gravar(caminho)
    print("GRAVADO", tris, "triangulos", os.path.getsize(caminho) // 1024, "KB")


def principal():
    base = cs.Base(sys.argv[1])
    v, uv, f, imagens = abrir(sys.argv[2])
    sv, sf, suv = simplificar(v, uv, f, TRIANGULOS)
    corpo_do_modelo, manto, atras = corpo_e_manto(sv, sf, suv, imagens["cor"])
    pessoa, cabeca, (pele, relevo) = rosto(base, v, f, uv[f], imagens["cor"])
    de_tunica(pessoa, cabeca)
    if "tunica" in sys.argv[3:]:
        return
    for i, (nome, pai, onde) in enumerate(OSSOS):
        if nome[:-1] in ("Braco", "Cotovelo"):
            OSSOS[i] = (nome, pai, (math.copysign(OMBRO_DE_COURACA, onde[0]), *onde[1:]))
    a = cs.Arquivo()
    tris = a.malha("Rosto", cabeca)
    tris += a.malha("Corpo", [("pele", bracos(pessoa)), ("sebastiao", corpo_do_modelo), ("sebastiao_tunica", tunica(pessoa))] + cinto(corpo_do_modelo) + ombreiras() + atras)
    tris += a.malha("Manto", [("sebastiao", manto)])
    tris += a.malha("Remendo", [("remendo_costurado", remendo(manto))])
    caminho = os.path.join(cs.SAIDA, "sebastiao_oficial.glb")
    a.gravar(caminho)
    os.makedirs(TEXTURAS, exist_ok=True)
    c, orm = pintar_costas(imagens)
    limpar_manto(imagens, manto)
    imagens["cor"], pele = bronzear(imagens["cor"]), bronzear(pele)
    for nome, i in {**imagens, "costas_cor": c, "costas_orm": orm, "pele_cor": pele, "pele_relevo": relevo}.items():
        i.save(os.path.join(TEXTURAS, nome + ".png"))
    print("GRAVADO", tris, "triangulos", os.path.getsize(caminho) // 1024, "KB")


if __name__ == "__main__":
    principal()
