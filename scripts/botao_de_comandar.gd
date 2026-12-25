class_name BotaoDeComandar
extends Control
## O botão de comandar, que em S9 acende e fica aceso até o fim. O jogador sabe o que ele faz.

const LADO := 74.0
const COR := Color(1.0, 0.9, 0.62)

var dica: Dictionary = {}

var _tempo := 0.0
var _recusa := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func acender() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)


func apagar() -> void:
	visible = false


## Apertado de novo, ele pisca e continua aceso, mas nada acontece.
func recusar() -> void:
	_recusa = 1.0


func _process(delta: float) -> void:
	_tempo += delta
	_recusa = move_toward(_recusa, 0.0, delta * 2.0)
	if visible:
		queue_redraw()


func _draw() -> void:
	var meio := Vector2(size.x - 190.0, size.y - 190.0)
	var brilho := 0.75 + 0.25 * sin(_tempo * 2.4)
	for i in 5:
		draw_circle(meio, LADO * (0.62 + 0.13 * i), Color(COR, 0.07 * brilho))
	var caixa := Rect2(meio - Vector2.ONE * LADO / 2.0, Vector2.ONE * LADO)
	draw_rect(caixa, Color(0.08, 0.07, 0.06, 0.85))
	draw_rect(caixa, Color(COR, brilho).lerp(Color(0.6, 0.55, 0.5), _recusa), false, 4.0)
	var letra := ThemeDB.fallback_font
	draw_string(letra, caixa.position + Vector2(0, 51), PainelDeBotao.tecla("interagir"), HORIZONTAL_ALIGNMENT_CENTER, LADO, 38, COR)
	draw_string_outline(letra, meio + Vector2(-200, LADO / 2.0 + 30), dica["pt" if Legenda.em_portugues else "en"], HORIZONTAL_ALIGNMENT_CENTER, 400, 24, 8, Color.BLACK)
	draw_string(letra, meio + Vector2(-200, LADO / 2.0 + 30), dica["pt" if Legenda.em_portugues else "en"], HORIZONTAL_ALIGNMENT_CENTER, 400, 24, COR)
