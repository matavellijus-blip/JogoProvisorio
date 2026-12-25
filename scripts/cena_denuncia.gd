class_name CenaDenuncia
extends CenaDeLuta
## Cena S5 da fase de São Sebastião: "A denúncia". Ele anda até o trono de uniforme completo, ouve Fabiano, responde
## a Diocleciano e devolve a espada, o escudo e o cinto. A cada peça entregue, some da tela o comando dela.
## O diálogo segue o sentido do que a Paixão conta; a entrega das armas é criação.

enum Parte { ENTRADA, ACUSACAO, ENTREGA }

const VALENTE_FICA := 3
const PASSO := 1.9

## Uma palavra solta na sala, quando ele responde.
const MURMURIO: Array[Dictionary] = [{"en": "What did he say?", "pt": "O que ele disse?"}, {"en": "To the emperor?", "pt": "Ao imperador?"}]

var _corte: Array[Cidadao] = []
var _fileira: Array[Cidadao] = []


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	var x := SalaDoTrono.X_DIANTE
	var trono := SalaDoTrono.X_DO_TRONO
	return {
		"Sala": [Vector3(27.0, 3.4, 5.2), Vector3(4.0, 2.2, -1.2), 58.0],
		"Trono": [Vector3(x - 3.0, 1.9, 3.8), Vector3(trono - 1.6, 1.75, -0.4), 46.0],
		"Fabiano": [Vector3(x + 0.6, 1.65, 1.5), Vector3(x + 3.1, 1.5, -1.0), 38.0],
		"Imperador": [Vector3(trono - 3.6, 1.9, 1.7), Vector3(trono, 1.75, 0), 32.0],
		"DePerto": [Vector3(trono - 2.2, 1.75, 1.0), Vector3(trono, 1.75, 0), 30.0],
		"Rosto": [Vector3(x + 2.3, 1.6, 1.4), Vector3(x, 1.52, 0), 32.0],
		"Mao": [Vector3(x + 1.9, 1.15, 2.7), Vector3(x + 0.15, 0.8, 0), 44.0],
		"Chao": [Vector3(x + 1.5, 0.55, 2.0), Vector3(x + 0.3, 0.3, 0), 44.0],
		"Fim": [Vector3(x - 5.5, 3.0, 5.4), Vector3(x + 2.6, 1.4, -0.4), 54.0],
	}


# Preparação


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _montar_cena() -> void:
	Impacto.detalhado = true
	_estilo.velocidade = PASSO
	var imperador := _pessoa("Diocleciano", Vector3(SalaDoTrono.X_DO_TRONO - 0.05, SalaDoTrono.ALTO_DO_ESTRADO, 0), PI / 2)
	imperador.sentado = 1.0
	imperador.nos_bracos = 1.0
	imperador.olhar(santo.boneco)
	_pessoa("Fabiano", Vector3(SalaDoTrono.X_DIANTE + 3.1, 0, -1.3), PI / 2)
	for i in SalaDoTrono.GUARDAS.size():
		for fila in 2:
			var guarda := _pessoa("Valente", Vector3.ZERO) if i == VALENTE_FICA and fila == 0 else Elenco.soldado(80 + 2 * i + fila)
			if guarda.get_parent() == null:
				add_child(guarda)
			guarda.position = Vector3(SalaDoTrono.GUARDAS[i], 0, -1.75 if fila == 0 else 2.0)
			guarda.rotation.y = PI if fila == 0 else 0.0
			_fileira.append(guarda)
	for i in 8:
		var nobre := Elenco.desconhecido(110 + 7 * i)
		nobre.position = Vector3(21.4 + 1.15 * (i % 4) + (0.5 if i > 3 else 0.0), 0, -3.2 - 1.2 * (i / 4))
		nobre.rotation.y = -PI / 2
		add_child(nobre)
		_corte.append(nobre)
	santo.boneco.mostrar_escudo(true)
	santo.boneco.mostrar_arma(false)
	santo.reaparecer(Vector3(-4.6 if parte == Parte.ENTRADA else SalaDoTrono.X_DIANTE, 0.02, 0))
	santo.direcao = 1.0


func _texto_da_fala(id: String) -> Dictionary:
	return FalasDenuncia.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasDenuncia.DICAS[id]


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("igreja_nave", -26.0)
	if inicio <= Parte.ENTRADA:
		await _ate_o_trono()
	else:
		_prostrar(0.05)
		_cortar_para("Trono")
		_clarear(0.6)
	if inicio <= Parte.ACUSACAO:
		await _acusacao()
	await _entregar_tudo()


func _prostrar(duracao: float) -> void:
	for quem in _corte + ([pessoas["Fabiano"]] as Array[Cidadao]):
		quem.posar_para({"ajoelhado": 1.0, "inclinacao": -62.0, "maos_no_rosto": 0.75}, duracao)
	for guarda in _fileira:
		guarda.posar_para({"inclinacao": -9.0}, duracao)


func _erguer(quais: Array, duracao := 1.4) -> void:
	for quem: Cidadao in quais:
		quem.posar_para({"ajoelhado": 0.0, "inclinacao": 0.0, "maos_no_rosto": 0.0}, duracao)


# Até o trono


func _ate_o_trono() -> void:
	_comecar_parte(Parte.ENTRADA, "entrada")
	_cortar_para("Sala")
	_cercar(-5.4, SalaDoTrono.X_DIANTE + 0.6)
	_de_lado(Vector3(0, 2.2, 8.6))
	_clarear(2.4)
	await _esperar(1.8)
	_prostrar(1.6)
	_som("quartel_trombeta", -20.0)
	await _esperar(2.4)
	_camera.mover(_lado, 3.0)
	await _esperar(2.2)
	_mostrar_barras(1.2)
	await _voltar_ao_jogo()
	_mostrar_objetivo("trono", "direita")
	var valente := pessoas["Valente"]
	valente.olhar(Vector3(valente.position.x - 0.2, 0.0, -0.9))
	valente.mudar_humor(0.6, 0.5)
	while santo.global_position.x < valente.position.x - 1.4:
		await get_tree().process_frame
	santo.boneco.olhar(valente)
	marcou.emit("valente")
	while santo.global_position.x < valente.position.x + 1.2:
		await get_tree().process_frame
	santo.boneco.olhar(null)
	while santo.global_position.x < SalaDoTrono.X_DIANTE - 0.9:
		await get_tree().process_frame


# A acusação


func _acusacao() -> void:
	_comecar_parte(Parte.ACUSACAO, "acusacao")
	_parar_o_jogo()
	_cercar_nada()
	create_tween().tween_property(_barras, "modulate:a", 0.0, 0.8)
	santo.ir_ate(SalaDoTrono.X_DIANTE, 1.4)
	var fabiano := pessoas["Fabiano"]
	var imperador := pessoas["Diocleciano"]
	santo.boneco.olhar(imperador)
	await _ver("Trono", 2.6)
	_erguer([fabiano])
	await _esperar(1.4)
	_por(fabiano, fabiano.position, -PI / 2)
	fabiano.olhar(imperador)
	await _ver("Fabiano", 1.8)
	fabiano.estender_braco(0.7, 0.5)
	await _falar(fabiano, "um_deles", 0.3)
	fabiano.estender_braco(0.0, 0.5)
	# Um gesto do imperador, e Fabiano se cala.
	_camera.mover(tomada("Imperador"), 1.8)
	await _esperar(0.9)
	await imperador.estender_braco(0.75, 0.5)
	fabiano.posar_para({"inclinacao": -14.0}, 0.6)
	await _esperar(0.7)
	imperador.estender_braco(0.0, 0.7)
	await _esperar(0.6)
	await _falar(imperador, "ouvir_dele", 0.8)
	await _ver("Trono", 2.0)
	marcou.emit("de_pe")
	await _esperar(1.4)
	await _ver("Imperador", 1.8)
	await _falar(imperador, "entre_os_primeiros", 0.6)
	await _ver("Rosto", 1.8)
	await _falar(santo.boneco, "pelo_seu_bem", 0.7)
	await _ver("Imperador", 1.7)
	await _falar(imperador, "pelo_meu_bem", 0.8)
	await _ver("Rosto", 1.7)
	await _falar(santo.boneco, "rezei_pelo_senhor", 0.3)
	for i in 2:
		_balao(_corte[1 + 2 * i], Vector3(0, 1.5, 0), MURMURIO[i], 1.8)
		await _esperar(0.5)
	imperador.mudar_humor(0.6, 0.6)
	imperador.posar_para({"inclinacao": -20.0}, 1.0)
	await _ver("DePerto", 2.4)
	await _falar(imperador, "um_grao", 1.0)
	await _ver("Rosto", 2.0)
	await _falar(santo.boneco, "ja_ouvi", 0.8)
	await _ver("DePerto", 1.9)
	await _falar(imperador, "o_que_respondeu", 0.8)


# A resposta


func _entregar_tudo() -> void:
	_comecar_parte(Parte.ENTREGA, "entrega")
	_narrados.append("entrega")
	_mostrar_barras(1.6)
	await _ver("Mao", 2.4)
	await _narrar("entrega")
	var boneco := santo.boneco
	await _soltar("espada")
	# Ele desembainha devagar, mostra a lâmina deitada e abre a mão.
	boneco.mostrar_arma(true)
	boneco.angulo_arma = -60.0
	await boneco.posar_para({"empunhando": 1.0, "angulo_arma": 8.0}, 0.9)
	await _esperar(0.35)
	boneco.mostrar_arma(false)
	var espada := boneco.espada_solta()
	add_child(espada)
	await _cair(espada, Vector3(santo.global_position.x + 0.5, 0.95, 0.12), Vector3(santo.global_position.x + 0.62, 0.03, 0.25), Vector3(0, 0.5, PI / 2), "fase_espada_marmore")
	boneco.posar_para({"empunhando": 0.0, "angulo_arma": -35.0}, 0.8)
	_icones.apagar("atacar")
	marcou.emit("sem_espada")
	await _esperar(1.8)
	await _soltar("escudo")
	await boneco.posar_para({"guarda": 0.8}, 0.7)
	await _esperar(0.25)
	boneco.mostrar_escudo(false)
	var escudo := _escudo_no_chao()
	await _cair(escudo, Vector3(santo.global_position.x + 0.42, 1.0, 0.1), Vector3(santo.global_position.x + 0.95, 0.05, -0.35), Vector3(-PI / 2, 0.0, 0), "fase_escudo_marmore")
	boneco.posar_para({"guarda": 0.0}, 0.7)
	_icones.apagar("defender")
	create_tween().tween_property(_folego.get_parent(), "modulate:a", 0.0, 1.2)
	marcou.emit("sem_escudo")
	await _esperar(1.8)
	await _soltar("cinto")
	await boneco.posar_para({"na_fivela": 1.0}, 0.7)
	await _esperar(0.9)
	_som("quartel_fivela", -8.0)
	await _esperar(0.4)
	boneco.mostrar_cinto(false)
	var cinto := _cinto_no_chao()
	_camera.mover(tomada("Chao"), 1.6)
	await _cair(cinto, Vector3(santo.global_position.x + 0.2, 0.95, 0.05), Vector3(santo.global_position.x + 0.34, 0.02, 0.1), Vector3(0, 0.4, 0), "fase_cinto_marmore", 0.0)
	boneco.posar_para({"na_fivela": 0.0}, 0.8)
	create_tween().tween_property(_vida.get_parent(), "modulate:a", 0.0, 2.2)
	marcou.emit("sem_cinto")
	await _esperar(3.4)
	await _sentenca()


func _mostrar_barras(duracao: float) -> void:
	_barras.visible = true
	_barras.modulate.a = 0.0
	create_tween().tween_property(_barras, "modulate:a", 1.0, duracao)


## O jogo espera o tempo que for preciso: a decisão é de quem joga.
func _soltar(peca: String) -> void:
	var dica := _dica("soltar_" + peca)
	painel.mostrar("", "interagir", dica)
	marcou.emit("pede_" + peca)
	await get_tree().process_frame
	while not Input.is_action_just_pressed("interagir"):
		await get_tree().process_frame
	painel.esconder()


func _cair(peca: Node3D, de: Vector3, ate: Vector3, giro: Vector3, som: String, volume := -7.0) -> void:
	peca.position = de
	var cair := create_tween().set_parallel()
	cair.tween_property(peca, "position", ate, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	cair.tween_property(peca, "rotation", giro, 0.4)
	await cair.finished
	_som(som, volume)


func _escudo_no_chao() -> Node3D:
	var escudo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.42
	disco.bottom_radius = 0.42
	disco.height = 0.05
	disco.material = _pintura(santo.boneco.cor_escudo)
	escudo.mesh = disco
	escudo.scale = Vector3(1, 1, 1.25)
	var bossa := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.1
	esfera.height = 0.16
	esfera.material = _pintura(RomaEmBlocos.BRONZE)
	bossa.mesh = esfera
	bossa.position.y = 0.04
	escudo.add_child(bossa)
	var peca := Node3D.new()
	escudo.rotation.x = PI / 2
	peca.add_child(escudo)
	add_child(peca)
	return peca


func _cinto_no_chao() -> Node3D:
	var peca := Node3D.new()
	add_child(peca)
	for i in 9:
		var pedaco := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.11, 0.05, 0.012)
		caixa.material = _pintura(Color(0.3, 0.19, 0.12) if i > 0 else RomaEmBlocos.BRONZE)
		pedaco.mesh = caixa
		var volta := TAU * i / 10.0
		pedaco.position = Vector3(cos(volta) * 0.2, 0.02, sin(volta) * 0.13)
		pedaco.rotation.y = -volta + PI / 2
		peca.add_child(pedaco)
	return peca


func _pintura(cor: Color) -> StandardMaterial3D:
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = cor
	return tinta


# A sentença


func _sentenca() -> void:
	var imperador := pessoas["Diocleciano"]
	imperador.posar_para({"inclinacao": 0.0}, 1.4)
	imperador.mudar_humor(0.1, 1.0)
	await _ver("Imperador", 2.6)
	await _esperar(1.8)
	await _falar(imperador, "para_o_campo", 0.8)
	for i in 2:
		var guarda := _fileira[2 * SalaDoTrono.GUARDAS.size() - 2 + i]
		guarda.inclinacao = 0.0
		_mandar(guarda, [Vector3(santo.global_position.x - 0.75, 0, -0.7 if i == 0 else 0.7)], 1.7, Vector3(santo.global_position.x, 0, 0))
	pessoas["Valente"].olhar(santo.boneco)
	marcou.emit("sentenca")
	await _ver("Fim", 3.2)
	await _esperar(1.6)
	await _escurecer(2.6)
	await _esperar(0.6)
