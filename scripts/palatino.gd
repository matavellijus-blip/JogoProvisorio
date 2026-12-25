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
const AO_LONGE := {"reboco_ocre": "ocre_ao_longe", "reboco_claro": "claro_ao_longe"}
const DEUSES: Array[String] = ["marte", "ceres", "mercurio", "apolo", "hercules", "jupiter", "baco"]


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
			# Um parapeito no fundo, com a estátua de um deus em cada ponta.
			for j in 5:
				peca("balaustre_do_patamar", Transform3D(Basis.IDENTITY, Vector3(patamar.x + 2.0 * j, patamar.z, -6.95)))
			for ponta in 2:
				var x := patamar.x + 0.9 if ponta == 0 else patamar.y - 0.9
				bloco(Rect2(x - 0.68, -6.98, 1.36, 1.36), patamar.z, patamar.z + 0.16, MARMORE, false)
				bloco(Rect2(x - 0.56, -6.86, 1.12, 1.12), patamar.z + 0.16, patamar.z + 1.36, MARMORE_ESCURO, false)
				bloco(Rect2(x - 0.66, -6.96, 1.32, 1.32), patamar.z + 1.36, patamar.z + 1.5, MARMORE, false)
				deus(DEUSES[(2 * i + ponta) % DEUSES.size()], Vector3(x, patamar.z + 1.5, -6.3), 1.3)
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
	bloco(Rect2(X_DO_ARCO - 2.1, -3.65, 4.2, 5.4), Y_DO_ALTO + 5.35, Y_DO_ALTO + 5.6, CALCARIO, false)
	bloco(Rect2(X_DO_ARCO - 2.08, -3.63, 4.16, 5.36), Y_DO_ALTO + 3.95, Y_DO_ALTO + 4.18, MARMORE, false)
	for x: float in [X_DO_ARCO - 1.2, X_DO_ARCO + 1.2]:
		bloco(Rect2(x - 0.6, -3.7, 1.2, 2.1), Y_DO_ALTO, Y_DO_ALTO + 0.5, MARMORE, false)
		bloco(Rect2(x - 0.56, -3.66, 1.12, 2.02), Y_DO_ALTO + 3.5, Y_DO_ALTO + 3.7, MARMORE, false)
		coluna(x, Y_DO_ALTO + 0.5, -1.45, 3.1, MARMORE_AMARELO, 0.17)


## A fachada de oito colunas olha para a câmera, com os degraus de onde os imperadores descem.
func _templo() -> void:
	var y := Y_DO_ALTO
	for i in 5:
		bloco(Rect2(X_DO_TEMPLO - 11.0, Z_DO_TEMPLO - 9.0, 22.0, 9.0 + 0.5 * (4 - i) + 1.0), y + 0.2 * i, y + 0.2 * (i + 1), MARMORE.darkened(0.03 * (i % 2)), false)
	for i in 8:
		coluna(X_DO_TEMPLO - 9.1 + 2.6 * i, y + 1.0, Z_DO_TEMPLO, 8.4, MARMORE_AMARELO if i in [3, 4] else MARMORE, 0.5)
	peca("frontao", Transform3D(Basis.IDENTITY, Vector3(X_DO_TEMPLO, y + 9.4, Z_DO_TEMPLO)))
	bloco(Rect2(X_DO_TEMPLO - 9.6, Z_DO_TEMPLO - 6.0, 19.2, 0.4), y + 1.0, y + 9.4, MARMORE, false)
	bloco(Rect2(X_DO_TEMPLO - 9.6, Z_DO_TEMPLO - 5.6, 19.2, 0.12), y + 1.0, y + 2.3, PORFIRO, false)
	peca("porta_do_templo", Transform3D(Basis.IDENTITY, Vector3(X_DO_TEMPLO, y + 1.0, Z_DO_TEMPLO - 5.6)))
	for lado: float in [-1.0, 1.0]:
		for x: float in [4.3, 7.6]:
			bloco(Rect2(X_DO_TEMPLO + lado * x - 1.1, Z_DO_TEMPLO - 5.6, 2.2, 0.1), y + 3.0, y + 7.6, MARMORE_VERDE, false)
			bloco(Rect2(X_DO_TEMPLO + lado * x - 0.85, Z_DO_TEMPLO - 5.55, 1.7, 0.1), y + 3.25, y + 7.35, MARMORE_AMARELO, false)
	# Dois braseiros acesos nos degraus.
	for lado: float in [-1.0, 1.0]:
		peca("braseiro", Transform3D(Basis.from_scale(Vector3.ONE * 1.3), Vector3(X_DO_TEMPLO + lado * 3.9, y + 1.0, Z_DO_TEMPLO + 0.55)))
		_vela(Vector3(X_DO_TEMPLO + lado * 3.9, y + 2.55, Z_DO_TEMPLO + 0.55), 0.7)


func _jardim() -> void:
	var y := Y_DO_ALTO
	chao(X_DO_JARDIM, FIM_DO_JARDIM + 4.0, y, GRAMA, -13.0)
	bloco(Rect2(X_DO_JARDIM, FRENTE, FIM_DO_JARDIM + 4.0 - X_DO_JARDIM, 9.0), y - 0.6, y, GRAMA, false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 90
	for i in 3600:
		var x := sorte.randf_range(X_DO_JARDIM + 0.3, FIM_DO_JARDIM)
		var z := -9.2 + 19.0 * sorte.randf()
		# Onde todo mundo passa, o capim é mais ralo e baixo.
		var pisado := smoothstep(2.4, 0.6, absf(z))
		if sorte.randf() < pisado * 0.55:
			continue
		peca("tufo_de_capim", Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3(1.4, 1.0, 1.4) * sorte.randf_range(0.35, 0.7) * lerpf(1.0, 0.6, pisado)), Vector3(x, y - 0.01, z)), {"capim": "grama"}, false)
	# O pórtico de tijolo, com dois andares, ao longo de todo o fundo e no fim.
	bloco(Rect2(X_DO_JARDIM, -13.0, FIM_DO_JARDIM - X_DO_JARDIM, 3.5), y, y + 0.12, CALCARIO, false)
	var vaos := roundi((FIM_DO_JARDIM - X_DO_JARDIM) / 3.2)
	var passo := (FIM_DO_JARDIM - X_DO_JARDIM) / vaos
	for i in vaos:
		peca("vao_do_portico", Transform3D(Basis.from_scale(Vector3(passo / 3.2, 1, 1)), Vector3(X_DO_JARDIM + passo * i, y, 0)))
	telhado(X_DO_JARDIM, FIM_DO_JARDIM, y + 4.72, -9.35, 3.4)
	_beira(X_DO_JARDIM, FIM_DO_JARDIM, y + 9.3, -12.6)
	bloco(Rect2(FIM_DO_JARDIM, -13.0, 0.5, 14.7), y, y + 9.0, TIJOLO.darkened(0.08))
	bloco(Rect2(FIM_DO_JARDIM, FRENTE, 0.5, 9.0), y, y + 9.0, TIJOLO.darkened(0.08), false)
	# A parede do fim tem os mesmos arcos, cegos.
	for i in 6:
		peca("vao_do_portico", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(FIM_DO_JARDIM - 9.9, y, -9.6 + 3.2 * i)))
	# Canteiros e a fonte seca, no meio do caminho.
	for i in 6:
		var centro := X_DO_JARDIM + 5.0 + 8.2 * i
		peca("sebe", Transform3D(Basis.IDENTITY, Vector3(centro, y, -7.05)))
		coisa("cenario/quartel/cipreste", Vector3(centro + 3.9, y, -7.2), 1.7 * i, 0.5 + 0.04 * (i % 3))
		if i % 2 == 0:
			bloco(Rect2(centro - 0.4, -6.1, 0.8, 0.8), y, y + 1.0, MARMORE, false)
			deus(DEUSES[(i + 3) % DEUSES.size()], Vector3(centro, y + 1.0, -5.7), 0.95)
		else:
			vaso(centro - 2.3, y, -7.0)
			vaso(centro + 2.3, y, -7.0)


func _longe() -> void:
	# A cidade do outro lado, atrás da câmera de lado: aparece quando se olha dos degraus para fora.
	bloco(Rect2(COMECO - 180, 3, 340, 170), -6.5, -6, CALCARIO.darkened(0.2), false)
	# A frente destes olha para cá, então eles ficam de costas para a câmera de lado.
	for i in 16:
		var x := COMECO - 6.0 + 10.2 * i
		peca("quarteirao_" + "abc"[(i * 2) % 3], Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(1, 1.0 + 0.12 * ((i * 5) % 4), 1)), Vector3(x + 9.6, -6, 30 + 4 * (i % 3))), AO_LONGE, false)
	# Mais fileiras, cada vez mais longe e com ruas entre elas, até o aqueduto. É o que se vê atrás de Sebastião quando
	# ele fala aos imperadores.
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 303
	for fila in 4:
		for i in 17 if fila > 0 else 9:
			var x := COMECO - 12.0 - 10.6 * i + 9.0 * fila
			var z := 30.0 + 19.0 * fila + sorte.randf_range(-2.5, 2.5)
			if sorte.randf() < 0.14:
				# Um terreiro com pinheiros no lugar de um prédio.
				for j in 2:
					coisa("cenario/quartel/pinheiro", Vector3(x + 3.0 + 4.0 * j, -6, z + 2.0 * j), sorte.randf() * TAU, sorte.randf_range(1.0, 1.35))
				continue
			var de_lado := sorte.randf() < 0.25
			var giro := Basis(Vector3.UP, PI if not de_lado else PI / 2)
			peca("quarteirao_" + "abc"[sorte.randi() % 3], Transform3D(giro.scaled_local(Vector3(1, sorte.randf_range(0.8, 1.35), 1)), Vector3(x + (9.6 if not de_lado else 0.0), -6, z)), AO_LONGE, false)
	for i in 40:
		peca("arco_do_aqueduto", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(COMECO - 150.0 + 11.25 * i, -6, 118)), {}, false)
	for i in 9:
		var x := COMECO + 9.0 * i
		peca("quarteirao_" + "bca"[i % 3], Transform3D(Basis.from_scale(Vector3(1, 1.0 + 0.1 * (i % 2), 1)), Vector3(x, altura_em(x) - 1.6, -21 - 2 * (i % 2))), AO_LONGE, false)
	for i in 8:
		coisa("cenario/quartel/" + ("pinheiro" if i % 2 == 0 else "cipreste"), Vector3(COMECO + 5.0 + 9.4 * i, altura_em(COMECO + 5.0 + 9.4 * i) - 2.0, -18.5), 1.3 * i, 0.8)
