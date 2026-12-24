class_name Adereco
extends RefCounted
## Objetos de mão em blocos: jarro, saco, pão, bastão, tábua de cera, lança. Cada função devolve um nó novo.

const BARRO := Color(0.68, 0.38, 0.24)
const JUTA := Color(0.72, 0.63, 0.45)
const CROSTA := Color(0.62, 0.4, 0.2)
const MIOLO := Color(0.93, 0.86, 0.7)
const MADEIRA := Color(0.42, 0.31, 0.2)
const CERA := Color(0.2, 0.16, 0.13)
const AGUA := Color(0.35, 0.5, 0.58)


## O zero fica no fundo do jarro.
static func jarro() -> Node3D:
	var no := Node3D.new()
	_tubo(no, 0.07, 0.13, 0.16, 0.08, BARRO)
	_tubo(no, 0.13, 0.06, 0.1, 0.21, BARRO)
	_tubo(no, 0.055, 0.075, 0.07, 0.295, BARRO.lightened(0.08))
	for lado: float in [-1.0, 1.0]:
		_bloco(no, Vector3(0.02, 0.13, 0.03), Vector3(0.1 * lado, 0.25, 0), BARRO.darkened(0.12))
	var agua := _tubo(no, 0.06, 0.06, 0.01, 0.325, AGUA)
	agua.name = "Agua"
	agua.visible = false
	return no


static func encher(vaso: Node3D, cheio := true) -> void:
	(vaso.get_node("Agua") as Node3D).visible = cheio


## Saco de trigo deitado. O zero é o meio de baixo.
static func saco() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.3, 0.2, 0.52), Vector3(0, 0.11, 0), JUTA)
	_bloco(no, Vector3(0.24, 0.26, 0.4), Vector3(0, 0.12, 0), JUTA.lightened(0.05))
	_bloco(no, Vector3(0.1, 0.1, 0.1), Vector3(0, 0.12, 0.3), JUTA.darkened(0.15))
	return no


## Pão redondo, com os cortes em cruz dos pães romanos.
static func pao() -> Node3D:
	var no := Node3D.new()
	_tubo(no, 0.115, 0.1, 0.05, 0.03, CROSTA)
	_tubo(no, 0.1, 0.05, 0.03, 0.07, CROSTA.lightened(0.12))
	for i in 4:
		var corte := _bloco(no, Vector3(0.2, 0.012, 0.012), Vector3(0, 0.08, 0), CROSTA.darkened(0.35))
		corte.rotation.y = i * PI / 4.0
	return no


## O zero é o ponto onde a mão segura.
static func bastao() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.035, 1.55, 0.035), Vector3(0, -0.05, 0), MADEIRA)
	_bloco(no, Vector3(0.06, 0.06, 0.06), Vector3(0, 0.74, 0), Color(0.72, 0.55, 0.28))
	return no


## Metade de um pão partido. O miolo fica do lado de "lado" (-1 ou 1).
static func meio_pao(lado: float) -> Node3D:
	var no := Node3D.new()
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alturas := [[0.115, 0.005], [0.112, 0.055], [0.05, 0.085]]
	for i in 8:
		var um := Vector2.from_angle(-PI / 2 + PI * i / 8.0)
		var outro := Vector2.from_angle(-PI / 2 + PI * (i + 1) / 8.0)
		for k in 2:
			var p := [_na_borda(um, alturas[k]), _na_borda(outro, alturas[k]), _na_borda(outro, alturas[k + 1]), _na_borda(um, alturas[k + 1])]
			for v: Vector3 in [p[0], p[2], p[1], p[0], p[3], p[2]]:
				ferramenta.add_vertex(v)
		var topo := Vector3(0, 0.085, 0)
		for v: Vector3 in [topo, _na_borda(outro, alturas[2]), _na_borda(um, alturas[2])]:
			ferramenta.add_vertex(v)
	ferramenta.generate_normals()
	var casca := MeshInstance3D.new()
	casca.mesh = ferramenta.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = CROSTA.lightened(0.06)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	casca.material_override = material
	casca.rotation.y = 0.0 if lado < 0.0 else PI
	no.add_child(casca)
	_bloco(no, Vector3(0.008, 0.06, 0.2), Vector3(0, 0.038, 0), MIOLO)
	return no


static func _na_borda(rumo: Vector2, medida: Array) -> Vector3:
	return Vector3(rumo.x * medida[0], medida[1], rumo.y * medida[0])


## Bebê enrolado em faixas, para os braços da mãe.
static func bebe() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.36, 0.13, 0.14), Vector3(0.03, 0, 0), Color(0.88, 0.84, 0.76))
	for i in 4:
		_bloco(no, Vector3(0.012, 0.134, 0.144), Vector3(-0.09 + 0.08 * i, 0, 0), Color(0.74, 0.68, 0.58))
	_bloco(no, Vector3(0.11, 0.11, 0.11), Vector3(-0.2, 0.015, 0), Color(0.76, 0.6, 0.5))
	return no


## Lança de serviço. O zero é o ponto onde a mão segura.
static func lanca() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.03, 2.1, 0.03), Vector3(0, 0.1, 0), MADEIRA)
	_bloco(no, Vector3(0.055, 0.2, 0.02), Vector3(0, 1.22, 0), Color(0.75, 0.78, 0.84))
	return no


static func dado() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.035, 0.035, 0.035), Vector3(0, 0.018, 0), Color(0.92, 0.9, 0.84))
	return no


static func bengala() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.03, 0.95, 0.03), Vector3(0, -0.35, 0), MADEIRA)
	return no


## Copo de água. O zero fica no fundo.
static func copo() -> Node3D:
	var no := Node3D.new()
	_tubo(no, 0.028, 0.045, 0.1, 0.05, Color(0.72, 0.55, 0.28))
	return no


## Tábua coberta de cera, onde o vigia marca quem queimou.
static func tabua_de_cera() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.2, 0.02, 0.26), Vector3.ZERO, MADEIRA)
	_bloco(no, Vector3(0.16, 0.022, 0.22), Vector3(0, 0.002, 0), CERA)
	return no


static func _bloco(pai: Node3D, tamanho: Vector3, onde: Vector3, cor: Color) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return _peca(pai, malha, onde, cor)


static func _tubo(pai: Node3D, raio_baixo: float, raio_cima: float, alto: float, y: float, cor: Color) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.bottom_radius = raio_baixo
	malha.top_radius = raio_cima
	malha.height = alto
	malha.radial_segments = 12
	malha.rings = 1
	return _peca(pai, malha, Vector3(0, y, 0), cor)


static func _peca(pai: Node3D, malha: PrimitiveMesh, onde: Vector3, cor: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	pai.add_child(no)
	return no
