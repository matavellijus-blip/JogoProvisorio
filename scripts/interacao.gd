class_name Interacao
extends Node3D
## Algo com que o santo pode mexer: uma pessoa, um jarro, um saco. A posição do nó é no chão.
## De longe aparece só um ponto dourado; de perto, a tecla e o que ela faz. Quem escolhe é o nó Interacoes.

signal usada

const PONTO := "•"
const COR := Color(1.0, 0.84, 0.42)

## Distância, para cada lado, em que o santo alcança.
@export var alcance := 1.1
@export var altura := 2.15
## Maior que zero: é preciso segurar o botão por este tempo.
@export var segurar := 0.0
## Outra ação só mostra a tecla dela, como "cima" ao pé de uma escada.
@export var acao := "interagir"

## Quando dois pontos se encostam, o de maior vantagem é o que aparece.
var vantagem := 0.0
var ativa := true
var dica: Dictionary = {}
## De 0 a 1, enquanto o jogador segura o botão.
var progresso := 0.0

var _aviso: Label3D
var _barra: MeshInstance3D


func _ready() -> void:
	add_to_group("interacoes")
	_aviso = Label3D.new()
	_aviso.pixel_size = 0.0042
	_aviso.font_size = 64
	_aviso.outline_size = 22
	_aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_aviso.no_depth_test = true
	_aviso.render_priority = 5
	_aviso.outline_render_priority = 4
	_aviso.position.y = altura
	add_child(_aviso)
	_barra = MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = Vector3(1, 0.07, 0.02)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COR
	material.no_depth_test = true
	malha.material = material
	_barra.mesh = malha
	_barra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barra.position.y = altura - 0.36
	add_child(_barra)
	esconder()


func alcanca(ponto: Vector3) -> bool:
	return absf(ponto.x - global_position.x) <= alcance and absf(ponto.y - global_position.y) < 1.0


func distancia(ponto: Vector3) -> float:
	return absf(ponto.x - global_position.x) + 4.0 * absf(ponto.y - global_position.y) - vantagem


## A tecla e o texto, quando o santo está ao alcance.
func destacar() -> void:
	_aviso.visible = true
	_aviso.modulate = COR
	_aviso.text = "[ %s ]  %s" % [PainelDeBotao.tecla(acao), dica["pt" if Legenda.em_portugues else "en"]]
	_barra.visible = progresso > 0.0
	_barra.scale.x = maxf(progresso, 0.01)


func insinuar() -> void:
	_aviso.visible = true
	_aviso.modulate = Color(COR, 0.75)
	_aviso.text = PONTO
	_barra.visible = false


func esconder() -> void:
	_aviso.visible = false
	_barra.visible = false
