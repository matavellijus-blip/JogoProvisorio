extends RoboDeCena
## Robô da cena S8 ("Os degraus"): sobe devagar, derruba cada soldado com a rasteira, manda ficar e chega ao imperador.
## Depois não faz nada no segundo lance, para cair três vezes e voltar ao primeiro.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_degraus.tscn
## Para rodar só um pedaço, depois de "--": certo, errado ou partes.

const CENA := "res://cenas/degraus.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _jogar_certo, "errado": _jogar_errado, "partes": _comecar_em_cada_parte}


func _esta() -> CenaDegraus:
	return _cena as CenaDegraus


func _bater(acao: String) -> void:
	_segurar([acao])
	await get_tree().process_frame
	await get_tree().process_frame
	_segurar([])
	await get_tree().process_frame


## Sobe e luta até o momento marcado. Sem "lutar", só anda.
func _subir_ate(momento: String, lutar := true) -> void:
	while _tempo < LIMITE and not _momentos.has(momento):
		var esta := _esta()
		var lutando := not esta.investidas.is_empty()
		if lutar and esta.pode_comandar:
			await _bater("interagir")
		elif lutando:
			var quem: Investida = null
			for investida in esta.investidas:
				if investida.estado in [Investida.Estado.CORRE, Investida.Estado.PASSO]:
					quem = investida
					break
			if lutar and quem != null and quem.lado != _cena.santo.direcao:
				_segurar(["direita" if quem.lado > 0.0 else "esquerda"])
			elif lutar and quem != null and quem.falta() < 0.05:
				await _bater("atacar")
			else:
				_segurar([])
		else:
			_segurar(["direita"] if _cena.santo.no_controle else [])
		await _quadro()
	_segurar([])


func _jogar_certo() -> void:
	_abrir(CENA)
	for i in 4:
		await _subir_ate("venceu_lance_%d" % (i + 1))
		_conferir("vence o lance %d" % (i + 1), _esta().voltas == 0, "%d quedas" % _esta().quedas)
	await _subir_ate("dez")
	await _esperar(1.5)
	await _bater("interagir")
	_conferir("os dez caem", await _momento("fiquem", 5.0))
	_conferir("a família ergue a cabeça", await _momento("familia", 90.0))
	_conferir("eles se levantam", await _momento("levantam", 60.0))
	_conferir("a cena termina", await _esperar_por(func() -> bool: return _cena.acabou, 20.0))
	_conferir_falas(FalasDegraus.FALAS)
	await _fechar()


func _jogar_errado() -> void:
	_abrir(CENA, CenaDegraus.Parte.LANCE2)
	await _subir_ate("volta_ao_lance_1", false)
	_conferir("na terceira queda, volta ao lance anterior", _esta().voltas == 1 and absf(_x() - 4.8) < 0.5, "x = %.1f" % _x())
	await _subir_ate("venceu_lance_2")
	_conferir("e sobe de novo", _momentos.has("venceu_lance_1") and _momentos.has("venceu_lance_2"))
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaDegraus.Parte.size()):
		_abrir(CENA, parte)
		await _esperar(4.0)
		_conferir("começar em " + CenaDegraus.Parte.find_key(parte), _cena.parte == parte and absf(_cena.santo.global_position.y - Palatino.altura_em(_x())) < 0.3, "x = %.1f y = %.1f" % [_x(), _cena.santo.global_position.y])
		await _fechar()
