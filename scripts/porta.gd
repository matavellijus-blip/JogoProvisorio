@tool
class_name Porta
extends Node3D
## Folha de porta de tábuas com cravos (de ferramentas/construir_casa_romana.py), com o eixo no nó. Fechada, ela vai de 0 a "largura" no eixo Z.

const MODELO := preload("res://arte/modelos/cenario/casa_romana/porta.gltf")

@export var largura := 1.3
@export var alta := 2.2
## Graus de giro quando aberta.
@export var giro := 86.0
@export var aberta := false


func _ready() -> void:
	for filho in get_children():
		filho.queue_free()
	var folha := MODELO.instantiate() as Node3D
	folha.scale = Vector3(1.0, alta / 2.2, largura / 1.3)
	Mercado.gastar(folha)
	add_child(folha)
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
