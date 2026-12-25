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
## Na luta, o quadro procura o meio entre o santo e quem está perto dele, e fecha um pouco quando eles se aproximam.
@export var enquadrar_a_luta := false
@export var distancia_da_luta := 6.5

var _centro := Vector3.ZERO
var _frente := 0.0
var _tremor := 0.0
var _tempo_perto := 0.0
var _fov_normal := 38.0
var _tempo := 0.0
var _duelo := 0.0
var _ate_ele := 0.0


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
	var adversario := _adversario() if enquadrar_a_luta else INF
	_duelo = move_toward(_duelo, 0.0 if adversario == INF else 1.0, 1.4 * delta)
	var frente := alvo.direcao * olhar_a_frente
	if adversario != INF:
		_ate_ele = lerpf(_ate_ele, adversario, minf(4.0 * delta, 1.0))
		frente = _ate_ele * 0.5
	_frente = lerpf(_frente, frente, minf(2.5 * delta, 1.0))
	_centro.x = lerpf(_centro.x, clampf(destino.x + _frente, limite_esquerdo, limite_direito), minf(suavidade_x * delta, 1.0))
	_centro.y = lerpf(_centro.y, destino.y, minf(suavidade_y * delta, 1.0))
	# Usa o tempo real, para a aproximação não ficar presa na câmera lenta.
	var delta_real := delta / Engine.time_scale
	_tempo_perto -= delta_real
	var abertura := _fov_normal - 3.5 * smoothstep(0.0, 1.0, _duelo) * smoothstep(distancia_da_luta, 2.0, absf(_ate_ele))
	fov = lerpf(fov, fov_perto if _tempo_perto > 0.0 else abertura, minf((7.0 if _tempo_perto > 0.0 or not tremor_suave else 2.5) * delta_real, 1.0))
	_tempo += delta_real
	_tremor = move_toward(_tremor, 0.0, 1.2 * delta)
	var tremida := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor
	if tremor_suave:
		var forca := _tremor * _tremor * 0.9
		tremida = Vector3(sin(_tempo * 47.0) + sin(_tempo * 71.0 + 1.0), sin(_tempo * 59.0 + 2.0) + sin(_tempo * 83.0), 0) * 0.5 * forca
		rotation.z = sin(_tempo * 41.0) * forca * 0.05
	global_position = _centro + deslocamento + tremida


## Distância, com sinal, até o adversário mais perto que está na luta. INF se não há nenhum.
func _adversario() -> float:
	var perto := INF
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var longe := inimigo.global_position - alvo.global_position
		if inimigo.em_combate() and inimigo.is_physics_processing() and absf(longe.y) < 2.0 and absf(longe.x) < minf(distancia_da_luta, absf(perto)):
			perto = longe.x
	return perto
