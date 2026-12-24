extends Camera3D
## Câmera que segue o santo de lado, olhando um pouco à frente dele.

@export var alvo: Santo
@export var deslocamento := Vector3(0, 2.2, 14)
@export var olhar_a_frente := 2.2
## Campo de visão nos momentos dramáticos (execução e morte).
@export var fov_perto := 24.0
## Balanço contínuo, no lugar do tremor que pula a cada quadro.
@export var tremor_suave := false
@export var suavidade_x := 6.0
@export var suavidade_y := 5.0
## Até onde o centro da câmera vai, em X. Serve para não mostrar o vazio depois da última parede.
@export var limite_esquerdo := -10000.0
@export var limite_direito := 10000.0

var _centro := Vector3.ZERO
var _frente := 0.0
var _tremor := 0.0
var _tempo_perto := 0.0
var _fov_normal := 38.0
var _tempo := 0.0


func _ready() -> void:
	Impacto.tremor_pedido.connect(func(forca: float) -> void: _tremor = maxf(_tremor, forca))
	Impacto.aproximacao_pedida.connect(func(duracao: float) -> void: _tempo_perto = duracao)
	_fov_normal = fov
	centralizar()


func centralizar() -> void:
	_centro = alvo.global_position
	_centro.x = clampf(_centro.x, limite_esquerdo, limite_direito)
	global_position = _centro + deslocamento
	reset_physics_interpolation()


## Abre ou fecha o quadro aos poucos.
func abrir(novo_fov: float) -> void:
	_fov_normal = novo_fov


func _physics_process(delta: float) -> void:
	var destino := alvo.global_position
	_frente = lerpf(_frente, alvo.direcao * olhar_a_frente, minf(2.5 * delta, 1.0))
	_centro.x = lerpf(_centro.x, clampf(destino.x + _frente, limite_esquerdo, limite_direito), minf(suavidade_x * delta, 1.0))
	_centro.y = lerpf(_centro.y, destino.y, minf(suavidade_y * delta, 1.0))
	# Usa o tempo real, para a aproximação não ficar presa na câmera lenta.
	var delta_real := delta / Engine.time_scale
	_tempo_perto -= delta_real
	fov = lerpf(fov, fov_perto if _tempo_perto > 0.0 else _fov_normal, minf((7.0 if _tempo_perto > 0.0 or not tremor_suave else 2.5) * delta_real, 1.0))
	_tempo += delta_real
	_tremor = move_toward(_tremor, 0.0, 1.2 * delta)
	var tremida := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor
	if tremor_suave:
		var forca := _tremor * _tremor * 0.9
		tremida = Vector3(sin(_tempo * 47.0) + sin(_tempo * 71.0 + 1.0), sin(_tempo * 59.0 + 2.0) + sin(_tempo * 83.0), 0) * 0.5 * forca
		rotation.z = sin(_tempo * 41.0) * forca * 0.05
	global_position = _centro + deslocamento + tremida
