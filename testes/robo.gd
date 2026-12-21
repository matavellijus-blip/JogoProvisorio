extends Node
## Robô de teste: confere as regras de movimento e combate e joga a fase inteira sozinho,
## usando os mesmos botões do jogador.
## Rodar: godot --headless --fixed-fps 120 res://testes/robo.tscn

const LIMITE := 120.0

var _falhas := 0
var _fase: Node3D
var _raphael: Raphael
var _soldado: Inimigo


func _ready() -> void:
	seed(7)
	_fase = (load("res://cenas/fase_teste.tscn") as PackedScene).instantiate()
	add_child(_fase)
	_raphael = _fase.get("raphael")
	_soldado = _fase.get_node("Inimigos/Soldado1")
	await _esperar(0.3)
	await _testar_pulo()
	await _testar_esquiva()
	await _testar_defesa()
	await _testar_ataque()
	await _testar_quedas()
	_raphael.reaparecer(Vector3(-2, 0, 0))
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		inimigo.reviver()
	_fase.set("mortes", 0)
	_fase.set("tempo", 0.0)
	await _jogar_fase()
	await _medir_afobado()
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


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, true).timeout


# --- Regras isoladas ---


func _testar_pulo() -> void:
	var base := _raphael.global_position.y
	var topo := base
	_tocar("pular")
	for i in 100:
		await get_tree().physics_frame
		topo = maxf(topo, _raphael.global_position.y)
	_conferir("pulo realista", absf(topo - base - _raphael.altura_pulo) < 0.1, "%.2f m" % (topo - base))


func _testar_esquiva() -> void:
	var antes := _raphael.global_position.x
	_raphael.direcao = 1.0
	_tocar("esquivar")
	await _esperar(0.08)
	var resultado := _raphael.receber_golpe(40, antes + 1.0, false)
	_conferir("esquiva protege no começo", resultado == Raphael.Resultado.IGNORADO, "vida %d" % _raphael.vida)
	await _esperar(0.6)
	var andou := _raphael.global_position.x - antes
	_conferir("esquiva parada recua", andou < -1.5 and andou > -2.6, "%.2f m" % andou)
	_conferir("esquiva gasta fôlego", _raphael.folego < 100.0, "%.0f" % _raphael.folego)
	await _esperar(1.5)


func _testar_defesa() -> void:
	_raphael.direcao = 1.0
	var frente := _raphael.global_position.x + 1.5
	_botao("defender", true)
	await _esperar(0.05)
	var parry := _raphael.receber_golpe(65, frente, true)
	_conferir("parry apara até golpe pesado", parry == Raphael.Resultado.APARADO, "vida %d" % _raphael.vida)
	await _esperar(0.4)
	var bloqueio := _raphael.receber_golpe(40, frente, false)
	_conferir("bloqueio segura e gasta fôlego", bloqueio == Raphael.Resultado.BLOQUEADO and _raphael.vida == 100 and _raphael.folego < 80.0, "fôlego %.0f" % _raphael.folego)
	_raphael.receber_golpe(40, frente, false)
	_raphael.receber_golpe(40, frente, false)
	_conferir("fôlego zerado quebra a guarda", _raphael.estado == Raphael.Estado.GUARDA_QUEBRADA, "fôlego %.0f" % _raphael.folego)
	_botao("defender", false)
	await _esperar(2.5)
	_botao("defender", true)
	await _esperar(0.4)
	_raphael.receber_golpe(65, frente, true)
	_conferir("golpe pesado passa pelo bloqueio", _raphael.vida == 35, "vida %d" % _raphael.vida)
	_botao("defender", false)
	await _esperar(1.0)
	_raphael.receber_golpe(40, frente, false)
	await _esperar(2.5)
	_conferir("dois erros matam e ele retorna", _fase.get("mortes") == 1 and _raphael.vida == 100, "mortes %d" % _fase.get("mortes"))


func _testar_ataque() -> void:
	# Soldado de costas não bloqueia: os dois golpes do combo matam.
	_raphael.reaparecer(_soldado.global_position + Vector3(-1.4, 0, 0))
	_raphael.direcao = 1.0
	_soldado.set("chance_bloqueio", 0.0)
	_tocar("atacar")
	await _esperar(0.4)
	_conferir("primeiro golpe fere", _soldado.vida == 60, "vida %d" % _soldado.vida)
	_tocar("atacar")
	await _esperar(0.8)
	_conferir("combo mata o soldado", _soldado.estado == Inimigo.Estado.MORTO, "vida %d" % _soldado.vida)
	_soldado.reviver()
	_soldado.set("chance_bloqueio", 0.75)
	_soldado.estado = Inimigo.Estado.ABERTO
	_soldado.set("_tempo_estado", 0.0)
	_raphael.reaparecer(_soldado.global_position + Vector3(-1.4, 0, 0))
	_tocar("atacar")
	await _esperar(0.5)
	_conferir("guarda aberta vira execução", _soldado.estado == Inimigo.Estado.MORTO, "vida %d" % _soldado.vida)


func _testar_quedas() -> void:
	_raphael.reaparecer(Vector3(0, 5.6, 0))
	await _esperar(1.2)
	_conferir("queda alta machuca", _raphael.vida < 100 and _raphael.vida > 0, "vida %d" % _raphael.vida)
	var antes: int = _fase.get("mortes")
	_raphael.reaparecer(Vector3(25.1, 0, 0))
	await _esperar(1.5)
	_conferir("buraco mata", _fase.get("mortes") == antes + 1, "mortes %d" % _fase.get("mortes"))


## Quem só aperta ataque, sem defender, precisa perder boa parte das lutas.
func _medir_afobado() -> void:
	var vitorias := 0
	for luta in 20:
		_soldado.reviver()
		_raphael.reaparecer(_soldado.global_position + Vector3(-5, 0, 0))
		var mortes: int = _fase.get("mortes")
		var quadro := 0
		while _fase.get("mortes") == mortes and _soldado.estado != Inimigo.Estado.MORTO and quadro < 3600:
			await get_tree().physics_frame
			quadro += 1
			var distancia := _soldado.global_position.x - _raphael.global_position.x
			_botao("direita", distancia > 1.5)
			_botao("esquerda", distancia < -1.5)
			if quadro % 12 == 0:
				_tocar("atacar")
		_botao("direita", false)
		_botao("esquerda", false)
		if _fase.get("mortes") == mortes:
			vitorias += 1
		await _esperar(1.6)
	_conferir("atacar sem pensar é punido", vitorias <= 8, "venceu %d de 20 lutas contra um soldado" % vitorias)


# --- Fase inteira ---


func _jogar_fase() -> void:
	var tempo := 0.0
	while tempo < LIMITE and not _fase.get("terminou"):
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		var inimigo := _inimigo_perto()
		if inimigo != null:
			_lutar(inimigo)
		else:
			_explorar()
	for acao: String in ["esquerda", "direita", "cima", "baixo", "defender"]:
		_botao(acao, false)
	var vivos := 0
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.estado != Inimigo.Estado.MORTO:
			vivos += 1
	_conferir("fase completa", _fase.get("terminou"), "%.1f s, x = %.1f, y = %.1f" % [tempo, _raphael.global_position.x, _raphael.global_position.y])
	_conferir("inimigos derrotados", vivos == 0, "%d vivos" % vivos)
	print("mortes do robô na fase: %d, vida final %d" % [_fase.get("mortes"), _raphael.vida])


func _inimigo_perto() -> Inimigo:
	var escolhido: Inimigo = null
	var menor := 7.0
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.estado == Inimigo.Estado.MORTO:
			continue
		var distancia := inimigo.global_position - _raphael.global_position
		if absf(distancia.y) > 1.5 or absf(distancia.x) > 7.0:
			continue
		# Quem está para golpear tem prioridade.
		var peso := absf(distancia.x) - (5.0 if inimigo.tempo_ate_golpe() < 0.4 else 0.0)
		if peso < menor:
			menor = peso
			escolhido = inimigo
	return escolhido


## Joga como alguém que aprendeu a ler o soldado: espera, apara e revida.
func _lutar(inimigo: Inimigo) -> void:
	var distancia := inimigo.global_position.x - _raphael.global_position.x
	var lado := signf(distancia)
	var perto := absf(distancia) < 1.7
	var vulneravel := inimigo.estado in [Inimigo.Estado.ABERTO, Inimigo.Estado.DESCANSO, Inimigo.Estado.ATORDOADO]
	var golpe_chegando := inimigo.tempo_ate_golpe() < 0.07
	var chegar := not perto and (vulneravel or absf(distancia) > 2.2)
	_botao("cima", false)
	_botao("baixo", false)
	_botao("direita", chegar and lado > 0.0)
	_botao("esquerda", chegar and lado < 0.0)
	_botao("defender", golpe_chegando or inimigo.estado == Inimigo.Estado.GOLPE)
	if vulneravel and perto and _raphael.estado != Raphael.Estado.ATAQUE:
		_tocar("atacar")
	elif _raphael.estado == Raphael.Estado.ATAQUE and vulneravel:
		_tocar("atacar")


func _explorar() -> void:
	var pe := _raphael.global_position
	_botao("defender", false)
	_botao("esquerda", false)
	if _raphael.estado == Raphael.Estado.BEIRADA:
		_botao("cima", true)
		return
	# Escada: só no trecho dela, até chegar à plataforma.
	if _raphael.estado == Raphael.Estado.ESCADA or pe.x > 50.8 and pe.x < 56.0 and pe.y < 7.2:
		_botao("direita", false)
		_botao("cima", true)
		return
	_botao("cima", false)
	_botao("direita", true)
	if pe.x > 71.0 and pe.x < 72.0 and pe.y > 7.0:
		if _raphael.is_on_floor():
			_tocar("baixo")
		return
	if not _raphael.is_on_floor():
		return
	var parede := _raio(pe + Vector3(0, 0.4, 0), pe + Vector3(0.9, 0.4, 0))
	var beirada := not _raio(pe + Vector3(0.35, 0.3, 0), pe + Vector3(0.35, -4.5, 0))
	if parede or beirada:
		_tocar("pular")


func _raio(inicio: Vector3, fim: Vector3) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(inicio, fim, 9)
	return not _raphael.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()
