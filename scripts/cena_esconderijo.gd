class_name CenaEsconderijo
extends CenaDeLuta
## Cena S3 da fase de São Sebastião: "O esconderijo". À noite, o jogador leva os cristãos da casa vazia de Cromácio
## até o sótão do palácio. Ruas, telhados e pátio pedem silêncio; as três escadas pedem luta, e na última está
## Valente. O esconderijo na casa de Cástulo vem da Paixão (69); o caminho até lá é criação.

enum Parte { REUNIAO, RUAS, TELHADOS, PATIO, PRIMEIRA_ESCADA, SEGUNDA_ESCADA, VALENTE, SOTAO }

const X_DO_SOTAO := 220.0
const LINHAS: Array[float] = [-0.35, -0.75, -0.45, -0.8, -0.4, -0.7, -0.5]
const DO_GRUPO: Array[String] = ["Tiburcio", "Tranquilino", "Marcos", "Zoe", "Nicostrato", "Marceliano", "Torquato"]
const REFORCOS: Array[String] = ["guarda", "arqueiro", "guarda", "blindado", "guarda"]
## Vieram correndo: chegam com menos vida, senão seis juntos são quase impossíveis de segurar.
const VIDA_DOS_REFORCOS := 0.6
## Onde cada parte começa.
const COMECOS: Array[Vector3] = [
	Vector3(4.6, 0.02, 0), Vector3(9.6, 0.02, 0), Vector3(57.6, 5.02, 0), Vector3(91.6, 0.02, 0),
	Vector3(123.2, 0.02, 0), Vector3(141.5, 3.02, 0), Vector3(159.0, 6.02, 0), Vector3(X_DO_SOTAO + 16.0, 0.02, 0)]

## Quantas vezes um guarda conseguiu gritar. Sem nenhuma, a primeira escada tem um guarda a menos.
var alarmes := 0
var valente: Inimigo

var _comitiva: Comitiva
var _ronda: Ronda
var _bengala: Bengala
var _quem_gritou: Inimigo
var _dos_trechos: Array[Array] = [[], [], []]
var _da_primeira: Array[Inimigo] = []
var _da_segunda: Array[Inimigo] = []
var _tocha: Lampada
var _pombos: Array[Pombo] = []

@onready var _caminho: CaminhoDoPalacio = $Caminho
@onready var _sotao: Sotao = $Sotao


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	var s := X_DO_SOTAO
	return {
		"Pedestais": [Vector3(-4.6, 2.1, 1.5), Vector3(3.0, 1.2, -1.6), 52.0],
		"Grupo": [Vector3(1.2, 1.7, 1.5), Vector3(5.6, 1.15, -0.8), 50.0],
		"Tiburcio": [Vector3(4.9, 1.6, 0.35), Vector3(6.3, 1.5, -0.7), 36.0],
		"Resposta": [Vector3(6.3, 1.6, -0.5), Vector3(4.6, 1.52, 0.0), 34.0],
		"Sinal": [Vector3(9.0, 1.65, 1.5), Vector3(5.0, 1.25, -0.6), 50.0],
		"Torquato": [Vector3(7.1, 1.6, 0.7), Vector3(8.7, 1.5, -0.6), 34.0],
		"Castulo": [Vector3(160.9, 7.6, 1.2), Vector3(159.1, 7.35, -0.9), 42.0],
		"Topo": [Vector3(166.8, 10.7, 1.5), Vector3(174.0, 10.2, -0.3), 46.0],
		"RostoDele": [Vector3(172.0, 10.6, 0.6), Vector3(174.0, 10.55, 0.0), 34.0],
		"Caido": [Vector3(171.6, 10.3, 1.5), Vector3(173.9, 9.6, -0.1), 44.0],
		"DeBaixo": [Vector3(174.6, 9.55, 0.5), Vector3(171.9, 10.7, 0.0), 44.0],
		"SotaoInteiro": [Vector3(s + 1.0, 1.6, 1.35), Vector3(s + 12.0, 1.1, -1.3), 56.0],
		"SotaoMeio": [Vector3(s + 12.6, 1.6, 1.4), Vector3(s + 17.2, 1.1, -0.9), 52.0],
		"SotaoCastulo": [Vector3(s + 15.0, 1.45, 0.75), Vector3(s + 16.9, 1.3, -0.9), 40.0],
		"SotaoSebastiao": [Vector3(s + 17.4, 1.5, 0.4), Vector3(s + 15.5, 1.4, -0.5), 38.0],
		"SotaoIrene": [Vector3(s + 16.2, 1.5, 1.0), Vector3(s + 18.4, 1.25, -0.7), 46.0],
		"SotaoZoe": [Vector3(s + 13.0, 1.5, 0.35), Vector3(s + 14.5, 1.42, -0.35), 34.0],
		"SotaoTorquato": [Vector3(s + 23.2, 1.5, 1.0), Vector3(s + 26.3, 1.15, -1.0), 42.0],
	}


# Preparação


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _montar_cena() -> void:
	Impacto.detalhado = true
	_tocha = Lampada.new()
	_tocha.forca = 2.6
	_tocha.alcance = 8.0
	_tocha.acesa = true
	_tocha.scale = Vector3.ONE * 2.2
	_tocha.position = Vector3(175.4, 9.0, -0.75)
	add_child(_tocha)
	for nome in DO_GRUPO:
		_pessoa(nome, Vector3(6, 0, -0.8))
	_pessoa("Castulo", Vector3(159.4, 6, -1.75), PI)
	_pessoa("Irene", Vector3(X_DO_SOTAO + 20.0, 0, -0.9), PI / 2)
	_bengala = Bengala.new()
	_bengala.dono = pessoas["Tiburcio"]
	add_child(_bengala)
	_bengala.entregar(pessoas["Tiburcio"])
	_comitiva = Comitiva.new()
	_comitiva.santo = santo
	add_child(_comitiva)
	for i in DO_GRUPO.size():
		_comitiva.juntar(pessoas[DO_GRUPO[i]], LINHAS[i])
	_criar_a_ronda()
	_comitiva.pode_pisar = func(ponto: Vector3) -> bool: return not _ronda.iluminado(ponto)
	_da_primeira = [_inimigo("guarda", Vector3(137.0, 3.02, 0), 90), _inimigo("arqueiro", Vector3(141.6, 3.02, 0), 91),
		_inimigo("guarda", Vector3(138.6, 3.02, 0), 92), _inimigo("guarda", Vector3(140.2, 3.02, 0), 93)]
	_da_segunda = [_inimigo("blindado", Vector3(155.0, 6.02, 0), 94), _inimigo("blindado", Vector3(158.4, 6.02, 0), 95)]
	valente = _inimigo("valente", Vector3(174.0, 9.02, 0), 96)
	_criar_pontos()
	_criar_pombos()
	_arrumar_para_a_parte()


func _criar_a_ronda() -> void:
	_ronda = Ronda.new()
	_ronda.santo = santo
	_ronda.abafado = Vector2(CaminhoDoPalacio.X_DA_FONTE - 5.5, CaminhoDoPalacio.X_DA_FONTE + 5.5)
	add_child(_ronda)
	_ronda.desconfiou.connect(func(guarda: Inimigo) -> void:
		marcou.emit("desconfiou")
		_balao(guarda, Vector3(0, 2.6, 0), FalasEsconderijo.BALOES["duvida"], 1.2))
	_ronda.gritou.connect(func(guarda: Inimigo) -> void: _quem_gritou = guarda)
	_dos_trechos[0] = [
		_ronda.por(_inimigo("guarda", Vector3(27.0, 0.02, 0), 80, true), 20.5, 29.5, 1.8),
		_ronda.por(_inimigo("guarda", Vector3(42.0, 0.02, 0), 81), 35.5, 45.0, 2.2)]
	_dos_trechos[1] = [
		_ronda.por(_inimigo("arqueiro", Vector3(66.5, 5.02, 0), 82, true), 66.5, 66.5, 3.0, true),
		_ronda.por(_inimigo("arqueiro", Vector3(80.0, 5.02, 0), 83, true), 80.0, 80.0, 3.4)]
	_dos_trechos[2] = [
		_ronda.por(_inimigo("guarda", Vector3(97.0, 0.02, 0), 84, true), 95.5, 101.5, 1.8),
		_ronda.por(_inimigo("guarda", Vector3(108.0, 0.02, 0), 85), 104.0, 112.5, 1.6),
		_ronda.por(_inimigo("guarda", Vector3(118.2, 0.02, 0), 86), 118.2, 118.2, 4.4)]


func _criar_pontos() -> void:
	for x in CaminhoDoPalacio.PORTAS_DA_RUA:
		_abrigo("porta_%d" % int(x), Vector3(x, 0, 0), "esconder")
	for x in CaminhoDoPalacio.ANTEPAROS:
		_abrigo("anteparo_%d" % int(x), Vector3(x, 5, 0), "esconder_arco")
	for x in CaminhoDoPalacio.PILARES:
		_abrigo("pilar_%d" % int(x), Vector3(x, 0, 0), "esconder_arco")
	for onde: Vector2 in [Vector2(33.6, 0), Vector2(53.0, 0), Vector2(72.4, 5), Vector2(87.4, 5), Vector2(107.6, 0), Vector2(121.0, 0)]:
		var marca := _marca(onde.x)
		marca.position.y = onde.y
		var ponto := _ponto("chamar_%d" % int(onde.x), marca, "chamar", Callable(), false)
		ponto.alcance = 1.6
		ponto.vantagem = 3.0
	for onde: Vector2 in [Vector2(CaminhoDoPalacio.X_DA_ESCADA_DE_MAO, 0), Vector2(CaminhoDoPalacio.X_DO_PATIO + 0.6, 5)]:
		var marca := _marca(onde.x)
		marca.position.y = onde.y
		var ponto := _ponto("escada_%d" % int(onde.x), marca, "subir" if onde.y == 0.0 else "descer", Callable())
		ponto.acao = "cima" if onde.y == 0.0 else "baixo"
		ponto.alcance = 0.7
	var com_ele := _ponto("castulo", _marca(158.6), "falar", _falar_com_castulo, false)
	com_ele.get_parent_node_3d().position.y = 6.0
	com_ele.alcance = 1.4


func _criar_pombos() -> void:
	# O primeiro fica em cima da porta do sótão até Valente precisar dele. Os outros ciscam no patamar.
	for onde: Vector3 in [Vector3(178.0, 11.55, -2.0), Vector3(178.7, 11.55, -2.0), Vector3(169.6, 9.0, -1.4), Vector3(170.1, 9.0, -1.0), Vector3(173.2, 9.0, -1.5), Vector3(175.6, 9.0, -1.2), Vector3(176.0, 9.0, -1.55)]:
		var pombo := Pombo.new()
		pombo.position = onde
		pombo.rotation.y = 1.3 * _pombos.size()
		pombo.manso = onde.y > 11.0
		add_child(pombo)
		_pombos.append(pombo)


## Põe cada um no lugar em que estaria se o jogador tivesse chegado aqui jogando.
func _arrumar_para_a_parte() -> void:
	santo.reaparecer(COMECOS[parte])
	if parte > Parte.REUNIAO:
		santo.boneco.cobrir_rosto(parte < Parte.SOTAO)
		_comitiva.arrumar()
	_comitiva.seguindo = parte > Parte.REUNIAO and parte < Parte.SOTAO
	_esconder(_da_primeira, parte > Parte.PRIMEIRA_ESCADA)
	_esconder(_da_segunda, parte > Parte.SEGUNDA_ESCADA)
	_esconder([valente] as Array[Inimigo], parte > Parte.VALENTE)
	if parte > Parte.SEGUNDA_ESCADA:
		_guardar_o_grupo()
	if parte == Parte.REUNIAO:
		var lugares: Array[Vector3] = [Vector3(6.3, 0, -0.7), Vector3(3.2, 0, -1.0), Vector3(2.2, 0, -0.5), Vector3(7.5, 0, -1.2), Vector3(5.4, 0, -1.6), Vector3(1.4, 0, -1.1), Vector3(8.7, 0, -0.6)]
		for i in DO_GRUPO.size():
			_por(pessoas[DO_GRUPO[i]], lugares[i], 0.0)
			pessoas[DO_GRUPO[i]].look_at(Vector3(4.6, 0, 0.2))
		_cortar_para("Pedestais")


func _texto_da_fala(id: String) -> Dictionary:
	return FalasEsconderijo.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasEsconderijo.DICAS[id]


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("prefeito_noite", -26.0)
	if inicio > Parte.REUNIAO:
		_clarear(0.5)
	if inicio <= Parte.REUNIAO:
		await _reuniao()
	if inicio <= Parte.RUAS:
		await _ruas()
	if inicio <= Parte.TELHADOS:
		await _telhados()
	if inicio <= Parte.PATIO:
		await _patio()
	if inicio <= Parte.PRIMEIRA_ESCADA:
		await _primeira_escada()
	if inicio <= Parte.SEGUNDA_ESCADA:
		await _segunda_escada()
	if inicio <= Parte.VALENTE:
		await _com_valente()
	await _no_sotao()


# A casa vazia


func _reuniao() -> void:
	_comecar_parte(Parte.REUNIAO, "reuniao")
	var tiburcio := pessoas["Tiburcio"]
	var torquato := pessoas["Torquato"]
	santo.boneco.olhar(tiburcio)
	_todos_olham(pessoas.values().slice(0, 7), santo.boneco)
	_clarear(1.8)
	await _esperar(1.4)
	await _ver("Grupo", 3.4)
	await _ver("Tiburcio", 1.6)
	await _falar(tiburcio, "largou_o_cargo", 0.4)
	await _ver("Resposta", 1.2)
	await _falar(santo.boneco, "casa_do_imperador", 0.6)
	_todos_olham(pessoas.values().slice(0, 7), null)
	await _ver("Sinal", 1.8)
	# Torquato olha para os outros primeiro e só depois copia.
	torquato.olhar(pessoas["Zoe"])
	var os_outros: Array = [santo.boneco]
	for nome in DO_GRUPO.slice(0, 6):
		os_outros.append(pessoas[nome])
	_fazer_o_sinal(os_outros)
	await _esperar(1.0)
	await _ver("Torquato", 1.7)
	torquato.olhar(pessoas["Tiburcio"])
	await _esperar(0.5)
	marcou.emit("torquato_copia")
	torquato.olhar(null)
	await torquato.fazer_sinal(0.9)
	await _esperar(0.4)
	santo.boneco.cobrir_rosto(true)
	santo.ir_ate(COMECOS[Parte.RUAS].x, 1.6)
	await _camera.mover(_lado, 2.6)
	while santo.global_position.x < COMECOS[Parte.RUAS].x - 0.1:
		await get_tree().process_frame
	_comitiva.arrumar()


# Em silêncio


func _andar_em_silencio() -> void:
	_preparar_para_lutar(false)
	santo.boneco.mostrar_escudo(true)
	santo.travadas = ["atacar", "defender", "esquivar", "pular"]
	_barras.visible = false
	_velocidade = 3.0
	_estilo.velocidade = _velocidade


func _ruas() -> void:
	_comecar_parte(Parte.RUAS, "ruas")
	await _voltar_ao_jogo()
	_dizer_objetivos(["ao_palacio", "espere_a_lanterna", "por_tras"])
	await _trecho(0, Parte.RUAS, [33.6, 53.0])
	_cercar(50.0, 58.4)
	while santo.global_position.y < 4.9 or santo.estado == Santo.Estado.ESCADA or santo.global_position.x < COMECOS[Parte.TELHADOS].x - 0.6:
		await get_tree().process_frame


func _telhados() -> void:
	_comecar_parte(Parte.TELHADOS, "telhados")
	if _ocupado:
		await _voltar_ao_jogo()
	_mostrar_objetivo("arqueiros", "golpe_escudo", 8.0)
	await _trecho(1, Parte.TELHADOS, [72.4, 87.4])
	_cercar(85.0, 92.4)
	while santo.global_position.y > 0.1 or santo.estado == Santo.Estado.ESCADA:
		await get_tree().process_frame


func _patio() -> void:
	_comecar_parte(Parte.PATIO, "patio")
	if _ocupado:
		await _voltar_ao_jogo()
	_mostrar_objetivo("fonte", "", 8.0)
	await _trecho(2, Parte.PATIO, [107.6, 121.0])


func _dizer_objetivos(quais: Array[String]) -> void:
	for qual in quais:
		if parte != Parte.RUAS or not na_luta.is_empty():
			return
		await _mostrar_objetivo(qual, "baixo" if qual == "espere_a_lanterna" else "golpe_escudo" if qual == "por_tras" else "", 6.5, qual == "ao_palacio")


## Um pedaço furtivo. O grupo só anda quando o jogador chama, em cada um dos pontos de "chamadas".
func _trecho(qual: int, de_onde: Parte, chamadas: Array[float]) -> void:
	var volta := COMECOS[de_onde]
	var vigias := _dos_trechos[qual]
	_andar_em_silencio()
	_comitiva.abaixados = true
	_comitiva.parar()
	_ronda.ativa = true
	var feitas := 0
	var ouviu := [-1]
	for i in chamadas.size():
		pontos["chamar_%d" % int(chamadas[i])].usada.connect(func() -> void: ouviu[0] = i)
	while feitas < chamadas.size():
		_cercar(volta.x - 1.5, chamadas[-1] + 1.0)
		# Quem já está mais adiante pode chamar de lá: o grupo passa pelos pontos anteriores.
		for i in chamadas.size():
			pontos["chamar_%d" % int(chamadas[i])].ativa = i >= feitas
		ouviu[0] = -1
		while ouviu[0] < 0 and _quem_gritou == null:
			await get_tree().process_frame
		for x in chamadas:
			pontos["chamar_%d" % int(x)].ativa = false
		if _quem_gritou == null:
			marcou.emit("chamou")
			santo.boneco.estender_braco(0.8, 0.25)
			_comitiva.chamar()
			while not _comitiva.juntos() and _quem_gritou == null:
				await get_tree().process_frame
			santo.boneco.estender_braco(0.0, 0.3)
			_comitiva.parar()
			if _quem_gritou == null:
				feitas = ouviu[0] + 1
				continue
		if await _segurar_os_reforcos(vigias, volta):
			_andar_em_silencio()
		else:
			feitas = 0
	_ronda.ativa = false
	_cercar_nada()
	_comitiva.seguindo = true
	marcou.emit("trecho_%d" % qual)


## Alarme: chegam três guardas, um arqueiro e um de armadura, todos juntos. Falso se o santo cair.
func _segurar_os_reforcos(vigias: Array, volta: Vector3) -> bool:
	var quem := _quem_gritou
	_quem_gritou = null
	alarmes += 1
	marcou.emit("alarme")
	_comitiva.parar()
	_balao(quem, Vector3(0, 2.6, 0), FalasEsconderijo.BALOES["alarme"], 1.8)
	_som("quartel_trombeta", -12.0)
	var y := volta.y
	var esquerda := maxf(volta.x - 1.0, santo.global_position.x - 13.0)
	var direita := minf([56.0 - 1.4, 89.0, 121.0][_dos_trechos.find(vigias)], santo.global_position.x + 13.0)
	var grupo: Array[Inimigo] = [quem]
	for i in REFORCOS.size():
		var x := direita - 0.9 * i if i % 2 == 0 else esquerda + 0.9 * i
		grupo.append(_inimigo(REFORCOS[i], Vector3(x, y, 0), 100 + i, i % 2 == 1))
	for vigia: Ronda.Vigia in vigias:
		if vigia.guarda != quem and vigia.guarda.vivo():
			vigia.guarda.visible = false
			vigia.guarda.conduzido = false
			vigia.guarda.set_physics_process(false)
			vigia.guarda.remove_from_group("inimigos")
	_cercar(esquerda - 0.5, direita + 0.5)
	_mostrar_objetivo("alarme", "", 5.0, false)
	na_luta = grupo
	_derrotado = false
	_preparar_para_lutar(true)
	santo.vida = santo.estilo.vida
	for guarda in grupo:
		guarda.vida = roundi(guarda.vida * VIDA_DOS_REFORCOS)
		guarda.set_physics_process(true)
		guarda.entrar_na_luta()
	var venceu := await _ate_o_fim(grupo)
	na_luta = []
	if venceu:
		marcou.emit("venceu_o_alarme")
		_comitiva.arrumar()
		return true
	painel.esconder()
	await _ouvir_o_anjo()
	for guarda in grupo.slice(1):
		guardas.erase(guarda)
		guarda.queue_free()
	for vigia: Ronda.Vigia in vigias:
		vigia.guarda.add_to_group("inimigos")
		_ronda.recomecar(vigia)
	santo.reaparecer(volta)
	santo.direcao = 1.0
	_comitiva.arrumar()
	_derrotado = false
	_ronda.ativa = true
	_andar_em_silencio()
	marcou.emit("recomeca_trecho")
	return false


# As escadas


func _primeira_escada() -> void:
	_comecar_parte(Parte.PRIMEIRA_ESCADA, "primeira_escada")
	if _ocupado:
		await _voltar_ao_jogo()
	_comitiva.abaixados = false
	if alarmes == 0 and not _da_primeira.is_empty() and _da_primeira.size() == 4:
		var a_menos: Inimigo = _da_primeira.pop_back()
		a_menos.visible = false
		a_menos.remove_from_group("inimigos")
	await _lutar_no_patamar(0, _da_primeira, "vencer")


func _segunda_escada() -> void:
	_comecar_parte(Parte.SEGUNDA_ESCADA, "segunda_escada")
	if _ocupado:
		await _voltar_ao_jogo()
	await _lutar_no_patamar(1, _da_segunda, "armadura")
	_comitiva.seguindo = true
	_cercar(149.0, 160.6)
	pessoas["Castulo"].olhar(santo.boneco)
	pontos["castulo"].ativa = true
	while pontos["castulo"].ativa or _ocupado:
		await get_tree().process_frame


## Sobe até o patamar, e a luta começa quando ele pisa nele.
func _lutar_no_patamar(qual: int, grupo: Array[Inimigo], dica: String) -> void:
	var patamar := CaminhoDoPalacio.PATAMARES[qual]
	var volta := Vector3(patamar.x + 1.2, patamar.z + 0.02, 0)
	_preparar_para_lutar(true)
	for guarda in grupo:
		guarda.set_physics_process(true)
		guarda.conduzido = true
	_mostrar_objetivo(dica, "", 6.0, false)
	while santo.global_position.x < patamar.x + 0.6:
		_comitiva.seguindo = santo.global_position.x < patamar.x - 3.0
		await get_tree().process_frame
	_comitiva.parar()
	_cercar(patamar.x + 0.3, patamar.y - 0.4)
	_balao(grupo[0], Vector3(0, 2.4, 0), FalasEsconderijo.BALOES["na_escada"] if qual == 0 else AO_VER, 1.6)
	await _vencer(grupo, volta, dica)
	_preparar_para_lutar(false)
	_curar(60)
	_cercar_nada()


func _falar_com_castulo() -> void:
	_parar_o_jogo()
	pontos["castulo"].ativa = false
	var castulo := pessoas["Castulo"]
	santo.boneco.olhar(castulo)
	await santo.ir_ate(158.0, 1.6)
	_mandar(castulo, [Vector3(159.3, 6, -1.0)], 1.0, Vector3(157, 6, 0))
	await _ver("Castulo", 1.6)
	await _falar(castulo, "cem_quartos", 0.5, true)
	marcou.emit("castulo")
	# O grupo entra pela porta de serviço; Sebastião sobe na frente, para ver se o caminho está livre.
	_comitiva.gente.clear()
	for i in DO_GRUPO.size():
		_mandar(pessoas[DO_GRUPO[i]], [Vector3(158.6, 6, -1.4), Vector3(159.4, 6, -2.4)], 2.2)
	_camera.mover(_lado, 2.0)
	await _esperar(3.6)
	_guardar_o_grupo()
	await _voltar_ao_jogo()


func _guardar_o_grupo() -> void:
	_comitiva.gente.clear()
	for nome in DO_GRUPO:
		pessoas[nome].ir([] as Array[Vector3])
		pessoas[nome].visible = false
	_bengala.visible = false
	pessoas["Castulo"].visible = false


# Valente


func _com_valente() -> void:
	_comecar_parte(Parte.VALENTE, "valente")
	if _ocupado:
		await _voltar_ao_jogo()
	_preparar_para_lutar(false)
	santo.boneco.mostrar_escudo(true)
	valente.conduzido = true
	valente.set_physics_process(true)
	_cercar(157.0, 171.0)
	_mostrar_objetivo("valente", "", 6.0, false)
	while santo.global_position.x < 169.4:
		await get_tree().process_frame
	_parar_o_jogo()
	_ver("Topo", 1.6)
	santo.ir_ate(171.2, 1.4)
	valente.boneco.olhar(santo.boneco)
	await _esperar(1.8)
	await _ver("RostoDele", 1.0)
	await _falar(valente.boneco, "tira_o_pano", 0.3)
	# Sebastião põe o escudo à frente. Não responde.
	santo.defender(true)
	await _ver("Topo", 0.9)
	await _esperar(1.1)
	santo.defender(false)
	_camera.mover(_lado, 1.0)
	await _esperar(0.7)
	_cercar(CaminhoDoPalacio.PATAMARES[2].x + 0.3, CaminhoDoPalacio.PATAMARES[2].y - 1.0)
	await _vencer([valente] as Array[Inimigo], Vector3(168.4, 9.02, 0), "valente")
	await _so_um_homem()


func _so_um_homem() -> void:
	_parar_o_jogo()
	_barras.visible = false
	var onde := valente.global_position.x
	if valente.rendido:
		# Mesmo rendido, o golpe de escudo, de leve, para derrubar a tocha.
		await santo.ir_ate(onde - 1.5 * signf(onde - santo.global_position.x), 2.2)
		santo.direcao = signf(onde - santo.global_position.x)
		santo.comandar("golpe_escudo")
		await _esperar(0.7)
	await _escurecer(0.25)
	valente.visible = false
	valente.remove_from_group("inimigos")
	_tocha.position = Vector3(174.6, 9.02, 0.75)
	_tocha.rotation.z = -1.2
	_som("queda", -6.0)
	marcou.emit("a_tocha_cai")
	var ele := _pessoa("Valente", Vector3(173.9, 9, -0.1), PI / 2)
	ele.no_chao = 1.0
	ele.recostado = 0.6
	santo.reaparecer(Vector3(171.8, 9.02, 0))
	santo.direcao = 1.0
	santo.boneco.mostrar_arma(false)
	santo.boneco.olhar(ele)
	ele.olhar(santo.boneco)
	_cortar_para("Caido")
	await _clarear(0.35)
	await _esperar(0.8)
	# A mão vai ao peito, no lugar exato do golpe.
	await ele.tocar(ele.posicao_do_peito, 0.9)
	await _esperar(0.7)
	await _falar(ele, "so_um_homem", 0.8)
	await _ver("DeBaixo", 1.8)
	await _esperar(0.8)
	for i in 4:
		_som("viagem_passo_pedra", -20.0 + 2.0 * i)
		await _esperar(0.42)
	santo.boneco.olhar(Vector3(166, 9.6, 0))
	ele.olhar(Vector3(166, 9.6, 0))
	await _falar(null, "centuriao", 0.6)
	await _ver("Caido", 1.6)
	santo.boneco.olhar(ele)
	ele.olhar(santo.boneco)
	# Um tempo longo.
	await _esperar(2.6)
	ele.olhar(Vector3(166, 9.6, 0))
	if is_instance_valid(_pombos[0]):
		_pombos[0].levantar_voo(-1.0)
		await _esperar(0.5)
	await _falar(ele, "so_pombo", 0.7)
	marcou.emit("so_pombo")
	await ele.soltar(0.4)
	await ele.posar_para({"no_chao": 0.0, "recostado": 1.0}, 0.9)
	_mandar(ele, [Vector3(174.3, 9, 0.35)], 1.2, Vector3(174.6, 9, 0.8))
	await ele.chegou
	_som("viagem_passo_pedra", -8.0)
	_tocha.apagar(0.4)
	marcou.emit("apaga_a_tocha")
	await _esperar(0.9)
	ele.olhar(null)
	_mandar(ele, [Vector3(172.8, 9, 0.85), Vector3(170.6, 9, 0.85), Vector3(165.8, 9, 0.6), Vector3(161.2, 6, 0.6)], 1.4)
	santo.boneco.olhar(ele)
	await _esperar(3.4)
	await _escurecer(1.4)
	ele.visible = false


# Sob o telhado


func _no_sotao() -> void:
	_comecar_parte(Parte.SOTAO, "sotao")
	_parar_o_jogo()
	_cercar_nada()
	_preparar_para_lutar(false)
	santo.boneco.cobrir_rosto(false)
	santo.boneco.vestir_manto(true)
	santo.reaparecer(COMECOS[Parte.SOTAO])
	var x := X_DO_SOTAO
	var castulo := pessoas["Castulo"]
	var irene := pessoas["Irene"]
	var zoe := pessoas["Zoe"]
	var torquato := pessoas["Torquato"]
	_comitiva.gente.clear()
	for nome in DO_GRUPO:
		var quem := pessoas[nome]
		quem.visible = true
		quem.agachado = 0.0
		quem.olhar(null)
		if nome != "Torquato":
			_por(quem, Vector3(x + _sotao.x_da_lampada(nome), 0, -0.95), 0.0)
	castulo.visible = true
	_por(castulo, Vector3(x + _sotao.x_da_lampada("Castulo"), 0, -0.95), 0.0)
	_por(torquato, Vector3(x + 26.4, 0, -1.0), PI / 2)
	_por(irene, Vector3(x + 20.4, 0, -0.85), PI / 2)
	_bengala.visible = true
	santo.boneco.olhar(null)
	santo.reaparecer(Vector3(x + _sotao.x_da_lampada("Sebastiao") , 0.02, 0))
	_virar_o_corpo(1.0, 0.01, 0.75)
	_cortar_para("SotaoInteiro")
	await _clarear(1.6)
	# Cada um acende uma lâmpada pequena. Torquato não acende nenhuma.
	_ver("SotaoMeio", 7.6)
	for nome in Sotao.DE_QUEM:
		var quem: Combatente = santo.boneco if nome == "Sebastiao" else pessoas[nome]
		var lampada := _sotao.lampadas[nome]
		quem.tocar(func() -> Vector3: return lampada.global_position + Vector3(0.08, 0.05, 0), 0.4)
		_acender_depois(quem, lampada, 0.5)
		await _esperar(0.75)
	marcou.emit("oito_lampadas")
	await _esperar(1.6)
	await _roda(castulo, irene, zoe, torquato)
	await _escurecer(1.8)


func _acender_depois(quem: Boneco, lampada: Lampada, espera: float) -> void:
	await _esperar(espera)
	lampada.acender(0.5)
	await _esperar(0.4)
	quem.soltar(0.5)


func _roda(castulo: Cidadao, irene: Cidadao, zoe: Cidadao, torquato: Cidadao) -> void:
	var x := X_DO_SOTAO
	santo.ir_ate(x + 15.6, 1.6)
	santo.boneco.position.z = -0.4
	_mandar(castulo, [Vector3(x + 17.0, 0, -0.9)], 1.0, Vector3(x + 15.4, 0, -0.4))
	_mandar(zoe, [Vector3(x + 12.6, 0, -0.5)], 1.3, Vector3(x + 15.4, 0, -0.5))
	_mandar(pessoas["Tranquilino"], [Vector3(x + 13.4, 0, -1.2)], 1.3, Vector3(x + 16, 0, -0.5))
	_mandar(pessoas["Tiburcio"], [Vector3(x + 14.2, 0, -1.35)], 1.0, Vector3(x + 16, 0, -0.5))
	_mandar(irene, [Vector3(x + 18.4, 0, -0.65)], 0.9, Vector3(x + 15, 0, -0.5))
	var pao := Adereco.pao()
	irene.nas_maos().add_child(pao)
	irene.segurando = 1.0
	await _esperar(2.2)
	await _virar_o_corpo(0.0, 0.3, 0.4)
	santo.direcao = 1.0
	santo.boneco.olhar(castulo)
	castulo.olhar(santo.boneco)
	irene.olhar(castulo)
	await _ver("SotaoCastulo", 1.8)
	await _falar(castulo, "papa_caio", 0.5)
	await _ver("SotaoSebastiao", 1.2)
	await _falar(santo.boneco, "voce_tambem", 0.4)
	await _ver("SotaoCastulo", 1.0)
	await _falar(castulo, "moro_aqui", 0.3)
	# Irene ri, e o riso passa para os outros.
	_ver("SotaoIrene", 1.4)
	for quem: Combatente in [irene, castulo, pessoas["Tiburcio"], pessoas["Marcos"]]:
		quem.rindo = true
		quem.sorriso = 1.0
		await _esperar(0.45)
	marcou.emit("riso")
	santo.boneco.posar_para({"sorriso": 0.7}, 0.6)
	await _esperar(1.8)
	for quem: Combatente in [irene, castulo, pessoas["Tiburcio"], pessoas["Marcos"]]:
		quem.rindo = false
		quem.posar_para({"sorriso": 0.3}, 1.0)
	# A voz sai rouca, de quem ficou muito tempo sem usá-la.
	_mandar(zoe, [Vector3(x + 14.5, 0, -0.35)], 0.9, Vector3(x + 15.6, 0, -0.4))
	zoe.olhar(santo.boneco)
	santo.boneco.olhar(zoe)
	await _ver("SotaoZoe", 2.0)
	await _falar(zoe, "seis_anos", 1.0)
	# Quem repara vê que a lâmpada de Torquato continua apagada, na mão dele.
	var apagada := Lampada.new()
	torquato.nas_maos().add_child(apagada)
	torquato.segurando = 1.0
	torquato.olhar(apagada)
	await _ver("SotaoTorquato", 3.4)
	marcou.emit("torquato_sem_luz")
	torquato.olhar(santo.boneco)
	await _esperar(2.0)
