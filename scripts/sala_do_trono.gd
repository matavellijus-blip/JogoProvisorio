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
## A fileira de trás e a da frente ficam à mesma distância de quem passa.
const GUARDAS: Array[float] = [2.5, 6.0, 9.5, 13.0, 16.5, 20.0]


func _ready() -> void:
	comecar()
	_piso()
	_paredes()
	_estrado()
	terminar()


func _piso() -> void:
	chao(COMECO, FIM, 0, MARMORE.darkened(0.12), FUNDO)
	var cores: Array[Color] = [PORFIRO, MARMORE_VERDE, MARMORE_AMARELO]
	var i := 0
	var x := COMECO + 1.0
	while x + 3.0 < FIM:
		bloco(Rect2(x, -5.6, 3.0, 3.0), 0, 0.004, cores[i % 3], false)
		bloco(Rect2(x + 0.7, -4.9, 1.6, 1.6), 0.004, 0.008, MARMORE.lightened(0.1), false)
		bloco(Rect2(x, -2.4, 3.0, 0.5), 0, 0.004, MARMORE_ESCURO, false)
		x += 3.5
		i += 1
	bloco(Rect2(COMECO, FRENTE, FIM - COMECO, DA_FRENTE - FRENTE), -0.6, 0, MARMORE.darkened(0.12), false)
	# A passadeira da porta ao trono.
	bloco(Rect2(COMECO, -0.85, X_DO_TRONO - COMECO - 2.6, 1.7), 0, 0.006, PURPURA_DO_PANO, false)
	for z: float in [-0.85, 0.75]:
		bloco(Rect2(COMECO, z, X_DO_TRONO - COMECO - 2.6, 0.1), 0.006, 0.01, OURO, false)


func _paredes() -> void:
	bloco(Rect2(COMECO, FUNDO - 0.4, FIM - COMECO, 0.4), 0, ALTO, MARMORE.darkened(0.05), false)
	bloco(Rect2(COMECO, FUNDO, FIM - COMECO, 0.08), 0, 1.3, PORFIRO, false)
	bloco(Rect2(COMECO, FUNDO, FIM - COMECO, 0.14), 1.3, 1.45, MARMORE, false)
	bloco(Rect2(COMECO, FUNDO, FIM - COMECO, 0.5), 7.6, 8.2, MARMORE.lightened(0.05), false)
	var x := COMECO + 2.0
	var i := 0
	while x < FIM - 1.0:
		coluna(x, 0, FUNDO + 0.9, 7.6, MARMORE_AMARELO, 0.42)
		if x + 5.0 < FIM:
			if i % 2 == 0:
				_nicho(x + 2.5, i)
			else:
				bloco(Rect2(x + 1.1, FUNDO, 2.8, 0.06), 2.0, 6.4, MARMORE_VERDE, false)
				bloco(Rect2(x + 1.5, FUNDO, 2.0, 0.09), 2.5, 5.9, MARMORE_AMARELO.darkened(0.1), false)
		# Janelas altas, por onde entra o dia.
		bloco(Rect2(x + 1.4, FUNDO, 2.2, 0.05), 8.7, 10.5, Color(0.93, 0.95, 1.0), false)
		x += 5.0
		i += 1
	# A porta, à esquerda, e a parede do trono, à direita.
	bloco(Rect2(COMECO - 0.4, FUNDO, 0.4, 5.6), 0, ALTO, MARMORE_ESCURO)
	bloco(Rect2(COMECO - 0.4, -1.4, 0.4, 3.1), 4.6, ALTO, MARMORE_ESCURO)
	bloco(Rect2(COMECO - 0.38, -1.4, 0.1, 3.1), 0, 4.6, Color(0.95, 0.93, 0.86), false)
	bloco(Rect2(FIM, FUNDO, 0.4, FRENTE - FUNDO), 0, ALTO, MARMORE_ESCURO)
	bloco(Rect2(FIM, FRENTE, 0.4, DA_FRENTE - FRENTE), 0, ALTO, MARMORE_ESCURO, false)
	bloco(Rect2(COMECO - 0.4, FRENTE, 0.4, DA_FRENTE - FRENTE), 0, ALTO, MARMORE_ESCURO, false)
	parede_da_frente(COMECO, FIM, 0, ALTO, DA_FRENTE, MARMORE.darkened(0.05))
	parede_da_frente(COMECO, FIM, 0, 1.3, DA_FRENTE - 0.05, PORFIRO)
	var j := COMECO + 2.0
	while j < FIM - 1.0:
		parede_da_frente(j - 0.35, j + 0.35, 1.3, 6.3, DA_FRENTE - 0.05, MARMORE_AMARELO)
		j += 5.0
	bloco(Rect2(FIM - 0.1, -4.0, 0.1, 5.2), 0.6, 7.4, PORFIRO, false)


## Nicho com a estátua de um deus, em basalto escuro.
func _nicho(x: float, i: int) -> void:
	bloco(Rect2(x - 1.2, FUNDO, 2.4, 0.05), 1.45, 6.6, VAO.lightened(0.12), false)
	bloco(Rect2(x - 1.35, FUNDO, 0.15, 0.25), 1.45, 6.6, MARMORE, false)
	bloco(Rect2(x + 1.2, FUNDO, 0.15, 0.25), 1.45, 6.6, MARMORE, false)
	bloco(Rect2(x - 0.7, FUNDO + 0.05, 1.4, 0.9), 1.45, 1.9, MARMORE, false)
	var pedra := Color(0.2, 0.22, 0.24)
	cilindro(Vector3(x, 1.9, FUNDO + 0.55), 0.42, 1.7, pedra, 0.34, 10, false)
	bloco(Rect2(x - 0.55, FUNDO + 0.3, 1.1, 0.5), 3.6, 4.5, pedra, false)
	bloco(Rect2(x - 0.22, FUNDO + 0.33, 0.44, 0.44), 4.6, 5.15, pedra, false)
	bloco(Rect2(x + (0.55 if i % 4 == 0 else -0.8), FUNDO + 0.4, 0.25, 0.25), 3.1, 5.4, pedra, false)


func _estrado() -> void:
	for i in 3:
		bloco(Rect2(X_DO_TRONO - 2.2 + 0.45 * i, -3.0, FIM - X_DO_TRONO + 2.2 - 0.45 * i, 4.6), 0.2 * i, 0.2 * (i + 1), MARMORE if i % 2 == 0 else MARMORE.darkened(0.12), false)
	var y := ALTO_DO_ESTRADO
	bloco(Rect2(X_DO_TRONO - 0.35, -0.55, 0.85, 1.1), y, y + 0.44, OURO.darkened(0.15), false)
	bloco(Rect2(X_DO_TRONO + 0.35, -0.6, 0.2, 1.2), y, y + 1.9, OURO, false)
	for z: float in [-0.6, 0.48]:
		bloco(Rect2(X_DO_TRONO - 0.35, z, 0.85, 0.12), y + 0.44, y + 0.68, OURO, false)
	# O dossel, e as duas brasas.
	bloco(Rect2(X_DO_TRONO - 0.6, -1.5, 2.6, 3.0), y + 4.0, y + 4.25, PURPURA_DO_PANO, false)
	for z: float in [-1.4, 1.3]:
		cilindro(Vector3(X_DO_TRONO + 1.7, y, z), 0.09, 4.0, OURO, 0.09, 8, false)
	bloco(Rect2(X_DO_TRONO + 1.8, -1.4, 0.06, 2.8), y, y + 4.0, PURPURA_DO_PANO.darkened(0.2), false)
	for z: float in [-2.3]:
		cilindro(Vector3(X_DO_TRONO - 0.6, y, z), 0.05, 1.0, BRONZE, 0.05, 8, false)
		cilindro(Vector3(X_DO_TRONO - 0.6, y + 1.0, z), 0.16, 0.16, BRONZE, 0.28, 10, false)
		cilindro(Vector3(X_DO_TRONO - 0.6, y + 1.14, z), 0.2, 0.04, Color(1.0, 0.5, 0.2), 0.2, 10, false)
	luz(Vector3(X_DO_TRONO - 1.4, 3.6, 1.6), 1.1, 6.0, Color(1.0, 0.88, 0.7))
