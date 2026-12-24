@tool
class_name ConstrutorBlocos
extends Node3D
## Peças de blocos cinzas para montar prédios por código: caixas, paredes com vãos, pisos com
## buracos, lajes de qualquer formato e escadas. Junta tudo de cada cor em uma malha só.

const CAMADA_GERAL := 1
## O que fica nesta camada some no mapa visto do alto.
const CAMADA_TELHADO := 2

const DEGRAU := 0.2

## Desligado, fica só a colisão: outra cena traz o cenário modelado.
@export var aparece := true

var _corpo: StaticBody3D
var _malhas: Dictionary[String, SurfaceTool] = {}
var _cores: Dictionary[String, Color] = {}


func comecar() -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_malhas.clear()
	_cores.clear()
	_corpo = StaticBody3D.new()
	add_child(_corpo)


func terminar() -> void:
	for chave in _malhas:
		var material := StandardMaterial3D.new()
		var cor := _cores[chave]
		material.albedo_color = cor
		material.roughness = 0.95
		var no := MeshInstance3D.new()
		if cor.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.mesh = _malhas[chave].commit()
		no.material_override = material
		no.layers = int(chave.get_slice("|", 1))
		add_child(no)
	_malhas.clear()


func malha(forma: Mesh, onde: Transform3D, cor: Color, camada := CAMADA_GERAL) -> void:
	if not aparece:
		return
	# Lajes não têm as mesmas informações das formas prontas do Godot, então vão em outra malha.
	var chave := "%s|%d|%s" % [cor.to_html(), camada, "laje" if forma is ArrayMesh else "forma"]
	if not _malhas.has(chave):
		var ferramenta := SurfaceTool.new()
		ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
		_malhas[chave] = ferramenta
		_cores[chave] = cor
	_malhas[chave].append_from(forma, 0, onde)


func colisao(forma: Shape3D, onde: Transform3D) -> void:
	var no := CollisionShape3D.new()
	no.shape = forma
	no.transform = onde
	_corpo.add_child(no)


## Caixa por centro e tamanho, com giro opcional.
func caixa(centro: Vector3, tamanho: Vector3, cor: Color, solida := true, camada := CAMADA_GERAL, giro := Basis.IDENTITY) -> void:
	var onde := Transform3D(giro, centro)
	var forma := BoxMesh.new()
	forma.size = tamanho
	malha(forma, onde, cor, camada)
	if solida:
		var bloco := BoxShape3D.new()
		bloco.size = tamanho
		colisao(bloco, onde)


## Caixa pelos cantos do retângulo no chão (x, z) e pelas alturas de baixo e de cima.
func bloco(area: Rect2, baixo: float, cima: float, cor: Color, solido := true, camada := CAMADA_GERAL) -> void:
	var meio := area.get_center()
	caixa(Vector3(meio.x, (baixo + cima) / 2.0, meio.y), Vector3(area.size.x, cima - baixo, area.size.y), cor, solido, camada)


func cilindro(base: Vector3, raio: float, altura: float, cor: Color, raio_topo := -1.0, lados := 16, solido := true, camada := CAMADA_GERAL) -> void:
	var forma := CylinderMesh.new()
	forma.bottom_radius = raio
	forma.top_radius = raio if raio_topo < 0.0 else raio_topo
	forma.height = altura
	forma.radial_segments = lados
	forma.rings = 1
	var onde := Transform3D(Basis.IDENTITY, base + Vector3.UP * altura / 2.0)
	malha(forma, onde, cor, camada)
	if solido:
		var tubo := CylinderShape3D.new()
		tubo.radius = raio
		tubo.height = altura
		colisao(tubo, onde)


## Parede reta de a até b (x, z). Cada vão é [centro ao longo da parede, largura, y de baixo, y de cima, vidro].
func parede(a: Vector2, b: Vector2, baixo: float, cima: float, cor: Color, vaos: Array = [], espessura := 1.0, sobra := 0.5, camada := CAMADA_GERAL) -> void:
	var sentido := (b - a).normalized()
	var comprimento := a.distance_to(b)
	var giro := Basis(Vector3.UP, -atan2(sentido.y, sentido.x))
	var trecho := func(inicio: float, fim: float, y0: float, y1: float, tinta: Color, grossura: float) -> void:
		if fim - inicio < 0.01 or y1 - y0 < 0.01:
			return
		var meio := a + sentido * (inicio + fim) / 2.0
		caixa(Vector3(meio.x, (y0 + y1) / 2.0, meio.y), Vector3(fim - inicio, y1 - y0, grossura), tinta, true, camada, giro)
	var ordenados := vaos.duplicate()
	ordenados.sort_custom(func(um: Array, outro: Array) -> bool: return um[0] < outro[0])
	var cursor := -sobra
	for vao: Array in ordenados:
		var inicio: float = vao[0] - vao[1] / 2.0
		var fim: float = vao[0] + vao[1] / 2.0
		trecho.call(cursor, inicio, baixo, cima, cor, espessura)
		trecho.call(inicio, fim, baixo, minf(vao[2] - 0.01, cima), cor, espessura)
		trecho.call(inicio, fim, vao[3], cima, cor, espessura)
		if vao.size() > 4 and vao[4]:
			trecho.call(inicio, fim, vao[2], vao[3], Catedral.VIDRO, 0.12)
		cursor = fim
	trecho.call(cursor, comprimento + sobra, baixo, cima, cor, espessura)


## Piso retangular com buracos também retangulares. "cima" é a altura onde se pisa.
func piso(area: Rect2, cima: float, espessura: float, cor: Color, buracos: Array[Rect2] = [], camada := CAMADA_GERAL) -> void:
	var cortes: Array[float] = [area.position.y, area.end.y]
	for buraco in buracos:
		for z: float in [buraco.position.y, buraco.end.y]:
			if z > area.position.y and z < area.end.y and not cortes.has(z):
				cortes.append(z)
	cortes.sort()
	for i in cortes.size() - 1:
		var meio := (cortes[i] + cortes[i + 1]) / 2.0
		var na_faixa := buracos.filter(func(b: Rect2) -> bool: return b.position.y < meio and b.end.y > meio)
		na_faixa.sort_custom(func(um: Rect2, outro: Rect2) -> bool: return um.position.x < outro.position.x)
		var x := area.position.x
		for buraco: Rect2 in na_faixa:
			if buraco.position.x > x:
				bloco(Rect2(x, cortes[i], buraco.position.x - x, cortes[i + 1] - cortes[i]), cima - espessura, cima, cor, true, camada)
			x = maxf(x, buraco.end.x)
		if area.end.x > x:
			bloco(Rect2(x, cortes[i], area.end.x - x, cortes[i + 1] - cortes[i]), cima - espessura, cima, cor, true, camada)


## Laje com o contorno que se quiser, desde que convexo.
func laje(contorno: PackedVector2Array, baixo: float, cima: float, cor: Color, camada := CAMADA_GERAL) -> void:
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pontos := PackedVector3Array()
	var centro := Vector2.ZERO
	for ponto in contorno:
		centro += ponto / contorno.size()
		pontos.append(Vector3(ponto.x, baixo, ponto.y))
		pontos.append(Vector3(ponto.x, cima, ponto.y))
	for i in contorno.size():
		var p := contorno[i]
		var q := contorno[(i + 1) % contorno.size()]
		var fora := (p + q) / 2.0 - centro
		_face(ferramenta, [Vector3(p.x, cima, p.y), Vector3(q.x, cima, q.y), Vector3(centro.x, cima, centro.y)], Vector3.UP)
		_face(ferramenta, [Vector3(p.x, baixo, p.y), Vector3(q.x, baixo, q.y), Vector3(centro.x, baixo, centro.y)], Vector3.DOWN)
		var normal := Vector3(q.y - p.y, 0, p.x - q.x).normalized()
		if normal.dot(Vector3(fora.x, 0, fora.y)) < 0.0:
			normal = -normal
		_face(ferramenta, [Vector3(p.x, baixo, p.y), Vector3(q.x, baixo, q.y), Vector3(q.x, cima, q.y)], normal)
		_face(ferramenta, [Vector3(p.x, baixo, p.y), Vector3(q.x, cima, q.y), Vector3(p.x, cima, p.y)], normal)
	ferramenta.index()
	malha(ferramenta.commit(), Transform3D.IDENTITY, cor, camada)
	var forma := ConvexPolygonShape3D.new()
	forma.points = pontos
	colisao(forma, Transform3D.IDENTITY)


## Escada reta. Por baixo dos degraus há uma rampa lisa, para o personagem não tropeçar.
func escada(de: Vector3, ate: Vector3, largura: float, cor: Color, corrimao := false) -> void:
	var plano := Vector3(ate.x - de.x, 0, ate.z - de.z)
	var giro := Basis(Vector3.UP, -atan2(plano.z, plano.x))
	var subida := ate.y - de.y
	var quantos := maxi(roundi(absf(subida) / DEGRAU), 1)
	var passo := plano.length() / quantos
	for i in quantos:
		var centro := de + plano * (i + 0.5) / quantos
		centro.y = de.y + subida * (i + 0.5) / quantos - 0.25
		caixa(centro, Vector3(passo + 0.02, 0.5, largura), cor, false, CAMADA_GERAL, giro)
	var inclinado := giro * Basis(Vector3.BACK, atan2(subida, plano.length()))
	var tamanho := Vector3(de.distance_to(ate) + 0.1, 0.4, largura)
	var rampa := BoxShape3D.new()
	rampa.size = tamanho
	colisao(rampa, Transform3D(inclinado, (de + ate) / 2.0 - inclinado.y * 0.2))
	if corrimao:
		var lado := (de + ate) / 2.0 + giro.z * (largura / 2.0 + 0.05) + Vector3.UP * 0.5
		caixa(lado, Vector3(de.distance_to(ate) - 0.7, 1.0, 0.1), cor, true, CAMADA_GERAL, inclinado)


## Escada que sobe em volta de um poço quadrado. Os patamares seguem a ordem SO, NO, NE, SE.
func escada_quadrada(centro: Vector2, lado: float, largura: float, base: float, subida: float, lances: int, cor: Color, corrimao: bool) -> void:
	var recuo := (lado - largura) / 2.0
	var cantos: Array[Vector2] = [Vector2(-recuo, recuo), Vector2(-recuo, -recuo), Vector2(recuo, -recuo), Vector2(recuo, recuo)]
	for k in lances + 1:
		var canto := centro + cantos[k % 4]
		var altura := base + subida * k
		if k > 0:
			caixa(Vector3(canto.x, altura - 0.2, canto.y), Vector3(largura, 0.4, largura), cor)
		if k < lances:
			var outro := centro + cantos[(k + 1) % 4]
			var sentido := (outro - canto).normalized() * largura / 2.0
			escada(
				Vector3(canto.x + sentido.x, altura, canto.y + sentido.y),
				Vector3(outro.x - sentido.x, altura + subida, outro.y - sentido.y),
				largura, cor, corrimao)


func arvore(ponto: Vector2, chao: float, raio: float, solida := true) -> void:
	cilindro(Vector3(ponto.x, chao, ponto.y), 0.25, 3, Catedral.MADEIRA, -1.0, 16, solida)
	var copa := SphereMesh.new()
	copa.radius = raio
	copa.height = raio * 2.0
	copa.radial_segments = 12
	copa.rings = 6
	malha(copa, Transform3D(Basis.IDENTITY, Vector3(ponto.x, chao + 2.4 + raio, ponto.y)), Catedral.FOLHA)


func circulo(centro: Vector2, raio: float, de: float, ate: float, partes: int) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in partes + 1:
		pontos.append(centro + Vector2.from_angle(deg_to_rad(lerpf(de, ate, float(i) / partes))) * raio)
	return pontos


func _face(ferramenta: SurfaceTool, cantos: Array[Vector3], normal: Vector3) -> void:
	# O Godot desenha a frente dos triângulos no sentido horário.
	if (cantos[1] - cantos[0]).cross(cantos[2] - cantos[0]).dot(normal) > 0.0:
		cantos.reverse()
	for canto in cantos:
		ferramenta.set_normal(normal)
		ferramenta.add_vertex(canto)
