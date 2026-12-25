extends RoboDeCena
## Robô da cena S7 ("A casa de Irene"): repete as setas de cor nos cinco dias, vai até a trouxa, volta e sobe a escada.
## Depois erra nos dois primeiros dias (a história segue) e no terceiro (ele repete até acertar).
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_casa_de_irene.tscn
## Para rodar só um pedaço, depois de "--": certo, errado ou partes.

const CENA := "res://cenas/casa_de_irene.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _jogar_certo, "errado": _jogar_errado, "partes": _comecar_em_cada_parte}


func _esta() -> CenaCasaDeIrene:
	return _cena as CenaCasaDeIrene


## Responde às setas até o momento marcado. "errar" é quantas sequências ele erra de propósito.
func _repetir_ate(momento: String, errar := 0) -> void:
	var setas := _esta().sequencia
	while _tempo < LIMITE and not _momentos.has(momento):
		if setas.na_vez and setas.feitos < setas.botoes.size():
			var qual: String = setas.botoes[setas.feitos]
			if errar > 0 and setas.feitos == 2:
				errar -= 1
				qual = "cima" if qual != "cima" else "baixo"
			await _toque(qual)
			await get_tree().process_frame
			await get_tree().process_frame
		else:
			await _quadro()


func _jogar_certo() -> void:
	_abrir(CENA)
	_conferir("Irene o encontra respirando", await _momento("sopro", 60.0))
	await _repetir_ate("conversa")
	_conferir("acerta os cinco dias", _esta().erros == 0 and _momentos.has("janela"), "%d erros" % _esta().erros)
	_conferir("a conversa na mesa", await _momento("escolhe", 200.0))
	await _controle()
	await _usar("trouxa")
	_conferir("toca a trouxa", await _momento("trouxa", 10.0))
	await _esperar(1.0)
	await _controle()
	_conferir("e volta sozinho", absf(_x() - 0.6) < 0.3, "x = %.1f" % _x())
	await _usar("escada")
	_conferir("sobe, e a câmera fica com o prato", await _momento("prato", 30.0) and _cena.santo.global_position.y > 2.5, "y = %.1f" % _cena.santo.global_position.y)
	_conferir("a cena termina", await _esperar_por(func() -> bool: return _cena.acabou, 20.0))
	_conferir_falas(FalasCasaDeIrene.FALAS)
	await _fechar()


func _jogar_errado() -> void:
	_abrir(CENA, CenaCasaDeIrene.Parte.DIA1)
	await _repetir_ate("dia3", 2)
	_conferir("dois desmaios, e a história segue", _esta().erros == 2 and _ditas.has("morreu_no_campo"), "%d falas" % _ditas.size())
	await _repetir_ate("dia4", 2)
	_conferir("no terceiro dia, repete até acertar", _esta().erros == 4 and _ditas.has("um_morto"), "%d erros" % _esta().erros)
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaCasaDeIrene.Parte.size()):
		_abrir(CENA, parte)
		await _esperar(7.0)
		_conferir("começar em " + CenaCasaDeIrene.Parte.find_key(parte), _cena.parte == parte and _cena.santo.is_on_floor(), "x = %.1f" % _x())
		await _fechar()
