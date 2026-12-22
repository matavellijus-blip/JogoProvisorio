extends Node3D
## Regras das fases de teste: barras na tela, pontos de retorno, troca de santo, morte e fim.

const COR_FOLEGO := Color(0.35, 0.7, 0.4)
const COR_EXAUSTO := Color(0.5, 0.5, 0.5)

## Lembra o santo escolhido quando a fase recomeça.
static var escolhido := 0

## Abaixo desta altura, a queda é mortal.
@export var altura_mortal := -6.0
## Santos que podem ser trocados com Tab. Vazio: usa só o estilo do próprio nó Santo.
@export var estilos: Array[EstiloSanto] = []

var tempo := 0.0
var terminou := false
var mortes := 0

var _retorno := Vector3.ZERO
var _reaparecendo := false
var _chefe: Inimigo

@onready var santo: Santo = $Santo
@onready var _camera: Camera3D = $Camera
@onready var _barra_vida: ColorRect = $Tela/Vida/Valor
@onready var _barra_folego: ColorRect = $Tela/Folego/Valor
@onready var _nome_santo: Label = $Tela/NomeSanto
@onready var _barra_chefe: ColorRect = $Tela/Chefe
@onready var _vida_chefe: ColorRect = $Tela/Chefe/Valor
@onready var _nome_chefe: Label = $Tela/Chefe/Nome
@onready var _texto_tempo: Label = $Tela/Tempo
@onready var _texto_fim: Label = $Tela/Fim


func _ready() -> void:
	_retorno = santo.global_position
	_texto_fim.visible = false
	santo.morreu.connect(_ao_morrer)
	for ponto: PontoDeLuz in $PontosDeLuz.get_children():
		ponto.tocado.connect(_ao_tocar_luz)
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.estilo.chefe:
			_chefe = inimigo
			_nome_chefe.text = inimigo.estilo.nome
	if not estilos.is_empty():
		escolher_santo(escolhido)


func escolher_santo(indice: int) -> void:
	escolhido = indice % estilos.size()
	santo.trocar_estilo(estilos[escolhido])


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("recomecar"):
		Impacto.tempo_normal()
		get_tree().reload_current_scene()
	elif evento.is_action_pressed("trocar_santo") and estilos.size() > 1 and not _reaparecendo:
		escolher_santo(escolhido + 1)


func _process(delta: float) -> void:
	_barra_vida.anchor_right = lerpf(
		_barra_vida.anchor_right, float(santo.vida) / santo.estilo.vida, minf(14.0 * delta, 1.0)
	)
	_barra_folego.anchor_right = santo.folego / santo.estilo.folego
	_barra_folego.color = COR_EXAUSTO if santo.exausto else COR_FOLEGO
	_nome_santo.text = santo.estilo.nome + ("      Tab: trocar de santo" if estilos.size() > 1 else "")
	_barra_chefe.visible = _chefe != null and _chefe.em_combate()
	if _barra_chefe.visible:
		_vida_chefe.anchor_right = float(_chefe.vida) / _chefe.estilo.vida


func _physics_process(delta: float) -> void:
	if not terminou:
		tempo += delta
		_texto_tempo.text = "%.1f s   Mortes: %d" % [tempo, mortes]
	if santo.global_position.y < altura_mortal and not _reaparecendo:
		_voltar_ao_retorno()


func _ao_morrer() -> void:
	_reaparecendo = true
	await get_tree().create_timer(1.1).timeout
	_voltar_ao_retorno()


func _voltar_ao_retorno() -> void:
	mortes += 1
	get_tree().call_group("inimigos", "reviver")
	santo.reaparecer(_retorno)
	_camera.call("centralizar")
	_reaparecendo = false


func _ao_tocar_luz(ponto: PontoDeLuz) -> void:
	if ponto.fim_da_fase and _chefe != null and _chefe.vivo():
		ponto.aceso = false
		return
	_retorno = ponto.global_position
	santo.curar_tudo()
	if ponto.fim_da_fase:
		terminou = true
		_texto_fim.text = "Fim da fase de teste\nTempo: %.1f s   Mortes: %d\nAperte R para recomeçar" % [tempo, mortes]
		_texto_fim.visible = true
