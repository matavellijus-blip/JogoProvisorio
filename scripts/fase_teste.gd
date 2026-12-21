extends Node3D
## Regras da fase de teste: barras na tela, pontos de retorno, morte e fim.

const COR_FOLEGO := Color(0.35, 0.7, 0.4)
const COR_EXAUSTO := Color(0.5, 0.5, 0.5)

## Abaixo desta altura, a queda é mortal.
@export var altura_mortal := -6.0

var tempo := 0.0
var terminou := false
var mortes := 0

var _retorno := Vector3.ZERO
var _reaparecendo := false

@onready var raphael: Raphael = $Raphael
@onready var _camera: Camera3D = $Camera
@onready var _barra_vida: ColorRect = $Tela/Vida/Valor
@onready var _barra_folego: ColorRect = $Tela/Folego/Valor
@onready var _texto_tempo: Label = $Tela/Tempo
@onready var _texto_fim: Label = $Tela/Fim


func _ready() -> void:
	_retorno = raphael.global_position
	_texto_fim.visible = false
	raphael.morreu.connect(_ao_morrer)
	for ponto: PontoDeLuz in $PontosDeLuz.get_children():
		ponto.tocado.connect(_ao_tocar_luz)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("recomecar"):
		Impacto.tempo_normal()
		get_tree().reload_current_scene()


func _process(delta: float) -> void:
	_barra_vida.anchor_right = lerpf(
		_barra_vida.anchor_right, float(raphael.vida) / raphael.vida_maxima, minf(14.0 * delta, 1.0)
	)
	_barra_folego.anchor_right = raphael.folego / raphael.folego_maximo
	_barra_folego.color = COR_EXAUSTO if raphael.exausto else COR_FOLEGO


func _physics_process(delta: float) -> void:
	if not terminou:
		tempo += delta
		_texto_tempo.text = "%.1f s   Mortes: %d" % [tempo, mortes]
	if raphael.global_position.y < altura_mortal and not _reaparecendo:
		_voltar_ao_retorno()


func _ao_morrer() -> void:
	_reaparecendo = true
	await get_tree().create_timer(1.1).timeout
	_voltar_ao_retorno()


func _voltar_ao_retorno() -> void:
	mortes += 1
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		inimigo.reviver()
	raphael.reaparecer(_retorno)
	_camera.call("centralizar")
	_reaparecendo = false


func _ao_tocar_luz(ponto: PontoDeLuz) -> void:
	_retorno = ponto.global_position
	raphael.curar_tudo()
	if ponto.fim_da_fase:
		terminou = true
		_texto_fim.text = "Fim da fase de teste\nTempo: %.1f s   Mortes: %d\nAperte R para recomeçar" % [tempo, mortes]
		_texto_fim.visible = true
