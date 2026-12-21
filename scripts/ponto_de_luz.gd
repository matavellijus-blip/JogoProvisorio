class_name PontoDeLuz
extends Area3D
## Coluna de luz de vitral. Serve de ponto de retorno ou de fim da fase.

signal tocado(ponto: PontoDeLuz)

@export var fim_da_fase := false

var aceso := false


func _ready() -> void:
	body_entered.connect(_ao_entrar)
	($Luz as OmniLight3D).light_energy = 0.4


func _ao_entrar(corpo: Node3D) -> void:
	if aceso or not corpo is Raphael:
		return
	aceso = true
	($Luz as OmniLight3D).light_energy = 4.0
	tocado.emit(self)
