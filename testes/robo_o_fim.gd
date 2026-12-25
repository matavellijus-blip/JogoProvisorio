extends RoboDeCena
## Robô da cena S9 ("O fim"): anda entre as fileiras, aperta o botão uma vez (tudo para, e o tempo volta) e outra vez
## (nada acontece), e espera até o corpo ser arrastado. Confere também as duas opções de violência reduzida.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_o_fim.tscn
## Para rodar só um pedaço, depois de "--": certo, reduzida ou partes.

const CENA := "res://cenas/o_fim.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _assistir, "reduzida": _violencia_reduzida, "partes": _comecar_em_cada_parte}


func _esta() -> CenaOFim:
	return _cena as CenaOFim


func _bater(acao: String) -> void:
	_segurar([acao])
	await get_tree().process_frame
	await get_tree().process_frame
	_segurar([])
	await get_tree().process_frame


func _assistir() -> void:
	_abrir(CENA)
	await _controle()
	while _tempo < LIMITE and not _momentos.has("valente"):
		_segurar(["direita"] if _cena.santo.no_controle else [])
		await _quadro()
	_segurar([])
	_conferir("Valente larga o bastão", await _momento("larga", 20.0) and not _cena.pessoas["Valente"].tem_arma_na_mao())
	await _momento("em_pe", 40.0)
	var comeco: float = _momentos["em_pe"]
	await _esperar(6.0)
	await _bater("interagir")
	_conferir("tudo para", await _momento("para_tudo", 2.0) and Engine.time_scale < 0.01)
	var golpes := _esta().golpes
	await _momento("volta_o_tempo", 30.0)
	_conferir("nenhum golpe enquanto o tempo espera", _esta().golpes == golpes and Engine.time_scale == 1.0, "%d golpes" % golpes)
	await _esperar(3.0)
	await _bater("interagir")
	await _esperar(1.0)
	_conferir("na segunda vez, ele não ergue a mão", not _esta().parado and _esta()._botao.visible)
	_conferir("a câmera sai e a tela fica preta", await _momento("preto", 200.0) and _cena._cortina.color.a == 1.0 and not _esta()._botao.visible)
	_conferir("de quatro antes de cair, e caído quando a câmera sai", _momentos["de_joelhos"] < _momentos["de_quatro"] and _momentos["de_quatro"] < _momentos["caiu"] and _momentos["caiu"] < _momentos["camera_sai"])
	await _momento("ultimo", 60.0)
	_conferir("as pancadas continuam no escuro", _momentos["ultimo"] - _momentos["preto"] > 10.0)
	_conferir("dura cerca de um minuto e meio", _momentos["ultimo"] - comeco > 65.0 and _momentos["ultimo"] - comeco < 125.0, "%.0f s, %d golpes" % [_momentos["ultimo"] - comeco, _esta().golpes])
	await _momento("silencio", 8.0)
	_conferir("todos os momentos", _momentos.has_all(["em_pe", "de_joelhos", "braco", "baixa_o_outro", "de_quatro", "resiste", "caiu", "recruta", "silencio"]))
	_conferir("o corpo é arrastado", await _momento("arrasta", 40.0))
	_conferir("a cena termina", await _esperar_por(func() -> bool: return _cena.acabou, 40.0))
	_conferir_falas(FalasOFim.FALAS)
	await _fechar()


func _violencia_reduzida() -> void:
	Ajustes.sem_sangue = true
	Ajustes.martirio_escuro = true
	_abrir(CENA, CenaOFim.Parte.GOLPES)
	await _momento("em_pe", 20.0)
	await _esperar(5.0)
	_conferir("a tela fica preta, com o botão aceso", _cena._cortina.color.a == 1.0 and _esta()._botao.visible)
	await _momento("jardim_vazio", 200.0)
	_conferir("a imagem volta com o jardim vazio", not _cena.santo.visible and _esta()._mancha_no_chao == null)
	_conferir("e a cena termina", await _esperar_por(func() -> bool: return _cena.acabou, 20.0))
	Ajustes.sem_sangue = false
	Ajustes.martirio_escuro = false
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaOFim.Parte.size()):
		_abrir(CENA, parte)
		await _esperar(4.0)
		_conferir("começar em " + CenaOFim.Parte.find_key(parte), _cena.parte == parte, "x = %.1f" % _x())
		await _fechar()
