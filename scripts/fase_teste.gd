extends Node3D
## Regras da fase de teste: vida na tela, pontos de retorno, queda, morte e fim.

const ALTURA_DA_QUEDA := -9.0

var tempo := 0.0
var terminou := false
var quedas_e_mortes := 0

var _retorno := Vector3.ZERO
var _reaparecendo := false

@onready var raphael: Raphael = $Raphael
@onready var _camera: Camera3D = $Camera
@onready var _texto_vida: Label = $Tela/Vida
@onready var _texto_tempo: Label = $Tela/Tempo
@onready var _texto_fim: Label = $Tela/Fim


func _ready() -> void:
	_retorno = raphael.global_position
	_texto_fim.visible = false
	raphael.vida_mudou.connect(_mostrar_vida)
	raphael.morreu.connect(_ao_morrer)
	for ponto: PontoDeLuz in $PontosDeLuz.get_children():
		ponto.tocado.connect(_ao_tocar_luz)
	_mostrar_vida(raphael.vida)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("recomecar"):
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if not terminou:
		tempo += delta
		_texto_tempo.text = "%.1f s" % tempo
	if raphael.global_position.y < ALTURA_DA_QUEDA and not _reaparecendo:
		_ao_cair()


func _ao_cair() -> void:
	raphael.vida = maxi(raphael.vida - 1, 0)
	if raphael.vida == 0:
		_voltar_ao_retorno(true)
	else:
		_voltar_ao_retorno(false)


func _ao_morrer() -> void:
	_reaparecendo = true
	await get_tree().create_timer(1.0).timeout
	_voltar_ao_retorno(true)


func _voltar_ao_retorno(morte: bool) -> void:
	quedas_e_mortes += 1
	if morte:
		raphael.vida = raphael.vida_maxima
		for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
			inimigo.reviver()
	raphael.reaparecer(_retorno)
	_mostrar_vida(raphael.vida)
	_camera.call("centralizar")
	_reaparecendo = false


func _ao_tocar_luz(ponto: PontoDeLuz) -> void:
	_retorno = ponto.global_position
	raphael.curar_tudo()
	if ponto.fim_da_fase:
		terminou = true
		_texto_fim.text = "Fim da fase de teste\nTempo: %.1f s   Quedas e mortes: %d\nAperte R para recomeçar" % [tempo, quedas_e_mortes]
		_texto_fim.visible = true


func _mostrar_vida(vida: int) -> void:
	_texto_vida.text = "Vida  " + "■ ".repeat(vida) + "□ ".repeat(raphael.vida_maxima - vida)
