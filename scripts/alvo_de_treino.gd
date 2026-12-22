class_name AlvoDeTreino
extends StaticBody3D
## Algo que o santo pode golpear sem ser um inimigo: o poste do quartel, um voluntário da aula.

signal atingido(golpe: GolpeSanto)

@export var tamanho := Vector3(0.6, 1.9, 0.8)

var _forma := CollisionShape3D.new()


func _ready() -> void:
	collision_layer = Santo.CAMADA_INIMIGOS
	collision_mask = 0
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	_forma.shape = caixa
	_forma.position.y = tamanho.y / 2.0
	add_child(_forma)


func ligar(sim: bool) -> void:
	_forma.set_deferred("disabled", not sim)


func levar(golpe: GolpeSanto, _lado: float) -> void:
	atingido.emit(golpe)
