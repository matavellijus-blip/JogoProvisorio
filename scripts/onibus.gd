class_name Onibus
extends Node3D
## O ônibus da turma, o mesmo na saída de casa e na viagem.
## A origem fica no chão, no meio do ônibus. A frente é +Z e a porta fica do lado direito (-X).
## Os modelos vêm de ferramentas/construir_onibus.py.

const PISO := 0.8
const CORREDOR_DO_FUNDO := Vector3(0, PISO, -4.3)
const BANCO_DO_FUNDO := Vector3(-0.7, PISO, -4.4)
## Corredor na altura da porta, o vão da porta e o chão do lado de fora.
const CORREDOR_DA_PORTA := Vector3(0, PISO, 4.35)
const VAO_DA_PORTA := Vector3(-0.95, PISO, 4.35)
const FORA_DA_PORTA := Vector3(-1.9, 0, 4.35)
const EIXO_DA_FRENTE := 5.6
const EIXO_DE_TRAS := -1.7
const RAIO_DA_RODA := 0.48
## Quanto cada folha da porta gira para fora, em graus.
const PORTA_ABERTA := 88.0
## Quanto o degrau entra embaixo do ônibus quando a porta fecha.
const DEGRAU_RECOLHIDO := 0.34

## 0 = fechada, 1 = aberta.
var _abertura := 1.0:
	set(valor):
		_abertura = valor
		_folha_de_tras.rotation_degrees.y = -PORTA_ABERTA * valor
		_folha_da_frente.rotation_degrees.y = 180.0 + PORTA_ABERTA * valor
		_degrau.position.x = DEGRAU_RECOLHIDO * (1.0 - valor)
var _posicao_anterior := Vector3.ZERO

@onready var _folha_de_tras: Node3D = $Porta/FolhaDeTras
@onready var _folha_da_frente: Node3D = $Porta/FolhaDaFrente
@onready var _degrau: Node3D = $Porta/Degrau
@onready var _da_frente: Array[Node3D] = [$Rodas/FrenteDireita, $Rodas/FrenteEsquerda]
@onready var _rodas: Array[Node] = $Rodas.get_children()


func _ready() -> void:
	_abertura = 1.0
	_posicao_anterior = position


## As rodas giram conforme o chão que o ônibus percorre, seja quem for que o mova.
func _process(_delta: float) -> void:
	var andou := (position - _posicao_anterior).dot(basis.z)
	_posicao_anterior = position
	for roda: Node3D in _rodas:
		roda.rotation.x = wrapf(roda.rotation.x + andou / RAIO_DA_RODA, -PI, PI)


func abrir_porta(duracao := 0.7) -> void:
	await _mover_porta(1.0, duracao)


func fechar_porta(duracao := 0.7) -> void:
	await _mover_porta(0.0, duracao)


## Põe o ônibus em um ponto do caminho. Cada eixo segue a curva, como em um ônibus de verdade.
func seguir(caminho: Curve3D, avanco: float) -> void:
	var tras := caminho.sample_baked(avanco + EIXO_DE_TRAS, true)
	var frente := caminho.sample_baked(avanco + EIXO_DA_FRENTE, true)
	var rumo := (frente - tras).normalized()
	position = tras - rumo * EIXO_DE_TRAS
	rotation.y = atan2(rumo.x, rumo.z)
	# As rodas da frente apontam para onde o caminho vai.
	var adiante := caminho.sample_baked(avanco + EIXO_DA_FRENTE + 0.5, true) - frente
	for roda in _da_frente:
		roda.rotation.y = wrapf(atan2(adiante.x, adiante.z) - rotation.y, -PI, PI)


func _mover_porta(abertura: float, duracao: float) -> void:
	var mover := create_tween().set_trans(Tween.TRANS_SINE)
	mover.tween_property(self, "_abertura", abertura, duracao)
	await mover.finished
