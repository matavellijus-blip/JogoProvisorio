class_name FlechaCravada
extends Node3D
## Uma flecha de arco: no ar e, depois, presa ao corpo em que entrou. A ponta fica para -Z.

## Onde cada flecha entra: a parte do corpo e o ponto, em alturas dele. Alterna o lado de onde vem.
const FERIDAS: Array[Array] = [
	["", Vector3(0.075, 0.2, -0.05)], ["coxa_d", Vector3(0.03, -0.13, -0.03)], ["", Vector3(0.06, 0.08, -0.06)], ["braco_e", Vector3(-0.02, -0.08, -0.03)],
	["coxa_e", Vector3(-0.03, -0.09, -0.03)], ["", Vector3(-0.07, 0.27, -0.05)], ["braco_d", Vector3(0.02, -0.1, -0.03)], ["", Vector3(-0.05, 0.12, -0.06)],
	["", Vector3(0.05, 0.29, -0.05)], ["coxa_d", Vector3(0.0, -0.2, -0.04)], ["", Vector3(0.09, 0.02, -0.04)], ["coxa_e", Vector3(0.01, -0.17, -0.04)],
	["", Vector3(-0.09, 0.18, -0.04)], ["", Vector3(0.02, 0.16, -0.07)], ["", Vector3(-0.03, 0.22, -0.07)], ["braco_e", Vector3(0.01, -0.02, -0.04)],
	["", Vector3(-0.08, 0.05, -0.05)], ["coxa_d", Vector3(-0.02, -0.06, -0.04)], ["", Vector3(0.08, 0.13, -0.05)], ["braco_d", Vector3(-0.01, -0.04, -0.04)],
	["", Vector3(0.0, 0.05, -0.07)], ["coxa_e", Vector3(0.03, -0.04, -0.04)]]


## Onde a haste acaba, no modelo.
const PONTA := -0.665

static var _de_guerra: ArrayMesh

var _voo: Tween


## O ponto do corpo em que a flecha deste número entra, no espaço do jogo.
static func ferida(quem: Combatente, numero: int) -> Vector3:
	var onde: Array = FERIDAS[numero % FERIDAS.size()]
	return quem.membro(onde[0]).global_transform * ((onde[1] as Vector3) * quem.altura)


func _init() -> void:
	var flecha := haste()
	flecha.position.z = 0.35
	add_child(flecha)


## A flecha modelada. A de treino tem uma bola de pano amarrada na ponta; a de guerra, um ferro.
static func haste(de_treino := false) -> Node3D:
	var flecha := (load("res://arte/modelos/armas/flecha.gltf") as PackedScene).instantiate() as Node3D
	CorpoModelado.vestir(flecha)
	if de_treino:
		return flecha
	for no: MeshInstance3D in flecha.find_children("*", "MeshInstance3D", true, false):
		if _de_guerra == null:
			_de_guerra = no.mesh.duplicate() as ArrayMesh
			for i in range(_de_guerra.get_surface_count() - 1, -1, -1):
				if _de_guerra.surface_get_material(i).resource_name in ["pano", "corda"]:
					_de_guerra.surface_remove(i)
		no.mesh = _de_guerra
	var ferro := CylinderMesh.new()
	ferro.top_radius = 0.0
	ferro.bottom_radius = 0.011
	ferro.height = 0.075
	ferro.radial_segments = 4
	ferro.rings = 1
	ferro.material = Mercado.material("ferro")
	var ponta := MeshInstance3D.new()
	ponta.mesh = ferro
	ponta.rotation.x = -PI / 2.0
	ponta.position.z = PONTA
	flecha.add_child(ponta)
	return flecha


func voar(ate: Vector3, duracao: float) -> void:
	_voo = create_tween()
	_voo.tween_property(self, "global_position", ate, duracao)


## Vinda do ponto "de", entra no corpo e passa a andar com ele. "fora" é quanto sobra a partir do meio da haste:
## quanto menor, mais fundo ela entrou.
func cravar(quem: Combatente, numero: int, de: Vector3, fora: float) -> void:
	if _voo != null:
		_voo.kill()
	var ponto := ferida(quem, numero)
	look_at_from_position(ponto + (de - ponto).normalized() * fora, ponto)
	reparent(quem.membro(FERIDAS[numero % FERIDAS.size()][0]))
	if Ajustes.sem_sangue:
		return
	var membro := quem.membro(FERIDAS[numero % FERIDAS.size()][0])
	var mancha := ManchaDeSangue.nova(0.034, Vector3.FORWARD)
	var giro := mancha.quaternion
	add_child(mancha)
	mancha.global_position = ponto
	mancha.global_basis = membro.global_basis.orthonormalized() * Basis(giro)
	mancha.espalhar(Vector2(1.6, 2.6) if fora < 0.3 else Vector2(1.4, 1.7), 5.0)
