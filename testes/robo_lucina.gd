extends RoboDeCena
## Robô da cena S10 ("Lucina"): assiste à mesa, ao sonho, à busca e à catacumba, e confere que tudo acontece em ordem.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_lucina.tscn
## Para rodar só um pedaço, depois de "--": certo ou partes.

const CENA := "res://cenas/lucina.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _assistir, "partes": _comecar_em_cada_parte}


func _assistir() -> void:
	_abrir(CENA)
	for momento: String in ["no_sonho", "acorda", "mao", "corpo", "solta", "limpa", "cobre", "nicho", "senta", "oito", "na_tela"]:
		_conferir(momento, await _momento(momento, 90.0))
	_conferir("oito lâmpadas", (_cena as CenaLucina).acesas == 8)
	_conferir("a cena termina", await _esperar_por(func() -> bool: return _cena.acabou, 30.0))
	_conferir_falas(FalasLucina.FALAS)
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaLucina.Parte.size()):
		_abrir(CENA, parte)
		_conferir("começar em " + CenaLucina.Parte.find_key(parte), await _momento({1: "no_sonho", 2: "mao", 3: "nicho"}[parte], 60.0))
		await _fechar()
