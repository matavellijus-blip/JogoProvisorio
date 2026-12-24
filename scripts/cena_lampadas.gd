class_name CenaLampadas
extends CenaDeLuta
## Cena S4 da fase de São Sebastião: "As lâmpadas". O mesmo corredor sob o telhado, em várias noites: a cada poucos
## passos uma lâmpada se apaga, e ouve-se a voz de quem a acendeu. Duas missões interrompem a caminhada.
## As prisões, uma a uma, e a traição de Torquato vêm da Paixão; as famílias salvas são criação.

enum Parte { CORREDOR, BECO, PATIO, ARMADILHA, TELHADOS, VOLTA, ESCADA, RUA, ULTIMAS, FIM }

const PASSO_NO_CORREDOR := 1.35
## Enquanto uma voz fala, os passos ficam mais pesados.
const PASSO_OUVINDO := 0.75
const COMECOS: Array[Vector3] = [
	Vector3(1.4, 0.02, 0), Vector3(61.0, 0.02, 0), Vector3(84.6, 0.02, 0), Vector3(109.0, 0.02, 0), Vector3(118.6, 5.02, 0),
	Vector3(10.6, 0.02, 0), Vector3(201.6, 12.02, 0), Vector3(249.4, 0.02, 0), Vector3(13.2, 0.02, 0), Vector3(22.6, 0.02, 0)]
const X_DA_IRENE_NO_FIM := 25.7

var familias: Array[Cidadao] = []
var criancas: Array[Cidadao] = []

var _comitiva: Comitiva
var _portao: PortaoDeFerro
var _lampada_dela: Lampada
var _sentou := false

@onready var _sotao: Sotao = $Sotao
@onready var _becos: Becos = $Becos


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	return {
		"Subindo": [Vector3(12.8, 1.6, 1.4), Vector3(8.2, 1.2, -0.5), 48.0],
		"Portao": [Vector3(116.6, 1.9, 1.5), Vector3(124.4, 1.2, -0.7), 50.0],
		"Grade": [Vector3(121.2, 1.6, 1.0), Vector3(126.2, 1.35, -0.5), 42.0],
		"Familias": [Vector3(121.8, 1.8, 1.5), Vector3(113.6, 0.95, -1.2), 48.0],
		"Porta": [Vector3(12.0, 1.55, 1.35), Vector3(15.6, 1.25, -0.8), 46.0],
		"Contando": [Vector3(249.6, 1.5, 3.2), Vector3(254.0, 0.95, -0.4), 44.0],
		"Rosto": [Vector3(256.4, 1.55, 1.1), Vector3(253.6, 1.45, -0.3), 36.0],
		"Janela": [Vector3(253.8, 1.7, 3.6), Vector3(256.0, 13.6, -9.7), 40.0],
		"Fim": [Vector3(23.6, 1.2, 1.6), Vector3(25.9, 0.85, -1.4), 52.0],
		"FimPerto": [Vector3(24.7, 1.0, 1.4), Vector3(25.35, 0.68, -1.0), 46.0],
		"Palacio": [Vector3(26.0, 1.25, 0.5), Vector3(28.0, 1.55, -3.0), 52.0],
	}


# Preparação


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _montar_cena() -> void:
	Impacto.detalhado = true
	_portao = PortaoDeFerro.new()
	_portao.position = Vector3(Becos.X_DO_PORTAO, 0, -1.0)
	add_child(_portao)
	_comitiva = Comitiva.new()
	_comitiva.santo = santo
	add_child(_comitiva)
	_pessoa("Torquato", Vector3(64.5, 0, -0.5), -PI / 2)
	_pessoa("Tiburcio", Vector3(126.8, 0, -0.7), PI / 2)
	_pessoa("Castulo", Vector3(15.4, 0, -0.95), 0.0)
	_pessoa("Irene", Vector3(17.2, 0, -0.8), PI / 2)
	for i in 9:
		var gente := Elenco.desconhecido(41 + 3 * i, i % 3 == 2)
		gente.name = "Familia%d" % i
		gente.visible = false
		add_child(gente)
		familias.append(gente)
	criancas = [familias[2], familias[5], familias[8]]
	for i in 2:
		var soldado := Elenco.soldado(70 + i)
		add_child(soldado)
		soldado.position = Vector3(127.4 + 0.9 * i, 0, -1.3 + 0.9 * i)
		soldado.rotation.y = PI / 2
		pessoas["Guarda%d" % i] = soldado
	_ponto("portao", _marca(121.9), "portao", Callable(), false).segurar = 1.6
	pontos["portao"].alcance = 1.0
	var subida := _ponto("escada", _marca(Becos.X_DA_ESCADA_DE_MAO), "subir", Callable(), false)
	subida.acao = "cima"
	subida.alcance = 0.7
	_ponto("sentar", _marca(X_DA_IRENE_NO_FIM - 0.9), "sentar", func() -> void: _sentou = true, false)
	_lampada_dela = Lampada.new()
	add_child(_lampada_dela)
	_lampada_dela.position = Vector3(X_DA_IRENE_NO_FIM - 0.55, 0.0, -0.45)
	_lampada_dela.visible = false
	_arrumar_o_corredor()
	_arrumar_para_a_parte()


## Acesas só as lâmpadas de quem ainda não foi levado.
func _arrumar_o_corredor() -> void:
	var apagadas := 3 if parte >= Parte.VOLTA else 0
	if parte >= Parte.ULTIMAS:
		apagadas = 4
	if parte >= Parte.FIM:
		apagadas = 7
	for i in Sotao.DE_QUEM.size():
		var lampada := _sotao.lampadas[Sotao.DE_QUEM[i]]
		if i < apagadas:
			lampada.apagar(0.01)
		else:
			lampada.acender(0.01)


func _arrumar_para_a_parte() -> void:
	santo.reaparecer(COMECOS[parte])
	santo.boneco.vestir_manto(true)
	santo.boneco.cobrir_rosto(parte in [Parte.BECO, Parte.PATIO, Parte.ARMADILHA, Parte.TELHADOS, Parte.ESCADA, Parte.RUA])
	pessoas["Castulo"].visible = parte == Parte.VOLTA
	pessoas["Irene"].visible = parte >= Parte.VOLTA
	pessoas["Torquato"].visible = parte <= Parte.ARMADILHA
	if parte == Parte.PATIO:
		pessoas["Torquato"].position.x = 89.0
	elif parte == Parte.ARMADILHA:
		pessoas["Torquato"].position.x = 113.0
	elif parte == Parte.TELHADOS:
		_portao.cair()
		_juntar_as_familias(true)
	elif parte == Parte.ESCADA or parte == Parte.RUA:
		_juntar_as_criancas()
	elif parte == Parte.VOLTA:
		_acomodar_as_familias()


func _texto_da_fala(id: String) -> Dictionary:
	return FalasLampadas.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasLampadas.DICAS[id]


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("prefeito_noite", -27.0)
	if inicio > Parte.CORREDOR:
		_clarear(0.5)
	if inicio <= Parte.CORREDOR:
		await _primeiras_lampadas()
	if inicio <= Parte.BECO:
		await _beco()
	if inicio <= Parte.PATIO:
		await _patio()
	if inicio <= Parte.ARMADILHA:
		await _armadilha()
	if inicio <= Parte.TELHADOS:
		await _telhados()
	if inicio <= Parte.VOLTA:
		await _botas_na_escada()
	if inicio <= Parte.ESCADA:
		await _escada_de_servico()
	if inicio <= Parte.RUA:
		await _na_rua()
	if inicio <= Parte.ULTIMAS:
		await _ultimas_lampadas()
	await _fim_do_corredor()


# O corredor


func _andar_no_corredor(ate: float) -> void:
	_preparar_para_lutar(false)
	santo.travadas.append_array(["cima", "baixo"])
	_velocidade = PASSO_NO_CORREDOR
	_estilo.velocidade = _velocidade
	_de_lado(Vector3(0, 1.75, 7.4))
	_cercar(0.6, ate)


## Ao passar por ela, a lâmpada se apaga, e a voz de quem a acendeu diz uma coisa só. A imagem não mostra ninguém.
func _apagar(de_quem: Array[String], falas: Array[String]) -> void:
	while santo.global_position.x < _sotao.x_da_lampada(de_quem[0]) - 0.7:
		await get_tree().process_frame
	_estilo.velocidade = PASSO_OUVINDO
	_som("fase_sopro", -7.0)
	for nome in de_quem:
		_sotao.lampadas[nome].apagar(0.3)
		santo.boneco.olhar(_sotao.lampadas[nome])
	marcou.emit("apaga_" + de_quem[0])
	await _esperar(0.8)
	for id in falas:
		await _falar(null, id, 0.4)
	santo.boneco.olhar(null)
	_estilo.velocidade = PASSO_NO_CORREDOR


func _primeiras_lampadas() -> void:
	_comecar_parte(Parte.CORREDOR, "corredor")
	_andar_no_corredor(12.0)
	_clarear(2.2)
	await _esperar(1.2)
	await _voltar_ao_jogo()
	_mostrar_objetivo("andar", "direita")
	await _apagar(["Zoe"], ["de_novo"])
	await _apagar(["Tranquilino"], ["eu_entendi"])
	await _apagar(["Nicostrato"], ["a_porta"])
	while santo.global_position.x < 10.2:
		await get_tree().process_frame
	# Torquato sobe a escada correndo.
	_parar_o_jogo()
	var torquato := pessoas["Torquato"]
	_som("fase_botas", -16.0)
	_por(torquato, Vector3(0.6, 0, -0.5), -PI / 2)
	_mandar(torquato, [Vector3(santo.global_position.x - 1.3, 0, -0.25)], 3.6)
	santo.direcao = -1.0
	santo.boneco.olhar(torquato)
	await _ver("Subindo", 1.7)
	if torquato.andando():
		await torquato.chegou
	torquato.olhar(santo.boneco)
	torquato.posar_para({"inclinacao": -18.0}, 0.3)
	await _falar(torquato, "pegaram", 0.2)
	torquato.posar_para({"inclinacao": 0.0}, 0.3)
	_mandar(torquato, [Vector3(0.4, 0, -0.5)], 3.4)
	await _esperar(0.5)
	santo.ir_ate(1.0, 3.0)
	await _escurecer(1.0)
	for nome in ["Tiburcio", "Castulo", "Marcos", "Marceliano", "Sebastiao"]:
		_sotao.lampadas[nome].visible = true
	santo.boneco.cobrir_rosto(true)
	santo.reaparecer(COMECOS[Parte.BECO])
	santo.direcao = 1.0
	_por(torquato, Vector3(64.5, 0, -0.5), -PI / 2)
	_de_lado(Vector3(0, 2.1, 10.4))
	_camera.enquadrar(_lado)
	_lado.call("centralizar")
	_narrados.append("seguir")
	_objetivo = "seguir"
	await _narrar("seguir", true)
	_clarear(0.7)


# Primeira missão: a armadilha


## Torquato corre na frente e chama com a mão; quando a briga começa, já não está lá.
func _torquato_vai(ate: float) -> void:
	var torquato := pessoas["Torquato"]
	torquato.visible = true
	_mandar(torquato, [Vector3(ate, 0, -0.55)], 3.7, Vector3(ate - 4.0, 0, 0))
	await torquato.chegou
	while torquato.visible and absf(torquato.position.x - ate) < 0.1 and santo.global_position.x < ate - 3.0:
		await torquato.estender_braco(0.8, 0.3)
		await _esperar(0.35)
		await torquato.estender_braco(0.0, 0.3)
		await _esperar(1.2)


func _emboscada(gatilho: float, esquerda: float, direita: float, grupo: Array[Inimigo], volta: Vector3, nome: String) -> void:
	_tirar_de_cena(grupo, true)
	while santo.global_position.x < gatilho or not santo.is_on_floor():
		await get_tree().process_frame
	pessoas["Torquato"].visible = false
	_comitiva.parar()
	_tirar_de_cena(grupo, false)
	_cercar(esquerda, direita)
	_balao(grupo[0], Vector3(0, 2.4, 0), AO_VER, 1.5)
	await _vencer(grupo, volta, nome)
	_preparar_para_lutar(true)
	_curar(45)
	_cercar_nada()


func _beco() -> void:
	_comecar_parte(Parte.BECO, "beco")
	_preparar_para_lutar(true)
	_de_lado(Vector3(0, 2.1, 10.4))
	await _voltar_ao_jogo()
	_torquato_vai(76.0)
	_cercar(59.6, 200)
	await _emboscada(68.5, 60.0, 82.0, [_inimigo("guarda", Vector3(79.0, 0.02, 0), 21), _inimigo("guarda", Vector3(80.6, 0.02, 0), 22)], COMECOS[Parte.BECO], "beco")
	pessoas["Torquato"].position.x = 86.0
	_torquato_vai(90.0)
	while santo.global_position.x < COMECOS[Parte.PATIO].x:
		await get_tree().process_frame


func _patio() -> void:
	_comecar_parte(Parte.PATIO, "patio")
	_preparar_para_lutar(true)
	if _ocupado:
		await _voltar_ao_jogo()
		_torquato_vai(94.0)
	_cercar(83.0, 200)
	await _emboscada(93.0, 85.0, 107.0, [
		_inimigo("guarda", Vector3(103.6, 0.02, 0), 23), _inimigo("lanceiro", Vector3(105.6, 0.02, 0), 24),
		_inimigo("guarda", Vector3(84.8, 0.02, 0), 25, true)], COMECOS[Parte.PATIO] + Vector3(4, 0, 0), "patio")
	pessoas["Torquato"].position.x = 109.6
	_torquato_vai(116.0)
	while santo.global_position.x < COMECOS[Parte.ARMADILHA].x:
		await get_tree().process_frame


func _armadilha() -> void:
	_comecar_parte(Parte.ARMADILHA, "ultimo_patio")
	var torquato := pessoas["Torquato"]
	var tiburcio := pessoas["Tiburcio"]
	tiburcio.amarrado = 1.0
	_preparar_para_lutar(false)
	santo.boneco.mostrar_escudo(true)
	_velocidade = 3.4
	_estilo.velocidade = _velocidade
	if _ocupado:
		await _voltar_ao_jogo()
	_cercar(108.0, 121.8)
	_mandar(torquato, [Vector3(128.6, 0, -0.1)], 3.6, Vector3(120, 0, 0))
	while santo.global_position.x < 119.6:
		await get_tree().process_frame
	_parar_o_jogo()
	santo.ir_ate(121.4, 3.0)
	_camera.mover(tomada("Portao"), 0.9)
	await _esperar(0.25)
	_portao.cair()
	await _esperar(0.42)
	_som("fase_portao", -3.0)
	Impacto.tremer(0.5)
	marcou.emit("portao")
	await _esperar(0.9)
	santo.boneco.olhar(tiburcio)
	tiburcio.olhar(santo.boneco)
	await _ver("Grade", 1.4)
	await _falar(tiburcio, "foi_ele", 0.5)
	santo.boneco.olhar(torquato)
	tiburcio.olhar(torquato)
	torquato.olhar(tiburcio)
	await _falar(torquato, "tambem_sou", 0.7)
	torquato.olhar(Vector3(130, 1.0, 0))
	santo.boneco.olhar(null)
	pontos["portao"].ativa = true
	await _voltar_ao_jogo()
	await _forcar_o_portao()
	# Atrás dele, três famílias caíram na mesma armadilha.
	_parar_o_jogo()
	_sair_da_porta()
	santo.boneco.olhar(Vector3(113, 1.2, -1))
	santo.direcao = -1.0
	await _ver("Familias", 1.5)
	await _esperar(1.5)
	santo.direcao = 1.0
	santo.boneco.olhar(tiburcio)
	tiburcio.olhar(santo.boneco)
	await _ver("Grade", 1.6)
	await _falar(tiburcio, "tira_eles", 0.8)
	_mandar(pessoas["Guarda0"], [Vector3(134, 0, -1.2)], 1.2)
	_mandar(tiburcio, [Vector3(135, 0, -0.7)], 1.15)
	_mandar(pessoas["Guarda1"], [Vector3(133, 0, -0.2)], 1.05)
	await _esperar(1.8)
	_juntar_as_familias(false)
	pontos["escada"].ativa = true
	_cercar(108.0, 200)
	await _voltar_ao_jogo()
	_mostrar_objetivo("familias", "cima")
	while santo.global_position.y < 4.9 or santo.estado == Santo.Estado.ESCADA:
		await get_tree().process_frame


## Ele faz força, a grade treme e não sobe.
func _forcar_o_portao() -> void:
	var ponto := pontos["portao"]
	var fez := [false]
	ponto.usada.connect(func() -> void: fez[0] = true, CONNECT_ONE_SHOT)
	while not fez[0]:
		_portao.forcar(ponto.progresso)
		santo.boneco.inclinacao = -26.0 * minf(ponto.progresso * 3.0, 1.0)
		santo.boneco.segurando = minf(ponto.progresso * 3.0, 1.0)
		await get_tree().process_frame
	ponto.ativa = false
	_portao.forcar(0.0)
	santo.boneco.posar_para({"inclinacao": 0.0, "segurando": 0.0}, 0.4)
	Impacto.som("bloqueio", -10.0)
	marcou.emit("nao_ergue")


func _sair_da_porta() -> void:
	for i in familias.size():
		var quem := familias[i]
		quem.visible = true
		_por(quem, Vector3(112.2 + 0.7 * (i % 3), 0, -4.4), PI)
		_mandar(quem, [Vector3(111.6 + 1.7 * (i / 3) + 0.62 * (i % 3), 0, -1.3 + 0.35 * (i % 2))], 1.7, Vector3(121, 0, 0))


func _juntar_as_familias(arrumar: bool) -> void:
	for i in familias.size():
		familias[i].visible = true
		familias[i].ir([] as Array[Vector3])
		_comitiva.juntar(familias[i], [-0.4, -0.95, -0.6][i % 3])
	_comitiva.velocidade = 3.4
	if arrumar:
		_comitiva.arrumar()
	_comitiva.seguindo = true


func _telhados() -> void:
	_comecar_parte(Parte.TELHADOS, "telhados")
	_preparar_para_lutar(true)
	if _ocupado:
		await _voltar_ao_jogo()
		_mostrar_objetivo("familias", "direita")
	var volta := Vector3(120.6, 5.02, 0)
	_cercar(117.8, 200)
	await _emboscada(126.0, 119.0, 138.6, [_inimigo("guarda", Vector3(135.4, 5.02, 0), 26), _inimigo("arqueiro", Vector3(138.0, 5.02, 0), 27),
		_inimigo("guarda", Vector3(136.8, 5.02, 0), 28)], volta, "telhado_1")
	_comitiva.seguindo = true
	await _emboscada(147.4, 143.2, 158.6, [_inimigo("blindado", Vector3(155.4, 7.02, 0), 29), _inimigo("arqueiro", Vector3(158.2, 7.02, 0), 30),
		_inimigo("guarda", Vector3(156.6, 7.02, 0), 31)], Vector3(144.4, 7.02, 0), "telhado_2")
	_comitiva.seguindo = true
	await _emboscada(168.2, 163.2, 179.4, [_inimigo("guarda", Vector3(176.4, 9.02, 0), 32), _inimigo("guarda", Vector3(177.8, 9.02, 0), 33),
		_inimigo("arqueiro", Vector3(179.0, 9.02, 0), 34), _inimigo("lanceiro", Vector3(163.6, 9.02, 0), 35, true)], Vector3(166.4, 9.02, 0), "telhado_3")
	_comitiva.seguindo = true
	_cercar(160.0, 178.4)
	while santo.global_position.x < Becos.X_DA_CLARABOIA - 0.8:
		await get_tree().process_frame
	_parar_o_jogo()
	_barras.visible = false
	await santo.ir_ate(178.2, 1.6)
	santo.direcao = -1.0
	while not _comitiva.juntos():
		await get_tree().process_frame
	_mandar_para_dentro()
	marcou.emit("familias_a_salvo")
	await _esperar(3.4)
	await _escurecer(1.2)


func _mandar_para_dentro() -> void:
	_comitiva.gente.clear()
	for i in familias.size():
		var quem := familias[i]
		_mandar(quem, [Vector3(Becos.X_DA_CLARABOIA - 0.6, 9, -0.35), Vector3(Becos.X_DA_CLARABOIA, 9, -1.1)], 2.6)
		quem.chegou.connect(func() -> void: quem.visible = false, CONNECT_ONE_SHOT)


# Segunda missão: a escada de serviço


func _acomodar_as_familias() -> void:
	_comitiva.gente.clear()
	for i in familias.size():
		var quem := familias[i]
		quem.visible = true
		_por(quem, Vector3(17.9 + 0.85 * i, 0, -1.25 + 0.3 * (i % 2)), 0.0)
		quem.no_chao = 1.0 if i % 3 != 0 else 0.0
		quem.recostado = 1.0


func _botas_na_escada() -> void:
	_comecar_parte(Parte.VOLTA, "volta")
	_parar_o_jogo()
	_acomodar_as_familias()
	var castulo := pessoas["Castulo"]
	var irene := pessoas["Irene"]
	castulo.visible = true
	irene.visible = true
	santo.boneco.cobrir_rosto(false)
	santo.reaparecer(COMECOS[Parte.VOLTA])
	santo.direcao = 1.0
	_andar_no_corredor(14.4)
	_camera.enquadrar(_lado)
	_lado.call("centralizar")
	await _clarear_e_andar()
	await _apagar(["Tiburcio"], ["nao_corri"])
	while santo.global_position.x < 13.4:
		await get_tree().process_frame
	_parar_o_jogo()
	_ambiente("fase_botas", -14.0, 1.2)
	marcou.emit("botas")
	for quem in familias:
		quem.olhar(Vector3(0, 1.2, 0))
	castulo.olhar(Vector3(0, 1.4, -0.5))
	irene.olhar(castulo)
	await _esperar(1.0)
	santo.ir_ate(14.2, 1.4)
	_mandar(castulo, [Vector3(15.5, 0, -0.55)], 1.0, Vector3(14, 0, -0.2))
	await _ver("Porta", 1.8)
	castulo.olhar(santo.boneco)
	santo.boneco.olhar(castulo)
	await _falar(castulo, "leva_todo_mundo", 0.4)
	await _falar(santo.boneco, "vem_junto", 0.5)
	await _falar(castulo, "se_eu_abrir", 0.5)
	castulo.olhar(irene)
	await _esperar(1.3)
	for quem in familias:
		quem.posar_para({"no_chao": 0.0}, 0.7)
	_mandar(castulo, [Vector3(13.8, 0, -1.0), Vector3(8.0, 0, -0.8)], 1.0)
	await _esperar(1.6)
	await _escurecer(1.2)
	castulo.visible = false
	_parar_ambiente("fase_botas")
	santo.boneco.cobrir_rosto(true)
	santo.reaparecer(COMECOS[Parte.ESCADA])
	santo.direcao = 1.0
	_juntar_as_criancas()
	_de_lado(Vector3(0, 2.1, 10.4))
	_camera.enquadrar(_lado)
	_lado.call("centralizar")
	_objetivo = "descer"
	await _narrar("descer", true)
	_clarear(0.7)


func _clarear_e_andar() -> void:
	_clarear(1.6)
	await _esperar(1.0)
	await _voltar_ao_jogo()


func _juntar_as_criancas() -> void:
	_comitiva.gente.clear()
	for quem in familias:
		quem.visible = quem in criancas
		quem.no_chao = 0.0
		quem.olhar(null)
	var irene := pessoas["Irene"]
	irene.visible = true
	_comitiva = Comitiva.new()
	_comitiva.santo = santo
	add_child(_comitiva)
	_comitiva.juntar(irene, -0.85)
	for i in 3:
		_comitiva.juntar(criancas[i], [-0.4, -1.1, -0.7][i])
	_comitiva.velocidade = 3.2
	_comitiva.arrumar()
	_comitiva.seguindo = true


## Altura do degrau neste ponto da escada de serviço.
func _na_escada(x: float) -> Vector3:
	var antes := Vector2(Becos.PATAMARES[0].x, Becos.PATAMARES[0].z)
	for patamar in Becos.PATAMARES:
		if x < patamar.x:
			return Vector3(x, lerpf(antes.y, patamar.z, (x - antes.x) / (patamar.x - antes.x)) + 0.05, 0)
		if x <= patamar.y:
			return Vector3(x, patamar.z + 0.02, 0)
		antes = Vector2(patamar.y, patamar.z)
	return Vector3(x, maxf(lerpf(antes.y, 0.0, (x - antes.x) / (Becos.X_DA_RUA - antes.x)), 0.0) + 0.05, 0)


func _escada_de_servico() -> void:
	_comecar_parte(Parte.ESCADA, "escada")
	_preparar_para_lutar(true)
	_de_lado(Vector3(0, 2.1, 10.4))
	await _voltar_ao_jogo()
	_cercar(200.4, 300)
	await _emboscada(203.6, 200.6, 209.4, [_inimigo("guarda", _na_escada(211.0), 36), _inimigo("guarda", _na_escada(212.6), 37)],
		COMECOS[Parte.ESCADA], "patamar_1")
	_comitiva.seguindo = true
	await _emboscada(219.2, 213.6, 226.4, [_inimigo("guarda", _na_escada(227.8), 38), _inimigo("guarda", _na_escada(212.4), 39, true),
		_inimigo("lanceiro", _na_escada(210.8), 40, true)], _na_escada(218.6), "patamar_2")
	_comitiva.seguindo = true
	await _emboscada(236.4, 230.6, 243.4, [_inimigo("blindado", _na_escada(244.8), 41), _inimigo("guarda", _na_escada(229.6), 42, true),
		_inimigo("guarda", _na_escada(228.0), 43, true)], _na_escada(235.6), "patamar_3")
	_comitiva.seguindo = true
	_preparar_para_lutar(false)
	while santo.global_position.x < COMECOS[Parte.RUA].x:
		await get_tree().process_frame


func _na_rua() -> void:
	_comecar_parte(Parte.RUA, "rua")
	_parar_o_jogo()
	_cercar_nada()
	_barras.visible = false
	var irene := pessoas["Irene"]
	santo.ir_ate(255.0, 1.8)
	await _esperar(1.0)
	while not _comitiva.juntos():
		await get_tree().process_frame
	_comitiva.gente.clear()
	for i in 3:
		_mandar(criancas[i], [Vector3(252.0 + 0.62 * i, 0, 0.1 - 0.25 * (i % 2))], 1.9, Vector3(254.4, 0, -0.6))
	_mandar(irene, [Vector3(254.3, 0, -0.75)], 2.1, Vector3(252.6, 0, 0))
	await _ver("Contando", 2.2)
	await _esperar(0.8)
	santo.boneco.cobrir_rosto(false)
	santo.direcao = -1.0
	for i in 3:
		irene.olhar(criancas[i])
		irene.tocar(func() -> Vector3: return criancas[i].posicao_do_rosto() + Vector3(0, 0.12, 0), 0.3)
		_balao(irene, Vector3(0, irene.altura + 0.35, 0), FalasLampadas.BALOES[["um", "duas", "tres"][i]], 0.9)
		await _esperar(1.05)
	marcou.emit("contou")
	irene.soltar(0.4)
	irene.olhar(santo.boneco)
	santo.boneco.olhar(irene)
	await _ver("Rosto", 1.4)
	await _falar(irene, "e_ele", 0.5)
	santo.boneco.olhar(Becos.JANELA)
	irene.olhar(Becos.JANELA)
	await _ver("Janela", 2.4)
	await _esperar(1.4)
	_som("fase_sopro", -14.0)
	await _becos.apagar_a_janela(0.6)
	marcou.emit("janela")
	await _esperar(2.4)
	await _escurecer(1.8)
	irene.olhar(null)


# O fim do corredor


func _ultimas_lampadas() -> void:
	_comecar_parte(Parte.ULTIMAS, "ultimas")
	_parar_o_jogo()
	for quem in familias:
		quem.visible = false
	_irene_no_fim()
	santo.boneco.cobrir_rosto(false)
	santo.reaparecer(COMECOS[Parte.ULTIMAS])
	santo.direcao = 1.0
	_andar_no_corredor(X_DA_IRENE_NO_FIM - 0.7)
	_camera.enquadrar(_lado)
	_lado.call("centralizar")
	await _clarear_e_andar()
	await _apagar(["Castulo"], ["nao_tem_ninguem"])
	await _apagar(["Marcos", "Marceliano"], ["ainda_esta_ai", "estou"])


func _irene_no_fim() -> void:
	var irene := pessoas["Irene"]
	irene.visible = true
	_por(irene, Vector3(X_DA_IRENE_NO_FIM, 0, -1.0), 0.25)
	irene.no_chao = 1.0
	irene.recostado = 0.35
	irene.mudar_humor(0.6, 0.1)
	_lampada_dela.visible = true
	irene.olhar(_lampada_dela)


func _fim_do_corredor() -> void:
	_comecar_parte(Parte.FIM, "fim")
	if _ocupado:
		_irene_no_fim()
		_andar_no_corredor(X_DA_IRENE_NO_FIM - 0.7)
		await _voltar_ao_jogo()
	pontos["sentar"].ativa = true
	while not _sentou:
		await get_tree().process_frame
	pontos["sentar"].ativa = false
	_parar_o_jogo()
	var irene := pessoas["Irene"]
	_ver("Fim", 2.6)
	await santo.ir_ate(X_DA_IRENE_NO_FIM - 1.0, 1.0)
	await _virar_o_corpo(1.0, 0.7, 0.85)
	santo.boneco.recostado = 0.35
	await santo.boneco.posar_para({"no_chao": 1.0}, 1.2)
	marcou.emit("senta")
	await _esperar(1.0)
	await _ver("FimPerto", 2.0)
	await _falar(irene, "assobiando", 1.6)
	santo.boneco.olhar(irene)
	await _esperar(1.2)
	_som("quartel_trombeta", -16.0)
	_ambiente("fase_tochas", -24.0, 3.0)
	await _esperar(0.9)
	irene.olhar(Vector3(27.4, 1.7, -4))
	santo.boneco.olhar(Vector3(27.4, 1.7, -4))
	_sotao.acender_o_palacio(7.5)
	marcou.emit("palacio")
	await _ver("Palacio", 2.6)
	await _esperar(2.0)
	_som("quartel_trombeta", -11.0)
	await _falar(irene, "o_que_e_isso", 0.8)
	await _falar(santo.boneco, "o_dono", 2.4)
	await _escurecer(2.0)
