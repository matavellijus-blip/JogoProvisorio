class_name Inimigo
extends CharacterBody3D
## Soldado de teste: patrulha, persegue, avisa (fica amarelo) e golpeia.

signal derrotado

enum Estado { PATRULHA, PERSEGUIR, AVISO, GOLPE, DESCANSO, ATORDOADO, MORTO }

const COR_NORMAL := Color(0.62, 0.25, 0.25)
const COR_AVISO := Color(1.0, 0.85, 0.2)
const COR_DANO := Color(1, 1, 1)

@export var vida_maxima := 5
@export var velocidade_patrulha := 1.8
@export var velocidade_perseguicao := 4.0
@export var distancia_visao := 9.0
@export var distancia_ataque := 2.1
@export var tempo_aviso := 0.45
@export var tempo_descanso := 0.7
@export var raio_patrulha := 3.0

var estado := Estado.PATRULHA
var vida := 5
var direcao := -1.0

var _tempo_estado := 0.0
var _brilho_dano := 0.0
var _ja_acertou := false
var _origem := Vector3.ZERO
var _material := StandardMaterial3D.new()

@onready var _visual: Node3D = $Visual
@onready var _lanca: Node3D = $Visual/Lanca
@onready var _colisao: CollisionShape3D = $Colisao


func _ready() -> void:
	add_to_group("inimigos")
	_origem = global_position
	_material.albedo_color = COR_NORMAL
	($Visual/Corpo as MeshInstance3D).material_override = _material
	reviver()


func reviver() -> void:
	global_position = _origem
	velocity = Vector3.ZERO
	vida = vida_maxima
	visible = true
	_colisao.set_deferred("disabled", false)
	_visual.scale = Vector3.ONE
	_mudar_estado(Estado.PATRULHA)
	reset_physics_interpolation()


func receber_dano(dano: int, lado: float, golpe_final: bool) -> bool:
	if estado == Estado.MORTO:
		return false
	vida -= dano
	_brilho_dano = 0.1
	# Durante o aviso e o golpe ele aguenta firme: só o golpe final do combo o interrompe.
	if vida > 0 and not golpe_final and estado in [Estado.AVISO, Estado.GOLPE]:
		return true
	velocity = Vector3(lado * (11.0 if golpe_final else 4.5), 5.0 if golpe_final else 0.0, 0)
	if vida <= 0:
		_mudar_estado(Estado.MORTO)
		_colisao.set_deferred("disabled", true)
		derrotado.emit()
	else:
		_mudar_estado(Estado.ATORDOADO)
	return true


func _physics_process(delta: float) -> void:
	_tempo_estado += delta
	_brilho_dano -= delta
	if estado == Estado.MORTO:
		_processar_morte(delta)
		return
	velocity.y = maxf(velocity.y - 45.0 * delta, -24.0)
	var alvo := get_tree().get_first_node_in_group("jogador") as Raphael
	match estado:
		Estado.PATRULHA:
			_patrulhar()
			if _ve(alvo):
				_mudar_estado(Estado.PERSEGUIR)
		Estado.PERSEGUIR:
			_perseguir(alvo)
		Estado.AVISO:
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
			if _tempo_estado >= tempo_aviso:
				_ja_acertou = false
				velocity.x = direcao * 9.0 if _tem_chao(direcao) else 0.0
				_mudar_estado(Estado.GOLPE)
		Estado.GOLPE:
			velocity.x = move_toward(velocity.x, 0.0, 45.0 * delta)
			_golpear(alvo)
			if _tempo_estado >= 0.18:
				_mudar_estado(Estado.DESCANSO)
		Estado.DESCANSO:
			velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
			if _tempo_estado >= tempo_descanso:
				_mudar_estado(Estado.PERSEGUIR)
		Estado.ATORDOADO:
			velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
			if _tempo_estado >= 0.35:
				_mudar_estado(Estado.PERSEGUIR)
	# Não deixa o inimigo cair da plataforma.
	if is_on_floor() and velocity.x != 0.0 and not _tem_chao(signf(velocity.x)):
		velocity.x = 0.0
	velocity.z = 0.0
	move_and_slide()
	position.z = 0.0
	_animar(delta)


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0


func _ve(alvo: Raphael) -> bool:
	if alvo == null or alvo.estado == Raphael.Estado.MORTO:
		return false
	var distancia := alvo.global_position - global_position
	return absf(distancia.x) < distancia_visao and absf(distancia.y) < 3.0


func _patrulhar() -> void:
	var desvio := global_position.x - _origem.x
	if absf(desvio) > raio_patrulha:
		direcao = -signf(desvio)
	elif is_on_floor() and (is_on_wall() or not _tem_chao(direcao)):
		direcao = -direcao
	velocity.x = direcao * velocidade_patrulha


func _perseguir(alvo: Raphael) -> void:
	if not _ve(alvo):
		_mudar_estado(Estado.PATRULHA)
		return
	var distancia := alvo.global_position.x - global_position.x
	if distancia != 0.0:
		direcao = signf(distancia)
	if absf(distancia) <= distancia_ataque and is_on_floor():
		_mudar_estado(Estado.AVISO)
		return
	velocity.x = direcao * velocidade_perseguicao + _afastar_dos_outros()


## Evita que dois inimigos fiquem exatamente no mesmo lugar.
func _afastar_dos_outros() -> float:
	var empurrao := 0.0
	for outro: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if outro == self or outro.estado == Estado.MORTO:
			continue
		var distancia := global_position.x - outro.global_position.x
		if absf(distancia) < 1.4:
			empurrao += (signf(distancia) if distancia != 0.0 else 1.0) * 2.5
	return empurrao


func _golpear(alvo: Raphael) -> void:
	if _ja_acertou or alvo == null:
		return
	var distancia := alvo.global_position - global_position
	var frente := distancia.x * direcao
	if frente > -0.4 and frente < 2.3 and absf(distancia.y) < 1.5:
		_ja_acertou = alvo.receber_dano(1, global_position.x)


func _tem_chao(lado: float) -> bool:
	var inicio := global_position + Vector3(lado * 0.7, 0.3, 0)
	var consulta := PhysicsRayQueryParameters3D.create(inicio, inicio + Vector3.DOWN * 1.2, 1)
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _processar_morte(delta: float) -> void:
	velocity.y -= 30.0 * delta
	position += Vector3(velocity.x, velocity.y, 0) * delta
	_visual.rotation.z -= 9.0 * direcao * delta
	_visual.scale = Vector3.ONE * maxf(1.0 - _tempo_estado * 1.6, 0.01)
	_material.albedo_color = COR_DANO if _brilho_dano > 0.0 else COR_NORMAL
	if _tempo_estado > 0.6:
		visible = false


func _animar(delta: float) -> void:
	_visual.rotation.z = 0.0
	_visual.rotation.y = move_toward(_visual.rotation.y, 0.0 if direcao > 0.0 else PI, 20.0 * delta)
	var posicao_lanca := 0.3
	var cor := COR_NORMAL
	if estado == Estado.AVISO:
		posicao_lanca = -0.4
		cor = COR_AVISO
	elif estado == Estado.GOLPE:
		posicao_lanca = 1.3
	_lanca.position.x = lerpf(_lanca.position.x, posicao_lanca, minf(25.0 * delta, 1.0))
	_material.albedo_color = COR_DANO if _brilho_dano > 0.0 else cor
