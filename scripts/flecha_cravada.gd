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
const SANGUE := Color(0.42, 0.03, 0.04)


var _voo: Tween


## O ponto do corpo em que a flecha deste número entra, no espaço do jogo.
static func ferida(quem: Combatente, numero: int) -> Vector3:
	var onde: Array = FERIDAS[numero % FERIDAS.size()]
	return quem.membro(onde[0]).global_transform * ((onde[1] as Vector3) * quem.altura)


func _init() -> void:
	var haste := MeshInstance3D.new()
	var vara := CylinderMesh.new()
	vara.top_radius = 0.009
	vara.bottom_radius = 0.009
	vara.height = 0.74
	vara.radial_segments = 6
	vara.material = _tinta(Color(0.6, 0.47, 0.3))
	haste.mesh = vara
	haste.rotation.x = PI / 2
	add_child(haste)
	for giro: float in [0.0, PI / 2]:
		var pena := MeshInstance3D.new()
		var folha := BoxMesh.new()
		folha.size = Vector3(0.07, 0.004, 0.15)
		folha.material = _tinta(Color(0.86, 0.82, 0.74))
		pena.mesh = folha
		pena.position.z = 0.29
		pena.rotation.z = giro
		add_child(pena)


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
	var mancha := MeshInstance3D.new()
	var disco := SphereMesh.new()
	disco.radius = 0.034
	disco.height = 0.03
	disco.radial_segments = 8
	disco.rings = 4
	disco.material = _tinta(SANGUE)
	mancha.mesh = disco
	add_child(mancha)
	mancha.global_position = ponto
	mancha.global_rotation = Vector3(PI / 2, 0, 0)
	mancha.create_tween().tween_property(mancha, "scale", Vector3(1.3, 1.0, 2.6 if fora < 0.3 else 1.5), 5.0)


func _tinta(cor: Color) -> StandardMaterial3D:
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = cor
	tinta.roughness = 0.9
	return tinta
