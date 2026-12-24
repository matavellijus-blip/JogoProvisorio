@tool
class_name Varal
extends Node3D
## Corda com roupa estendida por cima da rua. A posição do nó é a ponta esquerda da corda.

const PANO := preload("res://arte/materiais/mercado/varal.tres")
const CORDA := preload("res://arte/materiais/soldado/corda.tres")
const CORES: Array[Color] = [
	Color(0.62, 0.57, 0.48), Color(0.56, 0.49, 0.38), Color(0.4, 0.14, 0.1), Color(0.5, 0.35, 0.15), Color(0.23, 0.29, 0.37),
	Color(0.36, 0.25, 0.16), Color(0.66, 0.63, 0.56)]
const TRECHOS := 14

@export var largura := 7.0:
	set(valor):
		largura = valor
		if is_node_ready():
			_montar()
## Muda a sequência de panos.
@export var sorteio := 1:
	set(valor):
		sorteio = valor
		if is_node_ready():
			_montar()


func _ready() -> void:
	_montar()


func _montar() -> void:
	for filho in get_children():
		filho.queue_free()
	for i in TRECHOS:
		_corda(_ponto(float(i) / TRECHOS), _ponto(float(i + 1) / TRECHOS))
	var sorte := RandomNumberGenerator.new()
	sorte.seed = sorteio
	var quadro := PlaneMesh.new()
	quadro.orientation = PlaneMesh.FACE_Z
	quadro.size = Vector2.ONE
	quadro.subdivide_width = 14
	quadro.subdivide_depth = 12
	quadro.material = PANO
	var x := 0.4
	while x < largura - 1.0:
		var tunica := sorte.randf() < 0.4
		var tamanho := Vector2(sorte.randf_range(1.0, 1.25), sorte.randf_range(0.95, 1.15)) if tunica else Vector2(sorte.randf_range(0.5, 1.2), sorte.randf_range(0.6, 1.3))
		if x + tamanho.x > largura - 0.2:
			break
		var pano := MeshInstance3D.new()
		pano.mesh = quadro
		pano.position = _ponto((x + tamanho.x / 2.0) / largura) + Vector3(0, 0.012, 0)
		pano.rotation.z = atan(_inclinacao((x + tamanho.x / 2.0) / largura))
		pano.set_instance_shader_parameter("tinta", CORES[sorte.randi() % CORES.size()])
		pano.set_instance_shader_parameter("feitio", Vector4(tamanho.x, tamanho.y, 1.0 if tunica else 0.0, sorte.randf()))
		pano.custom_aabb = AABB(Vector3(-0.8, -1.5, -0.4), Vector3(1.6, 1.6, 0.9))
		add_child(pano)
		x += tamanho.x + sorte.randf_range(0.08, 0.6)


## A corda cede no meio com o peso.
func _ponto(t: float) -> Vector3:
	return Vector3(t * largura, -0.05 * largura * 4.0 * t * (1.0 - t), 0)


func _inclinacao(t: float) -> float:
	return -0.05 * 4.0 * (1.0 - 2.0 * t)


func _corda(de: Vector3, ate: Vector3) -> void:
	var fio := MeshInstance3D.new()
	var malha := CylinderMesh.new()
	malha.top_radius = 0.009
	malha.bottom_radius = 0.009
	malha.height = de.distance_to(ate) + 0.004
	malha.radial_segments = 6
	malha.rings = 1
	malha.material = CORDA
	fio.mesh = malha
	fio.position = (de + ate) / 2.0
	fio.quaternion = Quaternion(Vector3.UP, (ate - de).normalized())
	add_child(fio)
