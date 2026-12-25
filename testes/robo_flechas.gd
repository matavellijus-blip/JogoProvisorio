extends RoboDeCena
## Robô da cena S6 ("As flechas"): trava o corpo na hora de cada flecha e resiste na última leva. Depois joga mal, para
## conferir que errar tudo ainda deixa passar, e desiste da última leva, para ouvir o anjo e recomeçar dela.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_flechas.tscn
## Para rodar só um pedaço, depois de "--": certo, errado, segurando ou partes.

const CENA := "res://cenas/flechas.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _jogar_certo, "errado": _jogar_errado, "segurando": _segurar_o_botao, "partes": _comecar_em_cada_parte}


func _esta() -> CenaFlechas:
	return _cena as CenaFlechas


## Aperta no fim de cada círculo e, na resistência, quatro vezes por segundo.
func _jogar_ate(momento: String, travar := true) -> void:
	var ultimo := -1.0
	while _tempo < LIMITE and not _momentos.has(momento):
		var agora := travar and _esta().falta >= 0.0 and _esta().falta < 0.06 or _esta().resistindo and _tempo - ultimo > 0.25
		if agora and _tempo - ultimo > 0.2:
			ultimo = _tempo
			await _toque()
		else:
			await _quadro()


func _jogar_certo() -> void:
	_abrir(CENA)
	await _jogar_ate("ultima")
	_conferir("trava em todas as flechas", _esta().acertos == 9, "%d de 9, vida %d" % [_esta().acertos, _cena.santo.vida])
	await _jogar_ate("resistiu")
	_conferir("resiste até a ordem de parar", _momentos.has("resistiu") and not _momentos.has("desmaiou"), "vida %d, %d flechas" % [_cena.santo.vida, _esta().cravadas.size()])
	_conferir("a sombra ganha as hastes", await _momento("sombra", 12.0), "%d flechas" % _esta().cravadas.size())
	await _momento("escuro", 20.0)
	_conferir("a tela preta demora", await _esperar_por(func() -> bool: return _cena.acabou, 60.0) and _tempo - _momentos["escuro"] > 15.0, "%.0f s" % (_tempo - _momentos["escuro"]))
	_conferir_falas(FalasFlechas.FALAS)
	await _fechar()


func _jogar_errado() -> void:
	_abrir(CENA, CenaFlechas.Parte.LEVAS)
	await _momento("ultima", 90.0)
	_conferir("errar todas não derruba", _cena.santo.vida > 0, "vida %d" % _cena.santo.vida)
	_conferir("sem tocar, ele desmaia", await _momento("desmaiou", 60.0))
	_conferir("a cena volta da última leva", await _momento("recomeca_ultima", 40.0), "%d flechas" % _esta().cravadas.size())
	await _jogar_ate("resistiu", false)
	_conferir("na segunda vez, passa", _momentos.has("resistiu"), "vida %d" % _cena.santo.vida)
	await _fechar()


func _segurar_o_botao() -> void:
	Ajustes.segurar_para_resistir = true
	_abrir(CENA, CenaFlechas.Parte.ULTIMA)
	await _momento("resistir", 40.0)
	_segurar(["interagir"])
	_conferir("segurar também resiste", await _momento("resistiu", 20.0) and not _momentos.has("desmaiou"), "vida %d" % _cena.santo.vida)
	Ajustes.segurar_para_resistir = false
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaFlechas.Parte.size()):
		_abrir(CENA, parte)
		await _esperar(5.0)
		_conferir("começar em " + CenaFlechas.Parte.find_key(parte), _cena.parte == parte, "%d flechas" % _esta().cravadas.size())
		await _fechar()
