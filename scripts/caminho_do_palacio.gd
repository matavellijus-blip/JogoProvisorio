@tool
class_name CaminhoDoPalacio
extends RomaEmBlocos
## O caminho da cena S3, em uma linha só: a casa vazia de Cromácio, as ruas, os telhados, o pátio de serviço e os
## três lances de escada do palácio, até a porta do sótão. À noite.

const X_DA_PORTA := 11.0
const X_DA_ESCADA_DE_MAO := 55.4
const X_DOS_TELHADOS := 56.0
const X_DO_PATIO := 90.0
const X_DA_FONTE := 105.0
const X_DO_PALACIO := 122.0
const Y_DOS_TELHADOS := 5.0
## Começo e fim de cada patamar, e a altura dele.
const PATAMARES: Array[Vector3] = [Vector3(130, 143, 3), Vector3(148, 161, 6), Vector3(166, 180, 9)]
const PORTAS_DA_RUA: Array[float] = [16.5, 24.0, 31.5, 39.0, 46.5]
const ANTEPAROS: Array[float] = [60.5, 69.5, 75.0, 84.5]
const PILARES: Array[float] = [93.5, 99.5, 110.5, 116.0]


func _ready() -> void:
	comecar()
	_casa_vazia()
	_ruas()
	_telhados()
	_patio()
	_palacio()
	terminar()


## Só os pedestais ficaram.
func _casa_vazia() -> void:
	chao(-6, X_DA_PORTA, 0, MARMORE.darkened(0.25))
	bloco(Rect2(-6, -3.5, X_DA_PORTA + 6, 0.3), 0, 4.2, Color(0.42, 0.18, 0.15))
	bloco(Rect2(-6, -3.5, X_DA_PORTA + 6, 0.36), 0, 0.8, MARMORE_ESCURO, false)
	bloco(Rect2(-6, -3.5, X_DA_PORTA + 6, 5.2), 4.2, 4.45, MADEIRA.darkened(0.2), false)
	bloco(Rect2(-6.4, -3.5, 0.4, 5.2), 0, 4.4, CORTE)
	for x: float in [-2.5, 1.0, 4.5, 8.0]:
		bloco(Rect2(x - 0.55, -2.6, 1.1, 1.0), 0, 0.2, MARMORE.darkened(0.1), false)
		bloco(Rect2(x - 0.45, -2.5, 0.9, 0.8), 0.2, 1.1, MARMORE, false)
		bloco(Rect2(x - 0.55, -2.6, 1.1, 1.0), 1.1, 1.25, MARMORE.darkened(0.1), false)
	bloco(Rect2(X_DA_PORTA - 0.2, -3.5, 0.4, 2.4), 0, 4.4, REBOCO)
	bloco(Rect2(X_DA_PORTA - 0.2, -1.1, 0.4, 2.8), 2.7, 4.4, REBOCO)
	luz(Vector3(2.6, 2.6, 0.6), 1.6, 8.0)
	luz(Vector3(7.4, 2.4, -0.8), 1.3, 6.0)


func _ruas() -> void:
	chao(X_DA_PORTA, X_DOS_TELHADOS, 0, PEDRA.darkened(0.15))
	pedras(X_DA_PORTA, X_DOS_TELHADOS, 0, PEDRA, 31)
	var trechos: Array = [[11.2, 20.5, 14.0, REBOCO], [20.5, 28.0, 15.5, TIJOLO], [28.0, 36.0, 13.0, REBOCO_ESCURO], [36.0, 43.0, 16.0, REBOCO], [43.0, 56.0, 14.5, TIJOLO.darkened(0.1)]]
	for i in trechos.size():
		var trecho: Array = trechos[i]
		var portas := PORTAS_DA_RUA.filter(func(x: float) -> bool: return x > trecho[0] and x < trecho[1])
		fachada(trecho[0], trecho[1], 0, trecho[2], trecho[3], portas, 40 + i, false)
	# Roupa nos varais e coisas de quem mora ali.
	for i in 4:
		var x := 19.0 + 8.5 * i
		bloco(Rect2(x - 2.2, -0.9, 4.4, 0.03), 5.6, 5.63, CORTE.lightened(0.2), false)
		for j in 3:
			bloco(Rect2(x - 1.8 + 1.3 * j, -0.91, 0.8, 0.05), 4.7 - 0.1 * j, 5.6, [REBOCO.lightened(0.3), PORFIRO, MARMORE_VERDE][j], false)
	for x: float in [21.6, 29.4, 44.6]:
		anfora(x, 0, -1.0)
		anfora(x + 0.42, 0, -1.02)
	bloco(Rect2(35.2, -1.2, 1.3, 0.7), 0, 0.75, MADEIRA, false)
	bloco(Rect2(52.6, -1.2, 0.8, 0.7), 0, 0.6, MADEIRA, false)
	tocha(Vector3(13.4, 2.4, PAREDE + 0.2), 1.5, 6.0)
	tocha(Vector3(35.0, 2.6, PAREDE + 0.2), 1.3, 6.0)
	tocha(Vector3(51.0, 2.5, PAREDE + 0.2), 1.4, 6.0)


func _telhados() -> void:
	var largura := X_DO_PATIO - X_DOS_TELHADOS
	bloco(Rect2(X_DOS_TELHADOS, -7, largura, 7 + FRENTE), -1, Y_DOS_TELHADOS, REBOCO_ESCURO)
	bloco(Rect2(X_DOS_TELHADOS, FRENTE, largura, 0.02), -6, 0, CORTE, false)
	bloco(Rect2(X_DOS_TELHADOS, FRENTE, largura, 0.04), Y_DOS_TELHADOS - 0.25, Y_DOS_TELHADOS, TELHA, false)
	for i in 11:
		bloco(Rect2(X_DOS_TELHADOS + 1.4 + 3.05 * i, FRENTE, 0.8, 0.04), 2.0, 3.2, JANELA_ACESA if i in [2, 7] else VAO, false)
	escada_de_mao(X_DA_ESCADA_DE_MAO, 0, Y_DOS_TELHADOS)
	tablado(X_DA_ESCADA_DE_MAO - 0.75, X_DOS_TELHADOS, Y_DOS_TELHADOS)
	# Parapeito do lado da rua e prédios mais altos atrás.
	bloco(Rect2(X_DOS_TELHADOS, -1.7, largura, 0.2), Y_DOS_TELHADOS, Y_DOS_TELHADOS + 0.5, REBOCO, false)
	telhado(58, 70, Y_DOS_TELHADOS + 0.3, -1.8)
	telhado(78, 89, Y_DOS_TELHADOS + 0.3, -1.8)
	for x in ANTEPAROS:
		anteparo(x, Y_DOS_TELHADOS)
	for i in 6:
		var x := 52.0 + 8.0 * i
		bloco(Rect2(x, -16 - 2 * (i % 2), 7.4, 6), 0, 9.0 + 2.3 * (i % 3), REBOCO_ESCURO.darkened(0.25 + 0.1 * (i % 2)), false)
		bloco(Rect2(x + 2.0, -9.98 - 2 * (i % 2), 0.8, 0.03), 7.0, 8.0, JANELA_ACESA if i % 3 == 0 else VAO, false)
	luz(Vector3(66, Y_DOS_TELHADOS + 3.5, 2.0), 0.8, 9.0, Color(0.62, 0.74, 1))
	luz(Vector3(80, Y_DOS_TELHADOS + 3.5, 2.0), 0.8, 9.0, Color(0.62, 0.74, 1))


func _patio() -> void:
	chao(X_DO_PATIO, X_DO_PALACIO, 0, PEDRA.lightened(0.1))
	pedras(X_DO_PATIO, X_DO_PALACIO, 0, PEDRA.lightened(0.1), 77)
	escada_de_mao(X_DO_PATIO + 0.6, 0, Y_DOS_TELHADOS)
	tablado(X_DO_PATIO, X_DO_PATIO + 1.3, Y_DOS_TELHADOS)
	bloco(Rect2(X_DO_PATIO, -5.2, X_DO_PALACIO - X_DO_PATIO, 0.6), 0, 9.5, TIJOLO.darkened(0.12), false)
	for i in 10:
		bloco(Rect2(X_DO_PATIO + 1.5 + 3.1 * i, -4.6, 0.9, 0.04), 5.8, 7.2, VAO, false)
	for x in PILARES:
		pilar(x, 0, 4.0, TIJOLO)
	bloco(Rect2(X_DO_PATIO, -1.2, X_DO_PALACIO - X_DO_PATIO, 0.7), 4.0, 4.6, TIJOLO.darkened(0.2), false)
	# A fonte de serviço, com a bica alta.
	bloco(Rect2(X_DA_FONTE - 2.2, -4.2, 4.4, 1.9), 0, 0.75, MARMORE.darkened(0.2), false)
	bloco(Rect2(X_DA_FONTE - 2.0, -4.0, 4.0, 1.5), 0.75, 0.78, Color(0.3, 0.46, 0.55), false)
	bloco(Rect2(X_DA_FONTE - 0.45, -4.6, 0.9, 0.5), 0, 2.4, MARMORE, false)
	bloco(Rect2(X_DA_FONTE - 0.1, -4.1, 0.2, 0.12), 0.78, 1.9, Color(0.62, 0.76, 0.84, 0.75), false)
	for x: float in [91.8, 119.6]:
		anfora(x, 0, -1.6)
		anfora(x + 0.4, 0, -1.7)
	tocha(Vector3(97.0, 2.7, -4.4), 1.6, 8.0)
	tocha(Vector3(113.5, 2.7, -4.4), 1.6, 8.0)
	luz(Vector3(X_DA_FONTE, 3.2, 0.5), 0.8, 7.0, Color(0.66, 0.78, 1))


func _palacio() -> void:
	var fim := PATAMARES[2].y
	# Parede do poço da escada, com mármore até a altura do peito em cada patamar.
	bloco(Rect2(X_DO_PALACIO, -2.6, fim + 6 - X_DO_PALACIO, 0.5), -1, 15, REBOCO, false)
	bloco(Rect2(X_DO_PALACIO - 0.3, -2.6, 0.6, 1.4), 0, 9.5, MARMORE.darkened(0.1), false)
	bloco(Rect2(X_DO_PALACIO - 0.3, -2.6, 0.6, 4.3), 3.0, 9.5, MARMORE.darkened(0.1), false)
	chao(X_DO_PALACIO, 125, 0, MARMORE.darkened(0.3), -2.2)
	var chegada := Vector2(125, 0)
	for i in PATAMARES.size():
		var patamar := PATAMARES[i]
		lance(chegada, Vector2(patamar.x, patamar.z), MARMORE.darkened(0.35), -2.1)
		chao(patamar.x, patamar.y, patamar.z, MARMORE.darkened(0.3), -2.2)
		bloco(Rect2(patamar.x, -2.1, patamar.y - patamar.x, 0.06), patamar.z, patamar.z + 1.2, [MARMORE_ESCURO, MARMORE_VERDE, PORFIRO][i], false)
		bloco(Rect2(patamar.x, -2.1, patamar.y - patamar.x, 0.1), patamar.z + 1.2, patamar.z + 1.3, MARMORE, false)
		for j in 3:
			coluna(patamar.x + 1.6 + 4.9 * j, patamar.z, -1.75, 3.6, MARMORE_AMARELO, 0.2)
		tocha(Vector3(patamar.x + 4.0, patamar.z + 2.3, -1.9), 2.0, 7.5)
		tocha(Vector3(patamar.x + 9.0, patamar.z + 2.3, -1.9), 2.0, 7.5)
		chegada = Vector2(patamar.y, patamar.z)
	# A porta de serviço de Cástulo, no segundo patamar, e a do sótão, no terceiro.
	for onde: Vector2 in [Vector2(159.4, 6), Vector2(178.3, 9)]:
		bloco(Rect2(onde.x - 0.7, -2.08, 1.4, 0.08), onde.y, onde.y + 2.4, VAO, false)
		for lado: float in [-0.85, 0.7]:
			bloco(Rect2(onde.x + lado, -2.1, 0.15, 0.16), onde.y, onde.y + 2.4, MADEIRA, false)
		bloco(Rect2(onde.x - 0.85, -2.1, 1.7, 0.16), onde.y + 2.4, onde.y + 2.55, MADEIRA, false)
	bloco(Rect2(fim, -2.6, 6.0, 4.3), 3, 15, CORTE)
