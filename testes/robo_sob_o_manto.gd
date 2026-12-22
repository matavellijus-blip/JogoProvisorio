extends Node
## Robô da cena S2 ("Sob o manto"): joga com os botões do jogador e confere as falas aprovadas, o passo de
## oficial, os guardas que estranham quem corre ou para, o pão, a porta que ele não alcança e o sinal.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_sob_o_manto.tscn
## Para rodar só um pedaço, depois de "--": certo, errado ou partes.

const LIMITE := 420.0

var _falhas := 0
var _cena: CenaSobOManto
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


func _abrir(parte: CenaSobOManto.Parte) -> void:
	_tempo = 0.0
	_ditas.clear()
	_momentos.clear()
	CenaSobOManto.comecar_em = parte
	_cena = (load("res://cenas/sob_o_manto.tscn") as PackedScene).instantiate()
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
	print("--- em passo de oficial, falando com todos")
	_abrir(CenaSobOManto.Parte.CHEGADA)
	await _controle()
	_conferir("o jogador recebe o controle", _cena.santo.no_controle, "aos %.1f s" % _tempo)
	await _usar("zoe")
	await _controle()
	await _usar("nicostrato")
	await _controle()
	var maior := _cena.vigilancia.maior_suspeita()
	_conferir("ninguém barra quem anda como oficial", _cena.barrado == 0, "suspeita %.2f" % maior)
	var conversas := _ditas.filter(func(id: String) -> bool: return FalasSobOManto.CONVERSAS.has(id))
	_conferir("todo aviso de conversa produz fala", _momentos.has("zoe") and _momentos.has("nicostrato") and conversas == FalasSobOManto.CONVERSAS.keys(), ", ".join(_ditas))
	await _ir_ate(17.2)
	await _esperar_por(func() -> bool: return _cena.pontos["porta"].ativa)
	var fim := _tempo + 3.0
	while _tempo < fim:
		_segurar(["direita"])
		await _quadro()
	_segurar([])
	_conferir("sem ordem, a porta não abre", _x() < 18.4 and not _cena._porta_do_quarto.aberta, "parou em x = %.1f" % _x())
	await _usar("porta")
	await _esperar_por(func() -> bool: return _momentos.has("quarto") and _cena.santo.no_controle)
	await _usar("pao")
	await _esperar_por(func() -> bool: return _momentos.has("falta_o_sinal"))
	_conferir("o pão é partido em dois", _momentos.has("pao_partido"), "aos %.1f s" % _tempo)
	await _apertar()
	await _esperar_por(func() -> bool: return _momentos.has("zoe_viu"))
	_conferir("os gêmeos repetem o sinal e Zoé vê", _momentos.has("gemeos_repetem"), "aos %.1f s" % _tempo)
	await _esperar_por(func() -> bool: return _momentos.has("escolha") and _cena.santo.no_controle)
	_conferir("a família chega e os gêmeos abaixam a cabeça", _momentos.has("na_sombra") and _momentos.has("crianca") and _momentos.has("cabecas_baixas"), "aos %.1f s" % _tempo)
	await _tentar_sair()
	await _ir_ate(24.4)
	await _dar_o_sinal(true)
	await _esperar_por(func() -> bool: return _cena.acabou)
	_conferir("o pai fica e a porta se fecha", _momentos.has("segura_a_corrente") and _momentos.has("baixa_os_olhos") and _momentos.has("porta_fechada"), "%.0f s" % _tempo)
	var historia := _ditas.filter(func(id: String) -> bool: return FalasSobOManto.FALAS.has(id))
	_conferir("as catorze falas, na ordem do roteiro", historia == FalasSobOManto.FALAS.keys(), "%d ditas" % historia.size())
	await _fechar()


## Vai para a porta da rua. Os passos têm de ficar mais lentos a cada metro, até parar.
func _tentar_sair() -> void:
	var medidas: Array[float] = []
	for x: float in [20.0, 17.0, 15.0]:
		await _ir_ate(x)
		_segurar(["esquerda"])
		await _quadro()
		await _quadro()
		await _quadro()
		await _quadro()
		await _quadro()
		await _quadro()
		medidas.append(absf(_cena.santo.velocity.x))
	var fim := _tempo + 14.0
	while _tempo < fim:
		_segurar(["esquerda"])
		await _quadro()
	_segurar([])
	_conferir("para a porta, os passos pesam", medidas[0] > medidas[1] and medidas[1] > medidas[2], "%.2f, %.2f e %.2f m/s" % medidas)
	_conferir("e param antes da rua", _cena.tentou_sair and _x() > 13.0 and _x() < 14.6, "x = %.1f" % _x())


## Segura o botão. Com "soltar", larga no meio, para ver se a mão espera.
func _dar_o_sinal(soltar: bool) -> void:
	await _esperar_por(func() -> bool: return _momentos.has("pede_o_sinal"))
	var fim := _tempo + 3.0
	while _tempo < fim:
		await _quadro()
	_conferir("sem o botão, ele não faz o sinal", _cena.sinal_feito == 0.0 and not _momentos.has("sinal_a_vista"), "3 s de espera")
	_segurar(["interagir"])
	if soltar:
		await _esperar_por(func() -> bool: return _cena.sinal_feito > 0.4)
		_segurar([])
		var parado := _cena.sinal_feito
		fim = _tempo + 1.0
		while _tempo < fim:
			await _quadro()
		_conferir("se ele solta, a mão espera", absf(_cena.sinal_feito - parado) < 0.05, "%.2f" % _cena.sinal_feito)
		_segurar(["interagir"])
	await _esperar_por(func() -> bool: return _momentos.has("sinal_a_vista"))
	_segurar([])
	_conferir("ele faz o sinal na frente de todos", _cena.sinal_feito >= 1.0, "aos %.1f s" % _tempo)


func _jogar_errado() -> void:
	print("--- correndo e parando")
	_abrir(CenaSobOManto.Parte.CHEGADA)
	await _controle()
	while _tempo < LIMITE and _cena.barrado == 0:
		_segurar(["direita", "esquivar"] as Array[String] if _cena.santo.no_controle else [] as Array[String])
		await _quadro()
	_segurar([])
	_conferir("quem corre é barrado", _cena.barrado == 1 and _x() < 0.0, "x = %.1f, aos %.1f s" % [_x(), _tempo])
	await _controle()
	await _ir_ate(6.0)
	_conferir("depois o guarda abre caminho", _x() > 5.0, "x = %.1f" % _x())
	await _esperar_por(func() -> bool: return _momentos.has("entrou"))
	var inicio := _tempo
	await _esperar_por(func() -> bool: return _cena.barrado == 2)
	_conferir("quem fica parado também é barrado", _cena.barrado == 2, "depois de %.1f s" % (_tempo - inicio))
	await _controle()
	await _ir_ate(17.0)
	_conferir("e a cena continua, sem derrota", _x() > 16.0 and _cena.parte == CenaSobOManto.Parte.CHEGADA, "x = %.1f" % _x())
	await _fechar()


func _comecar_em_cada_parte() -> void:
	print("--- começar em cada parte")
	_abrir(CenaSobOManto.Parte.QUARTO)
	await _controle()
	await _usar("pao")
	_conferir("começar em QUARTO", await _esperar_por(func() -> bool: return _momentos.has("pao_partido")), "aos %.1f s" % _tempo)
	await _fechar()
	_abrir(CenaSobOManto.Parte.VISITA)
	await _esperar_por(func() -> bool: return _momentos.has("cabecas_baixas"))
	_conferir("começar em VISITA", _ditas.size() == 5, "aos %.1f s" % _tempo)
	await _fechar()
	_abrir(CenaSobOManto.Parte.ESCOLHA)
	await _controle()
	await _ir_ate(24.4)
	_conferir("começar em ESCOLHA, indo direto aos gêmeos", await _esperar_por(func() -> bool: return _momentos.has("luz")) and not _cena.tentou_sair, "aos %.1f s" % _tempo)
	await _fechar()
	_abrir(CenaSobOManto.Parte.FALA)
	await _dar_o_sinal(false)
	await _esperar_por(func() -> bool: return _cena.acabou)
	_conferir("começar em FALA", _cena.acabou and _ditas.size() == 7, "%.0f s" % _tempo)
	await _fechar()
