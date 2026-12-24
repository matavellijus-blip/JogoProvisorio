class_name Cidade
extends Node3D
## As ruas quase vazias por onde o ônibus passa, ao sul da catedral, e a avenida diante dela.
## Usa as mesmas medidas da planta: a avenida da catedral continua para o sul (z cresce para sul).
## A cena cenas/cidade.tscn e os modelos vêm de ferramentas/construir_cidade.py.

const CHAO := Catedral.JARDIM
const RUA := CHAO + 0.03
## Calçada do lado da catedral, onde a turma desce.
const CALCADA := CHAO + 0.06
