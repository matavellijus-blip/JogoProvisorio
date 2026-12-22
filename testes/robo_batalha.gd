extends Node
## Robô da batalha de Joana: confere as regras e mede o equilíbrio com três tipos de jogador.
## Rodar: godot --headless --fixed-fps 120 res://testes/robo_batalha.tscn
## Opções depois de "--": lutas=N, so=parada, so=afobada ou so=atenta, so=regras, semente=N,
## filme (uma batalha atenta, sem conferir), e o nome de um número das regras para experimentar, como cura=0.5.

const TEMPO_MAXIMO := 330.0
const ACOES: Array[String] = ["esquerda", "direita"]

var _falhas := 0
var _batalha: BatalhaJoana
var _lutas := 6
var _so := ""
var _filme := false
var _tempo := 0.0
var _experimentos: Dictionary[String, float] = {}


func _ready() -> void:
	var semente := 7
	for opcao in OS.get_cmdline_user_args():
		if opcao.begins_with("lutas="):
			_lutas = int(opcao.trim_prefix("lutas="))
		elif opcao.begins_with("so="):
			_so = opcao.trim_prefix("so=")
		elif opcao.begins_with("semente="):
			semente = int(opcao.trim_prefix("semente="))
		elif opcao == "filme":
			_filme = true
		elif "=" in opcao:
			_experimentos[opcao.get_slice("=", 0)] = float(opcao.get_slice("=", 1))
	seed(semente)
	if _filme:
		await _filmar()
		get_tree().quit()
		return
	if _so in ["", "regras"]:
		await _conferir_bencaos()
		await _conferir_perigos()
		await _conferir_cavalaria()
	await _medir("parada", 0, 0)
	await _medir("afobada", 0, int(_lutas * 0.5))
	await _medir("atenta", ceili(_lutas * 0.65), _lutas)
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1


func _nova_batalha(com_perigos := true) -> void:
	if _batalha != null:
		_batalha.queue_free()
		await get_tree().physics_frame
	for acao in ACOES:
		_botao(acao, false)
	_batalha = (load("res://cenas/batalha_joana.tscn") as PackedScene).instantiate()
	_batalha.esperar_jogador = false
	_batalha.regras = _batalha.regras.duplicate()
	for nome in _experimentos:
		_batalha.regras.set(nome, _experimentos[nome])
	add_child(_batalha)
	_batalha.perigos.ligado = com_perigos
	_tempo = 0.0
	await get_tree().physics_frame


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


func _esperar(segundos: float) -> void:
	for quadro in ceili(segundos * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _conferir_bencaos() -> void:
	await _nova_batalha(false)
	var perto := _batalha.companhias[0]
	var longe := _batalha.companhias[1]
	_batalha.joana.position.x = perto.linha
	longe.linha = perto.linha - 20.0
	for homem in perto.franceses:
		homem.vida = 0.2
	await _tocar("estandarte_vida")
	await _esperar(0.7)
	_batalha.joana.recargas[JoanaMontada.Bencao.DEFESA] = 0.0
	_conferir("Vida cura quem está perto", perto.saude() > 0.5, "saúde %.2f" % perto.saude())
	await _tocar("estandarte_defesa")
	await _esperar(0.7)
	_conferir("Defesa só no alcance", perto.tempo_defesa > 0.0 and longe.tempo_defesa <= 0.0,
		"perto %.1f s, longe %.1f s" % [perto.tempo_defesa, longe.tempo_defesa])
	_batalha.joana.recargas[JoanaMontada.Bencao.DANO] = 0.0
	await _tocar("estandarte_dano")
	await _esperar(0.2)
	_batalha.joana.receber_golpe(5.0)
	await _esperar(0.6)
	_conferir("Golpe interrompe o estandarte", perto.tempo_dano <= 0.0, "dano %.1f s" % perto.tempo_dano)
	await _esperar(1.8)
	await _tocar("estandarte_dano")
	await _esperar(0.7)
	_conferir("Dano depois da recarga curta", perto.tempo_dano > 0.0, "dano %.1f s" % perto.tempo_dano)


func _conferir_perigos() -> void:
	await _nova_batalha()
	var perigos := _batalha.perigos
	var joana := _batalha.joana
	joana.position.x = -30.0
	while perigos.flechas_previstas().y == INF:
		await get_tree().physics_frame
	await _esperar(1.5)
	_conferir("Flechas ferem quem fica parada", joana.vida < 100.0, "vida %.0f" % joana.vida)

	while perigos.cavaleiro_chega_em() > 0.2:
		joana.vida = 100.0
		await get_tree().physics_frame
	await _tocar("esquivar")
	await _esperar(0.5)
	_conferir("Esquiva livra do cavaleiro", joana.vida == 100.0, "vida %.0f" % joana.vida)
	while perigos.cavaleiro_chega_em() == INF:
		joana.vida = 100.0
		await get_tree().physics_frame
	var menor := 100.0
	while perigos.cavaleiro_chega_em() < INF:
		await get_tree().physics_frame
		menor = minf(menor, joana.vida)
	_conferir("Cavaleiro fere quem não desvia", menor <= 76.0, "vida %.0f" % menor)


func _conferir_cavalaria() -> void:
	await _nova_batalha(false)
	var recuada := _batalha.companhias[1]
	recuada.linha -= 8.0
	var antes := recuada.ingleses_mortos
	await _tocar("chamar_cavalaria")
	await _esperar(2.2)
	_conferir("Cavalaria socorre a mais recuada", recuada.ingleses_mortos - antes >= 2 and _batalha.joana.recarga_cavalaria > 30.0,
		"%d ingleses caídos" % (recuada.ingleses_mortos - antes))


func _medir(jogador: String, minimo: int, maximo: int) -> void:
	if _so != "" and _so != jogador:
		return
	var vitorias := 0
	var detalhes := PackedStringArray()
	for luta in _lutas:
		await _nova_batalha()
		while _batalha.fase == BatalhaJoana.Fase.LUTA and _tempo < TEMPO_MAXIMO:
			await get_tree().physics_frame
			_tempo += get_physics_process_delta_time()
			_jogar(jogador)
		var venceu := _batalha.fase == BatalhaJoana.Fase.VITORIA
		if venceu:
			vitorias += 1
		var fim := "venceu" if venceu else ("caiu" if not _batalha.joana.viva() else "linha rompida")
		if _batalha.fase == BatalhaJoana.Fase.LUTA:
			fim = "sem fim %.2f" % _batalha.equilibrio
		detalhes.append("%s %.0f s, vida %.0f, %d de %d bênçãos na hora certa" % [
			fim, _tempo, _batalha.joana.vida, _batalha.certeiras, _batalha.bencaos])
	_conferir("Joana %s vence de %d a %d" % [jogador, minimo, maximo], vitorias >= minimo and vitorias <= maximo,
		"%d/%d (%s)" % [vitorias, _lutas, "; ".join(detalhes)])


func _jogar(jogador: String) -> void:
	match jogador:
		"afobada":
			_jogar_afobada()
		"atenta":
			_jogar_atenta()


## Fica no meio da batalha e usa tudo assim que recarrega, sem olhar quem precisa nem desviar.
func _jogar_afobada() -> void:
	_ir_para(_batalha.linha_media())
	if int(_tempo * 120.0) % 40 != 0:
		return
	var joana := _batalha.joana
	for bencao in JoanaMontada.ACOES:
		if joana.recargas[bencao] <= 0.0 and not joana.erguendo():
			_tocar(JoanaMontada.ACOES[bencao])
			return
	if joana.recarga_cavalaria <= 0.0:
		_tocar("chamar_cavalaria")


## Olha os sinais, vai até quem precisa, usa a bênção certa e desvia, com reação humana (0,25 s).
func _jogar_atenta() -> void:
	var joana := _batalha.joana
	var perigos := _batalha.perigos
	if perigos.cavaleiro_chega_em() < 0.2 or perigos.lancada_chega_em() < 0.2:
		if not joana.esquivando():
			_tocar("esquivar")
		return
	var flechas := perigos.flechas_previstas()
	if flechas.y < _batalha.regras.aviso_flechas - 0.25 and absf(joana.position.x - flechas.x) < _batalha.regras.metade_flechas + 1.0:
		var fuga := signf(joana.position.x - flechas.x)
		_ir_para(joana.position.x + (fuga if fuga != 0.0 else -1.0) * 5.0)
		return

	var melhor: Companhia = null
	var maior := -INF
	for companhia in _batalha.companhias:
		var bencao := SinalCompanhia.bencao_pedida(companhia)
		if bencao < 0 or joana.recargas[bencao] > 1.0:
			continue
		var peso := 10.0 - absf(companhia.linha - joana.position.x) * 0.6 - companhia.linha * 0.2
		if peso > maior:
			maior = peso
			melhor = companhia
	if joana.recarga_cavalaria <= 0.0 and int(_tempo * 120.0) % 30 == 0:
		_tocar("chamar_cavalaria")
	if melhor == null:
		_ir_para(_batalha.linha_media() - 3.0)
		return
	_ir_para(melhor.linha - 3.0)
	var pedida := SinalCompanhia.bencao_pedida(melhor)
	var no_alcance := absf(melhor.linha - joana.position.x) < _batalha.regras.alcance - 1.0
	if no_alcance and joana.recargas[pedida] <= 0.0 and not joana.erguendo() and int(_tempo * 120.0) % 30 == 0:
		_tocar(JoanaMontada.ACOES[pedida])


func _ir_para(x: float) -> void:
	var falta := x - _batalha.joana.position.x
	_botao("direita", falta > 0.8)
	_botao("esquerda", falta < -0.8)


## Uma batalha jogada com atenção, para gravar vídeo.
func _filmar() -> void:
	await _nova_batalha()
	while _batalha.fase == BatalhaJoana.Fase.LUTA:
		await get_tree().physics_frame
		_tempo += get_physics_process_delta_time()
		_jogar_atenta()
	print("Filme: %.0f s, equilíbrio %.2f" % [_tempo, _batalha.equilibrio])
	await _esperar(4.0)
