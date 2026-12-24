@tool
class_name Palatino
extends RomaEmBlocos
## O Palatino das cenas S8 e S9, em uma linha só: a praça, a escadaria em quatro lances com um patamar em cada, o alto
## com o templo de Heliogábalo no fundo e, mais adiante, o hipódromo do palácio, um jardim comprido cercado de pórticos.

const COMECO := -16.0
## Começo e fim de cada patamar, e a altura dele.
const PATAMARES: Array[Vector3] = [Vector3(4, 14, 1.6), Vector3(16, 26, 3.2), Vector3(28, 38, 4.8), Vector3(40, 50, 6.4), Vector3(52, 76, 8.0)]
const LANCE := 2.0
const X_DO_TEMPLO := 62.0
const Z_DO_TEMPLO := -9.0
const Y_DO_ALTO := 8.0
const X_DO_ARCO := 78.0
const X_DO_JARDIM := 82.0
const FIM_DO_JARDIM := 132.0
const CALCARIO := Color(0.7, 0.66, 0.57)


func _ready() -> void:
	comecar()
	_praca()
	_escadaria()
	_alto()
	_templo()
	_jardim()
	_longe()
	terminar()


## A altura do chão em cada x.
static func altura_em(x: float) -> float:
	var antes := Vector2(PATAMARES[0].x - LANCE, 0.0)
	for patamar in PATAMARES:
		if x < patamar.x:
			return lerpf(antes.y, patamar.z, clampf((x - antes.x) / (patamar.x - antes.x), 0.0, 1.0))
		if x <= patamar.y:
			return patamar.z
		antes = Vector2(patamar.y, patamar.z)
	return Y_DO_ALTO


func _praca() -> void:
	chao(COMECO, PATAMARES[0].x - LANCE, 0, CALCARIO.darkened(0.1), -14.0)
	pedras(COMECO, PATAMARES[0].x - LANCE, 0, CALCARIO, 71)
	bloco(Rect2(COMECO - 0.4, -14, 0.4, 15.7), 0, 9, MARMORE.darkened(0.2))


func _escadaria() -> void:
	var antes := Vector2(PATAMARES[0].x - LANCE, 0.0)
	for i in PATAMARES.size():
		var patamar := PATAMARES[i]
		lance(antes, Vector2(patamar.x, patamar.z), MARMORE, -7.0)
		if i < PATAMARES.size() - 1:
			chao(patamar.x, patamar.y, patamar.z, MARMORE.darkened(0.06), -7.0)
			pedras(patamar.x, patamar.y, patamar.z, MARMORE, 72 + i, 1.4)
			# Um muro baixo no fundo, com um pedestal em cada ponta.
			bloco(Rect2(patamar.x, -7.3, patamar.y - patamar.x, 0.4), patamar.z, patamar.z + 1.0, CALCARIO, false)
			for x: float in [patamar.x + 0.7, patamar.y - 0.7]:
				bloco(Rect2(x - 0.6, -6.9, 1.2, 1.2), patamar.z, patamar.z + 1.5, MARMORE_ESCURO, false)
				cilindro(Vector3(x, patamar.z + 1.5, -6.3), 0.42, 1.9, MARMORE, 0.3, 10, false)
				bloco(Rect2(x - 0.2, -6.5, 0.4, 0.4), patamar.z + 3.4, patamar.z + 3.9, MARMORE, false)
		antes = Vector2(patamar.y, patamar.z)


func _alto() -> void:
	var ultimo := PATAMARES[-1]
	chao(ultimo.x, X_DO_JARDIM, Y_DO_ALTO, MARMORE.darkened(0.04), -16.0)
	pedras(ultimo.x, ultimo.y, Y_DO_ALTO, MARMORE_AMARELO.lightened(0.25), 81, 1.2)
	# O arco que leva ao jardim.
	for x: float in [X_DO_ARCO - 1.2, X_DO_ARCO + 1.2]:
		bloco(Rect2(x - 0.5, -3.6, 1.0, 1.9), Y_DO_ALTO, Y_DO_ALTO + 5.6, TIJOLO, false)
	bloco(Rect2(X_DO_ARCO - 2.0, -3.6, 4.0, 5.3), Y_DO_ALTO + 4.0, Y_DO_ALTO + 5.6, TIJOLO, false)
	bloco(Rect2(X_DO_ARCO - 2.2, -3.7, 4.4, 5.5), Y_DO_ALTO + 5.6, Y_DO_ALTO + 5.9, MARMORE, false)


## A fachada de oito colunas olha para a câmera, com os degraus de onde os imperadores descem.
func _templo() -> void:
	var y := Y_DO_ALTO
	for i in 5:
		bloco(Rect2(X_DO_TEMPLO - 11.0, Z_DO_TEMPLO - 9.0, 22.0, 9.0 + 0.5 * (4 - i) + 1.0), y + 0.2 * i, y + 0.2 * (i + 1), MARMORE.darkened(0.03 * (i % 2)), false)
	for i in 8:
		coluna(X_DO_TEMPLO - 9.1 + 2.6 * i, y + 1.0, Z_DO_TEMPLO, 8.4, MARMORE_AMARELO if i in [3, 4] else MARMORE, 0.5)
	bloco(Rect2(X_DO_TEMPLO - 10.4, Z_DO_TEMPLO - 7.0, 20.8, 7.8), y + 9.4, y + 10.8, MARMORE, false)
	bloco(Rect2(X_DO_TEMPLO - 9.6, Z_DO_TEMPLO - 6.0, 19.2, 0.4), y + 1.0, y + 9.4, PORFIRO.lightened(0.05), false)
	bloco(Rect2(X_DO_TEMPLO - 1.4, Z_DO_TEMPLO - 5.6, 2.8, 0.1), y + 1.0, y + 7.4, VAO, false)
	for i in 6:
		bloco(Rect2(X_DO_TEMPLO - 10.4 + 1.7 * i, Z_DO_TEMPLO - 6.0, 20.8 - 3.4 * i, 6.4), y + 10.8 + 0.6 * i, y + 11.4 + 0.6 * i, MARMORE.lightened(0.04), false)


func _jardim() -> void:
	var y := Y_DO_ALTO
	chao(X_DO_JARDIM, FIM_DO_JARDIM + 4.0, y, GRAMA, -13.0)
	bloco(Rect2(X_DO_JARDIM, FRENTE, FIM_DO_JARDIM + 4.0 - X_DO_JARDIM, 9.0), y - 0.6, y, GRAMA, false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 90
	for i in 200:
		var onde := Vector3(sorte.randf_range(X_DO_JARDIM + 1, FIM_DO_JARDIM), y + 0.05, sorte.randf_range(-9, 10))
		caixa(onde, Vector3(sorte.randf_range(0.1, 0.4), 0.1, 0.05), GRAMA.lightened(sorte.randf_range(-0.08, 0.12)), false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(0, PI)))
	# O pórtico de tijolo, com dois andares, ao longo de todo o fundo e no fim.
	bloco(Rect2(X_DO_JARDIM, -13.4, FIM_DO_JARDIM - X_DO_JARDIM + 4.0, 0.4), y, y + 9.0, TIJOLO, false)
	bloco(Rect2(X_DO_JARDIM, -13.0, FIM_DO_JARDIM - X_DO_JARDIM, 3.2), y + 4.2, y + 4.8, MARMORE, false)
	bloco(Rect2(X_DO_JARDIM, -13.0, FIM_DO_JARDIM - X_DO_JARDIM, 3.2), y, y + 0.15, CALCARIO, false)
	var x := X_DO_JARDIM + 1.4
	while x < FIM_DO_JARDIM:
		bloco(Rect2(x - 0.3, -10.2, 0.6, 0.6), y, y + 4.2, TIJOLO.lightened(0.06), false)
		bloco(Rect2(x - 0.8, -13.0, 1.6, 0.05), y + 5.6, y + 7.8, VAO.lightened(0.08), false)
		x += 3.2
	telhado(X_DO_JARDIM, FIM_DO_JARDIM, y + 4.7, -9.8, 3.2)
	bloco(Rect2(FIM_DO_JARDIM, -13.0, 0.5, 14.7), y, y + 9.0, TIJOLO.darkened(0.08))
	bloco(Rect2(FIM_DO_JARDIM, FRENTE, 0.5, 9.0), y, y + 9.0, TIJOLO.darkened(0.08), false)
	# Canteiros e a fonte seca, no meio do caminho.
	for i in 6:
		var centro := X_DO_JARDIM + 5.0 + 8.2 * i
		bloco(Rect2(centro - 1.8, -7.6, 3.6, 1.1), y, y + 0.55, FOLHA, false)
		arvore(Vector2(centro + 3.9, -7.2), y, 1.1, false)


func _longe() -> void:
	# A cidade do outro lado, atrás da câmera de lado: aparece quando se olha dos degraus para fora.
	bloco(Rect2(COMECO - 30, 22, 190, 60), -6.5, -6, CALCARIO.darkened(0.2), false)
	for i in 16:
		var x := COMECO - 6.0 + 10.0 * i
		var alto := 9.0 + 2.6 * ((i * 5) % 4)
		bloco(Rect2(x, 30 + 4 * (i % 3), 9.2, 6.0), -6, alto, [CALCARIO, TIJOLO, REBOCO][i % 3], false)
		for j in 5:
			for k in 3:
				bloco(Rect2(x + 0.8 + 1.6 * j, 29.95 + 4 * (i % 3), 0.8, 0.05), alto - 3.2 - 3.0 * k, alto - 1.8 - 3.0 * k, VAO.lightened(0.12), false)
	for i in 9:
		var x := COMECO + 7.5 * i
		var alto := 9.0 + 2.5 * (i % 3)
		bloco(Rect2(x, -24 - 2 * (i % 2), 7.0, 3.0), -2, altura_em(x) + alto, [REBOCO, TIJOLO, CALCARIO][i % 3], false)
		for j in 4:
			for k in 2:
				bloco(Rect2(x + 0.8 + 1.5 * j, -21 - 2 * (i % 2), 0.8, 0.08), altura_em(x) + 3.0 + 3.2 * k, altura_em(x) + 4.6 + 3.2 * k, VAO.lightened(0.1), false)
