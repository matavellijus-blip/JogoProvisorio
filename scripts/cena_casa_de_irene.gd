class_name CenaCasaDeIrene
extends CenaDeLuta
## Cena S7 da fase de São Sebastião: "A casa de Irene". Ela vai recolher um morto e o encontra respirando. Em cinco
## dias, ele volta a mover o corpo, de memória, e ouve o que se diz em volta. No fim, a carroça ou a escada.
## Da Paixão: Irene o acha vivo, leva-o para a escada alta do palácio, e pedem que ele fuja. As conversas são criação.

enum Parte { CAMPO, DIA1, DIA2, DIA3, DIA4, DIA5, CONVERSA, ESCOLHA }

## Botões e tempo na tela, dia a dia. São ponto de partida, para acertar jogando.
const DIAS: Array[Vector2] = [Vector2(9, 1.5), Vector2(7, 2.5), Vector2(6, 3.5), Vector2(5, 4.5), Vector2(4, 5.5)]
## Do terceiro dia em diante, ele repete até acertar.
const PRIMEIRO_SEM_DESMAIO := 2
const VEZES_NO_ULTIMO := 3
const PASSO := 1.5
const DEITADO := Vector3(CasaDeIrene.X_DA_CAMA + 0.12, 0.02, 0)
const CICATRIZES := [0, 2, 3, 5, 7, 8, 12]

var sequencia: SequenciaDeMemoria
var percepcao: Percepcao
## Quantas vezes o jogador errou.
var erros := 0
var tocou_na_trouxa := false

var _bengala: Bengala
var _lampada: Lampada
var _trouxa: Node3D
var _ar: Environment
var _flechas: Array[FlechaCravada] = []
var _pratos: Array[Node3D] = []
var _presos: Array[Cidadao] = []
var _subiu := false


func _quantas_partes() -> int:
	return Parte.size()


func _tomadas() -> Dictionary:
	var campo := CasaDeIrene.X_DO_CAMPO
	var cama := CasaDeIrene.X_DA_CAMA
	var mesa := CasaDeIrene.X_DA_MESA
	return {
		"Longe": [Vector3(campo - 3.4, 0.8, 4.6), Vector3(campo + 3.0, 1.2, -3.0), 48.0],
		"Joelhos": [Vector3(campo - 2.6, 1.0, 3.0), Vector3(campo - 0.3, 0.6, 0.5), 42.0],
		"Chama": [Vector3(campo - 2.05, 0.7, 1.75), Vector3(campo - 0.75, 0.36, 0.72), 42.0],
		"Teto": [Vector3(cama - 0.62, 0.95, -1.3), Vector3(cama + 0.9, 1.25, -1.55), 66.0],
		"Mao": [Vector3(cama - 0.55, 1.12, -1.1), Vector3(cama + 0.2, 0.45, -1.15), 58.0],
		"DeLado": [Vector3(cama - 0.6, 0.95, -1.3), Vector3(cama + 1.4, 1.3, 0.35), 62.0],
		"Sentado": [Vector3(cama - 0.5, 1.4, -1.25), Vector3(cama - 3.4, 1.25, 0.1), 60.0],
		"DePe": [Vector3(cama + 1.6, 1.55, -1.0), Vector3(CasaDeIrene.X_DA_JANELA, 1.5, -3.0), 58.0],
		"Janela": [Vector3(CasaDeIrene.X_DA_JANELA - 0.25, 1.6, -1.55), Vector3(CasaDeIrene.X_DA_JANELA + 0.05, 1.4, -5.0), 60.0],
		"Quarto": [Vector3(mesa + 4.2, 1.8, 2.3), Vector3(mesa + 0.2, 0.95, -1.3), 48.0],
		"Mesa": [Vector3(mesa + 0.2, 1.6, 1.9), Vector3(mesa, 0.98, -1.4), 46.0],
		"Dela": [Vector3(mesa - 0.3, 1.32, -0.2), Vector3(mesa + 1.1, 1.12, -1.38), 40.0],
		"Dele": [Vector3(mesa + 0.35, 1.32, -0.15), Vector3(mesa - 1.1, 1.14, -1.38), 40.0],
		"Trouxa": [Vector3(CasaDeIrene.X_DA_TROUXA + 2.1, 1.5, 1.6), Vector3(CasaDeIrene.X_DA_TROUXA - 0.4, 0.95, -0.9), 48.0],
		"Prato": [Vector3(mesa - 1.5, 1.5, 1.5), Vector3(mesa + 0.35, 0.92, -1.35), 44.0],
	}


# Preparação


func _montar_cena() -> void:
	_estilo.velocidade = PASSO
	var boneco := santo.boneco
	boneco.vestir_manto(false)
	boneco.mostrar_cinto(false)
	_ar = ($Ambiente as WorldEnvironment).environment.duplicate()
	($Ambiente as WorldEnvironment).environment = _ar
	_pessoa("Irene", Vector3(CasaDeIrene.X_DO_CAMPO + 9.0, 0, -5.0), PI / 2)
	_pessoa("Homem", Vector3(-1.0, 0, 0.5), -PI / 2).visible = false
	_pessoa("Mercador", Vector3(-1.4, 0, 0.4), -PI / 2).visible = false
	_lampada = Lampada.new()
	_lampada.acesa = true
	_lampada.alcance = 6.0
	add_child(_lampada)
	percepcao = Percepcao.new()
	$Tela.add_child(percepcao)
	$Tela.move_child(percepcao, 0)
	percepcao.abertura = 1.0
	percepcao.embaco = 0.0
	sequencia = SequenciaDeMemoria.new()
	$Tela.add_child(sequencia)
	_bengala = Bengala.new()
	_bengala.dono = boneco
	add_child(_bengala)
	_bengala.encostar(Vector3(CasaDeIrene.X_DA_MESA + 1.9, 0.0, -2.35))
	_bengala.bateu.connect(func() -> void: _som("prefeito_bengala", -16.0))
	_por_na_mesa()
	_ponto("trouxa", _marca(CasaDeIrene.X_DA_TROUXA), "trouxa", _tocar_na_trouxa, false)
	_ponto("escada", _marca(CasaDeIrene.X_DA_ESCADA - 0.5), "escada", func() -> void: _subiu = true, false)
	for i in 5:
		var preso := Elenco.desconhecido(210 + 5 * i)
		preso.visible = false
		preso.segurando = 1.0
		preso.inclinacao = -10.0
		add_child(preso)
		_presos.append(preso)
	for i in 3:
		var soldado := Elenco.soldado(90 + i)
		soldado.visible = false
		add_child(soldado)
		_presos.append(soldado)
	if parte == Parte.CAMPO:
		_arrumar_o_campo()
	else:
		_arrumar_o_quarto()


func _luz(ambiente: Color, forca: float, ceu: Color, sol: float, cor_do_sol := Color(1, 0.94, 0.84)) -> void:
	_ar.ambient_light_color = ambiente
	_ar.ambient_light_energy = forca
	_ar.background_color = ceu
	($Sol as DirectionalLight3D).light_energy = sol
	($Sol as DirectionalLight3D).light_color = cor_do_sol


func _arrumar_o_campo() -> void:
	_luz(Color(0.44, 0.52, 0.8), 0.5, Color(0.045, 0.06, 0.13), 0.42, Color(0.6, 0.72, 1.0))
	santo.reaparecer(Vector3(CasaDeIrene.X_DO_CAMPO, 0.02, 0))
	santo.direcao = 1.0
	santo.boneco.deitado = 1.0
	santo.boneco.position.z = 0.9
	for i in 9:
		var flecha := FlechaCravada.new()
		add_child(flecha)
		_flechas.append(flecha)
	_cravar_depois()


## Só depois do primeiro quadro o corpo está deitado, e as flechas entram nele no lugar certo.
func _cravar_depois() -> void:
	for i in 3:
		await get_tree().process_frame
	for i in _flechas.size():
		var ponto := FlechaCravada.ferida(santo.boneco, i)
		_flechas[i].cravar(santo.boneco, i, ponto + Vector3(-0.5 + 0.3 * (i % 4), 1.6, 0.9 if i % 2 == 0 else -0.9), 0.24)


func _arrumar_o_quarto() -> void:
	_luz(Color(0.86, 0.8, 0.74), 0.5, Color(0.7, 0.76, 0.86), 0.0)
	for flecha in _flechas:
		flecha.queue_free()
	_flechas.clear()
	_enfaixar()
	santo.reaparecer(DEITADO)
	santo.direcao = 1.0
	_lampada.position = Vector3(CasaDeIrene.X_DA_CAMA - 1.5, 0.0, -2.0)
	_lampada.position.y = 0.76
	_por(pessoas["Irene"], Vector3(CasaDeIrene.X_DA_CAMA + 0.7, 0, -0.35), 0.35)
	if parte <= Parte.DIA3:
		_deitar()
	elif parte == Parte.DIA4:
		_sentar_na_cama()
	else:
		_sentar_a_mesa()


func _deitar() -> void:
	var boneco := santo.boneco
	boneco.deitado = 1.0
	boneco.sentado = 0.0
	boneco.rotation.y = -PI / 2
	boneco.position = Vector3(0, CasaDeIrene.ALTO_DA_CAMA, CasaDeIrene.Z_DA_CAMA)


## Na beira da cama, de costas para a parede.
func _sentar_na_cama() -> void:
	var boneco := santo.boneco
	boneco.deitado = 0.0
	boneco.sentado = 1.0
	boneco.rotation.y = -PI
	boneco.position = Vector3(-0.3, 0, CasaDeIrene.Z_DA_CAMA + 0.35)


func _sentar_a_mesa() -> void:
	santo.reaparecer(Vector3(CasaDeIrene.X_DA_MESA - 1.15, 0.02, 0))
	santo.direcao = 1.0
	var boneco := santo.boneco
	boneco.deitado = 0.0
	boneco.sentado = 1.0
	boneco.rotation.y = -PI / 2
	boneco.position = Vector3(0, 0, -1.38)


## Faixas de linho no peito, no braço e na perna.
func _enfaixar() -> void:
	var boneco := santo.boneco
	var a := boneco.altura
	for faixa: Array in [["", Vector3(0.236, 0.05, 0.17), Vector3(0, 0.2, 0)], ["", Vector3(0.236, 0.05, 0.17), Vector3(0, 0.27, 0)],
			["braco_e", Vector3(0.07, 0.07, 0.07), Vector3(0, -0.1, 0)], ["coxa_d", Vector3(0.09, 0.08, 0.09), Vector3(0, -0.13, 0)]]:
		boneco.membro(faixa[0]).add_child(_pano(faixa[1] * a, faixa[2] * a, Color(0.92, 0.89, 0.82)))


func _pano(tamanho: Vector3, onde: Vector3, cor: Color) -> MeshInstance3D:
	var pano := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = cor
	caixa.material = tinta
	pano.mesh = caixa
	pano.position = onde
	return pano


func _por_na_mesa() -> void:
	_trouxa = Node3D.new()
	_trouxa.position = Vector3(CasaDeIrene.X_DA_MESA - 0.58, 0.76, -1.58)
	add_child(_trouxa)
	_trouxa.add_child(_pano(Vector3(0.34, 0.2, 0.28), Vector3(0, 0.1, 0), Color(0.56, 0.46, 0.34)))
	_trouxa.add_child(_pano(Vector3(0.1, 0.09, 0.1), Vector3(0, 0.24, 0), Color(0.5, 0.4, 0.3)))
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
		prato.position = Vector3(CasaDeIrene.X_DA_MESA + lado, 0.78, -1.45)
		add_child(prato)
		var comida := _pano(Vector3(0.13, 0.03, 0.11), Vector3(0, 0.03, 0), Color(0.72, 0.58, 0.32))
		comida.visible = parte > Parte.CONVERSA
		prato.add_child(comida)
		_pratos.append(prato)


func _texto_da_fala(id: String) -> Dictionary:
	return FalasCasaDeIrene.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasCasaDeIrene.DICAS[id]


func _tocar_partes() -> void:
	var inicio := parte
	_ambiente("casa_vento" if inicio == Parte.CAMPO else "prefeito_noite", -26.0)
	if inicio > Parte.CAMPO:
		_cortina.color.a = 0.0 if inicio < Parte.CONVERSA else 1.0
		percepcao.abertura = 0.0 if inicio < Parte.CONVERSA else 1.0
	if inicio <= Parte.CAMPO:
		await _no_campo()
	if inicio <= Parte.DIA1:
		await _primeiro_dia()
	if inicio <= Parte.DIA2:
		await _segundo_dia()
	if inicio <= Parte.DIA3:
		await _terceiro_dia()
	if inicio <= Parte.DIA4:
		await _quarto_dia()
	if inicio <= Parte.DIA5:
		await _quinto_dia()
	if inicio <= Parte.CONVERSA:
		await _conversa()
	await _escolha()


# O campo


func _no_campo() -> void:
	_comecar_parte(Parte.CAMPO, "campo")
	_cortar_para("Longe")
	var irene := pessoas["Irene"]
	var campo := CasaDeIrene.X_DO_CAMPO
	_lampada.reparent(irene.palma(false))
	_lampada.position = Vector3(0, 0.02, -0.04)
	irene.estender_braco(0.8, 0.1)
	irene.mudar_humor(0.8, 0.1)
	# O lençol dobrado, no outro braço.
	irene.nas_maos().add_child(_pano(Vector3(0.34, 0.1, 0.22), Vector3(-0.12, 0.0, 0.05), Color(0.92, 0.9, 0.85)))
	_mandar(irene, [Vector3(campo + 3.0, 0, -2.6), Vector3(campo - 0.6, 0, 0.12)], 1.5, Vector3(campo - 0.75, 0, 1.2))
	_clarear(3.0)
	_ambiente("fase_respiracao", -34.0)
	await _esperar(3.4)
	_camera.mover(tomada("Joelhos"), 5.0)
	await irene.chegou
	await _esperar(0.5)
	await irene.posar_para({"ajoelhado": 1.0, "inclinacao": -14.0}, 1.2)
	await _esperar(0.8)
	await _ver("Chama", 2.4)
	irene.tocar(func() -> Vector3: return santo.boneco.posicao_do_rosto() + Vector3(0.02, 0.17, -0.1), 1.2)
	await _esperar(1.8)
	# A chama se inclina com o sopro dele. Uma vez. Outra.
	_ambiente("fase_respiracao", -20.0, 1.0)
	for i in 2:
		await _soprar()
		await _esperar(1.2)
	marcou.emit("sopro")
	irene.olhar(santo.boneco)
	irene.mudar_humor(-0.1, 0.4)
	await _esperar(0.8)
	await _falar(irene, "respirando", 0.3)
	_lampada.reparent(self)
	_lampada.position = Vector3(campo - 1.35, 0.0, 0.6)
	_lampada.rotation = Vector3.ZERO
	irene.tocar(func() -> Vector3: return santo.boneco.posicao_do_rosto() + Vector3(0, 0.03, 0), 0.4)
	irene.olhar(Vector3(campo - 8, 1.5, 6))
	await _esperar(2.4)
	await _escurecer(2.0)
	_parar_ambiente("casa_vento")
	_ambiente("prefeito_noite", -28.0)
	_ambiente("fase_respiracao", -26.0, 1.0)
	irene.soltar(0.1)
	irene.estender_braco(0.0, 0.1)
	irene.posar_para({"ajoelhado": 0.0, "inclinacao": 0.0}, 0.1)
	irene.mudar_humor(0.4, 0.1)
	for filho in irene.nas_maos().get_children():
		filho.queue_free()
	_arrumar_o_quarto()
	percepcao.abertura = 0.0
	percepcao.embaco = 1.0
	_cortar_para("Teto")


func _soprar() -> void:
	var inclinar := create_tween().set_trans(Tween.TRANS_SINE)
	inclinar.tween_property(_lampada, "sopro", 1.0, 0.5)
	inclinar.tween_property(_lampada, "sopro", 0.0, 0.8)
	await inclinar.finished


# Os dias


## Mostra as setas e deixa repetir. Nos dois primeiros dias, um erro é um desmaio, e a história segue.
func _lembrar(dia: int) -> bool:
	var quais := SequenciaDeMemoria.sortear(int(DIAS[dia].x))
	while true:
		painel.mostrar("", "", _dica("memorize"))
		marcou.emit("mostra")
		await sequencia.mostrar(quais, DIAS[dia].y)
		painel.mostrar("", "", _dica("repita"))
		var certo := await sequencia.repetir()
		painel.esconder()
		marcou.emit("lembrou" if certo else "esqueceu")
		if certo:
			return true
		erros += 1
		_som("fase_sopro", -10.0)
		if dia < PRIMEIRO_SEM_DESMAIO:
			await percepcao.abrir(0.0, 0.9)
			return false
		await percepcao.piscar()
		await _esperar(0.8)
	return false


func _acordar(dia: int, tomada_do_dia: String, embaco: float, abertura := 0.85) -> void:
	_cortina.color.a = 0.0
	percepcao.abertura = 0.0
	percepcao.embaco = embaco
	_cortar_para(tomada_do_dia)
	marcou.emit("dia_%d" % (dia + 1))
	await _esperar(0.6)
	await percepcao.acordar(abertura)
	await _esperar(0.8)


func _dormir() -> void:
	if percepcao.abertura > 0.0:
		await percepcao.abrir(0.0, 1.6)
	await _esperar(1.0)


## Quem desmaiou antes ouve a última frase pela metade.
func _falar_pela_metade(quem: Boneco, id: String) -> void:
	var inteira := _texto_da_fala(id)
	var metade := {"quem": inteira["quem"]}
	if inteira.has("quem_pt"):
		metade["quem_pt"] = inteira["quem_pt"]
	for idioma: String in ["en", "pt"]:
		var palavras := String(inteira[idioma]).split(" ")
		metade[idioma] = " ".join(palavras.slice(0, ceili(palavras.size() * 0.55))).trim_suffix(".").trim_suffix(",") + "..."
	falou.emit(id)
	quem.falando = true
	legenda.mostrar(metade)
	await _esperar(legenda.duracao(metade))
	quem.falando = false
	legenda.esconder()
	await _esperar(0.6)


func _primeiro_dia() -> void:
	_comecar_parte(Parte.DIA1, "dia1")
	_luz(Color(0.7, 0.62, 0.66), 0.36, Color(0.05, 0.06, 0.12), 0.0)
	_narrados.append("acordar")
	_cortina.color.a = 1.0
	await _narrar("acordar", true)
	var irene := pessoas["Irene"]
	var homem := pessoas["Homem"]
	homem.visible = true
	_por(homem, Vector3(CasaDeIrene.X_DA_CAMA + 1.7, 0, -0.1), 0.6)
	irene.olhar(santo.boneco)
	irene.inclinacao = -16.0
	irene.tocar(func() -> Vector3: return santo.boneco.posicao_do_peito() + Vector3(0, 0.12, 0.05), 0.1)
	await _acordar(0, "Teto", 1.0, 0.6)
	await _ver("Mao", 1.8)
	var lembrou := await _lembrar(0)
	if lembrou:
		await santo.boneco.estender_braco(0.35, 0.8)
		await santo.boneco.estender_braco(0.0, 0.8)
		await _ver("DeLado", 1.6)
	irene.soltar(0.3)
	irene.olhar(homem)
	await _falar(homem, "esta_noite", 0.5)
	if lembrou:
		await _falar(irene, "me_deixa", 0.8)
	else:
		await _falar_pela_metade(irene, "me_deixa")
	await _dormir()


func _segundo_dia() -> void:
	_comecar_parte(Parte.DIA2, "dia2")
	_luz(Color(0.82, 0.76, 0.72), 0.44, Color(0.6, 0.66, 0.78), 0.0)
	var irene := pessoas["Irene"]
	var homem := pessoas["Homem"]
	homem.visible = true
	irene.inclinacao = 0.0
	_por(irene, Vector3(CasaDeIrene.X_DA_CAMA + 2.0, 0, 0.1), PI / 2)
	_por(homem, Vector3(CasaDeIrene.X_DA_CAMA + 0.9, 0, 0.45), -PI / 2)
	_mandar(irene, [], 1.0, homem.position)
	_mandar(homem, [], 1.0, irene.position)
	await _acordar(1, "Teto", 0.75, 0.75)
	var lembrou := await _lembrar(1)
	if lembrou:
		santo.boneco.olhar(irene)
		await _ver("DeLado", 2.2)
	await _falar(homem, "do_corpo", 0.4)
	await _falar(irene, "enterrei", 0.4)
	await _falar(homem, "acreditaram", 0.5)
	if lembrou:
		await _falar(irene, "morreu_no_campo", 0.8)
	else:
		await _falar_pela_metade(irene, "morreu_no_campo")
	santo.boneco.olhar(null)
	await _dormir()


func _terceiro_dia() -> void:
	_comecar_parte(Parte.DIA3, "dia3")
	_luz(Color(0.9, 0.82, 0.74), 0.5, Color(0.72, 0.78, 0.88), 0.0)
	var irene := pessoas["Irene"]
	var mercador := pessoas["Mercador"]
	pessoas["Homem"].visible = false
	mercador.visible = true
	_por(irene, Vector3(-0.2, 0, 0.2), PI / 2)
	_por(mercador, Vector3(-1.5, 0, 0.0), -PI / 2)
	_mandar(irene, [], 1.0, mercador.position)
	_mandar(mercador, [], 1.0, irene.position)
	await _acordar(2, "Teto", 0.5, 0.9)
	await _lembrar(2)
	_camera.mover(tomada("Sentado"), 2.4)
	await percepcao.piscar()
	_sentar_na_cama()
	await _esperar(1.8)
	await _falar(mercador, "azeite", 0.4)
	await _falar(irene, "no_portao", 0.4)
	await _falar(mercador, "um_morto", 0.8)
	await _dormir()


func _quarto_dia() -> void:
	_comecar_parte(Parte.DIA4, "dia4")
	_luz(Color(0.92, 0.86, 0.78), 0.56, Color(0.8, 0.85, 0.94), 0.5)
	_sentar_na_cama()
	var irene := pessoas["Irene"]
	var homem := pessoas["Homem"]
	pessoas["Mercador"].visible = false
	homem.visible = true
	_por(irene, Vector3(-0.3, 0, 0.1), PI / 2)
	_por(homem, Vector3(-1.6, 0, 0.0), -PI / 2)
	_mandar(irene, [], 1.0, homem.position)
	_mandar(homem, [], 1.0, irene.position)
	await _acordar(3, "Sentado", 0.3)
	await _falar(homem, "fica_de_pe", 0.4)
	await _lembrar(3)
	# Ele se levanta, segurando a parede, e anda até a janela.
	santo.boneco.sentado = 0.0
	santo.boneco.visible = false
	santo.reaparecer(Vector3(CasaDeIrene.X_DA_JANELA, 0.02, 0))
	_ver("DePe", 2.2)
	await _falar(irene, "hoje_ficou", 0.5)
	_passar_presos()
	await _ver("Janela", 2.6)
	percepcao.clarear(0.12, 2.0)
	marcou.emit("janela")
	await _esperar(9.0)
	# A rua esvazia, e ele continua olhando.
	await _esperar(2.6)
	await _dormir()
	santo.boneco.visible = true


func _passar_presos() -> void:
	_ambiente("fase_botas", -16.0, 1.0)
	for i in _presos.size():
		var quem := _presos[i]
		var preso := i < 5
		var x := 1.8 - 1.05 * i if preso else 2.6 - 2.4 * (i - 5)
		quem.visible = true
		_por(quem, Vector3(x, 0, -5.6 if preso else -4.7), -PI / 2)
		_mandar(quem, [Vector3(x + 19.0, 0, -5.6 if preso else -4.7)], 1.55)
	await _esperar(9.0)
	_ambiente("fase_botas", -60.0, 2.0)


func _quinto_dia() -> void:
	_comecar_parte(Parte.DIA5, "dia5")
	_luz(Color(0.96, 0.9, 0.82), 0.62, Color(0.86, 0.9, 0.97), 0.8)
	for quem in _presos:
		quem.visible = false
	pessoas["Homem"].visible = false
	santo.reaparecer(DEITADO)
	_sentar_na_cama()
	_por(pessoas["Irene"], Vector3(CasaDeIrene.X_DA_MESA + 1.15, 0, -0.6), PI / 2)
	pessoas["Irene"].olhar(santo.boneco)
	await _acordar(4, "Sentado", 0.14, 1.0)
	for i in VEZES_NO_ULTIMO:
		await _lembrar(4)
		if i == 0:
			_camera.mover(_lado, 1.8)
			santo.boneco.levantar(0.9)
			create_tween().tween_property(santo.boneco, "position:z", 0.0, 1.2)
			await _virar_para_a_mesa()
			percepcao.clarear(0.0, 2.0)
		else:
			await santo.ir_ate(santo.global_position.x - 1.9, 0.8)
	santo.direcao = -1.0
	marcou.emit("na_mesa")
	await _escurecer(1.2)


func _virar_para_a_mesa() -> void:
	var virar := create_tween()
	virar.tween_property(santo.boneco, "rotation:y", -PI / 2, 0.9)
	santo.direcao = -1.0
	await virar.finished


# A mesa


func _conversa() -> void:
	_comecar_parte(Parte.CONVERSA, "conversa")
	_luz(Color(0.96, 0.9, 0.82), 0.62, Color(0.86, 0.9, 0.97), 0.8)
	percepcao.abertura = 1.0
	percepcao.embaco = 0.0
	_sentar_a_mesa()
	var irene := pessoas["Irene"]
	var boneco := santo.boneco
	_por(irene, Vector3(CasaDeIrene.X_DA_MESA - 1.72, 0, -1.2), -PI / 2 - 0.25)
	irene.inclinacao = -14.0
	irene.olhar(null)
	irene.tocar(func() -> Vector3: return boneco.posicao_do_ombro(false) + Vector3(-0.04, -0.16, 0.06), 0.1)
	_cortar_para("Quarto")
	_clarear(1.8)
	await _esperar(1.0)
	await _ver("Mesa", 3.2)
	await _falar(irene, "o_lencol", 0.5)
	boneco.olhar(irene)
	await _falar(boneco, "o_trabalho", 0.8)
	irene.soltar(0.4)
	irene.posar_para({"inclinacao": 0.0}, 0.5)
	irene.mudar_humor(0.1, 0.5)
	# A bengala de Cromácio, que ficou encostada na parede.
	_mandar(irene, [Vector3(CasaDeIrene.X_DA_MESA - 1.6, 0, -0.45), Vector3(CasaDeIrene.X_DA_MESA + 1.2, 0, -0.45), Vector3(CasaDeIrene.X_DA_MESA + 1.75, 0, -1.7)], 1.4, Vector3(CasaDeIrene.X_DA_MESA + 1.9, 0, -2.6))
	await irene.chegou
	irene.estender_braco(0.8, 0.3)
	await _esperar(0.4)
	_bengala.entregar(irene)
	_mandar(irene, [Vector3(CasaDeIrene.X_DA_MESA + 1.2, 0, -0.5), Vector3(CasaDeIrene.X_DA_MESA - 1.6, 0, -0.45), Vector3(CasaDeIrene.X_DA_MESA - 1.85, 0, -1.0)], 1.4, Vector3(CasaDeIrene.X_DA_MESA - 1.15, 0, -1.38))
	await irene.chegou
	boneco.estender_braco(0.8, 0.4)
	await _falar(irene, "alguem_ia_precisar", 0.3)
	_bengala.entregar(boneco)
	irene.estender_braco(0.0, 0.4)
	await _esperar(0.7)
	_bengala.encostar(Vector3(CasaDeIrene.X_DA_MESA - 1.35, 0.0, -2.35))
	boneco.estender_braco(0.0, 0.4)
	# Ela serve os dois pratos e se senta.
	_mandar(irene, [Vector3(CasaDeIrene.X_DA_MESA - 1.6, 0, -0.45), Vector3(CasaDeIrene.X_DA_MESA + 0.1, 0, -0.62)], 1.2, Vector3(CasaDeIrene.X_DA_MESA + 0.1, 0, -2.0))
	await irene.chegou
	for prato in _pratos:
		irene.tocar(func() -> Vector3: return prato.global_position + Vector3(0, 0.14, 0.04), 0.4)
		await _esperar(0.7)
		(prato.get_child(0) as Node3D).visible = true
		_som("casa_prato", -16.0)
	irene.soltar(0.4)
	_mandar(irene, [Vector3(CasaDeIrene.X_DA_MESA + 1.15, 0, -0.62), Vector3(CasaDeIrene.X_DA_MESA + 1.15, 0, -1.38)], 1.2, Vector3(CasaDeIrene.X_DA_MESA - 1.0, 0, -1.38))
	await irene.chegou
	irene.sentar(0.7)
	irene.olhar(boneco)
	await _ver("Dela", 2.2)
	await _falar(irene, "a_carroca", 0.8)
	await _ver("Dele", 1.8)
	await _falar(boneco, "os_degraus", 0.4)
	await _ver("Dela", 1.6)
	_som("casa_prato", -8.0)
	irene.mudar_humor(0.7, 0.3)
	await _falar(irene, "nao", 0.7)
	await _falar(boneco, "irene", 0.5)
	await _falar(irene, "flecha_por_flecha", 0.7)
	await _ver("Dele", 1.6)
	await _falar(boneco, "eu_sei", 0.8)
	await _falar(irene, "quer_morrer", 0.5)
	await _falar(boneco, "que_ele_ouca", 0.9)
	await _ver("Dela", 1.8)
	await _falar(irene, "se_nao_ouvir", 1.0)
	boneco.olhar(_pratos[0])
	await _ver("Mesa", 2.4)
	await _esperar(1.4)
	boneco.mudar_humor(0.2, 0.6)
	await _falar(boneco, "pra_jantar", 1.6)
	marcou.emit("jantar")


# A carroça ou a escada


func _escolha() -> void:
	_comecar_parte(Parte.ESCOLHA, "escolha")
	var irene := pessoas["Irene"]
	if not _ocupado or percepcao.abertura < 1.0 or _cortina.color.a > 0.5:
		percepcao.abertura = 1.0
		percepcao.embaco = 0.0
		_clarear(0.6)
	if irene.sentado < 0.5:
		_sentar_a_mesa()
		_por(irene, Vector3(CasaDeIrene.X_DA_MESA + 1.15, 0, -1.38), PI / 2)
		irene.sentado = 1.0
		irene.olhar(santo.boneco)
	_luz(Color(0.96, 0.9, 0.82), 0.62, Color(0.86, 0.9, 0.97), 0.8)
	santo.boneco.olhar(null)
	santo.boneco.levantar(0.9)
	await _esperar(0.9)
	create_tween().tween_property(santo.boneco, "position:z", 0.0, 0.9)
	_de_lado(Vector3(0, 1.75, 6.6))
	await _voltar_ao_jogo()
	_bengala.segurar(0.5)
	_cercar(-6.2, CasaDeIrene.X_DA_ESCADA - 0.2)
	pontos["trouxa"].ativa = true
	pontos["escada"].ativa = true
	_mostrar_objetivo("sair")
	marcou.emit("escolhe")
	while not _subiu:
		await get_tree().process_frame
	await _subir()


## Ele toca a trouxa, espera, e volta sozinho.
func _tocar_na_trouxa() -> void:
	pontos["trouxa"].ativa = false
	tocou_na_trouxa = true
	_parar_o_jogo()
	_camera.mover(tomada("Trouxa"), 1.6)
	await _virar_o_corpo(1.0, 0.6, 0.85)
	_bengala.na_mao = false
	await santo.boneco.tocar(func() -> Vector3: return _trouxa.global_position + Vector3(0, 0.26, 0), 0.7)
	marcou.emit("trouxa")
	santo.boneco.olhar(Vector3(CasaDeIrene.X_DA_PORTA - 4.0, 1.2, -0.5))
	await _esperar(3.2)
	santo.boneco.olhar(pessoas["Irene"])
	await _esperar(1.4)
	santo.boneco.soltar(0.6)
	await _esperar(0.7)
	_virar_o_corpo(0.0, 0.5)
	_bengala.segurar(0.4)
	santo.boneco.olhar(null)
	_camera.mover(_lado, 2.0)
	await santo.ir_ate(0.6, PASSO)
	await _voltar_ao_jogo()


## A imagem não vai com ele: fica com Irene, a mesa e o prato servido.
func _subir() -> void:
	_parar_o_jogo()
	_cercar_nada()
	marcou.emit("sobe")
	pessoas["Irene"].olhar(santo.boneco)
	santo.ir_ate(CasaDeIrene.X_DA_ESCADA + 6.4, 1.15)
	await _ver("Prato", 4.5)
	await _esperar(1.4)
	pessoas["Irene"].olhar(_pratos[0])
	await _esperar(3.4)
	marcou.emit("prato")
	await _escurecer(2.6)
	await _esperar(0.6)
