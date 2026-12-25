@tool
class_name SalaDoTrono
extends RomaEmBlocos
## A sala de audiências do palácio, vista de lado: mármores de várias cores, colunas amarelas, nichos com deuses e,
## no fundo, o trono sobre três degraus. Tudo é grande demais, para diminuir quem entra.

const COMECO := -7.0
const FIM := 38.0
const X_DO_TRONO := 31.2
## Onde quem é chamado para.
const X_DIANTE := 24.4
const ALTO := 11.0
const ALTO_DO_ESTRADO := 0.6
const FUNDO := -7.0
const DA_FRENTE := 6.6
const PURPURA_DO_PANO := Color(0.34, 0.1, 0.2)
const OURO := Color(0.76, 0.6, 0.26)
const CLARAO := Color(0.95, 0.93, 0.86)
const CHAO := Color(0.5, 0.48, 0.45)
## Quem está em cada nicho. Hércules e Baco de basalto, colossais, vieram mesmo da sala de audiências do Palatino.
const DEUSES: Array[String] = ["hercules", "baco", "marte", "jupiter"]
## A fileira de trás e a da frente ficam à mesma distância de quem passa.
const GUARDAS: Array[float] = [2.5, 6.0, 9.5, 13.0, 16.5, 20.0]


func _ready() -> void:
	_da_casa = {PURPURA_DO_PANO: "pano", OURO: "metal", CLARAO: "ceu", CHAO: "marmore"}
	comecar()
	_piso()
	_paredes()
	_estrado()
	terminar()
	_sombra_do_teto()


func _piso() -> void:
	chao(COMECO, FIM, 0, CHAO, FUNDO)
	var cores: Array[Color] = [PORFIRO, MARMORE_VERDE, MARMORE_AMARELO]
	var i := 0
	var x := COMECO + 1.0
	while x + 3.0 < FIM:
		bloco(Rect2(x, -5.6, 3.0, 3.0), 0, 0.004, cores[i % 3], false)
		bloco(Rect2(x + 0.7, -4.9, 1.6, 1.6), 0.004, 0.008, MARMORE.lightened(0.1), false)
		bloco(Rect2(x, -2.4, 3.0, 0.5), 0, 0.004, MARMORE_ESCURO, false)
		x += 3.5
		i += 1
	bloco(Rect2(COMECO, FRENTE, FIM - COMECO, DA_FRENTE - FRENTE), -0.6, 0, CHAO, false)
	# A passadeira da porta ao trono.
	bloco(Rect2(COMECO, -0.85, X_DO_TRONO - COMECO - 2.6, 1.7), 0, 0.006, PURPURA_DO_PANO, false)
	for z: float in [-0.85, 0.75]:
		bloco(Rect2(COMECO, z, X_DO_TRONO - COMECO - 2.6, 0.1), 0.006, 0.01, OURO, false)


func _paredes() -> void:
	# Quatro tramos de dez metros, e um pedaço de parede em cada ponta.
	for i in 4:
		peca("tramo_de_palacio", Transform3D(Basis.IDENTITY, Vector3(-5.0 + 10.0 * i, 0, 0)))
		deus(DEUSES[i], Vector3(-2.5 + 10.0 * i, 2.08, FUNDO - 0.2), 1.85, {"marmore_de_estatua": "basalto_de_estatua"})
	for i in 5:
		peca("forro_de_palacio", Transform3D(Basis.IDENTITY, Vector3(COMECO + 9.0 * i, ALTO, 0)), {}, false)
	for ponta: Rect2 in [Rect2(COMECO, 0, 2, ALTO), Rect2(35, 0, FIM - 35, ALTO)]:
		bloco(Rect2(ponta.position.x, FUNDO - 0.4, ponta.size.x, 0.4), 0, ALTO, MARMORE, false)
		bloco(Rect2(ponta.position.x, FUNDO, ponta.size.x, 0.06), 0, 1.42, PORFIRO, false)
		bloco(Rect2(ponta.position.x, FUNDO, ponta.size.x, 1.38), 7.6, 8.5, MARMORE, false)
	for i in 9:
		coluna(-5.0 + 5.0 * i, 0, FUNDO + 0.9, 7.6, MARMORE_AMARELO, 0.42)
	# A porta, à esquerda, e a parede do trono, à direita.
	bloco(Rect2(COMECO - 0.4, FUNDO, 0.4, 5.6), 0, ALTO, MARMORE_ESCURO)
	bloco(Rect2(COMECO - 0.4, -1.4, 0.4, 3.1), 4.6, ALTO, MARMORE_ESCURO)
	bloco(Rect2(COMECO - 0.38, -1.4, 0.1, 3.1), 0, 4.6, CLARAO, false)
	for z: float in [-1.62, 1.4]:
		bloco(Rect2(COMECO - 0.05, z, 0.16, 0.3), 0, 4.75, MARMORE, false)
	bloco(Rect2(COMECO - 0.05, -1.75, 0.26, 3.6), 4.6, 5.0, MARMORE, false)
	bloco(Rect2(FIM, FUNDO, 0.4, FRENTE - FUNDO), 0, ALTO, MARMORE_ESCURO)
	bloco(Rect2(FIM, FRENTE, 0.4, DA_FRENTE - FRENTE), 0, ALTO, MARMORE_ESCURO, false)
	bloco(Rect2(COMECO - 0.4, FRENTE, 0.4, DA_FRENTE - FRENTE), 0, ALTO, MARMORE_ESCURO, false)
	parede_da_frente(COMECO, FIM, 0, ALTO, DA_FRENTE, MARMORE.darkened(0.05))
	parede_da_frente(COMECO, FIM, 0, 1.3, DA_FRENTE - 0.05, PORFIRO)
	var j := COMECO + 2.0
	while j < FIM - 1.0:
		parede_da_frente(j - 0.35, j + 0.35, 1.3, 5.0, DA_FRENTE - 0.05, MARMORE_AMARELO)
		if j + 5.0 < FIM - 1.0:
			parede_da_frente(j + 1.1, j + 3.9, 2.0, 3.6, DA_FRENTE - 0.04, MARMORE_VERDE)
			parede_da_frente(j + 1.35, j + 3.65, 2.25, 3.1, DA_FRENTE - 0.05, MARMORE)
			parede_da_frente(j + 1.6, j + 3.4, 2.5, 2.6, DA_FRENTE - 0.06, PORFIRO)
		j += 5.0
	parede_da_frente(COMECO, FIM, 6.3, 0.7, DA_FRENTE - 0.06, PORFIRO)
	for y: float in [1.3, 6.2, 7.0]:
		parede_da_frente(COMECO, FIM, y, 0.1, DA_FRENTE - 0.07, MARMORE_AMARELO)
	_revestir_a_ponta(COMECO, 1.0, [[-6.2, -2.6], [2.4, 5.9]])
	_revestir_a_ponta(FIM, -1.0, [[-6.2, -4.4], [1.6, 5.9]])
	bloco(Rect2(FIM - 0.1, -4.0, 0.1, 5.2), 0.6, 7.4, PORFIRO, false)


## Rodapé, quadros, faixa e filetes nas paredes da porta e do trono, como nas outras. "lado" aponta para dentro.
func _revestir_a_ponta(x: float, lado: float, quadros: Array) -> void:
	var placa := func(z0: float, z1: float, de_y: float, ate_y: float, grossura: float, cor: Color) -> void:
		bloco(Rect2(x if lado > 0.0 else x - grossura, z0, grossura, z1 - z0), de_y, ate_y, cor, false)
	placa.call(FUNDO, DA_FRENTE, 6.3, 7.0, 0.05, PORFIRO)
	for y: float in [6.2, 7.0]:
		placa.call(FUNDO, DA_FRENTE, y, y + 0.1, 0.09, OURO)
	for quadro: Array in quadros:
		var de: float = quadro[0]
		var ate: float = quadro[1]
		placa.call(de - 0.5, ate + 0.5, 0.0, 1.3, 0.05, PORFIRO)
		placa.call(de - 0.5, ate + 0.5, 1.3, 1.4, 0.09, OURO)
		placa.call(de, ate, 2.0, 5.6, 0.04, MARMORE_VERDE)
		placa.call(de + 0.25, ate - 0.25, 2.25, 5.35, 0.06, MARMORE)
		placa.call(de + 0.5, ate - 0.5, 2.5, 5.1, 0.08, MARMORE_AMARELO)


func _estrado() -> void:
	for i in 3:
		bloco(Rect2(X_DO_TRONO - 2.2 + 0.45 * i, -3.0, FIM - X_DO_TRONO + 2.2 - 0.45 * i, 4.6), 0.2 * i, 0.2 * (i + 1), MARMORE if i % 2 == 0 else MARMORE.darkened(0.12), false)
	var y := ALTO_DO_ESTRADO
	peca("trono", Transform3D(Basis.IDENTITY, Vector3(X_DO_TRONO, y, 0)))
	peca("braseiro", Transform3D(Basis.IDENTITY, Vector3(X_DO_TRONO - 0.75, y, -2.3)))
	luz(Vector3(X_DO_TRONO - 0.75, y + 1.5, -2.3), 1.2, 4.0, Color(1.0, 0.5, 0.22), true)
	luz(Vector3(X_DO_TRONO - 1.4, 3.6, 1.6), 1.1, 6.0, Color(1.0, 0.88, 0.7))


## O que o teto tapa do sol: sobram faixas de luz, uma entre cada par de colunas, e quem entra passa por elas.
func _sombra_do_teto() -> void:
	var x := COMECO - 12.0
	while x < FIM + 14.0:
		var tampa := MeshInstance3D.new()
		var forma := BoxMesh.new()
		forma.size = Vector3(3.1, 0.2, 40)
		tampa.mesh = forma
		tampa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		tampa.position = Vector3(x, ALTO + 1.5, 4)
		add_child(tampa)
		x += 5.0
