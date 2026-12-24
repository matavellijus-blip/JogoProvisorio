@tool
class_name Escada
extends Node3D
## Escada de mão. A posição do nó é o pé da escada; o topo deve ficar na altura do piso de cima.

@export var altura := 4.0:
	set(valor):
		altura = valor
		if is_node_ready():
			_montar()
## Desligado: os degraus de bloco somem, para um modelo pronto ficar no lugar.
@export var aparece := true:
	set(valor):
		aparece = valor
		if is_node_ready():
			_montar()


func _ready() -> void:
	_montar()
	if not Engine.is_editor_hint():
		add_to_group("escadas")


func topo() -> float:
	return global_position.y + altura


func alcanca(ponto: Vector3) -> bool:
	return (
		absf(ponto.x - global_position.x) < 0.6
		and ponto.y > global_position.y - 0.3
		and ponto.y < topo() + 0.1
	)


func _montar() -> void:
	for filho in get_children():
		filho.queue_free()
	if not aparece:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.36, 0.22)
	for lado: float in [-0.35, 0.35]:
		_peca(Vector3(0.1, altura + 0.8, 0.1), Vector3(lado, (altura + 0.8) / 2.0, -0.6), material)
	for i in int(altura / 0.4):
		_peca(Vector3(0.7, 0.08, 0.08), Vector3(0, 0.3 + i * 0.4, -0.6), material)


func _peca(tamanho: Vector3, posicao: Vector3, material: Material) -> void:
	var malha := MeshInstance3D.new()
	malha.mesh = BoxMesh.new()
	(malha.mesh as BoxMesh).size = tamanho
	malha.material_override = material
	malha.position = posicao
	add_child(malha)
