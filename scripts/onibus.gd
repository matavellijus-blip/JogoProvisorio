class_name Onibus
extends Node3D
## O ônibus da turma em blocos cinzas, o mesmo na saída de casa e na viagem.
## A origem fica no chão, no meio do ônibus. A frente é +Z e a porta fica do lado direito (-X).

const PISO := 0.8
const CORREDOR_DO_FUNDO := Vector3(0, PISO, -4.3)
const BANCO_DO_FUNDO := Vector3(-0.7, PISO, -4.4)
## Corredor na altura da porta, o vão da porta e o chão do lado de fora.
const CORREDOR_DA_PORTA := Vector3(0, PISO, 4.35)
const VAO_DA_PORTA := Vector3(-0.95, PISO, 4.35)
const FORA_DA_PORTA := Vector3(-1.9, 0, 4.35)
const EIXO_DA_FRENTE := 3.1
const EIXO_DE_TRAS := -3.3

@onready var _porta: Node3D = $Porta


func abrir_porta(duracao := 0.7) -> void:
	await _deslizar_porta(-0.9, duracao)


func fechar_porta(duracao := 0.7) -> void:
	await _deslizar_porta(0.0, duracao)


## Põe o ônibus em um ponto do caminho. Cada eixo segue a curva, como em um ônibus de verdade.
func seguir(caminho: Curve3D, avanco: float) -> void:
	var tras := caminho.sample_baked(avanco + EIXO_DE_TRAS, true)
	var frente := caminho.sample_baked(avanco + EIXO_DA_FRENTE, true)
	var rumo := (frente - tras).normalized()
	position = tras - rumo * EIXO_DE_TRAS
	rotation.y = atan2(rumo.x, rumo.z)


func _deslizar_porta(z: float, duracao: float) -> void:
	var deslizar := create_tween().set_trans(Tween.TRANS_SINE)
	deslizar.tween_property(_porta, "position:z", z, duracao)
	await deslizar.finished
