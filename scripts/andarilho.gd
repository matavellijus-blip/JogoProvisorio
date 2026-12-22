class_name Andarilho
extends CharacterBody3D
## Raphael fora das lutas: anda em 3D, com a câmera por cima do ombro direito.
## Mouse ou analógico direito gira a câmera; esquivar (Shift ou B), segurado, faz correr.
## Nas cinemáticas, o roteiro desliga "no_controle" e o conduz com ir_ate().

signal chegou

@export var passo := 2.2
@export var corrida := 5.2
@export var aceleracao := 14.0
@export var gravidade := 18.0
@export var sensibilidade_mouse := 0.0025
@export var sensibilidade_controle := 2.6

var no_controle := true
var pode_correr := true

var _giro := 0.0
var _inclinacao := -0.12
var _ultimo_chao := Vector3.ZERO
var _destino := Vector3.INF
var _passo_ate_destino := 0.0
var _prazo := 0.0

@onready var corpo: Boneco = $Corpo
@onready var _pivo: Node3D = $Pivo
@onready var _braco: SpringArm3D = $Pivo/Braco
@onready var camera: Camera3D = $Pivo/Braco/Camera


func _enter_tree() -> void:
	# Sem isto, o corpo deslizaria sem mexer as pernas.
	($Corpo as Boneco).quem_anda = self


func _ready() -> void:
	_braco.add_excluded_object(get_rid())
	# O braço só estica a câmera no primeiro passo da física; sem isto, o primeiro quadro sairia errado.
	camera.position.z = _braco.spring_length
	_giro = rotation.y
	corpo.rotation.y = 0.0
	rotation = Vector3.ZERO
	corpo.rotation.y = _giro
	_ultimo_chao = global_position


func _unhandled_input(evento: InputEvent) -> void:
	if no_controle and evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouse := evento as InputEventMouseMotion
		girar(-mouse.relative.x * sensibilidade_mouse, -mouse.relative.y * sensibilidade_mouse)


func girar(lado: float, altura: float) -> void:
	_giro = wrapf(_giro + lado, -PI, PI)
	_inclinacao = clampf(_inclinacao + altura, -1.1, 0.9)


## Aponta a câmera do ombro: 0 = norte, -90 = leste; altura positiva olha para cima.
func apontar(giro_graus: float, altura_graus: float) -> void:
	_giro = deg_to_rad(giro_graus)
	_inclinacao = deg_to_rad(altura_graus)
	_pivo.rotation = Vector3(_inclinacao, _giro, 0)


## Anda sozinho em linha reta até o ponto. Se algo o prender no caminho, é levado até lá,
## para a cinemática nunca travar.
func ir_ate(ponto: Vector3, velocidade: float) -> void:
	_destino = ponto
	_passo_ate_destino = velocidade
	_prazo = Vector2(ponto.x - global_position.x, ponto.z - global_position.z).length() / velocidade * 1.4 + 1.5
	await chegou


func virar_corpo(ponto: Vector3, duracao := 0.5) -> void:
	await corpo.virar_para(ponto, duracao)


func olhar_para(ponto: Vector3) -> void:
	var trecho := ponto - global_position
	_giro = atan2(-trecho.x, -trecho.z)


func levar_para(ponto: Vector3, giro_graus: float) -> void:
	global_position = ponto
	velocity = Vector3.ZERO
	_giro = deg_to_rad(giro_graus)
	_inclinacao = -0.12
	corpo.rotation.y = _giro
	_ultimo_chao = ponto
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var alvo := _seguir_roteiro(delta) if not no_controle else _seguir_jogador(delta)
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(alvo, aceleracao * delta)
	velocity = Vector3(plano.x, velocity.y - gravidade * delta if not is_on_floor() else 0.0, plano.z)
	move_and_slide()
	if alvo.length() > 0.1:
		corpo.rotation.y = lerp_angle(corpo.rotation.y, atan2(-alvo.x, -alvo.z), minf(10.0 * delta, 1.0))
	if is_on_floor():
		_ultimo_chao = global_position
	elif global_position.y < -20.0:
		levar_para(_ultimo_chao + Vector3.UP * 0.5, rad_to_deg(_giro))
	_pivo.rotation = Vector3(_inclinacao, _giro, 0)


func _seguir_jogador(delta: float) -> Vector3:
	var direito := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if direito.length() > 0.18:
		girar(-direito.x * sensibilidade_controle * delta, -direito.y * sensibilidade_controle * 0.6 * delta)
	var comando := Input.get_vector("esquerda", "direita", "cima", "baixo")
	var rumo := Vector3(comando.x, 0, comando.y).rotated(Vector3.UP, _giro)
	return rumo * (corrida if pode_correr and Input.is_action_pressed("esquivar") else passo)


func _seguir_roteiro(delta: float) -> Vector3:
	if _destino == Vector3.INF:
		return Vector3.ZERO
	var falta := Vector3(_destino.x - global_position.x, 0, _destino.z - global_position.z)
	_prazo -= delta
	if _prazo <= 0.0:
		global_position = _destino
	if falta.length() < 0.05 or _prazo <= 0.0:
		_destino = Vector3.INF
		chegou.emit()
		return Vector3.ZERO
	return falta.normalized() * minf(_passo_ate_destino, falta.length() * 5.0 + 0.15)
