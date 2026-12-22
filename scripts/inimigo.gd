class_name Inimigo
extends CharacterBody3D
## Soldado: patrulha, mede distância, bloqueia e alterna dois golpes.
## Amarelo = estocada (dá para bloquear). Vermelho vivo = golpe pesado (só parry ou esquiva).
## Branco azulado = guarda aberta depois de um parry: o próximo golpe é uma execução.

enum Estado { PATRULHA, PERSEGUIR, RONDAR, AVISO, GOLPE, DESCANSO, BLOQUEIO, ATORDOADO, ABERTO, MORTO }
enum Resultado { NADA, ACERTO, BLOQUEADO, EXECUCAO }

const COR_NORMAL := Color(0.42, 0.24, 0.24)
const COR_ABERTO := Color(0.7, 0.85, 1.0)
const COR_BLOQUEIO := Color(0.45, 0.45, 0.5)
const MASCARA_CHAO := 9
const ESTOCADA := {
	"aviso": 0.5, "alcance": 2.7, "avanco": 7.5, "dano": 50, "pesado": false, "descanso": 0.8,
	"cor": Color(1.0, 0.8, 0.15),
}
const GOLPE_PESADO := {
	"aviso": 0.85, "alcance": 2.6, "avanco": 6.0, "dano": 75, "pesado": true, "descanso": 1.2,
	"cor": Color(1.0, 0.08, 0.05),
}

@export var vida_maxima := 100
@export var velocidade_patrulha := 1.3
@export var velocidade_perseguicao := 3.4
@export var distancia_visao := 8.0
@export var distancia_ataque := 2.7
@export var raio_patrulha := 2.5
@export var chance_bloqueio := 0.75
@export var chance_pesado := 0.3
@export var chance_segundo_golpe := 0.35
@export var tempo_aberto := 1.7

var estado := Estado.PATRULHA
var vida := 100
var direcao := -1.0
var ataque := ESTOCADA

var _tempo_estado := 0.0
var _duracao_aviso := 0.5
var _espera_ronda := 0.6
var _ja_acertou := false
var _feriu := false
var _segundo_golpe := false
var _brilho_dano := 0.0
var _origem := Vector3.ZERO
var _material := StandardMaterial3D.new()

@onready var _visual: Node3D = $Visual
@onready var _lanca: Node3D = $Visual/Lanca


func _ready() -> void:
	add_to_group("inimigos")
	_origem = global_position
	($Visual/Corpo as MeshInstance3D).material_override = _material
	reviver()


func reviver() -> void:
	global_position = _origem
	velocity = Vector3.ZERO
	vida = vida_maxima
	_visual.rotation.z = 0.0
	_mudar_estado(Estado.PATRULHA)
	reset_physics_interpolation()


func em_combate() -> bool:
	return estado != Estado.MORTO and estado != Estado.PATRULHA


## Quanto falta para o golpe sair. Fora do aviso, é infinito.
func tempo_ate_golpe() -> float:
	return _duracao_aviso - _tempo_estado if estado == Estado.AVISO else INF


func receber_golpe(dano: int, lado: float, forte: bool) -> Resultado:
	if estado == Estado.MORTO:
		return Resultado.NADA
	if estado == Estado.ABERTO:
		_morrer(lado * 3.0)
		return Resultado.EXECUCAO
	var de_frente := lado != direcao
	var pode_bloquear := estado in [Estado.PERSEGUIR, Estado.RONDAR, Estado.BLOQUEIO]
	if de_frente and pode_bloquear and randf() < chance_bloqueio:
		velocity.x = lado * 3.0
		_mudar_estado(Estado.BLOQUEIO)
		return Resultado.BLOQUEADO
	vida -= dano
	_brilho_dano = 0.12
	if vida <= 0:
		_morrer(lado * 4.0)
		return Resultado.ACERTO
	velocity.x = lado * (5.0 if forte else 2.5)
	# Já preparando o golpe, ele aguenta um golpe leve e continua: trocar golpes custa caro.
	if forte or estado not in [Estado.AVISO, Estado.GOLPE]:
		_mudar_estado(Estado.ATORDOADO)
	return Resultado.ACERTO


func _morrer(impulso: float) -> void:
	vida = 0
	velocity = Vector3(impulso, 1.5, 0)
	_mudar_estado(Estado.MORTO)


func _physics_process(delta: float) -> void:
	_tempo_estado += delta
	_brilho_dano -= delta
	velocity.y = maxf(velocity.y - 28.0 * delta, -22.0)
	var alvo := get_tree().get_first_node_in_group("jogador") as Raphael
	match estado:
		Estado.PATRULHA:
			_patrulhar()
			if _ve(alvo):
				_mudar_estado(Estado.PERSEGUIR)
		Estado.PERSEGUIR:
			_perseguir(alvo)
		Estado.RONDAR:
			_rondar(alvo)
		Estado.AVISO:
			_frear(30.0, delta)
			if _tempo_estado >= _duracao_aviso:
				_ja_acertou = false
				_feriu = false
				velocity.x = direcao * float(ataque["avanco"])
				Impacto.som("golpe", -6.0)
				_mudar_estado(Estado.GOLPE)
		Estado.GOLPE:
			_frear(30.0, delta)
			_golpear(alvo)
			if estado == Estado.GOLPE and _tempo_estado >= 0.16:
				_terminar_golpe(alvo)
		Estado.DESCANSO:
			# Quem acerta mantém a vantagem; quem erra ou é bloqueado fica exposto.
			_esperar(0.3 if _feriu else float(ataque["descanso"]), delta)
		Estado.BLOQUEIO:
			# Bloqueou: revida na hora.
			_frear(14.0, delta)
			if _tempo_estado >= 0.15:
				_segundo_golpe = false
				_avisar(ESTOCADA, 0.85)
		Estado.ATORDOADO:
			_esperar(0.5, delta)
		Estado.ABERTO:
			_esperar(tempo_aberto, delta)
		Estado.MORTO:
			_frear(9.0, delta)
	# Não deixa o inimigo vivo cair da plataforma.
	if estado != Estado.MORTO and is_on_floor() and velocity.x != 0.0 and not _tem_chao(signf(velocity.x)):
		velocity.x = 0.0
	velocity.z = 0.0
	move_and_slide()
	position.z = 0.0
	_animar(delta)


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0


func _frear(taxa: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, taxa * delta)


func _esperar(duracao: float, delta: float) -> void:
	_frear(14.0, delta)
	if _tempo_estado >= duracao:
		_mudar_estado(Estado.PERSEGUIR)


func _ve(alvo: Raphael) -> bool:
	if alvo == null or alvo.estado == Raphael.Estado.MORTO:
		return false
	var distancia := alvo.global_position - global_position
	return absf(distancia.x) < distancia_visao and absf(distancia.y) < 2.0


func _patrulhar() -> void:
	var desvio := global_position.x - _origem.x
	if absf(desvio) > raio_patrulha:
		direcao = -signf(desvio)
	elif is_on_floor() and (is_on_wall() or not _tem_chao(direcao)):
		direcao = -direcao
	velocity.x = direcao * velocidade_patrulha


func _encarar(alvo: Raphael) -> float:
	var distancia := alvo.global_position.x - global_position.x
	if distancia != 0.0:
		direcao = signf(distancia)
	return absf(distancia)


func _perseguir(alvo: Raphael) -> void:
	if not _ve(alvo):
		_mudar_estado(Estado.PATRULHA)
		return
	if _encarar(alvo) <= distancia_ataque + 0.5:
		_espera_ronda = randf_range(0.25, 0.8)
		_mudar_estado(Estado.RONDAR)
		return
	velocity.x = direcao * velocidade_perseguicao + _afastar_dos_outros()


## Fica à distância de golpe, medindo o jogador, antes de atacar.
func _rondar(alvo: Raphael) -> void:
	if not _ve(alvo) or _encarar(alvo) > distancia_ataque + 1.2:
		_mudar_estado(Estado.PERSEGUIR)
		return
	var distancia := absf(alvo.global_position.x - global_position.x)
	velocity.x = _afastar_dos_outros()
	if distancia > distancia_ataque:
		velocity.x += direcao * 1.6
	elif distancia < 1.7:
		velocity.x -= direcao * 1.6
	if _tempo_estado >= _espera_ronda and distancia <= distancia_ataque and is_on_floor() and _tem_vez():
		_segundo_golpe = randf() < chance_segundo_golpe
		_avisar(GOLPE_PESADO if randf() < chance_pesado else ESTOCADA, 1.0)


func _avisar(novo_ataque: Dictionary, ritmo: float) -> void:
	ataque = novo_ataque
	_duracao_aviso = float(ataque["aviso"]) * ritmo
	_mudar_estado(Estado.AVISO)


## Só um soldado ataca por vez, para a luta em grupo ser dura mas justa.
func _tem_vez() -> bool:
	for outro: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if outro != self and outro.estado in [Estado.AVISO, Estado.GOLPE]:
			return false
	return true


func _afastar_dos_outros() -> float:
	var empurrao := 0.0
	for outro: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if outro == self or outro.estado == Estado.MORTO:
			continue
		var distancia := global_position.x - outro.global_position.x
		if absf(distancia) < 1.3:
			empurrao += (signf(distancia) if distancia != 0.0 else 1.0) * 2.2
	return empurrao


func _golpear(alvo: Raphael) -> void:
	if _ja_acertou or alvo == null:
		return
	var distancia := alvo.global_position - global_position
	var frente := distancia.x * direcao
	if frente < -0.3 or frente > float(ataque["alcance"]) or absf(distancia.y) > 1.4:
		return
	var resultado := alvo.receber_golpe(int(ataque["dano"]), global_position.x, bool(ataque["pesado"]))
	if resultado == Raphael.Resultado.IGNORADO:
		return
	_ja_acertou = true
	_feriu = resultado == Raphael.Resultado.ACERTO
	if resultado == Raphael.Resultado.APARADO:
		velocity.x = -direcao * 3.0
		_mudar_estado(Estado.ABERTO)


func _terminar_golpe(alvo: Raphael) -> void:
	if _segundo_golpe and _ve(alvo):
		_segundo_golpe = false
		_encarar(alvo)
		_avisar(ESTOCADA, 0.75)
	else:
		_mudar_estado(Estado.DESCANSO)


func _tem_chao(lado: float) -> bool:
	var inicio := global_position + Vector3(lado * 0.6, 0.3, 0)
	var consulta := PhysicsRayQueryParameters3D.create(inicio, inicio + Vector3.DOWN * 1.2, MASCARA_CHAO)
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _animar(delta: float) -> void:
	_visual.rotation.y = move_toward(_visual.rotation.y, 0.0 if direcao > 0.0 else PI, 14.0 * delta)
	var lanca_x := 0.3
	var lanca_angulo := 0.0
	var inclinacao := 0.0
	var cor := COR_NORMAL
	match estado:
		Estado.AVISO:
			cor = ataque["cor"]
			lanca_x = -0.5
			lanca_angulo = 65.0 if ataque["pesado"] else 0.0
		Estado.GOLPE:
			lanca_x = 1.3
			inclinacao = -14.0
		Estado.BLOQUEIO:
			cor = COR_BLOQUEIO
			lanca_angulo = 80.0
		Estado.ATORDOADO:
			inclinacao = 16.0
			lanca_angulo = -30.0
		Estado.ABERTO:
			cor = COR_ABERTO
			inclinacao = 26.0
			lanca_angulo = -60.0
		Estado.MORTO:
			cor = COR_NORMAL.darkened(0.5)
			inclinacao = 90.0
			lanca_angulo = -20.0
	_visual.rotation_degrees.z = move_toward(_visual.rotation_degrees.z, inclinacao, 260.0 * delta)
	_lanca.position.x = lerpf(_lanca.position.x, lanca_x, minf(22.0 * delta, 1.0))
	_lanca.rotation_degrees.z = lerpf(_lanca.rotation_degrees.z, lanca_angulo, minf(14.0 * delta, 1.0))
	_material.albedo_color = Color.WHITE if _brilho_dano > 0.0 else cor
