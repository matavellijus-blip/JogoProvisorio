class_name Narrador
extends CanvasLayer
## A voz que conta a história. No lugar de um aviso de objetivo, diz o que estava acontecendo e por que Sebastião
## vai fazer o que o jogador fará em seguida. No escuro, antes da cena, ou no alto da tela, com o jogo andando.

const LETRAS_POR_SEGUNDO := 16.0
const FOLGA := 1.4
## Com voz, basta um respiro entre uma página e outra.
const FOLGA_COM_VOZ := 0.9
const SUMIR := 0.45
## Tempo sem conversa até a narração interrompida voltar.
const DEPOIS_DA_CONVERSA := 1.1
const LARGURA := 1040.0
const ALTURA := 150.0
## Distância do alto da tela, com o jogo andando.
const ALTO := 34.0
const CONTINUAR := {"en": "[ %s ]  Continue", "pt": "[ %s ]  Continuar"}

## Enquanto alguém fala, ou há um aviso de botão no painel, a narração espera.
var ocupado := false
## No meio de uma luta ninguém consegue ler: o resto fica para depois dela.
var em_luta := false
var painel: PainelDeBotao

var _paginas: Array[Dictionary] = []
var _tempo := 0.0
var _calado := 0.0
var _no_escuro := false
var _qual := 0

var _caixa := Control.new()
var _fundo := TextureRect.new()
var _texto := Label.new()
var _continuar := Label.new()
var _voz: AudioStreamPlayer


func _ready() -> void:
	layer = 30
	_voz = Vozes.novo_tocador()
	add_child(_voz)
	_caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa.modulate.a = 0.0
	add_child(_caixa)
	# Uma sombra que some nas pontas, para o texto ficar legível sem parecer um painel.
	var cores := Gradient.new()
	cores.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	cores.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.66), Color(0, 0, 0, 0.66), Color(0, 0, 0, 0)])
	var faixa := GradientTexture2D.new()
	faixa.gradient = cores
	_fundo.texture = faixa
	_fundo.stretch_mode = TextureRect.STRETCH_SCALE
	_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_caixa.add_child(_fundo)
	var letra := SystemFont.new()
	letra.font_names = PackedStringArray(["Georgia", "Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"])
	letra.font_italic = true
	_texto.add_theme_font_override("font", letra)
	_texto.add_theme_font_size_override("font_size", 30)
	_texto.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_texto.add_theme_constant_override("outline_size", 7)
	_texto.add_theme_constant_override("line_spacing", 6)
	# Sem uma largura mínima, o texto que quebra sozinho nasce com uma letra por linha.
	_texto.custom_minimum_size.x = LARGURA
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caixa.add_child(_texto)
	_continuar.add_theme_font_size_override("font_size", 20)
	_continuar.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	_continuar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caixa.add_child(_continuar)


## Conta e espera terminar. Outra narração, ou calar(), interrompe esta.
func contar(paginas: Array[Dictionary], no_escuro := false) -> void:
	_qual += 1
	var esta := _qual
	_paginas = paginas.duplicate()
	_no_escuro = no_escuro
	_abrir_pagina()
	while esta == _qual and not _paginas.is_empty():
		await get_tree().process_frame


func calar() -> void:
	_paginas.clear()
	_voz.stop()


func contando() -> bool:
	return not _paginas.is_empty()


func atualizar_idioma() -> void:
	if contando():
		_escrever()


## O tempo da voz ou, sem ela, o de leitura, sempre pelo inglês, para o ritmo não mudar com o idioma.
static func duracao(pagina: Dictionary) -> float:
	var voz: float = Vozes.duracao(pagina)
	if voz > 0.0:
		return voz + FOLGA_COM_VOZ
	return String(pagina["en"]).length() / LETRAS_POR_SEGUNDO + FOLGA


func _abrir_pagina() -> void:
	_voz.stop()
	_voz.stream = Vozes.som(Vozes.chave(_paginas[0])) if contando() else null
	if contando():
		_tempo = duracao(_paginas[0])
		_escrever()


func _escrever() -> void:
	var idioma := "pt" if Legenda.em_portugues else "en"
	var tela := get_viewport().get_visible_rect().size
	_texto.text = _paginas[0][idioma]
	_texto.size = Vector2(LARGURA, ALTURA)
	_texto.position = Vector2((tela.x - LARGURA) / 2.0, tela.y * 0.42 if _no_escuro else ALTO)
	_fundo.visible = not _no_escuro
	_fundo.size = Vector2(LARGURA * 1.4, ALTURA)
	_fundo.position = Vector2((tela.x - _fundo.size.x) / 2.0, ALTO)
	_continuar.visible = _no_escuro
	_continuar.text = CONTINUAR[idioma] % PainelDeBotao.tecla("interagir")
	_continuar.size = Vector2(LARGURA, 30)
	_continuar.position = Vector2((tela.x - LARGURA) / 2.0, tela.y * 0.88)


func _process(delta: float) -> void:
	_calado = DEPOIS_DA_CONVERSA if not _no_escuro and (ocupado or em_luta or painel.aberto()) else maxf(_calado - delta, 0.0)
	var aparece := contando() and _calado <= 0.0 and _tempo > SUMIR
	_caixa.modulate.a = move_toward(_caixa.modulate.a, 1.0 if aparece else 0.0, delta / SUMIR)
	# Interrompida por uma conversa, a voz espera e continua de onde parou.
	_voz.stream_paused = _calado > 0.0
	if not contando() or _calado > 0.0:
		return
	if _voz.stream != null and not _voz.playing and _tempo > duracao(_paginas[0]) - 0.1:
		_voz.play()
	_tempo -= delta
	if _tempo <= 0.0:
		_paginas.pop_front()
		_abrir_pagina()


func _unhandled_input(evento: InputEvent) -> void:
	if contando() and _no_escuro and evento.is_action_pressed("interagir") and not evento.is_echo():
		get_viewport().set_input_as_handled()
		_tempo = minf(_tempo, SUMIR)
		_voz.stop()
