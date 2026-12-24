extends Node
## Robô da cena S1 (o treino): confere as regras de vencer sem matar e joga a aula inteira
## com os botões do jogador, errando de propósito uma vez em cada lição.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_treino.tscn
## Para rodar só um pedaço, depois de "--": regras, golpes, leitura, aula ou partes.

const LIMITE := 420.0
## Se nada acontece por este tempo, a cena travou.
const SEM_AVANCO := 60.0
const MOMENTOS: Array[String] = [
	"rosto", "espada", "de_lado", "controle", "corte", "defesa", "tonto", "esquiva", "escudo", "valente_no_chao",
	"luta", "venceu_a_luta", "homem_cansado", "rendido", "costas", "agarrou", "incenso", "trombeta", "mao_no_ombro"]

var _falhas := 0
var _cena: CenaTreino
var _tempo := 0.0
var _ditas: Array[String] = []
var _momentos: Dictionary[String, float] = {}
var _erros_por_parte: Dictionary[int, int] = {}
var _proximo_toque := 0.0
var _ultimo_avanco := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var pedacos := OS.get_cmdline_user_args()
	if pedacos.is_empty() or "regras" in pedacos:
		await _regras_de_vencer_sem_matar()
	if pedacos.is_empty() or "golpes" in pedacos:
		await _golpes_de_situacao()
	if pedacos.is_empty() or "leitura" in pedacos:
		await _regras_da_leitura()
		await _lutar_livre()
	if pedacos.is_empty() or "aula" in pedacos:
		await _jogar_a_aula()
	if pedacos.is_empty() or "partes" in pedacos:
		await _comecar_em_cada_parte()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1


func _botao(acao: String, apertado: bool) -> void:
	if Input.is_action_pressed(acao) != apertado:
		_enviar(acao, apertado)


func _enviar(acao: String, apertado: bool) -> void:
	var evento := InputEventAction.new()
	evento.action = acao
	evento.pressed = apertado
	Input.parse_input_event(evento)


func _tocar(acao: String) -> void:
	_enviar(acao, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_enviar(acao, false)


func _soltar_tudo() -> void:
	for acao: String in ["esquerda", "direita", "defender", "baixo"]:
		_botao(acao, false)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, true).timeout


# Regras isoladas


func _regras_de_vencer_sem_matar() -> void:
	var estilo: EstiloSanto = load("res://estilos/santos/sebastiao.tres")
	var corte := estilo.golpes[0]
	var chao: StaticBody3D = (load("res://cenas/bloco.tscn") as PackedScene).instantiate()
	chao.set("tamanho", Vector3(40, 1, 4))
	add_child(chao)
	var guarda: Inimigo = (load("res://cenas/guarda.tscn") as PackedScene).instantiate()
	add_child(guarda)
	await _esperar(0.2)
	var cortes := 0
	while not guarda.tonto() and cortes < 9:
		guarda.receber_golpe(corte, 1.0, estilo)
		cortes += 1
	_conferir("o dano sozinho deixa tonto perto de 35% da vida", guarda.vida > 20 and guarda.vida <= 35, "vida %d depois de %d cortes" % [guarda.vida, cortes])
	var resultado := guarda.receber_golpe(estilo.golpe_escudo, 1.0, estilo)
	_conferir("golpe de escudo derruba quem está tonto", resultado == Inimigo.Resultado.DERRUBADO and guarda.derrubado and guarda.vida > 0, "vida %d" % guarda.vida)
	guarda.reviver()
	resultado = guarda.receber_golpe(estilo.golpe_escudo, 1.0, estilo)
	_conferir("fora de hora, o escudo só empurra", resultado == Inimigo.Resultado.EMPURRADO and guarda.vivo() and guarda.vida == guarda.estilo.vida, "vida %d" % guarda.vida)
	guarda.reviver()
	while not guarda.tonto():
		guarda.receber_golpe(corte, 1.0, estilo)
	await _esperar(estilo.tempo_tonto + 0.3)
	_conferir("quem perde a hora vê o inimigo se recuperar", guarda.vivo() and not guarda.tonto() and guarda.tontura(estilo) < 60.0, "tontura %.0f" % guarda.tontura(estilo))
	while guarda.vivo():
		resultado = guarda.receber_golpe(corte, 1.0, estilo)
	_conferir("com 10% da vida ele se rende", guarda.rendido and guarda.vida == 10 and resultado == Inimigo.Resultado.RENDIDO, "vida %d" % guarda.vida)
	guarda.reviver()
	guarda.tontear(estilo.tontura_parry, estilo)
	guarda.tontear(estilo.tontura_parry, estilo)
	guarda.tontear(estilo.tontura_bloqueio, estilo)
	_conferir("dois parries e um bloqueio quase enchem a tontura", guarda.tontura(estilo) > 90.0 and guarda.vivo(), "tontura %.0f" % guarda.tontura(estilo))
	guarda.queue_free()
	chao.queue_free()
	await get_tree().process_frame


## O mesmo botão faz golpes diferentes conforme a situação, e cada um tem o seu efeito.
func _golpes_de_situacao() -> void:
	var livre: TreinoLivre = (load("res://cenas/treino_livre.tscn") as PackedScene).instantiate()
	add_child(livre)
	await _esperar(0.3)
	var santo := livre.santo
	var rival := livre.recruta
	# Um adversário que lê os cortes, mas não ataca.
	var quieto: EstiloInimigo = rival.estilo.duplicate()
	quieto.vida = 2000
	quieto.espera_minima = 999.0
	quieto.espera_maxima = 999.0
	rival.estilo = quieto
	await _por_frente_a_frente(santo, rival, 1.5)
	await _golpear("atacar")
	await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
	_conferir("um toque dá o corte comum", rival.vida == 2000 - 24, "vida %d" % rival.vida)
	await _por_frente_a_frente(santo, rival, 1.5)
	for i in 14:
		await _tocar("atacar")
		await _esperar(0.05)
	_conferir("apertar várias vezes faz o combo, e não a carga", santo.golpe_em_curso() in [0, 1, 2, -2] and rival.vida <= 2000 - 48, "vida %d" % rival.vida)
	await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
	await _por_frente_a_frente(santo, rival, 1.5)
	_enviar("atacar", true)
	await _esperar(0.9)
	_conferir("segurar arma o golpe pesado e ele espera", santo.carregando() and rival.vida == 2000, "golpe %d" % santo.golpe_em_curso())
	rival.set("_cortes_seguidos", 3)
	_enviar("atacar", false)
	await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
	_conferir("solto, ele rompe a guarda de quem já lia os cortes", rival.vida == 2000 - 52, "vida %d" % rival.vida)
	await _por_frente_a_frente(santo, rival, 1.5)
	_enviar("baixo", true)
	await _golpear("atacar")
	_conferir("com 'baixo', o corte vai nas pernas", santo.golpe_em_curso() == Santo.Situacao.BAIXO, "golpe %d" % santo.golpe_em_curso())
	_enviar("baixo", false)
	await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
	await _por_frente_a_frente(santo, rival, 1.5)
	rival.set("_cortes_seguidos", 3)
	_enviar("defender", true)
	await _esperar(0.3)
	await _golpear("atacar")
	_conferir("da guarda sai o golpe por baixo do escudo", santo.golpe_em_curso() == Santo.Situacao.DA_GUARDA, "golpe %d" % santo.golpe_em_curso())
	_enviar("defender", false)
	await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
	_conferir("e ele também passa por quem lia os cortes", rival.vida == 2000 - 22, "vida %d" % rival.vida)
	await _por_frente_a_frente(santo, rival, 1.9)
	await _golpear("esquivar")
	await _ate(func() -> bool: return santo.estado == Santo.Estado.NORMAL)
	await _golpear("atacar")
	_conferir("depois da esquiva sai o contra-ataque", santo.golpe_em_curso() == Santo.Situacao.DA_ESQUIVA, "golpe %d" % santo.golpe_em_curso())
	await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
	for distancia: float in [1.3, 1.9]:
		await _por_frente_a_frente(santo, rival, distancia)
		rival.tontear(100.0, santo.estilo)
		await _golpear("golpe_escudo")
		var qual := santo.golpe_em_curso()
		await _ate(func() -> bool: return santo.golpe_em_curso() == -2)
		var certo := Santo.Situacao.POMO if distancia < 1.6 else Santo.GOLPE_DE_ESCUDO
		_conferir("tonto a %.1f m: %s, e ele cai vivo" % [distancia, "pomo" if distancia < 1.6 else "escudo"], qual == certo and rival.derrubado and rival.vida > 0, "golpe %d" % qual)
		await _esperar(3.4)
	livre.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _por_frente_a_frente(santo: Santo, rival: Inimigo, distancia: float) -> void:
	rival.reviver()
	rival.global_position = Vector3(santo.global_position.x + distancia, 0.02, 0)
	rival.direcao = -1.0
	santo.folego = santo.estilo.folego
	santo.exausto = false
	santo.direcao = 1.0
	await _esperar(0.15)


## Toca o botão e dá tempo de o golpe começar.
func _golpear(acao: String) -> void:
	await _tocar(acao)
	await _esperar(0.05)


func _ate(chegou: Callable) -> void:
	for i in 240:
		if chegou.call():
			return
		await get_tree().physics_frame


## Quem repete o corte é lido; variar confunde o adversário. Quem não aprende segue como antes.
func _regras_da_leitura() -> void:
	var santo: EstiloSanto = load("res://estilos/santos/sebastiao.tres")
	var chao: StaticBody3D = (load("res://cenas/bloco.tscn") as PackedScene).instantiate()
	chao.set("tamanho", Vector3(40, 1, 4))
	add_child(chao)
	var veterano: Inimigo = (load("res://cenas/guarda.tscn") as PackedScene).instantiate()
	veterano.estilo = load("res://estilos/inimigos/veterano.tres")
	add_child(veterano)
	await _esperar(0.2)
	var saidas := _cortar_seguido(veterano, santo, 4)
	_conferir("três cortes entram e o quarto é lido", saidas == [false, false, false, true], str(saidas))
	veterano.receber_golpe(santo.golpe_escudo, 1.0, santo)
	saidas = _cortar_seguido(veterano, santo, 1)
	_conferir("depois do escudo o corte volta a entrar", saidas == [false], str(saidas))
	veterano.reviver()
	_cortar_seguido(veterano, santo, 3)
	var pelas_costas := veterano.receber_golpe(santo.golpes[0], veterano.direcao, santo)
	_conferir("pelas costas ele não defende", pelas_costas != Inimigo.Resultado.BLOQUEADO, Inimigo.Resultado.keys()[pelas_costas])
	veterano.estilo = load("res://estilos/inimigos/recruta.tres")
	veterano.reviver()
	saidas = _cortar_seguido(veterano, santo, 3)
	_conferir("os outros inimigos não mudaram", true not in saidas, str(saidas))
	veterano.queue_free()
	chao.queue_free()
	await get_tree().process_frame


func _cortar_seguido(quem: Inimigo, santo: EstiloSanto, vezes: int) -> Array[bool]:
	var saidas: Array[bool] = []
	for i in vezes:
		saidas.append(quem.receber_golpe(santo.golpes[0], -quem.direcao, santo) == Inimigo.Resultado.BLOQUEADO)
	return saidas


## Um minuto e meio de jogo de cada jeito: só cortar tem de render bem menos do que variar.
func _lutar_livre() -> void:
	var so_corta := await _jogar_livre(false)
	var varia := await _jogar_livre(true)
	_conferir("só cortar é lido", so_corta["leituras"] > 0, "%d leituras" % so_corta["leituras"])
	var saldo_repetindo: int = so_corta["vitorias"] - so_corta["derrotas"]
	var saldo_variando: int = varia["vitorias"] - varia["derrotas"]
	_conferir("variar rende mais do que repetir", varia["vitorias"] >= 2 and saldo_variando > saldo_repetindo,
		"variando %d vitórias, %d derrotas e %d feridas; só cortando %d, %d e %d" % [varia["vitorias"], varia["derrotas"], varia["feridas"], so_corta["vitorias"], so_corta["derrotas"], so_corta["feridas"]])


func _jogar_livre(variar: bool) -> Dictionary:
	var livre: TreinoLivre = (load("res://cenas/treino_livre.tscn") as PackedScene).instantiate()
	livre.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(livre)
	_proximo_toque = 0.0
	var ferido := [0]
	livre.santo.recebeu.connect(func(resultado: Santo.Resultado) -> void:
		ferido[0] += int(resultado == Santo.Resultado.ACERTO))
	var tempo := 0.0
	while tempo < 90.0:
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		_tempo = tempo
		if not livre.santo.no_controle or get_tree().paused or not livre.recruta.vivo():
			_soltar_tudo()
			continue
		_lutar(livre.santo, livre.recruta, variar)
	_soltar_tudo()
	var placar := {"vitorias": livre.vitorias, "derrotas": livre.derrotas, "leituras": livre.leituras, "feridas": ferido[0]}
	get_tree().paused = false
	livre.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_tempo = 0.0
	_proximo_toque = 0.0
	return placar


func _lutar(santo: Santo, rival: Inimigo, variar: bool) -> void:
	var distancia := rival.global_position.x - santo.global_position.x
	var defender := variar and (rival.tempo_ate_golpe() < 0.12 or rival.estado == Inimigo.Estado.GOLPE)
	_botao("defender", defender)
	var perto := absf(distancia) < 1.5
	_botao("direita", not defender and not perto and distancia > 0.0)
	_botao("esquerda", not defender and not perto and distancia < 0.0)
	if defender or not perto:
		return
	if variar and rival.tonto():
		if _pode_tocar(0.7):
			_tocar("golpe_escudo")
	elif variar and (rival.lendo() or rival.estado == Inimigo.Estado.AVISO):
		return
	elif _pode_tocar(0.2):
		_tocar("atacar")


# A aula


func _abrir(parte: CenaTreino.Parte) -> void:
	CenaTreino.comecar_em = parte
	_cena = (load("res://cenas/treino.tscn") as PackedScene).instantiate()
	_cena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_cena)


func _fechar() -> void:
	_soltar_tudo()
	get_tree().paused = false
	_cena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _jogar_a_aula() -> void:
	_abrir(CenaTreino.Parte.ABERTURA)
	_cena.falou.connect(func(id: String) -> void:
		_ditas.append(id)
		_ultimo_avanco = _tempo)
	_cena.marcou.connect(_ao_marcar)
	while not _cena.acabou and _tempo < LIMITE and _tempo - _ultimo_avanco < SEM_AVANCO:
		await get_tree().physics_frame
		_tempo += get_physics_process_delta_time()
		_jogar()
	_soltar_tudo()
	_conferir("a cena chega ao fim", _cena.acabou, "%.0f s de jogo, parte %s" % [_tempo, CenaTreino.Parte.keys()[_cena.parte]])
	var esperadas: Array[String] = []
	esperadas.assign(FalasTreino.FALAS.keys())
	var unicas: Array[String] = []
	for id in _ditas:
		if id not in unicas:
			unicas.append(id)
	_conferir("todas as falas aprovadas, na ordem", unicas == esperadas, "%d de %d" % [unicas.size(), esperadas.size()])
	var ordem: Array[String] = []
	for momento: String in _momentos:
		if momento in MOMENTOS:
			ordem.append(momento)
	_conferir("momentos na ordem", ordem == MOMENTOS, ", ".join(ordem) if ordem != MOMENTOS else "%d" % ordem.size())
	_conferir("a turma se embola a cada erro", _cena.erros >= 4, "%d erros de propósito" % _cena.erros)
	_conferir("ninguém morreu no quartel", _cena.recruta.vida > 0 and _cena.sentinela.vida > 0, "recruta %d, sentinela %d" % [_cena.recruta.vida, _cena.sentinela.vida])
	for momento in ["controle", "corte", "defesa", "esquiva", "escudo", "homem_cansado", "costas", "incenso"]:
		print("   %s aos %.0f s" % [momento, _momentos.get(momento, -1.0)])
	await _fechar()


func _ao_marcar(momento: String) -> void:
	_ultimo_avanco = _tempo
	if not _momentos.has(momento):
		_momentos[momento] = _tempo
	if momento == "errou":
		_erros_por_parte[_cena.parte] = _erros_por_parte.get(_cena.parte, 0) + 1


func _ja_errou() -> bool:
	return _erros_por_parte.has(_cena.parte)


func _pode_tocar(intervalo: float) -> bool:
	if _tempo < _proximo_toque:
		return false
	_proximo_toque = _tempo + intervalo
	return true


func _jogar() -> void:
	var santo := _cena.santo
	if not santo.no_controle:
		_soltar_tudo()
		return
	if not _cena.praticando:
		_botao("direita", true)
		return
	match _cena.parte:
		CenaTreino.Parte.CORTE:
			_cortar(santo)
		CenaTreino.Parte.DEFESA:
			_defender(_cena.certos == 0 and not _ja_errou())
		CenaTreino.Parte.ESQUIVA:
			_esquivar(santo)
		CenaTreino.Parte.ESCUDO:
			if _cena.get("_lutando"):
				_lutar(santo, _cena.recruta, true)
			else:
				_bater_com_o_escudo()
		CenaTreino.Parte.COSTAS:
			_chegar_por_tras(santo)


## No combo, a primeira tentativa para no segundo corte.
func _cortar(santo: Santo) -> void:
	var combo: bool = _cena.get("_combo")
	if combo and not _ja_errou():
		if santo.golpe_em_curso() < 0 and _pode_tocar(3.0):
			_tocar("atacar")
	elif _pode_tocar(0.2 if combo else 1.4):
		_tocar("atacar")


func _defender(errar: bool) -> void:
	var recruta := _cena.recruta
	if errar:
		_botao("defender", false)
		return
	_botao("defender", recruta.tempo_ate_golpe() < (0.06 if _cena.get("_parry") or _cena.parte == CenaTreino.Parte.ESCUDO else 0.35) or recruta.estado == Inimigo.Estado.GOLPE)


func _esquivar(santo: Santo) -> void:
	_botao("direita", santo.global_position.x < CenaTreino.X_DA_ESQUIVA - 0.3 and santo.estado == Santo.Estado.NORMAL)
	var flecha: Variant = _cena.get("_flecha")
	if not _ja_errou() or not is_instance_valid(flecha):
		return
	var longe: float = (flecha as Virote).global_position.x - santo.global_position.x
	if longe > 0.0 and longe < 1.5 and santo.estado == Santo.Estado.NORMAL and _pode_tocar(0.5):
		_tocar("esquivar")


func _bater_com_o_escudo() -> void:
	if _cena.get("_meta") == 0:
		_defender(false)
		return
	if (_cena.escudo_baixo or not _ja_errou()) and _pode_tocar(0.9):
		_tocar("golpe_escudo")


## Na primeira vez vai correndo; a sentinela tem de ouvir.
func _chegar_por_tras(santo: Santo) -> void:
	var falta := _cena.sentinela.global_position.x - santo.global_position.x
	_botao("baixo", _ja_errou())
	_botao("direita", falta > 1.0)
	if falta < 1.2 and _pode_tocar(0.6):
		_tocar("golpe_escudo")


## Cada parte também tem de abrir sozinha, porque Enter pula de uma para a outra.
func _comecar_em_cada_parte() -> void:
	for parte: CenaTreino.Parte in [CenaTreino.Parte.CORTE, CenaTreino.Parte.DEFESA, CenaTreino.Parte.ESQUIVA, CenaTreino.Parte.ESCUDO, CenaTreino.Parte.COSTAS, CenaTreino.Parte.INCENSO]:
		_abrir(parte)
		await _esperar(3.0)
		var santo := _cena.santo
		_conferir("começar em %s" % CenaTreino.Parte.keys()[parte], _cena.parte == parte and santo.is_on_floor(), "x = %.1f" % santo.global_position.x)
		if parte == CenaTreino.Parte.ESQUIVA:
			await _perder_de_proposito()
		await _fechar()


## Derrota: a imagem congela, o anjo fala e o santo volta com a vida cheia.
func _perder_de_proposito() -> void:
	while not _cena.praticando:
		await get_tree().physics_frame
	_cena.santo.receber_golpe(500, 40.0, false)
	await _esperar(1.0)
	var parado := get_tree().paused
	await _esperar(6.0)
	_conferir("derrota congela e devolve o santo", parado and not get_tree().paused and _cena.derrotas == 1 and _cena.santo.vida > 90, "vida %d" % _cena.santo.vida)
