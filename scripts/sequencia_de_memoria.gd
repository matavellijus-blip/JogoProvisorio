class_name SequenciaDeMemoria
extends Control
## Uma fileira de setas que aparece, some e tem de ser repetida de cor. É assim que Sebastião volta a mover o corpo.

signal apertou(certo: bool)

const LADO := 70.0
const ESPACO := 14.0
const DIRECOES: Dictionary[String, Vector2] = {"cima": Vector2.UP, "baixo": Vector2.DOWN, "esquerda": Vector2.LEFT, "direita": Vector2.RIGHT}
const FUNDO := Color(0.07, 0.07, 0.09, 0.78)
const COR := Color(1.0, 0.92, 0.72)
const CERTO := Color(0.6, 0.93, 0.64)
const ERRADO := Color(0.95, 0.36, 0.3)

## O que tem de ser repetido.
var botoes: Array[String] = []
## Quantos já foram repetidos.
var feitos := 0
## O jogador já pode repetir.
var na_vez := false

var _a_mostra := false
var _errou := false
var _resposta := false
## As direções que já estavam apertadas no quadro anterior: segurar não conta de novo.
var _seguradas: Dictionary[String, bool] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


## Setas ao acaso, sem três iguais seguidas.
static func sortear(quantas: int) -> Array[String]:
	var lista: Array[String] = []
	while lista.size() < quantas:
		var nova: String = DIRECOES.keys()[randi() % 4]
		if lista.size() >= 2 and lista[-1] == nova and lista[-2] == nova:
			continue
		lista.append(nova)
	return lista


func mostrar(quais: Array[String], tempo: float) -> void:
	botoes = quais
	feitos = 0
	_errou = false
	_a_mostra = true
	visible = true
	modulate.a = 1.0
	queue_redraw()
	await get_tree().create_timer(tempo, false).timeout
	_a_mostra = false
	queue_redraw()


## Verdadeiro se ele repetiu tudo; falso no primeiro erro.
func repetir() -> bool:
	na_vez = true
	while feitos < botoes.size() and not _errou:
		_resposta = await apertou
		if _resposta:
			feitos += 1
		else:
			_errou = true
		queue_redraw()
	na_vez = false
	var sumir := create_tween()
	sumir.tween_interval(0.35)
	sumir.tween_property(self, "modulate:a", 0.0, 0.35)
	await sumir.finished
	visible = false
	return not _errou


func _process(_delta: float) -> void:
	for direcao in DIRECOES:
		var antes: bool = _seguradas.get(direcao, false)
		_seguradas[direcao] = Input.is_action_pressed(direcao)
		if na_vez and _seguradas[direcao] and not antes:
			apertou.emit(direcao == botoes[feitos])
			return


func _draw() -> void:
	var largura := botoes.size() * LADO + (botoes.size() - 1) * ESPACO
	var canto := Vector2((size.x - largura) / 2.0, size.y * 0.66)
	for i in botoes.size():
		var caixa := Rect2(canto + Vector2(i * (LADO + ESPACO), 0), Vector2.ONE * LADO)
		var cor := COR
		if i < feitos:
			cor = CERTO
		elif _errou and i == feitos:
			cor = ERRADO
		draw_rect(caixa, FUNDO)
		draw_rect(caixa, Color(cor, 0.85), false, 3.0)
		if _a_mostra or i < feitos:
			_seta(caixa.get_center(), DIRECOES[botoes[i]], cor)
		elif i == feitos and not _errou:
			draw_circle(caixa.get_center(), 6.0, Color(cor, 0.8))


func _seta(meio: Vector2, para: Vector2, cor: Color) -> void:
	var lado := para.orthogonal()
	draw_line(meio - para * 20.0, meio + para * 6.0, cor, 8.0, true)
	draw_colored_polygon(PackedVector2Array([meio + para * 24.0, meio + lado * 17.0, meio - lado * 17.0]), cor)
