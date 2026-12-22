extends Camera3D
## Câmera da batalha: de lado e um pouco do alto, para ver as fileiras de trás e as da frente.

@export var alvo: JoanaMontada
@export var deslocamento := Vector3(0, 7.2, 17.5)
@export var olhar_a_frente := 2.5
@export var suavidade := 4.0

var _x := 0.0
var _frente := 0.0
var _tremor := 0.0


func _ready() -> void:
	Impacto.tremor_pedido.connect(func(forca: float) -> void: _tremor = maxf(_tremor, forca))
	_x = alvo.position.x
	position = Vector3(_x, 0, 0) + deslocamento
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_frente = lerpf(_frente, alvo.velocidade * 0.35 + alvo.direcao * olhar_a_frente * 0.4, minf(2.0 * delta, 1.0))
	_x = lerpf(_x, alvo.position.x + _frente, minf(suavidade * delta, 1.0))
	_tremor = move_toward(_tremor, 0.0, 1.2 * delta)
	position = Vector3(_x, 0, 0) + deslocamento + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor
