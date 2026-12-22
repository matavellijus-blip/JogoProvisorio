class_name Inimigo
extends CharacterBody3D
## Corpo comum a todos os inimigos. O jeito de lutar de cada tipo vem do EstiloInimigo.
## Amarelo = dá para bloquear. Vermelho vivo = golpe pesado (só parry ou esquiva).
## Branco azulado = guarda aberta: o próximo golpe é uma execução.

enum Estado { PATRULHA, PERSEGUIR, RONDAR, RECUO, AVISO, GOLPE, DESCANSO, BLOQUEIO, ATORDOADO, ABERTO, MORTO }
enum Resultado { NADA, ACERTO, PONTO_FRACO, ARMADURA, BLOQUEADO, EXECUCAO }

const COR_ABERTO := Color(0.7, 0.85, 1.0)
const COR_BLOQUEIO := Color(0.45, 0.45, 0.5)
const MASCARA_CHAO := 9
const RAIO := 0.42
const ALTURA := 1.9

@export var estilo: EstiloInimigo = preload("res://estilos/inimigos/soldado.tres")
@export var raio_patrulha := 2.5

var estado := Estado.PATRULHA
var vida := 100
var direcao := -1.0
var ataque: GolpeInimigo
## Vencido por um santo que poupa: ajoelhado, vivo e fora da luta.
var rendido := false

var _tempo_estado := 0.0
var _duracao_aviso := 0.5
var _espera_ronda := 0.6
var _tempo_de_costas := 0.0
var _ja_acertou := false
var _feriu := false
var _desequilibrado := false
var _repeticoes := 0
var _ja_leu_golpe := false
## Multiplica o avanço do próximo golpe (o revide depois de recuar vem de mais longe).
var _bote := 1.0
var _emendar := false
var _impacto := 0.0
var _brilho_dano := 0.0
var _origem := Vector3.ZERO
var _material := StandardMaterial3D.new()

@onready var _visual: Node3D = $Visual
@onready var _lanca: Node3D = $Visual/Lanca


func _ready() -> void:
	add_to_group("inimigos")
	_origem = global_position
	($Visual/Corpo as MeshInstance3D).material_override = _material
	var forma := CapsuleShape3D.new()
	forma.radius = raio()
	forma.height = ALTURA * estilo.escala
	var colisao := $Colisao as CollisionShape3D
	colisao.shape = forma
	colisao.position.y = forma.height / 2.0
	($Visual/Escudo as Node3D).visible = estilo.tem_escudo
	ataque = estilo.golpes[0]
	reviver()


func reviver() -> void:
	global_position = _origem
	velocity = Vector3.ZERO
	vida = estilo.vida
	rendido = false
	_impacto = 0.0
	_visual.rotation.z = 0.0
	_visual.scale = Vector3.ONE * estilo.escala
	_mudar_estado(Estado.PATRULHA)
	reset_physics_interpolation()


func raio() -> float:
	return RAIO * estilo.escala


func vivo() -> bool:
	return estado != Estado.MORTO


func em_combate() -> bool:
	return vivo() and estado != Estado.PATRULHA


## Fração da postura que resta (só faz sentido em quem tem postura).
func firmeza() -> float:
	return 1.0 - _impacto / estilo.postura if estilo.postura > 0.0 else 1.0


## Quanto falta para o golpe sair. Fora do aviso, é infinito.
func tempo_ate_golpe() -> float:
	return _duracao_aviso - _tempo_estado if estado == Estado.AVISO else INF


func receber_golpe(golpe: GolpeSanto, lado: float, santo: EstiloSanto) -> Resultado:
	if not vivo():
		return Resultado.NADA
	if estado == Estado.ABERTO:
		return _sofrer_execucao(lado, santo)
	var de_frente := lado != direcao
	var fraco := not de_frente or estado == Estado.DESCANSO
	if de_frente and _pode_bloquear() and randf() < estilo.chance_bloqueio:
		if not golpe.quebra_guarda:
			velocity.x = lado * 3.0
			_mudar_estado(Estado.BLOQUEIO)
			return Resultado.BLOQUEADO
		# O golpe massivo derruba a guarda; a guarda ainda absorve metade.
		_perder_vida(golpe.dano / 2.0, lado, santo)
		_reagir(golpe, lado)
		return Resultado.ACERTO
	var dano := float(golpe.dano)
	if fraco:
		dano *= santo.dano_ponto_fraco
	elif not golpe.quebra_guarda:
		dano *= 1.0 - estilo.armadura
	_perder_vida(dano, lado, santo)
	_reagir(golpe, lado)
	if fraco and santo.dano_ponto_fraco > 1.5:
		return Resultado.PONTO_FRACO
	return Resultado.ARMADURA if not fraco and estilo.armadura > 0.0 and not golpe.quebra_guarda else Resultado.ACERTO


func _pode_bloquear() -> bool:
	return estado in [Estado.PATRULHA, Estado.PERSEGUIR, Estado.RONDAR, Estado.BLOQUEIO]


func _sofrer_execucao(lado: float, santo: EstiloSanto) -> Resultado:
	_impacto = 0.0
	_perder_vida(float(estilo.dano_execucao if estilo.dano_execucao > 0 else vida), lado, santo)
	if vivo():
		velocity.x = lado * 3.0
		_mudar_estado(Estado.ATORDOADO)
	return Resultado.EXECUCAO


func _perder_vida(dano: float, lado: float, santo: EstiloSanto) -> void:
	vida = maxi(vida - roundi(dano), 0)
	_brilho_dano = 0.12
	if vida == 0:
		rendido = santo.poupa_inimigos
		velocity = Vector3(lado * (1.0 if rendido else 4.0), 1.5, 0)
		_mudar_estado(Estado.MORTO)


func _reagir(golpe: GolpeSanto, lado: float) -> void:
	if not vivo():
		return
	if estilo.postura > 0.0:
		_somar_impacto(float(golpe.dano))
		return
	velocity.x = lado * (5.0 if golpe.forte else 2.0)
	# Já preparando o golpe, ele aguenta um golpe leve e continua: trocar golpes custa caro.
	if golpe.forte or estado not in [Estado.AVISO, Estado.GOLPE]:
		_mudar_estado(Estado.ATORDOADO)


func _somar_impacto(valor: float) -> void:
	_impacto += valor
	if _impacto >= estilo.postura:
		_impacto = 0.0
		_mudar_estado(Estado.ABERTO)
		Impacto.som("parry")
		Impacto.tremer(0.4)


func _physics_process(delta: float) -> void:
	_tempo_estado += delta
	_brilho_dano -= delta
	_impacto = maxf(_impacto - 8.0 * delta, 0.0)
	velocity.y = maxf(velocity.y - 28.0 * delta, -22.0)
	var alvo := get_tree().get_first_node_in_group("jogador") as Santo
	match estado:
		Estado.PATRULHA:
			_patrulhar()
			if _ve(alvo):
				# Ao notar o santo, já se vira para ele.
				direcao = signf(alvo.global_position.x - global_position.x + 0.001)
				_mudar_estado(Estado.PERSEGUIR)
		Estado.PERSEGUIR:
			_perseguir(alvo, delta)
		Estado.RONDAR:
			_rondar(alvo, delta)
		Estado.RECUO:
			_esperar_brecha(alvo, delta)
		Estado.AVISO:
			_frear(30.0, delta)
			if alvo != null and _percebeu_golpe_lento(alvo, absf(alvo.global_position.x - global_position.x)):
				_recuar()
			elif _tempo_estado >= _duracao_aviso:
				_soltar_golpe(alvo)
		Estado.GOLPE:
			_frear(30.0 if ataque.duracao < 0.3 else 8.0, delta)
			_golpear(alvo)
			if estado == Estado.GOLPE and _tempo_estado >= ataque.duracao:
				_terminar_golpe(alvo)
		Estado.DESCANSO:
			# Quem acerta mantém a vantagem; quem erra ou é bloqueado fica exposto.
			var descanso := 0.3 if _feriu else ataque.descanso
			_esperar(descanso * (1.4 if _desequilibrado else 1.0), delta)
		Estado.BLOQUEIO:
			# Bloqueou: revida na hora.
			_frear(14.0, delta)
			if _tempo_estado >= 0.15:
				_emendar = false
				_avisar(estilo.golpes[0], 0.85)
		Estado.ATORDOADO:
			_esperar(0.5, delta)
		Estado.ABERTO:
			_esperar(estilo.tempo_aberto, delta)
		Estado.MORTO:
			_frear(9.0, delta)
	# Não deixa o inimigo vivo cair da plataforma.
	if vivo() and is_on_floor() and velocity.x != 0.0 and not _tem_chao(signf(velocity.x)):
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


func _ve(alvo: Santo) -> bool:
	if alvo == null or alvo.estado == Santo.Estado.MORTO:
		return false
	var distancia := alvo.global_position - global_position
	return absf(distancia.x) < estilo.distancia_visao and absf(distancia.y) < 2.0


func _patrulhar() -> void:
	var desvio := global_position.x - _origem.x
	if absf(desvio) > raio_patrulha:
		direcao = -signf(desvio)
	elif is_on_floor() and (is_on_wall() or not _tem_chao(direcao)):
		direcao = -direcao
	velocity.x = direcao * estilo.velocidade_patrulha


## Vira para o santo, mas não na hora: é a chance de quem passa para as costas.
func _encarar(alvo: Santo, delta: float) -> float:
	var distancia := alvo.global_position.x - global_position.x
	if distancia != 0.0 and signf(distancia) != direcao:
		_tempo_de_costas += delta
		if _tempo_de_costas >= estilo.tempo_virar:
			direcao = signf(distancia)
			_tempo_de_costas = 0.0
	else:
		_tempo_de_costas = 0.0
	return absf(distancia)


func _perseguir(alvo: Santo, delta: float) -> void:
	if not _ve(alvo):
		_mudar_estado(Estado.PATRULHA)
		return
	if _encarar(alvo, delta) <= estilo.distancia_ataque + 0.5:
		_espera_ronda = randf_range(estilo.espera_minima, estilo.espera_maxima)
		_mudar_estado(Estado.RONDAR)
		return
	if _percebeu_golpe_lento(alvo, absf(alvo.global_position.x - global_position.x)):
		_recuar()
		return
	velocity.x = direcao * estilo.velocidade_perseguicao + _afastar_dos_outros()


## Fica à distância de golpe, medindo o santo, antes de atacar.
func _rondar(alvo: Santo, delta: float) -> void:
	if not _ve(alvo) or _encarar(alvo, delta) > estilo.distancia_ataque + 1.2:
		_mudar_estado(Estado.PERSEGUIR)
		return
	var distancia := absf(alvo.global_position.x - global_position.x)
	if _percebeu_golpe_lento(alvo, distancia):
		_recuar()
		return
	velocity.x = _afastar_dos_outros()
	if distancia > estilo.distancia_ataque:
		velocity.x += direcao * 1.6
	elif distancia < estilo.distancia_minima:
		velocity.x -= direcao * minf(estilo.velocidade_perseguicao, 2.4)
	var virado := signf(alvo.global_position.x - global_position.x) == direcao
	var alcanca := distancia <= estilo.distancia_ataque and is_on_floor()
	if _tempo_estado >= _espera_ronda and virado and alcanca and _tem_vez():
		_emendar = randf() < estilo.chance_emendar
		_avisar(_sortear_golpe(), 1.0)


## Golpe lento dá para ler: quem sabe lutar salta para trás e revida no vazio.
func _percebeu_golpe_lento(alvo: Santo, distancia: float) -> bool:
	if not alvo.preparando_golpe_lento():
		_ja_leu_golpe = false
		return false
	if _ja_leu_golpe or distancia > alvo.estilo.alcance.x + raio() + 0.6:
		return false
	_ja_leu_golpe = true
	return randf() < estilo.chance_recuar


func _recuar() -> void:
	velocity.x = -direcao * 7.0
	_mudar_estado(Estado.RECUO)


## Fica fora do alcance até o golpe passar, e só então avança.
func _esperar_brecha(alvo: Santo, delta: float) -> void:
	_frear(18.0, delta)
	if _tempo_estado < 0.24 or not _ve(alvo):
		if _tempo_estado > 0.5:
			_mudar_estado(Estado.PERSEGUIR)
		return
	if alvo.golpe_perigoso() and _tempo_estado < 1.5:
		if _encarar(alvo, delta) < alvo.estilo.alcance.x + raio() + 0.8:
			velocity.x = -direcao * 2.6
		return
	_emendar = false
	_avisar(estilo.golpes[0], 0.6)
	_bote = 1.6


func _sortear_golpe() -> GolpeInimigo:
	var total := 0.0
	for golpe in estilo.golpes:
		total += golpe.frequencia
	var sorteio := randf() * total
	for golpe in estilo.golpes:
		sorteio -= golpe.frequencia
		if sorteio <= 0.0:
			return golpe
	return estilo.golpes[0]


func _avisar(golpe: GolpeInimigo, ritmo: float) -> void:
	ataque = golpe
	_bote = 1.0
	_repeticoes = golpe.repeticoes
	# Chefe ferido fica mais violento.
	if estilo.chefe and vida < estilo.vida / 2.0:
		ritmo *= 0.8
	_duracao_aviso = golpe.aviso * ritmo
	_mudar_estado(Estado.AVISO)


## Só um ataca por vez, para a luta em grupo ser dura mas justa.
func _tem_vez() -> bool:
	for outro: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if outro != self and outro.estado in [Estado.AVISO, Estado.GOLPE]:
			return false
	return true


func _afastar_dos_outros() -> float:
	var empurrao := 0.0
	for outro: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if outro == self or not outro.vivo():
			continue
		var distancia := global_position.x - outro.global_position.x
		if absf(distancia) < raio() + outro.raio() + 0.45:
			empurrao += (signf(distancia) if distancia != 0.0 else 1.0) * 2.2
	return empurrao


func _soltar_golpe(alvo: Santo) -> void:
	_ja_acertou = false
	_feriu = false
	_desequilibrado = false
	velocity.x = direcao * ataque.avanco * _bote
	_bote = 1.0
	Impacto.som("golpe", -6.0)
	_mudar_estado(Estado.GOLPE)
	if ataque.dispara_virote and alvo != null:
		_ja_acertou = true
		var virote := Virote.new()
		virote.direcao = direcao
		virote.dano = ataque.dano
		get_parent().add_child(virote)
		virote.global_position = global_position + Vector3(direcao * 0.9, 1.1, 0)


func _golpear(alvo: Santo) -> void:
	if _ja_acertou or alvo == null:
		return
	var distancia := alvo.global_position - global_position
	var frente := distancia.x * direcao
	if frente < -0.3 or frente > ataque.alcance or absf(distancia.y) > 1.4 * estilo.escala:
		return
	var resultado := alvo.receber_golpe(ataque.dano, global_position.x, ataque.pesado)
	if resultado == Santo.Resultado.IGNORADO:
		return
	_ja_acertou = true
	match resultado:
		Santo.Resultado.ACERTO:
			_feriu = true
		Santo.Resultado.ESQUIVADO:
			# Esquiva no instante exato: ele se atrapalha e expõe o ponto fraco.
			_desequilibrado = true
			_repeticoes = 0
			_emendar = false
		Santo.Resultado.APARADO:
			_repeticoes = 0
			velocity.x = -direcao * 3.0
			if estilo.postura > 0.0:
				_somar_impacto(130.0)
				if estado == Estado.GOLPE:
					_mudar_estado(Estado.DESCANSO)
			else:
				_mudar_estado(Estado.ABERTO)


func _terminar_golpe(alvo: Santo) -> void:
	if _repeticoes > 0:
		_repeticoes -= 1
		_duracao_aviso = ataque.intervalo
		_mudar_estado(Estado.AVISO)
	elif _emendar and _ve(alvo):
		_emendar = false
		_avisar(estilo.golpes[0], 0.75)
	else:
		_mudar_estado(Estado.DESCANSO)


func _tem_chao(lado: float) -> bool:
	var inicio := global_position + Vector3(lado * (raio() + 0.2), 0.3, 0)
	var consulta := PhysicsRayQueryParameters3D.create(inicio, inicio + Vector3.DOWN * 1.2, MASCARA_CHAO)
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _animar(delta: float) -> void:
	_visual.rotation.y = move_toward(_visual.rotation.y, 0.0 if direcao > 0.0 else PI, 14.0 * delta)
	var lanca_x := 0.3
	var lanca_angulo := 0.0
	var inclinacao := 0.0
	var altura := 1.0
	var cor := estilo.cor
	match estado:
		Estado.AVISO:
			cor = ataque.cor()
			lanca_x = -0.5
			lanca_angulo = ataque.angulo_arma
		Estado.GOLPE:
			lanca_x = 1.3
			inclinacao = -14.0
		Estado.BLOQUEIO:
			cor = COR_BLOQUEIO
			lanca_angulo = 80.0
		Estado.DESCANSO:
			inclinacao = -10.0 if not _desequilibrado else -30.0
		Estado.ATORDOADO:
			inclinacao = 16.0
			lanca_angulo = -30.0
		Estado.ABERTO:
			cor = COR_ABERTO
			inclinacao = 26.0
			lanca_angulo = -60.0
		Estado.MORTO:
			cor = estilo.cor.darkened(0.5)
			lanca_angulo = -85.0 if rendido else -20.0
			inclinacao = -8.0 if rendido else 90.0
			altura = 0.62 if rendido else 1.0
	_visual.rotation_degrees.z = move_toward(_visual.rotation_degrees.z, inclinacao, 260.0 * delta)
	_visual.scale.y = lerpf(_visual.scale.y, altura * estilo.escala, minf(8.0 * delta, 1.0))
	_lanca.position.x = lerpf(_lanca.position.x, lanca_x, minf(22.0 * delta, 1.0))
	_lanca.rotation_degrees.z = lerpf(_lanca.rotation_degrees.z, lanca_angulo, minf(14.0 * delta, 1.0))
	_material.albedo_color = Color.WHITE if _brilho_dano > 0.0 else cor
