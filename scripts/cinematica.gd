class_name Cinematica
extends Node3D
## O que toda cinemática tem: cortina, legenda, pular, sons e a passagem para a próxima cena.
## Cada cena herda daqui e escreve a própria sequência em _tocar_cenas().

signal terminou

const SONS := "res://audio/provisorio/%s.wav"

## Cena que entra quando esta termina ou é pulada. Vazio: mostra a tela de fim.
@export_file("*.tscn") var proxima_cena := ""

var acabou := false

var _ambientes: Dictionary[String, AudioStreamPlayer] = {}

@onready var camera: Camera3D = $Camera
@onready var legenda: Legenda = $Legenda
@onready var _cortina: ColorRect = $Tela/Cortina
@onready var _aviso: Label = $Tela/Aviso
@onready var _fim: Label = $Tela/Fim


func _ready() -> void:
	_fim.visible = false
	$Controles.pulou.connect(pular)
	$Controles.trocou_idioma.connect(_trocar_idioma)
	_preparar()
	await _antes_de_comecar()
	_tocar_cenas()


## Posições e câmera do primeiro quadro.
func _preparar() -> void:
	pass


## Com a tela ainda escura.
func _antes_de_comecar() -> void:
	pass


## A sequência da cena. Deve terminar chamando pular().
func _tocar_cenas() -> void:
	pass


func _trocar_idioma() -> void:
	legenda.trocar_idioma()


## Vai direto para o fim da cena.
func pular() -> void:
	if acabou:
		return
	acabou = true
	terminou.emit()
	# Dentro de um teste, a cena não é a principal e só para.
	if proxima_cena != "" and get_tree().current_scene == self:
		get_tree().change_scene_to_file(proxima_cena)
		return
	legenda.esconder()
	_aviso.visible = false
	_cortina.color.a = 1.0
	_fim.visible = true
	get_tree().paused = true


func _clarear(duracao: float) -> void:
	create_tween().tween_property(_cortina, "color:a", 0.0, duracao)
	var sumir := create_tween()
	sumir.tween_interval(5.0)
	sumir.tween_property(_aviso, "modulate:a", 0.0, 1.0)


func _escurecer(duracao: float) -> void:
	var escurecer := create_tween()
	escurecer.tween_property(_cortina, "color:a", 1.0, duracao)
	await escurecer.finished


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(maxf(segundos, 0.0), false).timeout


func _som(nome: String, volume: float) -> void:
	var tocador := AudioStreamPlayer.new()
	tocador.stream = load(SONS % nome)
	tocador.volume_db = volume
	if nome.contains("passo"):
		tocador.pitch_scale = randf_range(0.9, 1.1)
	add_child(tocador)
	tocador.finished.connect(tocador.queue_free)
	tocador.play()


## Som contínuo. Chamar de novo com o mesmo nome muda o volume aos poucos.
func _ambiente(nome: String, volume: float, duracao := 0.0) -> void:
	if not _ambientes.has(nome):
		var som: AudioStreamWAV = load(SONS % nome)
		som.loop_mode = AudioStreamWAV.LOOP_FORWARD
		som.loop_end = int(som.get_length() * som.mix_rate)
		var tocador := AudioStreamPlayer.new()
		tocador.stream = som
		tocador.volume_db = -60.0 if duracao > 0.0 else volume
		add_child(tocador)
		tocador.play()
		_ambientes[nome] = tocador
	if duracao > 0.0:
		create_tween().tween_property(_ambientes[nome], "volume_db", volume, duracao)
	else:
		_ambientes[nome].volume_db = volume


func _parar_ambiente(nome: String) -> void:
	_ambientes[nome].queue_free()
	_ambientes.erase(nome)
