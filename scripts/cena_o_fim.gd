class_name CenaOFim
extends CenaDeLuta
## Cena S9 da fase de São Sebastião: "O fim". Ele anda entre duas fileiras de soldados com bastões e é morto no
## hipódromo do palácio. O botão de comandar fica aceso o tempo todo: ele pode parar aquilo, e não para.
## Da Paixão: a ordem, o hipódromo, os bastões e o corpo no esgoto. Valente, os recrutas e o botão são criação.
## Nota do roteiro: sem câmera lenta, sem música, sem ângulo bonito.

enum Parte { CAMINHO, VALENTE, GOLPES, DEPOIS }
enum Postura { DE_PE, DE_JOELHOS, NO_CHAO }

const PASSO := 1.35
const X_DE_VALENTE := 99.0
const X_DO_FIM := X_DE_VALENTE - 1.1
const FILEIRA := 13
const ESPACO := 1.7
## O recruta curioso do treino.
const RECRUTA := 8
const QUEM_BATE := 7
## Quanto dura cada postura, e a pausa entre os golpes no começo e no fim dela.
const TEMPOS: Array[float] = [22.0, 30.0, 34.0]
const PAUSAS: Array[Vector2] = [Vector2(2.6, 1.7), Vector2(2.2, 1.3), Vector2(0.9, 1.7)]
const TEMPO_PARADO := 5.5
const SANGUE := Color(0.33, 0.02, 0.03)

var postura := Postura.DE_PE
var golpes := 0
var usou_o_botao := false
var parado := false

var _claridade: Claridade
var _botao: BotaoDeComandar
var _branco: ColorRect
var _fileiras: Array[Cidadao] = []
var _roda: Array[Cidadao] = []
var _escolta: Array[Cidadao] = []
var _batendo := false
var _luz_agora := 0.75
var _mancha_no_chao: MeshInstance3D
var _escuro := false


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	var y := Palatino.Y_DO_ALTO
	var x := X_DO_FIM
	return {
		"Comeco": CenaDegraus.FIM,
		"Fileiras": [Vector3(82.0, y + 1.9, 2.9), Vector3(96.0, y + 1.0, -0.4), 50.0],
		"Valente": [Vector3(x - 0.7, y + 1.6, 1.5), Vector3(x + 1.0, y + 1.35, -1.5), 42.0],
		"Bastao": [Vector3(x - 0.3, y + 1.2, 1.9), Vector3(x + 1.0, y + 0.5, -1.2), 46.0],
		"Oficial": [Vector3(x - 1.1, y + 1.7, 2.6), Vector3(x + 1.5, y + 1.2, -2.0), 48.0],
		"Ordem": [Vector3(X_DE_VALENTE + 4.3, y + 1.65, -0.7), Vector3(X_DE_VALENTE + 3.8, y + 1.45, -3.0), 44.0],
		"DePe": [Vector3(x - 1.9, y + 1.5, 3.3), Vector3(x + 0.1, y + 1.1, 0), 46.0],
		"DeJoelhos": [Vector3(x + 1.5, y + 1.15, 2.9), Vector3(x + 0.05, y + 0.72, 0), 44.0],
		"NoChao": [Vector3(x - 1.4, y + 0.95, 2.7), Vector3(x + 0.0, y + 0.22, 0), 44.0],
		"Olhar": [Vector3(x + 1.7, y + 1.5, 2.4), Vector3(x, y + 1.1, 0), 42.0],
		"Depois": [Vector3(x + 0.6, y + 1.5, 5.2), Vector3(x + 0.1, y + 0.5, -0.4), 46.0],
		"Alto": [Vector3(x + 5.0, y + 21.0, 9.5), Vector3(x + 9.0, y, -1.0), 50.0],
	}


# Preparação


func _montar_cena() -> void:
	_estilo.velocidade = PASSO
	var boneco := santo.boneco
	boneco.vestir_manto(false)
	boneco.mostrar_cinto(false)
	boneco.inclinacao = -5.0
	boneco.segurando = 1.0
	_claridade = Claridade.new()
	_claridade.forca = 0.45
	santo.add_child(_claridade)
	_botao = BotaoDeComandar.new()
	_botao.dica = _dica("comandar")
	$Tela.add_child(_botao)
	_branco = ColorRect.new()
	_branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_branco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_branco.color = Color(1, 1, 1, 0)
	$Tela.add_child(_branco)
	$Tela.move_child(_branco, 0)
	CenaDegraus.gente_do_alto(self)
	for i in CenaDegraus.DO_TOPO:
		var guarda := Elenco.soldado(150 + i)
		var x := CenaDegraus.X_DO_SANTO + 2.4 + 1.0 * (i % 5)
		guarda.position = Vector3(x, Palatino.Y_DO_ALTO, -0.9 + 1.5 * (i / 5) + 0.25 * (i % 2))
		if i < 2:
			guarda.position = Vector3(CenaDegraus.X_DO_SANTO + 1.0, Palatino.Y_DO_ALTO, -0.6 + 1.1 * i)
			_escolta.append(guarda)
		guarda.rotation.y = PI / 2
		add_child(guarda)
	for fila in 2:
		for i in FILEIRA:
			_por_na_fileira(fila, i)
	var oficial := Elenco.soldado(47)
	oficial.gorro = false
	oficial.elmo = true
	oficial.position = Vector3(X_DE_VALENTE + 2.6, Palatino.Y_DO_ALTO, -3.2)
	add_child(oficial)
	pessoas["Oficial"] = oficial
	_pessoa("Fabiano", Vector3(X_DE_VALENTE + 3.8, Palatino.Y_DO_ALTO, -3.0), PI / 2 + 0.6)
	var onde := CenaDegraus.X_DO_SANTO
	if parte > Parte.CAMINHO:
		onde = X_DO_FIM
	santo.reaparecer(Vector3(onde, Palatino.Y_DO_ALTO + 0.02, 0))
	santo.direcao = 1.0
	if parte > Parte.VALENTE:
		_trocar_valente(true)


## Dez dos trinta recrutas do treino estão aqui, com os mesmos rostos.
func _por_na_fileira(fila: int, i: int) -> void:
	var numero := 2 * i + fila
	var quem: Cidadao
	if fila == 0 and i == FILEIRA / 2:
		quem = _pessoa("Valente", Vector3.ZERO)
	else:
		quem = Elenco.soldado(numero if numero < 20 else 170 + numero)
	quem.bainha = false
	quem.arma = Combatente.Arma.BASTAO
	if quem.get_parent() == null:
		add_child(quem)
	quem.mostrar_arma(true)
	quem.position = Vector3(X_DE_VALENTE + ESPACO * (i - FILEIRA / 2), Palatino.Y_DO_ALTO, -1.5 if fila == 0 else 1.9)
	quem.rotation.y = PI if fila == 0 else 0.0
	quem.empunhando = 0.6
	quem.angulo_arma = -50.0
	quem.set_meta("lugar", quem.position)
	_fileiras.append(quem)


func _texto_da_fala(id: String) -> Dictionary:
	return FalasOFim.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasOFim.DICAS[id]


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("casa_vento", -24.0)
	if inicio <= Parte.CAMINHO:
		await _caminho()
	else:
		_clarear(0.6)
	if inicio <= Parte.VALENTE:
		await _diante_de_valente()
	if inicio <= Parte.GOLPES:
		await _golpes()
	await _depois()


# O caminho


## Sem corte: o primeiro quadro é o último da cena dos degraus.
func _caminho() -> void:
	_comecar_parte(Parte.CAMINHO, "caminho")
	_cortar_para("Comeco")
	_cortina.color.a = 0.0
	_clarear(0.01)
	_de_lado(Vector3(0, 2.0, 7.8))
	await _esperar(0.8)
	await _voltar_ao_jogo()
	_cercar(CenaDegraus.X_DO_SANTO - 1.0, X_DO_FIM + 1.0)
	_mostrar_objetivo("andar", "direita")
	for i in 2:
		_acompanhar(_escolta[i], 1.5 + 0.7 * i, -0.75 if i == 0 else 0.85)
	while santo.global_position.x < X_DE_VALENTE - 11.0:
		await get_tree().process_frame
	marcou.emit("fileiras")
	for quem in _fileiras:
		quem.olhar(santo.boneco)
	_claridade.crescer(0.75, 8.0)
	while santo.global_position.x < X_DO_FIM - 0.8:
		await get_tree().process_frame


## Os dois guardas vão atrás dele, sem tocá-lo.
func _acompanhar(guarda: Cidadao, atras: float, z: float) -> void:
	guarda.ir([Vector3(santo.global_position.x - atras, Palatino.Y_DO_ALTO, z)] as Array[Vector3], 1.0, null)
	await guarda.chegou
	while parte == Parte.CAMINHO:
		var falta := santo.global_position.x - atras - guarda.position.x
		if falta > 0.15:
			guarda.ir([Vector3(guarda.position.x + falta, Palatino.Y_DO_ALTO, z)] as Array[Vector3], PASSO * 1.02)
		await get_tree().process_frame


func _diante_de_valente() -> void:
	_comecar_parte(Parte.VALENTE, "valente")
	_parar_o_jogo()
	_cercar_nada()
	var valente := pessoas["Valente"]
	var boneco := santo.boneco
	if santo.global_position.x < X_DO_FIM:
		santo.ir_ate(X_DO_FIM, 0.9)
	valente.olhar(Vector3(X_DO_FIM, Palatino.Y_DO_ALTO, -0.8))
	valente.mudar_humor(0.9, 0.4)
	await _ver("Valente", 2.4)
	await _virar_o_corpo(0.75, 0.8)
	boneco.olhar(valente)
	await _esperar(0.8)
	valente.olhar(boneco)
	await _falar(boneco, "nao_carregue", 1.2)
	_camera.mover(tomada("Bastao"), 1.0)
	await _esperar(0.5)
	valente.largar_arma()
	await _esperar(0.35)
	_som("casa_passo_grama", -2.0)
	valente.posar_para({"empunhando": 0.0}, 0.5)
	marcou.emit("larga")
	await _esperar(1.8)
	await _trocar_valente(false)
	var fabiano := pessoas["Fabiano"]
	fabiano.olhar(boneco)
	await _ver("Ordem", 2.4)
	await _falar(fabiano, "ate_parar", 0.8)
	_virar_o_corpo(0.0, 0.6)


## Um oficial o empurra para o lado e põe outro homem no lugar.
func _trocar_valente(de_uma_vez: bool) -> void:
	var valente := pessoas["Valente"]
	var lugar := Vector3(X_DE_VALENTE, Palatino.Y_DO_ALTO, -1.5)
	var fora := lugar + Vector3(-1.2, 0, -2.6)
	var outro := Elenco.soldado(140)
	outro.bainha = false
	outro.arma = Combatente.Arma.BASTAO
	outro.position = lugar + Vector3(1.2, 0, -2.4)
	add_child(outro)
	outro.mostrar_arma(true)
	outro.empunhando = 0.6
	outro.angulo_arma = -50.0
	outro.set_meta("lugar", lugar)
	_fileiras[_fileiras.find(valente)] = outro
	if de_uma_vez:
		valente.mostrar_arma(false)
		valente.empunhando = 0.0
		_por(valente, fora, PI)
		_por(outro, lugar, PI)
		return
	var oficial := pessoas["Oficial"]
	_camera.mover(tomada("Oficial"), 2.0)
	_mandar(oficial, [lugar + Vector3(0.75, 0, -0.35)], 2.2, lugar)
	await oficial.chegou
	oficial.estender_braco(0.9, 0.2)
	await _esperar(0.25)
	valente.levar_pancada(0.9)
	_mandar(valente, [fora], 1.9, lugar)
	await _esperar(0.6)
	oficial.estender_braco(0.0, 0.4)
	_mandar(outro, [lugar], 1.6, lugar + Vector3(0, 0, 2.0))
	_mandar(oficial, [Vector3(X_DE_VALENTE + 2.6, Palatino.Y_DO_ALTO, -3.2)], 1.6, lugar)
	await outro.chegou


# O botão que não se usa


func _process(delta: float) -> void:
	super(delta)
	if _botao.visible and not parado and Input.is_action_just_pressed("interagir"):
		if usou_o_botao:
			_botao.recusar()
		elif legenda_livre():
			usou_o_botao = true
			_parar_tudo()


## Não corta a voz de Raphael nem a do anjo.
func legenda_livre() -> bool:
	return not narrador.ocupado


## Todos os bastões param no ar, e a cena inteira espera. Ele olha para os soldados, balança a cabeça, e o tempo volta.
func _parar_tudo() -> void:
	parado = true
	marcou.emit("para_tudo")
	Engine.time_scale = 0.001
	_ambiente("casa_vento", -60.0)
	var cabeca := santo.boneco.membro("cabeca")
	var antes := cabeca.rotation
	await _girar_cabeca(cabeca, antes.y, 0.95, 1.1)
	await _espera_real(0.6)
	await _girar_cabeca(cabeca, 0.95, -0.95, 1.8)
	await _espera_real(0.7)
	await _girar_cabeca(cabeca, -0.95, 0.0, 0.7)
	for lado: float in [0.32, -0.32, 0.26, -0.2, 0.0]:
		await _girar_cabeca(cabeca, cabeca.rotation.y, lado, 0.26)
	var fala := _texto_da_fala("nao")
	falou.emit("nao")
	legenda.mostrar(fala)
	await _espera_real(1.6)
	legenda.esconder()
	Engine.time_scale = 1.0
	_ambiente("casa_vento", -24.0)
	parado = false
	marcou.emit("volta_o_tempo")


func _espera_real(segundos: float) -> void:
	await get_tree().create_timer(segundos, false, false, true).timeout


## O tempo do jogo está parado, então a cabeça gira pelo tempo do relógio.
func _girar_cabeca(cabeca: Node3D, de: float, ate: float, segundos: float) -> void:
	var passos := maxi(roundi(segundos * 30.0), 1)
	for i in passos:
		cabeca.rotation.y = lerpf(de, ate, smoothstep(0.0, 1.0, float(i + 1) / passos))
		await _espera_real(1.0 / 30.0)


# O espancamento


func _golpes() -> void:
	_comecar_parte(Parte.GOLPES, "golpes")
	if santo.no_controle:
		_parar_o_jogo()
	_botao.acender()
	_batendo = true
	if Ajustes.martirio_escuro:
		_escuro = true
		await _escurecer(1.6)
	else:
		await _ver("DePe", 2.2)
	_fechar_a_roda()
	await _esperar(2.4)
	await _bater_por(Postura.DE_PE)
	await _bater_por(Postura.DE_JOELHOS)
	await _bater_por(Postura.NO_CHAO)
	await _ultimo_golpe()


## Sete homens saem das fileiras e ficam em volta dele. Os outros não se mexem.
func _fechar_a_roda() -> void:
	var perto := _fileiras.duplicate()
	perto.sort_custom(func(um: Cidadao, outro: Cidadao) -> bool: return absf(um.position.x - X_DO_FIM) < absf(outro.position.x - X_DO_FIM))
	var recruta := _fileiras.filter(func(quem: Cidadao) -> bool: return quem == _o_recruta())
	perto = recruta + perto.filter(func(quem: Cidadao) -> bool: return quem != _o_recruta())
	for i in QUEM_BATE:
		var quem: Cidadao = perto[i]
		# Ninguém fica entre ele e a câmera.
		var volta := lerpf(-0.25, PI + 0.25, float(i) / (QUEM_BATE - 1))
		var onde := Vector3(X_DO_FIM + cos(volta) * 1.25, Palatino.Y_DO_ALTO, -sin(volta) * 1.15)
		_mandar(quem, [onde], 1.3, Vector3(X_DO_FIM, Palatino.Y_DO_ALTO, 0))
		quem.olhar(santo.boneco)
		quem.mudar_humor(0.6, 0.5)
		_roda.append(quem)


## Na fileira, o número dele é o mesmo do treino.
func _o_recruta() -> Cidadao:
	return _fileiras[RECRUTA / 2]


func _bater_por(qual: Postura) -> void:
	postura = qual
	marcou.emit(["em_pe", "de_joelhos", "no_chao"][qual])
	var boneco := santo.boneco
	match qual:
		Postura.DE_JOELHOS:
			await _quebrar_a_perna()
		Postura.NO_CHAO:
			if not _escuro:
				_camera.mover(tomada("NoChao"), 3.0)
			_um_golpe(1.3)
			await _esperar(0.6)
			boneco.posar_para({"ajoelhado": 0.0, "deitado": 1.0, "inclinacao": 0.0, "apontando": 0.0}, 0.55)
			await _esperar(0.35)
			_som("queda", -4.0)
	var tempo := 0.0
	var proximo := 0.9
	var avisos := {}
	while tempo < TEMPOS[qual]:
		await get_tree().process_frame
		tempo += get_process_delta_time()
		_iluminar(get_process_delta_time())
		if qual == Postura.DE_JOELHOS:
			if tempo > 7.0 and not avisos.has("braco"):
				avisos["braco"] = true
				proximo = tempo + 3.4
				_quebrar_o_braco()
			elif tempo > 16.0 and not avisos.has("vozes"):
				avisos["vozes"] = true
				_vozes()
		elif qual == Postura.NO_CHAO and tempo > 8.0 and not avisos.has("recruta"):
			avisos["recruta"] = true
			_o_recruta_nao_aguenta()
		if tempo > proximo:
			var pausa := PAUSAS[qual]
			proximo = tempo + lerpf(pausa.x, pausa.y, tempo / TEMPOS[qual]) * (randf_range(0.45, 1.5) if qual == Postura.NO_CHAO else 1.0)
			_um_golpe(randf_range(0.8, 1.1))


func _um_golpe(forca: float) -> void:
	golpes += 1
	var quem := _roda[_quem_bate()]
	var preparo := randf_range(0.42, 0.6) if postura != Postura.NO_CHAO else randf_range(0.5, 0.85)
	quem.posar_para({"empunhando": 1.0, "angulo_arma": 155.0, "inclinacao": 6.0}, preparo)
	await _esperar(preparo)
	var baixo := {Postura.DE_PE: 25.0, Postura.DE_JOELHOS: -5.0, Postura.NO_CHAO: -42.0}
	quem.posar_para({"angulo_arma": baixo[postura], "inclinacao": -16.0 if postura != Postura.NO_CHAO else -34.0}, 0.1)
	await _esperar(0.09)
	_apanhar(quem, forca)
	await _esperar(0.4)
	quem.posar_para({"angulo_arma": -20.0, "inclinacao": -6.0, "empunhando": 0.7}, 0.6)


## Um de cada vez, sem ordem certa.
func _quem_bate() -> int:
	return (golpes * 3 + golpes / 7) % _roda.size()


func _apanhar(quem: Cidadao, forca: float) -> void:
	var boneco := santo.boneco
	var lado := signf(quem.position.x - santo.global_position.x)
	_som("fase_pancada", randf_range(-4.0, 0.0))
	boneco.levar_pancada(forca * (-1.0 if lado < 0.0 else 1.0))
	Impacto.tremer(0.16 * forca)
	Impacto.espirrar(boneco.posicao_do_peito(), Impacto.SANGUE, 6, -lado)
	_luz_agora += 0.05
	_claridade.pulsar(0.25 + 0.02 * golpes, 0.5)
	if golpes == 1:
		_abrir_as_feridas()
		boneco.posar_para({"inclinacao": -24.0}, 0.2)
		await _esperar(0.7)
		boneco.posar_para({"inclinacao": -9.0, "segurando": 0.0}, 0.8)
	elif golpes % 3 == 0:
		_ferir(golpes)
	if postura == Postura.NO_CHAO:
		_escurecer_a_grama()


## O primeiro golpe pega nas costas, onde as feridas das flechas mal fecharam.
func _abrir_as_feridas() -> void:
	for i in [0, 2, 5, 7, 8, 12, 14]:
		_marca_de_sangue(FlechaCravada.FERIDAS[i][0], (FlechaCravada.FERIDAS[i][1] as Vector3) * Vector3(1, 1, -1.3), 0.034)
		_marca_de_sangue(FlechaCravada.FERIDAS[i][0], FlechaCravada.FERIDAS[i][1], 0.024)


func _ferir(numero: int) -> void:
	if numero % 2 == 0 and postura != Postura.DE_PE:
		var x := 0.03 * ((numero / 2) % 3 - 1)
		_marca_de_sangue("cabeca", Vector3(x, 0.05 + 0.02 * (numero % 4), -0.056), 0.02)
	else:
		var ferida: Array = FlechaCravada.FERIDAS[numero % FlechaCravada.FERIDAS.size()]
		_marca_de_sangue(ferida[0], ferida[1], 0.03)


## Mancha que cresce devagar. "onde" é em alturas dele, como nas feridas das flechas.
func _marca_de_sangue(membro: String, onde: Vector3, raio: float) -> void:
	if Ajustes.sem_sangue:
		return
	var mancha := MeshInstance3D.new()
	var disco := SphereMesh.new()
	disco.radius = raio * santo.boneco.altura / 1.76
	disco.height = disco.radius * 0.9
	disco.radial_segments = 8
	disco.rings = 4
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = SANGUE
	disco.material = tinta
	mancha.mesh = disco
	mancha.position = onde * santo.boneco.altura
	mancha.rotation.x = PI / 2
	santo.boneco.membro(membro).add_child(mancha)
	mancha.create_tween().tween_property(mancha, "scale", Vector3(1.5, 1.0, 2.3), 8.0)


func _escurecer_a_grama() -> void:
	if Ajustes.sem_sangue:
		return
	if _mancha_no_chao == null:
		_mancha_no_chao = MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = 1.0
		disco.bottom_radius = 1.0
		disco.height = 0.01
		var tinta := StandardMaterial3D.new()
		tinta.albedo_color = Color(0.2, 0.12, 0.08)
		disco.material = tinta
		_mancha_no_chao.mesh = disco
		_mancha_no_chao.position = Vector3(X_DO_FIM - 0.35, Palatino.Y_DO_ALTO + 0.006, 0.05)
		_mancha_no_chao.scale = Vector3(0.15, 1, 0.12)
		add_child(_mancha_no_chao)
	var atual := _mancha_no_chao.scale.x
	_mancha_no_chao.create_tween().tween_property(_mancha_no_chao, "scale", Vector3(minf(atual + 0.045, 0.95), 1, minf(atual * 0.7 + 0.03, 0.6)), 0.8)


func _quebrar_a_perna() -> void:
	if not _escuro:
		_camera.mover(tomada("DeJoelhos"), 3.2)
	_um_golpe(1.4)
	await _esperar(0.62)
	_som("fase_osso", -2.0)
	marcou.emit("perna")
	santo.boneco.membro("coxa_e").rotation.z = 0.3
	santo.boneco.posar_para({"ajoelhado": 1.0, "inclinacao": -18.0, "segurando": 0.0}, 0.28)
	await _esperar(1.6)


## Ele ergue um braço por reflexo, e o braço se quebra. O outro, ele baixa por vontade própria.
func _quebrar_o_braco() -> void:
	var boneco := santo.boneco
	boneco.apontando = 0.0
	boneco.tocar(func() -> Vector3: return boneco.posicao_do_rosto() + Vector3(0.12, 0.24, 0.05), 0.22)
	boneco.posar_para({"apontando": 0.7}, 0.35)
	await _esperar(0.3)
	_um_golpe(1.2)
	await _esperar(0.62)
	_som("fase_osso", -3.0)
	marcou.emit("braco")
	boneco.soltar(0.16)
	boneco.membro("braco_d").rotation.z = 0.35
	await _esperar(1.1)
	boneco.posar_para({"apontando": 0.0}, 1.1)
	marcou.emit("baixa_o_outro")


func _vozes() -> void:
	await _falar(null, "ele_pode_parar", 1.4)
	await _falar(null, "esta_fazendo", 0.0)


## Um dos recrutas vomita e é mandado de volta para a fila.
func _o_recruta_nao_aguenta() -> void:
	var recruta := _o_recruta()
	_roda.erase(recruta)
	var y := Palatino.Y_DO_ALTO
	_mandar(recruta, [Vector3(X_DO_FIM - 2.6, y, -2.3)], 2.0, Vector3(X_DO_FIM - 3.6, y, -4.0))
	await recruta.chegou
	recruta.posar_para({"inclinacao": -58.0, "maos_no_rosto": 0.8, "empunhando": 0.0}, 0.3)
	marcou.emit("recruta")
	await _esperar(2.8)
	var oficial := pessoas["Oficial"]
	_mandar(oficial, [Vector3(X_DO_FIM - 1.9, y, -3.1)], 2.4, recruta.position)
	await oficial.chegou
	recruta.posar_para({"inclinacao": -8.0, "maos_no_rosto": 0.0}, 0.5)
	oficial.estender_braco(0.9, 0.2)
	await _esperar(0.3)
	recruta.levar_pancada(0.8)
	oficial.estender_braco(0.0, 0.5)
	_mandar(recruta, [recruta.get_meta("lugar")], 1.4, santo.global_position)
	recruta.empunhando = 0.5


## A cada golpe a claridade cresce, até os soldados parecerem sombras contra ela. Eles não a veem.
func _iluminar(delta: float) -> void:
	_claridade.forca = move_toward(_claridade.forca, _luz_agora, delta * 0.4)
	var ganho := clampf((_claridade.forca - 0.9) / 3.0, 0.0, 1.0)
	_branco.color.a = 0.0 if _escuro else ganho * 0.3


## A luz toma a tela, e o som some. Por um instante só há branco. Então ela se apaga de uma vez.
func _ultimo_golpe() -> void:
	var quem := _roda[0]
	quem.posar_para({"empunhando": 1.0, "angulo_arma": 165.0, "inclinacao": 12.0}, 0.9)
	await _esperar(1.0)
	quem.posar_para({"angulo_arma": -45.0, "inclinacao": -36.0}, 0.1)
	await _esperar(0.09)
	_som("fase_pancada", 4.0)
	marcou.emit("ultimo")
	_batendo = false
	_botao.apagar()
	var tomar := create_tween().set_parallel()
	tomar.tween_property(_claridade, "forca", 9.0, 0.45)
	if not _escuro:
		tomar.tween_property(_branco, "color:a", 1.0, 0.45)
	await tomar.finished
	AudioServer.set_bus_mute(0, true)
	marcou.emit("branco")
	await _esperar(3.2)
	_claridade.queue_free()


# Depois


func _depois() -> void:
	_comecar_parte(Parte.DEPOIS, "depois")
	var boneco := santo.boneco
	_botao.apagar()
	santo.tirar_controle()
	boneco.posar_para({"ajoelhado": 0.0, "deitado": 1.0, "inclinacao": 0.0, "segurando": 0.0, "desfalecido": 1.0}, 0.01)
	if _roda.is_empty():
		_fechar_a_roda()
	if is_instance_valid(_claridade):
		_claridade.visible = false
	_luz_da_tarde()
	for quem in _roda:
		quem.posar_para({"empunhando": 0.4, "angulo_arma": -60.0, "inclinacao": -20.0}, 0.01)
		_ofegar(quem)
	_o_recruta().olhar(_o_recruta().palma(false))
	if Ajustes.martirio_escuro:
		await _so_o_jardim_vazio()
		return
	_cortar_para("Depois")
	await _esperar(0.1)
	_branco.color.a = 0.0
	AudioServer.set_bus_mute(0, false)
	marcou.emit("silencio")
	await _esperar(5.0)
	var fabiano := pessoas["Fabiano"]
	_camera.mover(tomada("Alto"), 13.0)
	await _esperar(1.6)
	await _falar(fabiano, "no_esgoto", 0.8)
	await _arrastar()
	await _escurecer(4.0)
	await _esperar(0.8)


func _luz_da_tarde() -> void:
	var sol := $Sol as DirectionalLight3D
	sol.light_color = Color(1.0, 0.9, 0.76)
	sol.light_energy = 0.95


## Cansados, com a respiração alta.
func _ofegar(quem: Cidadao) -> void:
	var folego := quem.create_tween().set_loops(12).set_trans(Tween.TRANS_SINE)
	folego.tween_property(quem, "inclinacao", -13.0, randf_range(0.55, 0.75))
	folego.tween_property(quem, "inclinacao", -21.0, randf_range(0.55, 0.75))


## Dois homens arrastam o corpo pelos pés. O rastro atravessa o jardim inteiro.
func _arrastar() -> void:
	var y := Palatino.Y_DO_ALTO
	var dois: Array[Cidadao] = [_roda[0], _roda[1]]
	for quem in _roda.slice(2):
		var z := -2.6 if quem.position.z < 0.0 else 2.6
		_mandar(quem, [Vector3(quem.position.x, y, z)], 1.0, Vector3(X_DO_FIM, y, 0))
	for i in 2:
		dois[i].mostrar_arma(false)
		_mandar(dois[i], [Vector3(X_DO_FIM + 1.75, y, -0.3 + 0.6 * i)], 1.2, Vector3(X_DO_FIM, y, 0))
	await _esperar(1.8)
	for quem in dois:
		quem.posar_para({"empunhando": 0.0, "inclinacao": -40.0, "segurando": 1.0}, 0.6)
	await _esperar(0.9)
	marcou.emit("arrasta")
	_ambiente("fase_arrasto", -16.0, 0.6)
	var rastro := _novo_rastro()
	var corpo := santo.boneco
	var andado := 0.0
	var tempo := 0.0
	while tempo < 13.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		tempo += delta
		andado += 1.15 * delta
		corpo.position.x = andado
		rastro.position.x = X_DO_FIM + andado / 2.0 - 0.5
		rastro.scale.x = andado + 0.02
		for i in 2:
			dois[i].position = Vector3(X_DO_FIM + 1.75 + andado, y, -0.3 + 0.6 * i)
			dois[i].rotation.y = PI / 2
	_ambiente("fase_arrasto", -60.0, 4.0)


func _novo_rastro() -> MeshInstance3D:
	var rastro := MeshInstance3D.new()
	var faixa_no_chao := BoxMesh.new()
	faixa_no_chao.size = Vector3(1.0, 0.008, 0.42)
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = Color(0.3, 0.33, 0.19) if Ajustes.sem_sangue else Color(0.24, 0.13, 0.09)
	faixa_no_chao.material = tinta
	rastro.mesh = faixa_no_chao
	rastro.position = Vector3(X_DO_FIM, Palatino.Y_DO_ALTO + 0.008, 0)
	add_child(rastro)
	return rastro


## Com o martírio em tela preta, a imagem só volta com o jardim vazio. A fala e o som do arrasto ficam no escuro.
func _so_o_jardim_vazio() -> void:
	_cortina.color.a = 1.0
	AudioServer.set_bus_mute(0, false)
	await _esperar(2.0)
	await _falar(pessoas["Fabiano"], "no_esgoto", 0.8)
	_ambiente("fase_arrasto", -16.0, 0.6)
	await _esperar(4.0)
	_ambiente("fase_arrasto", -60.0, 3.0)
	for quem: Cidadao in _fileiras + _roda + _escolta + pessoas.values():
		quem.visible = false
	santo.visible = false
	_cortar_para("Alto")
	await _esperar(2.0)
	_clarear(2.5)
	marcou.emit("jardim_vazio")
	await _esperar(6.0)
	await _escurecer(3.0)
