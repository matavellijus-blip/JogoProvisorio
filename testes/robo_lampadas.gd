extends RoboDeCena
## Robô da cena S4 ("As lâmpadas"): anda pelo corredor, cai na armadilha, leva as famílias pelos telhados, desce a
## escada de serviço e senta ao lado de Irene. Confere as falas, as lâmpadas e que ninguém fica para trás.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_lampadas.tscn
## Para rodar só um pedaço, depois de "--": certo ou partes.

const CENA := "res://cenas/lampadas.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _jogar_certo, "partes": _comecar_em_cada_parte}


func _esta() -> CenaLampadas:
	return _cena as CenaLampadas


func _andar_ate(momento: String) -> void:
	while _tempo < LIMITE and not _momentos.has(momento):
		_segurar(["direita"] if _cena.santo.no_controle else [])
		await _quadro()
		_rastro()
	_segurar([])


func _lutar(nome: String) -> void:
	await _andar_ate("comeca_" + nome)
	var antes := _cena.derrotas
	var comeco := _tempo
	_conferir("vence " + nome, await _lutar_ate("venceu_" + nome), "em %.0f s, %d derrota(s), vida %d" % [_tempo - comeco, _cena.derrotas - antes, _cena.santo.vida])


func _jogar_certo() -> void:
	_abrir(CENA)
	await _andar_ate("apaga_Nicostrato")
	var acesas := _esta()._sotao.lampadas.values().filter(func(lampada: Lampada) -> bool: return lampada.acesa).size()
	_conferir("três lâmpadas apagadas, cinco acesas", acesas == 5, "%d acesas" % acesas)
	await _andar_ate("beco")
	await _lutar("beco")
	await _lutar("patio")
	await _andar_ate("portao")
	_conferir("o portão desce diante dele", _x() < Becos.X_DO_PORTAO, "x = %.1f" % _x())
	await _controle()
	await _usar("portao")
	_conferir("ele não consegue erguer", await _momento("nao_ergue", 10.0))
	await _controle()
	await _ir_ate(Becos.X_DA_ESCADA_DE_MAO, 0.15)
	while _tempo < LIMITE and not _momentos.has("telhados"):
		_segurar(["cima"])
		await _quadro()
	for i in 3:
		await _lutar("telhado_%d" % (i + 1))
	await _andar_ate("familias_a_salvo")
	await _momento("volta", 20.0)
	_conferir("as nove pessoas das famílias chegam ao esconderijo", _esta().familias.all(func(quem: Cidadao) -> bool: return quem.visible and quem.global_position.x < 31.0))
	await _andar_ate("botas")
	await _andar_ate("escada")
	for i in 3:
		await _lutar("patamar_%d" % (i + 1))
	await _andar_ate("rua")
	_conferir("Irene conta as três crianças", await _momento("contou", 30.0))
	_conferir("a luz da janela se apaga", await _momento("janela", 30.0))
	await _andar_ate("apaga_Marcos")
	await _momento("fim", 40.0)
	await _controle()
	await _usar("sentar")
	_conferir("o palácio se acende", await _momento("palacio", 40.0))
	await _esperar_por(func() -> bool: return _cena.acabou, 40.0)
	acesas = _esta()._sotao.lampadas.values().filter(func(lampada: Lampada) -> bool: return lampada.acesa).size()
	_conferir("sobra só a lâmpada de Sebastião", acesas == 1 and _esta()._sotao.lampadas["Sebastiao"].acesa)
	_conferir("ninguém morreu", _ninguem_morreu(_cena.guardas.filter(func(guarda: Inimigo) -> bool: return not guarda.vivo())))
	_conferir_falas(FalasLampadas.FALAS)
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaLampadas.Parte.size()):
		_abrir(CENA, parte)
		await _esperar(6.0)
		_conferir("começar em " + CenaLampadas.Parte.find_key(parte), _cena.santo.no_controle and _cena.santo.is_on_floor() or parte == CenaLampadas.Parte.RUA, "x = %.1f, y = %.1f" % [_x(), _cena.santo.global_position.y])
		await _fechar()
