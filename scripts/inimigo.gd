class_name Inimigo
extends CharacterBody3D
## Corpo comum a todos os inimigos. O jeito de lutar de cada tipo vem do EstiloInimigo.
## Amarelo = dá para bloquear. Vermelho vivo = golpe pesado (só parry ou esquiva).
## Branco azulado = guarda aberta: o próximo golpe é uma execução.
## Contra um santo que tem golpe de escudo ninguém morre: o inimigo fica tonto e é derrubado, ou se rende.

## Um guarda distraído notou o santo.
signal percebeu
## Saiu da luta: derrubado, rendido, desmaiado ou morto.
signal caiu
## Defendeu porque o santo repetiu o corte.
signal leu_o_corte

enum Estado { PATRULHA, PERSEGUIR, RONDAR, RECUO, AVISO, GOLPE, DESCANSO, BLOQUEIO, ATORDOADO, ABERTO, AGARRADO, MORTO }
enum Resultado { NADA, ACERTO, PONTO_FRACO, ARMADURA, BLOQUEADO, EXECUCAO, DERRUBADO, RENDIDO, EMPURRADO }

const COR_ABERTO := Color(0.7, 0.85, 1.0)
const COR_BLOQUEIO := Color(0.45, 0.45, 0.5)
const MASCARA_CHAO := 9
const RAIO := 0.42
## Segundos para recolher a arma depois de um golpe de corpo inteiro.
const VOLTA_DO_GOLPE := 0.45
const ALTURA := 1.9
## Depois de o jogador perder o momento do golpe de escudo, a tontura volta para este valor.
const TONTURA_DEPOIS := 45.0

@export var estilo: EstiloInimigo = preload("res://estilos/inimigos/soldado.tres")
@export var raio_patrulha := 2.5
## Guarda parado no posto: só vê o que está na frente dele, mas ouve passos atrás.
@export var sentinela := false
@export var olha_para_direita := false

var estado := Estado.PATRULHA
var vida := 100
var direcao := -1.0
var ataque: GolpeInimigo
## Vencido por um santo que poupa: ajoelhado, vivo e fora da luta.
var rendido := false
## Vencido pelo golpe de escudo ou agarrado por trás: no chão, respirando.
var derrubado := false
## De ronda: quem escolhe o passo e o olhar é a Ronda, até entrar_na_luta().
var conduzido := false
var passo_da_ronda := 0.0
## Vem correndo para a briga: não é pego de surpresa.
var chegando := false
## Distância da linha do santo. Só quem está de ronda anda fora dela.
var linha := 0.0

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
## Reação de corpo inteiro ao último golpe, e quanto ela dura.
var _reacao := ""
var _atordoado_por := 0.5
var _cortes_seguidos := 0
var _impacto := 0.0
var _brilho_dano := 0.0
## Tontura que não vem do dano: bloqueios e parries somam, perder a hora desconta.
var _tontura_extra := 0.0
var _tempo_aberto := 0.0
var _tonto := false
var _origem := Vector3.ZERO
var _material := StandardMaterial3D.new()

@onready var _visual: Node3D = $Visual
@onready var _lanca: Node3D = $Visual/Lanca
## Corpo articulado, nas cenas que já têm um. Copia a pose do inimigo de blocos.
@onready var boneco: Combatente = get_node_or_null("Visual/Boneco")


func _enter_tree() -> void:
	if has_node("Visual/Boneco"):
		($Visual/Boneco as Boneco).quem_anda = self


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
	if boneco != null:
		boneco.pisou.connect(_soar_passo)
	reviver()


## Os passos de quem ronda se ouvem de longe, mais graves que os de Sebastião, e crescem conforme ele chega.
func _soar_passo() -> void:
	var santo := get_tree().get_first_node_in_group("jogador") as Node3D
	if santo == null or not is_visible_in_tree() or not is_on_floor():
		return
	var longe := santo.global_position.distance_to(global_position)
	if longe < 14.0:
		Impacto.som("passo", -17.0 - longe, 0.82)


func reviver() -> void:
	global_position = _origem
	velocity = Vector3.ZERO
	if sentinela:
		direcao = 1.0 if olha_para_direita else -1.0
	vida = estilo.vida
	rendido = false
	derrubado = false
	_cortes_seguidos = 0
	_impacto = 0.0
	_tontura_extra = 0.0
	_tonto = false
	if boneco != null:
		boneco.pegar_arma()
	_visual.rotation.z = 0.0
	_visual.scale = Vector3.ONE * estilo.escala
	_mudar_estado(Estado.PATRULHA)
	reset_physics_interpolation()


func raio() -> float:
	return RAIO * estilo.escala


func vivo() -> bool:
	return estado != Estado.MORTO


func em_combate() -> bool:
	return vivo() and estado not in [Estado.PATRULHA, Estado.AGARRADO]


## Recupera o fôlego sem sair do lugar, entre uma lição e outra.
func descansar() -> void:
	vida = estilo.vida
	_cortes_seguidos = 0
	_tontura_extra = 0.0
	_tonto = false
	_mudar_estado(Estado.PATRULHA)


## De 0 a 100. O dano sozinho enche tudo quando a vida chega a vida_para_tontear.
func tontura(santo: EstiloSanto) -> float:
	var perdida := (1.0 - float(vida) / estilo.vida) / (1.0 - santo.vida_para_tontear) * 100.0
	return clampf(perdida + _tontura_extra, 0.0, 100.0)


func tonto() -> bool:
	return _tonto and estado == Estado.ABERTO


## Sem perceber o santo, e de costas para ele.
func distraido(x_do_santo: float) -> bool:
	return estado == Estado.PATRULHA and signf(x_do_santo - global_position.x) == -direcao


## Anda sem olhar para o santo, até entrar_na_luta(). É assim que os reforços chegam ao lugar da briga.
func conduzir(passo: float) -> void:
	if estado != Estado.PATRULHA:
		_mudar_estado(Estado.PATRULHA)
	conduzido = true
	chegando = true
	passo_da_ronda = passo
	direcao = signf(passo)


## A ronda acabou: ele viu o santo ou ouviu o alarme.
func entrar_na_luta() -> void:
	if not vivo():
		return
	conduzido = false
	chegando = false
	_mudar_estado(Estado.PERSEGUIR)
	percebeu.emit()


func ser_agarrado() -> void:
	velocity = Vector3.ZERO
	_mudar_estado(Estado.AGARRADO)


func desmaiar() -> void:
	_sair_da_luta(false)


## Cansaço que não vem de corte. No limite, ele larga a arma e se rende.
func cansar(valor: float, santo: EstiloSanto) -> void:
	if vivo():
		_perder_vida(valor, 0.0, santo)


## O resultado do bloqueio ou do parry do santo pesa na cabeça de quem atacou.
func tontear(valor: float, santo: EstiloSanto) -> void:
	_tontura_extra += valor * estilo.peso_da_defesa
	_conferir_tontura(santo)


func _conferir_tontura(santo: EstiloSanto) -> void:
	if not vivo() or tonto() or tontura(santo) < 100.0:
		return
	_tonto = true
	_tempo_aberto = santo.tempo_tonto
	# Se ele se recuperar, será preciso cansá-lo de novo.
	_tontura_extra -= 100.0 - TONTURA_DEPOIS
	_mudar_estado(Estado.ABERTO)


func _sair_da_luta(rendeu: bool) -> void:
	rendido = rendeu
	derrubado = not rendeu
	_mudar_estado(Estado.MORTO)
	Impacto.som("queda", -4.0)
	Impacto.poeira(global_position, 0.9)
	if boneco != null:
		boneco.largar_arma()
	caiu.emit()


## Fração da postura que resta (só faz sentido em quem tem postura).
func firmeza() -> float:
	return 1.0 - _impacto / estilo.postura if estilo.postura > 0.0 else 1.0


## Quanto falta para o golpe sair. Fora do aviso, é infinito.
func tempo_ate_golpe() -> float:
	return _duracao_aviso - _tempo_estado if estado == Estado.AVISO else INF


func receber_golpe(golpe: GolpeSanto, lado: float, santo: EstiloSanto) -> Resultado:
	if not vivo():
		return Resultado.NADA
	if conduzido and not chegando:
		# Pego de surpresa, antes de gritar.
		velocity = Vector3(lado * 4.5, 1.2, 0)
		_sair_da_luta(false)
		return Resultado.DERRUBADO
	if golpe.surpreende:
		_cortes_seguidos = 0
	if golpe.escudo:
		_cortes_seguidos = 0
		return _sofrer_golpe_de_escudo(lado, santo)
	if estado == Estado.ABERTO and santo.golpe_escudo == null:
		return _sofrer_execucao(lado, santo)
	var de_frente := lado != direcao
	var fraco := not de_frente or estado == Estado.DESCANSO
	var leu := de_frente and lendo()
	if leu:
		leu_o_corte.emit()
	if leu or de_frente and _pode_bloquear() and randf() < estilo.chance_bloqueio:
		if not golpe.quebra_guarda:
			velocity.x = lado * 3.0
			_mudar_estado(Estado.BLOQUEIO)
			return Resultado.BLOQUEADO
		# O golpe massivo derruba a guarda; a guarda ainda absorve metade.
		_perder_vida(golpe.dano / 2.0, lado, santo)
		_reagir(golpe, lado)
		return Resultado.ACERTO
	_cortes_seguidos += 1
	var dano := float(golpe.dano)
	if fraco:
		dano *= santo.dano_ponto_fraco
	elif not golpe.quebra_guarda:
		dano *= 1.0 - estilo.armadura
	_perder_vida(dano, lado, santo)
	_reagir(golpe, lado)
	if rendido and santo.golpe_escudo != null:
		return Resultado.RENDIDO
	if fraco and santo.dano_ponto_fraco > 1.5:
		return Resultado.PONTO_FRACO
	return Resultado.ARMADURA if not fraco and estilo.armadura > 0.0 and not golpe.quebra_guarda else Resultado.ACERTO


## Já entendeu que vem outro corte e está de guarda alta. Aparar, bloquear, esquivar ou usar o escudo o confunde.
func lendo() -> bool:
	return estilo.cortes_ate_ler > 0 and _cortes_seguidos >= estilo.cortes_ate_ler and (_pode_bloquear() or estado == Estado.ATORDOADO)


## A borda do escudo do santo bateu na arma dele: o próximo corte entra. Quem já atacava continua.
func abrir_a_guarda() -> void:
	_cortes_seguidos = 0
	_abalar(0.8)
	if _pode_bloquear():
		_atordoado_por = 0.5
		_reacao = "braco_aberto"
		_mudar_estado(Estado.ATORDOADO)


func _pode_bloquear() -> bool:
	return estado in [Estado.PATRULHA, Estado.PERSEGUIR, Estado.RONDAR, Estado.BLOQUEIO]


func _sofrer_execucao(lado: float, santo: EstiloSanto) -> Resultado:
	_impacto = 0.0
	_perder_vida(float(estilo.dano_execucao if estilo.dano_execucao > 0 else vida), lado, santo)
	if vivo():
		velocity.x = lado * 3.0
		_mudar_estado(Estado.ATORDOADO)
	return Resultado.EXECUCAO


func _sofrer_golpe_de_escudo(lado: float, santo: EstiloSanto) -> Resultado:
	_brilho_dano = 0.12
	if tonto():
		velocity = Vector3(lado * 4.5, 1.2, 0)
		_sair_da_luta(false)
		return Resultado.DERRUBADO
	# Fora de hora, o escudo só empurra; quem já estava atacando nem para.
	velocity.x = lado * 4.0
	if estado not in [Estado.AVISO, Estado.GOLPE]:
		_atordoado_por = 0.5
		_reacao = "guarda_rompida" if santo.golpe_escudo.movimento != "" else ""
		_mudar_estado(Estado.ATORDOADO)
	_abalar(1.0)
	tontear(6.0, santo)
	return Resultado.EMPURRADO


func _perder_vida(dano: float, lado: float, santo: EstiloSanto) -> void:
	if santo.golpe_escudo != null:
		_perder_vida_sem_morrer(dano, lado, santo)
		return
	vida = maxi(vida - roundi(dano), 0)
	_brilho_dano = 0.12
	if vida == 0:
		rendido = santo.poupa_inimigos
		velocity = Vector3(lado * (1.0 if rendido else 4.0), 1.5, 0)
		_mudar_estado(Estado.MORTO)


func _perder_vida_sem_morrer(dano: float, lado: float, santo: EstiloSanto) -> void:
	var limite := ceili(estilo.vida * santo.vida_para_render)
	vida = maxi(vida - roundi(dano), limite)
	_brilho_dano = 0.12 if lado != 0.0 else 0.0
	if vida == limite:
		velocity.x = lado
		_sair_da_luta(true)
	else:
		_conferir_tontura(santo)


func _abalar(forca: float) -> void:
	if boneco != null:
		boneco.levar_pancada(forca)


func _reagir(golpe: GolpeSanto, lado: float) -> void:
	_abalar((1.6 if golpe.forte else 1.0) * (1.0 if lado == -direcao else -1.0))
	if not vivo() or tonto():
		return
	if estilo.postura > 0.0:
		_somar_impacto(float(golpe.dano))
		return
	velocity.x = lado * (5.0 if golpe.forte else 2.0)
	# Já preparando o golpe, ele aguenta um golpe leve e continua: trocar golpes custa caro.
	if golpe.forte or estado not in [Estado.AVISO, Estado.GOLPE]:
		_atordoado_por = golpe.atordoa
		_reacao = golpe.reacao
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
	if _tontura_extra > 0.0:
		_tontura_extra = maxf(_tontura_extra - 2.0 * delta, 0.0)
	velocity.y = maxf(velocity.y - 28.0 * delta, -22.0)
	var alvo := get_tree().get_first_node_in_group("jogador") as Santo
	match estado:
		Estado.PATRULHA:
			_patrulhar()
			if not conduzido and _ve(alvo):
				# Ao notar o santo, já se vira para ele.
				direcao = signf(alvo.global_position.x - global_position.x + 0.001)
				_mudar_estado(Estado.PERSEGUIR)
				percebeu.emit()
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
				# Quem leu o corte já esperava por ele: o revide pega o santo ainda rebatido.
				_avisar(estilo.golpes[0], estilo.ritmo_do_revide_lido if _cortes_seguidos >= estilo.cortes_ate_ler and estilo.cortes_ate_ler > 0 else 0.85)
		Estado.ATORDOADO:
			_esperar(_atordoado_por, delta)
		Estado.ABERTO:
			_esperar(_tempo_aberto if _tonto else estilo.tempo_aberto, delta)
			_tonto = _tonto and estado == Estado.ABERTO
		Estado.AGARRADO:
			_frear(30.0, delta)
		Estado.MORTO:
			_frear(9.0, delta)
	# Não deixa o inimigo vivo cair da plataforma.
	if vivo() and is_on_floor() and velocity.x != 0.0 and not _tem_chao(signf(velocity.x)):
		velocity.x = 0.0
	velocity.z = 0.0
	move_and_slide()
	if not conduzido or estado == Estado.AGARRADO:
		linha = move_toward(linha, 0.0, 2.5 * delta)
	position.z = linha
	_animar(delta)


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	_tempo_estado = 0.0
	if novo != Estado.ATORDOADO:
		_reacao = ""
		_atordoado_por = 0.5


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
	if absf(distancia.y) > 2.0:
		return false
	if sentinela and estado == Estado.PATRULHA and signf(distancia.x) != direcao:
		return absf(distancia.x) < alvo.barulho()
	return absf(distancia.x) < estilo.distancia_visao


func _patrulhar() -> void:
	if conduzido:
		velocity.x = passo_da_ronda
		return
	if sentinela:
		velocity.x = 0.0
		return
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
		_avisar(_sortear_golpe(distancia), 1.0)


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


func _sortear_golpe(distancia: float) -> GolpeInimigo:
	var possiveis := estilo.golpes.filter(func(golpe: GolpeInimigo) -> bool: return distancia >= golpe.de and distancia <= golpe.ate)
	var total := 0.0
	for golpe: GolpeInimigo in possiveis:
		total += golpe.frequencia
	var sorteio := randf() * total
	for golpe: GolpeInimigo in possiveis:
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
		virote.lanca = ataque.lanca
		virote.modelado = boneco != null and boneco.modelo != null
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
	if alvo.estilo.golpe_escudo != null and resultado in [Santo.Resultado.APARADO, Santo.Resultado.BLOQUEADO]:
		_ser_defendido(resultado == Santo.Resultado.APARADO, alvo.estilo)
		return
	match resultado:
		Santo.Resultado.ACERTO:
			_feriu = true
		Santo.Resultado.ESQUIVADO:
			# Esquiva no instante exato: ele se atrapalha e expõe o ponto fraco.
			_desequilibrado = true
			_cortes_seguidos = 0
			_repeticoes = 0
			_emendar = false
		Santo.Resultado.APARADO:
			_cortes_seguidos = 0
			_repeticoes = 0
			velocity.x = -direcao * 3.0
			if estilo.postura > 0.0:
				_somar_impacto(130.0)
				if estado == Estado.GOLPE:
					_mudar_estado(Estado.DESCANSO)
			else:
				_mudar_estado(Estado.ABERTO)


## Contra quem vence sem matar, bloqueio e parry não abrem a guarda na hora: enchem a tontura.
func _ser_defendido(aparado: bool, santo: EstiloSanto) -> void:
	# O próprio cansaço já pode ter encerrado a luta.
	if not vivo():
		return
	_cortes_seguidos = 0
	_abalar(1.5 if aparado else 0.5)
	if aparado:
		_repeticoes = 0
		_emendar = false
		velocity.x = -direcao * 3.0
		_mudar_estado(Estado.ATORDOADO)
	tontear(santo.tontura_parry if aparado else santo.tontura_bloqueio, santo)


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
	var inicio := global_position + Vector3(lado * (raio() + 0.2), 0.9, 0)
	var consulta := PhysicsRayQueryParameters3D.create(inicio, inicio + Vector3.DOWN * 1.8, MASCARA_CHAO)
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
	if boneco != null:
		_animar_boneco(cor, delta)


## Os blocos simples ficam invisíveis e o boneco repete a luta deles.
func _animar_boneco(cor: Color, delta: float) -> void:
	_visual.rotation.z = 0.0
	_visual.scale = Vector3.ONE * estilo.escala
	var angulo := -20.0
	var guarda := 0.0
	var inclinado := 0.0
	boneco.aviso = Color.TRANSPARENT
	match estado:
		Estado.PERSEGUIR, Estado.RONDAR, Estado.RECUO:
			angulo = 40.0
			guarda = 0.8
		Estado.AVISO:
			angulo = 125.0
			inclinado = 8.0
			boneco.aviso = cor
			if ataque.lanca:
				angulo = 100.0
		Estado.GOLPE:
			angulo = -40.0
			inclinado = -14.0
			boneco.aviso = cor
		Estado.BLOQUEIO:
			angulo = 80.0
			guarda = 1.0
		Estado.DESCANSO, Estado.ATORDOADO:
			inclinado = -8.0 if estado == Estado.DESCANSO else 14.0
		Estado.ABERTO:
			# Tonto: a cabeça balança e os braços caem.
			angulo = -75.0
			inclinado = sin(_tempo_estado * 5.0) * 11.0
		Estado.AGARRADO:
			angulo = -80.0
			inclinado = 12.0
	if lendo():
		# A guarda sobe antes do próximo corte, para o jogador ver que foi lido.
		angulo = 80.0
		guarda = 1.0
	_mover_boneco()
	var em_pe := vivo()
	if boneco.arco:
		boneco.puxando = move_toward(boneco.puxando, 1.0 if estado == Estado.AVISO else 0.0, (2.2 if estado == Estado.AVISO else 9.0) * delta)
	if em_pe and boneco.arma == Combatente.Arma.LANCA:
		# Depois de atirar, a mão fica vazia até ele pegar outra.
		boneco.mostrar_arma(not (ataque.lanca and estado in [Estado.GOLPE, Estado.DESCANSO]))
	boneco.empunhando = move_toward(boneco.empunhando, 1.0 if em_pe else 0.0, 6.0 * delta)
	boneco.angulo_arma = lerpf(boneco.angulo_arma, angulo, minf((30.0 if estado == Estado.GOLPE else 12.0) * delta, 1.0))
	boneco.guarda = lerpf(boneco.guarda, guarda, minf(12.0 * delta, 1.0))
	boneco.inclinacao = lerpf(boneco.inclinacao, inclinado if em_pe else 0.0, minf(12.0 * delta, 1.0))
	boneco.deitado = move_toward(boneco.deitado, 0.0 if em_pe else 1.0, 2.6 * delta)


## Nos golpes e nas reações, o corpo inteiro se move (ver MovimentosDeLuta).
func _mover_boneco() -> void:
	boneco.movimento = ""
	match estado:
		Estado.AVISO, Estado.GOLPE, Estado.DESCANSO:
			var repetindo := ataque.repeticoes > 0 and _repeticoes < ataque.repeticoes and ataque.movimento_da_repeticao != ""
			var nome := ataque.movimento_da_repeticao if repetindo else ataque.movimento
			if nome == "" or estado == Estado.DESCANSO and _tempo_estado > VOLTA_DO_GOLPE:
				return
			boneco.movimento = nome
			if estado == Estado.AVISO:
				boneco.momento = _tempo_estado / _duracao_aviso
			elif estado == Estado.GOLPE:
				boneco.momento = 1.0 + _tempo_estado / ataque.duracao
			else:
				boneco.momento = 2.0 + _tempo_estado / VOLTA_DO_GOLPE
		Estado.ATORDOADO:
			if _reacao != "" and not lendo():
				boneco.movimento = _reacao
				boneco.momento = 3.0 * _tempo_estado / _atordoado_por
