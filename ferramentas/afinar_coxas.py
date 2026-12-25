"""Afina as coxas que ficam escondidas debaixo da saia da túnica, para elas não atravessarem o pano nos passos longos.
Muda só a posição dos pontos, dentro do próprio .glb. Rodar uma vez depois de construir os corpos, na raiz do projeto:
python ferramentas/afinar_coxas.py arte/modelos/personagens/soldados/*.glb arte/modelos/personagens/povo/*.glb"""
import json
import struct
import sys

import numpy as np

FINA = 0.66
MARCA = "coxas_afinadas"
TIPOS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def ler(caminho):
    dados = open(caminho, "rb").read()
    tamanho = struct.unpack("<I", dados[12:16])[0]
    return json.loads(dados[20:20 + tamanho]), bytearray(dados[28 + tamanho:])


def gravar(caminho, j, binario):
    texto = json.dumps(j, separators=(",", ":")).encode()
    texto += b" " * (-len(texto) % 4)
    total = 28 + len(texto) + len(binario)
    with open(caminho, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(texto), b"JSON") + texto)
        f.write(struct.pack("<I4s", len(binario), b"BIN\0") + binario)


def coluna(j, binario, indice):
    """Vista que escreve direto no binário."""
    a = j["accessors"][indice]
    v = j["bufferViews"][a["bufferView"]]
    partes = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    tipo = np.dtype(TIPOS[a["componentType"]])
    passo = v.get("byteStride", partes * tipo.itemsize)
    inicio = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.ndarray((a["count"], partes), tipo, binario, inicio, (passo, tipo.itemsize))


def afinar(caminho):
    j, binario = ler(caminho)
    if j["asset"].get("extras", {}).get(MARCA):
        return "já estava"
    corpo = next(m for m in j["meshes"] if m["name"] == "Corpo")
    nome = lambda p: j["materials"][p["material"]]["name"]
    saias = [p for p in corpo["primitives"] if nome(p).startswith(("tunica", "sebastiao_tunica"))]
    if not saias:
        return "sem saia"
    barra = min(coluna(j, binario, p["attributes"]["POSITION"])[:, 1].min() for p in saias)
    juntas = [j["nodes"][n]["name"] for n in j["skins"][0]["joints"]]
    mudou = 0
    for p in corpo["primitives"]:
        if nome(p) not in ("pele", "calca"):
            continue
        onde = coluna(j, binario, p["attributes"]["POSITION"])
        osso = coluna(j, binario, p["attributes"]["JOINTS_0"])
        peso = coluna(j, binario, p["attributes"]["WEIGHTS_0"]).astype(float)
        peso /= peso.sum(axis=1, keepdims=True)
        for lado in ("CoxaE", "CoxaD"):
            quanto = (peso * (osso == juntas.index(lado))).sum(axis=1)
            dela = quanto > 0.3
            if not dela.any():
                continue
            # O meio da perna, faixa por faixa, da barra até a virilha.
            y = onde[:, 1]
            meio = np.array([onde[dela][:, 0].mean(), onde[dela][:, 2].mean()])
            sobe = np.clip((y - barra - 0.005) / 0.06, 0, 1)
            escala = 1 - (1 - FINA) * (sobe * sobe * (3 - 2 * sobe)) * quanto
            for eixo, centro in ((0, meio[0]), (2, meio[1])):
                onde[:, eixo] = centro + (onde[:, eixo] - centro) * escala
            mudou += int((escala < 0.99).sum())
        a = j["accessors"][p["attributes"]["POSITION"]]
        a["min"], a["max"] = onde.min(axis=0).tolist(), onde.max(axis=0).tolist()
    if mudou == 0:
        return "nada a afinar"
    j["asset"].setdefault("extras", {})[MARCA] = True
    gravar(caminho, j, binario)
    return "%d pontos, barra em %.2f" % (mudou, barra)


if __name__ == "__main__":
    for caminho in sys.argv[1:]:
        print(caminho, afinar(caminho))
