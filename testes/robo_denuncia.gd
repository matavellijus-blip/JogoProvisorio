extends RoboDeCena
## Robô da cena S5 ("A denúncia"): anda até o trono, ouve a acusação e entrega a espada, o escudo e o cinto.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_denuncia.tscn
## Para rodar só um pedaço, depois de "--": certo ou partes.

const CENA := "res://cenas/denuncia.tscn"


func _pedacos() -> Dictionary[String, Callable]:
	return {"certo": _jogar_certo, "partes": _comecar_em_cada_parte}


func _jogar_certo() -> void:
	_abrir(CENA)
	await _controle()
	_segurar(["direita"])
	_conferir("passa por Valente", await _momento("valente", 40.0))
	_conferir("chega diante do trono", await _momento("acusacao", 40.0), "x = %.1f" % _x())
	_segurar([])
	var icones := _cena._icones
	await _momento("pede_espada")
	await _esperar(4.0)
	_conferir("o jogo espera a decisão", not _momentos.has("sem_espada") and icones.tem("atacar") and icones.tem("defender"))
	await _toque()
	await _momento("pede_escudo", 20.0)
	_conferir("sem espada, some o ataque", not icones.tem("atacar") and icones.tem("defender"))
	await _toque()
	await _momento("pede_cinto", 20.0)
	_conferir("sem escudo, some o bloqueio", not icones.tem("defender"))
	await _toque()
	await _momento("sentenca", 60.0)
	_conferir("sem cinto, some a barra de vida", (_cena._vida.get_parent() as Control).modulate.a < 0.01)
	_conferir("a cena termina", await _esperar_por(func() -> bool: return _cena.acabou, 30.0))
	_conferir_falas(FalasDenuncia.FALAS)
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte in range(1, CenaDenuncia.Parte.size()):
		_abrir(CENA, parte)
		await _esperar(5.0)
		_conferir("começar em " + CenaDenuncia.Parte.find_key(parte), _cena.santo.is_on_floor() and absf(_x() - SalaDoTrono.X_DIANTE) < 0.3, "x = %.1f" % _x())
		await _fechar()
