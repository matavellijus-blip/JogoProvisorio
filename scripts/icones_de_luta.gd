class_name IconesDeLuta
extends Control
## Os dois comandos do soldado, ao lado das barras: a espada (atacar) e o escudo (bloquear).
## Existem para sumir: quando Sebastião entrega a arma, o ícone dela sai da tela do jogador.

const LADO := 62.0
const ESPACO := 14.0
const FUNDO := Color(0.08, 0.08, 0.1, 0.72)
const BORDA := Color(0.72, 0.62, 0.42, 0.8)
const TRACO := Color(0.93, 0.9, 0.82)
const DE_CADA: Array[String] = ["atacar", "defender"]

var _forca: Dictionary[String, float] = {"atacar": 1.0, "defender": 1.0}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(32, 78)


func tem(acao: String) -> bool:
	return _forca[acao] > 0.0


func apagar(acao: String, duracao := 1.2) -> void:
	var sumir := create_tween().set_trans(Tween.TRANS_SINE)
	sumir.tween_method(_mudar.bind(acao), _forca[acao], 0.0, duracao)
	await sumir.finished


func _mudar(quanto: float, acao: String) -> void:
	_forca[acao] = quanto
	queue_redraw()


func _process(_delta: float) -> void:
	# A tecla muda quando o jogador troca o teclado pelo controle.
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	for i in DE_CADA.size():
		var forca := _forca[DE_CADA[i]]
		if forca <= 0.0:
			continue
		# Ao sumir, o ícone escorrega para baixo, como a peça que cai.
		var canto := Vector2(i * (LADO + ESPACO), (1.0 - forca) * 40.0)
		draw_rect(Rect2(canto, Vector2.ONE * LADO), Color(FUNDO, FUNDO.a * forca))
		draw_rect(Rect2(canto, Vector2.ONE * LADO), Color(BORDA, BORDA.a * forca), false, 2.0)
		var cor := Color(TRACO, forca)
		if i == 0:
			draw_line(canto + Vector2(17, 45), canto + Vector2(47, 15), cor, 5.0, true)
			draw_line(canto + Vector2(15, 34), canto + Vector2(28, 47), cor, 4.0, true)
		else:
			var oval := PackedVector2Array()
			for j in 24:
				oval.append(canto + Vector2(31, 30) + Vector2(cos(TAU * j / 24.0) * 14.0, sin(TAU * j / 24.0) * 20.0))
			draw_colored_polygon(oval, Color(cor, 0.35 * forca))
			oval.append(oval[0])
			draw_polyline(oval, cor, 3.0, true)
			draw_circle(canto + Vector2(31, 30), 4.5, cor)
		draw_string(ThemeDB.fallback_font, canto + Vector2(0, LADO + 20), PainelDeBotao.tecla(DE_CADA[i]), HORIZONTAL_ALIGNMENT_CENTER, LADO, 18, cor)
