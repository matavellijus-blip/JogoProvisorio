class_name Adereco
extends RefCounted
## Objetos de mão em blocos: jarro, saco, pão, bastão, tábua de cera. Cada função devolve um nó novo.

const BARRO := Color(0.68, 0.38, 0.24)
const JUTA := Color(0.72, 0.63, 0.45)
const CROSTA := Color(0.62, 0.4, 0.2)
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


static func bengala() -> Node3D:
	var no := Node3D.new()
	_bloco(no, Vector3(0.03, 0.95, 0.03), Vector3(0, -0.35, 0), MADEIRA)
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
