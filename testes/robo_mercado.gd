extends Node
## Robô da cena S1B (o mercado): joga cada caminho do pão com os botões do jogador, confere as falas
## aprovadas, as regras da rua e que ninguém sai sem o pão.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_mercado.tscn
## Para rodar só um pedaço, depois de "--": fonte, deposito, soldado, tudo ou partes.

const LIMITE := 420.0
const NOMES := {"fonte": ["por_que", "sede"], "deposito": [], "soldado": ["fala_baixo", "sono"]}
const DA_PADEIRA: Array[String] = ["um_grao", "esquecer", "eu_nao"]

var _falhas := 0
var _cena: CenaMercado
var _tempo := 0.0
var _ditas: Array[String] = []
var _momentos: Dictionary[String, float] = {}
var _apertando := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	var pedacos := OS.get_cmdline_user_args()
	for caminho: String in NOMES:
		if pedacos.is_empty() or caminho in pedacos:
			await _jogar([caminho] as Array[String], false)
	if pedacos.is_empty() or "tudo" in pedacos:
		await _jogar(["soldado", "deposito", "fonte"] as Array[String], true)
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


## Segura só este botão. Vazio: solta tudo.
func _segurar(acao: String) -> void:
	if acao == _apertando:
		return
	if _apertando != "":
		_enviar(_apertando, false)
	_apertando = acao
	if acao != "":
		_enviar(acao, true)


func _abrir(parte: CenaMercado.Parte) -> void:
	_tempo = 0.0
	_ditas.clear()
	_momentos.clear()
	CenaMercado.comecar_em = parte
	_cena = (load("res://cenas/mercado.tscn") as PackedScene).instantiate()
	_cena.process_mode = Node.PROCESS_MODE_PAUSABLE
	_cena.falou.connect(func(id: String) -> void: _ditas.append(id))
	_cena.marcou.connect(func(momento: String) -> void: _momentos.get_or_add(momento, _tempo))
	add_child(_cena)


func _fechar() -> void:
	_segurar("")
	get_tree().paused = false
	_cena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _quadro() -> void:
	await get_tree().physics_frame
	_tempo += get_physics_process_delta_time()


## Anda até x com os botões. Falso se o tempo acabou ou a cena terminou antes.
func _ir_ate(x: float, folga := 0.2) -> bool:
	while _tempo < LIMITE and not _cena.acabou:
		var falta := x - _cena.santo.global_position.x
		if absf(falta) < folga:
			_segurar("")
			return true
		_segurar(("direita" if falta > 0.0 else "esquerda") if _cena.santo.no_controle else "")
		await _quadro()
	return false


## Espera o ponto ficar ao alcance e aperta o botão até ele ser usado.
func _usar(nome: String) -> bool:
	var ponto := _cena.pontos[nome]
	while _tempo < LIMITE and not ponto.ativa:
		await _quadro()
	var usou := [false]
	ponto.usada.connect(func() -> void: usou[0] = true, CONNECT_ONE_SHOT)
	while _tempo < LIMITE and not usou[0]:
		if absf(_cena.santo.global_position.x - ponto.global_position.x) > ponto.alcance * 0.6:
			await _ir_ate(ponto.global_position.x, 0.3)
		if ponto.segurar > 0.0:
			_segurar("interagir")
			await _quadro()
		else:
			_segurar("")
			_enviar("interagir", true)
			await _quadro()
			await _quadro()
			_enviar("interagir", false)
			await _quadro()
	_segurar("")
	return usou[0]


func _esperar_por(condicao: Callable) -> bool:
	while _tempo < LIMITE and not condicao.call():
		await _quadro()
	return condicao.call()


func _jogar(quais: Array[String], conversar: bool) -> void:
	print("--- caminho: ", ", ".join(quais))
	_abrir(CenaMercado.Parte.ABERTURA)
	await _esperar_por(func() -> bool: return _cena.santo.no_controle)
	_conferir("o jogador recebe o controle", _cena.santo.no_controle, "aos %.1f s" % _tempo)
	if conversar:
		for id: String in ["verdureiro", "velha"]:
			await _usar(id)
			await _esperar_por(func() -> bool: return id in _cena.ouvidas)
	await _esperar_por_andando("padaria")
	await _esperar_por(func() -> bool: return "eu_nao" in _ditas and _cena.santo.no_controle)
	_conferir("a padeira explica a regra", _ditas.filter(func(id: String) -> bool: return id in DA_PADEIRA) == DA_PADEIRA, "aos %.1f s" % _tempo)
	if conversar:
		await _subir_na_galeria()
	else:
		await _tentar_sair_sem_pao()
	for caminho in quais:
		var falas_antes := _ditas.size()
		match caminho:
			"fonte":
				await _pela_fonte()
			"deposito":
				await _pelo_deposito()
			"soldado":
				await _usar("veterano")
		await _esperar_por(func() -> bool: return caminho in _cena.caminhos and _cena.santo.no_controle)
		var novas := _ditas.slice(falas_antes).filter(func(id: String) -> bool: return FalasMercado.FALAS.has(id))
		_conferir("caminho %s dá o pão" % caminho, _cena.tem_pao and caminho in _cena.caminhos, "aos %.1f s" % _tempo)
		_conferir("falas do caminho %s" % caminho, novas == NOMES[caminho], ", ".join(novas))
	if conversar:
		for id: String in ["pedreiro", "homem_da_fila", "oleiro"]:
			await _usar(id)
			await _esperar_por(func() -> bool: return id in _cena.ouvidas)
		_conferir("as seis conversas da rua", _cena.ouvidas.size() == FalasMercado.RUA.size(), ", ".join(_cena.ouvidas))
	while _tempo < LIMITE and not _momentos.has("saida"):
		_segurar("direita" if _cena.santo.no_controle else "")
		await _quadro()
	_segurar("")
	await _esperar_por(func() -> bool: return _cena.acabou)
	_conferir("ele guarda o pão e a cena termina", _cena.acabou and _momentos.has("pao_guardado"), "%.0f s" % _tempo)
	_conferir("no fim, o vigia está no posto e a fila queima incenso", _cena.fila.guardada and _cena.vigia.visible and _momentos.has("grao"), "fogo aceso %d vezes" % _cena.fila.altar.queimados)
	if quais.size() == 3:
		var faltam := FalasMercado.FALAS.keys().filter(func(id: String) -> bool: return id not in _ditas)
		_conferir("as sete falas aprovadas foram ditas", faltam.is_empty(), "faltam %d" % faltam.size())
	await _fechar()


func _esperar_por_andando(momento: String) -> void:
	while _tempo < LIMITE and not _momentos.has(momento):
		_segurar("direita" if _cena.santo.no_controle else "")
		await _quadro()
	_segurar("")


func _tentar_sair_sem_pao() -> void:
	var fim := _tempo + 21.0
	while _tempo < fim:
		_segurar("direita" if _cena.santo.no_controle else "")
		await _quadro()
	_segurar("")
	var x := _cena.santo.global_position.x
	_conferir("sem pão, ele não sai da rua", not _momentos.has("saida") and x > 52.0 and x < 54.0, "parou em x = %.1f" % x)
	_conferir("a mulher é mandada embora sem água", await _esperar_por(func() -> bool: return _momentos.has("mulher_sentada")), "aos %.1f s" % _momentos.get("mulher_sentada", -1.0))


func _subir_na_galeria() -> void:
	await _ir_ate(_cena.get_node("Escada").position.x, 0.15)
	_segurar("cima")
	await _esperar_por(func() -> bool: return _cena.santo.estado == Santo.Estado.NORMAL and _cena.santo.global_position.y > Mercado.ALTURA_DA_GALERIA - 0.1)
	_segurar("")
	_conferir("a escada leva à galeria", _cena.santo.global_position.y > 3.0, "y = %.2f" % _cena.santo.global_position.y)
	await _usar("lavadeira")
	await _esperar_por(func() -> bool: return "lavadeira" in _cena.ouvidas)
	_segurar("baixo")
	await _esperar_por(func() -> bool: return _cena.santo.global_position.y < 1.0)
	_segurar("")
	_conferir("e dá para descer", _cena.santo.global_position.y < 1.0, "y = %.2f" % _cena.santo.global_position.y)


func _pela_fonte() -> void:
	if not _momentos.has("mulher_sentada"):
		await _ir_ate(39.0)
	await _usar("jarro")
	await _esperar_por(func() -> bool: return _momentos.has("jarro") and _cena.santo.no_controle)
	_conferir("com o vigia no posto, a bica não se oferece", not _cena.pontos["bica"].ativa, "ele precisa ser dispensado")
	await _usar("vigia")
	await _esperar_por(func() -> bool: return _momentos.has("vigia_dispensado") and _cena.santo.no_controle)
	var passou := [false]
	_cena.fila.passou_sem_queimar.connect(func() -> void: passou[0] = true)
	await _usar("bica")
	await _esperar_por(func() -> bool: return _momentos.has("jarro_cheio") and _cena.santo.no_controle)
	await _esperar_por(func() -> bool: return passou[0])
	_conferir("sem o vigia, a fila passa direto pelo altar", passou[0], "aos %.1f s" % _tempo)
	await _usar("agua")


func _pelo_deposito() -> void:
	await _esperar_por(func() -> bool: return _cena.padeira.position.x > 28.0)
	var levados := 0
	while _tempo < LIMITE and _cena.sacos_no_deposito < CenaMercado.SACOS and levados < CenaMercado.SACOS:
		if _cena.pontos["carroca"].ativa:
			await _usar("carroca")
			await _esperar_por(func() -> bool: return _cena.santo.no_controle)
			await _usar("deposito")
			levados += 1
			await _esperar_por(func() -> bool: return _cena.santo.no_controle)
		await _quadro()
	_conferir("ele leva três sacos e ela, dois", levados == 3 and _cena.sacos_no_deposito == 5, "%d levados, %d no depósito" % [levados, _cena.sacos_no_deposito])
	await _usar("padeira")


func _comecar_em_cada_parte() -> void:
	print("--- começar em cada parte")
	_abrir(CenaMercado.Parte.RUA)
	await _esperar_por(func() -> bool: return _cena.santo.no_controle)
	_conferir("começar em RUA", _cena.santo.global_position.x < 2.0, "x = %.1f" % _cena.santo.global_position.x)
	await _fechar()
	_abrir(CenaMercado.Parte.SAIDA)
	await _esperar_por(func() -> bool: return _cena.acabou)
	_conferir("começar em SAIDA", _cena.acabou and _momentos.has("pao_guardado"), "%.0f s" % _tempo)
	await _fechar()
