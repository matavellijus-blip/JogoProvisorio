"""Modela os soldados do jogo e grava arte/modelos/personagens/soldados/*.glb, já com esqueleto e expressões.

O corpo e os rostos partem da base humana do MakeHuman (MPFB), com licença CC0:
  git clone --depth 1 https://github.com/makehumancommunity/mpfb2
Túnica, manto, cinto, cabelo e barba são feitos aqui. As juntas ficam nos mesmos lugares do boneco de blocos
(scripts/boneco.gd), então todas as poses do jogo servem. Tudo mede 1 de altura; o jogo multiplica pela altura.
A frente é -Z, a esquerda é -X e o zero fica entre os pés, como no Godot.

Precisa de: pip install numpy pillow
Uso: python ferramentas/construir_soldados.py PASTA_DO_MPFB2 [variante ...]"""
import gzip
import json
import math
import os
import struct
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "arte", "modelos", "personagens", "soldados")

# Os mesmos números de scripts/boneco.gd, com altura 1.
QUADRIL, CABECA, JOELHO, OMBRO, COTOVELO, PALMA = 0.48, 0.84, 0.24, 0.80, 0.64, 0.47
X_DO_OMBRO, X_DA_COXA, TORNOZELO = 0.112, 0.055, 0.046
PUNHO = 0.512
OSSOS = [
    ("Quadril", None, (0, QUADRIL, 0)), ("Cabeca", 0, (0, CABECA, 0)),
    ("BracoE", 0, (-X_DO_OMBRO, OMBRO, 0)), ("CotoveloE", 2, (-X_DO_OMBRO, COTOVELO, 0)),
    ("BracoD", 0, (X_DO_OMBRO, OMBRO, 0)), ("CotoveloD", 4, (X_DO_OMBRO, COTOVELO, 0)),
    ("CoxaE", 0, (-X_DA_COXA, QUADRIL, 0)), ("JoelhoE", 6, (-X_DA_COXA, JOELHO, 0)), ("PeE", 7, (-X_DA_COXA, TORNOZELO, 0)),
    ("CoxaD", 0, (X_DA_COXA, QUADRIL, 0)), ("JoelhoD", 9, (X_DA_COXA, JOELHO, 0)), ("PeD", 10, (X_DA_COXA, TORNOZELO, 0)),
    ("Manto1", 0, (0, 0.80, 0.06)), ("Manto2", 12, (0, 0.50, 0.10)),
]
NUMERO = {o[0]: i for i, o in enumerate(OSSOS)}

OLHOS_ABERTOS = {f"expression/units/caucasian/eye-{lado}-opened-up": 0.3 for lado in ("left", "right")}

# Cada variante mistura as formas prontas do MakeHuman. Os nomes são os dos arquivos em data/targets.
VARIANTES = {
    "sebastiao": {"etnia": {"caucasian": 1.0}, "velho": 0.42, "musculo": 0.72, "peso": 0.5, "camadas": 14, "barba": 0.0095, "cabelo": 0.0085, "calvo": 0.004,
        "formas": {**OLHOS_ABERTOS, "head/head-rectangular": 0.45, "nose/nose-hump-incr": 0.35, "nose/nose-scale-vert-incr": 0.2, "cheek/l-cheek-bones-incr": 0.5, "cheek/r-cheek-bones-incr": 0.5, "chin/chin-width-incr": 0.3, "forehead/forehead-scale-vert-incr": 0.2}},
    "valente": {"etnia": {"caucasian": 1.0}, "velho": 0.24, "musculo": 0.85, "peso": 0.72, "camadas": 14, "barba": 0.0075, "cabelo": 0.0065, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-square": 0.6, "head/head-fat-incr": 0.2, "nose/nose-scale-horiz-incr": 0.45, "nose/nose-width2-incr": 0.4, "chin/chin-width-incr": 0.5, "chin/chin-prominent-incr": 0.3}},
    "recruta_a": {"etnia": {"caucasian": 1.0}, "velho": 0.0, "musculo": 0.5, "peso": 0.4, "camadas": 7, "barba": 0.005, "cabelo": 0.011, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-oval": 0.6, "nose/nose-scale-vert-incr": 0.3}},
    "recruta_b": {"etnia": {"caucasian": 0.45, "african": 0.55}, "velho": 0.06, "musculo": 0.65, "peso": 0.5, "camadas": 7, "barba": 0.006, "cabelo": 0.0085, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-square": 0.4, "chin/chin-width-incr": 0.3}},
    "recruta_c": {"etnia": {"caucasian": 0.8, "asian": 0.2}, "velho": 0.1, "musculo": 0.6, "peso": 0.68, "camadas": 7, "barba": 0.0075, "cabelo": 0.012, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-round": 0.7, "nose/nose-width3-incr": 0.5, "nose/nose-hump-incr": 0.3}},
    "recruta_d": {"etnia": {"caucasian": 0.9, "african": 0.1}, "velho": 0.0, "musculo": 0.42, "peso": 0.3, "camadas": 7, "barba": 0.005, "cabelo": 0.013, "calvo": 0.0,
        "formas": {**OLHOS_ABERTOS, "head/head-triangular": 0.6, "nose/nose-hump-incr": 0.6, "nose/nose-scale-depth-incr": 0.3, "cheek/l-cheek-bones-incr": 0.6, "cheek/r-cheek-bones-incr": 0.6}},
}
U = "expression/units/caucasian/"
EXPRESSOES = {
    "fala": {U + "mouth-open": 0.55, U + "mouth-part-later": 0.3},
    "sorriso": {U + "mouth-corner-puller": 1.0, U + "mouth-elevation": 0.25, U + "eye-left-slit": 0.25, U + "eye-right-slit": 0.25},
    "triste": {U + "eyebrows-left-inner-up": 1.0, U + "eyebrows-right-inner-up": 1.0, U + "mouth-depression": 0.6},
    "bravo": {U + "eyebrows-left-down": 1.0, U + "eyebrows-right-down": 1.0, U + "mouth-compression": 0.5, U + "nose-compression": 0.4},
    "pisca": {U + "eye-left-closure": 1.0, U + "eye-right-closure": 1.0},
}


def suave(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ruido(p, semente=0, oitavas=3):
    """Ondas somadas em direções sorteadas: basta para dobras de pano."""
    r = np.random.default_rng(semente)
    soma = np.zeros(len(p))
    for o in range(oitavas):
        for _ in range(4):
            d = r.normal(size=3)
            d *= (2.0 ** o) / np.linalg.norm(d)
            soma += np.sin(p @ d + r.uniform(0, 6.28)) / (2.0 ** o)
    return soma / 4


# ---------------------------------------------------------------- a base humana

class Base:
    def __init__(self, pasta):
        self.dados = os.path.join(pasta, "src", "mpfb", "data")
        self.v, self.vt, self.faces = [], [], {}
        grupo = ""
        with open(os.path.join(self.dados, "3dobjs", "base.obj")) as f:
            for linha in f:
                p = linha.split()
                if not p:
                    continue
                if p[0] == "v":
                    self.v.append([float(c) for c in p[1:4]])
                elif p[0] == "vt":
                    self.vt.append([float(c) for c in p[1:3]])
                elif p[0] == "g":
                    grupo = p[1]
                elif p[0] == "f":
                    cantos = [[int(n or 0) - 1 for n in (c.split("/") + ["0"])[:2]] for c in p[1:]]
                    if len(cantos) == 3:
                        cantos.append(cantos[2])
                    self.faces.setdefault(grupo, []).append(cantos)
        self.v, self.vt = np.array(self.v), np.array(self.vt)
        self.faces = {g: np.array(f) for g, f in self.faces.items()}
        self.pesos = {}
        with open(os.path.join(self.dados, "rigs", "standard", "weights.game_engine.json")) as f:
            for osso, lista in json.load(f)["weights"].items():
                w = np.zeros(len(self.v))
                for i, peso in lista:
                    w[i] = peso
                self.pesos[osso] = w

    def forma(self, nome):
        d = np.zeros_like(self.v)
        with gzip.open(os.path.join(self.dados, "targets", nome + ".target.gz"), "rt") as f:
            for linha in f:
                p = linha.split()
                if len(p) == 4 and p[0] != "#":
                    d[int(p[0])] = [float(c) for c in p[1:]]
        return d

    def montar(self, ficha):
        v = self.v.copy()
        sexo = ficha.get("sexo", "male")
        idades = {"child": 1.0} if ficha.get("crianca") else {"young": 1 - ficha["velho"], "old": ficha["velho"]}
        m, g = ficha["musculo"], ficha["peso"]
        musculos = {"minmuscle": max(1 - 2 * m, 0), "averagemuscle": 1 - abs(2 * m - 1), "maxmuscle": max(2 * m - 1, 0)}
        gorduras = {"minweight": max(1 - 2 * g, 0), "averageweight": 1 - abs(2 * g - 1), "maxweight": max(2 * g - 1, 0)}
        for idade, a in idades.items():
            for etnia, b in ficha["etnia"].items():
                if a * b:
                    v += a * b * self.forma(f"macrodetails/{etnia}-{sexo}-{idade}")
            for musculo, b in musculos.items():
                for gordura, c in gorduras.items():
                    if a * b * c:
                        v += a * b * c * self.forma(f"macrodetails/universal-{sexo}-{idade}-{musculo}-{gordura}")
        for nome, a in ficha["formas"].items():
            v += a * self.forma(nome)
        return v


def alinhar(de, para):
    """Menor giro que leva uma direção à outra."""
    a, b = de / np.linalg.norm(de), para / np.linalg.norm(para)
    c = np.cross(a, b)
    k = np.array([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]])
    return np.eye(3) + k + k @ k / (1 + a @ b)


def giro(eixo, angulo):
    x, y, z = np.asarray(eixo, float) / np.linalg.norm(eixo)
    c, s = math.cos(angulo), math.sin(angulo)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s], [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s], [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def alcancar(nos, alvo, limites, voltas=60):
    """Dobra uma cadeia de juntas até a ponta chegar perto do alvo. Devolve o giro e o deslocamento de cada pedaço."""
    giros = [np.eye(3) for _ in limites]

    def cadeia():
        A, t, pedacos, onde = np.eye(3), np.zeros(3), [], []
        for no, R in zip(nos, giros):
            aqui = A @ no + t
            onde.append(aqui)
            A = A @ R
            t = aqui - A @ no
            pedacos.append((A, t))
        return pedacos, onde, A @ nos[-1] + t
    for _ in range(voltas):
        for i in reversed(range(len(giros))):
            pedacos, onde, ponta = cadeia()
            antes = pedacos[i - 1][0] if i else np.eye(3)
            novo = antes.T @ alinhar(ponta - onde[i], alvo - onde[i]) @ antes @ giros[i]
            angulo = math.acos(np.clip((np.trace(novo) - 1) / 2, -1, 1))
            if angulo > limites[i]:
                eixo = np.array([novo[2, 1] - novo[1, 2], novo[0, 2] - novo[2, 0], novo[1, 0] - novo[0, 1]])
                novo = giro(eixo / np.linalg.norm(eixo), limites[i])
            giros[i] = novo
    return cadeia()[0]


class Corpo:
    """A pessoa de pé, com os braços retos ao lado do corpo e as mãos fechadas em volta de um cabo."""

    def __init__(self, base, v):
        self.base = base
        self.escala = None
        self.transformar = self._preparar(v)
        self.v = self.transformar(v)
        self._ossos()

    def _preparar(self, cru):
        base = self.base
        corpo = np.unique(base.faces["body"][:, :, 0])
        chao, topo = cru[corpo, 1].min(), cru[corpo, 1].max()
        k = 1.0 / (topo - chao)

        def normal(v):
            return np.stack([-v[:, 0] * k, (v[:, 1] - chao) * k, -v[:, 2] * k], 1)
        n = normal(cru)

        def junta(nome):
            return n[np.unique(base.faces["joint-" + nome][:, :, 0])].mean(0)
        z0 = junta("l-upper-leg")[2]
        pescoco = junta("neck")
        quadril = junta("l-upper-leg")[1]
        passos = []

        def tronco(p):
            q = p - [0, 0, z0]
            y = QUADRIL + (p[:, 1] - quadril) * (CABECA - QUADRIL) / (pescoco[1] - quadril)
            return np.stack([q[:, 0], y, q[:, 2]], 1)
        w = base.pesos
        passos.append((w["Root"] + w["pelvis"] + w["spine_01"] + w["spine_02"] + w["spine_03"] + w["clavicle_l"] + w["clavicle_r"], tronco))
        passos.append((w["head"] + w["neck_01"], lambda p: p - [0, pescoco[1] - CABECA, z0]))
        for s, lado in (("l", -1.0), ("r", 1.0)):
            coxa, joelho, tornozelo = (junta(s + "-" + j) for j in ("upper-leg", "knee", "ankle"))
            baixo = np.array([0, -1.0, 0])
            xc = coxa[0]

            def segmento(o, ate, destino, comprimento, R):
                d = (ate - o) / np.linalg.norm(ate - o)
                fator = comprimento / np.linalg.norm(ate - o)
                S = np.eye(3) + (fator - 1) * np.outer(d, d)
                M = R @ S
                return lambda p, o=o, M=M, destino=np.array(destino): (p - o) @ M.T + destino
            passos.append((w["thigh_" + s], segmento(coxa, joelho, (xc, QUADRIL, 0), QUADRIL - JOELHO, alinhar(joelho - coxa, baixo))))
            passos.append((w["calf_" + s], segmento(joelho, tornozelo, (xc, JOELHO, 0), JOELHO - TORNOZELO, alinhar(tornozelo - joelho, baixo))))
            sola = n[np.unique(base.faces["body"][:, :, 0]), 1].min()
            passos.append((w["foot_" + s] + w["ball_" + s], lambda p, t=tornozelo, xc=xc: (p - t) * [1, TORNOZELO / (t[1] - sola), 1] + [xc, TORNOZELO, 0]))
            ombro, cotovelo, pulso = (junta(s + "-" + j) for j in ("shoulder", "elbow", "hand"))
            u1, u2 = cotovelo - ombro, pulso - cotovelo
            dobra = np.cross(u1, u2)
            dobra /= np.linalg.norm(dobra)

            def quadro(d):
                d = d / np.linalg.norm(d)
                e = dobra
                return np.stack([e, -d, np.cross(e, -d)])  # linhas: dobra -> +X, direção -> -Y
            x = lado * X_DO_OMBRO
            passos.append((w["upperarm_" + s], segmento(ombro, cotovelo, (x, OMBRO, 0), OMBRO - COTOVELO, quadro(u1))))
            reto = segmento(cotovelo, pulso, (x, COTOVELO, 0), COTOVELO - PUNHO, quadro(u2))
            solta = lambda p, o=pulso, R=quadro(u2), x=x: (p - o) @ R.T + [x, PUNHO, 0]
            nos = {(f, i): solta(junta(f"{s}-finger-{f}-{i}")[None])[0] for f in range(1, 6) for i in range(1, 5)}
            palma = nos[(2, 1)] - nos[(5, 1)]
            torce = math.atan2(palma[0], -palma[2])  # leva o indicador para a frente (-Z)
            volta = giro((0, 1, 0), torce)
            eixo = np.array([x, 0, 0])

            def mao(p, solta=solta, volta=volta, eixo=eixo):
                return (solta(p) - eixo) @ volta.T + eixo

            def antebraco(p, reto=reto, torce=torce, eixo=eixo):
                q = reto(p) - eixo
                a = torce * suave(COTOVELO - 0.02, PUNHO, q[:, 1])
                c, sn = np.cos(a), np.sin(a)
                return np.stack([c * q[:, 0] + sn * q[:, 2], q[:, 1], -sn * q[:, 0] + c * q[:, 2]], 1) + eixo
            passos.append((w["lowerarm_" + s], antebraco))
            passos.append((w["hand_" + s], mao))
            fechados = {}
            for f, nome in ((2, "index"), (3, "middle"), (4, "ring"), (5, "pinky")):
                A, t = np.eye(3), np.zeros(3)
                for i in range(1, 4):
                    no = mao(junta(f"{s}-finger-{f}-{i}")[None])[0]
                    aqui = A @ no + t
                    fechados[f, i] = aqui
                    # Os dedos fecham para dentro, em volta do eixo Z.
                    R = giro((0, 0, 1), -lado * (1.2, 1.45, 0.8)[i - 1])
                    A, t = R @ A, R @ (t - aqui) + aqui
                    passos.append((w[f"{nome}_0{i}_{s}"], lambda p, A=A.copy(), t=t.copy(), mao=mao: mao(p) @ A.T + t))
            # O polegar cruza por cima do indicador e do médio já fechados.
            cabo = np.mean([fechados[f, i] for f in (2, 3) for i in (1, 2, 3)], 0)
            alvo = np.mean([fechados[f, i] for f in (2, 3) for i in (2, 3)], 0)
            fora = (alvo - cabo) * [1, 1, 0]
            alvo = alvo + fora / np.linalg.norm(fora) * 0.0095
            nos_do_polegar = [mao(junta(f"{s}-finger-1-{i}")[None])[0] for i in range(1, 5)]
            for i, (A, t) in enumerate(alcancar(nos_do_polegar, alvo, (0.75, 0.7, 0.8))):
                passos.append((w[f"thumb_0{i + 1}_{s}"], lambda p, A=A, t=t, mao=mao: mao(p) @ A.T + t))
        total = sum(p[0] for p in passos)

        def transformar(v):
            q = normal(v)
            soma = np.zeros_like(q)
            for peso, funcao in passos:
                onde = peso > 0
                if onde.any():
                    soma[onde] += peso[onde, None] * funcao(q[onde])
            return soma / np.maximum(total, 1e-6)[:, None]
        return transformar

    def _ossos(self):
        w = self.base.pesos
        p = np.zeros((len(self.v), len(OSSOS)))
        pescoco = w["neck_01"]
        sobe = suave(CABECA - 0.02, CABECA + 0.03, self.v[:, 1])
        p[:, 0] = w["Root"] + w["pelvis"] + w["spine_01"] + w["spine_02"] + w["spine_03"] + w["clavicle_l"] + w["clavicle_r"] + pescoco * (1 - sobe)
        p[:, 1] = w["head"] + pescoco * sobe
        for s, L in (("l", "E"), ("r", "D")):
            p[:, NUMERO["Braco" + L]] = w["upperarm_" + s]
            p[:, NUMERO["Cotovelo" + L]] = w["lowerarm_" + s] + w["hand_" + s] + sum(w[f"{d}_0{i}_{s}"] for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3))
            p[:, NUMERO["Coxa" + L]] = w["thigh_" + s]
            p[:, NUMERO["Joelho" + L]] = w["calf_" + s]
            p[:, NUMERO["Pe" + L]] = w["foot_" + s] + w["ball_" + s]
        self.pesos = p / np.maximum(p.sum(1), 1e-6)[:, None]
        self.das_maos = sum(w[f"hand_{s}"] + sum(w[f"{d}_0{i}_{s}"] for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3)) for s in "lr")


# ---------------------------------------------------------------- malhas

class Malha:
    """Quadriláteros com pesos; a textura e a cor vão por canto. "origem" diz de que ponto da base veio cada um."""

    def __init__(self, v, faces, pesos, uv=None, uv2=None, cor=None, origem=None):
        self.v, self.f, self.w = np.asarray(v, float), np.asarray(faces, int), np.asarray(pesos, float)
        self.uv = np.zeros((*self.f.shape, 2)) if uv is None else uv
        self.uv2, self.cor, self.origem = uv2, cor, origem
        self.formas = {}

    @staticmethod
    def da_base(corpo, faces, v=None):
        """Recorta faces da base, com a textura original."""
        usados, novo = np.unique(faces[:, :, 0], return_inverse=True)
        v = corpo.v if v is None else v
        return Malha(v[usados], novo.reshape(faces.shape[:2]), corpo.pesos[usados], corpo.base.vt[faces[:, :, 1]] * [1, -1] + [0, 1], origem=usados)

    def normais(self, v=None):
        v = self.v if v is None else v
        c = v[self.f]
        n = np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1])
        soma = np.zeros_like(v)
        for k in range(4):
            np.add.at(soma, self.f[:, k], n)
        return soma / np.maximum(np.linalg.norm(soma, axis=1), 1e-12)[:, None]

    def alisar(self, vezes, forca=0.5, preso=None):
        a = np.concatenate([self.f[:, [k, (k + 1) % 4]] for k in range(4)])
        a = np.concatenate([a, a[:, ::-1]])
        a = np.unique(a[a[:, 0] != a[:, 1]], axis=0)
        grau = np.bincount(a[:, 0], minlength=len(self.v))[:, None]
        for _ in range(vezes):
            media = np.zeros_like(self.v)
            np.add.at(media, a[:, 0], self.v[a[:, 1]])
            novo = self.v + forca * (media / np.maximum(grau, 1) - self.v)
            if preso is not None:
                novo[preso] = self.v[preso]
            self.v = novo

    def alisar_borda(self, onde, vezes=25):
        """Tira os dentes de uma borda recortada: cada ponto vai para o meio dos dois vizinhos da borda."""
        a = np.stack([self.f, np.roll(self.f, -1, 1)], -1).reshape(-1, 2)
        a, quantas = np.unique(np.sort(a, 1), axis=0, return_counts=True)
        a = a[(quantas == 1)]
        a = a[onde(self.v[a[:, 0]]) & onde(self.v[a[:, 1]])]
        for _ in range(vezes):
            soma, n = np.zeros_like(self.v), np.zeros(len(self.v))
            for i, j in ((0, 1), (1, 0)):
                np.add.at(soma, a[:, i], self.v[a[:, j]])
                np.add.at(n, a[:, i], 1)
            self.v = np.where((n == 2)[:, None], self.v * 0.4 + 0.6 * soma / np.maximum(n, 1)[:, None], self.v)

    def dividir(self):
        """Cada quadrilátero vira quatro."""
        n = len(self.v)
        lados = np.sort(np.stack([self.f, np.roll(self.f, -1, 1)], 2).reshape(-1, 2), 1)
        unicos, qual = np.unique(lados, axis=0, return_inverse=True)
        meio = n + qual.reshape(-1, 4)
        centro = n + len(unicos) + np.arange(len(self.f))
        junta = lambda x: np.concatenate([x, x[unicos].mean(1), x[self.f].mean(1)])
        self.v, self.w = junta(self.v), junta(self.w)
        f = self.f
        self.f = np.concatenate([np.stack([f[:, k], meio[:, k], centro, meio[:, k - 1]], 1) for k in range(4)])

    def bordas(self):
        lados = np.stack([self.f, np.roll(self.f, -1, 1)], 2).reshape(-1, 2)
        ordem = np.sort(lados, 1)
        unicos, quantas = np.unique(ordem, axis=0, return_counts=True)
        return np.unique(unicos[(quantas == 1) & (unicos[:, 0] != unicos[:, 1])])


def anel(theta, raio_x, raio_z, y, meio_z=0.0):
    """theta = 0 na frente (-Z), crescendo para a direita (+X)."""
    return np.stack([np.sin(theta) * raio_x, np.broadcast_to(y, theta.shape), meio_z - np.cos(theta) * raio_z], -1)


def tira(grade, pesos, uv, fechada=False, uv2=None):
    """Malha a partir de uma grade de pontos [linha][coluna], com as linhas de cima para baixo."""
    linhas, colunas = grade.shape[:2]
    faces, cantos = [], []
    for i in range(linhas - 1):
        for j in range(colunas - 1):
            quem = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            faces.append([a * colunas + (b % (colunas - 1) if fechada else b) for a, b in quem])
            cantos.append(quem)
    cantos = np.array(cantos)
    m = Malha(grade.reshape(-1, 3), faces, pesos.reshape(-1, len(OSSOS)), uv[cantos[:, :, 0], cantos[:, :, 1]])
    if uv2 is not None:
        m.uv2 = uv2[cantos[:, :, 0], cantos[:, :, 1]]
    # A face tem de olhar para fora do corpo.
    c = m.v[m.f]
    n = np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1])
    fora = c.mean(1) * [1, 0, 1]
    if (n * fora).sum() < 0:
        m.f = m.f[:, ::-1]
        m.uv = m.uv[:, ::-1]
        if m.uv2 is not None:
            m.uv2 = m.uv2[:, ::-1]
    return m


def so(osso, forma):
    w = np.zeros((*forma, len(OSSOS)))
    w[..., NUMERO[osso]] = 1
    return w


# ---------------------------------------------------------------- roupa

ALTURA_DO_CINTO = 0.535


def raio_do_tronco(corpo, y, theta, folga):
    """Distância do eixo até a pele, em cada direção, na altura y."""
    tronco = corpo.pesos[:, [NUMERO[o] for o in ("BracoE", "CotoveloE", "BracoD", "CotoveloD")]].sum(1) < 0.3
    corpo_so = np.zeros(len(corpo.v), bool)
    corpo_so[np.unique(corpo.base.faces["body"][:, :, 0])] = True
    p = corpo.v[tronco & corpo_so & (np.abs(corpo.v[:, 1] - y) < 0.02)]
    direcoes = np.stack([np.sin(theta), -np.cos(theta)], -1)
    # Envoltória convexa: o pano não entra nas reentrâncias.
    return np.max(p[:, [0, 2]] @ direcoes.T, 0) + folga


def convexo(theta, apoio):
    """Do valor de apoio em cada direção para o raio da curva que envolve o corpo."""
    c = np.cos(theta[:, None] - theta[None])
    return np.min(np.where(c > 0.05, apoio[None] / np.maximum(c, 0.05), 9), 1)


def tunica(corpo):
    f = corpo.base.faces["helper-tights"]
    v = corpo.v
    altura, x = v[:, 1], np.abs(v[:, 0])
    braco = corpo.pesos[:, [NUMERO[o] for o in ("BracoE", "CotoveloE", "BracoD", "CotoveloD")]].sum(1)
    antebraco = corpo.pesos[:, [NUMERO["CotoveloE"], NUMERO["CotoveloD"]]].sum(1)
    serve = np.where(braco > 0.5, altura > PUNHO - 0.002, altura > ALTURA_DO_CINTO - 0.03) & (corpo.das_maos < 0.6)
    # Gola redonda, que deixa o pescoço de fora.
    serve &= ~((braco < 0.5) & (altura > 0.818 + 0.12 * np.maximum(v[:, 2], -0.03)) & (np.hypot(v[:, 0], v[:, 2]) < 0.066))
    m = Malha.da_base(corpo, f[serve[f[:, :, 0]].all(1)])
    m.alisar_borda(lambda p: (p[:, 1] > 0.78) & (np.abs(p[:, 0]) < 0.09))
    # O pano alisa os músculos e cai com folga.
    m.alisar(5, 0.5, m.bordas())
    m.dividir()
    m.alisar(3, 0.5)
    n = m.normais()
    y = m.v[:, 1]
    b = m.w[:, [NUMERO[o] for o in ("BracoE", "CotoveloE", "BracoD", "CotoveloD")]].sum(1)
    lado = np.sign(m.v[:, 0])
    folga = 0.006 + 0.008 * (1 - b) * suave(0.77, 0.66, y) + 0.011 * b * suave(OMBRO + 0.02, COTOVELO, y) + 0.004 * b * suave(COTOVELO, PUNHO + 0.03, y)
    # O pano sobra por cima do cinto.
    fofo = (1 - b) * np.exp(-((y - ALTURA_DO_CINTO - 0.05) / 0.024) ** 2)
    folga += 0.015 * fofo
    folga *= 1 - 0.75 * (1 - b) * suave(ALTURA_DO_CINTO + 0.03, ALTURA_DO_CINTO + 0.012, y)
    # A ponta que fica por baixo do cinto entra, para não furar a saia.
    folga -= 0.012 * (1 - b) * suave(ALTURA_DO_CINTO - 0.004, ALTURA_DO_CINTO - 0.014, y)
    p = m.v * 1.75
    caida = np.sin(np.arctan2(m.v[:, 0], -m.v[:, 2]) * 21 + ruido(p * 3, 5) * 2.2)
    dobras = (1 - b) * suave(ALTURA_DO_CINTO + 0.01, ALTURA_DO_CINTO + 0.04, y) * (0.0026 * caida * suave(0.77, 0.62, y) + 0.004 * ruido(p * [9, 5, 9], 2))
    # Nas mangas as dobras dão a volta no braço, mais apertadas no cotovelo e no pulso.
    volta = np.sin((y + 0.012 * ruido(p * 6, 8) + 0.3 * (m.v[:, 0] * lado - X_DO_OMBRO) * lado) * 250)
    perto = np.exp(-((y - COTOVELO) / 0.05) ** 2) + 0.8 * suave(PUNHO + 0.06, PUNHO + 0.005, y) + 0.3
    dobras += b * (0.0016 * volta * perto + 0.004 * ruido(p * [7, 9, 7], 3))
    m.v = m.v + n * (folga + dobras)[:, None]
    # Textura: volta do corpo ou do braço em metros, e altura.
    na_manga = (b[m.f].mean(1) > 0.5)[:, None]
    c = m.v[m.f]
    eixo = np.where(na_manga, np.sign(c[:, :, 0]) * X_DO_OMBRO, 0)
    t = np.arctan2(c[:, :, 0] - eixo, -c[:, :, 2])
    quebra = (t.max(1) - t.min(1) > math.pi)[:, None]
    t = np.where(quebra & (t < 0), t + math.tau, t)
    m.uv = np.stack([t * np.where(na_manga, 0.05, 0.11) * 1.75, c[:, :, 1] * 1.75], -1)
    m.uv2 = c[:, :, :2].copy()
    # Vermelho: fundo das dobras escuro, crista clara.
    m.cor = np.stack([np.clip(0.62 + dobras * 48, 0, 1), b, np.zeros(len(m.v))], 1)
    return m


def gola(corpo, pano):
    """Bainha arredondada que cobre a borda da gola."""
    borda = pano.bordas()
    borda = borda[(pano.v[borda, 1] > 0.78) & (np.abs(pano.v[borda, 0]) < 0.09)]
    p = pano.v[borda]
    meio = np.array([0, 0, (p[:, 2].min() + p[:, 2].max()) / 2])
    volta = np.arctan2(p[:, 0], meio[2] - p[:, 2])
    theta = np.linspace(-math.pi, math.pi, 73)
    perto = np.cos(theta[:, None] - volta[None])
    peso = np.exp((perto - 1) / 0.02)
    peso /= peso.sum(1, keepdims=True)
    linha = peso @ p
    fora = (linha - meio) * [1, 0, 1]
    fora /= np.linalg.norm(fora, axis=1)[:, None]
    u = np.linspace(0, math.tau, 9)
    grade = np.stack([linha + fora * 0.0045 * math.cos(a) + np.array([0, 0.0045, 0]) * math.sin(a) for a in u])
    m = tira(grade, np.broadcast_to(peso @ pano.w[borda], (9, 73, len(OSSOS))).copy(), np.stack(np.meshgrid(theta * 0.12, u * 0.006), -1), False, grade[:, :, :2].copy())
    m.cor = np.stack([np.full(len(m.v), 0.62), np.zeros(len(m.v)), np.zeros(len(m.v))], 1)
    return m


def saia(corpo, barra=0.262):
    """Da cintura ao joelho, em pregas."""
    colunas, linhas = 97, 20
    theta = np.linspace(-math.pi, math.pi, colunas)
    s = np.linspace(0, 1, linhas) ** 0.9
    cintura = convexo(theta[:-1], raio_do_tronco(corpo, ALTURA_DO_CINTO, theta[:-1], 0.006))
    quadris = convexo(theta[:-1], np.maximum(raio_do_tronco(corpo, 0.47, theta[:-1], 0.014), raio_do_tronco(corpo, 0.5, theta[:-1], 0.012)))
    cintura, quadris = np.append(cintura, cintura[0]), np.append(quadris, quadris[0])
    grade = np.zeros((linhas, colunas, 3))
    pesos = np.zeros((linhas, colunas, len(OSSOS)))
    pregas = np.sin(theta * 13 + 0.9 * np.sin(theta * 3 + 1)) * 0.6 + np.sin(theta * 22 + 2 * np.sin(theta * 2)) * 0.4
    for i, a in enumerate(s):
        y = ALTURA_DO_CINTO + 0.004 + (barra - ALTURA_DO_CINTO) * a
        r = cintura + (quadris - cintura) * suave(0, 0.28, a) + 0.026 * suave(0.2, 1, a) + pregas * (0.0015 + 0.0085 * a)
        grade[i] = np.stack([np.sin(theta) * r, y + 0.004 * pregas * a, -np.cos(theta) * r * 1.03], -1)
        peso = 0.78 * suave(0.05, 0.95, a)
        direita = suave(-0.045, 0.045, grade[i, :, 0])
        pesos[i, :, NUMERO["CoxaD"]] = peso * direita
        pesos[i, :, NUMERO["CoxaE"]] = peso * (1 - direita)
        pesos[i, :, 0] = 1 - peso
    uv = np.stack([np.broadcast_to(theta * 0.13 * 1.75, (linhas, colunas)), grade[:, :, 1] * 1.75], -1)
    m = tira(grade, pesos, uv, True, grade[:, :, :2].copy())
    a = (ALTURA_DO_CINTO - m.v[:, 1]) / (ALTURA_DO_CINTO - barra)
    fundo = np.broadcast_to(pregas, (linhas, colunas)).reshape(-1)
    m.cor = np.stack([np.clip(0.68 + 0.38 * fundo * suave(0, 0.4, a), 0, 1), np.zeros(len(m.v)), np.clip(a, 0, 1)], 1)
    return m


def faixa(corpo, y, meia, folga, material_uv=1.75):
    """Cinto: tira em volta da cintura."""
    theta = np.linspace(-math.pi, math.pi, 65)
    r = convexo(theta[:-1], raio_do_tronco(corpo, y, theta[:-1], folga))
    r = np.append(r, r[0])
    perfil = [(-0.004, 1), (0.001, 0.86), (0.0015, 0), (0.001, -0.86), (-0.004, -1)]
    grade = np.stack([np.stack([np.sin(theta) * (r + d), np.full(65, y + h * meia), -np.cos(theta) * (r + d) * 1.02], -1) for d, h in perfil])
    uv = np.stack([np.broadcast_to(theta * 0.11 * material_uv, grade.shape[:2]), grade[:, :, 1] * material_uv], -1)
    return tira(grade, so("Quadril", grade.shape[:2]), uv, True), r[32]


def toro(centro, raio, grosso, osso="Quadril", achatado=1.0, partes=24):
    """Argola virada para a frente."""
    t, u = np.meshgrid(np.linspace(0, math.tau, partes + 1), np.linspace(0, math.tau, 9))
    grade = np.stack([centro[0] + np.cos(t) * (raio + grosso * np.cos(u)), centro[1] + np.sin(t) * (raio + grosso * np.cos(u)) * achatado, centro[2] - grosso * np.sin(u)], -1)
    m = tira(grade, so(osso, grade.shape[:2]), np.stack([t, u], -1) * 0.05)
    c = m.v[m.f]
    n = np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1])
    if n[c.mean(1)[:, 2].argmin()][2] > 0:
        m.f = m.f[:, ::-1]
    return m


def pernas(corpo):
    """Calça justa, das virilhas ao tornozelo, e botas de couro."""
    f, v = corpo.base.faces["helper-tights"], corpo.v
    perna = corpo.pesos[:, [NUMERO[o] for o in ("CoxaE", "JoelhoE", "PeE", "CoxaD", "JoelhoD", "PeD")]].sum(1) > 0.4
    y = v[:, 1]
    saida = []
    for nome, serve in (("calca", perna & (y > 0.075)), ("bota", perna & (y < 0.135))):
        m = Malha.da_base(corpo, f[serve[f[:, :, 0]].all(1)])
        m.alisar(2, 0.4, m.bordas())
        m.dividir()
        m.alisar(1, 0.5, m.bordas())
        n, a = m.normais(), m.v[:, 1]
        p = m.v * 1.75
        if nome == "calca":
            d = 0.005 + 0.0022 * np.sin((a + 0.01 * ruido(p * 6, 4)) * 210) * (np.exp(-((a - JOELHO) / 0.05) ** 2) + suave(0.15, 0.09, a)) + 0.002 * ruido(p * 8, 6)
        else:
            d = 0.0085 + 0.0015 * ruido(p * 12, 7) + 0.004 * suave(0.118, 0.13, a)
        m.v = m.v + n * d[:, None]
        if nome == "bota":
            m.v[:, 1] = np.maximum(m.v[:, 1], 0.0)
        c = m.v[m.f]
        m.uv = np.stack([(np.abs(c[:, :, 0]) + c[:, :, 2]) * 1.75, c[:, :, 1] * 1.75], -1)
        saida.append((nome, m))
    return saida


def manto(corpo):
    """Sagum: preso com um broche no ombro direito e jogado para as costas."""
    colunas, linhas = 61, 30
    u, s = np.linspace(-1, 1, colunas), np.linspace(0, 1, linhas)
    grade = np.zeros((linhas, colunas, 3))
    pesos = np.zeros((linhas, colunas, len(OSSOS)))
    fundos = []
    for i, a in enumerate(s):
        # theta: 0 nas costas, positivo para a direita.
        abre = np.interp(a, [0, 0.12, 0.25, 1], [172, 150, 104, 88])
        theta = np.radians(u * abre)
        rx = np.interp(a, [0, 0.05, 0.13, 0.22, 0.5, 1], [0.052, 0.074, 0.14, 0.168, 0.168, 0.19])
        rz = np.interp(a, [0, 0.05, 0.13, 0.22, 0.5, 1], [0.046, 0.064, 0.094, 0.106, 0.12, 0.155])
        y = np.interp(a, [0, 0.05, 0.13, 0.22, 1], [0.866, 0.856, 0.833, 0.77, 0.17])
        dobras = np.sin(theta * 8 + 1.2 * np.sin(theta * 2.3) + a * 1.4) * (0.002 + 0.013 * suave(0.12, 0.9, a)) + 0.004 * np.sin(theta * 19 + 3 * a) * suave(0.1, 0.5, a)
        fundos.append(dobras)
        cai = -0.03 * suave(1.7, 3.0, np.abs(theta)) * (1 - suave(0.0, 0.3, a))
        grade[i] = np.stack([np.sin(theta) * (rx + dobras), y + cai - 0.012 * a * np.cos(theta * 4), 0.006 + np.cos(theta) * (rz + dobras)], -1)
        w1 = suave(0.14, 0.45, a)
        w2 = suave(0.42, 0.85, a)
        pesos[i, :, 0] = 1 - w1
        pesos[i, :, NUMERO["Manto1"]] = w1 * (1 - w2)
        pesos[i, :, NUMERO["Manto2"]] = w1 * w2
    uv = np.stack([np.broadcast_to(u * 0.5, (linhas, colunas)), np.broadcast_to(-s[:, None] * 1.25, (linhas, colunas))], -1)
    m = tira(grade, pesos, uv, False, np.stack(np.broadcast_arrays(u, s[:, None]), -1))
    fundo = np.clip(0.55 + 28 * np.concatenate(fundos), 0, 1)
    m.cor = np.stack([fundo, np.zeros(len(m.v)), np.zeros(len(m.v))], 1)
    broche = disco((0.052, 0.826, -0.070), 0.0145, 0.005)
    return [("manto", m), ("bronze", broche)]


def disco(centro, raio, alto, partes=20):
    perfil = [(0.0, 1.0), (0.35, 1.0), (0.4, 0.55), (0.7, 0.6), (0.78, 0.95), (0.95, 0.9), (1.0, 0.0)]
    t = np.linspace(0, math.tau, partes + 1)
    grade = np.stack([np.stack([centro[0] + np.cos(t) * raio * r, centro[1] + np.sin(t) * raio * r, np.full(partes + 1, centro[2] - alto * h)], -1) for r, h in perfil])
    m = tira(grade, so("Quadril", grade.shape[:2]), np.zeros((*grade.shape[:2], 2)))
    c = m.v[m.f]
    if np.cross(c[:, 2] - c[:, 0], c[:, 3] - c[:, 1])[:, 2].sum() > 0:
        m.f = m.f[:, ::-1]
    return m


def gorro(corpo):
    """Gorro panônio: cilindro baixo de feltro."""
    cab = corpo.v[np.unique(corpo.base.faces["body"][:, :, 0])]
    cab = cab[cab[:, 1] > 0.95]
    zc = (cab[:, 2].min() + cab[:, 2].max()) / 2
    rx, rz = np.abs(cab[:, 0]).max() + 0.0075, (cab[:, 2].max() - cab[:, 2].min()) / 2 + 0.0075
    t = np.linspace(-math.pi, math.pi, 49)
    grade = []
    for k, y in ((0.93, 0.951), (1.0, 0.95), (1.03, 0.956), (1.03, 0.962), (1.0, 0.966), (1.015, 0.98), (1.03, 0.999), (1.0, 1.0065), (0.9, 1.0095), (0.6, 1.0075), (0.3, 1.00655), (0.0, 1.00655)):
        r = k + 0.008 * np.sin(t * 5 + y * 90)
        grade.append(np.stack([np.sin(t) * rx * r, y + 0.004 * np.cos(t) + 0.0015 * np.sin(t * 3), zc - np.cos(t) * rz * r], -1))
    grade = np.array(grade)[::-1]
    uv = np.stack([np.broadcast_to(t * 0.12, grade.shape[:2]), np.broadcast_to(np.linspace(0, 0.3, len(grade))[:, None], grade.shape[:2])], -1)
    m = tira(grade, so("Cabeca", grade.shape[:2]), uv, True)
    return m


# ---------------------------------------------------------------- cabeça

class Rosto:
    """Pontos de referência do rosto, medidos na própria pessoa."""

    def __init__(self, corpo):
        v, base = corpo.v, corpo.base
        olho = v[np.unique(base.faces["helper-l-eye"][:, :, 0])]
        self.olho = (olho.min(0) + olho.max(0)) / 2
        corpo_v = v[np.unique(base.faces["body"][:, :, 0])]
        cab = corpo_v[corpo_v[:, 1] > self.olho[1] - 0.045]
        self.meio_z = (cab[:, 2].min() + cab[:, 2].max()) / 2
        frente = corpo_v[(np.abs(corpo_v[:, 0]) < 0.003) & (corpo_v[:, 1] > 0.85)]
        self.nariz = frente[frente[:, 2].argmin()]
        dente = v[np.unique(base.faces["helper-upper-teeth"][:, :, 0])]
        self.boca_y = dente[:, 1].min() - 0.001
        self.queixo_y = frente[(frente[:, 2] < self.nariz[2] + 0.03) & (frente[:, 1] < self.boca_y)][:, 1].min()
        orelha = corpo_v[(np.abs(corpo_v[:, 0]) > np.quantile(np.abs(cab[:, 0]), 0.985)) & (np.abs(corpo_v[:, 1] - self.olho[1] + 0.008) < 0.03)]
        self.orelha = np.array([np.abs(orelha[:, 0]).mean(), orelha[:, 1].mean(), orelha[:, 2].mean()])

    def __str__(self):
        return f"olho {self.olho.round(3)} nariz {self.nariz.round(3)} boca {self.boca_y:.3f} queixo {self.queixo_y:.3f} orelha {self.orelha.round(3)} meio_z {self.meio_z:.3f}"

    def cabelo(self, p, calvo=0.0):
        """0 a 1: onde nasce cabelo."""
        t = np.degrees(np.abs(np.arctan2(p[:, 0], -(p[:, 2] - self.meio_z))))
        o = self.olho[1]
        linha = np.interp(t, [0, 22, 42, 58, 70, 77, 83, 92, 118, 132, 150, 180], [o + 0.050 + calvo, o + 0.050 + calvo, o + 0.047 + calvo * 3, o + 0.038, o + 0.026, o + 0.012, o - 0.008, o + 0.018, o + 0.012, o - 0.03, o - 0.046, o - 0.05])
        return suave(-0.004, 0.006, p[:, 1] - linha) * self.fora_da_orelha(p)

    def fora_da_orelha(self, p):
        d = np.hypot((p[:, 2] - self.orelha[2]) / 0.016, (p[:, 1] - self.orelha[1]) / 0.024)
        longe = np.abs(p[:, 0]) > self.orelha[0] - 0.006
        return np.where(longe, suave(0.95, 1.25, d), 1.0)

    def altura_do_cabelo(self, p):
        """Curto nas têmporas e na nuca, cheio no alto."""
        return 0.38 + 0.62 * suave(self.olho[1] + 0.012, self.olho[1] + 0.06, p[:, 1])

    def altura_da_barba(self, p):
        """Rente na costeleta e no bigode, cheia no queixo."""
        return 0.3 + 0.7 * suave(self.boca_y + 0.008, self.queixo_y + 0.004, p[:, 1])

    def barba(self, p):
        t = np.degrees(np.abs(np.arctan2(p[:, 0], -(p[:, 2] - self.meio_z))))
        b, o = self.boca_y, self.olho[1]
        x = np.abs(p[:, 0])
        # Linha de cima: do bigode, desce no canto da boca e sobe até a costeleta.
        cima = np.interp(t, [0, 12, 22, 34, 50, 66, 76, 82, 86], [b + 0.0145, b + 0.0135, b + 0.008, b + 0.002, b + 0.004, b + 0.013, b + 0.026, o + 0.002, o + 0.002])
        baixo = np.interp(t, [0, 40, 80, 95], [self.queixo_y - 0.012, self.queixo_y - 0.004, b - 0.012, b + 0.004])
        d = suave(0.004, -0.004, p[:, 1] - cima) * suave(-0.012, 0.002, p[:, 1] - baixo) * suave(88, 80, t)
        labios = np.hypot(x / 0.0155, (p[:, 1] - b) / 0.0058)
        sulco = 1 - 0.8 * np.exp(-(x / 0.0035) ** 2) * suave(b + 0.004, b + 0.008, p[:, 1])
        return d * suave(0.95, 1.35, labios) * sulco * self.fora_da_orelha(p) * (p[:, 2] < self.orelha[2] + 0.004)


def pele(corpo):
    f = corpo.base.faces["body"]
    v = corpo.v
    topo = (corpo.pesos[:, 1] > 0.02) & ((v[:, 1] > 0.845) | (np.hypot(v[:, 0], v[:, 2]) < 0.088))
    gola = (np.hypot(v[:, 0], v[:, 2]) < 0.088) & (v[:, 1] > 0.79)
    antebraco = corpo.pesos[:, [NUMERO["CotoveloE"], NUMERO["CotoveloD"]]].sum(1) > 0.6
    mao = (corpo.das_maos > 0.02) | (antebraco & (v[:, 1] < PUNHO + 0.035))
    qual = (topo | gola)[f[:, :, 0]].any(1)
    cabeca = Malha.da_base(corpo, f[qual])
    # A pele que entra por baixo da túnica afunda, para não furar o pano.
    fundo = suave(0.06, 0.078, np.hypot(cabeca.v[:, 0], cabeca.v[:, 2])) * (cabeca.v[:, 1] < 0.845)
    costas = np.maximum(suave(0.0, 0.02, cabeca.v[:, 2]), suave(0.03, 0.045, np.abs(cabeca.v[:, 0]))) * suave(0.004, -0.006, cabeca.v[:, 1] - 0.818 - 0.12 * np.maximum(cabeca.v[:, 2], -0.03))
    fundo = np.maximum(fundo, costas)
    cabeca.v = cabeca.v - cabeca.normais() * (0.011 * fundo)[:, None]
    return cabeca, Malha.da_base(corpo, f[mao[f[:, :, 0]].any(1) & ~qual])


def olhos(corpo):
    partes = []
    for lado in "lr":
        m = Malha.da_base(corpo, corpo.base.faces[f"helper-{lado}-eye"])
        c, r = (m.v.min(0) + m.v.max(0)) / 2, (m.v.max(0) - m.v.min(0))[:2].max() / 2
        d = (m.v - c) / r
        # O verso do olho fica com a borda da imagem, que é branca.
        plano = np.where(d[:, 2:3] < 0, d[:, :2], d[:, :2] / np.maximum(np.linalg.norm(d[:, :2], axis=1), 1e-6)[:, None])
        m.uv = (plano * [0.5, -0.5] + 0.5)[m.f]
        partes.append(m)
    return juntar(partes)


def juntar(partes):
    n, vs, fs, ws, uvs, us2, cores, orig = 0, [], [], [], [], [], [], []
    for m in partes:
        vs.append(m.v); fs.append(m.f + n); ws.append(m.w); uvs.append(m.uv)
        us2.append(m.uv2); cores.append(m.cor); orig.append(m.origem)
        n += len(m.v)
    tudo = lambda x: None if any(i is None for i in x) else np.concatenate(x)
    return Malha(np.concatenate(vs), np.concatenate(fs), np.concatenate(ws), np.concatenate(uvs), tudo(us2), tudo(cores), tudo(orig))


def pelo(corpo, densidade, altura, comprimento, camadas, penteado):
    """Fios em camadas: a mesma pele, repetida cada vez mais para fora; a transparência faz os fios."""
    f = corpo.base.faces["body"]
    d = np.zeros(len(corpo.v))
    cabeca = (corpo.pesos[:, 1] > 0.3) & (corpo.v[:, 1] > 0.83)
    d[cabeca] = densidade(corpo.v[cabeca])
    base = Malha.da_base(corpo, f[(d[f[:, :, 0]] > 0.02).any(1)])
    n = base.normais()
    de = d[base.origem]
    comprimento = comprimento * altura(base.v)[:, None]
    partes = []
    for k in range(camadas):
        t = (k + 0.6) / camadas
        m = Malha(base.v + (n * comprimento + penteado(base.v) * comprimento * 0.55 * t) * (t * de ** 0.6)[:, None], base.f, base.w, origem=base.origem)
        m.uv = base.uv
        m.cor = np.stack([np.full(len(base.v), t), de, np.zeros(len(base.v))], 1)
        partes.append(m)
    return juntar(partes)


# ---------------------------------------------------------------- gravação

class Arquivo:
    def __init__(self):
        self.bin, self.vistas, self.leitores, self.malhas, self.materiais = bytearray(), [], [], [], []

    def dados(self, a, tipo, alvo=None, limites=False):
        a = np.ascontiguousarray(a)
        while len(self.bin) % 4:
            self.bin.append(0)
        vista = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": a.nbytes}
        if alvo:
            vista["target"] = alvo
        self.bin += a.tobytes()
        self.vistas.append(vista)
        l = {"bufferView": len(self.vistas) - 1, "componentType": {"f": 5126, "I": 5125, "B": 5121}[a.dtype.char], "count": len(a), "type": tipo}
        if limites:
            l["min"], l["max"] = a.min(0).tolist(), a.max(0).tolist()
        self.leitores.append(l)
        return len(self.leitores) - 1

    def material(self, nome):
        if nome not in self.materiais:
            self.materiais.append(nome)
        return self.materiais.index(nome)

    def primitiva(self, nome, m):
        """Solta os cantos com textura diferente e transforma quadriláteros em triângulos."""
        n = m.normais()
        cantos = m.f.reshape(-1)
        chave = [cantos[:, None].astype(float), m.uv.reshape(-1, 2).round(5)]
        if m.uv2 is not None:
            chave.append(m.uv2.reshape(-1, 2).round(5))
        unicos, indice = np.unique(np.concatenate(chave, 1), axis=0, return_inverse=True)
        quem = unicos[:, 0].astype(int)
        q = indice.reshape(-1, 4)
        tri = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
        tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
        w = m.w[quem]
        ordem = np.argsort(-w, 1)[:, :4]
        peso = np.take_along_axis(w, ordem, 1)
        peso /= np.maximum(peso.sum(1), 1e-9)[:, None]
        atributos = {
            "POSITION": self.dados(m.v[quem].astype("f"), "VEC3", 34962, True),
            "NORMAL": self.dados(n[quem].astype("f"), "VEC3", 34962),
            "TEXCOORD_0": self.dados(unicos[:, 1:3].astype("f"), "VEC2", 34962),
            "JOINTS_0": self.dados(ordem.astype("B"), "VEC4", 34962),
            "WEIGHTS_0": self.dados(peso.astype("f"), "VEC4", 34962),
        }
        if m.uv2 is not None:
            atributos["TEXCOORD_1"] = self.dados(unicos[:, 3:5].astype("f"), "VEC2", 34962)
        if m.cor is not None:
            atributos["COLOR_0"] = self.dados(np.concatenate([m.cor[quem], np.ones((len(quem), 1))], 1).astype("f"), "VEC4", 34962)
        p = {"attributes": atributos, "indices": self.dados(tri.reshape(-1).astype("I"), "SCALAR", 34963), "material": self.material(nome)}
        if m.formas:
            p["targets"] = []
            for d in m.formas.values():
                dn = m.normais(m.v + d) - n
                p["targets"].append({"POSITION": self.dados(d[quem].astype("f"), "VEC3", 34962, True), "NORMAL": self.dados(dn[quem].astype("f"), "VEC3", 34962)})
        return p, len(tri)

    def malha(self, nome, partes):
        prims, soma = [], 0
        for material, m in partes:
            p, t = self.primitiva(material, m)
            prims.append(p)
            soma += t
        malha = {"name": nome, "primitives": prims}
        formas = partes[0][1].formas
        if formas:
            malha["weights"] = [0.0] * len(formas)
            malha["extras"] = {"targetNames": list(formas)}
        self.malhas.append(malha)
        return soma

    def gravar(self, caminho, nome="Soldado"):
        nos = [{"name": nome, "children": [1] + [len(OSSOS) + 1 + i for i in range(len(self.malhas))]}]
        for i, (nome, pai, onde) in enumerate(OSSOS):
            de = (0, 0, 0) if pai is None else OSSOS[pai][2]
            no = {"name": nome, "translation": [float(a - b) for a, b in zip(onde, de)]}
            filhos = [k + 1 for k, o in enumerate(OSSOS) if o[1] == i]
            if filhos:
                no["children"] = filhos
            nos.append(no)
        nos += [{"name": m["name"], "mesh": i, "skin": 0} for i, m in enumerate(self.malhas)]
        inversas = np.tile(np.eye(4), (len(OSSOS), 1, 1))
        inversas[:, 3, :3] = [[-c for c in o[2]] for o in OSSOS]
        pele_ = {"inverseBindMatrices": self.dados(inversas.reshape(-1, 16).astype("f"), "MAT4"), "joints": list(range(1, len(OSSOS) + 1)), "skeleton": 1}
        g = {"asset": {"version": "2.0", "generator": "construir_soldados.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nos, "meshes": self.malhas, "skins": [pele_],
             "materials": [{"name": n, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.9}} for n in self.materiais],
             "accessors": self.leitores, "bufferViews": self.vistas, "buffers": [{"byteLength": len(self.bin)}]}
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        self.bin += b"\0" * (-len(self.bin) % 4)
        with open(caminho, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(self.bin)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(self.bin), 0x004E4942) + self.bin)


def por_expressoes(partes, deltas):
    for _, m in partes:
        m.formas = {nome: d[m.origem] for nome, d in deltas.items()}


def soldado(base, nome):
    ficha = VARIANTES[nome]
    cru = base.montar(ficha)
    corpo = Corpo(base, cru)
    rosto = Rosto(corpo)
    deltas = {}
    for expressao, formas in EXPRESSOES.items():
        deltas[expressao] = corpo.transformar(cru + sum(a * base.forma(n) for n, a in formas.items())) - corpo.v
    a = Arquivo()
    cabeca, maos = pele(corpo)
    dentes = juntar([Malha.da_base(corpo, base.faces["helper-upper-teeth"]), Malha.da_base(corpo, base.faces["helper-lower-teeth"])])
    partes = [("pele", cabeca), ("olho", olhos(corpo)), ("dente", dentes), ("lingua", Malha.da_base(corpo, base.faces["helper-tongue"]))]
    por_expressoes(partes, deltas)
    tris = a.malha("Rosto", partes)

    def para_a_frente(p):
        d = np.stack([p[:, 0] * 4, np.full(len(p), -0.5), np.where(p[:, 1] > rosto.olho[1] + 0.03, -1.0, 0.3)], 1)
        return d / np.linalg.norm(d, axis=1)[:, None]
    for objeto, densidade, altura, comprimento in (
            ("Cabelo", lambda p: rosto.cabelo(p, ficha["calvo"]), rosto.altura_do_cabelo, ficha["cabelo"]),
            ("Barba", rosto.barba, rosto.altura_da_barba, ficha["barba"])):
        pente = para_a_frente if objeto == "Cabelo" else lambda p: np.tile([0, -1.0, -0.2], (len(p), 1))
        partes = [("cabelo", pelo(corpo, densidade, altura, comprimento, ficha["camadas"], pente))]
        por_expressoes(partes, deltas)
        tris += a.malha(objeto, partes)
    cinto, raio = faixa(corpo, ALTURA_DO_CINTO, 0.0125, 0.0135)
    fivela = toro((0, ALTURA_DO_CINTO, -raio * 1.02 - 0.003), 0.0135, 0.0032)
    pano = tunica(corpo)
    tunica_ = [("tunica", pano), ("tunica", gola(corpo, pano)), ("tunica", saia(corpo))]
    tris += a.malha("Corpo", [("pele", maos)] + tunica_ + pernas(corpo) + [("couro", cinto), ("bronze", fivela)])
    tris += a.malha("Manto", manto(corpo))
    tris += a.malha("Gorro", [("feltro", gorro(corpo))])
    os.makedirs(SAIDA, exist_ok=True)
    caminho = os.path.join(SAIDA, nome + ".glb")
    a.gravar(caminho)
    print("GRAVADO", nome, tris, "triangulos", os.path.getsize(caminho) // 1024, "KB |", rosto)
    return corpo, rosto


# ---------------------------------------------------------------- mapa da pele

def mapa_da_pele(corpo, rosto, lado=1024, arquivo="pele_mapa.png", com_barba=True):
    """Imagem que vale para todos: R = sangue (bochecha, nariz, orelha, lábio), G = pelos (sobrancelha e sombra da barba), B = manchas e sulcos."""
    f = corpo.base.faces["body"]
    lugar = np.full((lado, lado, 3), np.nan)
    uv = corpo.base.vt[f[:, :, 1]] * [1, -1] + [0, 1]
    pos = corpo.v[f[:, :, 0]]
    for q in range(len(f)):
        for tri in ((0, 1, 2), (0, 2, 3)):
            t = uv[q, tri] * lado
            x0, y0 = np.maximum(np.floor(t.min(0)).astype(int) - 1, 0)
            x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int) + 2, lado)
            d = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
            if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
                continue
            xs, ys = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            b = ((xs - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (ys - t[0, 1])) / d
            c = ((t[1, 0] - t[0, 0]) * (ys - t[0, 1]) - (xs - t[0, 0]) * (t[1, 1] - t[0, 1])) / d
            dentro = (b > -0.06) & (c > -0.06) & (b + c < 1.06)
            p = pos[q, tri[0]] + b[..., None] * (pos[q, tri[1]] - pos[q, tri[0]]) + c[..., None] * (pos[q, tri[2]] - pos[q, tri[0]])
            lugar[y0:y1, x0:x1][dentro] = p[dentro]
    vale = ~np.isnan(lugar[..., 0])
    p = np.where(vale[..., None], lugar, 0).reshape(-1, 3)
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    o, b, frente = rosto.olho, rosto.boca_y, z < rosto.orelha[2] - 0.02
    mancha = lambda cx, cy, rx, ry: np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2)) * frente
    labio = suave(1.15, 0.85, np.hypot(x / 0.0145, (y - b - 0.0003) / np.where(y > b, 0.0046, 0.0058))) * frente
    sangue = 0.35 + 0.32 * mancha(0.024, o[1] - 0.022, 0.014, 0.012) + 0.4 * mancha(0, rosto.nariz[1], 0.0085, 0.009) + 0.55 * labio
    sangue += 0.3 * (np.hypot((z - rosto.orelha[2]) / 0.018, (y - rosto.orelha[1]) / 0.026) < 1) * (x > rosto.orelha[0] - 0.006)
    sangue += 0.18 * (y < 0.53) * suave(0.5, 0.45, y)  # mãos
    arco = o[1] + 0.0128 + 0.0035 * np.sin(np.clip((x - 0.007) / 0.026, 0, 1) * 2.6)
    r = np.random.default_rng(1)
    fio = r.normal(size=(lado // 2, lado // 2)).repeat(2, 0).repeat(2, 1).reshape(-1)
    grosso = np.interp(x, [0.004, 0.008, 0.016, 0.028, 0.034], [0, 0.0027, 0.0031, 0.0018, 0])
    sobrancelha = suave(1.25, 0.55, np.abs(y - arco) / np.maximum(grosso, 1e-5) + 0.16 * fio) * (grosso > 1e-5) * frente
    na_cabeca = y > 0.83
    sombra = np.where(na_cabeca, np.maximum(rosto.barba(p) * 0.5 * com_barba, rosto.cabelo(p) * 0.85), 0)
    pelos = np.maximum(sobrancelha, sombra)
    k = np.stack([p @ r.normal(size=3) * 90 + r.uniform(0, 6) for _ in range(12)])
    manchas = 0.5 + 0.09 * np.sin(k).sum(0) * 0.6
    manchas -= 0.22 * mancha(0.0165, o[1] - 0.0125, 0.011, 0.0035)  # olheira
    manchas -= 0.12 * np.exp(-((y - b) / 0.0009) ** 2) * (x < 0.015) * frente * 3
    dados = np.stack([sangue, pelos, manchas], 1).reshape(lado, lado, 3)
    dados[~vale] = [0.35, 0, 0.5]
    Image.fromarray((np.clip(dados, 0, 1) * 255).astype("u1")).save(os.path.join(SAIDA, arquivo))


def imagem_do_olho(lado=256):
    y, x = np.mgrid[0:lado, 0:lado] / (lado - 1) * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    raios = np.random.default_rng(2).uniform(0.6, 1.0, 180)[((a + math.pi) / math.tau * 179).astype(int)]
    branco = np.stack([0.80 - 0.1 * r, 0.75 - 0.16 * r, 0.70 - 0.17 * r], -1)
    # A cor da íris é pintada no jogo: aqui vai só a claridade.
    iris = (raios * (0.55 + 0.6 * np.clip(r / 0.42, 0, 1)))[..., None] * [0.42, 0.29, 0.18]
    iris *= (1 - 0.75 * suave(0.36, 0.43, r))[..., None]
    c = branco + (iris - branco) * suave(0.45, 0.415, r)[..., None]
    c = c * (1 - suave(0.19, 0.165, r))[..., None] + 0.012 * suave(0.19, 0.165, r)[..., None]
    Image.fromarray((np.clip(c, 0, 1) * 255).astype("u1")).save(os.path.join(SAIDA, "olho_cor.png"))


def principal():
    base = Base(sys.argv[1])
    pedidos = sys.argv[2:] or list(VARIANTES)
    os.makedirs(SAIDA, exist_ok=True)
    for nome in pedidos:
        corpo, rosto = soldado(base, nome)
        if nome == "recruta_a":
            mapa_da_pele(corpo, rosto)
            imagem_do_olho()


if __name__ == "__main__":
    principal()
