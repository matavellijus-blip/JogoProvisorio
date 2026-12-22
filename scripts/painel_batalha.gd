class_name PainelBatalha
extends Control
## Tudo que aparece na tela durante a batalha: barra de equilíbrio, vida, bênçãos e avisos.

const FUNDO := Color(0.06, 0.06, 0.08, 0.85)
const AZUL := Color(0.36, 0.5, 0.85)
const VERMELHO := Color(0.72, 0.13, 0.1)
const OURO := Color(1.0, 0.85, 0.45)
const TECLAS: Dictionary[JoanaMontada.Bencao, String] = {
	JoanaMontada.Bencao.DANO: "J",
	JoanaMontada.Bencao.DEFESA: "L",
	JoanaMontada.Bencao.VIDA: "I",
}
const NOMES: Dictionary[JoanaMontada.Bencao, String] = {
	JoanaMontada.Bencao.DANO: "Dano",
	JoanaMontada.Bencao.DEFESA: "Defesa",
	JoanaMontada.Bencao.VIDA: "Vida",
}
const CORES: Dictionary[JoanaMontada.Bencao, Color] = {
	JoanaMontada.Bencao.DANO: DesenhoTropas.COR_DANO,
	JoanaMontada.Bencao.DEFESA: DesenhoTropas.COR_DEFESA,
	JoanaMontada.Bencao.VIDA: DesenhoTropas.COR_VIDA,
}

var batalha: BatalhaJoana

var _letra: Font
var _frase := ""
var _tempo_frase := 0.0
var _certeira := JoanaMontada.Bencao.VIDA
var _tempo_certeira := 0.0
var _tempo := 0.0


func _ready() -> void:
	_letra = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func dizer(frase: String, duracao := 2.6) -> void:
	_frase = frase
	_tempo_frase = duracao


## A bênção atendeu a um sinal: a caixa dela mostra que a recarga caiu.
func avisar_certeira(bencao: JoanaMontada.Bencao) -> void:
	_certeira = bencao
	_tempo_certeira = 1.6


func _process(delta: float) -> void:
	_tempo += delta
	_tempo_frase -= delta
	_tempo_certeira -= delta
	queue_redraw()


func _draw() -> void:
	if batalha == null:
		return
	_desenhar_equilibrio()
	_desenhar_vida()
	_desenhar_bencaos()
	_desenhar_avisos()
	if _tempo_frase > 0.0:
		_texto(Vector2(size.x / 2.0, size.y - 165.0), _frase, 30, Color(1, 1, 1, minf(_tempo_frase * 2.0, 1.0)))
	if batalha.fase == BatalhaJoana.Fase.ESPERA:
		_desenhar_instrucoes()
	elif batalha.fase != BatalhaJoana.Fase.LUTA:
		_desenhar_fim()


## Barra grande: azul é a força da França, vermelho a da Inglaterra. Os riscos embaixo mostram
## onde está cada companhia, e o triângulo dourado, onde está Joana.
func _desenhar_equilibrio() -> void:
	var area := Rect2(size.x * 0.22, 30.0, size.x * 0.56, 26.0)
	var corte := area.size.x * batalha.equilibrio
	draw_rect(area.grow(4.0), FUNDO)
	draw_rect(Rect2(area.position, Vector2(corte, area.size.y)), AZUL)
	draw_rect(Rect2(area.position + Vector2(corte, 0), Vector2(area.size.x - corte, area.size.y)), VERMELHO)
	draw_rect(Rect2(area.position.x + corte - 2.0, area.position.y - 5.0, 4.0, area.size.y + 10.0), Color.WHITE)
	draw_rect(Rect2(area.get_center().x - 1.0, area.position.y, 2.0, area.size.y), Color(1, 1, 1, 0.35))
	_texto(Vector2(area.position.x - 60.0, area.position.y + 21.0), "França", 24, Color.WHITE)
	_texto(Vector2(area.end.x + 74.0, area.position.y + 21.0), "Inglaterra", 24, Color.WHITE)

	var linha := area.end.y + 22.0
	draw_rect(Rect2(area.position.x, linha + 5.0, area.size.x, 2.0), Color(1, 1, 1, 0.25))
	for companhia in batalha.companhias:
		var x := area.position.x + area.size.x * batalha.lugar_na_barra(companhia.linha)
		var cor := Color(0.85, 0.85, 0.85)
		match SinalCompanhia.pedido_de(companhia):
			SinalCompanhia.Pedido.VIDA:
				cor = DesenhoTropas.COR_VIDA
			SinalCompanhia.Pedido.DEFESA:
				cor = DesenhoTropas.COR_DEFESA
			SinalCompanhia.Pedido.DANO:
				cor = DesenhoTropas.COR_DANO
		draw_rect(Rect2(x - 3.0, linha - 3.0, 6.0, 18.0), cor)
	var meu := area.position.x + area.size.x * batalha.lugar_na_barra(batalha.joana.position.x)
	draw_colored_polygon(PackedVector2Array([
		Vector2(meu, linha + 16.0), Vector2(meu - 9.0, linha + 32.0), Vector2(meu + 9.0, linha + 32.0),
	]), OURO)


func _desenhar_vida() -> void:
	var area := Rect2(32.0, size.y - 62.0, 300.0, 18.0)
	draw_rect(area.grow(3.0), FUNDO)
	draw_rect(Rect2(area.position, Vector2(area.size.x * batalha.joana.vida / batalha.regras.vida, area.size.y)), Color(0.65, 0.08, 0.08))
	_texto(Vector2(area.position.x, area.position.y - 12.0), "Joana d'Arc", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)


func _desenhar_bencaos() -> void:
	var x := size.x / 2.0 - 310.0
	for bencao in TECLAS:
		var falta := batalha.joana.recargas[bencao] / batalha.joana.recarga_total(bencao)
		_caixa_habilidade(x, TECLAS[bencao], NOMES[bencao], CORES[bencao], falta)
		if _tempo_certeira > 0.0 and _certeira == bencao:
			_texto(Vector2(x + 70.0, size.y - 114.0), "Na hora certa!", 20, CORES[bencao])
		x += 150.0
	var falta_cavalaria := batalha.joana.recarga_cavalaria / batalha.regras.recarga_cavalaria
	_caixa_habilidade(x, "Espaço", "Cavalaria", Color(0.9, 0.9, 0.95), falta_cavalaria)


func _caixa_habilidade(x: float, tecla: String, nome: String, cor: Color, falta: float) -> void:
	var area := Rect2(x, size.y - 104.0, 140.0, 74.0)
	draw_rect(area, FUNDO)
	draw_rect(Rect2(area.position.x, area.end.y - 8.0, area.size.x * (1.0 - clampf(falta, 0.0, 1.0)), 8.0), cor)
	var pronta := falta <= 0.0
	if pronta:
		draw_rect(area, cor, false, 3.0)
	var brilho := 1.0 if pronta else 0.4
	_texto(Vector2(area.get_center().x, area.position.y + 30.0), tecla, 24, Color(cor, brilho))
	_texto(Vector2(area.get_center().x, area.position.y + 56.0), nome, 20, Color(1, 1, 1, brilho))


func _desenhar_avisos() -> void:
	var lado := batalha.perigos.lado_do_cavaleiro()
	if lado != 0.0 and fmod(_tempo, 0.3) < 0.2:
		var x := size.x - 150.0 if lado > 0.0 else 150.0
		_texto(Vector2(x, size.y * 0.5), "CAVALEIRO!", 34, Color(1.0, 0.3, 0.2))
		_texto(Vector2(x, size.y * 0.5 + 36.0), "K para desviar", 22, Color.WHITE)


func _desenhar_instrucoes() -> void:
	draw_rect(Rect2(size.x / 2.0 - 430.0, 190.0, 860.0, 430.0), FUNDO)
	var linhas: Array = [
		["O estandarte de Joana", 40, OURO],
		["Ela não luta. Galope até a companhia que precisa e erga o estandarte.", 23, Color.WHITE],
		["", 10, Color.WHITE],
		["L   Escudo azul: os ingleses vão investir. Defenda antes.", 24, DesenhoTropas.COR_DEFESA],
		["J   Espada laranja: os ingleses cansaram. É a hora de atacar.", 24, DesenhoTropas.COR_DANO],
		["I   Cruz verde: muitos feridos. Recupere a vida deles.", 24, DesenhoTropas.COR_VIDA],
		["Atender ao sinal faz o estandarte recarregar mais rápido.", 20, Color.WHITE],
		["Espaço   Cavalaria: socorre as companhias mais recuadas.", 24, Color(0.9, 0.9, 0.95)],
		["A e D galopam. K ou Shift desvia. Saia das áreas vermelhas.", 24, Color.WHITE],
		["", 10, Color.WHITE],
		["Aperte Enter para começar", 26, OURO],
	]
	var y := 240.0
	for linha: Array in linhas:
		_texto(Vector2(size.x / 2.0, y), linha[0], linha[1], linha[2])
		y += linha[1] * 1.55


func _desenhar_fim() -> void:
	draw_rect(Rect2(0, size.y * 0.3, size.x, 190.0), FUNDO)
	var titulo := "O campo é da França"
	if batalha.fase == BatalhaJoana.Fase.DERROTA:
		titulo = "Joana caiu" if not batalha.joana.viva() else "A linha se rompeu"
	_texto(Vector2(size.x / 2.0, size.y * 0.3 + 70.0), titulo, 48, OURO)
	_texto(Vector2(size.x / 2.0, size.y * 0.3 + 115.0), "Tempo: %d s" % int(batalha.tempo), 24, Color.WHITE)
	_texto(Vector2(size.x / 2.0, size.y * 0.3 + 155.0), "Aperte R para recomeçar", 24, Color.WHITE)


func _texto(onde: Vector2, texto: String, tamanho: int, cor: Color, alinhamento := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if alinhamento == HORIZONTAL_ALIGNMENT_CENTER:
		onde.x -= _letra.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x / 2.0
	draw_string_outline(_letra, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 6, Color(0, 0, 0, cor.a * 0.8))
	draw_string(_letra, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)
