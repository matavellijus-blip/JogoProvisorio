class_name CameraCinematica
extends Camera3D
## Câmera única das cenas que misturam cinemática e jogo: vai de uma tomada a outra sem cortar.
## Cada tomada é uma Camera3D. Se ela estiver dentro de um nó que anda, o movimento anda junto.
## Com o jogador no controle, a tomada é a própria câmera do ombro, então não há troca de câmera.

## O desfoque do fundo vem do "attributes" de cada tomada, e passa de um para o outro durante o movimento.

## Tamanho do balanço de câmera na mão.
const BALANCO := 0.004

var tomada: Camera3D
## Quanto os golpes sacodem a imagem. Zero: ela não os sente.
var sacode := 0.0

var _ancora: Node3D
var _progresso := 1.0
var _duracao := 1.0
var _orbitar := false
var _desvio := Vector3.ZERO
var _giro_inicial := Vector3.ZERO
var _giro_do_alvo := 0.0
var _curva := 0.0
var _volta := 0.0
var _abertura := 0.0
var _posicao := Vector3.ZERO
var _giro := Vector3.ZERO
var _tempo := 0.0
var _peso_do_balanco := 1.0
var _foco := CameraAttributesPractical.new()
## Distância em que o desfoque começa, tamanho da passagem e força.
var _rumo_do_destino := 0.0
var _foco_inicial := Vector3.ZERO
var _tem_foco := false
var _tremor := 0.0


func _ready() -> void:
	Impacto.tremor_pedido.connect(func(forca: float) -> void: _tremor = maxf(_tremor, forca * sacode))


## Corte. Usado só no primeiro quadro da cena.
func enquadrar(nova: Camera3D, ancora: Node3D = null) -> void:
	tomada = nova
	_ancora = ancora if ancora != null else nova.get_parent_node_3d()
	_progresso = 1.0
	_atualizar()


## Movimento contínuo até a tomada. "ancora" é quem ela acompanha (sem isso, o nó pai).
## "orbitar" dá a volta em torno da âncora, em vez de ir em linha reta.
## "sentido" obriga a girar para a esquerda (1) ou para a direita (-1); 0 escolhe o mais curto.
func mover(nova: Camera3D, duracao: float, orbitar := false, sentido := 0, ancora: Node3D = null) -> void:
	tomada = nova
	_ancora = ancora if ancora != null else nova.get_parent_node_3d()
	_progresso = 0.0
	_foco_inicial = _foco_atual()
	_duracao = duracao
	_orbitar = orbitar
	_desvio = _posicao - _lugar(_ancora)
	_giro_inicial = _giro
	_abertura = fov
	_giro_do_alvo = _giro_no_mundo(nova).y
	_curva = _com_sentido(angle_difference(_giro.y, _giro_do_alvo), sentido)
	var destino := _lugar(nova) - _lugar(_ancora)
	_rumo_do_destino = _angulo(destino)
	_volta = _com_sentido(angle_difference(_angulo(_desvio), _rumo_do_destino), sentido)
	# Espera pelo tempo, porque um movimento novo pode interromper este.
	await get_tree().create_timer(duracao, false).timeout


func parada() -> bool:
	return _progresso >= 1.0


func _process(delta: float) -> void:
	if tomada == null:
		return
	_tempo += delta
	_progresso = minf(_progresso + delta / _duracao, 1.0)
	# Na mão do jogador, a câmera não balança sozinha.
	_peso_do_balanco = move_toward(_peso_do_balanco, 0.0 if tomada.get_parent() is SpringArm3D else 1.0, delta)
	_tremor = move_toward(_tremor, 0.0, 6.0 * delta * maxf(_tremor, 0.02))
	_atualizar()


func _atualizar() -> void:
	_posicao = _lugar(tomada)
	_giro = _giro_no_mundo(tomada)
	fov = tomada.fov
	if _progresso < 1.0:
		var suave := smoothstep(0.0, 1.0, _progresso)
		var centro := _lugar(_ancora)
		var destino := _posicao - centro
		if _orbitar:
			var raio := lerpf(Vector2(_desvio.x, _desvio.z).length(), Vector2(destino.x, destino.z).length(), suave)
			# A âncora pode andar no meio do caminho, e o destino gira em torno dela: sem isto, a câmera pula no fim.
			var angulo := _angulo(_desvio) + (_volta + angle_difference(_rumo_do_destino, _angulo(destino))) * suave
			_posicao = centro + Vector3(sin(angulo) * raio, lerpf(_desvio.y, destino.y, suave), cos(angulo) * raio)
		else:
			_posicao = centro + _desvio.lerp(destino, suave)
		# O alvo pode virar no meio do caminho; a volta escolhida no começo continua valendo.
		var curva := _curva + angle_difference(_giro_do_alvo, _giro.y)
		_giro = Vector3(lerpf(_giro_inicial.x, _giro.x, suave), _giro_inicial.y + curva * suave, 0)
		fov = lerpf(_abertura, tomada.fov, suave)
	_focar()
	var balanco := Vector3(sin(_tempo * 0.7), sin(_tempo * 0.9 + 1.0), 0) * BALANCO * _peso_do_balanco
	if _tremor > 0.0:
		balanco += Vector3(sin(_tempo * 71.0), sin(_tempo * 57.0 + 2.0), 0.7 * sin(_tempo * 63.0 + 4.0)) * 0.09 * _tremor
	global_position = _posicao
	global_rotation = _giro + balanco


func _foco_atual() -> Vector3:
	return Vector3(_foco.dof_blur_far_distance, _foco.dof_blur_far_transition, _foco.dof_blur_amount if _foco.dof_blur_far_enabled else 0.0)


func _focar() -> void:
	var dela := tomada.attributes as CameraAttributesPractical
	_tem_foco = _tem_foco or dela != null
	if not _tem_foco:
		return
	var de := _foco_inicial
	var ate := Vector3(de.x, de.y, 0.0)
	if dela != null and dela.dof_blur_far_enabled:
		ate = Vector3(dela.dof_blur_far_distance, dela.dof_blur_far_transition, dela.dof_blur_amount)
	if de.z <= 0.0:
		de = Vector3(ate.x, ate.y, 0.0)
	var agora := de.lerp(ate, smoothstep(0.0, 1.0, _progresso))
	_foco.dof_blur_far_enabled = agora.z > 0.001
	_foco.dof_blur_far_distance = agora.x
	_foco.dof_blur_far_transition = agora.y
	_foco.dof_blur_amount = agora.z
	attributes = _foco


func _lugar(no: Node3D) -> Vector3:
	return no.get_global_transform_interpolated().origin


func _giro_no_mundo(no: Node3D) -> Vector3:
	var giro := no.get_global_transform_interpolated().basis.get_euler()
	return Vector3(giro.x, giro.y, 0)


func _angulo(desvio: Vector3) -> float:
	return atan2(desvio.x, desvio.z)


func _com_sentido(volta: float, sentido: int) -> float:
	if sentido != 0 and signf(volta) != signf(sentido):
		return volta + TAU * sentido
	return volta
