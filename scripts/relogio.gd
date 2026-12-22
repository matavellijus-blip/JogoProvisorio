extends Node3D
## Relógio da cozinha: marca 7h e o ponteiro dos segundos anda aos saltos.
## Os ângulos descontam a hora em que o modelo original veio parado (10h10).

const PARADO_NOS_MINUTOS := 57.0
const PARADO_NAS_HORAS := 96.8

var _tempo := 0.0

@onready var _segundos: Node3D = find_child("wall_clock_second_hand", true, false)
@onready var _minutos: Node3D = find_child("wall_clock_minute_hand", true, false)
@onready var _horas: Node3D = find_child("wall_clock_hours_hand", true, false)


func _ready() -> void:
	_minutos.rotation_degrees.z = PARADO_NOS_MINUTOS
	_horas.rotation_degrees.z = PARADO_NAS_HORAS


func _process(delta: float) -> void:
	_tempo += delta
	_segundos.rotation_degrees.z = -6.0 * floorf(_tempo)
	_minutos.rotation_degrees.z = PARADO_NOS_MINUTOS - _tempo * 0.1
