extends Node
## Robô da cena S2B ("A casa do prefeito"): joga com os botões do jogador e confere as falas do roteiro, o passo
## de Cromácio, as estátuas (o ritmo das pesadas e as passagens), a luta sem mortes, o abrigo e a derrota.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_casa_do_prefeito.tscn
## Para rodar só um pedaço, depois de "--": certo, errado ou partes.

const LIMITE := 900.0

var _falhas := 0
var _cena: CenaCasaDoPrefeito
var _tempo := 0.0
var _ditas: Array[String] = []
var _momentos: Dictionary[String, float] = {}
var _apertados: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var pedacos := OS.get_cmdline_user_args()
	if pedacos.is_empty() or "certo" in pedacos:
		await _jogar_certo()
	if pedacos.is_empty() or "errado" in pedacos:
		await _jogar_errado()
	if pedacos.is_empty() or "partes" in pedacos:
		await _comecar_em_cada_parte()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1


func _enviar(acao: String, apertado: bool) -> void:
	var evento := InputEventAction.new()
	evento.action = acao
	evento.pressed = apertado
	Input.parse_input_event(evento)


## Segura só estes botões e solta os outros.
func _segurar(acoes: Array[String]) -> void:
	for acao in _apertados:
		if acao not in acoes:
			_enviar(acao, false)
	for acao in acoes:
		if acao not in _apertados:
			_enviar(acao, true)
	_apertados = acoes.duplicate()


func _abrir(parte: CenaCasaDoPrefeito.Parte) -> void:
	_tempo = 0.0
	_ditas.clear()
	_momentos.clear()
	CenaCasaDoPrefeito.comecar_em = parte
	_cena = (load("res://cenas/casa_do_prefeito.tscn") as PackedScene).instantiate()
	_cena.process_mode = Node.PROCESS_MODE_PAUSABLE
	_cena.falou.connect(func(id: String) -> void: _ditas.append(id))
	_cena.marcou.connect(func(momento: String) -> void: _momentos.get_or_add(momento, _tempo))
	add_child(_cena)


func _fechar() -> void:
	_segurar([])
	get_tree().paused = false
	_cena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _quadro() -> void:
	await get_tree().physics_frame
	_tempo += get_physics_process_delta_time()


func _x() -> float:
	return _cena.santo.global_position.x


func _esperar_por(condicao: Callable) -> bool:
	while _tempo < LIMITE and not condicao.call():
		await _quadro()
	return condicao.call()


func _controle() -> bool:
	return await _esperar_por(func() -> bool: return _cena.santo.no_controle)


## Anda até x com os botões, correndo ou não.
func _ir_ate(x: float, correndo := false, folga := 0.2) -> void:
	while _tempo < LIMITE and not _cena.acabou:
		var falta := x - _x()
		if absf(falta) < folga:
			break
		var acoes: Array[String] = []
		if _cena.santo.no_controle:
			acoes.append("direita" if falta > 0.0 else "esquerda")
			if correndo:
				acoes.append("esquivar")
		_segurar(acoes)
		await _quadro()
	_segurar([])


func _so_no_controle(acao: String) -> Array[String]:
	var acoes: Array[String] = []
	if _cena.santo.no_controle:
		acoes.append(acao)
	return acoes


func _apertar() -> void:
	_segurar(["interagir"])
	await _quadro()
	await _quadro()
	_segurar([])
	await _quadro()


## Chega perto do ponto e aperta o botão até ele ser usado.
func _usar(nome: String) -> void:
	var ponto := _cena.pontos[nome]
	var usou := [false]
	ponto.usada.connect(func() -> void: usou[0] = true, CONNECT_ONE_SHOT)
	while _tempo < LIMITE and not usou[0]:
		if absf(_x() - ponto.global_position.x) > ponto.alcance * 0.7:
			await _ir_ate(ponto.global_position.x, false, ponto.alcance * 0.6)
		else:
			await _apertar()


func _jogar_certo() -> void:
	print("--- a cena inteira, bem jogada")
	_abrir(CenaCasaDoPrefeito.Parte.CONVERSA)
	await _controle()
	_conferir("ninguém chama os guardas, e o jogador recebe o controle", _momentos.has("ninguem_chama"), "aos %.1f s" % _tempo)
	await _andar_na_galeria()
	await _esperar_por(func() -> bool: return _momentos.has("queda") and _cena.santo.no_controle)
	_conferir("o pai não bate, encosta a mão e empurra", _momentos.has("bengala_erguida") and _momentos.has("mao_no_pe") and _momentos.has("a_do_pai_caiu"), "aos %.1f s" % _tempo)
	await _derrubar("Marte", 1)
	await _derrubar("Apolo", 1)
	await _derrubar("Mercurio", -1)
	await _derrubar("Baco", -1)
	await _derrubar("Ceres", 1)
	await _derrubar("Hercules", 1)
	_conferir("seis estátuas, sem fechar passagem", _cena.derrubadas == 6 and _cena.passagens_fechadas == 0, "aos %.1f s" % _tempo)
	await _esperar_por(func() -> bool: return _momentos.has("rosto_coberto") and _cena.santo.no_controle)
	_conferir("ele olha a porta fechada, batem no portão, e Sebastião cobre o rosto", _momentos.has("porta_fechada") and _momentos.has("batidas"), "aos %.1f s" % _tempo)
	await _lutar_ate_o_fim()
	var fora := _cena.guardas.filter(func(guarda: Inimigo) -> bool: return guarda.rendido or guarda.derrubado)
	var vivos := _cena.guardas.filter(func(guarda: Inimigo) -> bool: return guarda.vida > 0)
	_conferir("os quatro guardas saem da luta, e nenhum morre", fora.size() == 4 and vivos.size() == 4, "%d no chão, %d derrota(s), vida %d" % [fora.size(), _cena.derrotas, _cena.santo.vida])
	await _esperar_por(func() -> bool: return _cena.acabou)
	_conferir("ele anda sem a bengala, chora e Sebastião a recebe", _momentos.has("anda_sem_bengala") and _momentos.has("chora") and _momentos.has("recebe_a_bengala"), "%.0f s" % _tempo)
	_conferir("as %d falas, na ordem do roteiro" % FalasCasaDoPrefeito.FALAS.size(), _ditas == FalasCasaDoPrefeito.FALAS.keys(), "%d ditas" % _ditas.size())
	await _fechar()


## Segura "direita" o tempo todo: ninguém deixa Cromácio para trás.
func _andar_na_galeria() -> void:
	var adiante := 0.0
	var comeco := _tempo
	for i in CenaCasaDoPrefeito.PARADAS.size():
		var ponto := _cena.pontos["parada_%d" % i]
		while _tempo < LIMITE and not ponto.ativa:
			_segurar(_so_no_controle("direita"))
			await _quadro()
			adiante = maxf(adiante, _x() - _cena.cromacio.position.x)
		_segurar([])
		await _usar("parada_%d" % i)
		await _esperar_por(func() -> bool: return _momentos.has("parada_%d" % i))
	_conferir("o jogador anda no passo de Cromácio", adiante < 0.6, "no máximo %.2f m à frente, %.0f s de galeria" % [adiante, _tempo - comeco])


## Vai até a estátua, segura e balança até ela cair para o lado pedido.
func _derrubar(nome: String, lado: int) -> void:
	var estatua := _cena.estatuas[nome]
	var antes := _cena.derrubadas
	await _controle()
	await _usar(nome)
	await _esperar_por(func() -> bool: return _cena.segurada == estatua and estatua._mostrando)
	var espera := _tempo + 2.6
	while _tempo < espera:
		await _quadro()
	var inicio := _tempo
	while _tempo < inicio + 30.0 and estatua.de_pe():
		# Pesada: ajuda a ir para o outro lado, sem exagero, e na volta empurra para o lado certo.
		var agora := lado
		var indo_ao_contrario := estatua._giro * lado < 0.0 or absf(estatua._giro) < 0.01 and absf(estatua.inclinada) < 0.01
		if estatua.pesada and indo_ao_contrario and estatua.inclinada * lado > -0.1:
			agora = -lado
		_segurar(["direita" if agora > 0 else "esquerda"])
		await _quadro()
	_segurar([])
	await _esperar_por(func() -> bool: return _cena.derrubadas > antes)
	_conferir("%s cai para a %s" % [nome, "direita" if lado > 0 else "esquerda"], estatua.lado_da_queda == lado, "%.1f s de esforço" % (_tempo - inicio))


## Pega o escudo, vai ao pátio e luta: apara, golpeia quem descansa e usa o escudo em quem está tonto.
func _lutar_ate_o_fim() -> void:
	await _usar("escudo")
	await _esperar_por(func() -> bool: return _momentos.has("pegou_o_escudo") and _cena.santo.no_controle)
	while _tempo < LIMITE and not _momentos.has("portao_cede"):
		_segurar(_so_no_controle("esquerda"))
		await _quadro()
	_segurar([])
	while _tempo < LIMITE and not _momentos.has("fim"):
		_lutar_bem()
		await _quadro()
	_segurar([])


func _lutar_bem() -> void:
	var santo := _cena.santo
	if not santo.no_controle:
		_segurar([])
		return
	var perto: Inimigo = null
	for guarda in _cena.guardas:
		if guarda.vivo() and guarda.is_physics_processing() and (perto == null or absf(guarda.global_position.x - _x()) < absf(perto.global_position.x - _x())):
			perto = guarda
	if perto == null:
		_segurar([])
		return
	var acoes: Array[String] = []
	var falta := perto.global_position.x - _x()
	var frente := "direita" if falta > 0.0 else "esquerda"
	for no in _cena.find_children("*", "Virote", true, false) + _virotes():
		var lanca := no as Virote
		if absf(lanca.global_position.x - _x()) < 3.5 and (lanca.global_position.x - _x()) * lanca.direcao < 0.0:
			_segurar(["defender"])
			return
	if perto.estado == Inimigo.Estado.AVISO and absf(falta) < 3.4 and perto.tempo_ate_golpe() < 0.1:
		acoes.append("defender")
	elif perto.estado == Inimigo.Estado.GOLPE and absf(falta) < 3.4:
		acoes.append("defender")
	elif perto.tonto():
		if absf(falta) > 1.5:
			acoes.append(frente)
		elif santo.estado == Santo.Estado.NORMAL and "golpe_escudo" not in _apertados:
			acoes.append("golpe_escudo")
	elif perto.estado == Inimigo.Estado.AVISO and absf(falta) < 3.4:
		pass
	elif absf(falta) > 1.7:
		acoes.append(frente)
	elif santo.folego > 45.0 and "atacar" not in _apertados and santo.estado == Santo.Estado.NORMAL:
		acoes.append("atacar")
	_segurar(acoes)


func _virotes() -> Array[Node]:
	return _cena.get_node("Patrulha").get_children().filter(func(no: Node) -> bool: return no is Virote)


func _jogar_errado() -> void:
	print("--- fechando passagens")
	_abrir(CenaCasaDoPrefeito.Parte.QUEDA)
	await _controle()
	var marte := _cena.estatuas["Marte"]
	await _usar("Marte")
	await _esperar_por(func() -> bool: return marte._mostrando)
	var fim := _tempo + 6.0
	while _tempo < fim:
		_segurar(["direita"])
		await _quadro()
	_conferir("a pesada não cai com um empurrão só", marte.de_pe(), "inclinação %.2f de %.2f" % [marte.inclinada, Estatua.LIMITE])
	_segurar([])
	await _apertar()
	await _controle()
	_conferir("o botão larga a estátua", _cena.segurada == null, "aos %.1f s" % _tempo)
	await _derrubar("Marte", -1)
	_conferir("os pedaços fecham a passagem", _cena.passagens_fechadas == 1 and marte.entulho != null, "aos %.1f s" % _tempo)
	await _controle()
	fim = _tempo + 3.0
	while _tempo < fim:
		_segurar(["esquerda"])
		await _quadro()
	_segurar([])
	_conferir("e ninguém passa por cima deles", _x() > 25.0, "x = %.1f" % _x())
	while _tempo < LIMITE and not _momentos.has("abriu_a_passagem"):
		_segurar(["interagir"])
		await _quadro()
	_segurar([])
	await _ir_ate(20.0)
	_conferir("até que ele os tira dali", _x() < 21.0, "x = %.1f" % _x())
	await _fechar()
	print("--- abrigo e derrota")
	_abrir(CenaCasaDoPrefeito.Parte.LUTA)
	await _controle()
	await _usar("escudo")
	await _controle()
	while _tempo < LIMITE and not _momentos.has("onda_0"):
		_segurar(_so_no_controle("esquerda"))
		await _quadro()
	_segurar([])
	await _ir_ate(8.6)
	var vida := _cena.santo.vida
	var lancas: Array[Node] = []
	fim = _tempo + 12.0
	while _tempo < fim:
		_segurar(["cima"])
		# Só o que atira fica na luta, para medir o abrigo.
		_cena.guardas[0].set_physics_process(false)
		await _quadro()
		for no in _cena.find_children("*", "Virote", true, false):
			if no not in lancas:
				lancas.append(no)
	_conferir("atrás do pedestal, as lanças passam", _momentos.has("abrigou") and lancas.size() > 1 and _cena.santo.vida == vida, "%d lanças, vida %d de %d" % [lancas.size(), _cena.santo.vida, vida])
	_segurar([])
	_cena.guardas[0].set_physics_process(true)
	while _tempo < LIMITE and _cena.derrotas == 0:
		_segurar([])
		await _quadro()
	_conferir("quem não se defende perde", _cena.derrotas == 1, "aos %.1f s" % _tempo)
	await _esperar_por(func() -> bool: return not get_tree().paused and _cena.santo.no_controle and _cena.santo.estado == Santo.Estado.NORMAL and _cena.santo.vida > 60)
	_conferir("e volta ao ponto anterior", absf(_x() - CenaCasaDoPrefeito.X_DA_LUTA) < 2.5, "x = %.1f, vida %d" % [_x(), _cena.santo.vida])
	await _fechar()


func _comecar_em_cada_parte() -> void:
	print("--- começar em cada parte")
	_abrir(CenaCasaDoPrefeito.Parte.GALERIA)
	await _andar_na_galeria()
	await _fechar()
	_abrir(CenaCasaDoPrefeito.Parte.CULPA)
	_conferir("começar em CULPA", await _esperar_por(func() -> bool: return _momentos.has("a_do_pai_caiu")), "aos %.1f s" % _tempo)
	await _fechar()
	_abrir(CenaCasaDoPrefeito.Parte.LUTA)
	_conferir("começar em LUTA", await _controle(), "aos %.1f s" % _tempo)
	await _fechar()
	_abrir(CenaCasaDoPrefeito.Parte.FIM)
	_conferir("começar em FIM", await _esperar_por(func() -> bool: return _cena.acabou), "%.0f s" % _tempo)
	await _fechar()
