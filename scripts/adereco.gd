class_name Adereco
extends RefCounted
## Objetos de mão: jarro, saco, pão, bastão, tábua de cera, lança, bebê, dados.
## Cada função devolve um nó novo. Os modelos saem de ferramentas/construir_mercado.py e construir_casa_romana.py.

const MADEIRA := Color(0.42, 0.31, 0.2)
const MODELOS := "res://arte/modelos/cenario/mercado/%s.gltf"
const MODELOS_DE_ROMA := "res://arte/modelos/cenario/roma/%s.gltf"
const MODELOS_DA_CASA := "res://arte/modelos/cenario/casa_romana/%s.gltf"


## O zero fica no fundo do jarro.
static func jarro() -> Node3D:
	var no := _modelo("jarro")
	var agua := no.find_child("Agua") as MeshInstance3D
	agua.visible = false
	return no


static func encher(vaso: Node3D, cheio := true) -> void:
	(vaso.find_child("Agua", true, false) as Node3D).visible = cheio


## Saco de trigo deitado. O zero é o meio de baixo.
static func saco() -> Node3D:
	return _modelo("saco")


## Pão redondo, com os cortes em cruz dos pães romanos.
static func pao() -> Node3D:
	return _modelo("pao")


## O zero é o ponto onde a mão segura.
static func bastao() -> Node3D:
	return _modelo("bastao")


## Prato fundo de barro. O zero é o fundo dele.
static func prato() -> Node3D:
	return _modelo("prato_de_barro", MODELOS_DE_ROMA)


## O que vai no prato numa casa pobre: meio pão e um pedaço de queijo. O zero é o meio do prato.
static func ceia() -> Node3D:
	var no := Node3D.new()
	var metade := meio_pao(-1.0)
	metade.scale = Vector3.ONE * 0.72
	metade.position = Vector3(-0.012, 0.018, -0.01)
	metade.rotation = Vector3(0, 0.6, 0.06)
	no.add_child(metade)
	var queijo := MeshInstance3D.new()
	var fatia := PrismMesh.new()
	fatia.size = Vector3(0.075, 0.05, 0.03)
	var massa := StandardMaterial3D.new()
	massa.albedo_color = Color(0.86, 0.78, 0.6)
	massa.roughness = 0.6
	massa.subsurf_scatter_enabled = true
	massa.subsurf_scatter_strength = 0.2
	fatia.material = massa
	queijo.mesh = fatia
	queijo.position = Vector3(0.05, 0.032, 0.042)
	queijo.rotation = Vector3(PI / 2, 0, 0.5)
	no.add_child(queijo)
	return no


## Metade de um pão partido. O miolo fica do lado de "lado" (-1 ou 1).
static func meio_pao(lado: float) -> Node3D:
	var no := Node3D.new()
	var metade := _modelo("meio_pao")
	metade.rotation.y = 0.0 if lado < 0.0 else PI
	no.add_child(metade)
	return no


## Bebê enrolado em faixas, para os braços da mãe.
static func bebe() -> Node3D:
	var no := Node3D.new()
	var modelo := _modelo("bebe", MODELOS_DA_CASA)
	modelo.rotation.y = PI
	no.add_child(modelo)
	return no


## Lança de serviço. O zero é o ponto onde a mão segura.
static func lanca() -> Node3D:
	return _modelo("lanca", MODELOS_DA_CASA)


## Um pouco maior do que um dado de verdade, para se ver de longe.
static func dado() -> Node3D:
	var no := Node3D.new()
	var modelo := _modelo("dado", MODELOS_DA_CASA)
	modelo.scale = Vector3.ONE * 1.7
	no.add_child(modelo)
	return no


static func bengala() -> Node3D:
	return _modelo("bengala")


## Copo de água. O zero fica no fundo.
static func copo() -> Node3D:
	var no := Node3D.new()
	_tubo(no, 0.028, 0.045, 0.1, 0.05, Color(0.72, 0.55, 0.28))
	return no


## Tábua coberta de cera, onde o vigia marca quem queimou.
static func tabua_de_cera() -> Node3D:
	return _modelo("tabua_de_cera")


## A compra do verdureiro: um repolho e dois maços de alho-poró. O zero fica entre as mãos.
static func verdura() -> Node3D:
	var no := Node3D.new()
	for i in 2:
		var maco := _modelo("alho_poro")
		maco.position = Vector3(-0.06 + 0.13 * i, -0.03, 0.02)
		maco.rotation = Vector3(0, 1.45 + 0.25 * i, 0)
		no.add_child(maco)
	var repolho := _modelo("repolho")
	repolho.position = Vector3(0.0, 0.03, 0.03)
	repolho.scale = Vector3.ONE * 0.85
	no.add_child(repolho)
	return no


static func _modelo(nome: String, pasta := MODELOS) -> Node3D:
	var no: Node3D = (load(pasta % nome) as PackedScene).instantiate()
	Mercado.gastar(no)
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
