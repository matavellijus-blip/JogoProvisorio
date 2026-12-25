class_name Santo
extends CharacterBody3D
## O santo que o jogador controla na fase. O jogo é 3D, mas ele só anda no plano X/Y (visão de lado).
## O que muda de um santo para outro fica no EstiloSanto; aqui fica o que todos têm em comum.
## Movimento realista e combate pesado: todo golpe é um compromisso e gasta fôlego.

signal morreu
## Um golpe terminou a parte ativa. "acertou" diz se pegou em alguém ou em um alvo de treino.
signal golpeou(golpe: GolpeSanto, indice: int, acertou: bool)
## O que aconteceu com um golpe que veio contra ele.
signal recebeu(resultado: Resultado)
signal agarrou(alvo: Inimigo)
signal chegou

enum Estado { NORMAL, ATAQUE, ESQUIVA, DEFESA, FERIDO, GUARDA_QUEBRADA, REBATIDO, BEIRADA, SUBINDO, ESCADA, AGARRANDO, MORTO }
enum Resultado { IGNORADO, ACERTO, BLOQUEADO, APARADO, ESQUIVADO }

const CAMADA_CENARIO := 1
const CAMADA_INIMIGOS := 4
const ANGULO_DESCANSO := -35.0
const ANGULO_DEFESA := 78.0
## Índice que o golpe de escudo usa no lugar da posição no combo.
const GOLPE_DE_ESCUDO := -1
## Os golpes de situação ficam fora do combo, a partir daqui.
enum Situacao { BAIXO = 10, CARREGADO, DA_GUARDA, DA_ESQUIVA, POMO }
## Quanto ele consegue ficar com o golpe armado, e o tempo depois da esquiva em que o contra-ataque vale.
const CARGA_MAXIMA := 0.9
const TEMPO_DO_CONTRAGOLPE := 0.3
## Dali para dentro não há espaço para o escudo: vai o pomo.
const DISTANCIA_DO_POMO := 1.6
const DISTANCIA_DO_CORTE := 1.25
const TEMPO_AGARRANDO := 2.0

## Estilo de luta do santo. Trocar o estilo durante a fase usa trocar_estilo().
@export var estilo: EstiloSanto = preload("res://estilos/santos/padrao.tres")

@export_group("Movimento")
@export var velocidade_defendendo := 1.6
@export var aceleracao := 42.0
@export var freio := 55.0
@export var aceleracao_ar := 14.0
@export var velocidade_escada := 2.6
## Andando com "baixo" apertado: quase não faz barulho.
@export var velocidade_furtiva := 1.5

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
## Desligado, o roteiro da cena conduz o santo com ir_ate(), comandar() e defender().
var no_controle := true
## Ações que a cena ainda não liberou, como "golpe_escudo" antes da lição.
var travadas: Array[String] = []
## Desligado, o botão de atacar só faz o combo (as primeiras lições).
var golpes_de_situacao := true
## Menor que 1, os golpes saem em câmera lenta (para demonstrar).
var ritmo := 1.0
## Encolhido atrás de um pedestal: o que é atirado de longe não o acerta. Quem decide é a cena.
var abrigado := false

var _destino := INF
var _passo_do_roteiro := 0.0
var _prazo := 0.0
## Derrubado na luta: ao voltar, ele se levanta sozinho.
var _caiu := false
var _defesa_do_roteiro := false
## Só no roteiro: anda agachado, sem barulho.
var furtivo_do_roteiro := false
var _memoria_escudo := 0.0
var _agarrado: Inimigo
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
var _avisou_golpe := false
var _bateu_a_borda := false
var _carga := 0.0
## O botão não foi solto desde o começo do golpe. Quem aperta várias vezes quer o combo, e não a carga.
var _sem_soltar := false
var _desde_esquiva := 9.0
var _atingidos: Array[Node] = []
var _lado_esquiva := 1.0
var _estava_no_chao := true
var _pico_da_queda := 0.0
## Quanto os joelhos ainda dobram depois de cair de um lugar alto.
var _pouso := 0.0
## Quanto o corpo pende ao arrancar (positivo) ou frear, em graus.
var _embalo := 0.0
var _velocidade_antes := 0.0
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
## Corpo articulado, nas cenas que já têm um. Copia a pose do santo de blocos.
@onready var boneco: Combatente = get_node_or_null("Visual/Boneco")


func _enter_tree() -> void:
	if has_node("Visual/Boneco"):
		($Visual/Boneco as Boneco).quem_anda = self


func _ready() -> void:
	add_to_group("jogador")
	trocar_estilo(estilo)
	_rastro.visible = false
	_pico_da_queda = global_position.y
	_espada.rotation_degrees.z = ANGULO_DESCANSO
	if boneco != null:
		boneco.pisou.connect(_soar_passo)


func _unhandled_input(evento: InputEvent) -> void:
	if not no_controle or evento.is_echo():
		return
	for acao: String in ["pular", "atacar", "esquivar", "baixo", "defender", "golpe_escudo"]:
		if evento.is_action_pressed(acao) and acao not in travadas:
			comandar(acao)
			return


## Aperta um botão pelo santo. O jogador e o roteiro passam por aqui.
func comandar(acao: String) -> void:
	match acao:
		"pular":
			_memoria_pulo = memoria_botao
		"atacar":
			_memoria_ataque = memoria_botao + 0.1
		"esquivar":
			_memoria_esquiva = memoria_botao
		"baixo":
			_memoria_baixo = memoria_botao
		"golpe_escudo":
			_memoria_escudo = memoria_botao + 0.1
		"defender":
			# Apertar sem parar não vale: o parry exige um toque no momento certo.
			if _desde_defesa > 0.4:
				_desde_defesa = 0.0


## Só no roteiro: segura ou solta a guarda.
func defender(sim: bool) -> void:
	if sim and not _defesa_do_roteiro:
		comandar("defender")
	_defesa_do_roteiro = sim


## Só no roteiro: anda até x e para, virado para onde andou.
## Se algo o prender no caminho, é levado até lá, para a cena nunca travar.
func ir_ate(x: float, velocidade: float) -> void:
	_destino = x
	_passo_do_roteiro = velocidade
	_prazo = absf(x - global_position.x) / velocidade * 1.5 + 1.5
	await chegou


func tirar_controle() -> void:
	no_controle = false
	furtivo_do_roteiro = false
	_destino = INF
	_defesa_do_roteiro = false
	_esquecer_botoes()


func dar_controle() -> void:
	no_controle = true
	_destino = INF
	_defesa_do_roteiro = false
	_esquecer_botoes()


## Distância em metros em que um guarda distraído ouve o santo.
func barulho() -> float:
	if estado == Estado.AGARRANDO:
		return 0.0
	if estado not in [Estado.NORMAL, Estado.DEFESA] or not is_on_floor():
		return 6.0
	return 5.0 if absf(velocity.x) > velocidade_furtiva + 0.3 else 0.0


## Posição no combo (0, 1, 2), GOLPE_DE_ESCUDO, uma Situacao, ou -2 se ele não está golpeando.
func golpe_em_curso() -> int:
	return _golpe if estado == Estado.ATAQUE else -2


## O movimento de corpo inteiro que ele está fazendo, ou "" se não há um.
func movimento() -> String:
	return _golpe_atual().movimento if estado == Estado.ATAQUE else ""


## 0 a 1 no preparo, 1 a 2 no corte, 2 a 3 na volta.
func momento_do_golpe() -> float:
	if estado != Estado.ATAQUE:
		return 3.0
	var golpe := _golpe_atual()
	if _tempo_estado < golpe.preparo:
		return _tempo_estado / golpe.preparo
	if _tempo_estado < golpe.preparo + golpe.ativo:
		return 1.0 + (_tempo_estado - golpe.preparo) / golpe.ativo
	return minf(2.0 + (_tempo_estado - golpe.preparo - golpe.ativo) / golpe.fim, 3.0)


## Com o golpe armado, à espera de soltar o botão.
func carregando() -> bool:
	return estado == Estado.ATAQUE and _golpe == Situacao.CARREGADO and _carga > 0.0


## Ângulo da espada em graus: 0 para a frente, 90 para cima.
func angulo_da_arma() -> float:
	return _espada.rotation_degrees.z


## 0 = escudo ao lado, 1 = guarda alta, 2 = golpe de escudo esticado.
func guarda_do_escudo() -> float:
	if estado == Estado.DEFESA:
		return 1.0
	if estado == Estado.ATAQUE and _golpe == GOLPE_DE_ESCUDO:
		return 0.6 if _tempo_estado < estilo.golpe_escudo.preparo else 2.0
	return 0.35 if estado == Estado.ATAQUE else 0.0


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
		Estado.AGARRANDO:
			_processar_agarrao(delta)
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
	var resultado := _resolver_golpe_recebido(dano, origem_x, pesado)
	recebeu.emit(resultado)
	return resultado


func _resolver_golpe_recebido(dano: int, origem_x: float, pesado: bool) -> Resultado:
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
			if estilo.arma_de_treino:
				Impacto.som("madeira", 2.0)
			Impacto.espirrar(ponto, Impacto.FAISCA, 26, direcao)
			Impacto.congelar(0.14)
			Impacto.tremer(0.2)
			_abalar(-0.5)
			folego = minf(folego + 25.0, estilo.folego)
			return Resultado.APARADO
		if not pesado:
			Impacto.som("madeira" if estilo.arma_de_treino else "bloqueio")
			Impacto.espirrar(ponto, Impacto.FAISCA, 10, -direcao)
			Impacto.congelar(0.06)
			Impacto.tremer(0.18)
			velocity.x = -direcao * 4.5
			_abalar(0.7)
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
	var preparo := _golpe_atual().preparo
	return preparo > 0.3 and _tempo_estado < preparo


## Verdadeiro enquanto a arma ainda vai atingir alguém. Depois disso, ele está exposto.
func golpe_perigoso() -> bool:
	if estado != Estado.ATAQUE:
		return false
	return _tempo_estado < _golpe_atual().preparo + _golpe_atual().ativo


func _golpe_atual() -> GolpeSanto:
	match _golpe:
		GOLPE_DE_ESCUDO:
			return estilo.golpe_escudo
		Situacao.BAIXO:
			return estilo.golpe_baixo
		Situacao.CARREGADO:
			return estilo.golpe_carregado
		Situacao.DA_GUARDA:
			return estilo.golpe_da_guarda
		Situacao.DA_ESQUIVA:
			return estilo.golpe_da_esquiva
		Situacao.POMO:
			return estilo.golpe_pomo
	return estilo.golpes[_golpe]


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
	# Quem ia a pé para outro lugar não continua a caminhada depois de mudar de cena.
	if _destino != INF:
		_destino = INF
		chegou.emit()
	global_position = ponto
	velocity = Vector3.ZERO
	vida = estilo.vida
	folego = estilo.folego
	exausto = false
	_invencivel = 0.5
	_esquecer_botoes()
	_pico_da_queda = ponto.y
	_mudar_estado(Estado.NORMAL)
	reset_physics_interpolation()


func _esquecer_botoes() -> void:
	_memoria_pulo = 0.0
	_memoria_ataque = 0.0
	_memoria_esquiva = 0.0
	_memoria_escudo = 0.0
	_memoria_baixo = 0.0


func _ferir(dano: int, lado: float, firme := false) -> void:
	vida = maxi(vida - dano, 0)
	_invencivel = 0.55
	if not firme or vida == 0:
		velocity = Vector3(lado * 4.5, 1.5, 0)
	Impacto.som("madeira" if estilo.arma_de_treino else "acerto")
	if not estilo.arma_de_treino:
		Impacto.espirrar(global_position + Vector3(0, 1.1, 0.4), Impacto.SANGUE, 30, lado)
	Impacto.tremer(0.4)
	_abalar(1.6 if lado == -direcao else -1.6)
	if vida == 0:
		Impacto.camera_lenta(0.25, 0.7)
		Impacto.aproximar_camera(1.0)
		_mudar_estado(Estado.MORTO)
		morreu.emit()
	else:
		Impacto.congelar(0.12)
		if not firme:
			_mudar_estado(Estado.FERIDO)


func _abalar(forca: float) -> void:
	if boneco != null:
		boneco.levar_pancada(forca)


func _contar_tempos(delta: float) -> void:
	_tempo_estado += delta * ritmo
	_desde_defesa += delta
	_desde_esquiva += delta
	_memoria_pulo -= delta
	_memoria_ataque -= delta
	_memoria_escudo -= delta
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
	if not no_controle:
		return _eixo_do_roteiro()
	var eixo := Input.get_axis("esquerda", "direita")
	return eixo if absf(eixo) > 0.2 else 0.0


func _eixo_do_roteiro() -> float:
	if _destino == INF:
		return 0.0
	_prazo -= get_physics_process_delta_time()
	if _prazo <= 0.0:
		global_position.x = _destino
	var falta := _destino - global_position.x
	if absf(falta) < 0.04:
		_destino = INF
		velocity.x = 0.0
		chegou.emit()
		return 0.0
	return signf(falta) * minf(1.0, _passo_do_roteiro / estilo.velocidade) * clampf(absf(falta) * 4.0, 0.1, 1.0)


## Botão apertado, pelo jogador ou pelo roteiro.
func _segurando(acao: String) -> bool:
	if not no_controle:
		return acao == "defender" and _defesa_do_roteiro or acao == "baixo" and furtivo_do_roteiro
	return acao not in travadas and Input.is_action_pressed(acao)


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
	if is_on_floor() and _segurando("baixo"):
		maxima = minf(maxima, velocidade_furtiva)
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
		# Quem está fora da linha da luta não atrapalha.
		if absf(distancia.z) > 0.6:
			continue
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
	if _tentar_escudo():
		return
	if _memoria_ataque > 0.0 and not exausto:
		_iniciar_golpe(_golpe_da_situacao())
	elif _segurando("defender"):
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
		if _distancia_passo > 1.7 and boneco == null:
			_distancia_passo = 0.0
			_soar_passo()
	else:
		_pico_da_queda = maxf(_pico_da_queda, global_position.y)
	_estava_no_chao = no_chao


func _soar_passo() -> void:
	if is_on_floor() and absf(velocity.x) > 0.3:
		Impacto.som("passo", -14.0 if absf(velocity.x) > velocidade_furtiva + 0.3 else -26.0)


func _aterrissar() -> void:
	var queda := _pico_da_queda - global_position.y
	if boneco != null and boneco.modelo != null:
		# O corpo modelado amortece com os joelhos; só o de blocos se achata.
		_pouso = clampf(0.45 + queda * 0.22, 0.5, 1.0)
	else:
		_visual.scale = Vector3(1.12, 0.86, 1.12)
	Impacto.som("passo", -6.0)
	Impacto.poeira(global_position, clampf(queda * 0.3, 0.2, 1.0))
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
	elif _tempo_estado > 0.15 and (_memoria_pulo > 0.0 or _segurando("cima")):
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
	var subir := _segurando("cima")
	var descer := _segurando("baixo")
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
	var segurando := _segurando("defender") or _tempo_estado < estilo.janela_parry
	if not segurando or not is_on_floor():
		_mudar_estado(Estado.NORMAL)
	elif _tentar_escudo():
		return
	elif _memoria_ataque > 0.0 and not exausto:
		_iniciar_golpe(_golpe_da_situacao())


## Um botão só: o que o santo está fazendo decide o golpe.
func _golpe_da_situacao() -> int:
	if not golpes_de_situacao or not no_controle:
		return 0
	if estado == Estado.DEFESA and estilo.golpe_da_guarda != null:
		return Situacao.DA_GUARDA
	if _desde_esquiva < TEMPO_DO_CONTRAGOLPE and estilo.golpe_da_esquiva != null:
		return Situacao.DA_ESQUIVA
	if _segurando("baixo") and estilo.golpe_baixo != null:
		return Situacao.BAIXO
	return 0


## O mesmo botão agarra um guarda distraído pelas costas ou golpeia com o escudo.
func _tentar_escudo() -> bool:
	if _memoria_escudo <= 0.0 or estilo.golpe_escudo == null or exausto:
		return false
	_memoria_escudo = 0.0
	var distraido := _guarda_de_costas()
	if distraido != null:
		_agarrar(distraido)
	else:
		_iniciar_golpe(Situacao.POMO if _tonto_colado() else GOLPE_DE_ESCUDO)
	return true


func _tonto_colado() -> bool:
	if estilo.golpe_pomo == null:
		return false
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := inimigo.global_position - global_position
		if inimigo.tonto() and absf(distancia.y) < 1.0 and distancia.x * direcao > 0.0 and absf(distancia.x) < DISTANCIA_DO_POMO:
			return true
	return false


func _guarda_de_costas() -> Inimigo:
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := inimigo.global_position - global_position
		if absf(distancia.y) < 1.0 and distancia.x * direcao > 0.0 and absf(distancia.x) < 1.3 and inimigo.distraido(global_position.x):
			return inimigo
	return null


## Segura pelo pescoço até ele desmaiar. Ninguém morre.
func _agarrar(alvo: Inimigo) -> void:
	_agarrado = alvo
	velocity = Vector3.ZERO
	alvo.ser_agarrado()
	Impacto.som("passo", -8.0)
	_mudar_estado(Estado.AGARRANDO)


func _processar_agarrao(delta: float) -> void:
	_aplicar_gravidade(delta)
	velocity.x = 0.0
	var junto := _agarrado.global_position.x - direcao * 0.5
	global_position.x = move_toward(global_position.x, junto, 2.5 * delta)
	if _tempo_estado >= TEMPO_AGARRANDO:
		_agarrado.desmaiar()
		agarrou.emit(_agarrado)
		_agarrado = null
		_mudar_estado(Estado.NORMAL)


func _tentar_esquiva() -> bool:
	if _memoria_esquiva <= 0.0 or exausto or not is_on_floor():
		return false
	_memoria_esquiva = 0.0
	_gastar(estilo.custo_esquiva)
	# Sem direção, é um passo para trás.
	var eixo := _eixo()
	_lado_esquiva = signf(eixo) if eixo != 0.0 else -direcao
	Impacto.som("passo", -4.0)
	Impacto.poeira(global_position, 0.45)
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
		_desde_esquiva = 0.0
		_mudar_estado(Estado.NORMAL)


func _iniciar_golpe(indice: int) -> void:
	_golpe = indice
	_memoria_ataque = 0.0
	_som_do_golpe = false
	_avisou_golpe = false
	_bateu_a_borda = false
	_carga = 0.0
	_sem_soltar = true
	_atingidos.clear()
	var custo := _golpe_atual().custo
	_gastar(custo if custo > 0.0 else estilo.custo_golpe)
	_mudar_estado(Estado.ATAQUE)


## O primeiro corte vira o golpe carregado se o botão continua apertado; armado, ele espera soltar.
func _carregar(delta: float) -> void:
	_sem_soltar = _sem_soltar and _segurando("atacar")
	if _golpe == 0 and _sem_soltar and golpes_de_situacao and estilo.golpe_carregado != null and _tempo_estado >= estilo.golpes[0].preparo * 0.85 and _tempo_estado < estilo.golpes[0].preparo:
		_golpe = Situacao.CARREGADO
		_gastar(maxf(estilo.golpe_carregado.custo - estilo.custo_golpe, 0.0))
		_tempo_estado = estilo.golpe_carregado.preparo * 0.35
	if _golpe != Situacao.CARREGADO:
		return
	var armado := estilo.golpe_carregado.preparo
	if _tempo_estado >= armado and not _som_do_golpe and _sem_soltar and _carga < CARGA_MAXIMA:
		_carga += delta
		_espera_folego = espera_folego
		_tempo_estado = armado - 0.0001


func _processar_ataque(delta: float) -> void:
	_carregar(delta)
	var golpe := _golpe_atual()
	if golpe.abre_com_escudo and not _bateu_a_borda and _tempo_estado >= golpe.preparo * 0.55:
		_bateu_a_borda = true
		_bater_a_borda()
	var inicio := golpe.preparo
	var fim_ativo := inicio + golpe.ativo
	var fim := fim_ativo + golpe.fim
	_aplicar_gravidade(delta)
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	if _tempo_estado >= inicio and not _som_do_golpe:
		_som_do_golpe = true
		var pesado := golpe.quebra_guarda and golpe.movimento != ""
		Impacto.som("golpe", 1.0 if pesado else -4.0, 0.72 if pesado else 1.0)
		velocity.x = direcao * golpe.avanco
		if golpe.movimento != "" and golpe.avanco > 4.5:
			Impacto.poeira(global_position, 0.4)
	if golpe.movimento != "" and not golpe.escudo:
		_guardar_distancia()
	var ativo := _tempo_estado >= inicio and _tempo_estado < fim_ativo
	_rastro.visible = ativo
	if ativo and _tempo_estado >= inicio + golpe.ativo * golpe.contato:
		_acertar_inimigos(golpe)
	if estado != Estado.ATAQUE:
		return
	if _tempo_estado >= fim_ativo and not _avisou_golpe:
		_avisou_golpe = true
		golpeou.emit(golpe, _golpe, not _atingidos.is_empty())
	# Sem cancelamento: depois de começar, o golpe vai até o fim.
	if _tempo_estado >= fim_ativo + minf(0.1, golpe.fim * 0.5) and _memoria_ataque > 0.0 and not exausto and _proximo_do_combo() > 0:
		_iniciar_golpe(_proximo_do_combo())
	elif _tempo_estado >= fim:
		_mudar_estado(Estado.NORMAL)


## O passo do corte para onde a lâmina alcança, sem grudar no adversário.
func _guardar_distancia() -> void:
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := inimigo.global_position - global_position
		if inimigo.vivo() and absf(distancia.y) < 1.5 and absf(distancia.x) < DISTANCIA_DO_CORTE and distancia.x * velocity.x > 0.0:
			velocity.x = 0.0


## O golpe de situação vale como o primeiro do combo: dele se emenda no segundo. -1 se não há para onde ir.
func _proximo_do_combo() -> int:
	if _golpe == GOLPE_DE_ESCUDO or _golpe == Situacao.POMO or _golpe == Situacao.CARREGADO:
		return -1
	var proximo := 1 if _golpe >= Situacao.BAIXO else _golpe + 1
	return proximo if proximo < estilo.golpes.size() else -1


## A borda do escudo sobe na arma de quem está na frente e tira a guarda dele do caminho.
func _bater_a_borda() -> void:
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := inimigo.global_position - global_position
		if inimigo.vivo() and absf(distancia.y) < 1.0 and distancia.x * direcao > 0.0 and absf(distancia.x) < estilo.alcance.x + 0.1:
			Impacto.som("escudo", -3.0, 1.25)
			Impacto.espirrar(inimigo.global_position + Vector3(-direcao * 0.45, 1.45, 0.3), Impacto.FAISCA, 9, -direcao)
			Impacto.congelar(0.04)
			Impacto.tremer(0.2)
			inimigo.abrir_a_guarda()
			return


func _acertar_inimigos(golpe: GolpeSanto) -> void:
	var forma := BoxShape3D.new()
	forma.size = estilo.alcance
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma
	consulta.collision_mask = CAMADA_INIMIGOS
	consulta.transform.origin = global_position + Vector3(direcao * estilo.alcance.x * 0.5, 0.95, 0)
	for resultado in get_world_3d().direct_space_state.intersect_shape(consulta):
		var alvo_de_treino := resultado["collider"] as AlvoDeTreino
		if alvo_de_treino != null and alvo_de_treino not in _atingidos:
			_atingidos.append(alvo_de_treino)
			alvo_de_treino.levar(golpe, direcao)
			continue
		var alvo := resultado["collider"] as Inimigo
		if alvo == null or alvo in _atingidos:
			continue
		_atingidos.append(alvo)
		_resolver_golpe(alvo, golpe)


func _resolver_golpe(alvo: Inimigo, golpe: GolpeSanto) -> void:
	var ponto := alvo.global_position + Vector3(-direcao * 0.3, 1.2, 0.4)
	match alvo.receber_golpe(golpe, direcao, estilo):
		Inimigo.Resultado.DERRUBADO:
			_invencivel = 0.6
			Impacto.som("escudo", 2.0)
			Impacto.espirrar(ponto, Impacto.FAISCA, 14, direcao)
			Impacto.camera_lenta(0.2, 0.4)
			Impacto.aproximar_camera(0.7)
			Impacto.tremer(0.5)
		Inimigo.Resultado.RENDIDO:
			Impacto.som("madeira" if estilo.arma_de_treino else "acerto")
			_marcar_golpe(ponto, 24)
			Impacto.camera_lenta(0.35, 0.35)
		Inimigo.Resultado.EMPURRADO:
			Impacto.som("escudo", -6.0)
			Impacto.congelar(0.05)
			Impacto.tremer(0.15)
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
			var peso := clampf(golpe.dano / 60.0, 0.25, 2.0) * (1.5 if golpe.movimento != "" else 1.0)
			Impacto.som("madeira" if estilo.arma_de_treino else "acerto", linear_to_db(clampf(peso, 0.5, 1.3)))
			_marcar_golpe(ponto, int(30 * peso))
			Impacto.congelar(0.05 + 0.07 * peso)
			Impacto.tremer(0.1 + 0.2 * peso)
			if golpe.quebra_guarda and golpe.movimento != "":
				Impacto.som("escudo", -2.0, 0.8)
				Impacto.poeira(alvo.global_position, 0.7)
				Impacto.aproximar_camera(0.25)
		Inimigo.Resultado.ARMADURA:
			Impacto.som("bloqueio", -5.0)
			Impacto.espirrar(ponto, Impacto.FAISCA, 6, -direcao)
			Impacto.congelar(0.03)
		Inimigo.Resultado.BLOQUEADO:
			Impacto.som("madeira" if estilo.arma_de_treino else "bloqueio")
			Impacto.espirrar(ponto, Impacto.FAISCA, 10, -direcao)
			Impacto.congelar(0.05)
			velocity.x = -direcao * 3.0
			_gastar(8.0)
			_abalar(0.9)
			# Golpe na guarda do inimigo rebate a arma e deixa o santo exposto.
			_mudar_estado(Estado.REBATIDO)


## Quem poupa os inimigos quase não derrama sangue.
func _marcar_golpe(ponto: Vector3, quantidade: int) -> void:
	if estilo.arma_de_treino:
		Impacto.espirrar(ponto, Impacto.FAISCA, quantidade / 4 + 3, direcao)
	elif estilo.poupa_inimigos:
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
	if boneco != null and boneco.modelo != null:
		# O corpo modelado dobra a cintura e as pernas, em vez de tombar inteiro como um poste.
		# Vai à parte da pose que a cena pedir, para não a desfazer.
		if no_controle and estado == Estado.NORMAL:
			inclinacao = _inclinacao_do_embalo(delta)
		boneco.balanco = lerpf(boneco.balanco, _inclinacao_do_modelo(inclinacao), minf(13.0 * delta, 1.0))
		if estado == Estado.MORTO:
			_caiu = true
			boneco.deitado = move_toward(boneco.deitado, 1.0, 2.4 * delta)
		elif _caiu:
			boneco.deitado = move_toward(boneco.deitado, 0.0, 2.4 * delta)
			_caiu = boneco.deitado > 0.0
		inclinacao = 0.0
	_visual.rotation_degrees.z = move_toward(_visual.rotation_degrees.z, inclinacao, 320.0 * delta)
	_corpo.visible = _invencivel <= 0.0 or estado != Estado.NORMAL or fmod(_invencivel, 0.16) < 0.09
	if estado == Estado.ATAQUE:
		_animar_golpe(delta)
	else:
		_espada.rotation_degrees.z = lerpf(_espada.rotation_degrees.z, angulo, minf(18.0 * delta, 1.0))
	if boneco != null:
		_animar_boneco(delta)


## Os blocos simples ficam invisíveis e o boneco repete a pose deles.
func _animar_boneco(delta: float) -> void:
	boneco.visible = _corpo.visible or boneco.modelo != null
	var em_luta := boneco.tem_arma_na_mao() and estado != Estado.AGARRANDO
	boneco.empunhando = move_toward(boneco.empunhando, 1.0 if em_luta else 0.0, 5.0 * delta)
	boneco.angulo_arma = _espada.rotation_degrees.z
	boneco.movimento = movimento()
	if boneco.movimento != "":
		boneco.momento = momento_do_golpe()
		if carregando():
			# Os músculos tremem com o golpe armado.
			boneco.momento -= 0.05 * absf(sin(_carga * 34.0)) * _carga
	boneco.guarda = lerpf(boneco.guarda, guarda_do_escudo(), minf((26.0 if estado == Estado.ATAQUE else 14.0) * delta, 1.0))
	var furtivo := estado == Estado.NORMAL and is_on_floor() and _segurando("baixo")
	boneco.agarrando = move_toward(boneco.agarrando, 1.0 if estado == Estado.AGARRANDO else 0.0, 5.0 * delta)
	var abaixado := 1.0 if furtivo or abrigado else 0.0
	if boneco.modelo != null:
		if estado == Estado.ESQUIVA:
			abaixado = 0.75
		elif estado == Estado.DEFESA:
			abaixado = 0.18
		var investindo := estado == Estado.ATAQUE and _tempo_estado > _golpe_atual().preparo * 0.7 and _tempo_estado < _golpe_atual().preparo + _golpe_atual().ativo + _golpe_atual().fim * 0.45
		boneco.investida = lerpf(boneco.investida, 1.0 if investindo else 0.0, minf((20.0 if investindo else 7.0) * delta, 1.0))
	abaixado = maxf(abaixado, _pouso)
	_pouso = move_toward(_pouso, 0.0, 3.2 * delta)
	boneco.agachado = move_toward(boneco.agachado, abaixado, (11.0 if _pouso > 0.0 else 6.0) * delta)


## Quem arranca joga o peso para a frente; quem freia, para trás; quem corre vai um pouco curvado.
func _inclinacao_do_embalo(delta: float) -> float:
	var para_frente := velocity.x * direcao
	var arranque := (para_frente - _velocidade_antes) / maxf(delta, 0.001)
	_velocidade_antes = para_frente
	_embalo = lerpf(_embalo, clampf(arranque * 0.35, -9.0, 9.0), minf(9.0 * delta, 1.0))
	return -_embalo - 4.0 * clampf(para_frente / 4.6, -0.6, 1.0)


## Graus do tronco no corpo modelado: arma o golpe para trás e joga o peso para a frente quando ele sai.
func _inclinacao_do_modelo(graus: float) -> float:
	match estado:
		Estado.MORTO:
			return 0.0
		Estado.ESQUIVA:
			return graus * 0.8
		Estado.ATAQUE:
			var golpe := _golpe_atual()
			var peso := (1.35 if golpe.forte else 1.0) * (1.0 if estilo.tamanho_arma < 1.3 else 1.3)
			if _tempo_estado < golpe.preparo:
				return 9.0 * peso
			return -15.0 * peso if _tempo_estado < golpe.preparo + golpe.ativo + golpe.fim * 0.4 else -4.0
	return graus


func _animar_golpe(delta: float) -> void:
	var golpe := _golpe_atual()
	var preparo := golpe.preparo
	if _tempo_estado < preparo:
		# Ergue a espada: é o peso antes do golpe.
		_espada.rotation_degrees.z = lerpf(_espada.rotation_degrees.z, golpe.angulo_inicial, minf(16.0 * delta, 1.0))
	else:
		var avanco := clampf((_tempo_estado - preparo) / golpe.ativo, 0.0, 1.0)
		_espada.rotation_degrees.z = lerpf(golpe.angulo_inicial, golpe.angulo_final, avanco)
