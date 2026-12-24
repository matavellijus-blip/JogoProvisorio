class_name CenaLucina
extends CenaDeLuta
## Cena S10 da fase de São Sebastião: "Lucina". A mesa de Irene, o sonho, a busca na Cloaca Máxima e a catacumba, onde
## oito lâmpadas se acendem. É só para assistir: não há comando nenhum.
## Da Paixão: o sonho, o gancho, o esgoto ao lado do circo, a noite, os servos, as catacumbas junto dos Apóstolos e os
## trinta dias. São criação a mesa de Irene e as oito lâmpadas.

enum Parte { MESA, SONHO, BUSCA, CATACUMBA }

const X_DA_CASA := -60.0
const PANO_BRANCO := Color(0.93, 0.92, 0.88)
const LAMPADAS := 8

var acesas := 0

var _ar: Environment
var _corpo: Cidadao
var _lampada: Lampada
var _servos: Array[Cidadao] = []
var _marcas: Array[MeshInstance3D] = []
var _lencol: MeshInstance3D
var _na_tela: Label


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	var mesa := X_DA_CASA + CasaDeIrene.X_DA_MESA
	var sonho := Subterraneo.X_DO_SONHO
	var quarto := Subterraneo.X_DO_QUARTO
	var gancho := Subterraneo.X_DO_GANCHO
	var cata := Subterraneo.X_DA_CATACUMBA
	var nicho := Subterraneo.Z_DO_NICHO
	return {
		"Mesa": [Vector3(mesa - 2.3, 1.6, 1.1), Vector3(mesa + 0.3, 0.9, -1.35), 46.0],
		"Prato": [Vector3(mesa - 0.9, 1.15, -0.35), Vector3(mesa - 0.1, 0.8, -1.4), 40.0],
		"Dormindo": [Vector3(quarto + 0.4, 1.5, 0.6), Vector3(quarto - 0.5, 0.5, -2.0), 44.0],
		"Sonho": [Vector3(sonho + 0.55, 1.65, 3.6), Vector3(sonho, 1.35, -4.0), 50.0],
		"Ela": [Vector3(sonho + 1.2, 1.55, -0.1), Vector3(sonho - 0.05, 1.42, 1.15), 42.0],
		"Ele": [Vector3(sonho + 0.45, 1.55, -0.6), Vector3(sonho - 0.05, 1.5, -3.2), 36.0],
		"Aponta": [Vector3(sonho + 0.95, 1.7, 0.4), Vector3(sonho - 0.35, 1.2, -5.0), 52.0],
		"Sandalia": [Vector3(quarto + 1.5, 0.95, 0.2), Vector3(quarto + 0.35, 0.55, -1.55), 44.0],
		"Canal": [Vector3(gancho - 5.4, 1.55, 1.35), Vector3(gancho - 10.5, 1.05, -0.15), 48.0],
		"CanalAdiante": [Vector3(gancho - 5.2, 1.6, 1.25), Vector3(gancho + 0.5, 0.85, -1.6), 52.0],
		"Corpo": [Vector3(gancho + 0.95, 1.3, 1.5), Vector3(gancho - 0.2, 0.72, -1.9), 52.0],
		"Soltar": [Vector3(gancho + 2.0, 1.2, -0.35), Vector3(gancho + 0.05, 0.72, -1.95), 48.0],
		"Nicho": [Vector3(cata - 0.6, 1.5, nicho + 2.7), Vector3(cata + 0.5, 0.8, nicho - 0.1), 50.0],
		"Fim": [Vector3(cata - 0.4, 1.25, nicho + 3.7), Vector3(cata + 0.1, 0.8, nicho - 6.0), 50.0],
	}


# Preparação


func _montar_cena() -> void:
	santo.visible = false
	santo.set_physics_process(false)
	_ar = ($Ambiente as WorldEnvironment).environment.duplicate()
	($Ambiente as WorldEnvironment).environment = _ar
	_pessoa("Irene", Vector3(X_DA_CASA + CasaDeIrene.X_DA_MESA + 1.15, 0, -1.38), PI / 2)
	_pessoa("Lucina", Vector3(Subterraneo.X_DO_QUARTO, 0, -2.05), -PI / 2)
	var inteiro := _pessoa("Sebastiao", Vector3(Subterraneo.X_DO_SONHO, 0, -3.4), PI)
	inteiro.name = "NoSonho"
	_corpo = Elenco.criar("Sebastiao")
	_corpo.name = "Corpo"
	_corpo.position = Vector3(Subterraneo.X_DO_GANCHO, 0, 0.5)
	add_child(_corpo)
	_lampada = Lampada.new()
	_lampada.acesa = true
	_lampada.alcance = 6.5
	_lampada.forca = 1.7
	add_child(_lampada)
	for i in 2:
		var servo := Elenco.desconhecido(402 + 7 * i)
		servo.comprida = false
		servo.veu = false
		servo.cabelo_longo = false
		servo.barba = i == 0
		servo.position = Vector3(Subterraneo.X_DA_CLOACA + 2.0 + i, 0, 0.3)
		add_child(servo)
		_servos.append(servo)
	_na_tela = Label.new()
	_na_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_na_tela.offset_left = 160
	_na_tela.offset_right = -160
	_na_tela.offset_top = 90
	_na_tela.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_na_tela.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_na_tela.add_theme_font_size_override("font_size", 34)
	_na_tela.add_theme_color_override("font_outline_color", Color.BLACK)
	_na_tela.add_theme_constant_override("outline_size", 10)
	_na_tela.modulate.a = 0.0
	$Tela.add_child(_na_tela)


func _luz(ambiente: Color, forca: float, ceu: Color) -> void:
	_ar.ambient_light_color = ambiente
	_ar.ambient_light_energy = forca
	_ar.background_color = ceu


func _texto_da_fala(id: String) -> Dictionary:
	return FalasLucina.FALAS[id]


func _trocar_idioma() -> void:
	super()
	_na_tela.text = _na_lingua(FalasLucina.NA_TELA)


func _tocar_partes() -> void:
	var inicio := parte
	if inicio <= Parte.MESA:
		await _a_mesa()
	if inicio <= Parte.SONHO:
		await _o_sonho()
	if inicio <= Parte.BUSCA:
		await _a_busca()
	await _a_catacumba()


func _pano(tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var pano := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = cor
	caixa.material = tinta
	pano.mesh = caixa
	return pano


## Tomada feita na hora, para o que muda de lugar durante a cena.
func _camera_em(pai: Node, de: Vector3, para: Vector3, abertura: float) -> Camera3D:
	var nova := Camera3D.new()
	nova.fov = abertura
	pai.add_child(nova)
	nova.position = de
	nova.look_at_from_position(nova.global_position, (pai as Node3D).to_global(para))
	return nova


func _aproximar(de: Vector3, para: Vector3, abertura: float, duracao: float) -> void:
	await _camera.mover(_camera_em(self, de, para, abertura), duracao)


# A mesa de Irene


## O prato servido, frio, e a lâmpada ainda acesa. Ela não tirou a mesa.
func _a_mesa() -> void:
	_comecar_parte(Parte.MESA, "mesa")
	_luz(Color(0.4, 0.44, 0.62), 0.32, Color(0.03, 0.04, 0.09))
	_ambiente("prefeito_noite", -26.0)
	var mesa := X_DA_CASA + CasaDeIrene.X_DA_MESA
	var irene := pessoas["Irene"]
	irene.sentado = 1.0
	irene.mudar_humor(0.8, 0.1)
	for lado: float in [-0.28, 0.42]:
		var prato := MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = 0.13
		disco.bottom_radius = 0.08
		disco.height = 0.03
		var barro := StandardMaterial3D.new()
		barro.albedo_color = Color(0.68, 0.4, 0.28)
		disco.material = barro
		prato.mesh = disco
		prato.position = Vector3(mesa + lado, 0.78, -1.45)
		add_child(prato)
		if lado < 0.0:
			var comida := _pano(Vector3(0.13, 0.03, 0.11), Color(0.72, 0.58, 0.32))
			comida.position.y = 0.03
			prato.add_child(comida)
			irene.olhar(prato)
	_lampada.position = Vector3(mesa + 0.05, 0.76, -1.25)
	_cortar_para("Mesa")
	_clarear(3.0)
	await _esperar(3.5)
	await _ver("Prato", 6.0)
	await _esperar(2.4)
	await _escurecer(2.2)


# O sonho


func _o_sonho() -> void:
	_comecar_parte(Parte.SONHO, "sonho")
	_cortina.color.a = 1.0
	_luz(Color(0.4, 0.46, 0.68), 0.26, Color(0.03, 0.04, 0.08))
	var lucina := pessoas["Lucina"]
	_deitar_lucina()
	_cortar_para("Dormindo")
	_clarear(1.6)
	await _esperar(3.4)
	# Entramos no sonho sem aviso: a câmera continua o movimento, e o lugar já é outro.
	await _escurecer(0.35)
	_luz(Color(0.62, 0.68, 0.84), 0.62, Color(0.05, 0.07, 0.11))
	_ambiente("fase_canal", -14.0)
	var x := Subterraneo.X_DO_SONHO
	lucina.deitado = 0.0
	lucina.position = Vector3(x, 0, 1.2)
	lucina.rotation.y = 0.0
	var ele := pessoas["Sebastiao"]
	var claridade := Claridade.new()
	claridade.forca = 0.9
	ele.add_child(claridade)
	_cortar_para("Sonho")
	_clarear(0.35)
	lucina.olhar(ele)
	ele.olhar(lucina)
	marcou.emit("no_sonho")
	await _esperar(2.4)
	await _ver("Ela", 2.6)
	await _falar(lucina, "quem_e_voce", 0.7)
	await _ver("Ele", 2.0)
	await _falar(ele, "ninguem_ia_me_achar", 0.8)
	# Ele aponta para o escuro.
	_camera.mover(tomada("Aponta"), 2.2)
	await _esperar(0.6)
	_mandar(ele, [], 1.0, Vector3(x + 0.6, 0, -9.0))
	await _esperar(0.7)
	ele.estender_braco(1.0, 0.8)
	await _esperar(1.0)
	await _falar(ele, "no_esgoto", 0.8)
	_mandar(ele, [], 1.0, lucina.position)
	ele.estender_braco(0.0, 0.8)
	await _ver("Ela", 2.2)
	await _falar(lucina, "por_que_eu", 0.7)
	await _ver("Ele", 1.9)
	ele.mudar_humor(0.0, 0.3)
	ele.sorriso = 0.6
	await _falar(ele, "porque_voce_vai", 1.2)
	await _falar(ele, "catacumbas", 1.6)
	_parar_ambiente("fase_canal")
	_cortina.color.a = 1.0
	await _esperar(0.7)
	claridade.queue_free()
	await _acordar_lucina()


func _deitar_lucina() -> void:
	var lucina := pessoas["Lucina"]
	lucina.position = Vector3(Subterraneo.X_DO_QUARTO, 0.42, -2.05)
	lucina.rotation.y = -PI / 2
	lucina.deitado = 1.0
	_lampada.position = Vector3(Subterraneo.X_DO_QUARTO - 1.75, 0.6, -2.55)


## O quarto está escuro. Ela já está calçando as sandálias.
func _acordar_lucina() -> void:
	_luz(Color(0.4, 0.46, 0.68), 0.26, Color(0.03, 0.04, 0.08))
	var lucina := pessoas["Lucina"]
	lucina.olhar(null)
	lucina.deitado = 0.0
	lucina.sentado = 1.0
	lucina.position = Vector3(Subterraneo.X_DO_QUARTO + 0.35, 0, -1.65)
	lucina.rotation.y = PI
	lucina.inclinacao = -44.0
	lucina.segurando = 1.0
	_cortar_para("Sandalia")
	_clarear(0.25)
	marcou.emit("acorda")
	await _esperar(2.2)
	lucina.posar_para({"inclinacao": 0.0, "segurando": 0.0, "sentado": 0.0}, 0.7)
	await _esperar(0.6)
	_mandar(lucina, [Vector3(Subterraneo.X_DO_QUARTO + 3.2, 0, -0.6)], 1.9)
	await _esperar(1.0)
	await _escurecer(1.0)


# A Cloaca Máxima


func _a_busca() -> void:
	_comecar_parte(Parte.BUSCA, "busca")
	_cortina.color.a = 1.0
	_ambiente("prefeito_noite", -60.0)
	_ambiente("fase_canal", -12.0, 1.5)
	_luz(Color(0.36, 0.44, 0.5), 0.13, Color(0.01, 0.015, 0.02))
	_pendurar_o_corpo()
	var lucina := pessoas["Lucina"]
	var x := Subterraneo.X_DO_GANCHO
	lucina.posar_para({"inclinacao": 0.0, "segurando": 0.0, "sentado": 0.0, "deitado": 0.0}, 0.01)
	_por(lucina, Vector3(x - 11.5, 0, 0.1), -PI / 2)
	for i in 2:
		_por(_servos[i], Vector3(x - 12.8 - 1.0 * i, 0, 0.35 - 0.7 * i), -PI / 2)
	_lampada.reparent(lucina.palma(false))
	_lampada.position = Vector3(0, 0.02, -0.05)
	_lampada.rotation = Vector3.ZERO
	lucina.estender_braco(0.8, 0.1)
	await _narrar("busca", true)
	_cortar_para("Canal")
	_mandar(lucina, [Vector3(x - 2.1, 0, 0.0)], 0.95, Vector3(x, 0, -2.0))
	for i in 2:
		_mandar(_servos[i], [Vector3(x - 3.2 - 0.9 * i, 0, 0.35 - 0.5 * i)], 0.95, Vector3(x, 0, -2.0))
	_clarear(2.4)
	await _esperar(4.0)
	await _ver("CanalAdiante", 4.6)
	# A luz acha primeiro uma mão, depois o corpo.
	var mao := _corpo.palma(true).global_position
	await _aproximar(mao + Vector3(0.75, 0.12, 0.7), mao + Vector3(0.03, 0.02, 0), 26.0, 2.8)
	if lucina.andando():
		await lucina.chegou
	marcou.emit("mao")
	_mandar(lucina, [Vector3(x - 1.15, 0, -0.55)], 0.6, Vector3(x, 0, -2.3))
	await _esperar(1.6)
	await _ver("Corpo", 3.0)
	marcou.emit("corpo")
	await _esperar(1.4)
	# Um servo vira o rosto. Lucina não vira.
	_servos[0].olhar(Vector3(x - 9.0, 1.0, 2.0))
	_mandar(_servos[0], [], 1.0, Vector3(x - 9.0, 0, 1.5))
	lucina.olhar(_corpo)
	await _esperar(2.0)
	await _soltar_o_corpo()
	await _limpar_o_rosto()
	await _escurecer(2.6)


## Como os soldados o deixaram.
func _pendurar_o_corpo() -> void:
	_corpo.position = Vector3(Subterraneo.X_DO_GANCHO, -0.42, Subterraneo.Z_DO_GANCHO + 0.12)
	_corpo.rotation.y = PI
	_corpo.desfalecido = 1.0
	_corpo.membro("coxa_e").rotation.z = 0.3
	_corpo.membro("braco_d").rotation.z = 0.35
	if Ajustes.sem_sangue:
		return
	for i in 13:
		var mancha := MeshInstance3D.new()
		var disco := SphereMesh.new()
		disco.radius = 0.035 if i < 9 else 0.022
		disco.height = disco.radius
		disco.radial_segments = 8
		disco.rings = 4
		var tinta := StandardMaterial3D.new()
		tinta.albedo_color = CenaOFim.SANGUE
		tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		disco.material = tinta
		mancha.mesh = disco
		mancha.rotation.x = PI / 2
		if i < 9:
			var ferida: Array = FlechaCravada.FERIDAS[2 * i]
			mancha.position = (ferida[1] as Vector3) * _corpo.altura
			_corpo.membro(ferida[0]).add_child(mancha)
		else:
			mancha.position = Vector3(0.028 * (i - 10.5), 0.04 + 0.03 * (i % 3), -0.056) * _corpo.altura
			_corpo.membro("cabeca").add_child(mancha)
			_marcas.append(mancha)


## Ela mesma sobe na pedra molhada, solta o corpo e o recebe nos braços.
func _soltar_o_corpo() -> void:
	var lucina := pessoas["Lucina"]
	var x := Subterraneo.X_DO_GANCHO
	_lampada.reparent(self)
	_lampada.global_position = Vector3(x - 0.75, 0.0, -0.55)
	_lampada.rotation = Vector3.ZERO
	lucina.estender_braco(0.0, 0.4)
	_mandar(lucina, [Vector3(x + 0.1, 0, -0.75), Subterraneo.PEDRA_MOLHADA], 0.8, Vector3(x, 0, -3.0))
	_camera.mover(tomada("Soltar"), 3.0)
	await lucina.chegou
	_som("mercado_encher", -20.0)
	await _esperar(0.5)
	await lucina.tocar(func() -> Vector3: return _corpo.posicao_do_peito() + Vector3(0, 0.12, 0.08), 0.9)
	await _esperar(0.7)
	_som("manto_corrente", -16.0)
	marcou.emit("solta")
	lucina.soltar(0.3)
	lucina.posar_para({"segurando": 1.0, "inclinacao": -12.0}, 0.5)
	var descer := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	descer.tween_property(_corpo, "position", Vector3(x + 0.05, -0.25, -1.95), 0.9)
	descer.tween_property(_corpo, "inclinacao", -24.0, 0.9)
	await descer.finished
	await _esperar(1.0)
	# Os servos ajudam a trazê-lo para o passeio.
	_servos[1].olhar(_corpo)
	_mandar(_servos[1], [Vector3(x - 0.7, 0, -0.4)], 1.1, Vector3(x, 0, -1.6))
	await _escurecer(1.2)
	_corpo.inclinacao = 0.0
	_corpo.desfalecido = 0.0
	_corpo.deitado = 1.0
	# A cabeça dele fica mais alta, no colo dela.
	_corpo.rotation = Vector3(-0.13, -PI / 2, 0)
	_corpo.position = Vector3(x + 0.55, 0.02, 0.15)
	await get_tree().process_frame
	await get_tree().process_frame
	var rosto := _corpo.posicao_do_rosto()
	lucina.posar_para({"segurando": 0.0, "inclinacao": -16.0, "ajoelhado": 1.0}, 0.01)
	_por(lucina, Vector3(rosto.x - 0.34, 0, 0.12), -PI / 2)
	_por(_servos[1], Vector3(x + 3.4, 0, -0.55), PI / 2)
	_por(_servos[0], Vector3(rosto.x - 1.5, 0, -0.5), -PI / 2)
	_servos[0].olhar(_corpo)
	_lampada.global_position = Vector3(rosto.x - 0.35, 0.0, 0.85)
	_camera.enquadrar(_camera_em(self, Vector3(rosto.x + 1.15, 1.05, 1.65), Vector3(rosto.x + 0.12, 0.55, 0.05), 50.0))
	await _esperar(0.5)
	_clarear(1.2)
	await _esperar(1.4)


## Limpa o rosto dele com a ponta do próprio manto. Só então o lençol branco o cobre.
func _limpar_o_rosto() -> void:
	var lucina := pessoas["Lucina"]
	lucina.mudar_humor(0.5, 0.4)
	for i in 3:
		await lucina.tocar(func() -> Vector3: return _corpo.posicao_do_rosto() + Vector3(0.05 * (i - 1), 0.05, 0.0), 0.7)
		await _esperar(0.5)
		for mancha in _marcas:
			var tinta := (mancha.mesh as SphereMesh).material as StandardMaterial3D
			create_tween().tween_property(tinta, "albedo_color:a", 0.66 - 0.33 * i, 0.6)
	marcou.emit("limpa")
	await _esperar(1.4)
	lucina.soltar(0.6)
	_lencol = _pano(Vector3(2.05, 0.34, 0.72), PANO_BRANCO)
	add_child(_lencol)
	_lencol.position = Vector3(Subterraneo.X_DO_GANCHO + 1.45, 0.17, 0.15)
	_lencol.scale.x = 0.02
	var cobrir := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	cobrir.tween_property(_lencol, "scale:x", 1.0, 2.6)
	cobrir.tween_property(_lencol, "position:x", Subterraneo.X_DO_GANCHO + 0.45, 2.6)
	await cobrir.finished
	_corpo.visible = false
	marcou.emit("cobre")
	await _esperar(1.6)


# A catacumba


## O lençol vai entre os dois.
func _entre_os_servos() -> Vector3:
	var meio := (_servos[0].position + _servos[1].position) / 2.0
	return Vector3(meio.x, 0.98, meio.z)


func _a_catacumba() -> void:
	_comecar_parte(Parte.CATACUMBA, "catacumba")
	_cortina.color.a = 1.0
	_ambiente("fase_canal", -60.0, 1.0)
	_luz(Color(0.5, 0.42, 0.36), 0.12, Color(0.01, 0.01, 0.01))
	var lucina := pessoas["Lucina"]
	var x := Subterraneo.X_DA_CATACUMBA
	var nicho := Subterraneo.Z_DO_NICHO
	lucina.olhar(null)
	lucina.posar_para({"ajoelhado": 0.0, "inclinacao": 0.0, "segurando": 0.0, "sentado": 0.0, "deitado": 0.0}, 0.01)
	_por(lucina, Vector3(x + 0.35, 0, 1.4), 0.0)
	lucina.estender_braco(0.8, 0.1)
	_lampada.reparent(lucina.palma(false))
	_lampada.position = Vector3(0, 0.02, -0.05)
	_lampada.rotation = Vector3.ZERO
	if _lencol == null:
		_lencol = _pano(Vector3(2.05, 0.34, 0.72), PANO_BRANCO)
		add_child(_lencol)
		_corpo.visible = false
	_lencol.scale = Vector3.ONE
	_lencol.rotation.y = PI / 2
	for i in 2:
		_por(_servos[i], Vector3(x, 0, 2.7 + 2.5 * i), 0.0)
		_servos[i].olhar(null)
		_servos[i].segurando = 1.0
	await _narrar("catacumba", true)
	# A câmera vai adiante da lâmpada, no mesmo passo.
	var guia := Node3D.new()
	add_child(guia)
	guia.position = Vector3(x, 0, lucina.position.z)
	_camera.enquadrar(_camera_em(guia, Vector3(-0.45, 1.6, -2.7), Vector3(0.12, 1.1, 0.4), 54.0))
	_clarear(2.6)
	_mandar(lucina, [Vector3(x + 0.35, 0, nicho + 2.6)], 0.95)
	for i in 2:
		_mandar(_servos[i], [Vector3(x, 0, nicho + 3.9 + 2.5 * i)], 0.95)
	while lucina.position.z > nicho + 3.8:
		guia.position.z = lucina.position.z
		_lencol.position = _entre_os_servos()
		await get_tree().process_frame
	await _escurecer(0.7)
	_por(lucina, Vector3(x - 0.6, 0, nicho), -PI / 2)
	lucina.olhar(_lencol)
	for i in 2:
		_por(_servos[i], Vector3(x - 0.42, 0, nicho - 1.3 + 2.6 * i), -PI / 2)
	_lencol.position = Vector3(x + 0.05, 0.98, nicho)
	_cortar_para("Nicho")
	_clarear(0.9)
	await _esperar(1.3)
	var pousar := create_tween().set_trans(Tween.TRANS_SINE)
	pousar.tween_property(_lencol, "position", Vector3(x + 1.38, Subterraneo.Y_DO_NICHO + 0.36, nicho), 2.0)
	await pousar.finished
	marcou.emit("nicho")
	for servo in _servos:
		servo.posar_para({"segurando": 0.0}, 0.6)
	await _esperar(1.0)
	# Um deles espera a ordem de ir embora.
	_mandar(_servos[1], [Vector3(x - 0.1, 0, nicho + 7.0)], 1.1)
	_mandar(_servos[0], [], 1.0, lucina.position)
	_servos[0].olhar(lucina)
	await _esperar(1.2)
	lucina.olhar(_servos[0])
	await _falar(lucina, "eu_fico", 0.8)
	_servos[0].olhar(null)
	_mandar(_servos[0], [Vector3(x - 0.45, 0, nicho + 1.6), Vector3(x - 0.1, 0, nicho + 8.0)], 1.0)
	await _esperar(2.2)
	# Ela se senta no chão, ao lado do nicho, e põe a lâmpada entre os dois.
	_mandar(lucina, [Vector3(x + 0.35, 0, nicho + 1.35)], 0.8, Vector3(x - 0.4, 0, nicho - 1.5))
	_camera.mover(tomada("Fim"), 4.5)
	await lucina.chegou
	await _esperar(0.6)
	lucina.recostado = 0.3
	lucina.estender_braco(0.3, 0.8)
	await lucina.posar_para({"no_chao": 1.0}, 1.3)
	_lampada.reparent(self)
	_lampada.global_position = Vector3(x + 0.72, 0.0, nicho + 0.55)
	_lampada.rotation = Vector3.ZERO
	lucina.estender_braco(0.0, 0.5)
	lucina.olhar(_lencol)
	marcou.emit("senta")
	await _esperar(2.4)
	await _oito_lampadas()
	_na_tela.text = _na_lingua(FalasLucina.NA_TELA)
	create_tween().tween_property(_na_tela, "modulate:a", 1.0, 1.6)
	marcou.emit("na_tela")
	await _esperar(9.0)
	create_tween().tween_property(_na_tela, "modulate:a", 0.0, 1.6)
	await _esperar(1.0)
	await _escurecer(3.5)
	await _esperar(1.0)


## Uma a uma, ao fundo do corredor. São as do telhado.
func _oito_lampadas() -> void:
	for i in LAMPADAS:
		var outra := Lampada.new()
		outra.alcance = 3.6
		outra.forca = 1.5
		add_child(outra)
		var lado := -1.0 if i % 2 == 0 else 1.0
		outra.position = Vector3(Subterraneo.X_DA_CATACUMBA + lado * 0.72, 0.0, Subterraneo.Z_DO_NICHO - 3.0 - 1.75 * i)
		outra.acender(0.7)
		_som("fase_sopro", -24.0)
		acesas += 1
		await _esperar(1.05)
	marcou.emit("oito")
	await _esperar(1.6)
