@tool
class_name Terco
extends Node3D
## Terço pendurado na parede. O nó é o prego: tudo balança em volta dele.

const CONTAS := 30

@export var cor := Color(0.32, 0.18, 0.1)

var _tempo := 99.0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	var conta := SphereMesh.new()
	conta.radius = 0.011
	conta.height = 0.022
	conta.material = material
	for i in CONTAS:
		var angulo := TAU * i / CONTAS
		_peca(conta, Vector3(0, -0.17 + cos(angulo) * 0.17, sin(angulo) * 0.075))
	for i in 4:
		_peca(conta, Vector3(0, -0.365 - i * 0.026, 0))
	var haste := BoxMesh.new()
	haste.size = Vector3(0.01, 0.1, 0.014)
	haste.material = material
	_peca(haste, Vector3(0, -0.51, 0))
	var travessa := BoxMesh.new()
	travessa.size = Vector3(0.01, 0.014, 0.06)
	travessa.material = material
	_peca(travessa, Vector3(0, -0.49, 0))


func balancar() -> void:
	_tempo = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _tempo > 12.0:
		return
	_tempo += delta
	rotation.x = sin(_tempo * 5.6) * 0.42 * exp(-_tempo * 0.45)


func _peca(malha: Mesh, posicao: Vector3) -> void:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = posicao
	add_child(no)
