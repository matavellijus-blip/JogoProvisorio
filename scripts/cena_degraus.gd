class_name CenaDegraus
extends CenaDeLuta
## Cena S8 da fase de São Sebastião: "Os degraus". De túnica e bengala, ele sobe devagar até os imperadores. Só tem uma
## rasteira, no tempo certo, e uma ordem: "FIQUE!". No alto, fala com Diocleciano diante de todos.
## Da Paixão: ele se põe nos degraus de Heliogábalo e repreende os imperadores. A luta e a claridade são criação.

enum Parte { SUBIDA, LANCE1, LANCE2, LANCE3, LANCE4, TOPO, IMPERADOR }

## Quem vem em cada lance: [de que lado, segundos de espera, com armadura].
const LANCES: Array[Array] = [
	[[1.0, 0.8, false]],
	[[1.0, 0.4, false], [1.0, 2.7, false]],
	[[1.0, 0.4, false], [-1.0, 0.9, false]],
	[[1.0, 0.4, true]]]
const PASSO := 1.15
## Quanto antes ou depois da pisada ainda vale.
const FOLGA := 0.17
const QUEDAS_ATE_VOLTAR := 3
const X_DO_SANTO := 57.5
const DO_TOPO := 10
## O último quadro desta cena é o primeiro da próxima.
const FIM := [Vector3(X_DO_SANTO - 0.6, Palatino.Y_DO_ALTO + 1.7, 4.6), Vector3(X_DO_SANTO + 1.6, Palatino.Y_DO_ALTO + 1.05, 0), 46.0]

const FIQUE := {"en": "STAY!", "pt": "FIQUE!"}

var investidas: Array[Investida] = []
var quedas := 0
var voltas := 0
## O botão de comandar está aceso.
var pode_comandar := false
var pode_varrer := false

var _bengala: Bengala
var _claridade: Claridade
var _circulo: CirculoDeTempo
var _varrendo := false
var _ajoelhado := false
var _corpos: Array[Array] = []
var _dez: Array[Cidadao] = []
var _povo: Array[Cidadao] = []
var _familia: Array[Cidadao] = []


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	var y := Palatino.Y_DO_ALTO
	var x := X_DO_SANTO
	return {
		"Praca": [Vector3(-12.5, 1.5, 7.5), Vector3(8.0, 4.6, -4.0), 60.0],
		"Luz": [Vector3(-3.6, 1.5, 3.4), Vector3(-1.6, 1.15, 0), 42.0],
		"Templo": [Vector3(x - 6.5, y + 2.2, 7.5), Vector3(x + 3.4, y + 3.4, -8.0), 60.0],
		"Imperador": [Vector3(x + 2.6, y + 1.8, -1.0), Vector3(x + 3.65, y + 1.62, -4.4), 36.0],
		"Rosto": [Vector3(x + 1.8, y + 1.55, -1.7), Vector3(x - 0.1, y + 1.45, 0), 36.0],
		"Caidos": [Vector3(x - 1.8, y + 2.2, 3.6), Vector3(x + 2.2, y + 0.4, -1.2), 54.0],
		"Familia": [Vector3(x - 1.4, y + 1.0, -1.0), Vector3(x - 3.6, y + 0.75, -3.6), 40.0],
		"Fim": FIM,
	}


# Preparação


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _montar_cena() -> void:
	Impacto.detalhado = true
	_estilo.velocidade = PASSO
	var boneco := santo.boneco
	boneco.vestir_manto(false)
	boneco.mostrar_cinto(false)
	boneco.inclinacao = -7.0
	_bengala = Bengala.new()
	_bengala.dono = boneco
	add_child(_bengala)
	_bengala.segurar(0.1)
	_bengala.bateu.connect(func() -> void: _som("prefeito_bengala", -14.0))
	_claridade = Claridade.new()
	_claridade.forca = 0.45
	santo.add_child(_claridade)
	_circulo = CirculoDeTempo.new()
	_circulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	$Tela.add_child(_circulo)
	$Tela.move_child(_circulo, 0)
	for i in LANCES.size():
		var turma: Array[Cidadao] = []
		for j in LANCES[i].size():
			turma.append(_soldado(130 + 4 * i + j, LANCES[i][j][2]))
			turma[j].position = _posto(i, j)
			turma[j].rotation.y = PI / 2
			turma[j].visible = LANCES[i][j][0] > 0.0
		_corpos.append(turma)
	for i in DO_TOPO:
		var guarda := _soldado(150 + i, i % 5 == 2)
		guarda.position = Vector3(X_DO_SANTO + 9.0 + 1.0 * (i % 5), Palatino.Y_DO_ALTO, -0.9 + 1.5 * (i / 5) + 0.25 * (i % 2))
		guarda.rotation.y = PI / 2
		_dez.append(guarda)
	_por_o_povo()
	_por_os_imperadores()
	santo.reaparecer(_comeco_da_parte())
	santo.direcao = 1.0


func _soldado(numero: int, armadura: bool) -> Cidadao:
	var guarda := Elenco.soldado(numero)
	guarda.bainha = false
	guarda.arma = Combatente.Arma.ACO
	if armadura:
		guarda.gorro = false
		guarda.elmo = true
		guarda.cor_roupa = Color(0.5, 0.52, 0.56)
	add_child(guarda)
	return guarda


## Os da direita esperam no lance de cima; o da esquerda vem de longe, por trás, e só aparece quando corre.
func _posto(lance: int, qual: int) -> Vector3:
	var patamar := Palatino.PATAMARES[lance]
	var x: float = patamar.y - 1.2 + 1.3 * qual if LANCES[lance][qual][0] > 0.0 else patamar.x - 9.0
	return Vector3(x, Palatino.altura_em(x), 0)


func _comeco_da_parte() -> Vector3:
	if parte == Parte.SUBIDA:
		return Vector3(-5.0, 0.02, 0)
	if parte >= Parte.TOPO:
		var x := Palatino.PATAMARES[4].x + 0.8 if parte == Parte.TOPO else X_DO_SANTO
		return Vector3(x, Palatino.Y_DO_ALTO + 0.02, 0)
	return _comeco_do_lance(parte - Parte.LANCE1)


func _comeco_do_lance(lance: int) -> Vector3:
	var patamar := Palatino.PATAMARES[lance]
	return Vector3(patamar.x + 0.8, patamar.z + 0.02, 0)


## Na praça e no alto. Entre os do alto está a primeira família salva na noite dos telhados.
func _por_o_povo() -> void:
	for i in 14:
		var quem := Elenco.desconhecido(300 + 3 * i, i % 6 == 5)
		quem.position = Vector3(-13.5 + 0.95 * i, 0, -2.4 - 1.3 * (i % 3))
		quem.rotation.y = -PI / 2 - 0.2
		add_child(quem)
		_povo.append(quem)
	var do_alto := gente_do_alto(self)
	_familia = do_alto.slice(-3)
	_povo.append_array(do_alto)


## A multidão em volta do templo, a mesma em S8 e no começo de S9. Os três últimos são a família salva.
static func gente_do_alto(cena: Node3D) -> Array[Cidadao]:
	var gente: Array[Cidadao] = []
	for i in 14:
		var quem := Elenco.desconhecido(360 + 7 * i, i % 5 == 4)
		var lado := -1.0 if i < 7 else 1.0
		quem.position = Vector3(X_DO_SANTO + 3.8 + lado * (5.6 + 0.85 * (i % 7)), Palatino.Y_DO_ALTO, -4.6 - 1.1 * (i % 3))
		quem.rotation.y = PI * 0.9 * -lado
		gente.append(quem)
	for i in 3:
		var parente := Elenco.desconhecido(41 + 3 * i, i == 2)
		parente.position = Vector3(X_DO_SANTO - 4.2 + 0.75 * i, Palatino.Y_DO_ALTO, -3.3 - 0.3 * (i % 2))
		parente.rotation.y = -2.4
		gente.append(parente)
	for quem in gente:
		cena.add_child(quem)
	return gente


func _por_os_imperadores() -> void:
	var porta := Vector3(Palatino.X_DO_TEMPLO, Palatino.Y_DO_ALTO + 1.0, Palatino.Z_DO_TEMPLO - 4.0)
	_pessoa("Diocleciano", porta + Vector3(-0.8, 0, 0), PI).visible = false
	_pessoa("Maximiano", porta + Vector3(1.7, 0, -0.8), PI).visible = false


func _texto_da_fala(id: String) -> Dictionary:
	return FalasDegraus.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasDegraus.DICAS[id]


## Fala solta, em balão, de quem não tem nome.
func _falar_em_balao(quem: Cidadao, id: String, segundos: float) -> void:
	falou.emit(id)
	await _balao(quem, Vector3(0, (0.9 if quem.deitado > 0.5 else quem.altura) + 0.4, 0), _texto_da_fala(id), segundos)


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("mercado_povo", -27.0)
	_de_lado(Vector3(0, 2.5, 10.2))
	if inicio == Parte.SUBIDA:
		await _comecar_a_subir()
	else:
		_camera.enquadrar(_lado)
		_clarear(0.6)
	if inicio < Parte.TOPO:
		await _subir_os_lances(maxi(inicio - Parte.LANCE1, 0))
	if inicio < Parte.IMPERADOR:
		await _no_topo()
	await _diante_do_imperador()


# A praça


func _comecar_a_subir() -> void:
	_comecar_parte(Parte.SUBIDA, "subida")
	_cortar_para("Praca")
	_clarear(2.4)
	santo.ir_ate(-1.6, 0.8)
	await _esperar(3.4)
	await _ver("Luz", 3.2)
	await _falar(null, "que_luz", 0.6)
	await _falar(null, "voce_esta", 0.5)
	var primeiro := _corpos[0][0] as Cidadao
	await _voltar_ao_jogo()
	_cercar(-6.0, Palatino.PATAMARES[0].y - 0.6)
	_mostrar_objetivo("subir", "direita")
	while santo.global_position.x < 1.6:
		await get_tree().process_frame
	await _falar_em_balao(primeiro, "nao_pode_ser", 1.8)
	await _falar_em_balao(_corpos[1][0], "eu_atirei", 2.0)


# Os quatro lances


func _subir_os_lances(primeiro: int) -> void:
	var lance := primeiro
	if santo.no_controle == false:
		await _voltar_ao_jogo()
	while lance < LANCES.size():
		if await _um_lance(lance):
			lance += 1
			continue
		# Na terceira queda, ele volta ao lance anterior.
		voltas += 1
		await _ouvir_o_anjo(FalasDegraus.DO_ANJO)
		for i in range(maxi(lance - 1, 0), lance + 1):
			_devolver_ao_posto(i)
		lance = maxi(lance - 1, 0)
		santo.reaparecer(_comeco_do_lance(lance))
		santo.direcao = 1.0
		_soltar_o_joelho(0.05)
		_lado.call("centralizar")
		santo.dar_controle()
		marcou.emit("volta_ao_lance_%d" % (lance + 1))


func _devolver_ao_posto(lance: int) -> void:
	for i in _corpos[lance].size():
		var guarda: Cidadao = _corpos[lance][i]
		guarda.posar_para({"deitado": 0.0, "empunhando": 0.0, "investida": 0.0, "inclinacao": 0.0}, 0.05)
		guarda.position = _posto(lance, i)
		guarda.visible = LANCES[lance][i][0] > 0.0
		guarda.rotation.y = PI / 2


func _um_lance(lance: int) -> bool:
	_comecar_parte(Parte.LANCE1 + lance, "lance_%d" % (lance + 1))
	var patamar := Palatino.PATAMARES[lance]
	_cercar(minf(patamar.x - 1.8, santo.global_position.x - 1.0), patamar.y - 1.0)
	quedas = 0
	while santo.global_position.x < patamar.x + 2.6:
		await get_tree().process_frame
	_cercar(patamar.x + 1.0, patamar.y - 1.0)
	pode_varrer = true
	for i in LANCES[lance].size():
		var quem: Array = LANCES[lance][i]
		var investida := Investida.new()
		investida.corpo = _corpos[lance][i]
		investida.santo = santo
		investida.lado = quem[0]
		investida.espera = quem[1]
		if quem[2]:
			investida.velocidade = 2.6
			investida.duracao_do_passo = 0.95
		investida.bateu.connect(_ao_apanhar)
		investida.caiu.connect(_ao_cair)
		add_child(investida)
		investidas.append(investida)
	painel.mostrar("", "atacar", _dica("armadura" if lance == 3 else "rasteira"))
	while quedas < QUEDAS_ATE_VOLTAR and not investidas.all(func(quem: Investida) -> bool: return quem.estado == Investida.Estado.FICA):
		_acompanhar_o_passo()
		await get_tree().process_frame
	pode_varrer = false
	pode_comandar = false
	_circulo.esconder()
	painel.esconder()
	var venceu := quedas < QUEDAS_ATE_VOLTAR
	if venceu:
		marcou.emit("venceu_lance_%d" % (lance + 1))
	else:
		await _esperar(0.9)
		marcou.emit("terceira_queda")
	for investida in investidas:
		investida.queue_free()
	investidas.clear()
	if venceu and lance == 0:
		_reclamar(_corpos[0][0])
	return venceu


func _reclamar(caido: Cidadao) -> void:
	await _esperar(1.9)
	await _falar_em_balao(caido, "nao_consigo", 3.2)


## O círculo se fecha no pé de quem está dando o último passo.
func _acompanhar_o_passo() -> void:
	for investida in investidas:
		if investida.estado == Investida.Estado.PASSO:
			_circulo.alvo = investida.pe
			_circulo.mostrar(1.0 - maxf(investida.falta(), 0.0) / investida.duracao_do_passo)
			return
	_circulo.esconder()


func _process(delta: float) -> void:
	super(delta)
	if _varrendo or _ajoelhado:
		return
	if pode_varrer and Input.is_action_just_pressed("atacar"):
		_varrer()
	elif pode_comandar and Input.is_action_just_pressed("interagir"):
		_comandar()


func _varrer() -> void:
	_varrendo = true
	_estilo.velocidade = 0.01
	var certo := false
	for investida in investidas:
		if absf(investida.falta()) <= FOLGA and investida.lado == santo.direcao:
			certo = true
			investida.cair()
	_circulo.responder(certo)
	_som("golpe", -8.0)
	var boneco := santo.boneco
	boneco.posar_para({"agachado": 0.7, "inclinacao": -16.0}, 0.12)
	var varrer := create_tween()
	varrer.tween_property(_bengala, "varrida", 1.0, 0.24).from(0.02)
	varrer.tween_interval(0.12)
	varrer.tween_property(_bengala, "varrida", 0.0, 0.01)
	await _esperar(0.3)
	boneco.posar_para({"agachado": 0.0, "inclinacao": -7.0}, 0.3)
	# Quem erra o tempo fica um instante sem poder tentar de novo.
	await _esperar(0.15 if certo else 0.5)
	_varrendo = false
	_estilo.velocidade = PASSO


func _ao_cair() -> void:
	_som("queda", -4.0)
	Impacto.tremer(0.25)
	pode_comandar = true
	painel.mostrar("", "interagir", _dica("comandar"))
	marcou.emit("no_chao")


func _comandar() -> void:
	pode_comandar = false
	painel.esconder()
	for investida in investidas:
		if investida.estado == Investida.Estado.CAIDO:
			investida.ficar()
			santo.direcao = investida.lado
	_claridade.pulsar(1.3)
	santo.boneco.posar_para({"apontando": 1.0}, 0.15)
	marcou.emit("comandou")
	if parte == Parte.LANCE1 and voltas == 0:
		await _falar(santo.boneco, "fique", 0.0)
	else:
		await _balao(santo, Vector3(0, 2.3, 0), FIQUE, 1.0)
	santo.boneco.posar_para({"apontando": 0.0}, 0.4)


## A luz não deixa o golpe matá-lo, mas ele cai sobre um joelho.
func _ao_apanhar() -> void:
	if _ajoelhado:
		return
	quedas += 1
	_ajoelhado = true
	marcou.emit("de_joelho")
	santo.tirar_controle()
	_claridade.pulsar(1.8, 1.4)
	_som("bloqueio", -6.0)
	Impacto.tremer(0.35)
	santo.boneco.levar_pancada(1.0)
	santo.boneco.posar_para({"ajoelhado": 1.0, "inclinacao": -14.0}, 0.25)
	for investida in investidas:
		investida.recuar()
	if quedas >= QUEDAS_ATE_VOLTAR:
		return
	await _esperar(1.2)
	_soltar_o_joelho(0.6)
	santo.dar_controle()


func _soltar_o_joelho(duracao: float) -> void:
	_ajoelhado = false
	santo.boneco.posar_para({"ajoelhado": 0.0, "inclinacao": -7.0}, duracao)


# O alto


func _no_topo() -> void:
	_comecar_parte(Parte.TOPO, "topo")
	if santo.no_controle == false:
		await _voltar_ao_jogo()
	_cercar(minf(Palatino.PATAMARES[4].x - 1.8, santo.global_position.x - 1.0), X_DO_SANTO + 1.0)
	while santo.global_position.x < X_DO_SANTO - 0.4:
		await get_tree().process_frame
	_parar_o_jogo()
	_cercar_nada()
	santo.ir_ate(X_DO_SANTO, PASSO)
	for i in _dez.size():
		var guarda := _dez[i]
		guarda.posar_para({"empunhando": 1.0, "angulo_arma": 60.0}, 0.3)
		_mandar(guarda, [guarda.position - Vector3(6.6, 0, 0)], 3.4, guarda.position - Vector3(12, 0, 0))
	await _esperar(1.1)
	painel.mostrar("", "interagir", _dica("todos"))
	marcou.emit("dez")
	# Só o botão de comandar acende. Os dez diminuem o passo, mas continuam vindo.
	while not Input.is_action_just_pressed("interagir"):
		for guarda in _dez:
			guarda.pressa = 0.0 if guarda.position.x < X_DO_SANTO + 1.8 else 1.0
		await get_tree().process_frame
	painel.esconder()
	_bater_a_bengala()
	await _esperar(0.35)
	_som("prefeito_bengala", 2.0)
	_som("igreja_luz", -8.0)
	_claridade.pulsar(2.4, 1.8)
	Impacto.tremer(0.4)
	for guarda in _dez:
		guarda.ir([] as Array[Vector3])
		guarda.posar_para({"deitado": 1.0, "empunhando": 0.0}, 0.3)
	_som("queda", 0.0)
	_ambiente("mercado_povo", -60.0, 0.4)
	marcou.emit("fiquem")
	await _falar(santo.boneco, "fiquem", 1.6)


func _bater_a_bengala() -> void:
	var bater := create_tween().set_trans(Tween.TRANS_SINE)
	bater.tween_property(_bengala, "erguida", 0.5, 0.2)
	bater.tween_property(_bengala, "erguida", 0.0, 0.15)


func _diante_do_imperador() -> void:
	_comecar_parte(Parte.IMPERADOR, "imperador")
	if _dez[0].deitado < 0.5 and _dez[0].position.x > X_DO_SANTO + 8.0:
		for guarda in _dez:
			guarda.position.x -= 6.0
			guarda.deitado = 1.0
	var boneco := santo.boneco
	var imperador := pessoas["Diocleciano"]
	var outro := pessoas["Maximiano"]
	imperador.visible = true
	outro.visible = true
	await _ver("Templo", 3.6)
	var y := Palatino.Y_DO_ALTO
	_mandar(imperador, [Vector3(X_DO_SANTO + 3.9, y + 1.0, Palatino.Z_DO_TEMPLO + 0.9), Vector3(X_DO_SANTO + 3.7, y + 0.4, Palatino.Z_DO_TEMPLO + 2.6), Vector3(X_DO_SANTO + 3.6, y, -4.6)], 1.3, Vector3(X_DO_SANTO, y, 0))
	_mandar(outro, [Vector3(X_DO_SANTO + 5.3, y + 1.0, Palatino.Z_DO_TEMPLO + 0.6), Vector3(X_DO_SANTO + 5.3, y + 1.0, Palatino.Z_DO_TEMPLO + 0.9)], 1.2, Vector3(X_DO_SANTO, y, 0))
	for quem in _povo:
		quem.posar_para({"ajoelhado": 1.0, "inclinacao": -48.0}, randf_range(0.8, 1.6))
	_virar_o_corpo(0.72, 0.9)
	boneco.olhar(imperador)
	imperador.olhar(boneco)
	outro.olhar(boneco)
	if imperador.andando():
		await imperador.chegou
	marcou.emit("de_pe")
	await _ver("Imperador", 2.6)
	await _falar(imperador, "voce_e_sebastiao", 0.8)
	await _ver("Rosto", 2.0)
	await _falar(boneco, "me_levantou", 0.8)
	# Ele olha as cicatrizes e os homens caídos, e por um instante tem medo.
	await _ver("Imperador", 1.8)
	imperador.olhar(_dez[1])
	await _esperar(1.0)
	imperador.mudar_humor(0.7, 0.4)
	imperador.posar_para({"inclinacao": 6.0}, 0.6)
	await _esperar(1.0)
	imperador.olhar(boneco)
	await _ver("Rosto", 1.8)
	await _falar(boneco, "rezamos_por_roma", 0.8)
	await _ver("Imperador", 1.8)
	imperador.posar_para({"inclinacao": 0.0}, 0.8)
	await _falar(imperador, "por_que_voltou", 0.7)
	await _ver("Rosto", 1.8)
	await _falar(boneco, "fiquei_calado", 1.0)
	# A família salva é a primeira a erguer a cabeça. Outras a seguem.
	await _ver("Familia", 2.0)
	for i in _familia.size():
		_erguer_a_cabeca(_familia[i], 0.5 * i)
	await _esperar(1.8)
	for quem in _povo:
		if quem not in _familia:
			_erguer_a_cabeca(quem, randf_range(0.0, 2.2))
	marcou.emit("familia")
	await _ver("Imperador", 2.4)
	imperador.mudar_humor(0.3, 0.5)
	await _esperar(1.4)
	imperador.olhar(_familia[0])
	await _esperar(1.0)
	imperador.olhar(_povo[20])
	await _esperar(1.0)
	imperador.mudar_humor(-0.3, 0.6)
	await _falar(imperador, "hipodromo", 0.8)
	# Nenhum guarda se move.
	await _ver("Caidos", 2.4)
	_virar_o_corpo(0.0, 0.9)
	boneco.olhar(_dez[0])
	await _esperar(1.0)
	boneco.olhar(_dez[7])
	await _esperar(1.0)
	await _falar(boneco, "podem_levantar", 0.5)
	for i in _dez.size():
		_dez[i].posar_para({"deitado": 0.0}, 0.8 + 0.07 * i)
	marcou.emit("levantam")
	await _ver("Fim", 2.6)
	boneco.olhar(null)
	boneco.soltar(0.4)
	_bengala.largar(santo.global_position + Vector3(0.1, 0, 0.75))
	_som("prefeito_bengala", -4.0)
	await _esperar(0.5)
	boneco.posar_para({"segurando": 1.0}, 0.9)
	for i in 2:
		_mandar(_dez[i], [Vector3(X_DO_SANTO + 1.0, y, -0.6 + 1.1 * i)], 1.1, santo.global_position)
	await _esperar(3.4)


func _erguer_a_cabeca(quem: Cidadao, atraso: float) -> void:
	await _esperar(atraso + 0.01)
	quem.olhar(pessoas["Diocleciano"])
	quem.posar_para({"inclinacao": 0.0}, 0.7)
