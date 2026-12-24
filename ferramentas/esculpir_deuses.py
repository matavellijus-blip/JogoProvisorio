"""Esculpe as sete estátuas da casa de Cromácio (cena S2B) e grava arte/modelos/cenario/casa_do_prefeito/deus_*.glb.

O corpo sai da base humana CC0 do MakeHuman, a mesma de construir_soldados.py. Ele vira um volume, como um bloco de
mármore, e o pano, o cabelo e os sinais de cada deus são talhados nesse volume. Do mesmo volume saem a estátua
inteira e os pedaços em que ela se quebra, com a face partida áspera.
O zero é a sola da base, a frente é +Z, e as medidas são as de scripts/estatua.gd.

Precisa de: pip install numpy scipy scikit-image fast-simplification (Python 3.13), além do bpy que construir_soldados usa.
Uso: python ferramentas/esculpir_deuses.py PASTA_DO_MPFB2 [nome do deus ...]"""
import json
import math
import os
import struct
import sys

import fast_simplification
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from skimage import measure

import construir_soldados as base
from construir_soldados import Base, Corpo, Rosto, alinhar, giro, suave

SAIDA = os.path.join(base.RAIZ, "arte", "modelos", "cenario", "casa_do_prefeito")
PASSO = 0.0034
ESCALA = 1.7
ALTO_DA_BASE = 0.09
FAIXA = 0.05  # até onde a distância ao corpo é medida com precisão
U = "expression/units/caucasian/"
OLHAR = {f"eyes/{l}-eye-scale-incr": 0.5 for l in "rl"}
HOMEM = {"etnia": {"caucasian": 1.0}, "peso": 0.42}
SERIO = {U + "mouth-compression": 0.3}

OSSOS = {"pelvis": (None, ("Root", "pelvis")), "ventre": ("pelvis", ("spine_01",)), "cintura": ("ventre", ("spine_02",)),
         "peito": ("cintura", ("spine_03", "clavicle_l", "clavicle_r")), "pescoco": ("peito", ("neck_01",)), "cabeca": ("pescoco", ("head",))}
JUNTAS = {"pelvis": (0, 0.5, 0), "ventre": (0, 0.55, 0), "cintura": (0, 0.61, 0), "peito": (0, 0.69, 0), "pescoco": (0, 0.835, 0.01), "cabeca": (0, 0.868, 0)}
DEDOS = [f"{d}_0{i}" for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3)]
for _l, _s, _x in (("E", "l", -1), ("D", "r", 1)):
    OSSOS.update({"braco" + _l: ("peito", ("upperarm_" + _s,)), "antebraco" + _l: ("braco" + _l, ("lowerarm_" + _s,)),
                  "mao" + _l: ("antebraco" + _l, ("hand_" + _s, *[f"{d}_{_s}" for d in DEDOS])),
                  "coxa" + _l: ("pelvis", ("thigh_" + _s,)), "canela" + _l: ("coxa" + _l, ("calf_" + _s,)), "pe" + _l: ("canela" + _l, ("foot_" + _s, "ball_" + _s))})
    JUNTAS.update({"braco" + _l: (_x * 0.112, 0.80, 0), "antebraco" + _l: (_x * 0.112, 0.64, 0), "mao" + _l: (_x * 0.112, 0.512, 0),
                   "coxa" + _l: (_x * 0.055, 0.48, 0), "canela" + _l: (_x * 0.055, 0.24, 0), "pe" + _l: (_x * 0.055, 0.046, 0)})
PALMA = 0.47
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


# ---------------------------------------------------------------- pose

def apoio(lado, quanto=1.0):
    """O peso numa perna só, com o quadril e os ombros inclinados ao contrário: a pose das estátuas clássicas."""
    s = 1.0 if lado == "D" else -1.0
    o = "E" if lado == "D" else "D"
    q = quanto
    return {"pelvis": [(Z, 5 * s * q)], "coxa" + lado: [(Z, -9 * s * q)], "canela" + lado: [(Z, 2 * s * q)], "pe" + lado: [(Z, 2 * s * q), (Y, -10 * s)],
            "coxa" + o: [(X, 17 * q), (Z, 0 * s), (Y, 14 * s)], "canela" + o: [(X, -30 * q)], "pe" + o: [(X, 11 * q), (Z, -4 * s)],
            "ventre": [(Z, -3 * s * q)], "cintura": [(Z, -4 * s * q)], "peito": [(Z, -3 * s * q), (X, 2)], "pescoco": [(Z, 3 * s * q)]}


def posar(corpo, pose, segura):
    """Dobra o corpo pelos ossos. Devolve a função que leva qualquer ponto do osso ao lugar final."""
    mundo = {}
    for nome, (pai, _) in OSSOS.items():
        R = np.eye(3)
        for eixo, graus in pose.get(nome, []):
            R = giro(eixo, math.radians(graus)) @ R
        A, t = mundo[pai] if pai else (np.eye(3), np.zeros(3))
        j = np.array(JUNTAS[nome], float)
        B = A @ R
        mundo[nome] = (B, A @ j + t - B @ j)
        if nome.startswith("mao") and nome[-1] in segura:
            # O punho vira para o cabo ficar na direção pedida. O cabo passa pela mão no eixo Z.
            alvo = np.array(segura[nome[-1]], float)
            alvo *= [-1, 1, -1]
            agora = B @ np.array([0, 0, -1.0])
            if agora @ alvo < 0:
                alvo = -alvo
            B = alinhar(agora, alvo) @ B
            mundo[nome] = (B, A @ j + t - B @ j)
    w = np.stack([sum(corpo.base.pesos[g] for g in grupos) for _, grupos in OSSOS.values()], 1)
    w = w / np.maximum(w.sum(1), 1e-6)[:, None]
    v = np.zeros_like(corpo.v)
    for i, nome in enumerate(OSSOS):
        A, t = mundo[nome]
        v += w[:, i, None] * (corpo.v @ A.T + t)
    corpo_f = np.unique(corpo.base.faces["body"][:, :, 0])
    chao = v[corpo_f, 1].min()
    pes = v[corpo_f][v[corpo_f, 1] < chao + 0.05]
    meio = (pes.min(0) + pes.max(0)) / 2

    def final(p):
        return (np.asarray(p, float) - [meio[0], chao, meio[2]]) * [-ESCALA, ESCALA, -ESCALA] + [0, ALTO_DA_BASE - 0.004, 0]

    def do_osso(nome, p):
        A, t = mundo[nome]
        return final(A @ np.array(p, float) + t)
    return final(v), do_osso


# ---------------------------------------------------------------- volume

def triangulos(faces):
    t = np.concatenate([faces[:, [0, 1, 2]], faces[:, [0, 2, 3]]])
    return t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]


def normais(v, t):
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    s = np.zeros_like(v)
    for i in range(3):
        np.add.at(s, t[:, i], n)
    return s / np.maximum(np.linalg.norm(s, axis=1), 1e-12)[:, None]


def arrumar(n):
    """Tamanho um; onde a malha não disse para que lado olha, para cima."""
    t = np.linalg.norm(n, axis=1)[:, None]
    return np.where(t > 1e-6, n / np.maximum(t, 1e-6), [0.0, 1.0, 0.0])


def espalhar(v, t, atributos, passo):
    """Pontos por toda a superfície, com a normal e os atributos."""
    n = normais(v, t)
    tudo = np.concatenate([v, n, atributos], 1)
    a, b, c = tudo[t[:, 0]], tudo[t[:, 1]], tudo[t[:, 2]]
    lado = np.maximum.reduce([np.linalg.norm((p - q)[:, :3], axis=1) for p, q in ((a, b), (b, c), (c, a))])
    partes = np.ceil(lado / passo).astype(int).clip(1, 40)
    pontos = []
    for k in np.unique(partes):
        qual = partes == k
        for i in range(k + 1):
            for j in range(k + 1 - i):
                r, s = i / k, j / k
                pontos.append(a[qual] * (1 - r - s) + b[qual] * r + c[qual] * s)
    p = np.concatenate(pontos)
    p[:, 3:6] /= np.maximum(np.linalg.norm(p[:, 3:6], axis=1), 1e-9)[:, None]
    return p


class Grade:
    def __init__(self, de, ate, passo=PASSO):
        self.de, self.passo = np.array(de, float), passo
        self.forma = tuple(np.ceil((np.array(ate) - de) / passo).astype(int) + 1)
        self.x, self.y, self.z = (np.float32(self.de[i] + passo * np.arange(self.forma[i])).reshape([-1 if k == i else 1 for k in range(3)]) for i in range(3))

    def pontos(self, onde):
        i = np.argwhere(onde)
        return i, self.de + i * self.passo


def dentro(grade, v, t):
    """Quantas vezes a superfície dá a volta em cada ponto, contando as entradas e saídas ao longo de z."""
    conta = np.zeros(grade.forma, np.int16)
    q = (v - grade.de) / grade.passo
    q[:, :2] += 0.00137
    for a, b, c in q[t]:
        x0, x1 = math.ceil(min(a[0], b[0], c[0])), math.floor(max(a[0], b[0], c[0]))
        y0, y1 = math.ceil(min(a[1], b[1], c[1])), math.floor(max(a[1], b[1], c[1]))
        if x1 < x0 or y1 < y0:
            continue
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-12:
            continue
        for i in range(x0, x1 + 1):
            for j in range(y0, y1 + 1):
                r = ((i - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (j - a[1])) / area
                s = ((b[0] - a[0]) * (j - a[1]) - (i - a[0]) * (b[1] - a[1])) / area
                if r >= 0 and s >= 0 and r + s <= 1:
                    k = math.ceil(a[2] + r * (b[2] - a[2]) + s * (c[2] - a[2]))
                    if 0 <= k < grade.forma[2]:
                        conta[i, j, k] += -1 if area > 0 else 1
    return np.cumsum(conta, axis=2) > 0


def distancia(cheio, passo):
    return np.float32((ndimage.distance_transform_edt(~cheio) - ndimage.distance_transform_edt(cheio)) * passo)


def uniao(a, b, k=0.0):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def comum(a, b, k=0.0):
    return -uniao(-a, -b, k)


def capsula(g, a, b, ra, rb=None):
    a, b = np.array(a, np.float32), np.array(b, np.float32)
    rb = ra if rb is None else rb
    d = b - a
    h = np.clip(((g.x - a[0]) * d[0] + (g.y - a[1]) * d[1] + (g.z - a[2]) * d[2]) / max(float(d @ d), 1e-9), 0, 1)
    return np.sqrt((g.x - a[0] - d[0] * h) ** 2 + (g.y - a[1] - d[1] * h) ** 2 + (g.z - a[2] - d[2] * h) ** 2) - (ra + (rb - ra) * h)


def elipse(g, meio, raios, R=None):
    p = [g.x - meio[0], g.y - meio[1], g.z - meio[2]]
    if R is not None:
        p = [R[0][i] * p[0] + R[1][i] * p[1] + R[2][i] * p[2] for i in range(3)]
    k = np.sqrt(sum((p[i] / raios[i]) ** 2 for i in range(3)))
    return (k - 1) * min(raios)


def caixa(g, meio, medida, quina=0.01):
    q = [np.abs(c - meio[i]) - medida[i] / 2 + quina for i, c in enumerate((g.x, g.y, g.z))]
    fora = np.sqrt(sum(np.maximum(c, 0) ** 2 for c in q))
    return fora + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - quina


def onda(g, semente, tamanho, oitavas=2):
    """Ondulação suave no espaço, de -1 a 1."""
    r = np.random.default_rng(semente)
    s = np.zeros(g.forma, np.float32)
    for o in range(oitavas):
        for _ in range(4):
            d = r.normal(size=3)
            d *= 6.28 / tamanho * 2 ** o / np.linalg.norm(d)
            s += np.sin(g.x * d[0] + g.y * d[1] + g.z * d[2] + r.uniform(0, 6.28)) / 2 ** o
    return s / 4


def crista(fase, fina=0.6):
    """Prega talhada: dorso estreito e vale largo, como no pano molhado das cópias romanas. "fina" menor, dorso mais fino."""
    return 2 * (0.5 + 0.5 * np.sin(2 * fase)) ** (1.0 / max(fina, 0.2)) - 0.75


# ---------------------------------------------------------------- a estátua

class Estatua:
    def __init__(self, humana, nome, ficha):
        self.nome, self.ficha = nome, ficha
        corpo = Corpo(humana, humana.montar(ficha))
        self.corpo = corpo
        rosto = Rosto(corpo)
        v, self.osso = posar(corpo, ficha["pose"], ficha.get("segura", {}))
        t = triangulos(humana.faces["body"][:, :, 0])
        usados = np.unique(t)
        caixa_ = np.array([v[usados].min(0), v[usados].max(0)])
        folga = np.array(ficha.get("folga", (0.09, 0.1, 0.1)))
        de = np.minimum(caixa_[0] - folga, [-0.3, -0.01, -0.24])
        ate = np.maximum(caixa_[1] + folga, [0.3, 1.0, 0.24])
        de[1] = -0.012
        self.g = g = Grade(de, ate)
        fio = np.zeros((len(v), 2))
        cab = (corpo.pesos[:, 1] > 0.3) & (corpo.v[:, 1] > 0.83)
        fio[cab, 0] = rosto.cabelo(corpo.v[cab], ficha.get("calvo", 0.0)) * rosto.altura_do_cabelo(corpo.v[cab])
        fio[cab, 1] = rosto.barba(corpo.v[cab]) * rosto.altura_da_barba(corpo.v[cab])
        nuvem = espalhar(v, t, fio, PASSO * 1.1)
        cheio = ndimage.binary_fill_holes(dentro(g, v, t))
        for lado in "lr":
            olho = v[np.unique(humana.faces[f"helper-{lado}-eye"][:, :, 0])]
            c, r = (olho.min(0) + olho.max(0)) / 2, (olho.max(0) - olho.min(0)).max() / 2
            cheio |= elipse(g, c, (r, r, r)) < 0
        cheio = ndimage.binary_fill_holes(ndimage.binary_closing(cheio, iterations=1))
        d = distancia(cheio, PASSO)
        ind, p = g.pontos(np.abs(d) < FAIXA)
        arvore = cKDTree(nuvem[:, :3])
        longe, quem = arvore.query(p, k=6, workers=-1)
        peso = 1 / (longe ** 2 + (PASSO * 0.7) ** 2)
        peso /= peso.sum(1, keepdims=True)
        perto = np.einsum("ij,ijk->ik", peso, nuvem[quem])
        exato = np.einsum("ij,ijk,ijk->i", peso, p[:, None] - nuvem[quem][:, :, :3], nuvem[quem][:, :, 3:6])
        antes = d[tuple(ind.T)]
        # Longe da pele, ou onde a conta discorda do volume, vale a do volume.
        certo = np.abs(exato - antes) < PASSO * 2.2
        novo = np.where(certo, exato, antes)
        d[tuple(ind.T)] = novo
        self.pele = np.minimum(ndimage.gaussian_filter(d, 0.45), 9)
        self.cabelo, self.barba = np.zeros(g.forma, np.float32), np.zeros(g.forma, np.float32)
        self.cabelo[tuple(ind.T)] = perto[:, 6]
        self.barba[tuple(ind.T)] = perto[:, 7]
        self.cab = self.osso("cabeca", (0, 0.93, rosto.meio_z))
        self.topo = self.osso("cabeca", (0, 1.0, rosto.meio_z))
        self.queixo = self.osso("cabeca", (0, rosto.queixo_y, rosto.nariz[2] + 0.012))
        self.frente = self.osso("cabeca", (0, 0.93, rosto.meio_z - 0.1)) - self.cab
        self.frente /= np.linalg.norm(self.frente)
        self.cima = (self.topo - self.cab) / np.linalg.norm(self.topo - self.cab)
        self.lado = np.cross(self.cima, self.frente)
        self.rosto = rosto
        self.pedra = self.pele
        self.bronze = np.full(g.forma, 9.0, np.float32)
        self.cascos = {}

    def palma(self, lado):
        return self.osso("mao" + lado, ((1 if lado == "D" else -1) * 0.112, PALMA, 0))

    def sem_bracos(self, raio=0.072, de=0.76):
        """Volume que tira os braços, para o pano do corpo não os embrulhar."""
        if "bracos" not in self.cascos:
            d = np.full(self.g.forma, 9.0, np.float32)
            for l, s in (("E", -1), ("D", 1)):
                ossos = [self.osso("braco" + l, (s * 0.135, de, 0)), self.osso("antebraco" + l, (s * 0.115, 0.64, 0)), self.osso("mao" + l, (s * 0.112, 0.40, 0))]
                for a, b in zip(ossos, ossos[1:]):
                    d = np.minimum(d, capsula(self.g, a, b, raio))
            self.cascos["bracos"] = -d
        return self.cascos["bracos"]

    def casco(self, raio, alisar=3.0, bracos=False):
        """O corpo com os vãos menores do que o raio tapados: é por onde o pano passa."""
        chave = (raio, alisar, bracos)
        if chave not in self.cascos:
            meio = ndimage.zoom(self.pele if bracos else np.maximum(self.pele, self.sem_bracos()), 0.5, order=1)
            p = self.g.passo * (self.g.forma[0] - 1) / (meio.shape[0] - 1)
            fora = distancia(meio < raio, p) + raio
            fora = ndimage.gaussian_filter(fora, alisar / 2)
            cheio = ndimage.zoom(fora, [a / b for a, b in zip(self.g.forma, meio.shape)], order=1)
            self.cascos[chave] = cheio[:self.g.forma[0], :self.g.forma[1], :self.g.forma[2]]
        return self.cascos[chave]

    def pano(self, casco, pregas, limite, grosso=0.012, fundo=0.012, liga=0.004):
        # As pregas nascem e morrem: a fundura muda de um lugar para outro.
        vivas = np.clip(0.62 + 0.75 * onda(self.g, 71, 0.22), 0.15, 1.15)
        self.pedra = uniao(self.pedra, comum(casco - grosso - fundo * pregas * vivas, limite, 0.006), liga)

    def pentear(self, alto=0.03, barba=0.0, raio=0.017, semente=1, liso=0.0):
        """Cachos em caracol, como os das cópias romanas."""
        g = self.g
        quanto = self.cabelo * alto + self.barba * barba
        ind, p = g.pontos((quanto > 0.0004) & (np.abs(self.pele) < 0.05))
        q = quanto[tuple(ind.T)]
        casca = np.abs(self.pele[tuple(ind.T)] - q * 0.5) < PASSO
        r = np.random.default_rng(semente)
        meios, vistos = [], p[casca][r.permutation(casca.sum())]
        while len(vistos):
            meios.append(vistos[0])
            vistos = vistos[np.linalg.norm(vistos - vistos[0], axis=1) > raio * 1.25]
        meios = np.array(meios)
        eixo = r.normal(size=(len(meios), 3))
        dist, quem = cKDTree(meios).query(p)
        normal = p - (self.cab - self.cima * 0.02)
        normal /= np.linalg.norm(normal, axis=1)[:, None]
        rel = p - meios[quem]
        e1 = np.cross(normal, eixo[quem])
        e1 /= np.linalg.norm(e1, axis=1)[:, None]
        e2 = np.cross(normal, e1)
        a, b = (rel * e1).sum(1), (rel * e2).sum(1)
        plano = np.hypot(a, b)
        sentido = np.sign(eixo[quem, 0])
        caracol = np.cos(6.283 * plano / (raio * 0.62) + sentido * np.arctan2(b, a))
        gomo = np.sqrt(np.clip(1 - (plano / (raio * 1.05)) ** 2, 0, 1))
        cacho = 0.45 + 0.5 * gomo + 0.16 * caracol * gomo
        if liso:
            mechas = 0.62 + 0.38 * np.cos(np.arctan2(rel @ self.lado, 1) * 0 + (p - self.cab) @ self.lado * 330 + 3 * np.sin((p - self.cab) @ self.cima * 40))
            cacho = cacho * (1 - liso) + mechas * liso
        d = self.pele[tuple(ind.T)] - q * cacho
        self.pedra = self.pedra.copy()
        self.pedra[tuple(ind.T)] = np.minimum(self.pedra[tuple(ind.T)], d)

    def juntar(self, d, k=0.006):
        self.pedra = uniao(self.pedra, d, k)

    def metal(self, d):
        self.bronze = np.minimum(self.bronze, d)

    def base_e_tronco(self, tronco=None):
        g = self.g
        d = caixa(g, (0, ALTO_DA_BASE / 2, 0), (0.54, ALTO_DA_BASE, 0.42), 0.008) + 0.0012 * onda(g, 9, 0.06)
        self.juntar(d, 0.005)
        if tronco:
            a, b, r = tronco
            a, b = np.array(a, float), np.array(b, float)
            casca = 0.004 * onda(g, 4, 0.05) + 0.004 * np.abs(np.sin(np.arctan2(g.x - a[0], g.z - a[2]) * 7 + 5 * g.y))
            self.juntar(capsula(g, a, b, r * 1.25, r) + casca, 0.018)
            galho = a + (b - a) * 0.62
            self.juntar(capsula(g, galho, galho + [-0.045 * np.sign(-a[0] or 1), 0.05, -0.02], r * 0.42, r * 0.36) + casca, 0.012)

    # ------------------------------------------------ gravação

    def malha(self, d, alvo, passo=1, quebra=None):
        g = self.g
        if passo > 1:
            d = d[::passo, ::passo, ::passo]
        d = np.pad(d, 1, constant_values=0.05)
        if d.min() >= 0:
            return None
        v, f, _, _ = measure.marching_cubes(d, 0.0)
        v = g.de + (v - 1) * g.passo * passo
        f = f[:, ::-1]
        # Só os pedaços grandes: migalhas soltas não interessam.
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        n, qual = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(len(v),) * 2))
        conta = np.bincount(qual)
        f = f[(conta[qual] > max(60, conta.max() * 0.02))[f[:, 0]]]
        if len(f) > alvo:
            v, f = fast_simplification.simplify(np.float32(v), np.int32(f), target_count=int(alvo), agg=4)
        usados, f = np.unique(f, return_inverse=True)
        v, f = np.float64(v[usados]), f.reshape(-1, 3)
        a = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if (a * (v[f].mean(1))).sum() < 0:
            f = f[:, ::-1]
        return v, f, normais(v, f), quebra

    def ler(self, campo, p):
        return ndimage.map_coordinates(campo, ((p - self.g.de) / self.g.passo).T, order=1, mode="nearest")

    def talhadas(self, campo, v, n):
        """Normais tiradas do volume, que guardam o que a malha enxuta perdeu."""
        g = np.stack([self.ler(campo, v + d) - self.ler(campo, v - d) for d in np.eye(3) * self.g.passo * 0.9], 1)
        t = np.linalg.norm(g, axis=1)[:, None]
        g = np.where(t > 1e-4, g / np.maximum(t, 1e-6), n)
        certo = ((g * n).sum(1) > 0.35)[:, None]
        m = np.where(certo, g * 0.85 + n * 0.15, np.where(np.linalg.norm(n, axis=1)[:, None] > 0.5, n, g))
        return arrumar(m)

    def cores(self, v, n, junto, partido=None):
        """Vermelho: fundo dos sulcos, onde a sujeira fica. Verde: pedra partida. Azul: altura."""
        c = np.zeros((len(v), 4))
        c[:, 0] = np.clip((self.fundo_do(junto, v, n) - 0.45) / 0.35, 0, 1)
        if partido is not None:
            c[:, 1] = partido
        c[:, 2] = np.clip(v[:, 1] / 2, 0, 1)
        c[:, 3] = 1
        return c

    def fundo_do(self, junto, v, n):
        if not hasattr(self, "_sombra"):
            cheio = np.float32(junto < 0)
            self._sombra = 0.5 * ndimage.gaussian_filter(cheio, 3.0) + 0.5 * ndimage.gaussian_filter(cheio, 9.0)
        return self.ler(self._sombra, v + n * 0.003)

    def quebrar(self):
        """Divide o volume em pedaços em volta das juntas, com a face partida irregular."""
        g = self.g
        lados = [("E", -1), ("D", 1)]
        meios = [self.osso("cabeca", (0, 0.93, 0)), self.osso("peito", (-0.05, 0.76, 0)), self.osso("peito", (0.06, 0.74, 0)), self.osso("cintura", (0, 0.62, 0)),
                 self.osso("pelvis", (-0.02, 0.51, 0))]
        for l, s in lados:
            meios += [self.osso("braco" + l, (s * 0.118, 0.72, 0)), self.osso("antebraco" + l, (s * 0.112, 0.53, 0)),
                      self.osso("coxa" + l, (s * 0.058, 0.37, 0)), self.osso("canela" + l, (s * 0.055, 0.17, 0))]
        meios += [(-0.17, 0.03, 0.03), (0.17, 0.03, -0.03)]
        meios += [np.array(m) for m in self.ficha.get("mais_pedacos", [])]
        meios = np.array(meios, np.float32)
        torto = [0.02 * onda(g, 40 + i, 0.16, 3) + 0.003 * onda(g, 50 + i, 0.022, 2) for i in range(3)]
        meia = tuple(slice(None, None, 2) for _ in range(3))
        x, y, z = (np.broadcast_to(c, g.forma)[meia] + t[meia] for c, t in zip((g.x, g.y, g.z), torto))
        pedra = self.pedra[meia]
        dist = np.stack([np.sqrt((x - m[0]) ** 2 + (y - m[1]) ** 2 + (z - m[2]) ** 2) for m in meios])
        dono = dist.argmin(0)
        prontos = []
        for i in range(len(meios)):
            if ((dono == i) & (pedra < 0)).sum() < 60:
                continue
            outro = np.min(np.delete(dist, i, 0), 0)
            corte = (dist[i] - outro) * 0.5
            prontos.append((np.maximum(pedra, corte), corte, pedra))
        return prontos


# ---------------------------------------------------------------- roupa e sinais

def angulo(g, x=0.0, z=0.0):
    return np.arctan2(g.x - x, g.z - z)


def manto_no_quadril(e, cintura=0.97, barra=0.3, cai=0.1, para=1, semente=3, fundo=0.014, n=9):
    """O pano enrolado no quadril, com o rolo grosso na cintura. Cai mais de um lado."""
    g = e.g
    casco = e.casco(0.085)
    t = angulo(g)
    torto = onda(g, semente, 0.5)
    sobe = np.clip((cintura - g.y) / (cintura - barra), 0, 1)
    # As pregas saem do quadril de um lado e descem em curva até o outro.
    fase = n * t * 0.8 + para * 11.0 * (1 - sobe) * np.sin(t * 0.5 + 0.4) + 1.3 * torto + 16 * g.y * para * (0.4 + 0.6 * np.cos(t * 0.5) ** 2)
    pregas = crista(fase, 0.7) * (0.35 + 0.65 * sobe) + 0.35 * crista(fase * 2.3 + 2 * torto, 0.8) * sobe
    linha = cintura + cai * 0.5 * para * g.x / 0.2 + 0.012 * torto
    baixo = barra + 0.05 * torto - cai * para * g.x / 0.25 + 0.02 * np.sin(fase)
    limite = np.maximum(g.y - linha, baixo - g.y)
    so_corpo = e.sem_bracos()
    e.pano(casco, pregas, np.maximum(limite, so_corpo), 0.014, fundo)
    # O rolo da cintura, torcido.
    rolo = np.sqrt((np.maximum(casco - 0.008, 0) * 1.3) ** 2 + ((g.y - linha + 0.006) * 0.72) ** 2) - (0.0165 + 0.0045 * np.sin(t * 5 + g.y * 110 + 4 * torto) + 0.004 * torto)
    e.juntar(np.maximum(rolo, so_corpo), 0.008)


def ponta_do_pano(e, de, ate, largura=0.09, grosso=0.022, semente=6, n=5):
    """Uma ponta que cai reta, em ziguezague de pregas."""
    g = e.g
    de, ate = np.array(de, float), np.array(ate, float)
    h = np.clip((de[1] - g.y) / (de[1] - ate[1]), 0, 1)
    x = g.x - (de[0] + (ate[0] - de[0]) * h)
    z = g.z - (de[2] + (ate[2] - de[2]) * h)
    larga = largura * (0.55 + 0.45 * h)
    dobra = 0.011 * np.sin(x / larga * n * 3.1416 + 0.8 * np.sin(g.y * 9 + semente))
    d = np.maximum(np.abs(z - dobra) - grosso, np.abs(x) - larga) * 0.75
    bainha = ate[1] + 0.03 * np.abs(np.sin(x / larga * n * 1.57))
    e.juntar(comum(comum(d, bainha - g.y, 0.008), g.y - de[1], 0.02), 0.012)


def no_ombro(e, lado, largo=0.1, baixo_na_frente=0.95, baixo_atras=0.7, semente=8):
    """Pano jogado sobre um ombro, caindo na frente e nas costas."""
    g = e.g
    ombro = e.osso("braco" + lado, ((1 if lado == "D" else -1) * 0.085, 0.8, 0))
    casco = e.casco(0.05, bracos=True)
    torto = onda(g, semente, 0.35)
    pregas = crista((g.x - ombro[0]) * 95 + 2.2 * torto + 3 * g.y, 0.7)
    limite = np.abs(g.x - ombro[0] - 0.10 * (ombro[1] - g.y) * np.sign(-ombro[0])) - largo - 0.015 * torto
    fim = np.where(g.z > ombro[2], baixo_na_frente, baixo_atras) + 0.03 * np.sin((g.x - ombro[0]) * 60)
    e.pano(casco, pregas, np.maximum(limite, fim - g.y), 0.014, 0.011)


def folhas(e, quantas, altura, raio=(0.088, 0.108)):
    """Coroa de louro: folhas pontudas, duas a duas, viradas para a testa."""
    for k in range(quantas):
        a = math.pi - (k // 2 + 0.5) * math.tau / quantas
        for s in (-1, 1):
            t = a * s
            n = e.lado * math.sin(t) + e.frente * math.cos(t)
            c = e.cab + e.cima * (altura + (0.012 if k % 2 else -0.004)) + e.lado * math.sin(t) * raio[0] + e.frente * math.cos(t) * raio[1]
            para = np.cross(n, e.cima) * s + e.cima * (0.5 if k % 2 else -0.15) + n * 0.25
            para /= np.linalg.norm(para)
            lado = np.cross(n, para)
            lado /= np.linalg.norm(lado)
            e.juntar(elipse(e.g, c, (0.022, 0.0095, 0.006), np.stack([para, lado, np.cross(para, lado)], 1)), 0.0015)


def cetro(e, lado, alto, raio=0.012, ponta=None, x=None):
    m = e.palma(lado)
    base_ = np.array([m[0], ALTO_DA_BASE * 0 + 0.09, m[2]])
    topo = np.array([m[0], alto, m[2]])
    e.metal(capsula(e.g, base_, topo, raio))
    return topo


def jupiter(e):
    g = e.g
    e.pentear(0.036, 0.05, 0.017, 2)
    manto_no_quadril(e, 1.02, 0.2, 0.05, 1, 3, 0.014, 9)
    no_ombro(e, "E", 0.085, 0.9, 0.5)
    e.base_e_tronco()
    topo = cetro(e, "D", 1.84)
    e.metal(elipse(g, topo + [0, 0.02, 0], (0.024, 0.032, 0.024)))
    e.metal(elipse(g, topo - [0, 0.03, 0], (0.026, 0.01, 0.026)))
    # O raio: feixe de chamas torcidas, na mão que desce.
    m = e.palma("E")
    for s in (-1, 1):
        e.metal(capsula(g, m, m + [0, 0.0, s * 0.13], 0.016, 0.006))
        for k in range(4):
            a = k * 1.571 + 0.5
            v = np.array([math.cos(a), math.sin(a), 0])
            e.metal(capsula(g, m + [0, 0, s * 0.04], m + v * 0.034 + [0, 0, s * 0.085], 0.008, 0.0065))
            e.metal(capsula(g, m + v * 0.034 + [0, 0, s * 0.085], m + v * 0.02 + [0, 0, s * 0.145], 0.0065, 0.0045))


def marte(e):
    g = e.g
    e.pentear(0.016, 0.02, 0.013, 3)
    # Couraça que copia o peito, com as tiras de couro embaixo.
    casco = e.casco(0.012, 3.5)
    t = angulo(g)
    ventre = 0.94 - 0.035 * np.cos(t)
    gola = e.osso("peito", (0, 0.815, 0))[1]
    sem_bracos = np.max([-capsula(g, e.osso("braco" + l, (s * 0.135, 0.80, 0)), e.osso("braco" + l, (s * 0.13, 0.6, 0)), 0.062) for l, s in (("E", -1), ("D", 1))], 0)
    lados = np.maximum(ventre - g.y, np.maximum(g.y - gola - 0.35 * np.abs(g.x) * (np.abs(g.x) < 0.11), sem_bracos))
    peito = comum(casco - 0.016 + 0.35 * (casco - e.pele), lados, 0.003)
    e.metal(peito)
    # Beiras viradas, o cinto de comando e o medalhão com o raio.
    e.metal(np.sqrt((casco - 0.016) ** 2 + lados ** 2) - 0.0055)
    medalha = e.osso("peito", (0, 0.72, -0.075))
    e.metal(elipse(g, medalha + [0, 0, 0.012], (0.034, 0.034, 0.012)))
    for s in (-1, 1):
        for k in range(4):
            v = np.array([s * (0.045 + 0.02 * k), 0.022 - 0.014 * k, -0.004 * k])
            e.metal(capsula(g, medalha + [s * 0.03, 0, 0.012], medalha + v + [0, 0, 0.012], 0.006, 0.0035))
    cinto = np.maximum(np.abs(g.y - 1.06) - 0.017, np.maximum(casco - 0.026, sem_bracos))
    e.metal(cinto)
    saia = e.casco(0.085)
    for alto, baixo, folga in ((0.95, 0.76, 0.03), (0.93, 0.66, 0.016)):
        tiras = crista(t * 13 + (0.0 if folga > 0.02 else 1.57), 0.35)
        fim = baixo + 0.012 * np.cos(t * 26 + (0.0 if folga > 0.02 else 3.14))
        e.pano(saia, tiras, np.maximum(g.y - alto - 0.03, np.maximum(fim - g.y, capsula(g, (0, 0.6, 0), (0, 1.1, 0), 0.25))), folga, 0.006, 0.0)
    e.pano(saia, crista(t * 9 + 2 * onda(g, 5, 0.3), 0.7), np.maximum(g.y - 0.9, 0.58 - g.y + 0.01 * np.sin(t * 18)), 0.004, 0.012, 0.0)
    no_ombro(e, "E", 0.075, 1.2, 0.35, 12)
    e.base_e_tronco(((0.12, 0.05, -0.12), (0.10, 0.62, -0.09), 0.05))
    # Elmo coríntio empurrado para trás, com a crista.
    R = np.stack([e.lado, e.cima, e.frente], 1)
    c = e.cab + e.cima * 0.055 - e.frente * 0.012
    inc = R @ giro(X, math.radians(-16))
    casca = np.maximum(elipse(g, c, (0.094, 0.105, 0.128), inc), -elipse(g, c, (0.084, 0.095, 0.118), inc))
    abaixo = -((g.x - c[0]) * inc[0][1] + (g.y - c[1]) * inc[1][1] + (g.z - c[2]) * inc[2][1]) - 0.018
    e.metal(np.maximum(casca, abaixo))
    aba = np.maximum(np.abs(abaixo) - 0.006, np.abs(elipse(g, c, (0.094, 0.105, 0.128), inc)) - 0.008)
    e.metal(aba)
    lateral = np.abs((g.x - c[0]) * inc[0][0] + (g.y - c[1]) * inc[1][0] + (g.z - c[2]) * inc[2][0])
    crina = np.maximum(np.maximum(elipse(g, c, (0.5, 0.165, 0.195), inc), -elipse(g, c, (0.5, 0.108, 0.13), inc)), np.maximum(lateral - 0.02 - 0.002 * np.sin(np.arctan2(g.y - c[1], g.z - c[2]) * 60), abaixo + 0.004))
    e.metal(crina)
    topo = cetro(e, "D", 1.84)
    folha = elipse(g, topo + [0, 0.06, 0], (0.024, 0.085, 0.008))
    e.metal(folha)


def apolo(e):
    g = e.g
    e.pentear(0.03, 0, 0.02, 4, 0.55)
    # Cabelo preso atrás e as mechas soltas no pescoço.
    e.juntar(elipse(g, e.cab - e.frente * 0.115 - e.cima * 0.01, (0.04, 0.036, 0.036)) + 0.003 * np.sin((g.x - e.cab[0]) * 330), 0.012)
    for s in (-1, 1):
        a = e.cab + e.lado * 0.062 * s - e.frente * 0.03 - e.cima * 0.06
        b = a - np.array([0, 0.13, 0]) + e.lado * 0.022 * s + e.frente * 0.03
        e.juntar(capsula(g, a, b, 0.014, 0.008) + 0.003 * np.sin(g.y * 260), 0.008)
    folhas(e, 26, 0.05)
    manto_no_quadril(e, 0.98, 0.3, 0.14, -1, 7, 0.013, 9)
    e.base_e_tronco(((-0.16, 0.05, -0.1), (-0.15, 0.74, -0.08), 0.045))
    # A lira, apoiada no antebraço.
    m = e.palma("E") + [0.0, -0.03, 0.02]
    caixa_ = elipse(g, m + [0, 0.02, 0], (0.085, 0.07, 0.032))
    e.metal(caixa_)
    for s in (-1, 1):
        ponto = [m + [s * 0.06, 0.05, 0], m + [s * 0.108, 0.14, 0], m + [s * 0.085, 0.25, 0], m + [s * 0.115, 0.34, 0]]
        for a, b in zip(ponto, ponto[1:]):
            e.metal(capsula(g, a, b, 0.011, 0.009))
    e.metal(capsula(g, m + [-0.12, 0.285, 0], m + [0.12, 0.285, 0], 0.009))
    for k in range(5):
        e.metal(capsula(g, m + [-0.036 + 0.018 * k, 0.04, 0.026], m + [-0.044 + 0.022 * k, 0.285, 0.008], 0.0034))


def mercurio(e):
    g = e.g
    e.pentear(0.018, 0, 0.014, 5)
    # Manto curto preso no ombro.
    casco = e.casco(0.06, bracos=True)
    torto = onda(g, 11, 0.3)
    ombro = e.osso("peito", (0.08, 0.83, 0))
    dist = np.sqrt((g.x - ombro[0]) ** 2 + (g.y - ombro[1]) ** 2 + (g.z - ombro[2]) ** 2)
    pregas = crista(dist * 85 + 2 * torto, 0.7)
    esquerdo = e.osso("braco" + "E", (-0.112, 0.7, 0))
    fim = np.where(g.z > esquerdo[2] + 0.02, 1.27 - 0.7 * (g.x - ombro[0]), 0.62) + 0.02 * torto
    limite = np.maximum(np.maximum(fim - g.y, g.y - ombro[1] - 0.02), np.maximum(ombro[0] - 0.02 - g.x, -capsula(g, e.osso("cabeca", (0, 0.87, 0)), e.osso("cabeca", (0, 0.95, 0)), 0.075)))
    mao = capsula(g, e.osso("antebracoE", (-0.112, 0.6, 0)), e.palma("E"), 0.1)
    e.pano(casco, pregas, np.maximum(limite, -mao), 0.016, 0.011)
    e.juntar(elipse(g, ombro + [0.0, 0.005, 0.045], (0.022, 0.022, 0.012)), 0.003)
    manto_no_quadril(e, 0.98, 0.64, 0.06, 1, 13, 0.011, 8)
    e.base_e_tronco(((-0.15, 0.05, -0.11), (-0.12, 0.6, -0.08), 0.045))
    # O chapéu de viagem com as asas.
    R = np.stack([e.lado, e.cima, e.frente], 1)
    c = e.cab + e.cima * 0.062
    e.metal(np.maximum(elipse(g, c, (0.094, 0.075, 0.114), R), -elipse(g, c - e.cima * 0.02, (0.082, 0.07, 0.1), R)))
    aba = np.abs((g.x - c[0]) * e.cima[0] + (g.y - c[1]) * e.cima[1] + (g.z - c[2]) * e.cima[2] + 0.004 + 0.6 * ((g.x - c[0]) ** 2 + (g.z - c[2]) ** 2)) - 0.0055
    e.metal(np.maximum(np.maximum(aba, elipse(g, c, (0.15, 0.3, 0.165), R)), -elipse(g, c, (0.08, 0.3, 0.1), R)))

    def asa(raiz, fora, tamanho):
        """Asa aberta, de penas chatas em leque."""
        fora = np.array(fora, float)
        chata = np.cross(fora, [0, 1, 0.35])
        chata /= np.linalg.norm(chata)
        for k in range(5):
            v = fora * (0.75 + 0.12 * k) + np.array([0, 0.95 - 0.3 * k, -0.35])
            v -= chata * (v @ chata)
            v /= np.linalg.norm(v)
            l = tamanho * (1 - 0.1 * k)
            R = np.stack([v, np.cross(chata, v), chata], 1)
            e.metal(elipse(g, raiz + v * l * 0.5 + chata * 0.0016 * (k % 2), (l * 0.52, tamanho * 0.115, 0.0052), R))
        e.metal(elipse(g, raiz + fora / np.linalg.norm(fora) * tamanho * 0.14 + [0, 0.006, 0], (tamanho * 0.2, tamanho * 0.17, tamanho * 0.09)))
    for s in (-1, 1):
        asa(c + e.lado * 0.085 * s + e.cima * 0.01, e.lado * s, 0.115)
    for l, s in (("E", -1), ("D", 1)):
        asa(e.osso("pe" + l, (s * 0.078, 0.06, 0.012)), (-s * 0.8, 0.1, 0), 0.07)
    # O bastão com as duas serpentes e a bolsa.
    m = e.palma("E")
    a, b = m - [0, 0.17, 0], m + [0, 0.4, 0]
    e.metal(capsula(g, a, b, 0.0085))
    volta = [np.array([s * 0.036 * math.sin(k * 0.62) * (0.5 + k / 26), 0.1 + 0.013 * k, s * 0.018 * math.cos(k * 0.62)]) for s in (1,) for k in range(24)]
    for s in (-1, 1):
        for p, q in zip(volta, volta[1:]):
            e.metal(capsula(g, m + p * [s, 1, s], m + q * [s, 1, s], 0.0055))
    for s in (-1, 1):
        asa(m + [0, 0.35, 0], (s, 0.3, 0), 0.075)
    p = e.palma("D") - [0, 0.075, 0]
    e.metal(uniao(elipse(g, p, (0.045, 0.058, 0.036)), capsula(g, p + [0, 0.05, 0], p + [0, 0.085, 0], 0.014, 0.024), 0.012) + 0.002 * np.sin(angulo(g, p[0], p[2]) * 9))


def baco(e):
    g = e.g
    e.pentear(0.028, 0, 0.019, 6, 0.4)
    r = np.random.default_rng(6)
    for k in range(16):
        a = -2.0 + 4.0 * k / 15
        c = e.cab + e.cima * (0.055 + 0.01 * math.sin(k * 2)) + e.lado * math.sin(a) * 0.092 + e.frente * math.cos(a) * 0.112
        if k % 3 == 0:
            for _ in range(9):
                e.juntar(elipse(g, c + r.normal(0, 0.012, 3) - e.cima * 0.008, (0.0105,) * 3), 0.001)
        else:
            n = e.lado * math.sin(a) + e.frente * math.cos(a)
            f = np.cross(n, e.cima)
            e.juntar(elipse(g, c + n * 0.006, (0.026, 0.021, 0.007), np.stack([f, np.cross(n, f), n], 1)) + 0.002 * np.sin((g.x + g.y) * 330), 0.002)
    for s in (-1, 1):
        a = e.cab + e.lado * 0.066 * s - e.frente * 0.02 - e.cima * 0.06
        b = a - np.array([0, 0.14, 0]) + e.lado * 0.028 * s + e.frente * 0.045
        e.juntar(capsula(g, a, b, 0.016, 0.008) + 0.003 * np.sin(g.y * 240), 0.008)
    manto_no_quadril(e, 0.95, 0.4, 0.12, 1, 15, 0.014, 8)
    e.base_e_tronco(((0.17, 0.05, -0.07), (0.17, 0.82, -0.04), 0.05))
    # Parreira no tronco.
    for k in range(5):
        c = np.array([0.19 + 0.025 * math.sin(k * 2.1), 0.3 + 0.11 * k, 0.015 + 0.012 * math.cos(k * 1.7)])
        for j in range(12):
            e.juntar(elipse(g, c + r.normal(0, 1, 3) * [0.014, 0.018, 0.009] - [0, 0.0015 * j, 0], (0.0115,) * 3), 0.001)
    # A taça erguida.
    m = e.palma("D") + [0, 0.02, 0.01]
    e.metal(capsula(g, m - [0, 0.045, 0], m + [0, 0.05, 0], 0.0075))
    e.metal(elipse(g, m - [0, 0.05, 0], (0.034, 0.008, 0.034)))
    copa = np.maximum(np.maximum(elipse(g, m + [0, 0.115, 0], (0.062, 0.07, 0.062)), -elipse(g, m + [0, 0.12, 0], (0.053, 0.065, 0.053))), g.y - m[1] - 0.115)
    e.metal(copa)
    for s in (-1, 1):
        for a, b in (((s * 0.056, 0.105, 0), (s * 0.095, 0.115, 0)), ((s * 0.095, 0.115, 0), (s * 0.088, 0.07, 0)), ((s * 0.088, 0.07, 0), (s * 0.045, 0.066, 0))):
            e.metal(capsula(g, m + a, m + b, 0.0055))


def ceres(e):
    g = e.g
    e.pentear(0.024, 0, 0.02, 7, 0.75)
    t = angulo(g)
    torto = onda(g, 17, 0.4)
    longe_dos_bracos = np.max([-capsula(g, e.osso("antebraco" + l, (s * 0.112, 0.64, 0)), e.palma(l), 0.075) for l, s in (("E", -1), ("D", 1))], 0)
    # Vestido comprido, com o cinto alto.
    saia = e.casco(0.1)
    desce = np.clip((1.25 - g.y) / 1.1, 0, 1)
    pregas = crista(t * 11 + 1.1 * torto, 0.55) * (0.45 + 0.7 * desce) + 0.25 * crista(t * 23 + 2 * torto, 0.7)
    gola = e.osso("peito", (0, 0.80, 0))[1]
    cava = g.y - gola - np.clip(np.abs(g.x) * 0.55, 0, 0.055)
    mangas = capsula(g, (0, 0.1, 0), (0, gola + 0.05, 0), 0.3)
    e.pano(saia, pregas, np.maximum(np.maximum(cava, 0.105 - g.y + 0.012 * np.sin(t * 22)), np.maximum(mangas, longe_dos_bracos)), 0.014 + 0.02 * desce, 0.012)
    cinto = np.sqrt(np.maximum(saia - 0.008, 0) ** 2 + (g.y - 1.17 - 0.004 * torto) ** 2) - 0.0125
    e.juntar(np.maximum(cinto, longe_dos_bracos), 0.004)
    # O manto por cima, em diagonal, da cintura até o joelho.
    casco = e.casco(0.1) - 0.014 - 0.02 * desce
    linha = 1.06 + 0.45 * g.x + 0.01 * torto
    fase = 4.5 * t + 11 * (g.y - 0.55 * g.x) + 1.4 * torto
    e.pano(casco, crista(fase * 1.6, 0.7), np.maximum(np.maximum(g.y - linha, 0.5 + 0.5 * g.x + 0.03 * torto - g.y), np.maximum(mangas, longe_dos_bracos)), 0.02, 0.015)
    rolo = np.sqrt(np.maximum(casco - 0.014, 0) ** 2 + (g.y - linha) ** 2) - (0.022 + 0.005 * np.sin(t * 6 + g.y * 50))
    e.juntar(np.maximum(rolo, np.maximum(mangas, longe_dos_bracos)), 0.006)
    # O véu na cabeça, que cai pelas costas.
    veu = e.casco(0.05, 3.0)
    atras = (g.x - e.cab[0]) * e.frente[0] + (g.y - e.cab[1]) * e.frente[1] + (g.z - e.cab[2]) * e.frente[2]
    alto = g.y - e.cab[1]
    borda = 0.035 + 0.28 * np.clip(alto, -0.2, 0.07) + 0.0 * alto
    pregas = crista((np.arctan2(g.x - e.cab[0], -(g.z - e.cab[2] - 0.02))) * 8 + 1.2 * torto, 0.7) * np.clip(0.4 - alto * 4, 0.1, 1)
    e.pano(veu, pregas, np.maximum(np.maximum(atras - borda, 0.95 - g.y), np.maximum(longe_dos_bracos, capsula(g, (0, 0.9, 0), (0, 2, 0), 0.26))), 0.03, 0.009)
    e.base_e_tronco()
    # A tocha acesa e as espigas.
    topo = cetro(e, "D", 1.66, 0.012)
    for k in range(6):
        a = k * 1.047
        e.metal(capsula(g, [topo[0] + 0.012 * math.cos(a), 0.25, topo[2] + 0.012 * math.sin(a)], topo + [0.021 * math.cos(a), 0, 0.021 * math.sin(a)], 0.007, 0.01))
    e.metal(capsula(g, topo, topo + [0, 0.03, 0], 0.028, 0.036))
    for k in range(5):
        a = k * 1.257
        p = topo + [0.016 * math.cos(a), 0.05, 0.016 * math.sin(a)]
        e.metal(capsula(g, p, p + [0.006 * math.sin(3 * a), 0.075 + 0.03 * (k % 2), 0.0], 0.013, 0.004))
    m = e.palma("E")
    for k in range(6):
        v = np.array([(k - 2.5) * 0.02, 0.2 + 0.02 * (k % 3), 0.02 * ((k * 7) % 3 - 1)])
        e.metal(capsula(g, m - v * 0.35, m + v, 0.0042))
        for j in range(5):
            for s in (-1, 1):
                e.metal(elipse(g, m + v * (1 + 0.075 * j) + [s * 0.0055, 0, 0], (0.0062, 0.011, 0.0062)))


def hercules(e):
    g = e.g
    e.pentear(0.018, 0.036, 0.014, 8)
    pelo_ = 0.0035 * np.sin(g.y * 210 + 9 * onda(g, 21, 0.09)) + 0.004 * onda(g, 22, 0.035, 2)
    # A pele do leão: capuz na cabeça, patas atadas no peito, o resto pelas costas.
    R = np.stack([e.lado, e.cima, e.frente], 1)
    c = e.cab + e.cima * 0.035 - e.frente * 0.02
    capuz = np.maximum(elipse(g, c, (0.108, 0.12, 0.135), R) + pelo_, ((g.x - e.cab[0]) * e.frente[0] + (g.y - e.cab[1]) * e.frente[1] + (g.z - e.cab[2]) * e.frente[2]) - 0.03 - 0.55 * np.clip((g.y - e.cab[1]), -0.1, 0.13))
    focinho = elipse(g, e.cab + e.cima * 0.125 + e.frente * 0.08, (0.05, 0.03, 0.062), R)
    nariz = elipse(g, e.cab + e.cima * 0.135 + e.frente * 0.132, (0.024, 0.016, 0.014), R)
    fera = uniao(uniao(capuz, focinho, 0.03), nariz, 0.012)
    for s in (-1, 1):
        fera = uniao(fera, elipse(g, e.cab + e.cima * 0.145 + e.lado * 0.082 * s - e.frente * 0.03, (0.026, 0.03, 0.014), R), 0.012)
        fera = uniao(fera, elipse(g, e.cab + e.cima * 0.152 + e.lado * 0.036 * s + e.frente * 0.052, (0.018, 0.011, 0.02), R), 0.012)
        fera = np.maximum(fera, -elipse(g, e.cab + e.cima * 0.142 + e.lado * 0.036 * s + e.frente * 0.075, (0.011, 0.007, 0.01), R))
        for k in range(3):
            q = e.cab + e.cima * (0.093 - 0.004 * k) + e.lado * s * (0.017 + 0.013 * k) + e.frente * (0.135 - 0.018 * k)
            fera = uniao(fera, capsula(g, q + [0, 0.012, 0], q - [0, 0.012, 0], 0.006, 0.002), 0.002)
    e.juntar(fera, 0.004)
    casco = e.casco(0.06)
    no = e.osso("peito", (0, 0.755, -0.075))
    for l, s in (("E", -1), ("D", 1)):
        o = e.osso("peito", (s * 0.095, 0.835, 0.01))
        meio = (o + no) / 2 + [0, 0.012, 0.022]
        e.juntar(uniao(capsula(g, o, meio, 0.036, 0.028), capsula(g, meio, no + [0, 0, 0.012], 0.028, 0.022), 0.01) + pelo_, 0.006)
        pata = no + np.array([-s * 0.036, -0.075, 0.022])
        e.juntar(uniao(capsula(g, no, pata, 0.021, 0.024), elipse(g, pata - [0, 0.012, 0], (0.03, 0.024, 0.024)), 0.008) + pelo_ * 0.6, 0.004)
    e.juntar(elipse(g, no + [0, 0, 0.016], (0.032, 0.028, 0.024)) + pelo_ * 0.4, 0.004)
    torto = onda(g, 23, 0.3)
    costas = np.maximum(np.maximum(g.z + 0.02 - 0.0 * torto, 0.5 + 0.09 * torto - g.y), np.maximum(g.y - 1.52, np.abs(g.x) - 0.2 + 0.03 * torto))
    e.pano(casco, onda(g, 24, 0.12) , costas, 0.018, 0.01)
    # A mesma pele atada na cintura.
    t = angulo(g)
    e.pano(e.casco(0.085), crista(t * 4 + 2 * torto, 0.8) + 0.5 * pelo_ / 0.004, np.maximum(g.y - 0.94, 0.68 + 0.05 * np.sin(t * 5 + 1) - g.y), 0.012, 0.011)
    e.juntar(np.sqrt(np.maximum(e.casco(0.085) - 0.01, 0) ** 2 + (g.y - 0.93) ** 2) - 0.021 - pelo_, 0.006)
    e.base_e_tronco(((0.15, 0.05, -0.11), (0.13, 0.62, -0.08), 0.05))
    # A clava, apoiada no chão.
    m = e.palma("D")
    chao = np.array([m[0] - 0.015, 0.125, m[2] + 0.03])
    clava = capsula(g, m + [0, 0.05, 0], chao, 0.017, 0.05) + 0.005 * onda(g, 25, 0.06)
    r = np.random.default_rng(3)
    for k in range(16):
        h = 0.35 + 0.62 * k / 16
        a = k * 2.4
        q = m + (chao - m) * h + np.array([math.cos(a), 0, math.sin(a)]) * (0.017 + 0.03 * h)
        clava = uniao(clava, elipse(g, q, (0.013,) * 3), 0.01)
    e.juntar(clava, 0.008)


def soma(*poses):
    r = {}
    for p in poses:
        for k, v in p.items():
            r[k] = r.get(k, []) + v
    return r


# Eixos do corpo de pé, com a frente em -Z: X positivo levanta o braço para a frente; Z positivo abre o direito.
FICHAS = {
    "jupiter": (jupiter, {**HOMEM, "velho": 0.45, "musculo": 0.9, "peso": 0.55, "segura": {"D": (0, 1, 0), "E": (0, 0, 1)}, "folga": (0.1, 0.14, 0.12),
        "formas": {**OLHAR, **SERIO, "head/head-rectangular": 0.4, "nose/nose-scale-vert-incr": 0.2},
        "pose": soma(apoio("D"), {"bracoD": [(Z, 82), (Y, 12)], "antebracoD": [(Z, 62), (Y, 10)], "bracoE": [(Z, -12), (X, -4)], "antebracoE": [(X, 22)], "cabeca": [(Y, -14), (X, -2)]})}),
    "marte": (marte, {**HOMEM, "velho": 0.15, "musculo": 0.95, "peso": 0.5, "segura": {"D": (0, 1, 0)}, "folga": (0.12, 0.2, 0.14),
        "formas": {**OLHAR, **SERIO, "head/head-square": 0.4, "chin/chin-width-incr": 0.3},
        "pose": soma(apoio("D", 0.8), {"bracoD": [(Z, 48), (X, 12)], "antebracoD": [(Z, 40), (X, 58)], "bracoE": [(Z, -20)], "antebracoE": [(X, 14), (Z, -6)], "cabeca": [(Y, 18)]})}),
    "apolo": (apolo, {**HOMEM, "velho": 0.0, "musculo": 0.72, "segura": {"E": (0, 0, 1)}, "folga": (0.13, 0.12, 0.14),
        "formas": {**OLHAR, "head/head-oval": 0.7}, "mais_pedacos": [],
        "pose": soma(apoio("D"), {"bracoD": [(Z, 22), (X, -12)], "antebracoD": [(X, 24), (Z, -8)], "bracoE": [(Z, -24), (X, 14)], "antebracoE": [(X, 84), (Y, 6)], "cabeca": [(Y, 22), (X, -3)]})}),
    "mercurio": (mercurio, {**HOMEM, "velho": 0.0, "musculo": 0.78, "peso": 0.36, "segura": {"E": (0.12, 1, 0.1)}, "folga": (0.13, 0.12, 0.14),
        "formas": {**OLHAR, "head/head-oval": 0.4, "head/head-triangular": 0.2},
        "pose": soma(apoio("D"), {"bracoD": [(Z, 10), (X, -6)], "antebracoD": [(X, 12)], "bracoE": [(Z, -16), (X, 10)], "antebracoE": [(X, 76)], "cabeca": [(Y, -20)]})}),
    "baco": (baco, {**HOMEM, "velho": 0.0, "musculo": 0.6, "peso": 0.55, "segura": {"D": (0, 1, 0)}, "folga": (0.13, 0.16, 0.14),
        "formas": {**OLHAR, "head/head-round": 0.5, U + "mouth-corner-puller": 0.3},
        "pose": soma(apoio("E", 1.15), {"bracoD": [(Z, 98), (X, 12)], "antebracoD": [(Z, 34), (X, 25)], "bracoE": [(Z, -22), (X, 4)], "antebracoE": [(X, 34)], "cabeca": [(Y, -16), (Z, -5)]})}),
    "ceres": (ceres, {"sexo": "female", "etnia": {"caucasian": 1.0}, "velho": 0.12, "musculo": 0.45, "peso": 0.5, "segura": {"D": (0, 1, 0), "E": (0, 0.8, 0.6)}, "folga": (0.13, 0.16, 0.16),
        "formas": {**OLHAR, "head/head-oval": 0.6},
        "pose": soma(apoio("E", 0.8), {"bracoD": [(Z, 40), (X, 14)], "antebracoD": [(Z, 26), (X, 62)], "bracoE": [(Z, -10), (X, 10)], "antebracoE": [(X, 78), (Y, -10)], "cabeca": [(Y, -14), (X, 4)]})}),
    "hercules": (hercules, {**HOMEM, "velho": 0.25, "musculo": 1.0, "peso": 0.72, "segura": {"D": (0, 1, 0.1)}, "folga": (0.12, 0.17, 0.15),
        "formas": {**OLHAR, **SERIO, "head/head-square": 0.5, "torso/torso-vshape-incr": 0.4, "torso/torso-muscle-pectoral-incr": 0.6},
        "pose": soma(apoio("E"), {"bracoD": [(Z, 17), (X, 6)], "antebracoD": [(X, 18)], "bracoE": [(Z, -20), (X, -12)], "antebracoE": [(X, 48), (Y, 20)], "cabeca": [(Y, 16), (X, 5)]})}),
}


def gravar(nome, pecas):
    """pecas: (nome do nó, posição, [(material, vértices, faces, normais, cores)])."""
    dados, vistas, acessos, malhas, nos = bytearray(), [], [], [], []
    materiais = ["marmore_de_estatua", "bronze_de_estatua"]

    def acesso(a, tipo, componente, alvo, limites=False):
        while len(dados) % 4:
            dados.append(0)
        vistas.append({"buffer": 0, "byteOffset": len(dados), "byteLength": a.nbytes, "target": alvo})
        dados.extend(a.tobytes())
        x = {"bufferView": len(vistas) - 1, "componentType": componente, "count": len(a) if tipo != "SCALAR" else a.size, "type": tipo}
        if componente == 5121:
            x["normalized"] = True
        if limites:
            x["min"], x["max"] = a.min(0).tolist(), a.max(0).tolist()
        acessos.append(x)
        return len(acessos) - 1
    for no, onde, partes in pecas:
        primitivas = []
        for material, v, f, n, c in partes:
            primitivas.append({"attributes": {"POSITION": acesso(np.float32(v - onde), "VEC3", 5126, 34962, True), "NORMAL": acesso(np.float32(n), "VEC3", 5126, 34962),
                                              "COLOR_0": acesso(np.uint8(np.clip(c, 0, 1) * 255 + 0.5), "VEC4", 5121, 34962)},
                               "indices": acesso(np.uint32(f).reshape(-1), "SCALAR", 5125, 34963), "material": materiais.index(material)})
        malhas.append({"name": no, "primitives": primitivas})
        nos.append({"name": no, "mesh": len(malhas) - 1, "translation": [float(a) for a in onde]})
    j = {"asset": {"version": "2.0", "generator": "esculpir_deuses.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nos)))}], "nodes": nos, "meshes": malhas,
         "materials": [{"name": m} for m in materiais], "accessors": acessos, "bufferViews": vistas, "buffers": [{"byteLength": len(dados)}]}
    texto = json.dumps(j, separators=(",", ":")).encode()
    texto += b" " * (-len(texto) % 4)
    dados += b"\0" * (-len(dados) % 4)
    os.makedirs(SAIDA, exist_ok=True)
    with open(os.path.join(SAIDA, nome + ".glb"), "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(texto) + len(dados)))
        f.write(struct.pack("<I4s", len(texto), b"JSON") + texto + struct.pack("<I4s", len(dados), b"BIN\0") + dados)


def esculpir(humana, nome, triangulos_=38000):
    funcao, ficha = FICHAS[nome]
    e = Estatua(humana, nome, ficha)
    funcao(e)
    e.pedra = np.maximum(ndimage.gaussian_filter(e.pedra, 0.6), -e.g.y)
    e.pedra = np.maximum(e.pedra, 0.0015 - e.bronze)
    e.bronze = np.maximum(e.bronze, -(e.g.y - 0.088))
    junto = np.minimum(e.pedra, e.bronze)
    pecas = []
    partes = []
    for material, campo, alvo in (("marmore_de_estatua", e.pedra, triangulos_), ("bronze_de_estatua", e.bronze, 7000)):
        m = e.malha(campo, alvo)
        if m:
            v, f, n, _ = m
            n = e.talhadas(campo, v, n)
            partes.append((material, v, f, n, e.cores(v, n, junto)))
    pecas.append(("Inteira", np.zeros(3), partes))
    for i, (d, corte, pedra) in enumerate(e.quebrar()):
        g2 = e.g
        cheio = np.pad(d, 1, constant_values=0.05)
        v, f, _, _ = measure.marching_cubes(cheio, 0.0)
        ondes = (v - 1)
        partido = np.clip((ndimage.map_coordinates(corte, ondes.T, order=1, mode="nearest") - ndimage.map_coordinates(pedra, ondes.T, order=1, mode="nearest")) / 0.004 + 0.5, 0, 1)
        v = g2.de + ondes * g2.passo * 2
        f = f[:, ::-1]
        grande = len(f)
        if grande > 2600:
            v2, f = fast_simplification.simplify(np.float32(v), np.int32(f), target_count=2600, agg=5)
            partido = partido[cKDTree(v).query(v2)[1]]
            v = np.float64(v2)
        a = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if (a * (v[f].mean(1) - v.mean(0))).sum() < 0:
            f = f[:, ::-1]
        n = normais(v, f)
        inteira = np.clip(1 - partido * 2, 0, 1)[:, None]
        n = n * (1 - inteira) + e.talhadas(e.pedra, v, n) * inteira
        n = arrumar(n)
        meio = (v.min(0) + v.max(0)) / 2
        pecas.append((f"Pedaco{i:02d}", meio, [("marmore_de_estatua", v, f, n, e.cores(v, n, junto, partido))]))
    # O bronze solta inteiro, em pedaços separados.
    marca, quantos = ndimage.label(e.bronze < 0)
    bronze = partes[1] if len(partes) > 1 else None
    if bronze:
        _, v, f, n, c = bronze
        i = np.round((v - n * 0.003 - e.g.de) / e.g.passo).astype(int)
        i = np.clip(i, 0, np.array(e.g.forma) - 1)
        dono = marca[tuple(i.T)]
        vizinho = dono[f].max(1)
        for k in range(1, quantos + 1):
            qual = vizinho == k
            if qual.sum() < 60:
                continue
            us, fk = np.unique(f[qual], return_inverse=True)
            meio = (v[us].min(0) + v[us].max(0)) / 2
            pecas.append((f"Bronze{k:02d}", meio, [("bronze_de_estatua", v[us], fk.reshape(-1, 3), n[us], c[us])]))
    gravar("deus_" + nome, pecas)
    print(nome, e.g.forma, "alto %.2f" % max(p[1][:, 1].max() for p in partes), "largo %.2f a %.2f" % (min(p[1][:, 0].min() for p in partes), max(p[1][:, 0].max() for p in partes)),
          "triangulos", [len(p[2]) for p in partes], "pedacos", len(pecas) - 1, flush=True)


if __name__ == "__main__":
    humana = Base(sys.argv[1])
    for nome in sys.argv[2:] or FICHAS:
        esculpir(humana, nome)
