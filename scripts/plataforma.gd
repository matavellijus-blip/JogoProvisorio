@tool
class_name Plataforma
extends Bloco
## Plataforma fina: dá para subir por baixo e descer apertando para baixo.

const CAMADA := 8


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		collision_layer = CAMADA
		add_to_group("plataformas")
