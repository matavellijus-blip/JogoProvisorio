class_name CenaSobOManto
extends CenaDeExploracao
## Cena S2 da fase de São Sebastião: "Sob o manto". Ele leva o pão a dois presos na casa de Nicóstrato,
## em passo de oficial, para os guardas não estranharem. A família chega e quase convence os gêmeos a ceder.
## Então o jogador escolhe: a porta da rua está aberta, e ninguém sabe quem ele é. Aqui ninguém perde.
## Segurar Enter pula para a parte seguinte.

enum Parte { CHEGADA, QUARTO, VISITA, ESCOLHA, FALA }

const X_DO_COMECO := -9.0
const X_DA_SOMBRA := 21.9
const X_DO_PAO := CasaDeNicostrato.X_DOS_GEMEOS - 1.0
const X_DA_LUZ := 25.2
## Indo embora, os passos ficam mais lentos a partir daqui e param no fim.
const X_DO_PESO := 22.0
const X_ONDE_PARA := 13.6
const Z_DOS_GEMEOS := CasaDeNicostrato.FUNDO_DO_QUARTO + 0.34
const TEMPO_DO_SINAL := 2.6
const TEMPO_DA_DICA := 60.0

## Parte em que a cena começa. Volta a zero depois de usada, para o R recomeçar do início.
static var comecar_em := Parte.CHEGADA

var parte := Parte.CHEGADA
## Quantas vezes os guardas barraram o caminho.
var barrado := 0
## O jogador andou para a porta até os passos pararem.
var tentou_sair := false
## De 0 a 1: quanto do sinal o jogador já fez na frente de todos.
var sinal_feito := 0.0

var _estilo: EstiloSanto
var _pano: Node3D
var _batida := 0.0
var _bebes: Array[Node3D] = []
var _corrente_do_meio: Corrente

@onready var vigilancia: Vigilancia = $Vigilancia
@onready var marcos: Cidadao = $Marcos
@onready var marceliano: Cidadao = $Marceliano
@onready var nicostrato: Cidadao = $Nicostrato
@onready var zoe: Cidadao = $Zoe
@onready var tranquilino: Cidadao = $Tranquilino
@onready var marcia: Cidadao = $Marcia
@onready var esposas: Array[Cidadao] = [$EsposaDeMarcos, $EsposaDeMarceliano]
@onready var criancas: Array[Cidadao] = [$Menino, $Menina]
@onready var servos: Array[Cidadao] = [$ServoDaFrente, $ServoDeTras]
@onready var guarda_da_rua: Cidadao = $Guardas/DaRua
@onready var guarda_do_quarto: Cidadao = $Guardas/DoQuarto
@onready var escolta: Cidadao = $Guardas/Escolta
@onready var _porta_do_quarto: Porta = $PortaDoQuarto


# Preparação


func _enter_tree() -> void:
	($Sebastiao/Visual/Boneco as Combatente).modelo = load(TurmaRecrutas.MODELOS % "sebastiao_oficial")


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _preparar() -> void:
	parte = comecar_em
	comecar_em = Parte.CHEGADA
	_estilo = santo.estilo.duplicate()
	_estilo.velocidade = Vigilancia.PASSO_DE_OFICIAL
	santo.trocar_estilo(_estilo)
	santo.collision_mask |= CAMADA_DAS_CERCAS
	santo.tirar_controle()
	santo.boneco.mostrar_arma(false)
	santo.boneco.mostrar_escudo(false)
	santo.boneco.vestir_manto(true)
	_travar([])
	_pano = _costurar_o_pano()
	_encher_o_pano(parte <= Parte.QUARTO)
	_preparar_o_ar()
	Mercado.gastar($ParedeDaFrente)
	_por_as_correntes()
	_por_os_guardas()
	for esposa in esposas:
		var bebe := Adereco.bebe()
		esposa.nas_maos().add_child(bebe)
		esposa.segurando = 1.0
		_bebes.append(bebe)
	$Dados.add_child(Adereco.dado())
	var outro := Adereco.dado()
	outro.position = Vector3(0.09, 0, 0.05)
	$Dados.add_child(outro)
	_criar_pontos()
	_arrumar_para_a_parte()
	_lado.call("centralizar")
	_camera.enquadrar($Tomadas/Chegada if parte == Parte.CHEGADA else _lado)
	_camera.make_current()


## No corpo modelado, o volume some quando o pão sai; no de blocos, o pano só fica fino.
func _encher_o_pano(cheio: bool, duracao := 0.0) -> void:
	var tamanho := Vector3(2.8, 0.95, 1.0) if cheio else Vector3.ONE
	if santo.boneco.modelo != null:
		tamanho = Vector3(0.36, 0.95, 0.85) if cheio else Vector3(0.02, 0.95, 0.8)
		_pano.visible = true
	if duracao == 0.0:
		_pano.scale = tamanho
	else:
		await create_tween().tween_property(_pano, "scale", tamanho, duracao).finished
	_pano.visible = cheio or santo.boneco.modelo == null


## Pó na luz da tarde e a poeira que os pés levantam.
func _preparar_o_ar() -> void:
	Impacto.detalhado = true
	for lugar: Array in [[Vector3(17, 4, 6), Vector3(6.5, 2.0, -0.6), 170], [Vector3(11, 3, 4.6), Vector3(25.3, 1.6, -0.8), 260]]:
		var po := ParticulasDeLuta.po_no_ar(lugar[0], lugar[2])
		po.position = lugar[1]
		add_child(po)
	santo.boneco.pisou.connect(func() -> void: Impacto.poeira(santo.boneco.global_position, 0.05))


func _criar_pontos() -> void:
	_ponto("nicostrato", nicostrato, "falar", _falar_com_nicostrato)
	_ponto("zoe", zoe, "falar", _falar_com_zoe)
	_ponto("porta", guarda_do_quarto, "abrir", _mandar_abrir, false).alcance = 1.7
	_ponto("pao", _marca(X_DO_PAO), "partir", _partir_o_pao, false).altura = 2.3


## Pulsos dos dois presos ligados à parede e um ao outro. (Paixão, 25: "ex manibus eorum ferreos nexus")
func _por_as_correntes() -> void:
	var pulsos: Array[Node3D] = [marcos.palma(false), marcos.palma(true), marceliano.palma(false), marceliano.palma(true)]
	for pulso in pulsos:
		var algema := Corrente.algema()
		algema.position.y = 0.055
		pulso.add_child(algema)
	var anel := func(lado: float) -> Vector3:
		return Vector3(CasaDeNicostrato.X_DOS_GEMEOS + 1.5 * lado, 1.0, CasaDeNicostrato.FUNDO_DO_QUARTO + 0.07)
	var no := func(pulso: Node3D) -> Vector3: return pulso.global_transform * Vector3(0, 0.055, 0)
	add_child(Corrente.entre(anel.bind(-1.0), no.bind(pulsos[0]), 1.5))
	_corrente_do_meio = Corrente.entre(no.bind(pulsos[1]), no.bind(pulsos[2]), 1.6)
	add_child(_corrente_do_meio)
	add_child(Corrente.entre(no.bind(pulsos[3]), anel.bind(1.0), 1.5))


func _por_os_guardas() -> void:
	for guarda: Cidadao in $Guardas.get_children():
		if guarda.name in ["DaRua", "DoLado", "DoQuarto", "Escolta"]:
			guarda.palma(false).add_child(Adereco.lanca())
	vigilancia.por(guarda_da_rua, Vector3(-0.75, 0, -1.35), true)
	vigilancia.por($Guardas/DoLado, Vector3.ZERO, false)
	for nome: String in ["DosDados", "DosDadosTambem"]:
		var jogador: Cidadao = $Guardas.get_node(nome)
		jogador.no_chao = 1.0
		jogador.recostado = 0.35
	vigilancia.por($Guardas/DosDados, Vector3(7.5, 0, -1.4), true, 4.0)
	vigilancia.por($Guardas/DosDadosTambem, Vector3(9.35, 0, -1.4), true, 5.2)
	vigilancia.por(guarda_do_quarto, Vector3(18.6, 0, -1.05), false)
	vigilancia.barrou.connect(_ao_ser_barrado)


## Põe cada um no lugar em que estaria se o jogador tivesse chegado aqui jogando.
func _arrumar_para_a_parte() -> void:
	_mostrar_visita(false)
	santo.reaparecer(Vector3([X_DO_COMECO - 4.5, 20.6, X_DO_PAO, X_DA_SOMBRA, X_DA_LUZ - 0.8][parte], 0.02, 0))
	if parte == Parte.CHEGADA:
		return
	_abrir_tudo()
	if parte == Parte.QUARTO:
		_zoe_na_porta()
		return
	if parte > Parte.VISITA:
		_por_a_visita_no_lugar()
		_por_os_olhos_no_chao()


func _abrir_tudo() -> void:
	for posto in vigilancia.postos:
		posto.aberto = true
		posto.guarda.no_chao = 0.0
		if posto.no_caminho:
			posto.guarda.position = posto.ao_lado
			posto.guarda.rotation.y = PI
		if posto.cerca != null:
			posto.cerca.queue_free()
			posto.cerca = null
	guarda_do_quarto.position = Vector3(18.6, 0, -1.05)
	guarda_do_quarto.rotation.y = PI
	_porta_do_quarto.aberta = true
	_porta_do_quarto.rotation_degrees.y = _porta_do_quarto.giro
	pontos["nicostrato"].ativa = false
	pontos["zoe"].ativa = false


func _mostrar_visita(sim: bool) -> void:
	for pessoa: Cidadao in [tranquilino, marcia, escolta] + esposas + criancas + servos:
		pessoa.visible = sim


# Ajuda


func _texto_da_fala(id: String) -> Dictionary:
	return FalasSobOManto.FALAS[id] if FalasSobOManto.FALAS.has(id) else FalasSobOManto.CONVERSAS[id]


func _dica(id: String) -> Dictionary:
	return FalasSobOManto.DICAS[id]


func _pode_jogar() -> bool:
	return parte in [Parte.CHEGADA, Parte.QUARTO, Parte.ESCOLHA]


func _process(delta: float) -> void:
	vigilancia.ativa = parte == Parte.CHEGADA and santo.no_controle and not _ocupado
	if not santo.no_controle:
		return
	if parte == Parte.ESCOLHA:
		_pesar_os_passos(delta)
		return
	_estilo.velocidade = Vigilancia.CORRENDO if Input.is_action_pressed("esquivar") else Vigilancia.PASSO_DE_OFICIAL
	_sem_novidade += delta
	if _sem_novidade > TEMPO_DA_DICA and _objetivo != "":
		_mostrar_objetivo(_objetivo)


## Vai para a parte seguinte; na última, termina a cena.
func pular() -> void:
	if parte == Parte.FALA:
		super()
		return
	comecar_em = (parte + 1) as Parte
	# Dentro de um teste, a cena não é a principal e só avisa.
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
	else:
		terminou.emit()


func _tocar_cenas() -> void:
	var inicio := parte
	_ambiente("mercado_povo", -34.0)
	_ambiente("casa_vento", -30.0)
	if inicio > Parte.CHEGADA:
		_clarear(0.4)
	if inicio <= Parte.CHEGADA:
		await _chegada()
	if inicio <= Parte.QUARTO:
		await _quarto()
	if inicio <= Parte.VISITA:
		await _visita()
	if inicio <= Parte.ESCOLHA:
		await _escolha()
	await _fala()
	pular()


# A chegada


func _chegada() -> void:
	marcou.emit("chegada")
	_clarear(1.8)
	santo.ir_ate(X_DO_COMECO, 1.5)
	await _esperar(2.4)
	_camera.mover(_lado, 3.6)
	await _esperar(3.4)
	_cercar(X_DO_COMECO - 3.0, CasaDeNicostrato.X_DO_QUARTO - 1.6)
	santo.dar_controle()
	_avisar_o_passo()
	await _porta_da_rua()
	while santo.global_position.x < CasaDeNicostrato.X_DO_CORREDOR - 0.5:
		await get_tree().process_frame
	pontos["porta"].ativa = true
	_zoe_na_porta()
	while parte == Parte.CHEGADA:
		await get_tree().process_frame


func _avisar_o_passo() -> void:
	await _mostrar_objetivo("levar", "direita", 4.5)
	await _mostrar_objetivo("passo", "", 6.5, false)


## Ele responde sem parar de andar: é a resposta de quem já deu essa resposta antes.
func _porta_da_rua() -> void:
	while santo.global_position.x < guarda_da_rua.position.x - 4.6 or _ocupado:
		await get_tree().process_frame
	falou.emit("de_novo")
	await _balao(guarda_da_rua, Vector3(0, guarda_da_rua.altura + 0.4, 0), _texto_da_fala("de_novo"), 2.0)
	while _ocupado:
		await get_tree().process_frame
	await _falar(santo.boneco, "presos", 0.0, true)
	marcou.emit("entrou")


func _ao_ser_barrado(guarda: Cidadao) -> void:
	if _ocupado:
		return
	barrado += 1
	marcou.emit("barrado")
	_parar_o_jogo()
	await vigilancia.encarar(guarda)
	await _voltar_ao_jogo()
	_mostrar_objetivo("passo", "", 5.0, false)


func _falar_com_nicostrato() -> void:
	pontos["nicostrato"].ativa = false
	_parar_o_jogo()
	_camera.mover($Tomadas/Nicostrato, 1.4)
	nicostrato.olhar(santo.boneco)
	santo.boneco.olhar(nicostrato)
	await _virar_o_corpo(0.6)
	await nicostrato.levantar(0.6)
	# Curva a cabeça: o oficial manda mais do que ele.
	await nicostrato.posar_para({"inclinacao": -20.0}, 0.4)
	await nicostrato.posar_para({"inclinacao": 0.0}, 0.4)
	await _falar(santo.boneco, "como_estao", 0.3, true)
	await _falar(nicostrato, "agradecem", 0.6, true)
	marcou.emit("nicostrato")
	await _voltar_ao_jogo()
	await nicostrato.sentar(0.7)
	nicostrato.olhar(null)


## Ela abre a boca, e a voz não vem. Leva a mão à garganta e responde que não com a cabeça.
func _falar_com_zoe() -> void:
	pontos["zoe"].ativa = false
	_parar_o_jogo()
	_camera.mover($Tomadas/Zoe, 1.4)
	zoe.olhar(santo.boneco)
	santo.boneco.olhar(zoe)
	zoe.virar_para(santo.global_position, 0.5)
	await _virar_o_corpo(0.7)
	await _falar(santo.boneco, "comeram", 0.3, true)
	_comecar_fala(zoe, "sem_voz", true)
	await _esperar(0.7)
	zoe.falando = false
	zoe.mudar_humor(0.8, 0.5)
	await zoe.tocar(func() -> Vector3: return zoe.posicao_do_rosto() + zoe.global_basis * Vector3(0.0, -0.14, -0.1), 0.5)
	await _esperar(0.5)
	for lado: float in [-1.0, 1.0, -1.0, 1.0]:
		zoe.olhar(zoe.posicao_do_rosto() + zoe.global_basis * Vector3(1.2 * lado, -0.2, -1.0))
		await _esperar(0.32)
	_terminar_fala()
	zoe.olhar(santo.boneco)
	await zoe.soltar(0.5)
	# O volume debaixo do manto não escapa a ela.
	zoe.olhar(_pano)
	await _esperar(0.7)
	await _falar(santo.boneco, "deixa_comigo", 0.3, true)
	marcou.emit("zoe")
	await _voltar_ao_jogo()


## Zoé segue o oficial em silêncio e fica à porta do quarto.
func _zoe_na_porta() -> void:
	pontos["zoe"].ativa = false
	pontos["nicostrato"].ativa = false
	if parte > Parte.CHEGADA:
		zoe.position = Vector3(19.0, 0, -0.45)
		zoe.rotation.y = -PI / 2
		return
	while parte == Parte.CHEGADA:
		await get_tree().process_frame
	zoe.ir([Vector3(11.0, 0, -0.6), Vector3(17.6, 0, -0.2), Vector3(19.0, 0, -0.45)] as Array[Vector3], 1.7, Vector3(28, 0, -0.6))
	zoe.olhar(santo.boneco)


func _mandar_abrir() -> void:
	pontos["porta"].ativa = false
	_parar_o_jogo()
	guarda_do_quarto.olhar(santo.boneco)
	santo.boneco.olhar(guarda_do_quarto)
	await _esperar(0.9)
	guarda_do_quarto.ir([Vector3(18.9, 0, -0.35)] as Array[Vector3], 1.6, Vector3(20, 0, -0.35))
	await guarda_do_quarto.chegou
	guarda_do_quarto.olhar(null)
	_som("manto_porta", -8.0)
	await _porta_do_quarto.abrir(1.4)
	guarda_do_quarto.ir([Vector3(18.6, 0, -1.05)] as Array[Vector3], 1.6, Vector3(18.6, 0, 3))
	await guarda_do_quarto.chegou
	marcou.emit("porta_aberta")
	parte = Parte.QUARTO
	_cercar_nada()
	_cercar(CasaDeNicostrato.X_DO_CORREDOR + 1.2, X_DO_PAO + 0.6)
	await _voltar_ao_jogo()


# O quarto


func _quarto() -> void:
	parte = Parte.QUARTO
	marcou.emit("quarto")
	if not santo.no_controle and not _ocupado:
		_cercar(CasaDeNicostrato.X_DO_CORREDOR + 1.2, X_DO_PAO + 0.6)
		santo.dar_controle()
	_objetivo = ""
	_ambiente("mercado_povo", -46.0, 1.5)
	pontos["pao"].ativa = true
	while santo.global_position.x < X_DO_PAO - 4.0:
		await get_tree().process_frame
	marcos.olhar(santo.boneco)
	marceliano.olhar(santo.boneco)
	while parte == Parte.QUARTO:
		await get_tree().process_frame


func _partir_o_pao() -> void:
	pontos["pao"].ativa = false
	_parar_o_jogo()
	_camera.mover($Tomadas/Pao, 1.8)
	await santo.ir_ate(X_DO_PAO, 1.4)
	santo.boneco.olhar(marcos)
	# Tira o pão do pano, debaixo do manto.
	santo.boneco.tocar(func() -> Vector3: return _pano.global_position, 0.6)
	await _esperar(0.9)
	var pao := Adereco.pao()
	santo.boneco.palma(false).add_child(pao)
	pao.position.y = -0.03
	_encher_o_pano(false, 0.4)
	santo.boneco.posar_para({"segurando": 1.0}, 0.6)
	await santo.boneco.soltar(0.6)
	await _passar(pao, santo.boneco.nas_maos(), 0.3)
	await _virar_o_corpo(0.8, 0.5, 0.7)
	await _esperar(0.5)
	# Parte em dois.
	pao.queue_free()
	var metades: Array[Node3D] = []
	for lado: float in [-1.0, 1.0]:
		var metade := Adereco.meio_pao(lado)
		santo.boneco.nas_maos().add_child(metade)
		metades.append(metade)
	_som("manto_pao", -6.0)
	var abrir := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	abrir.tween_property(metades[0], "position:x", -0.075, 0.35)
	abrir.tween_property(metades[1], "position:x", 0.075, 0.35)
	marcou.emit("pao_partido")
	await _esperar(1.0)
	var presos: Array[Cidadao] = [marcos, marceliano]
	for i in 2:
		_som("manto_corrente", -16.0)
		presos[i].posar_para({"segurando": 1.0}, 0.5)
		santo.boneco.olhar(presos[i])
		await _passar(metades[i], presos[i].nas_maos(), 0.6)
		await _esperar(0.3)
	santo.boneco.posar_para({"segurando": 0.0}, 0.5)
	await _esperar(0.8)
	# O pão fica no banco, entre os dois.
	for i in 2:
		presos[i].posar_para({"segurando": 0.0}, 0.6)
		_passar(metades[i], self, 0.6, Vector3(CasaDeNicostrato.X_DOS_GEMEOS - 0.1 + 0.2 * i, 0.47, Z_DOS_GEMEOS + 0.05))
	await _esperar(0.7)
	# A câmera fica perto; só o botão volta para o jogador.
	painel.mostrar("", "interagir", _dica("sinal"))
	marcou.emit("falta_o_sinal")
	while not Input.is_action_just_pressed("interagir"):
		await get_tree().process_frame
	painel.esconder()
	await _fazer_o_sinal()


## O sinal pequeno, só para os três. Os gêmeos repetem. Zoé viu tudo da porta.
func _fazer_o_sinal() -> void:
	await _virar_o_corpo(0.55, 0.4, 0.7)
	await santo.boneco.fazer_sinal()
	marcou.emit("sinal_pequeno")
	await _esperar(0.3)
	_som("manto_corrente", -18.0)
	marcos.fazer_sinal()
	await _esperar(0.35)
	await marceliano.fazer_sinal()
	marcou.emit("gemeos_repetem")
	zoe.olhar(marceliano)
	_por_a_parede(true)
	await _camera.mover($Tomadas/ZoeNaPorta, 2.4)
	santo.boneco.olhar(zoe)
	await _esperar(0.6)
	zoe.olhar(santo.boneco)
	marcou.emit("zoe_viu")
	await _esperar(1.8)
	parte = Parte.VISITA


# A visita


func _visita() -> void:
	parte = Parte.VISITA
	marcou.emit("visita")
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_cercar_nada()
	_ambiente("mercado_povo", -24.0, 0.8)
	zoe.ir([Vector3(20.2, 0, -0.45), Vector3(21.0, 0, -2.5)] as Array[Vector3], 1.8, Vector3(28, 0, -1.5))
	# Vozes no corredor: ele volta a ser só um oficial.
	santo.boneco.olhar(Vector3(16, 1.5, 0))
	marcos.olhar(Vector3(19.5, 1.5, 0))
	marceliano.olhar(Vector3(19.5, 1.5, 0))
	await _esperar(0.9)
	_virar_o_corpo(0.0, 0.4)
	_camera.mover($Tomadas/Sombra, 2.8)
	_entrar_a_familia()
	santo.boneco.olhar(null)
	await santo.ir_ate(X_DA_SOMBRA, 2.6)
	santo.direcao = 1.0
	await _recuar(1.75)
	await _virar_o_corpo_na_sombra()
	marcou.emit("na_sombra")
	while tranquilino.andando() or marcia.andando():
		await get_tree().process_frame
	_ambiente("mercado_povo", -46.0, 1.5)
	await _suplica()
	await _os_olhos_no_chao()


## Passos para trás de verdade, com as pernas do boneco, até encostar na parede.
func _recuar(quanto: float, duracao := 1.1) -> void:
	santo.boneco.quem_anda = santo.boneco
	var virar := create_tween()
	virar.tween_property(santo.boneco, "rotation:y", 0.0, 0.25)
	virar.tween_property(santo.boneco, "position:z", -quanto, duracao)
	await virar.finished
	santo.boneco.quem_anda = santo


## De lado para a parede e de frente para o quarto.
func _virar_o_corpo_na_sombra() -> void:
	var virar := create_tween()
	virar.tween_property(santo.boneco, "rotation:y", -PI * 0.68, 0.5)
	await virar.finished


func _entrar_a_familia() -> void:
	_mostrar_visita(true)
	for bebe in _bebes:
		bebe.visible = true
	_por_na_fila(marcia, 15.6, 0.0)
	_por_na_fila(tranquilino, 13.6, -0.1)
	_por_na_fila(servos[0], 13.6, 0.42)
	_por_na_fila(servos[1], 13.6, -0.62)
	_por_na_fila(esposas[0], 12.2, -0.25)
	_por_na_fila(criancas[0], 11.7, 0.3)
	_por_na_fila(esposas[1], 10.8, -0.1)
	_por_na_fila(criancas[1], 10.4, 0.45)
	_por_na_fila(escolta, 9.2, 0.0)
	_amparar(true)
	nicostrato.sentado = 0.0
	marcia.ir([Vector3(27.2, 0, -0.5), _lugar_de(marcia)] as Array[Vector3], 2.1, Vector3(28.5, 0, -3))
	tranquilino.ir([Vector3(25.3, 0, -0.1), _lugar_de(tranquilino)] as Array[Vector3], 1.45, Vector3(28.6, 0, -2.9))
	servos[0].ir([Vector3(25.3, 0, 0.42), _lugar_de(servos[0])] as Array[Vector3], 1.45, Vector3(28.6, 0, -2.2))
	servos[1].ir([Vector3(25.3, 0, -0.62), _lugar_de(servos[1])] as Array[Vector3], 1.45, Vector3(28.6, 0, -3.2))
	esposas[0].ir([Vector3(24.6, 0, -0.7), _lugar_de(esposas[0])] as Array[Vector3], 1.75, Vector3(28.0, 0, -3))
	criancas[0].ir([Vector3(27.4, 0, 0.0), Vector3(28.9, 0, -0.9), _lugar_de(criancas[0])] as Array[Vector3], 2.0, Vector3(29.0, 0, -3))
	esposas[1].ir([Vector3(27.4, 0, 0.1), _lugar_de(esposas[1])] as Array[Vector3], 1.95, Vector3(29.0, 0, -3))
	criancas[1].ir([Vector3(27.4, 0, 0.5), _lugar_de(criancas[1])] as Array[Vector3], 1.95, Vector3(29.0, 0, -3))
	escolta.ir([Vector3(20.35, 0, -0.1), _lugar_de(escolta)] as Array[Vector3], 1.6, Vector3(28, 0, -1.2))
	nicostrato.ir([Vector3(12.9, 0, -2.0), Vector3(13.4, 0, -0.2), Vector3(18.6, 0, 0.1), _lugar_de(nicostrato)] as Array[Vector3], 1.55, Vector3(28, 0, -1.5))


func _lugar_de(quem: Cidadao) -> Vector3:
	match quem:
		tranquilino: return Vector3(26.6, 0, -1.5)
		marcia: return Vector3(27.5, 0, -2.3)
		escolta: return Vector3(20.2, 0, -1.15)
		nicostrato: return Vector3(20.75, 0, -1.75)
		zoe: return Vector3(21.0, 0, -2.5)
	if quem == servos[0]: return Vector3(26.3, 0, -1.02)
	if quem == servos[1]: return Vector3(26.3, 0, -2.0)
	if quem == esposas[0]: return Vector3(26.95, 0, -2.75)
	if quem == esposas[1]: return Vector3(30.05, 0, -2.0)
	if quem == criancas[0]: return Vector3(29.15, 0, -2.05)
	return Vector3(29.75, 0, -1.45)


func _por_na_fila(quem: Cidadao, x: float, z: float) -> void:
	quem.position = Vector3(x, 0, z)
	quem.rotation.y = -PI / 2


## Tranquilino mal anda: dois servos o seguram. (Paixão, 7 e 36)
func _amparar(sim: bool) -> void:
	tranquilino.inclinacao = -9.0 if sim else 0.0
	for i in 2:
		if sim:
			servos[i].tocar(func() -> Vector3: return tranquilino.posicao_do_ombro(i == 1) + Vector3(0, -0.12, 0), 0.3)
		else:
			servos[i].soltar(0.5)


func _por_a_visita_no_lugar() -> void:
	_mostrar_visita(true)
	for quem: Cidadao in [tranquilino, marcia, escolta, nicostrato, zoe] + servos + esposas + criancas:
		quem.position = _lugar_de(quem)
		quem.rotation.y = atan2(-(28.6 - quem.position.x), 3.0 + quem.position.z)
	escolta.rotation.y = -PI / 2
	nicostrato.sentado = 0.0
	marcia.ajoelhado = 1.0
	_amparar(true)
	for i in 2:
		var metade := Adereco.meio_pao(-1.0 if i == 0 else 1.0)
		metade.position = Vector3(CasaDeNicostrato.X_DOS_GEMEOS - 0.1 + 0.2 * i, 0.47, Z_DOS_GEMEOS + 0.05)
		add_child(metade)


func _suplica() -> void:
	marcia.olhar(marcos)
	tranquilino.olhar(marcos)
	for quem: Cidadao in [marcos, marceliano]:
		quem.olhar(marcia)
		quem.mudar_humor(0.8, 1.0)
	esposas[0].olhar(marcos)
	esposas[1].olhar(marceliano)
	marcia.posar_para({"ajoelhado": 1.0}, 0.7)
	marcia.mudar_humor(1.0, 0.5)
	await _camera.mover($Tomadas/Marcia, 2.4)
	marcia.tocar(func() -> Vector3: return marcos.posicao_do_rosto() + Vector3(-0.07, -0.05, 0.1), 0.7)
	await _falar(marcia, "carreguei", 0.9)
	marcia.soltar(0.8)
	marcos.olhar(tranquilino)
	marceliano.olhar(tranquilino)
	tranquilino.mudar_humor(0.8, 0.5)
	await _camera.mover($Tomadas/Pai, 1.8)
	await _falar(tranquilino, "um_grao", 0.6)
	await _camera.mover($Tomadas/Gemeos, 1.4)
	await _falar(marcos, "nao_e_o_grao", 0.4)
	_camera.mover($Tomadas/Pai, 1.0)
	tranquilino.mudar_humor(-0.5, 0.3)
	tranquilino.estender_braco(1.0, 0.4)
	await _esperar(0.4)
	_comecar_fala(tranquilino, "me_explica", false)
	await _esperar(legenda.momento(_texto_da_fala("me_explica"), 2.6))
	tranquilino.estender_braco(0.0, 0.8)
	tranquilino.mudar_humor(1.0, 1.0)
	await _esperar(legenda.duracao(_texto_da_fala("me_explica")) - legenda.momento(_texto_da_fala("me_explica"), 2.6))
	_terminar_fala()
	await _esperar(0.9)


## Uma criança puxa a túnica de Marceliano. Ele não consegue olhar, e o irmão também abaixa a cabeça.
func _os_olhos_no_chao() -> void:
	var menino := criancas[0]
	menino.olhar(marceliano)
	marceliano.olhar(menino)
	_camera.mover($Tomadas/Crianca, 1.8)
	await _esperar(0.9)
	await menino.tocar(func() -> Vector3: return marceliano.posicao_da_cintura() + Vector3(0.05, 0.03, 0.12), 0.5)
	for i in 3:
		await menino.posar_para({"inclinacao": 9.0}, 0.22)
		await menino.posar_para({"inclinacao": 0.0}, 0.28)
	marcou.emit("crianca")
	await _esperar(0.5)
	marceliano.olhar(marcos)
	await _esperar(0.5)
	_camera.mover($Tomadas/Gemeos, 1.6)
	marcos.olhar(marceliano)
	await _falar(marceliano, "nao_consigo", 0.4)
	_por_os_olhos_no_chao()
	menino.soltar(0.6)
	marcos.posar_para({"inclinacao": -14.0}, 1.2)
	marceliano.posar_para({"inclinacao": -14.0}, 1.0)
	marcou.emit("cabecas_baixas")
	await _esperar(2.4)


func _por_os_olhos_no_chao() -> void:
	for quem: Cidadao in [marcos, marceliano]:
		quem.olhar(quem.global_position + Vector3(0, 0.1, 0.9))
		quem.humor = 1.0
	for quem: Cidadao in [tranquilino, marcia] + esposas:
		quem.humor = 1.0


# A escolha


func _escolha() -> void:
	parte = Parte.ESCOLHA
	marcou.emit("escolha")
	_ocupado = true
	_interacoes.pausado = true
	painel.esconder()
	_por_a_parede(false)
	santo.direcao = 1.0
	if santo.boneco.position.z < -0.1:
		_camera.mover(_lado, 2.4)
		santo.boneco.quem_anda = santo.boneco
		var voltar := create_tween()
		voltar.tween_property(santo.boneco, "position:z", 0.0, 1.3)
		voltar.parallel().tween_property(santo.boneco, "rotation:y", -PI / 2, 0.9)
		await voltar.finished
		santo.boneco.quem_anda = santo
		await _esperar(1.0)
	_cercar(X_ONDE_PARA - 0.6, X_DA_LUZ + 2.0)
	santo.dar_controle()
	_mostrar_objetivo("escolha", "", 6.0, false)
	while santo.global_position.x < X_DA_LUZ - 1.0:
		await get_tree().process_frame
	_estilo.velocidade = Vigilancia.PASSO_DE_OFICIAL


## Para a porta, os passos ficam cada vez mais lentos, até parar. De volta, o corpo fica leve.
func _pesar_os_passos(delta: float) -> void:
	var x := santo.global_position.x
	var indo := Input.get_axis("esquerda", "direita") < -0.2
	var resta := clampf((x - X_ONDE_PARA) / (X_DO_PESO - X_ONDE_PARA), 0.0, 1.0)
	var passo := Vigilancia.PASSO_DE_OFICIAL * pow(resta, 0.6)
	_estilo.velocidade = maxf(passo, 0.02) if indo else Vigilancia.PASSO_DE_OFICIAL
	if indo and passo < 0.22 and not tentou_sair:
		tentou_sair = true
		marcou.emit("parou")
	# A câmera abre até a porta da rua aparecer inteira, com a luz lá fora.
	var longe := 1.0 - resta
	var alvo := Vector3(0, 2.0 + 1.5 * longe, 9.4 + 5.6 * longe)
	_lado.set("deslocamento", (_lado.get("deslocamento") as Vector3).lerp(alvo, minf(2.0 * delta, 1.0)))
	_lado.set("olhar_a_frente", 2.2 + 3.4 * longe)
	_batida -= delta
	if longe > 0.15 and _batida <= 0.0:
		_batida = lerpf(1.15, 0.72, longe)
		_som("manto_coracao", lerpf(-20.0, -4.0, longe))


# A fala


func _fala() -> void:
	parte = Parte.FALA
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_cercar_nada()
	marcou.emit("luz")
	_camera.mover($Tomadas/Luz, 2.2)
	await santo.ir_ate(X_DA_LUZ, 1.5)
	await _esperar(0.5)
	_comecar_fala(santo.boneco, "esperem", false)
	await _esperar(0.35)
	_todos_se_viram()
	await _esperar(1.15)
	_terminar_fala()
	await _camera.mover($Tomadas/Ouvintes, 2.0)
	await _esperar(0.3)
	santo.boneco.estender_braco(0.8, 0.5)
	await _falar(santo.boneco, "ninguem_quer", 0.2)
	santo.boneco.estender_braco(0.0, 0.6)
	tranquilino.olhar(marcos)
	marcos.olhar(santo.boneco)
	marceliano.olhar(santo.boneco)
	marcos.posar_para({"inclinacao": 0.0}, 1.0)
	marceliano.posar_para({"inclinacao": 0.0}, 1.2)
	await _esperar(0.7)
	tranquilino.olhar(santo.boneco)
	await _falar(tranquilino, "por_que_nao", 0.5)
	await _camera.mover($Tomadas/Luz, 1.8)
	await _falar(santo.boneco, "perto_de_deus", 0.7)
	await _camera.mover($Tomadas/MarciaDeFrente, 1.8)
	marcia.posar_para({"ajoelhado": 0.0}, 0.8)
	marcia.ir([] as Array[Vector3], 1.0, santo.global_position)
	marcia.mudar_humor(-0.4, 0.5)
	await _falar(marcia, "soldado", 0.4)
	await _o_sinal_a_vista()
	await _falar(santo.boneco, "esconder", 1.6)
	await _eu_fico()
	await _a_porta_fecha()


func _todos_se_viram() -> void:
	for quem: Cidadao in [tranquilino, marcia, escolta, nicostrato, zoe, marcos, marceliano] + servos + esposas + criancas:
		quem.olhar(santo.boneco)
	guarda_do_quarto.olhar(santo.boneco)
	guarda_do_quarto.ir([Vector3(18.9, 0, -0.1), Vector3(20.3, 0, -0.1), Vector3(20.55, 0, -0.35)] as Array[Vector3], 1.5, Vector3(28, 0, -0.35))


## O mesmo sinal do pão, agora devagar e diante dos guardas. A mão é do jogador: se ele soltar, ela espera.
func _o_sinal_a_vista() -> void:
	_camera.mover($Tomadas/Rosto, 2.0)
	await _esperar(1.0)
	# Sebastião demora. Olha para os guardas na porta.
	santo.boneco.olhar(escolta)
	await _esperar(1.9)
	santo.boneco.olhar(null)
	await _esperar(0.8)
	marcou.emit("pede_o_sinal")
	var dica := _dica("sinal_a_vista")
	painel.mostrar("", "interagir", dica)
	while not Input.is_action_pressed("interagir"):
		await get_tree().process_frame
	santo.boneco.levar_a_testa(0.8)
	await _esperar(0.8)
	while sinal_feito < 1.0:
		if Input.is_action_pressed("interagir"):
			sinal_feito = minf(sinal_feito + get_process_delta_time() / TEMPO_DO_SINAL, 1.0)
		santo.boneco.sinal = sinal_feito
		await get_tree().process_frame
	painel.esconder()
	marcou.emit("sinal_a_vista")
	marcos.olhar(santo.boneco)
	await _esperar(0.4)
	await santo.boneco.soltar(0.9)
	await _esperar(0.9)


## Tranquilino se senta no chão, junto dos filhos, e segura a corrente com eles.
func _eu_fico() -> void:
	_camera.mover($Tomadas/Fico, 2.6)
	tranquilino.olhar(marcos)
	marcia.ir([Vector3(27.1, 0, -1.7)] as Array[Vector3], 0.8, Vector3(28.4, 0, -2.6))
	var junto := Vector3(CasaDeNicostrato.X_DOS_GEMEOS, 0, -2.05)
	var ao_lado := Vector3(0.62, 0, 0.1)
	tranquilino.ir([Vector3(27.3, 0, -1.2), junto] as Array[Vector3], 0.75, junto + Vector3(0, 0, 3))
	servos[0].ir([Vector3(27.3, 0, -0.65), junto + Vector3(-0.15, 0, 0.75)] as Array[Vector3], 0.78, junto)
	servos[1].soltar(0.5)
	await tranquilino.chegou
	await _esperar(0.5)
	tranquilino.recostado = 0.0
	await tranquilino.posar_para({"no_chao": 1.0, "inclinacao": 0.0}, 1.6)
	servos[0].soltar(0.6)
	servos[0].ir([junto + ao_lado * -2.6 + Vector3(0, 0, 0.9)] as Array[Vector3], 0.9, junto)
	_som("manto_corrente", -9.0)
	_corrente_do_meio.meio = tranquilino.posicao_da_mao
	tranquilino.tocar(func() -> Vector3: return tranquilino.global_position + Vector3(-0.02, 0.62, 0.22), 0.9)
	create_tween().tween_property(_corrente_do_meio, "puxada", 1.0, 0.9)
	await _esperar(1.0)
	marcos.olhar(tranquilino)
	marceliano.olhar(tranquilino)
	marcou.emit("segura_a_corrente")
	tranquilino.mudar_humor(0.4, 0.8)
	await _esperar(0.8)
	await _falar(tranquilino, "eu_fico", 1.6)
	_por_a_parede(true)


## O resto da parede do quarto, do lado de cá da porta. Só aparece nas tomadas que olham para a porta por
## dentro da casa: na câmera de lado, ele taparia quem passa.
func _por_a_parede(sim: bool) -> void:
	$ParedeDaFrente.visible = sim


## Nicóstrato olha para os guardas. Nenhum se mexe, um baixa os olhos, e ele fecha a porta por dentro.
func _a_porta_fecha() -> void:
	marcou.emit("nicostrato_olha")
	_camera.mover($Tomadas/Guardas, 2.4)
	nicostrato.olhar(escolta)
	escolta.olhar(nicostrato)
	guarda_do_quarto.olhar(nicostrato)
	await _esperar(3.0)
	nicostrato.olhar(guarda_do_quarto)
	await _esperar(1.0)
	guarda_do_quarto.olhar(guarda_do_quarto.posicao_do_rosto() + Vector3(0.7, -0.7, 0.2))
	marcou.emit("baixa_os_olhos")
	await _esperar(1.4)
	guarda_do_quarto.olhar(null)
	guarda_do_quarto.ir([Vector3(21.6, 0, -0.75)] as Array[Vector3], 1.0, Vector3(28, 0, -1.0))
	_camera.mover($Tomadas/Fechar, 2.6)
	nicostrato.olhar(null)
	nicostrato.ir([Vector3(21.1, 0, -0.2), Vector3(20.55, 0, 0.1)] as Array[Vector3], 0.9, Vector3(18, 0, 0.0))
	await _esperar(2.8)
	nicostrato.estender_braco(1.0, 0.5)
	_som("manto_porta", -4.0)
	await _porta_do_quarto.fechar(2.2)
	Impacto.som("queda", -14.0)
	marcou.emit("porta_fechada")
	await _esperar(1.6)
	await _escurecer(1.6)
