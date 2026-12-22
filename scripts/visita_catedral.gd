class_name VisitaCatedral
extends Node3D
## Passeio de teste pela catedral em blocos cinzas. Tudo está aberto, para avaliar tamanho e caminhos.
## Mostra a área atual, as obras já encontradas, o mapa do alto e atalhos para cada lugar.

signal achou(id: String)

const ALCANCE := 3.6
const CAMADA_MAPA := 4
## Atalhos das teclas 1 a 9: nome, posição e para onde olha (0 = norte, -90 = leste).
const ATALHOS: Array[Array] = [
	["Jardim", Vector3(-66, -0.8, 0), -90.0],
	["Entrada", Vector3(4, 0.1, 0), -90.0],
	["Cruzeiro", Vector3(75, 0.1, 0), -90.0],
	["Altar", Vector3(88, 0.1, 0), -90.0],
	["Claustro", Vector3(65, 0.1, 17), 135.0],
	["Cripta", Vector3(92, -4.9, -10), 160.0],
	["Alto da torre", Vector3(9.4, 38.1, -20), 120.0],
	["Batistério", Vector3(7, 0.1, 15), 180.0],
	["Cemitério", Vector3(41, -0.8, -24), 0.0],
]
## Áreas para o nome no alto da tela, da mais específica para a mais geral: x, z, largura, fundo, y de baixo, y de cima.
const AREAS: Array[Array] = [
	["Poço do claustro", 45, 33, 6, 6, -6, -0.9],
	["Túnel", 50, 12.8, 27, 25, -6, -1],
	["Cripta", 71, -13, 38, 26, -6, -0.9],
	["Coro do órgão", 0, -13, 11, 26, 11, 25],
	["Alto da torre", 0, -24, 11, 11, 37, 48],
	["Torre do sino", 0, -24, 11, 11, -1, 37],
	["Batistério", 0, 13.1, 14, 14, -0.5, 9],
	["Entrada", 0, -13, 8, 26, -0.5, 11],
	["Nave", 8, -13, 60, 26, -0.5, 26],
	["Asa norte", 68, -32, 14, 19, -0.5, 26],
	["Asa sul", 68, 13, 14, 19, -0.5, 26],
	["Cruzeiro", 68, -13, 14, 26, -0.5, 26],
	["Sacristia", 84, -26, 16, 13, -0.5, 6],
	["Administração", 84, 13, 16, 13, -0.5, 6],
	["Altar", 82, -13, 22, 26, -0.5, 26],
	["Capelas do fundo", 104, -16, 22, 32, -0.5, 26],
	["Claustro", 28, 13, 40, 38, -0.9, 9],
	["Horta antiga", -4, 25, 32, 32, -2, 9],
	["Cemitério", 18, -48, 46, 32, -2, 9],
]

var achadas: Dictionary[String, bool] = {}
var _mapa_aberto := false

@onready var raphael: Andarilho = $Raphael
@onready var _camera_mapa: Camera3D = $CameraMapa
@onready var _marca: Label3D = $CameraMapa/Voce
@onready var _area: Label = $Tela/Area
@onready var _conta: Label = $Tela/Conta
@onready var _ficha: Label = $Tela/Ficha
@onready var _ajuda: Label = $Tela/Ajuda


func _ready() -> void:
	_numerar_mapa()
	_atualizar_conta()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	var onde := raphael.global_position
	_area.text = nome_da_area(onde)
	_marca.global_position = Vector3(onde.x, 90, onde.z)
	var perto := obra_perto(onde)
	_ficha.visible = not perto.is_empty() and not _mapa_aberto
	if perto.is_empty():
		return
	var tipo := "Santo secreto" if perto["id"] in "ABCDEF" else "Santo principal"
	_ficha.text = "%s  %s\n%s: %s\n%s" % [perto["id"], perto["nome"], tipo, perto["jogo"], perto["obra"]]
	if not achadas.has(perto["id"]):
		achadas[perto["id"]] = true
		_atualizar_conta()
		achou.emit(perto["id"])


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("recomecar"):
		get_tree().reload_current_scene()
	elif evento is InputEventMouseButton and evento.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento is InputEventJoypadButton and evento.is_pressed() and (evento as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
		mostrar_mapa(not _mapa_aberto)
	elif evento is InputEventKey and evento.is_pressed() and not evento.is_echo():
		var tecla := (evento as InputEventKey).physical_keycode
		if tecla == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif tecla == KEY_M:
			mostrar_mapa(not _mapa_aberto)
		elif tecla == KEY_H:
			_ajuda.visible = not _ajuda.visible
		elif tecla >= KEY_1 and tecla <= KEY_9:
			ir_para(tecla - KEY_1)


func ir_para(indice: int) -> void:
	mostrar_mapa(false)
	raphael.levar_para(ATALHOS[indice][1], ATALHOS[indice][2])


func mostrar_mapa(aberto: bool) -> void:
	_mapa_aberto = aberto
	_camera_mapa.current = aberto
	raphael.camera.current = not aberto


func nome_da_area(ponto: Vector3) -> String:
	for area in AREAS:
		if Rect2(area[1], area[2], area[3], area[4]).has_point(Vector2(ponto.x, ponto.z)) and ponto.y >= area[5] and ponto.y < area[6]:
			return area[0]
	return "Jardim"


func obra_perto(ponto: Vector3) -> Dictionary:
	var melhor := {}
	var menor := ALCANCE
	for obra: Dictionary in ObrasCatedral.PRINCIPAIS + ObrasCatedral.SECRETAS:
		var distancia := ponto.distance_to(obra["lugar"])
		if distancia < menor:
			menor = distancia
			melhor = obra
	return melhor


func _atualizar_conta() -> void:
	_conta.text = "Obras encontradas: %d de %d" % [achadas.size(), ObrasCatedral.PRINCIPAIS.size() + ObrasCatedral.SECRETAS.size()]


func _numerar_mapa() -> void:
	for obra: Dictionary in ObrasCatedral.PRINCIPAIS + ObrasCatedral.SECRETAS:
		var secreta: bool = obra["id"] in "ABCDEF"
		_etiqueta(obra["id"], obra["lugar"], Catedral.AZUL if secreta else Catedral.VERMELHO)
	for vaga in ObrasCatedral.VAGAS:
		_etiqueta("vago", vaga, Color(0.35, 0.35, 0.38))


func _etiqueta(texto: String, lugar: Vector3, cor: Color) -> void:
	var numero := Label3D.new()
	numero.text = texto
	numero.rotation_degrees.x = -90
	numero.position = Vector3(lugar.x, 80, lugar.z)
	numero.font_size = 96 if texto.length() < 3 else 56
	numero.outline_size = 40
	numero.outline_modulate = cor
	numero.pixel_size = 0.045
	numero.layers = CAMADA_MAPA
	numero.no_depth_test = true
	add_child(numero)
