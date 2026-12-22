class_name Santo
extends CharacterBody3D
## O santo que o jogador controla na fase. O jogo é 3D, mas ele só anda no plano X/Y (visão de lado).
## O que muda de um santo para outro fica no EstiloSanto; aqui fica o que todos têm em comum.
## Movimento realista e combate pesado: todo golpe é um compromisso e gasta fôlego.

signal morreu

enum Estado { NORMAL, ATAQUE, ESQUIVA, DEFESA, FERIDO, GUARDA_QUEBRADA, REBATIDO, BEIRADA, SUBINDO, ESCADA, MORTO }
enum Resultado { IGNORADO, ACERTO, BLOQUEADO, APARADO, ESQUIVADO }

const CAMADA_CENARIO := 1
const CAMADA_INIMIGOS := 4
const ANGULO_DESCANSO := -35.0
const ANGULO_DEFESA := 78.0

## Estilo de luta do santo. Trocar o estilo durante a fase usa trocar_estilo().
@export var estilo: EstiloSanto = preload("res://estilos/santos/padrao.tres")

@export_group("Movimento")
@export var velocidade_defendendo := 1.6
@export var aceleracao := 42.0
@export var freio := 55.0
@export var aceleracao_ar := 14.0
@export var velocidade_escada := 2.6

@export_group("Pulo")
@export var altura_pulo := 1.2
@export var tempo_ate_topo := 0.31
@export var gravidade_queda := 1.25
@export var queda_maxima := 22.0
@export var tolerancia_beirada := 0.08
@export var memoria_botao := 0.16
## Quedas maiores que isto machucam.
@export var queda_segura := 4.6
@export var dano_por_metro := 25.0

@export_group("Combate")
@export var espera_folego := 0.55
@export var custo_pulo := 10.0
## A partir desta distância ele passa a encarar o inimigo e a recuar sem virar as costas.
@export var distancia_duelo := 3.6

var estado := Estado.NORMAL
var vida := 100
var folego := 100.0
var exausto := false
var direcao := 1.0

var _tempo_estado := 0.0
var _tempo_beirada := 0.0
var _memoria_pulo := 0.0
var _memoria_ataque := 0.0
var _memoria_esquiva := 0.0
var _memoria_baixo := 0.0
var _espera_folego := 0.0
var _invencivel := 0.0
var _espera_beirada := 0.0
## Tempo desde o último aperto do botão de defesa (para o parry).
var _desde_defesa := 9.0
var _golpe := 0
var _som_do_golpe := false
var _atingidos: Array[Node] = []
var _lado_esquiva := 1.0
var _estava_no_chao := true
var _pico_da_queda := 0.0
var _escada: Escada
var _alvo_subida := Vector3.ZERO
var _inicio_subida := Vector3.ZERO
var _distancia_passo := 0.0
var _descendo: Plataforma
var _tempo_descendo := 0.0

@onready var _visual: Node3D = $Visual
@onready var _corpo: MeshInstance3D = $Visual/Corpo
@onready var _espada: Node3D = $Visual/Espada
@onready var _rastro: MeshInstance3D = $Visual/Rastro


func _ready() -> void:
	add_to_group("jogador")
	trocar_estilo(estilo)
	_rastro.visible = false
	_pico_da_queda = global_position.y
	_espada.rotation_degrees.z = ANGULO_DESCANSO


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pular"):
		_memoria_pulo = memoria_botao
	elif evento.is_action_pressed("atacar"):
		_memoria_ataque = memoria_botao + 0.1
	elif evento.is_action_pressed("esquivar"):
		_memoria_esquiva = memoria_botao
	elif evento.is_action_pressed("baixo"):
		_memoria_baixo = memoria_botao
	elif evento.is_action_pressed("defender") and not evento.is_echo():
		# Apertar sem parar não vale: o parry exige um toque no momento certo.
		if _desde_defesa > 0.4:
			_desde_defesa = 0.0


func _physics_process(delta: float) -> void:
	_contar_tempos(delta)
	_atualizar_plataformas(delta)
	match estado:
		Estado.NORMAL:
			_mover(delta)
			_aplicar_gravidade(delta)
			_tentar_acoes()
		Estado.DEFESA:
			_processar_defesa(delta)
		Estado.ATAQUE:
			_processar_ataque(delta)
		Estado.ESQUIVA:
			_processar_esquiva(delta)
		Estado.FERIDO:
			_parado(delta, 0.45)
		Estado.GUARDA_QUEBRADA:
			_parado(delta, 1.0)
		Estado.REBATIDO:
			_parado(delta, 0.34)
		Estado.BEIRADA:
			_processar_beirada()
		Estado.SUBINDO:
			_processar_subida()
		Estado.ESCADA:
			_processar_escada(delta)
		Estado.MORTO:
			_aplicar_gravidade(delta)
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = 0.0
	if estado not in [Estado.BEIRADA, Estado.SUBINDO, Estado.ESCADA]:
		_nao_atravessar_inimigos()
		move_and_slide()
		_verificar_chao()
	position.z = 0.0
	_animar(delta)


## Chamado pelo inimigo no momento do golpe. Diz ao inimigo o que aconteceu.
func receber_golpe(dano: int, origem_x: float, pesado: bool) -> Resultado:
	if estado == Estado.ESQUIVA and _invencivel > 0.0 and estilo.esquiva_abre_guarda:
		Impacto.som("golpe", -2.0)
		Impacto.camera_lenta(0.35, 0.18)
		folego = minf(folego + 20.0, estilo.folego)
		return Resultado.ESQUIVADO
	if estado == Estado.MORTO or _invencivel > 0.0:
		return Resultado.IGNORADO
	var lado := signf(origem_x - global_position.x)
	var de_frente := lado == direcao or lado == 0.0
	if estado == Estado.DEFESA and de_frente:
		var ponto := global_position + Vector3(direcao * 0.6, 1.1, 0.4)
		if _desde_defesa <= estilo.janela_parry:
			Impacto.som("parry")
			Impacto.espirrar(ponto, Impacto.FAISCA, 26, direcao)
			Impacto.congelar(0.14)
			Impacto.tremer(0.2)
			folego = minf(folego + 25.0, estilo.folego)
			return Resultado.APARADO
		if not pesado:
			Impacto.som("bloqueio")
			Impacto.espirrar(ponto, Impacto.FAISCA, 10, -direcao)
			Impacto.congelar(0.06)
			Impacto.tremer(0.18)
			velocity.x = -direcao * 4.5
			_gastar(estilo.custo_bloqueio)
			if folego <= 0.0:
				_mudar_estado(Estado.GUARDA_QUEBRADA)
			return Resultado.BLOQUEADO
	# A firmeza dura até o golpe sair; errar e ser atingido na volta interrompe.
	var firme := estilo.firme_ao_atacar and golpe_perigoso() and not pesado
	# Firme, mas de peito aberto: aguentar o golpe custa mais vida.
	_ferir(roundi(dano * 1.15) if firme else dano, -lado if lado != 0.0 else -direcao, firme)
	return Resultado.ACERTO


## Um golpe com preparo longo pode ser lido (e evitado) pelos inimigos.
func preparando_golpe_lento() -> bool:
	if estado != Estado.ATAQUE:
		return false
	var preparo := estilo.golpes[_golpe].preparo
	return preparo > 0.3 and _tempo_estado < preparo


## Verdadeiro enquanto a arma ainda vai atingir alguém. Depois disso, ele está exposto.
func golpe_perigoso() -> bool:
	if estado != Estado.ATAQUE:
		return false
	return _tempo_estado < estilo.golpes[_golpe].preparo + estilo.golpes[_golpe].ativo


func trocar_estilo(novo: EstiloSanto) -> void:
	estilo = novo
	vida = estilo.vida
	folego = estilo.folego
	exausto = false
	var material := StandardMaterial3D.new()
	material.albedo_color = estilo.cor
	_corpo.material_override = material
	_espada.scale = Vector3.ONE * estilo.tamanho_arma
	var area := estilo.alcance.x / 1.9
	_rastro.scale = Vector3(area, area, 1.0)
	_rastro.position.x = 1.15 * area
	if estado != Estado.MORTO:
		_mudar_estado(Estado.NORMAL)


func curar_tudo() -> void:
	vida = estilo.vida


func reaparecer(ponto: Vector3) -> void:
	global_position = ponto
	velocity = Vector3.ZERO
	vida = estilo.vida
	folego = estilo.folego
	exausto = false
	_invencivel = 0.5
	_memoria_pulo = 0.0
	_memoria_ataque = 0.0
	_memoria_esquiva = 0.0
	_pico_da_queda = ponto.y
	_mudar_estado(Estado.NORMAL)
	reset_physics_interpolation()


func _ferir(dano: int, lado: float, firme := false) -> void:
	vida = maxi(vida - dano, 0)
	_invencivel = 0.55
	if not firme or vida == 0:
		velocity = Vector3(lado * 4.5, 1.5, 0)
	Impacto.som("acerto")
	Impacto.espirrar(global_position + Vector3(0, 1.1, 0.4), Impacto.SANGUE, 30, lado)
	Impacto.tremer(0.4)
	if vida == 0:
		Impacto.camera_lenta(0.25, 0.7)
		Impacto.aproximar_camera(1.0)
		_mudar_estado(Estado.MORTO)
		morreu.emit()
	else:
		Impacto.congelar(0.12)
		if not firme:
			_mudar_estado(Estado.FERIDO)


func _contar_tempos(delta: float) -> void:
	_tempo_estado += delta
	_desde_defesa += delta
	_memoria_pulo -= delta
	_memoria_ataque -= delta
	_memoria_esquiva -= delta
	_memoria_baixo -= delta
	_invencivel -= delta
	_tempo_beirada -= delta
	_espera_beirada -= delta
	_espera_folego -= delta
	if _espera_folego <= 0.0 and estado != Estado.MORTO:
		var taxa := estilo.recuperacao_folego * (0.4 if estado == Estado.DEFESA else 1.0)
		folego = minf(folego + taxa * delta, estilo.folego)
		if folego >= 30.0:
			exausto = false


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0
	_rastro.visible = false


func _gastar(custo: float) -> void:
	folego = maxf(folego - custo, 0.0)
	_espera_folego = espera_folego
	if folego == 0.0:
		exausto = true


func _eixo() -> float:
	var eixo := Input.get_axis("esquerda", "direita")
	return eixo if absf(eixo) > 0.2 else 0.0


# --- Movimento ---


func _mover(delta: float) -> void:
	var eixo := _eixo()
	var alvo := _inimigo_em_duelo(eixo)
	var maxima := estilo.velocidade
	if is_on_floor() and alvo != null:
		direcao = signf(alvo.global_position.x - global_position.x)
		if eixo != 0.0 and signf(eixo) != direcao:
			maxima = estilo.velocidade_recuando
	elif eixo != 0.0 and is_on_floor():
		direcao = signf(eixo)
	_andar(eixo, maxima, delta)


func _andar(eixo: float, maxima: float, delta: float) -> void:
	var taxa := aceleracao_ar
	if is_on_floor():
		taxa = aceleracao if eixo != 0.0 else freio
	velocity.x = move_toward(velocity.x, eixo * maxima, taxa * delta)


## Inimigo que o santo encara. Com um de cada lado, vale o lado para onde o jogador aponta.
func _inimigo_em_duelo(eixo: float) -> Inimigo:
	var escolhido: Inimigo = null
	var menor := distancia_duelo
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if not inimigo.em_combate():
			continue
		var distancia := inimigo.global_position - global_position
		if absf(distancia.y) > 1.5 or absf(distancia.x) > distancia_duelo or distancia.x == 0.0:
			continue
		var peso := absf(distancia.x)
		if eixo != 0.0 and signf(distancia.x) == signf(eixo):
			peso -= distancia_duelo
		if peso < menor:
			menor = peso
			escolhido = inimigo
	return escolhido


## Corpos ocupam espaço. Só a esquiva passa por um inimigo.
func _nao_atravessar_inimigos() -> void:
	if estado == Estado.ESQUIVA:
		return
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := inimigo.global_position - global_position
		if not inimigo.vivo() or absf(distancia.y) > 1.5 or absf(distancia.x) > 0.43 + inimigo.raio():
			continue
		if distancia.x * velocity.x > 0.0:
			velocity.x = 0.0


func _aplicar_gravidade(delta: float) -> void:
	var gravidade := 2.0 * altura_pulo / (tempo_ate_topo * tempo_ate_topo)
	if velocity.y < 0.0:
		gravidade *= gravidade_queda
	velocity.y = maxf(velocity.y - gravidade * delta, -queda_maxima)


func _parado(delta: float, duracao: float) -> void:
	_aplicar_gravidade(delta)
	velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
	if _tempo_estado >= duracao:
		_mudar_estado(Estado.NORMAL)


func _tentar_acoes() -> void:
	if _tentar_escada():
		return
	if not is_on_floor():
		if _tempo_beirada > 0.0:
			_tentar_pulo()
		_tentar_beirada()
		return
	if _memoria_baixo > 0.0 and _descer_plataforma():
		return
	if _tentar_esquiva():
		return
	if _memoria_ataque > 0.0 and not exausto:
		_iniciar_golpe(0)
	elif Input.is_action_pressed("defender"):
		_mudar_estado(Estado.DEFESA)
	else:
		_tentar_pulo()


func _tentar_pulo() -> void:
	if _memoria_pulo <= 0.0 or _tempo_beirada <= 0.0 or exausto:
		return
	_memoria_pulo = 0.0
	_tempo_beirada = 0.0
	_gastar(custo_pulo)
	velocity.y = 2.0 * altura_pulo / tempo_ate_topo


func _verificar_chao() -> void:
	var no_chao := is_on_floor()
	if no_chao:
		_tempo_beirada = tolerancia_beirada
		if not _estava_no_chao:
			_aterrissar()
		_pico_da_queda = global_position.y
		_distancia_passo += absf(velocity.x) * get_physics_process_delta_time()
		if _distancia_passo > 1.7:
			_distancia_passo = 0.0
			Impacto.som("passo", -14.0)
	else:
		_pico_da_queda = maxf(_pico_da_queda, global_position.y)
	_estava_no_chao = no_chao


func _aterrissar() -> void:
	var queda := _pico_da_queda - global_position.y
	_visual.scale = Vector3(1.12, 0.86, 1.12)
	Impacto.som("passo", -6.0)
	if queda > queda_segura and estado != Estado.MORTO:
		_ferir(int((queda - queda_segura) * dano_por_metro) + 15, -direcao)


# --- Beiradas, escadas e plataformas ---


func _tentar_beirada() -> void:
	if _espera_beirada > 0.0 or velocity.y > 2.5:
		return
	var lado := signf(_eixo())
	if lado == 0.0:
		return
	var espaco := get_world_3d().direct_space_state
	var peito := global_position + Vector3(0, 1.2, 0)
	var parede := espaco.intersect_ray(
		PhysicsRayQueryParameters3D.create(peito, peito + Vector3(lado * 0.65, 0, 0), CAMADA_CENARIO)
	)
	if parede.is_empty():
		return
	var parede_x: float = parede["position"].x
	var acima := Vector3(parede_x + lado * 0.15, global_position.y + 2.25, 0)
	var topo := espaco.intersect_ray(
		PhysicsRayQueryParameters3D.create(acima, acima + Vector3(0, -0.8, 0), CAMADA_CENARIO)
	)
	if topo.is_empty():
		return
	var topo_y: float = topo["position"].y
	direcao = lado
	velocity = Vector3.ZERO
	global_position = Vector3(parede_x - lado * 0.4, topo_y - 1.75, 0)
	_alvo_subida = Vector3(parede_x + lado * 0.45, topo_y + 0.02, 0)
	_memoria_pulo = 0.0
	_mudar_estado(Estado.BEIRADA)


func _processar_beirada() -> void:
	velocity = Vector3.ZERO
	_pico_da_queda = global_position.y
	if _memoria_baixo > 0.0:
		_memoria_baixo = 0.0
		_espera_beirada = 0.4
		_mudar_estado(Estado.NORMAL)
	elif _tempo_estado > 0.15 and (_memoria_pulo > 0.0 or Input.is_action_pressed("cima")):
		_memoria_pulo = 0.0
		_inicio_subida = global_position
		_mudar_estado(Estado.SUBINDO)


func _processar_subida() -> void:
	# Primeiro ergue o corpo, depois passa para cima da beirada.
	var avanco := _tempo_estado / 0.6
	var subida := clampf(avanco / 0.7, 0.0, 1.0)
	var passo := clampf((avanco - 0.7) / 0.3, 0.0, 1.0)
	global_position.y = lerpf(_inicio_subida.y, _alvo_subida.y, subida)
	global_position.x = lerpf(_inicio_subida.x, _alvo_subida.x, passo)
	_pico_da_queda = global_position.y
	if avanco >= 1.0:
		_mudar_estado(Estado.NORMAL)


func _tentar_escada() -> bool:
	var subir := Input.is_action_pressed("cima")
	var descer := Input.is_action_pressed("baixo")
	if subir == descer:
		return false
	for escada: Escada in get_tree().get_nodes_in_group("escadas"):
		if not escada.alcanca(global_position):
			continue
		var altura := global_position.y - escada.global_position.y
		if subir and altura > escada.altura - 0.2 or descer and altura < 0.2:
			continue
		_escada = escada
		velocity = Vector3.ZERO
		_mudar_estado(Estado.ESCADA)
		return true
	return false


func _processar_escada(delta: float) -> void:
	velocity = Vector3.ZERO
	_pico_da_queda = global_position.y
	global_position.x = move_toward(global_position.x, _escada.global_position.x, 4.0 * delta)
	global_position.y += Input.get_axis("baixo", "cima") * velocidade_escada * delta
	if global_position.y >= _escada.topo():
		global_position.y = _escada.topo() + 0.02
		_mudar_estado(Estado.NORMAL)
	elif global_position.y <= _escada.global_position.y:
		global_position.y = _escada.global_position.y + 0.02
		_mudar_estado(Estado.NORMAL)
	elif _memoria_pulo > 0.0:
		_memoria_pulo = 0.0
		_mudar_estado(Estado.NORMAL)


func _descer_plataforma() -> bool:
	for i in get_slide_collision_count():
		var plataforma := get_slide_collision(i).get_collider() as Plataforma
		if plataforma != null:
			_memoria_baixo = 0.0
			_descendo = plataforma
			_tempo_descendo = 0.35
			add_collision_exception_with(plataforma)
			return true
	return false


## Plataforma só é sólida quando os pés estão acima dela.
func _atualizar_plataformas(delta: float) -> void:
	_tempo_descendo -= delta
	if _tempo_descendo <= 0.0:
		_descendo = null
	for plataforma: Plataforma in get_tree().get_nodes_in_group("plataformas"):
		if plataforma == _descendo or global_position.y < plataforma.global_position.y - 0.06:
			add_collision_exception_with(plataforma)
		else:
			remove_collision_exception_with(plataforma)


# --- Combate ---


func _processar_defesa(delta: float) -> void:
	_aplicar_gravidade(delta)
	var alvo := _inimigo_em_duelo(0.0)
	if alvo != null:
		direcao = signf(alvo.global_position.x - global_position.x)
	_andar(_eixo(), velocidade_defendendo, delta)
	if _tentar_esquiva():
		return
	# Um toque rápido ainda mantém a guarda durante toda a janela do parry.
	var segurando := Input.is_action_pressed("defender") or _tempo_estado < estilo.janela_parry
	if not segurando or not is_on_floor():
		_mudar_estado(Estado.NORMAL)
	elif _memoria_ataque > 0.0 and not exausto:
		_iniciar_golpe(0)


func _tentar_esquiva() -> bool:
	if _memoria_esquiva <= 0.0 or exausto or not is_on_floor():
		return false
	_memoria_esquiva = 0.0
	_gastar(estilo.custo_esquiva)
	# Sem direção, é um passo para trás.
	var eixo := _eixo()
	_lado_esquiva = signf(eixo) if eixo != 0.0 else -direcao
	Impacto.som("passo", -4.0)
	_mudar_estado(Estado.ESQUIVA)
	return true


func _processar_esquiva(delta: float) -> void:
	_aplicar_gravidade(delta)
	var avanco := _tempo_estado / estilo.duracao_esquiva
	# Rápida no começo e pesada no fim; só o começo protege.
	velocity.x = _lado_esquiva * (estilo.distancia_esquiva / estilo.duracao_esquiva) * lerpf(1.7, 0.3, avanco)
	if avanco < 0.65:
		_invencivel = maxf(_invencivel, delta * 1.5)
	if avanco >= 1.0:
		_mudar_estado(Estado.NORMAL)


func _iniciar_golpe(indice: int) -> void:
	_golpe = indice
	_memoria_ataque = 0.0
	_som_do_golpe = false
	_atingidos.clear()
	_gastar(estilo.custo_golpe)
	_mudar_estado(Estado.ATAQUE)


func _processar_ataque(delta: float) -> void:
	var golpe := estilo.golpes[_golpe]
	var inicio := golpe.preparo
	var fim_ativo := inicio + golpe.ativo
	var fim := fim_ativo + golpe.fim
	_aplicar_gravidade(delta)
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	if _tempo_estado >= inicio and not _som_do_golpe:
		_som_do_golpe = true
		Impacto.som("golpe", -4.0)
		velocity.x = direcao * golpe.avanco
	var ativo := _tempo_estado >= inicio and _tempo_estado < fim_ativo
	_rastro.visible = ativo
	if ativo:
		_acertar_inimigos(golpe)
	if estado != Estado.ATAQUE:
		return
	# Sem cancelamento: depois de começar, o golpe vai até o fim.
	if _tempo_estado >= fim_ativo + minf(0.1, golpe.fim * 0.5) and _memoria_ataque > 0.0 and not exausto and _golpe + 1 < estilo.golpes.size():
		_iniciar_golpe(_golpe + 1)
	elif _tempo_estado >= fim:
		_mudar_estado(Estado.NORMAL)


func _acertar_inimigos(golpe: GolpeSanto) -> void:
	var forma := BoxShape3D.new()
	forma.size = estilo.alcance
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.collision_mask = CAMADA_INIMIGOS
	consulta.transform.origin = global_position + Vector3(direcao * estilo.alcance.x * 0.5, 0.95, 0)
	for resultado in get_world_3d().direct_space_state.intersect_shape(consulta):
		var alvo := resultado["collider"] as Inimigo
		if alvo == null or alvo in _atingidos:
			continue
		_atingidos.append(alvo)
		_resolver_golpe(alvo, golpe)


func _resolver_golpe(alvo: Inimigo, golpe: GolpeSanto) -> void:
	var ponto := alvo.global_position + Vector3(-direcao * 0.3, 1.2, 0.4)
	match alvo.receber_golpe(golpe, direcao, estilo):
		Inimigo.Resultado.EXECUCAO:
			_invencivel = 0.9
			Impacto.som("execucao")
			_marcar_golpe(ponto, 90)
			Impacto.camera_lenta(0.2, 0.55)
			Impacto.aproximar_camera(0.8)
			Impacto.tremer(0.5)
		Inimigo.Resultado.PONTO_FRACO:
			Impacto.som("acerto", 2.0)
			_marcar_golpe(ponto, 46)
			Impacto.congelar(0.12)
			Impacto.tremer(0.3)
		Inimigo.Resultado.ACERTO:
			# O peso sentido acompanha o dano do golpe.
			var peso := clampf(golpe.dano / 60.0, 0.25, 2.0)
			Impacto.som("acerto", linear_to_db(clampf(peso, 0.5, 1.3)))
			_marcar_golpe(ponto, int(30 * peso))
			Impacto.congelar(0.05 + 0.07 * peso)
			Impacto.tremer(0.1 + 0.2 * peso)
		Inimigo.Resultado.ARMADURA:
			Impacto.som("bloqueio", -5.0)
			Impacto.espirrar(ponto, Impacto.FAISCA, 6, -direcao)
			Impacto.congelar(0.03)
		Inimigo.Resultado.BLOQUEADO:
			Impacto.som("bloqueio")
			Impacto.espirrar(ponto, Impacto.FAISCA, 10, -direcao)
			Impacto.congelar(0.05)
			velocity.x = -direcao * 3.0
			_gastar(8.0)
			# Golpe na guarda do inimigo rebate a arma e deixa o santo exposto.
			_mudar_estado(Estado.REBATIDO)


## Quem poupa os inimigos quase não derrama sangue.
func _marcar_golpe(ponto: Vector3, quantidade: int) -> void:
	if estilo.poupa_inimigos:
		Impacto.espirrar(ponto, Impacto.FAISCA, quantidade / 3 + 4, direcao)
		Impacto.espirrar(ponto, Impacto.SANGUE, quantidade / 6 + 2, direcao)
	else:
		Impacto.espirrar(ponto, Impacto.SANGUE, quantidade, direcao)


func _animar(delta: float) -> void:
	_visual.scale = _visual.scale.lerp(Vector3.ONE, minf(12.0 * delta, 1.0))
	_visual.rotation.y = move_toward(_visual.rotation.y, 0.0 if direcao > 0.0 else PI, 18.0 * delta)
	var inclinacao := 0.0
	var angulo := ANGULO_DESCANSO
	match estado:
		Estado.MORTO:
			inclinacao = 90.0
		Estado.ESQUIVA:
			inclinacao = -22.0 * _lado_esquiva * direcao
		Estado.FERIDO, Estado.REBATIDO:
			inclinacao = 18.0
		Estado.GUARDA_QUEBRADA:
			inclinacao = 28.0
			angulo = -80.0
		Estado.DEFESA:
			angulo = ANGULO_DEFESA
		Estado.BEIRADA, Estado.SUBINDO, Estado.ESCADA:
			angulo = -90.0
	_visual.rotation_degrees.z = move_toward(_visual.rotation_degrees.z, inclinacao, 320.0 * delta)
	_corpo.visible = _invencivel <= 0.0 or estado != Estado.NORMAL or fmod(_invencivel, 0.16) < 0.09
	if estado == Estado.ATAQUE:
		_animar_golpe(delta)
	else:
		_espada.rotation_degrees.z = lerpf(_espada.rotation_degrees.z, angulo, minf(18.0 * delta, 1.0))


func _animar_golpe(delta: float) -> void:
	var golpe := estilo.golpes[_golpe]
	var preparo := golpe.preparo
	if _tempo_estado < preparo:
		# Ergue a espada: é o peso antes do golpe.
		_espada.rotation_degrees.z = lerpf(_espada.rotation_degrees.z, golpe.angulo_inicial, minf(16.0 * delta, 1.0))
	else:
		var avanco := clampf((_tempo_estado - preparo) / golpe.ativo, 0.0, 1.0)
		_espada.rotation_degrees.z = lerpf(golpe.angulo_inicial, golpe.angulo_final, avanco)
