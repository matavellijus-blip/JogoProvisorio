class_name PortaoDeFerro
extends Node3D
## Grade de ferro que desce de uma vez e não sobe mais. Fica dentro do arco, atravessada no caminho do santo.

@export var altura := 3.0
@export var largura := 2.9

var fechado := false

var _grade := Node3D.new()


func _ready() -> void:
	add_child(_grade)
	for i in 8:
		_barra(Vector3(0.07, altura, 0.07), Vector3(0, altura / 2.0, -largura / 2.0 + 0.2 + i * (largura - 0.4) / 7.0))
		_ponta(Vector3(0, 0.0, -largura / 2.0 + 0.2 + i * (largura - 0.4) / 7.0))
	for y: float in [0.35, 1.45, 2.6]:
		_barra(Vector3(0.1, 0.1, largura), Vector3(0, y, 0))
	_grade.position.y = altura + 0.2


func cair() -> void:
	fechado = true
	var descer := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	descer.tween_property(_grade, "position:y", 0.0, 0.42)
	await descer.finished


## O esforço de erguer só faz a grade tremer.
func forcar(quanto: float) -> void:
	_grade.position.y = 0.05 * quanto + 0.012 * quanto * sin(Time.get_ticks_msec() * 0.045)


func _barra(tamanho: Vector3, onde: Vector3) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	malha.material = Mercado.material("ferro_batido")
	var barra := MeshInstance3D.new()
	barra.mesh = malha
	barra.position = onde
	_grade.add_child(barra)


## Cada barra acaba numa ponta que entra no chão, e tem um cravo em cada travessa.
func _ponta(onde: Vector3) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.0
	cone.height = 0.14
	cone.radial_segments = 4
	cone.material = Mercado.material("ferro_batido")
	var ponta := MeshInstance3D.new()
	ponta.mesh = cone
	ponta.position = onde + Vector3(0, -0.07, 0)
	_grade.add_child(ponta)
	var cabeca := SphereMesh.new()
	cabeca.radius = 0.045
	cabeca.height = 0.09
	cabeca.radial_segments = 10
	cabeca.rings = 5
	cabeca.material = Mercado.material("ferro_batido")
	for y: float in [0.35, 1.45, 2.6]:
		for lado: float in [-0.05, 0.05]:
			var cravo := MeshInstance3D.new()
			cravo.mesh = cabeca
			cravo.scale = Vector3(0.6, 1, 1)
			cravo.position = onde + Vector3(lado, y, 0)
			_grade.add_child(cravo)
