class_name Raphael
extends CharacterBody3D
## Personagem do jogador. O jogo é 3D, mas ele só anda no plano X/Y (visão de lado).
## Os números de sensação ficam no Inspetor do Godot, separados por grupo.

signal vida_mudou(vida: int)
signal morreu

enum Estado { NORMAL, ATAQUE, ESQUIVA, FERIDO, MORTO }

const CAMADA_INIMIGOS := 4
## Golpes do combo: preparo, ativo e recuperação (segundos), dano, avanço e giro da espada (graus).
const COMBO: Array[Dictionary] = [
	{"preparo": 0.05, "ativo": 0.09, "fim": 0.13, "dano": 1, "avanco": 4.0, "de": 110.0, "ate": -50.0},
	{"preparo": 0.05, "ativo": 0.09, "fim": 0.13, "dano": 1, "avanco": 4.0, "de": -60.0, "ate": 100.0},
	{"preparo": 0.12, "ativo": 0.11, "fim": 0.26, "dano": 2, "avanco": 8.0, "de": 160.0, "ate": -70.0},
]
const ANGULO_DESCANSO := -35.0

@export_group("Corrida")
@export var velocidade := 7.5
@export var aceleracao_chao := 90.0
@export var freio_chao := 110.0
@export var aceleracao_ar := 60.0

@export_group("Pulo")
@export var altura_pulo := 3.2
@export var tempo_ate_topo := 0.38
@export var gravidade_queda := 1.5
@export var corte_do_pulo := 0.45
@export var queda_maxima := 24.0
## Tempo em que ainda dá para pular depois de sair da beirada.
@export var tolerancia_beirada := 0.1
## Tempo em que um botão apertado cedo demais continua valendo.
@export var memoria_botao := 0.13

@export_group("Esquiva")
@export var velocidade_esquiva := 18.0
@export var duracao_esquiva := 0.18
@export var espera_esquiva := 0.35

@export_group("Combate")
@export var vida_maxima := 5
@export var alcance_golpe := Vector3(2.0, 1.8, 2.0)
@export var invencivel_apos_dano := 1.0

var estado := Estado.NORMAL
var vida := 5
var direcao := 1.0

var _tempo_beirada := 0.0
var _memoria_pulo := 0.0
var _memoria_ataque := 0.0
var _memoria_esquiva := 0.0
var _tempo_estado := 0.0
var _espera_esquiva := 0.0
var _invencivel := 0.0
var _esquiva_no_ar := true
var _pulando := false
var _golpe := 0
var _atingidos: Array[Node] = []
var _estava_no_chao := true

@onready var _visual: Node3D = $Visual
@onready var _corpo: MeshInstance3D = $Visual/Corpo
@onready var _espada: Node3D = $Visual/Espada
@onready var _rastro: MeshInstance3D = $Visual/Rastro


func _ready() -> void:
	add_to_group("jogador")
	vida = vida_maxima
	_rastro.visible = false
	_espada.rotation_degrees.z = ANGULO_DESCANSO


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pular"):
		_memoria_pulo = memoria_botao
	elif evento.is_action_released("pular"):
		# Soltar o botão cedo faz um pulo mais baixo.
		if _pulando and velocity.y > 0.0:
			velocity.y *= corte_do_pulo
		_pulando = false
	elif evento.is_action_pressed("atacar"):
		_memoria_ataque = memoria_botao + 0.07
	elif evento.is_action_pressed("esquivar"):
		_memoria_esquiva = memoria_botao


func _physics_process(delta: float) -> void:
	_contar_tempos(delta)
	match estado:
		Estado.NORMAL:
			_mover(delta)
			_aplicar_gravidade(delta)
			_tentar_acoes()
		Estado.ATAQUE:
			_processar_ataque(delta)
		Estado.ESQUIVA:
			velocity = Vector3(direcao * velocidade_esquiva, 0, 0)
			if _tempo_estado >= duracao_esquiva:
				velocity.x = direcao * velocidade
				_mudar_estado(Estado.NORMAL)
		Estado.FERIDO:
			_aplicar_gravidade(delta)
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			if _tempo_estado >= 0.25:
				_mudar_estado(Estado.NORMAL)
		Estado.MORTO:
			_aplicar_gravidade(delta)
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = 0.0
	move_and_slide()
	position.z = 0.0
	_verificar_chao()
	_animar(delta)


func receber_dano(dano: int, origem_x: float) -> bool:
	if estado == Estado.MORTO or estado == Estado.ESQUIVA or _invencivel > 0.0:
		return false
	vida = maxi(vida - dano, 0)
	vida_mudou.emit(vida)
	_invencivel = invencivel_apos_dano
	_pulando = false
	var lado := signf(global_position.x - origem_x)
	velocity = Vector3((lado if lado != 0.0 else -direcao) * 8.0, 7.0, 0)
	Impacto.congelar(0.08)
	Impacto.tremer(0.35)
	if vida == 0:
		_mudar_estado(Estado.MORTO)
		morreu.emit()
	else:
		_mudar_estado(Estado.FERIDO)
	return true


func curar_tudo() -> void:
	vida = vida_maxima
	vida_mudou.emit(vida)


func reaparecer(ponto: Vector3) -> void:
	global_position = ponto
	velocity = Vector3.ZERO
	_invencivel = 0.6
	_pulando = false
	_memoria_pulo = 0.0
	_memoria_ataque = 0.0
	_memoria_esquiva = 0.0
	_mudar_estado(Estado.NORMAL)
	reset_physics_interpolation()


func _contar_tempos(delta: float) -> void:
	_tempo_estado += delta
	_memoria_pulo -= delta
	_memoria_ataque -= delta
	_memoria_esquiva -= delta
	_espera_esquiva -= delta
	_invencivel -= delta
	_tempo_beirada -= delta


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0
	_rastro.visible = false


func _mover(delta: float) -> void:
	var eixo := Input.get_axis("esquerda", "direita")
	if absf(eixo) > 0.2:
		direcao = signf(eixo)
	else:
		eixo = 0.0
	var taxa := aceleracao_ar
	if is_on_floor():
		taxa = aceleracao_chao if eixo != 0.0 else freio_chao
	velocity.x = move_toward(velocity.x, eixo * velocidade, taxa * delta)


func _aplicar_gravidade(delta: float) -> void:
	var gravidade := 2.0 * altura_pulo / (tempo_ate_topo * tempo_ate_topo)
	if velocity.y < 0.0:
		gravidade *= gravidade_queda
	velocity.y = maxf(velocity.y - gravidade * delta, -queda_maxima)


func _tentar_acoes() -> void:
	if _tentar_esquiva():
		return
	if _memoria_ataque > 0.0:
		_iniciar_golpe(0)
	else:
		_tentar_pulo()


func _tentar_pulo() -> bool:
	if _memoria_pulo <= 0.0 or _tempo_beirada <= 0.0:
		return false
	_memoria_pulo = 0.0
	_tempo_beirada = 0.0
	velocity.y = 2.0 * altura_pulo / tempo_ate_topo
	_pulando = true
	_visual.scale = Vector3(0.8, 1.25, 0.8)
	# Toque rápido: o botão já foi solto antes de o pulo sair.
	if not Input.is_action_pressed("pular"):
		velocity.y *= 0.7
		_pulando = false
	return true


func _tentar_esquiva() -> bool:
	if _memoria_esquiva <= 0.0 or _espera_esquiva > 0.0:
		return false
	if not is_on_floor():
		if not _esquiva_no_ar:
			return false
		_esquiva_no_ar = false
	var eixo := Input.get_axis("esquerda", "direita")
	if absf(eixo) > 0.2:
		direcao = signf(eixo)
	_memoria_esquiva = 0.0
	_espera_esquiva = duracao_esquiva + espera_esquiva
	_pulando = false
	_visual.scale = Vector3(1.35, 0.75, 1.0)
	_mudar_estado(Estado.ESQUIVA)
	return true


func _iniciar_golpe(indice: int) -> void:
	_golpe = indice
	_memoria_ataque = 0.0
	_atingidos.clear()
	var eixo := Input.get_axis("esquerda", "direita")
	if absf(eixo) > 0.2:
		direcao = signf(eixo)
	_mudar_estado(Estado.ATAQUE)
	if is_on_floor():
		velocity.x = direcao * float(COMBO[indice]["avanco"])


func _processar_ataque(delta: float) -> void:
	var golpe := COMBO[_golpe]
	var inicio: float = golpe["preparo"]
	var fim_ativo: float = inicio + float(golpe["ativo"])
	var fim: float = fim_ativo + float(golpe["fim"])
	_aplicar_gravidade(delta)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
	else:
		_mover_no_ar_atacando(delta)
	# A esquiva cancela o golpe a qualquer momento: o jogador nunca fica preso.
	if _tentar_esquiva():
		return
	var ativo := _tempo_estado >= inicio and _tempo_estado < fim_ativo
	_rastro.visible = ativo
	if ativo:
		_acertar_inimigos(int(golpe["dano"]))
	if _tempo_estado >= fim_ativo:
		if _memoria_ataque > 0.0 and _golpe + 1 < COMBO.size():
			_iniciar_golpe(_golpe + 1)
		elif _tentar_pulo() or _tempo_estado >= fim:
			_mudar_estado(Estado.NORMAL)


func _mover_no_ar_atacando(delta: float) -> void:
	var eixo := Input.get_axis("esquerda", "direita")
	velocity.x = move_toward(velocity.x, eixo * velocidade, aceleracao_ar * delta)


func _acertar_inimigos(dano: int) -> void:
	var forma := BoxShape3D.new()
	forma.size = alcance_golpe
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.collision_mask = CAMADA_INIMIGOS
	consulta.transform.origin = global_position + Vector3(direcao * alcance_golpe.x * 0.55, 0.9, 0)
	for resultado in get_world_3d().direct_space_state.intersect_shape(consulta):
		var alvo := resultado["collider"] as Inimigo
		if alvo == null or alvo in _atingidos:
			continue
		_atingidos.append(alvo)
		var golpe_final := _golpe == COMBO.size() - 1
		if alvo.receber_dano(dano, direcao, golpe_final):
			Impacto.congelar(0.11 if golpe_final else 0.05)
			Impacto.tremer(0.3 if golpe_final else 0.12)
			if not is_on_floor():
				velocity.y = maxf(velocity.y, 4.0)


func _verificar_chao() -> void:
	var no_chao := is_on_floor()
	if no_chao:
		_tempo_beirada = tolerancia_beirada
		_esquiva_no_ar = true
		if not _estava_no_chao:
			_visual.scale = Vector3(1.25, 0.75, 1.25)
	_estava_no_chao = no_chao


func _animar(delta: float) -> void:
	_visual.scale = _visual.scale.lerp(Vector3.ONE, minf(14.0 * delta, 1.0))
	_visual.rotation.y = move_toward(_visual.rotation.y, 0.0 if direcao > 0.0 else PI, 30.0 * delta)
	var tombo := 90.0 if estado == Estado.MORTO else 0.0
	_visual.rotation_degrees.z = move_toward(_visual.rotation_degrees.z, tombo, 500.0 * delta)
	# Pisca enquanto está invencível.
	_corpo.visible = _invencivel <= 0.0 or estado == Estado.MORTO or fmod(_invencivel, 0.16) < 0.09
	if estado == Estado.ATAQUE:
		var golpe := COMBO[_golpe]
		var avanco := clampf((_tempo_estado - float(golpe["preparo"])) / float(golpe["ativo"]), 0.0, 1.0)
		_espada.rotation_degrees.z = lerpf(golpe["de"], golpe["ate"], avanco)
	else:
		_espada.rotation_degrees.z = lerpf(_espada.rotation_degrees.z, ANGULO_DESCANSO, minf(12.0 * delta, 1.0))
