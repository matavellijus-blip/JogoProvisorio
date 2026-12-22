extends Node
## Robô de equilíbrio: cada santo luta contra cada tipo de inimigo, bem e mal jogado.
## Também joga a arena inteira com os dois santos.
## Rodar: godot --headless --fixed-fps 120 res://testes/robo_estilos.tscn
## Opções depois de "--": so=joana ou so=jorge, lutas=N, grupo=Nome, arena (só joga a arena).

const TEMPO_MAXIMO := 90.0
const GRUPOS := {
	"Soldado": ["Soldado"],
	"Saqueadores": ["Saqueador1", "Saqueador2"],
	"Escudeiro": ["Escudeiro"],
	"Besteiro e soldado": ["SoldadoGuarda", "Besteiro"],
	"Gigante": ["Gigante"],
}

var _falhas := 0
var _fase: Node3D
var _santo: Santo
var _so := ""
var _lutas := 8
var _so_arena := false
var _so_grupo := ""


func _ready() -> void:
	for opcao in OS.get_cmdline_user_args():
		if opcao.begins_with("so="):
			_so = opcao.trim_prefix("so=")
		elif opcao.begins_with("lutas="):
			_lutas = int(opcao.trim_prefix("lutas="))
		elif opcao.begins_with("grupo="):
			_so_grupo = opcao.trim_prefix("grupo=")
		elif opcao == "arena":
			_so_arena = true
	seed(11)
	_fase = (load("res://cenas/arena_estilos.tscn") as PackedScene).instantiate()
	add_child(_fase)
	_santo = _fase.get("santo")
	await _esperar(0.3)
	var nomes: Array[String] = ["joana", "jorge"]
	for i in nomes.size():
		if _so != "" and _so != nomes[i]:
			continue
		_fase.call("escolher_santo", i)
		if not _so_arena:
			for grupo: String in GRUPOS:
				if _so_grupo != "" and _so_grupo != grupo:
					continue
				await _medir(nomes[i], grupo)
		if _so_grupo == "":
			await _jogar_arena(nomes[i])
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
	for acao: String in ["esquerda", "direita", "defender"]:
		_botao(acao, false)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, true).timeout


func _medir(nome_santo: String, nome_inimigo: String) -> void:
	var bem := await _lutar_varias(nome_inimigo, true)
	var mal := await _lutar_varias(nome_inimigo, false)
	var detalhe := "bem jogado %d/%d (%.0f s, vida %.0f%%), sem pensar %d/%d" % [
		bem["vitorias"], _lutas, bem["tempo"], bem["vida"], mal["vitorias"], _lutas
	]
	# Escudos e inimigos leves são a vantagem do Jorge: ali até quem joga mal pode vencer.
	var facil := nome_santo == "jorge" and nome_inimigo in ["Escudeiro", "Saqueadores"]
	var certo: bool = bem["vitorias"] >= _lutas * 0.6 and (facil or mal["vitorias"] <= _lutas * 0.6)
	_conferir("%s contra %s" % [nome_santo, nome_inimigo], certo, detalhe)


func _lutar_varias(nome: String, bem: bool) -> Dictionary:
	var grupo: Array[Inimigo] = []
	for no: String in GRUPOS[nome]:
		grupo.append(_fase.get_node("Inimigos/" + no) as Inimigo)
	var vitorias := 0
	var tempo_total := 0.0
	var vida_total := 0.0
	for luta in _lutas:
		get_tree().call_group("inimigos", "reviver")
		_santo.reaparecer(grupo[0].global_position + Vector3(-7, 0, 0))
		var mortes: int = _fase.get("mortes")
		var tempo := 0.0
		while _fase.get("mortes") == mortes and _santo.vida > 0 and _primeiro_vivo(grupo) != null and tempo < TEMPO_MAXIMO:
			await get_tree().physics_frame
			tempo += get_physics_process_delta_time()
			var vivo := _primeiro_vivo(grupo)
			if vivo == null:
				break
			if bem:
				_jogar_bem(_alvo(vivo))
			else:
				_jogar_mal(_alvo(vivo), tempo)
		_soltar_tudo()
		if _primeiro_vivo(grupo) == null:
			vitorias += 1
			tempo_total += tempo
			vida_total += 100.0 * _santo.vida / _santo.estilo.vida
		await _esperar(1.6)
	var divisor := maxf(vitorias, 1.0)
	return {"vitorias": vitorias, "tempo": tempo_total / divisor, "vida": vida_total / divisor}


func _primeiro_vivo(grupo: Array[Inimigo]) -> Inimigo:
	for inimigo in grupo:
		if inimigo.vivo():
			return inimigo
	return null


## O inimigo mais urgente por perto; se não houver, o combinado.
func _alvo(padrao: Inimigo) -> Inimigo:
	var escolhido := padrao
	var menor := 6.0
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if not inimigo.vivo():
			continue
		var distancia := absf(inimigo.global_position.x - _santo.global_position.x)
		var peso := distancia - (4.0 if inimigo.tempo_ate_golpe() < 0.4 and distancia < 5.0 else 0.0)
		if peso < menor:
			menor = peso
			escolhido = inimigo
	return escolhido


func _jogar_mal(inimigo: Inimigo, tempo: float) -> void:
	var distancia := inimigo.global_position.x - _santo.global_position.x
	_botao("direita", distancia > 1.4)
	_botao("esquerda", distancia < -1.4)
	if int(tempo * 120.0) % 12 == 0:
		_tocar("atacar")


func _virote_chegando(antecedencia: float) -> bool:
	for no in _fase.get_node("Inimigos").get_children():
		var virote := no as Virote
		if virote == null:
			continue
		var distancia := (_santo.global_position.x - virote.global_position.x) * virote.direcao
		if distancia > 0.0 and distancia < Virote.VELOCIDADE * antecedencia:
			return true
	return false


func _jogar_bem(inimigo: Inimigo) -> void:
	var distancia := inimigo.global_position.x - _santo.global_position.x
	var lado := signf(distancia)
	var folga := absf(distancia) - inimigo.raio()
	var vulneravel := inimigo.estado in [Inimigo.Estado.ABERTO, Inimigo.Estado.DESCANSO, Inimigo.Estado.ATORDOADO]
	var de_costas := inimigo.direcao == lado
	var ameaca := inimigo.tempo_ate_golpe() if folga < inimigo.ataque.alcance + 1.5 and not inimigo.ataque.dispara_virote else INF
	var perto := folga < _santo.estilo.alcance.x * 0.8
	if _santo.estilo.esquiva_abre_guarda:
		_jogar_agil(lado, perto, folga, vulneravel or de_costas, ameaca)
	else:
		_jogar_massivo(inimigo, lado, perto, folga, vulneravel or de_costas, ameaca)


## Joana: espera o golpe, esquiva através dele e ataca o ponto fraco.
func _jogar_agil(lado: float, perto: bool, folga: float, aberto: bool, ameaca: float) -> void:
	if ameaca < 0.05 or _virote_chegando(0.12):
		_botao("direita", lado > 0.0)
		_botao("esquerda", lado < 0.0)
		_botao("defender", false)
		_tocar("esquivar")
		return
	if _santo.estado == Santo.Estado.ESQUIVA:
		return
	var chegar := not perto if aberto else folga > 1.9
	_botao("direita", chegar and lado > 0.0)
	_botao("esquerda", chegar and lado < 0.0)
	if aberto and perto and ameaca > 0.3:
		_tocar("atacar")


## Jorge: guarda alta, apara ou bloqueia, e só esmaga na brecha (ou em cima de um escudo).
func _jogar_massivo(inimigo: Inimigo, lado: float, perto: bool, folga: float, aberto: bool, ameaca: float) -> void:
	var defender := ameaca < 0.07 or inimigo.estado == Inimigo.Estado.GOLPE and folga < 4.0 or _virote_chegando(0.08)
	_botao("defender", defender)
	var chegar := not perto and not defender
	_botao("direita", chegar and lado > 0.0)
	_botao("esquerda", chegar and lado < 0.0)
	var brecha := aberto or inimigo.estilo.tem_escudo or inimigo.ataque.dispara_virote
	if perto and not defender and brecha and ameaca > 0.5:
		_tocar("atacar")


func _jogar_arena(nome: String) -> void:
	get_tree().call_group("inimigos", "reviver")
	_santo.reaparecer(Vector3(-2, 0, 0))
	for ponto: PontoDeLuz in _fase.get_node("PontosDeLuz").get_children():
		ponto.aceso = false
	_fase.set("terminou", false)
	_fase.set("mortes", 0)
	_fase.set("tempo", 0.0)
	var tempo := 0.0
	while tempo < 240.0 and not _fase.get("terminou"):
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		var proximo: Inimigo = null
		var menor := 9.0
		for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
			var distancia := absf(inimigo.global_position.x - _santo.global_position.x)
			if inimigo.vivo() and distancia < menor:
				menor = distancia
				proximo = inimigo
		if proximo != null:
			_jogar_bem(_alvo(proximo))
		else:
			_botao("defender", _virote_chegando(0.08))
			_botao("esquerda", false)
			_botao("direita", true)
	_soltar_tudo()
	_conferir("%s termina a arena" % nome, _fase.get("terminou"), "%.0f s, %d mortes, x = %.0f" % [tempo, _fase.get("mortes"), _santo.global_position.x])
