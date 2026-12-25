"""Pinta as paredes e o mosaico da casa romana e grava arte/texturas/afresco_*.png e mosaico_*.jpg.
Cada afresco é só a tinta, com transparência: o reboco, o desgaste e as falhas ficam por conta de
arte/sombras/parede_gasta.gdshader. A imagem se repete de lado.

Referência: o "estilo linear" (ou das catacumbas), de linhas vermelhas e verdes sobre o branco, comum no século III e no
começo do IV: https://ostia-antica.org/dict/topics/paintings/mols.htm. Os desenhos daqui são criação, não cópia.
Uso: python ferramentas/pintar_casa_romana.py (precisa de pillow e numpy)."""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SAIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "arte", "texturas")
VERMELHO, VERDE, OCRE, VINHO = (138, 38, 24), (70, 92, 58), (182, 122, 48), (84, 30, 26)
CREME, AZUL = (226, 208, 172), (78, 104, 112)
# Pintado no dobro do tamanho e reduzido no fim.
ESCALA = 2


class Parede:
    """Folha em metros, com o zero no canto de baixo da esquerda."""

    def __init__(self, largura, altura, pontos_por_metro=440):
        self.largura, self.altura, self.ppm = largura, altura, pontos_por_metro * ESCALA
        self.folha = Image.new("RGBA", (round(largura * self.ppm), round(altura * self.ppm)), (0, 0, 0, 0))
        self.pincel = ImageDraw.Draw(self.folha)

    def ponto(self, x, y):
        return (x * self.ppm, (self.altura - y) * self.ppm)

    def faixa(self, x0, x1, y0, y1, cor, forca=255):
        self.pincel.rectangle([*self.ponto(x0, y1), *self.ponto(x1, y0)], fill=(*cor, forca))

    def linha(self, pontos, grossura, cor, forca=235):
        """Traço de mão: treme um pouco, e o pincel carrega mais ou menos tinta."""
        for (xa, ya), (xb, yb) in zip(pontos, pontos[1:]):
            passos = max(int(math.hypot(xb - xa, yb - ya) / (grossura * 0.18)), 1)
            fase = sorte.uniform(0, 9)
            for i in range(passos + 1):
                t = i / passos
                nx, ny = yb - ya, xa - xb
                d = max(math.hypot(nx, ny), 1e-6)
                fora = 0.0022 * math.sin(t * d * 5 + fase) + 0.0008 * math.sin(t * d * 31 + fase)
                x, y = xa + (xb - xa) * t + nx / d * fora, ya + (yb - ya) * t + ny / d * fora
                r = grossura / 2 * (0.88 + 0.14 * math.sin(t * d * 13 + fase * 2)) * self.ppm
                px, py = self.ponto(x, y)
                self.pincel.ellipse([px - r, py - r, px + r, py + r], fill=(*cor, forca))

    def moldura(self, x0, x1, y0, y1, grossura, cor):
        s = grossura * 0.8
        for a, b in (((x0 - s, y0), (x1 + s * 0.6, y0)), ((x1, y0 - s * 0.5), (x1, y1 + s)), ((x1 + s, y1), (x0 - s * 0.4, y1)), ((x0, y1 + s * 0.6), (x0, y0 - s))):
            self.linha([a, b], grossura, cor)

    def mancha(self, x, y, a, b, giro, cor, forca=235):
        """Pincelada oval."""
        c, s = math.cos(giro), math.sin(giro)
        self.pincel.polygon([self.ponto(x + a * math.cos(t) * c - b * math.sin(t) * s, y + a * math.cos(t) * s + b * math.sin(t) * c) for t in [math.tau * k / 14 for k in range(14)]], fill=(*cor, forca))

    def guirlanda(self, x0, x1, y, cai, cor=VERDE):
        n = int((x1 - x0) / 0.028)
        curva = [(x0 + (x1 - x0) * i / n, y - cai * math.sin(math.pi * i / n)) for i in range(n + 1)]
        self.linha(curva, 0.007, VINHO, 200)
        for i, (x, yy) in enumerate(curva):
            for lado in (-1, 1):
                self.mancha(x, yy + lado * 0.014, 0.019, 0.0065, lado * 0.9 + sorte.uniform(-0.3, 0.3), cor if sorte.random() < 0.8 else OCRE, 220)
            if i % 5 == 2:
                self.mancha(x, yy - 0.014, 0.011, 0.011, 0, VERMELHO)
        for x in (x0, x1):
            self.linha([(x, y), (x - 0.02, y - 0.09)], 0.008, VERMELHO)
            self.linha([(x, y), (x + 0.018, y - 0.11)], 0.008, VERMELHO)
            self.mancha(x, y, 0.016, 0.016, 0, VERMELHO)

    def passaro(self, x, y, s, vira=1):
        def p(a, b):
            return (x + a * s * vira, y + b * s)
        self.mancha(*p(0, 0), 0.075 * s, 0.036 * s, 0.35 * vira, AZUL)
        self.mancha(*p(0.01, -0.012), 0.05 * s, 0.02 * s, 0.3 * vira, CREME, 210)
        self.mancha(*p(0.075, 0.05), 0.026 * s, 0.024 * s, 0, AZUL)
        self.linha([p(0.1, 0.05), p(0.125, 0.045)], 0.008 * s, OCRE)
        self.linha([p(-0.06, -0.02), p(-0.16, -0.075)], 0.02 * s, AZUL)
        self.linha([p(-0.05, -0.03), p(-0.14, -0.095)], 0.012 * s, VINHO)
        self.linha([p(-0.03, 0.02), p(-0.1, -0.015)], 0.018 * s, VINHO, 200)
        for a in (-0.005, 0.022):
            self.linha([p(a, -0.03), p(a + 0.006, -0.085)], 0.006 * s, VERMELHO)
        self.mancha(*p(0.082, 0.056), 0.0045 * s, 0.0045 * s, 0, (25, 18, 14))
        self.linha([p(-0.14, -0.088), p(0.15, -0.088)], 0.008 * s, VERDE)
        for a in (-0.1, 0.05, 0.12):
            self.mancha(*p(a, -0.1), 0.02 * s, 0.007 * s, -0.8, VERDE)

    def taca(self, x, y, s):
        """Vaso de duas alças com ramos."""
        for i in range(9):
            t = (i - 4) / 4
            topo = (x + t * 0.13 * s, y + (0.2 - 0.07 * t * t) * s)
            self.linha([(x + t * 0.03 * s, y + 0.07 * s), topo], 0.005 * s, VERDE)
            for k in range(3):
                q = 0.45 + 0.25 * k
                self.mancha(x + t * (0.03 + 0.1 * q) * s, y + (0.07 + (0.13 - 0.07 * t * t) * q) * s, 0.016 * s, 0.007 * s, t + (0.8 if k % 2 else 2.2), VERDE, 220)
            self.mancha(*topo, 0.012 * s, 0.012 * s, 0, VERMELHO if i % 2 else OCRE)
        self.pincel.polygon([self.ponto(x + a * s, y + b * s) for a, b in ((-0.065, 0.075), (0.065, 0.075), (0.056, 0.0), (0.03, -0.05), (0.012, -0.065), (0.012, -0.09), (0.035, -0.105), (-0.035, -0.105), (-0.012, -0.09), (-0.012, -0.065), (-0.03, -0.05), (-0.056, 0.0))], fill=(*OCRE, 240))
        self.linha([(x - 0.065 * s, y + 0.075 * s), (x + 0.065 * s, y + 0.075 * s)], 0.012 * s, VINHO)
        self.linha([(x + 0.03 * s, y + 0.055 * s), (x + 0.028 * s, y - 0.03 * s)], 0.014 * s, VINHO, 120)
        for lado in (-1, 1):
            self.linha([(x + lado * a * s, y + b * s) for a, b in ((0.058, 0.055), (0.095, 0.06), (0.1, 0.015), (0.05, -0.02))], 0.009 * s, VINHO)

    def pe_de_marmore(self, x0, x1, y0, y1, fundo, veio):
        """Placa pintada que imita mármore, com veios atravessados."""
        self.faixa(x0, x1, y0, y1, fundo)
        for _ in range(int((x1 - x0) * 16)):
            x, y = sorte.uniform(x0, x1), sorte.uniform(y0, y1)
            pontos = [(x, y)]
            for _ in range(5):
                x, y = x + sorte.uniform(0.01, 0.05), y + sorte.uniform(-0.005, 0.045)
                pontos.append((min(max(x, x0 + 0.005), x1 - 0.005), min(max(y, y0 + 0.005), y1 - 0.005)))
            self.linha(pontos, sorte.uniform(0.003, 0.009), veio, 130)

    def gravar(self, nome):
        w, h = self.folha.size
        # Junta as beiradas de lado com o que o pincel passou da folha, e dá a textura das cerdas.
        dados = np.asarray(self.folha.resize((w // ESCALA, h // ESCALA), Image.LANCZOS)).astype(np.float32)
        acaso = np.random.default_rng(4)
        cerdas = np.asarray(Image.fromarray((acaso.random((h // ESCALA, w // ESCALA)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.3))).astype(np.float32)
        nuvem = np.asarray(Image.fromarray((acaso.random((24, 18)) * 255).astype(np.uint8)).resize((w // ESCALA, h // ESCALA), Image.BICUBIC)).astype(np.float32) / 255
        dados[..., 3] *= np.clip(0.72 + (cerdas - 127) / 90 + 0.35 * nuvem, 0.35, 1)
        dados[..., :3] *= (0.86 + 0.24 * nuvem)[..., None]
        # Onde não há tinta, a cor vizinha evita beiras escuras.
        cheia = dados[..., 3] > 3
        dados[..., :3][~cheia] = (150, 90, 66)
        Image.fromarray(np.clip(dados, 0, 255).astype(np.uint8)).save(os.path.join(SAIDA, nome + ".png"))
        print("PINTADO", nome, w // ESCALA, h // ESCALA)


sorte = random.Random(12)


def afresco_claro():
    """Fundo branco e linhas: o vestíbulo e o corredor. 2,4 m de largura, 3,3 de altura."""
    p = Parede(2.4, 3.3)
    p.faixa(0, 2.4, 0, 0.14, VINHO)
    p.pe_de_marmore(0.0, 1.2, 0.16, 0.8, (206, 178, 128), (134, 70, 44))
    p.pe_de_marmore(1.2, 2.4, 0.16, 0.8, (176, 104, 74), (92, 38, 30))
    for x in (0.0, 1.2, 2.4):
        p.faixa(x - 0.03, x + 0.03, 0.14, 0.82, VINHO)
    p.faixa(0, 2.4, 0.8, 0.9, VERMELHO)
    p.linha([(0, 0.925), (2.4, 0.925)], 0.012, VERDE)
    p.faixa(0, 2.4, 2.9, 2.97, VERMELHO)
    p.linha([(0, 2.86), (2.4, 2.86)], 0.01, VERDE)
    p.linha([(0, 3.12), (2.4, 3.12)], 0.012, OCRE)
    # Um painel largo e um estreito.
    for x in (0.0, 1.62, 2.4):
        p.faixa(x - 0.032, x + 0.032, 0.9, 2.9, VERMELHO)
    p.moldura(0.13, 1.49, 1.05, 2.75, 0.013, VERDE)
    p.moldura(0.2, 1.42, 1.13, 2.67, 0.006, VERMELHO)
    p.guirlanda(0.32, 0.81, 2.56, 0.1)
    p.guirlanda(0.81, 1.3, 2.56, 0.1)
    p.passaro(0.8, 1.82, 1.5)
    for x, y, a in ((0.2, 1.13, 0.8), (1.42, 1.13, 2.4), (0.2, 2.67, -0.8), (1.42, 2.67, -2.4)):
        for d in (-0.5, 0, 0.5):
            p.mancha(x + 0.05 * math.cos(a + d), y + 0.05 * math.sin(a + d), 0.04, 0.009, a + d, VERDE)
    p.moldura(1.72, 2.3, 1.05, 2.75, 0.01, VERDE)
    p.taca(2.01, 1.72, 1.35)
    p.linha([(2.01, 2.69), (2.01, 2.12)], 0.006, OCRE)
    for k in range(6):
        p.mancha(2.01, 2.62 - k * 0.09, 0.014, 0.02, 0, VERMELHO if k % 2 else VERDE)
    p.gravar("afresco_claro")


def afresco_do_patio():
    """Painéis vermelhos e ocres separados por faixas brancas, atrás do pórtico. 3 m de largura, 3,3 de altura."""
    p = Parede(3.0, 3.3)
    p.faixa(0, 3, 0, 0.92, VINHO)
    for i in range(4):
        x = i * 0.75
        p.moldura(x + 0.09, x + 0.66, 0.2, 0.76, 0.008, OCRE)
        p.taca(x + 0.375, 0.5, 0.9) if i % 2 else p.moldura(x + 0.2, x + 0.55, 0.32, 0.64, 0.006, CREME)
    p.faixa(0, 3, 0.92, 0.99, CREME)
    p.linha([(0, 0.955), (3, 0.955)], 0.012, VERDE)
    for x0, cor in ((0.1, VERMELHO), (1.6, (190, 132, 58))):
        p.faixa(x0, x0 + 1.3, 1.08, 2.72, cor)
        dentro = CREME if cor == VERMELHO else VERMELHO
        p.moldura(x0 + 0.09, x0 + 1.21, 1.17, 2.63, 0.009, dentro)
        p.moldura(x0 + 0.13, x0 + 1.17, 1.21, 2.59, 0.004, VINHO)
        p.guirlanda(x0 + 0.25, x0 + 1.05, 2.48, 0.16, (102, 118, 70) if cor == VERMELHO else VERDE)
        p.passaro(x0 + 0.65, 1.82, 1.5, -1 if x0 > 1 else 1)
    for x in (0.0, 1.5, 3.0):
        p.linha([(x, 1.0), (x, 2.8)], 0.012, VERDE)
        for k in range(12):
            y = 1.12 + k * 0.14
            for lado in (-1, 1):
                p.mancha(x + lado * 0.026, y, 0.026, 0.008, lado * 0.8 if lado > 0 else math.pi - 0.8, VERDE)
    p.faixa(0, 3, 2.8, 2.9, VERMELHO)
    p.linha([(0, 2.95), (3, 2.95)], 0.012, OCRE)
    p.gravar("afresco_do_patio")


def afresco_do_nicho():
    """Fundo do altar da casa: ramos e estrelas, e duas serpentes. 0,8 por 0,75 m."""
    p = Parede(0.8, 0.75, 640)
    p.faixa(0, 0.8, 0, 0.75, (214, 190, 146))
    p.moldura(0.03, 0.77, 0.03, 0.72, 0.012, VERMELHO)
    p.guirlanda(0.09, 0.4, 0.66, 0.07)
    p.guirlanda(0.4, 0.71, 0.66, 0.07)
    for lado in (-1, 1):
        curva = [(0.4 + lado * (0.33 - 0.27 * t), 0.12 + 0.035 * math.sin(t * 13)) for t in [k / 26 for k in range(27)]]
        p.linha(curva, 0.02, OCRE)
        p.linha(curva, 0.006, VINHO, 170)
        p.linha([(0.4 + lado * 0.06, 0.13), (0.4 + lado * 0.05, 0.19)], 0.018, OCRE)
        p.linha([(0.4 + lado * 0.05, 0.19), (0.4 + lado * 0.03, 0.2)], 0.012, VERMELHO)
    p.gravar("afresco_do_nicho")


def mosaico():
    """Pedrinhas brancas e pretas, em um desenho que se repete a cada 1,2 m."""
    n, lado = 96, 1024
    y, x = np.mgrid[0:n, 0:n]
    u, v = (x + 0.5) / n * 2 % 1 - 0.5, (y + 0.5) / n * 2 % 1 - 0.5
    casa = (x * 2 // n + y * 2 // n) % 2
    # Quadros com um losango, e entre eles uma flor de quatro folhas.
    losango = np.abs(u) + np.abs(v)
    flor = np.minimum(np.hypot(np.abs(u) - 0.36, np.abs(v)), np.hypot(u, np.abs(v) - 0.36))
    a, r = np.arctan2(v, u), np.hypot(u, v)
    petala = r < 0.38 * np.abs(np.cos(2 * a)) ** 0.6
    preto = np.where(casa == 0, (losango < 0.44) & (losango > 0.36) | (losango < 0.16), petala & (r > 0.05))
    preto |= (np.maximum(np.abs(u), np.abs(v)) > 0.478)
    acaso = np.random.default_rng(8)
    tom = np.where(preto[..., None], np.array([48, 45, 43]), np.array([206, 197, 178])) * acaso.uniform(0.82, 1.1, (n, n, 1)) + acaso.normal(0, 5, (n, n, 3))
    # Cada pedrinha é um quadrado meio torto dentro da sua casa.
    py, px = np.mgrid[0:lado, 0:lado] / lado * n
    iy, ix = py.astype(int), px.astype(int)
    fy, fx = py - iy - 0.5, px - ix - 0.5
    gira = acaso.uniform(-0.16, 0.16, (n, n))[iy, ix]
    dx, dy = acaso.uniform(-0.05, 0.05, (2, n, n))
    gx, gy = fx + fy * gira + dx[iy, ix], fy - fx * gira + dy[iy, ix]
    borda = 0.435 - np.maximum(np.abs(gx), np.abs(gy))
    pedra = np.clip(borda * 14 + 0.5, 0, 1)
    cor = tom[iy, ix] * pedra[..., None] + np.array([112, 98, 80]) * (1 - pedra[..., None])
    altura = np.clip(borda * 5, 0, 1) * 0.7 + acaso.uniform(0, 0.35, (n, n))[iy, ix] * pedra + (gx * acaso.uniform(-0.4, 0.4, (n, n))[iy, ix]) * pedra
    nx = (np.roll(altura, 1, 1) - np.roll(altura, -1, 1)) * 1.6
    ny = (np.roll(altura, -1, 0) - np.roll(altura, 1, 0)) * 1.6
    normal = np.dstack([nx, ny, np.ones_like(nx)])
    normal = normal / np.linalg.norm(normal, axis=2, keepdims=True) * 0.5 + 0.5
    arm = np.dstack([0.55 + 0.45 * pedra, 0.92 - 0.42 * pedra, np.zeros_like(pedra)])
    for nome, dados in (("cor", cor), ("relevo", normal * 255), ("arm", arm * 255)):
        Image.fromarray(np.clip(dados, 0, 255).astype(np.uint8)).save(os.path.join(SAIDA, "mosaico_%s.jpg" % nome), quality=92)
    print("PINTADO mosaico")


if __name__ == "__main__":
    afresco_claro()
    afresco_do_patio()
    afresco_do_nicho()
    mosaico()
