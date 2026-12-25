class_name PanoDobrado
extends RefCounted
## Panos de linho pequenos: dobrados, embrulhados ou enrolados num membro.


## Pano dobrado ou trouxa, com os cantos macios e a superfície um pouco amassada.
static func dobrado(tamanho: Vector3, cor: Color) -> MeshInstance3D:
	const VOLTAS := 28
	const ALTURAS := 18
	var amassado := FastNoiseLite.new()
	amassado.seed = 7
	amassado.frequency = 0.9 / maxf(tamanho.y, 0.06)
	var pele := SurfaceTool.new()
	pele.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ALTURAS + 1:
		var alto := PI * (float(j) / ALTURAS - 0.5)
		for i in VOLTAS + 1:
			var volta := TAU * i / VOLTAS
			# Entre a caixa e a bola: o expoente pequeno deixa as faces planas e só os cantos redondos.
			var direcao := Vector3(_quadrado(cos(alto), 0.6) * _quadrado(cos(volta), 0.35), _quadrado(sin(alto), 0.4), _quadrado(cos(alto), 0.6) * _quadrado(sin(volta), 0.35))
			var ponto := direcao * tamanho / 2.0
			ponto += direcao * amassado.get_noise_3dv(Vector3(cos(volta), alto, sin(volta)) * tamanho.y) * minf(tamanho.y, 0.1) * 0.22
			pele.set_uv(Vector2(float(i) / VOLTAS * (tamanho.x + tamanho.z) * 5.0, float(j) / ALTURAS * (tamanho.y + tamanho.z) * 4.0))
			pele.add_vertex(ponto)
	for j in ALTURAS:
		for i in VOLTAS:
			var a := j * (VOLTAS + 1) + i
			var b := a + VOLTAS + 1
			for k: int in [a, a + 1, b, a + 1, b + 1, b]:
				pele.add_index(k)
	pele.generate_normals()
	pele.generate_tangents()
	return _com_linho(pele.commit(), cor)


## O lençol em volta de um corpo deitado de costas, com a cabeça em -x, e três tiras de linho que o prendem.
static func amortalhado(tamanho: Vector3, cor: Color) -> MeshInstance3D:
	const FATIAS := 72
	const VOLTAS := 40
	# Ao longo do corpo: lugar, altura de cima e meia largura, em partes do tamanho.
	var perfil: Array[Vector3] = [Vector3(0.0, 0.34, 0.1), Vector3(0.015, 0.52, 0.17), Vector3(0.07, 0.8, 0.24), Vector3(0.115, 0.76, 0.24), Vector3(0.155, 0.6, 0.24), Vector3(0.2, 0.8, 0.4),
		Vector3(0.27, 0.96, 0.46), Vector3(0.36, 1.0, 0.46), Vector3(0.47, 0.86, 0.43), Vector3(0.56, 0.74, 0.4), Vector3(0.7, 0.62, 0.34), Vector3(0.84, 0.52, 0.26), Vector3(0.91, 0.58, 0.23), Vector3(0.955, 0.86, 0.21), Vector3(0.985, 0.8, 0.17), Vector3(1.0, 0.4, 0.1)]
	var alturas := Curve.new()
	var larguras := Curve.new()
	for ponto in perfil:
		alturas.add_point(Vector2(ponto.x, ponto.y))
		larguras.add_point(Vector2(ponto.x, ponto.z))
	var tiras: Array[float] = [0.19, 0.5, 0.87]
	var rugas := FastNoiseLite.new()
	rugas.seed = 11
	rugas.frequency = 1.0
	var pele := SurfaceTool.new()
	pele.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in FATIAS + 1:
		var t := float(j) / FATIAS
		var ponta := 0.0 if j == 0 or j == FATIAS else 1.0
		var aperto := 0.0
		for tira in tiras:
			aperto = maxf(aperto, exp(-pow((t - tira) / 0.014, 2.0)))
		for i in VOLTAS + 1:
			var volta := TAU * i / VOLTAS
			var fora := sin(volta)
			var y := lerpf(0.12, alturas.sample(t), 0.5 + 0.5 * _quadrado(fora, 0.8)) if fora > 0.0 else lerpf(0.12, 0.5 * alturas.sample(t) + 0.06, 1.0 + _quadrado(fora, 0.4))
			var z := _quadrado(cos(volta), 0.75) * larguras.sample(t)
			# Pregas que correm ao comprido e se juntam nas tiras.
			var prega := 0.018 * rugas.get_noise_2d(t * 5.0, volta * 3.2) + 0.012 * rugas.get_noise_2d(t * 14.0 + volta * 4.0, volta * 7.0)
			var cresce := 1.0 + (prega * 2.2 - 0.07 * aperto) * maxf(0.3, fora + 0.4)
			pele.set_uv(Vector2(t * tamanho.x * 3.0, volta * 0.36))
			pele.add_vertex(Vector3((t - 0.5) * tamanho.x, (lerpf(0.3, y * cresce, ponta) - 0.5) * tamanho.y, z * cresce * ponta * tamanho.z))
	for j in FATIAS:
		for i in VOLTAS:
			var a := j * (VOLTAS + 1) + i
			var b := a + VOLTAS + 1
			for k: int in [a, a + 1, b, a + 1, b + 1, b]:
				pele.add_index(k)
	pele.generate_normals()
	pele.generate_tangents()
	return _com_linho(pele.commit(), cor)


## As coisas de uma pessoa embrulhadas num pano: o zero fica embaixo, e as quatro pontas saem do nó, em cima.
static func trouxa(largura: float, cor: Color) -> MeshInstance3D:
	const VOLTAS := 64
	const ALTURAS := 30
	# Do fundo ao nó: altura e raio, em partes da largura; acima do nó, as pontas se abrem.
	var perfil: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.005, 0.3), Vector2(0.06, 0.43), Vector2(0.2, 0.5), Vector2(0.36, 0.45), Vector2(0.5, 0.29), Vector2(0.58, 0.12), Vector2(0.615, 0.055), Vector2(0.65, 0.06), Vector2(0.7, 0.13), Vector2(0.72, 0.2)]
	var pele := SurfaceTool.new()
	pele.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ALTURAS + 1:
		var passo := float(j) / ALTURAS * (perfil.size() - 1)
		var qual := mini(int(passo), perfil.size() - 2)
		var ponto := perfil[qual].cubic_interpolate(perfil[qual + 1], perfil[maxi(qual - 1, 0)], perfil[mini(qual + 2, perfil.size() - 1)], passo - qual)
		var pregas := smoothstep(0.2, 0.55, ponto.x)
		var pontas := smoothstep(0.625, 0.72, ponto.x)
		for i in VOLTAS + 1:
			var volta := TAU * i / VOLTAS
			var raio := ponto.y * (1.0 + 0.13 * pregas * sin(volta * 11.0 + 0.7 * sin(volta * 3.0)) + 0.05 * sin(volta * 2.0 + 0.8) + 0.04 * sin(volta * 3.0 + ponto.x * 9.0))
			raio *= lerpf(1.0, 0.45 + 0.85 * pow(absf(cos(volta * 2.0)), 1.5), pontas)
			var alto := ponto.x - 0.09 * pontas * pow(absf(cos(volta * 2.0)), 2.0)
			pele.set_uv(Vector2(float(i) / VOLTAS * largura * 9.0, passo * largura * 0.45))
			pele.add_vertex(Vector3(cos(volta) * raio, alto, sin(volta) * raio * 0.86) * largura)
	for j in ALTURAS:
		for i in VOLTAS:
			var a := j * (VOLTAS + 1) + i
			var b := a + VOLTAS + 1
			for k: int in [a, a + 1, b, a + 1, b + 1, b]:
				pele.add_index(k)
	pele.generate_normals()
	pele.generate_tangents()
	return _com_linho(pele.commit(), cor)


static func _quadrado(valor: float, expoente: float) -> float:
	return signf(valor) * pow(absf(valor), expoente)


static func _com_linho(forma: Mesh, cor: Color) -> MeshInstance3D:
	var linho := Mercado.material("linho_cru").duplicate() as StandardMaterial3D
	linho.albedo_color = Color(minf(cor.r * 1.15, 1.0), minf(cor.g * 1.15, 1.0), minf(cor.b * 1.15, 1.0))
	var pano := MeshInstance3D.new()
	pano.mesh = forma
	pano.material_override = linho
	return pano
