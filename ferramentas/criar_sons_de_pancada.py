"""Faz os sons do espancamento de "O fim": bastão no corpo, bastão quebrando osso, corpo que cai e pontapé.
Tudo é calculado aqui, sem gravação de ninguém. Rodar na raiz do projeto: python ferramentas/criar_sons_de_pancada.py
Depois, abrir o Godot (ou rodar com --import)."""
import wave

import numpy as np

TAXA = 44100
PASTA = "audio/provisorio/%s.wav"


def tempo(duracao):
    return np.arange(int(TAXA * duracao)) / TAXA


def filtrar(som, de, ate):
    """Deixa passar só as frequências entre "de" e "ate", com bordas suaves."""
    espectro = np.fft.rfft(som)
    f = np.maximum(np.fft.rfftfreq(len(som), 1 / TAXA), 1.0)
    return np.fft.irfft(espectro / (1 + (de / f) ** 4) / (1 + (f / ate) ** 4), len(som))


def baque(t, grave, fim, queda):
    """Tambor surdo do peito: um tom grave que desce depressa."""
    fase = 2 * np.pi * np.cumsum(fim + (grave - fim) * np.exp(-t * 38)) / TAXA
    return np.sin(fase) * np.exp(-t * queda)


def pancada(sorte, peso):
    t = tempo(0.62)
    ruido = sorte.standard_normal(len(t))
    corpo = baque(t, 150 - 40 * peso, 46 + 8 * sorte.random(), 13 - 3 * peso)
    carne = filtrar(ruido, 160, 900) * np.exp(-t * 42)
    tapa = filtrar(ruido, 1200, 5200) * np.exp(-t * 120)
    # A madeira vibra logo depois do choque.
    tom = 310 + 90 * sorte.random()
    pau = sum(np.sin(2 * np.pi * tom * k * t + k) * np.exp(-t * (46 + 22 * k)) / k for k in (1, 2.76, 5.4))
    pano = filtrar(sorte.standard_normal(len(t)), 500, 2600) * np.exp(-((t - 0.12) / 0.07) ** 2)
    return 1.1 * corpo + 2.1 * carne + 1.0 * tapa + 0.2 * pau + 0.05 * pano


def estalo(sorte):
    """Osso: três rachaduras curtas em cima da pancada."""
    som = pancada(sorte, 0.8)
    t = tempo(0.62)
    for quando, forca in ((0.012, 1.0), (0.03, 0.7), (0.052, 0.45)):
        depois = np.maximum(t - quando, 0)
        som += forca * 2.4 * filtrar(sorte.standard_normal(len(t)), 900, 3600) * (t >= quando) * np.exp(-depois * 170)
    return som


def tombo(sorte):
    """O corpo no chão: joelhos ou peito primeiro, o resto logo depois, e a terra."""
    t = tempo(0.9)
    som = np.zeros(len(t))
    for quando, forca in ((0.0, 1.0), (0.09, 0.6), (0.19, 0.3)):
        depois = np.maximum(t - quando, 0)
        som += forca * baque(depois, 105, 38, 15) * (t >= quando)
        som += forca * 1.6 * filtrar(sorte.standard_normal(len(t)), 90, 520) * (t >= quando) * np.exp(-depois * 26)
    return som + 0.25 * filtrar(sorte.standard_normal(len(t)), 900, 4200) * np.exp(-((t - 0.16) / 0.13) ** 2)


def gravar(nome, som, volume):
    som = np.tanh(som / np.max(np.abs(som)) * 1.7)
    som[-800:] *= np.linspace(1, 0, 800)
    pontos = (som / np.max(np.abs(som)) * volume * 32767).astype("<i2")
    with wave.open(PASTA % nome, "wb") as arquivo:
        arquivo.setnchannels(1)
        arquivo.setsampwidth(2)
        arquivo.setframerate(TAXA)
        arquivo.writeframes(pontos.tobytes())


if __name__ == "__main__":
    for i in range(5):
        gravar("fim_pancada_%d" % (i + 1), pancada(np.random.default_rng(20 + i), i / 4), 0.92)
    gravar("fim_osso", estalo(np.random.default_rng(31)), 0.95)
    gravar("fim_tombo", tombo(np.random.default_rng(32)), 0.9)
    gravar("fim_pontape", filtrar(pancada(np.random.default_rng(33), 1.0), 30, 700), 0.9)
