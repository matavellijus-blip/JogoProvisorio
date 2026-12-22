@tool
class_name Porta
extends Node3D
## Folha de porta de tábuas, com o eixo no nó. Fechada, ela vai de 0 a "largura" no eixo Z.

@export var largura := 1.3
@export var alta := 2.2
@export var cor := Color(0.36, 0.25, 0.16)
## Graus de giro quando aberta.
@export var giro := 86.0
@export var aberta := false


func _ready() -> void:
	for filho in get_children():
		filho.queue_free()
	var tabuas := 5
	for i in tabuas:
		_tabua(Vector3(0.06, alta, largura / tabuas - 0.012), Vector3(0, alta / 2.0, (i + 0.5) * largura / tabuas), cor.lightened(0.04 * (i % 2)))
	for y: float in [0.35, alta / 2.0, alta - 0.35]:
		_tabua(Vector3(0.09, 0.11, largura - 0.03), Vector3(0, y, largura / 2.0), cor.darkened(0.25))
	_tabua(Vector3(0.14, 0.05, 0.05), Vector3(0, alta * 0.47, largura - 0.12), Color(0.24, 0.22, 0.21))
	rotation_degrees.y = giro if aberta else 0.0


func abrir(duracao := 1.1) -> void:
	aberta = true
	await _girar(giro, duracao)


func fechar(duracao := 1.6) -> void:
	aberta = false
	await _girar(0.0, duracao)


func _girar(graus: float, duracao: float) -> void:
	var girar := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	girar.tween_property(self, "rotation_degrees:y", graus, duracao)
	await girar.finished


func _tabua(tamanho: Vector3, onde: Vector3, tinta: Color) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = tinta
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	add_child(no)
