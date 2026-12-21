extends Camera3D
## Câmera que segue o Raphael de lado, olhando um pouco à frente dele.

@export var alvo: Raphael
@export var deslocamento := Vector3(0, 2.2, 14)
@export var olhar_a_frente := 2.2
## Campo de visão nos momentos dramáticos (execução e morte).
@export var fov_perto := 24.0
@export var suavidade_x := 6.0
@export var suavidade_y := 5.0

var _centro := Vector3.ZERO
var _frente := 0.0
var _tremor := 0.0
var _tempo_perto := 0.0
var _fov_normal := 38.0


func _ready() -> void:
	Impacto.tremor_pedido.connect(func(forca: float) -> void: _tremor = maxf(_tremor, forca))
	Impacto.aproximacao_pedida.connect(func(duracao: float) -> void: _tempo_perto = duracao)
	_fov_normal = fov
	centralizar()


func centralizar() -> void:
	_centro = alvo.global_position
	global_position = _centro + deslocamento
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var destino := alvo.global_position
	_frente = lerpf(_frente, alvo.direcao * olhar_a_frente, minf(2.5 * delta, 1.0))
	_centro.x = lerpf(_centro.x, destino.x + _frente, minf(suavidade_x * delta, 1.0))
	_centro.y = lerpf(_centro.y, destino.y, minf(suavidade_y * delta, 1.0))
	# Usa o tempo real, para a aproximação não ficar presa na câmera lenta.
	var delta_real := delta / Engine.time_scale
	_tempo_perto -= delta_real
	fov = lerpf(fov, fov_perto if _tempo_perto > 0.0 else _fov_normal, minf(7.0 * delta_real, 1.0))
	_tremor = move_toward(_tremor, 0.0, 1.2 * delta)
	var tremida := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor
	global_position = _centro + deslocamento + tremida
