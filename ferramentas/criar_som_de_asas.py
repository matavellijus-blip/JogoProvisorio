"""Faz o som de um pombo que levanta voo: batidas de asa que se afastam. Tudo é calculado aqui, sem gravação de ninguém.
Rodar na raiz do projeto: python ferramentas/criar_som_de_asas.py. Depois, abrir o Godot (ou rodar com --import)."""
import numpy as np

from criar_sons_de_pancada import TAXA, filtrar, gravar, tempo

if __name__ == "__main__":
    sorte = np.random.default_rng(41)
    t = tempo(1.5)
    som = np.zeros(len(t))
    quando = 0.02
    for i in range(13):
        depois = np.maximum(t - quando, 0)
        # Cada batida é um estalo seco das penas e o ar que ela empurra.
        folego = filtrar(sorte.standard_normal(len(t)), 260, 1500) * np.exp(-depois * 34)
        estalo = filtrar(sorte.standard_normal(len(t)), 1500, 5200) * np.exp(-depois * 110)
        som += (t >= quando) * (1.0 * folego + 0.8 * estalo) * 0.86**i
        quando += 0.085 + 0.004 * i + 0.006 * sorte.random()
    gravar("pombo_voo", som, 0.7)
