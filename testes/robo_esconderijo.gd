extends RoboDeCena
## Robô da cena S3 ("O esconderijo"): passa pelos três trechos sem alarme, luta nas escadas, vence Valente e confere
## as falas. Depois faz barulho de propósito, para ver o grito, os reforços e a derrota.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_esconderijo.tscn
## Para rodar só um pedaço, depois de "--": certo, errado ou partes.

const CENA := "res://cenas/esconderijo.tscn"

var _maior_suspeita := 0.0


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _jogar_certo, "valente": _so_valente, "errado": _jogar_errado, "partes": _comecar_em_cada_parte}


func _esta() -> CenaEsconderijo:
	return _cena as CenaEsconderijo


func _jogar_certo() -> void:
	_abrir(CENA)
	_conferir("todos traçam o sinal, e Torquato copia depois", await _momento("torquato_copia", 60.0))
	await _momento("ruas")
	await _controle()
	for trecho in 3:
		var nome := "trecho_%d" % trecho
		_conferir("atravessa o trecho %d em silêncio" % trecho, await _em_silencio_ate(nome), "%d alarme(s), aos %.0f s" % [_esta().alarmes, _tempo])
		if trecho == 0:
			await _subir_ate(func() -> bool: return _momentos.has("telhados"), CaminhoDoPalacio.X_DA_ESCADA_DE_MAO, "cima", 5.0)
		elif trecho == 1:
			await _subir_ate(func() -> bool: return _momentos.has("patio"), CaminhoDoPalacio.X_DO_PATIO + 0.6, "baixo", 0.0)
	_conferir("ninguém deu o alarme", _esta().alarmes == 0, "maior suspeita %.2f" % _maior_suspeita)
	await _andar_ate_o_momento("comeca_vencer")
	_conferir("sem alarme, um guarda a menos na primeira escada", _cena.na_luta.size() == 3, "%d guardas" % _cena.na_luta.size())
	_conferir("vence a primeira escada", await _lutar_ate("venceu_vencer"), "vida %d, %d derrota(s)" % [_cena.santo.vida, _cena.derrotas])
	await _andar_ate_o_momento("comeca_armadura")
	_conferir("vence os dois de armadura", await _lutar_ate("venceu_armadura"), "vida %d, %d derrota(s)" % [_cena.santo.vida, _cena.derrotas])
	await _usar("castulo")
	await _momento("castulo")
	await _controle()
	await _andar_ate_o_momento("valente")
	while _tempo < LIMITE and not _momentos.has("comeca_valente"):
		_segurar(["direita"] if _cena.santo.no_controle else [])
		await _quadro()
	var antes := _tempo
	_conferir("vence Valente", await _lutar_ate("venceu_valente", 400.0), "em %.0f s, %d derrota(s)" % [_tempo - antes, _cena.derrotas])
	_conferir("ninguém morreu", _ninguem_morreu(_cena.guardas.filter(func(guarda: Inimigo) -> bool: return guarda.visible and not guarda.vivo())))
	_conferir("Valente apaga a tocha e desce", await _momento("apaga_a_tocha", 90.0))
	_conferir("oito lâmpadas, e nenhuma de Torquato", await _momento("oito_lampadas", 60.0) and await _momento("torquato_sem_luz", 90.0))
	await _esperar_por(func() -> bool: return _cena.acabou, 30.0)
	_conferir_falas(FalasEsconderijo.FALAS)
	await _fechar()


## Valente é a luta mais difícil da fase: nem rápida demais, nem impossível.
func _so_valente() -> void:
	_abrir(CENA, CenaEsconderijo.Parte.VALENTE)
	await _controle()
	await _andar_ate_o_momento("comeca_valente")
	var antes := _tempo
	await _lutar_ate("venceu_valente", 400.0)
	var durou := _tempo - antes
	_conferir("a luta com Valente dura o bastante", durou > 12.0 and durou < 300.0, "%.0f s, vida %d, %d derrota(s)" % [durou, _cena.santo.vida, _cena.derrotas])
	await _fechar()


func _andar_ate_o_momento(momento: String) -> void:
	while _tempo < LIMITE and not _momentos.has(momento):
		_segurar(["direita"] if _cena.santo.no_controle else [])
		await _quadro()
	_segurar([])


func _subir_ate(chegou: Callable, x: float, lado: String, y: float) -> void:
	var fim := _tempo + 30.0
	while _tempo < fim and not chegou.call():
		var falta := x - _x()
		if absf(_cena.santo.global_position.y - y) < 0.15 and _cena.santo.estado != Santo.Estado.ESCADA:
			_segurar(["direita"])
		elif absf(falta) > 0.15 and _cena.santo.estado != Santo.Estado.ESCADA:
			_segurar(["direita" if falta > 0.0 else "esquerda"])
		else:
			_segurar([lado])
		await _quadro()
	_segurar([])


## Espera a lanterna virar, esconde-se quando ela vem e pega por trás quem estiver de costas.
func _em_silencio_ate(momento: String) -> bool:
	var fim := _tempo + 150.0
	var proximo := 0.0
	while _tempo < fim and not _momentos.has(momento) and _esta().alarmes == 0:
		if _tempo > proximo and "rastro" in OS.get_cmdline_user_args():
			proximo = _tempo + 0.5
			print("  %.0f s, x %.1f y %.2f, estado %d, %s" % [_tempo, _x(), _cena.santo.global_position.y, _cena.santo.estado, _esta()._ronda.vigias.map(func(v: Ronda.Vigia) -> String: return "%.1f%s%s%.1f" % [v.guarda.global_position.x, ">" if v.guarda.direcao > 0 else "<", "" if _esta()._ronda.de_pe(v) else "x", v.suspeita])], _apertados)
		await _passo_em_silencio()
	_segurar([])
	return _momentos.has(momento)


func _passo_em_silencio() -> void:
	var ronda := _esta()._ronda
	_maior_suspeita = maxf(_maior_suspeita, ronda.maior_suspeita())
	if not _cena.santo.no_controle or _cena.santo.estado != Santo.Estado.NORMAL:
		_segurar([])
		await _quadro()
		return
	var perto: Inimigo = null
	for vigia in ronda.vigias:
		var falta := vigia.guarda.global_position - _cena.santo.global_position
		if ronda.de_pe(vigia) and absf(falta.y) < 1.5 and falta.x > -5.0 and falta.x < 9.0 and (perto == null or absf(falta.x) < absf(perto.global_position.x - _x())):
			perto = vigia.guarda
	for nome in _cena.pontos if perto == null else {}:
		var ponto := _cena.pontos[nome]
		if nome.begins_with("chamar") and ponto.ativa and ponto.alcanca(_cena.santo.global_position):
			await _toque()
			return
	var acoes: Array = ["direita"]
	if perto != null:
		var falta := perto.global_position.x - _x()
		if falta > 0.0 and perto.direcao > 0.0:
			# Perto da fonte a água cobre os passos, e dá para correr. Se ele for se virar antes, melhor esperar.
			var na_agua := _x() > ronda.abafado.x and _x() < ronda.abafado.y - 0.3
			var alcancar := (falta - 1.1) / ((3.0 if na_agua else 1.5) - maxf(perto.passo_da_ronda, 0.0))
			acoes = ["direita"] if na_agua else ["direita", "baixo"]
			if falta < 1.15:
				acoes = ["golpe_escudo"]
			elif alcancar > _ate_se_virar(perto):
				acoes = _ate_o_proximo_abrigo(perto, _ate_se_virar(perto))
		elif falta > 0.0 or perto.direcao > 0.0:
			acoes = _esconder_se(perto)
		else:
			acoes = ["direita", "baixo"]
	_segurar(acoes)
	await _quadro()


func _ate_se_virar(guarda: Inimigo) -> float:
	for vigia in _esta()._ronda.vigias:
		if vigia.guarda == guarda:
			return INF if vigia.so_um_lado else vigia.pausa if vigia.de == vigia.ate else (vigia.ate - guarda.global_position.x) / Ronda.PASSO + vigia.espera * 0.8
	return 0.0


## Avança até o último vão antes do guarda, se der tempo ou se o vão ainda estiver no escuro.
func _ate_o_proximo_abrigo(guarda: Inimigo, tempo: float) -> Array:
	var melhor: Interacao = null
	for abrigo in _cena._abrigos:
		var onde := abrigo.global_position
		if absf(onde.y - _cena.santo.global_position.y) < 1.0 and onde.x > _x() + 0.5 and onde.x < guarda.global_position.x - 1.5:
			if (onde.x - _x()) / 1.5 < tempo - 0.2 or guarda.global_position.x - onde.x > Ronda.ALCANCE_DA_LUZ + 1.0:
				melhor = abrigo
	return ["direita", "baixo"] if melhor != null else _esconder_se(guarda)


func _esconder_se(de_quem: Inimigo) -> Array:
	var melhor: Interacao = null
	for abrigo in _cena._abrigos:
		if absf(abrigo.global_position.y - _cena.santo.global_position.y) < 1.0 and (melhor == null or absf(abrigo.global_position.x - _x()) < absf(melhor.global_position.x - _x())):
			melhor = abrigo
	var falta := melhor.global_position.x - _x()
	if absf(falta) < 0.6:
		return ["cima"]
	# Longe da luz, espera ali mesmo; senão corre para o vão mais próximo.
	if absf(de_quem.global_position.x - _x()) > Ronda.ALCANCE_DA_LUZ + 1.0 and falta < 0.0:
		return []
	return ["direita" if falta > 0.0 else "esquerda"]


func _jogar_errado() -> void:
	_abrir(CENA, CenaEsconderijo.Parte.RUAS)
	await _controle()
	while _tempo < LIMITE and not _momentos.has("alarme"):
		_segurar(["direita"] if _x() < 24.0 else [])
		await _quadro()
	_segurar([])
	_conferir("quem corre na luz é visto, e o guarda grita", _momentos.has("desconfiou") and _esta().alarmes == 1, "aos %.1f s" % _tempo)
	_conferir("chegam cinco reforços", _cena.na_luta.size() == 6, "%d na luta" % _cena.na_luta.size())
	await _esperar_por(func() -> bool: return _cena.derrotas > 0, 120.0)
	_conferir("quem não se defende perde", _cena.derrotas == 1)
	await _momento("recomeca_trecho", 30.0)
	await _esperar(1.0)
	_conferir("e o trecho recomeça do início, sem reforços", absf(_x() - 9.6) < 1.5 and _cena.na_luta.is_empty(), "x = %.1f" % _x())
	var tentativas := 0
	while tentativas < 6 and not _momentos.has("venceu_o_alarme"):
		tentativas += 1
		_momentos.erase("alarme")
		_momentos.erase("recomeca_trecho")
		while _tempo < LIMITE and not _momentos.has("alarme"):
			_segurar(["direita"] if _x() < 24.0 else [])
			await _quadro()
		while _tempo < LIMITE and not _momentos.has("venceu_o_alarme") and not _momentos.has("recomeca_trecho"):
			await _lutar_ate("venceu_o_alarme", 1.0)
	_conferir("dá para vencer os reforços", _momentos.has("venceu_o_alarme"), "%d tentativa(s), vida %d" % [tentativas, _cena.santo.vida])
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaEsconderijo.Parte.size()):
		var nome: String = CenaEsconderijo.Parte.find_key(parte)
		_abrir(CENA, parte)
		if parte == CenaEsconderijo.Parte.SOTAO:
			_conferir("começar em " + nome, await _momento("torquato_sem_luz", 90.0))
		else:
			await _controle()
			await _esperar(1.0)
			_conferir("começar em " + nome, _cena.santo.no_controle and _cena.santo.is_on_floor(), "x = %.1f, y = %.1f" % [_x(), _cena.santo.global_position.y])
		await _fechar()
