class_name MoldurasDeLuta
extends Control
## A vida e o fôlego de Sebastião, desenhados em barras com moldura de bronze, e a borda da tela que escurece em
## vermelho quando ele está perto de cair. Entra no lugar dos retângulos simples, que continuam lá, sem cor.

const FUNDO := Color(0.05, 0.045, 0.045, 0.85)
const BRONZE := Color(0.72, 0.56, 0.3)
const VIDA := Color(0.66, 0.1, 0.08)
const FOLEGO := Color(0.42, 0.62, 0.36)
const EXAUSTO := Color(0.85, 0.5, 0.16)
## O que acabou de ser perdido fica à vista por um instante.
const PERDIDO := Color(0.95, 0.82, 0.6)
const PERTO_DE_CAIR := 0.35

var santo: Santo

var _tempo := 0.0
var _vida := 1.0
var _rastro := 1.0
var _espera := 0.0
var _golpe := 0.0
var _borda := TextureRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for nome: String in ["Vida", "Folego"]:
		(get_parent().get_node(nome) as ColorRect).self_modulate.a = 0.0
		(get_parent().get_node(nome + "/Valor") as ColorRect).self_modulate.a = 0.0
	var degrade := Gradient.new()
	degrade.colors = PackedColorArray([Color(0.35, 0, 0, 0), Color(0.35, 0, 0, 0), Color(0.3, 0, 0, 0.85)])
	degrade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var redondo := GradientTexture2D.new()
	redondo.gradient = degrade
	redondo.fill = GradientTexture2D.FILL_RADIAL
	redondo.fill_from = Vector2(0.5, 0.5)
	redondo.fill_to = Vector2(1.08, 0.5)
	_borda.texture = redondo
	_borda.stretch_mode = TextureRect.STRETCH_SCALE
	_borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_borda.top_level = true
	_borda.modulate.a = 0.0
	add_child(_borda)


func _process(delta: float) -> void:
	if santo == null or not is_visible_in_tree():
		return
	_tempo += delta
	var agora := float(santo.vida) / santo.estilo.vida
	if agora < _vida - 0.001:
		_espera = 0.45
		_golpe = 1.0
	_vida = agora
	_espera -= delta
	_golpe = move_toward(_golpe, 0.0, 3.5 * delta)
	if _espera <= 0.0:
		_rastro = move_toward(_rastro, _vida, 0.7 * delta)
	_rastro = maxf(_rastro, _vida)
	_borda.size = get_viewport_rect().size
	# Bate como um coração: duas pulsações e uma pausa.
	var pulso := maxf(sin(_tempo * 7.0), 0.0) * maxf(sin(_tempo * 3.5 + 0.4), 0.0)
	var perigo := smoothstep(PERTO_DE_CAIR, 0.1, _vida) * (0.55 + 0.45 * pulso)
	_borda.modulate.a = move_toward(_borda.modulate.a, maxf(perigo, 0.5 * _golpe), 3.0 * delta)
	queue_redraw()


func _draw() -> void:
	if santo == null:
		return
	var treme := Vector2(sin(_tempo * 90.0), cos(_tempo * 70.0)) * 3.0 * _golpe
	_barra(Vector2(32, 26) + treme, Vector2(388, 20), _vida, _rastro, VIDA.lerp(Color(1, 0.75, 0.65), 0.6 * _golpe))
	# Amarrado ao poste, por exemplo, ele não tem fôlego a gastar, e a cena esconde essa barra.
	if not (get_parent().get_node("Folego") as Control).visible:
		return
	var folego := santo.folego / santo.estilo.folego
	var cor := EXAUSTO.lerp(Color(1, 0.8, 0.4), 0.5 + 0.5 * sin(_tempo * 14.0)) if santo.exausto else FOLEGO
	_barra(Vector2(32, 53), Vector2(308, 11), folego, folego, cor)


func _barra(canto: Vector2, tamanho: Vector2, parte: float, rastro: float, cor: Color) -> void:
	draw_colored_polygon(_forma(canto - Vector2(3, 3), tamanho + Vector2(6, 6), 1.0), Color(BRONZE.darkened(0.45), 0.95))
	draw_colored_polygon(_forma(canto - Vector2(1.5, 1.5), tamanho + Vector2(3, 3), 1.0), BRONZE)
	draw_colored_polygon(_forma(canto, tamanho, 1.0), FUNDO)
	if rastro > parte + 0.002:
		draw_colored_polygon(_forma(canto, tamanho, rastro), PERDIDO)
	if parte > 0.005:
		draw_colored_polygon(_forma(canto, tamanho, parte), cor)
		# Um fio de luz em cima e sombra embaixo dão volume.
		draw_colored_polygon(_forma(canto + Vector2(0, tamanho.y * 0.14), Vector2(tamanho.x, tamanho.y * 0.22), parte, 0.0), Color(1, 1, 1, 0.2))
		draw_colored_polygon(_forma(canto + Vector2(0, tamanho.y * 0.72), Vector2(tamanho.x, tamanho.y * 0.28), parte, 0.0), Color(0, 0, 0, 0.25))


## Ponta cortada em diagonal, como a de uma lâmina.
func _forma(canto: Vector2, tamanho: Vector2, parte: float, ponta := 1.0) -> PackedVector2Array:
	var fim := canto.x + maxf(tamanho.x * parte, 2.0)
	var corte := minf(tamanho.y * 0.8 * ponta, maxf(tamanho.x * parte, 2.0) * 0.5)
	return PackedVector2Array([canto, Vector2(fim, canto.y), Vector2(fim - corte, canto.y + tamanho.y), Vector2(canto.x, canto.y + tamanho.y)])
