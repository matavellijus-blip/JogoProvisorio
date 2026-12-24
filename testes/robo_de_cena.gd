class_name RoboDeCena
extends Node
## O que todo robô de cena da fase sabe fazer: abrir a cena em uma parte, apertar os botões do jogador, andar,
## usar um ponto de interação, lutar bem e conferir as falas. Cada robô herda daqui e escreve os seus pedaços.

const LIMITE := 900.0

var _falhas := 0
var _cena: CenaDeLuta
var _tempo := 0.0
var _ditas: Array[String] = []
var _momentos: Dictionary[String, float] = {}
var _apertados: Array[String] = []


## Os pedaços do teste, pelo nome que se escreve depois de "--". Com "parar", o robô para na primeira falha.
func _pedacos() -> Dictionary[String, Callable]:
	return {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var pedidos := Array(OS.get_cmdline_user_args())
	# "semente=3" muda a sorte da luta, para medir se ela é justa e não só possível.
	for pedido: String in pedidos.filter(func(texto: String) -> bool: return texto.begins_with("semente=")):
		seed(int(pedido.trim_prefix("semente=")))
		pedidos.erase(pedido)
	var todos := _pedacos()
	for nome in todos:
		if pedidos.is_empty() or nome in pedidos:
			print("--- ", nome)
			await todos[nome].call()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe := "") -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe if detalhe != "" else "aos %.1f s" % _tempo])
	if not certo:
		_falhas += 1
		if "parar" in OS.get_cmdline_user_args():
			get_tree().quit(1)


## As falas ditas são as do roteiro, na ordem.
func _conferir_falas(falas: Dictionary) -> void:
	var faltam := falas.keys().filter(func(id: String) -> bool: return id not in _ditas)
	_conferir("as %d falas, na ordem do roteiro" % falas.size(), _ditas == falas.keys(), "%d ditas, faltam %s" % [_ditas.size(), faltam])


func _abrir(caminho: String, parte := 0) -> void:
	_tempo = 0.0
	_ditas.clear()
	_momentos.clear()
	CenaDeLuta.comecar_em = parte
	_cena = (load(caminho) as PackedScene).instantiate()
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


func _enviar(acao: String, apertado: bool) -> void:
	var evento := InputEventAction.new()
	evento.action = acao
	evento.pressed = apertado
	Input.parse_input_event(evento)


## Segura só estes botões e solta os outros.
func _segurar(acoes: Array) -> void:
	for acao in _apertados:
		if acao not in acoes:
			_enviar(acao, false)
	for acao: String in acoes:
		if acao not in _apertados:
			_enviar(acao, true)
	_apertados.assign(acoes)


func _toque(acao := "interagir") -> void:
	_segurar([acao])
	await _quadro()
	await _quadro()
	_segurar([])
	await _quadro()


func _x() -> float:
	return _cena.santo.global_position.x


func _esperar_por(condicao: Callable, prazo := LIMITE) -> bool:
	var fim := minf(_tempo + prazo, LIMITE)
	while _tempo < fim and not condicao.call():
		await _quadro()
	return condicao.call()


func _momento(nome: String, prazo := LIMITE) -> bool:
	return await _esperar_por(func() -> bool: return _momentos.has(nome), prazo)


func _controle() -> bool:
	return await _esperar_por(func() -> bool: return _cena.santo.no_controle)


func _esperar(segundos: float) -> void:
	var fim := _tempo + segundos
	while _tempo < fim:
		await _quadro()


func _ir_ate(x: float, folga := 0.2) -> void:
	while _tempo < LIMITE and not _cena.acabou:
		var falta := x - _x()
		if absf(falta) < folga:
			break
		_segurar(["direita" if falta > 0.0 else "esquerda"] if _cena.santo.no_controle else [])
		await _quadro()
	_segurar([])


## Chega perto do ponto e aperta o botão até ele ser usado.
func _usar(nome: String) -> void:
	var ponto := _cena.pontos[nome]
	var usou := [false]
	ponto.usada.connect(func() -> void: usou[0] = true, CONNECT_ONE_SHOT)
	while _tempo < LIMITE and not usou[0]:
		if absf(_x() - ponto.global_position.x) > ponto.alcance * 0.7:
			await _ir_ate(ponto.global_position.x, ponto.alcance * 0.6)
		elif ponto.segurar > 0.0:
			_segurar(["interagir"])
			await _quadro()
		else:
			await _toque()
	_segurar([])


var _proximo_rastro := 0.0


## Com "rastro", escreve de três em três segundos onde o santo está.
func _rastro() -> void:
	if _tempo > _proximo_rastro and "rastro" in OS.get_cmdline_user_args():
		_proximo_rastro = _tempo + 3.0
		print("  %.0f s, x %.1f y %.2f z %.2f, estado %d, controle %s, vel %s" % [_tempo, _x(), _cena.santo.global_position.y, _cena.santo.global_position.z, _cena.santo.estado, _cena.santo.no_controle, _cena.santo.velocity], _apertados, _cena.santo.travadas)


## Luta até o momento marcado: apara, golpeia quem descansa e usa o escudo em quem está tonto.
func _lutar_ate(momento: String, prazo := 260.0) -> bool:
	var fim := minf(_tempo + prazo, LIMITE)
	var proximo := 0.0
	while _tempo < fim and not _momentos.has(momento):
		_lutar_bem()
		if _tempo > proximo and "rastro" in OS.get_cmdline_user_args():
			proximo = _tempo + 2.0
			print("  %.0f s, x %.1f vida %d estado %d, %s" % [_tempo, _x(), _cena.santo.vida, _cena.santo.estado, _cena.na_luta.map(func(guarda: Inimigo) -> String: return "%.1f/%d/%d" % [guarda.global_position.x, guarda.vida, guarda.estado])], _apertados)
		await _quadro()
	_segurar([])
	return _momentos.has(momento)


func _lutar_bem() -> void:
	var santo := _cena.santo
	var perto: Inimigo = null
	for guarda in _cena.na_luta:
		if guarda.vivo() and (perto == null or absf(guarda.global_position.x - _x()) < absf(perto.global_position.x - _x())):
			perto = guarda
	if not santo.no_controle or perto == null:
		_segurar([])
		return
	for filho in _cena.get_children():
		var flecha := filho as Virote
		if flecha != null and absf(flecha.global_position.x - _x()) < 3.0 and (flecha.global_position.x - _x()) * flecha.direcao < 0.0:
			_segurar(["defender"])
			return
	var acoes: Array[String] = []
	var falta := perto.global_position.x - _x()
	var frente := "direita" if falta > 0.0 else "esquerda"
	var ameaca := perto
	for guarda in _cena.na_luta:
		if guarda.vivo() and guarda.estado in [Inimigo.Estado.AVISO, Inimigo.Estado.GOLPE] and absf(guarda.global_position.x - _x()) < 3.4 and not guarda.ataque.dispara_virote:
			ameaca = guarda
	var perigo := absf(ameaca.global_position.x - _x())
	if ameaca.estado == Inimigo.Estado.AVISO and perigo < 3.4 and ameaca.tempo_ate_golpe() < 0.1 or ameaca.estado == Inimigo.Estado.GOLPE and perigo < 3.4:
		acoes.append("defender")
	elif perto.tonto():
		if absf(falta) > 1.5:
			acoes.append(frente)
		elif santo.estado == Santo.Estado.NORMAL and "golpe_escudo" not in _apertados:
			acoes.append("golpe_escudo")
	elif ameaca.estado == Inimigo.Estado.AVISO and perigo < 3.4:
		pass
	elif absf(falta) > 1.7:
		acoes.append(frente)
	elif santo.folego > 45.0 and "atacar" not in _apertados and santo.estado == Santo.Estado.NORMAL:
		acoes.append("atacar")
	_segurar(acoes)


## Ninguém da luta morreu: todos estão no chão ou se renderam, com vida.
func _ninguem_morreu(quais: Array[Inimigo]) -> bool:
	return quais.all(func(guarda: Inimigo) -> bool: return guarda.vida > 0 and (guarda.rendido or guarda.derrubado))
