extends Node
## Robô de teste: mede o pulo e joga a fase inteira sozinho, usando os mesmos botões do jogador.
## Rodar: godot --headless --fixed-fps 120 res://testes/robo.tscn

const LIMITE := 90.0

var _falhas := 0
var _fase: Node3D
var _raphael: Raphael


func _ready() -> void:
	_fase = (load("res://cenas/fase_teste.tscn") as PackedScene).instantiate()
	add_child(_fase)
	_raphael = _fase.get("raphael")
	await _esperar(0.3)
	await _testar_pulos()
	await _testar_dano_e_esquiva()
	await _testar_queda()
	await _jogar_fase()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1


func _botao(acao: String, apertado: bool) -> void:
	var evento := InputEventAction.new()
	evento.action = acao
	evento.pressed = apertado
	Input.parse_input_event(evento)


func _tocar(acao: String) -> void:
	_botao(acao, true)
	_botao(acao, false)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, true).timeout


func _altura_do_pulo(segurar: float) -> float:
	var base := _raphael.global_position.y
	var topo := base
	var tempo := 0.0
	_botao("pular", true)
	while tempo < 1.0:
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		topo = maxf(topo, _raphael.global_position.y)
		if tempo >= segurar:
			_botao("pular", false)
	return topo - base


func _testar_pulos() -> void:
	var alto := await _altura_do_pulo(0.6)
	var baixo := await _altura_do_pulo(0.05)
	_conferir("pulo alto", absf(alto - _raphael.altura_pulo) < 0.2, "%.2f m" % alto)
	_conferir("pulo curto", baixo < alto * 0.6 and baixo > 0.3, "%.2f m" % baixo)


func _testar_dano_e_esquiva() -> void:
	var antes := _raphael.global_position.x
	_tocar("esquivar")
	await _esperar(0.08)
	_conferir("esquiva protege", not _raphael.receber_dano(1, antes), "vida %d" % _raphael.vida)
	await _esperar(0.6)
	_conferir("esquiva anda", _raphael.global_position.x - antes > 2.5, "%.2f m" % (_raphael.global_position.x - antes))
	_raphael.receber_dano(1, _raphael.global_position.x + 1.0)
	_conferir("dano tira vida", _raphael.vida == 4, "vida %d" % _raphael.vida)
	await _esperar(1.3)
	# Morrer devolve o jogador ao início, com a vida cheia.
	_raphael.receber_dano(99, _raphael.global_position.x)
	await _esperar(1.8)
	_conferir("morte e retorno", _raphael.vida == 5 and _raphael.estado == Raphael.Estado.NORMAL, "vida %d" % _raphael.vida)


func _testar_queda() -> void:
	_raphael.global_position = Vector3(23.7, -5, 0)
	await _esperar(0.8)
	_conferir("queda tira 1 de vida e devolve ao chão", _raphael.vida == 4 and _raphael.is_on_floor(), "vida %d" % _raphael.vida)


## O inimigo vivo mais próximo na mesma altura, à frente ou atrás.
func _inimigo_perto() -> Inimigo:
	var escolhido: Inimigo = null
	var menor := 6.0
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := inimigo.global_position - _raphael.global_position
		if inimigo.estado != Inimigo.Estado.MORTO and absf(distancia.x) < menor and absf(distancia.y) < 1.5:
			menor = absf(distancia.x)
			escolhido = inimigo
	return escolhido


func _raio(inicio: Vector3, fim: Vector3) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(inicio, fim, 1)
	return not _raphael.get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _jogar_fase() -> void:
	var tempo := 0.0
	var quadro := 0
	while tempo < LIMITE and not _fase.get("terminou"):
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
		quadro += 1
		var pe := _raphael.global_position
		var inimigo := _inimigo_perto()
		if inimigo != null:
			var lado := signf(inimigo.global_position.x - pe.x)
			_botao("direita", lado > 0.0)
			_botao("esquerda", lado < 0.0)
			_botao("pular", false)
			if quadro % 10 == 0 and absf(inimigo.global_position.x - pe.x) < 2.0:
				_tocar("atacar")
			continue
		_botao("esquerda", false)
		_botao("direita", true)
		var parede := _raio(pe + Vector3(0, 0.4, 0), pe + Vector3(1.2, 0.4, 0))
		var beirada := not _raio(pe + Vector3(0.4, 0.3, 0), pe + Vector3(0.4, -4, 0))
		if _raphael.is_on_floor():
			_botao("pular", parede or beirada)
		elif _raphael.velocity.y < 0.0:
			_botao("pular", false)
			if not _raio(pe, pe + Vector3(1.5, -12, 0)):
				_tocar("esquivar")
	_botao("direita", false)
	var vivos := 0
	for inimigo: Inimigo in get_tree().get_nodes_in_group("inimigos"):
		if inimigo.estado != Inimigo.Estado.MORTO:
			vivos += 1
	_conferir("fase completa", _fase.get("terminou"), "%.1f s, x = %.1f" % [tempo, _raphael.global_position.x])
	_conferir("inimigos derrotados", vivos == 0, "%d vivos" % vivos)
	_conferir("sem quedas do robô", _fase.get("quedas_e_mortes") == 2, "%d retornos (2 são dos testes de morte e queda)" % _fase.get("quedas_e_mortes"))
