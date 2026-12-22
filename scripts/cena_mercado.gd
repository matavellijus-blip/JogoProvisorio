class_name CenaMercado
extends CenaDeFase
## Cena S1B da fase de São Sebastião: "Um grão de incenso". Ele precisa de pão para dois presos, mas
## ninguém compra sem queimar incenso. O jogador anda livre e acha um dos três caminhos: a fonte, o
## depósito da padaria ou o velho soldado. Pode fazer mais de um. Aqui ninguém perde.
## Segurar Enter pula para a parte seguinte.

enum Parte { ABERTURA, RUA, SAIDA }

const X_DO_COMECO := 1.0
const X_NA_PADARIA := 15.4
const X_DO_FIM_DA_RUA := 53.0
const X_DA_SAIDA := 52.2
const X_ONDE_VE_A_FILA := 34.0
const X_DA_BICA := 47.75
const BANCO_DA_MULHER := Vector3(Mercado.X_DO_BANCO_DA_MULHER, 0, -1.6)
const SACOS := 5
## A padeira leva dois sacos; os outros ficam para o jogador.
const SACOS_DA_PADEIRA := 2
const ANDANDO := 3.1
const COM_JARRO := 2.3
const COM_SACO := 1.6
## Tempo sem novidade até o painel lembrar o objetivo.
const TEMPO_DA_DICA := 75.0

## Parte em que a cena começa. Volta a zero depois de usada, para o R recomeçar do início.
static var comecar_em := Parte.ABERTURA

var parte := Parte.ABERTURA
var tem_pao := false
## Caminhos já feitos: "fonte", "deposito" e "soldado".
var caminhos: Array[String] = []
## Conversas opcionais que o jogador já ouviu.
var ouvidas: Array[String] = []
## Com o que o jogador pode mexer, pelo nome.
var pontos: Dictionary[String, Interacao] = {}
var sacos_no_deposito := 0

var _ocupado := false
var _objetivo := ""
var _sem_novidade := 0.0
var _jarro: Node3D
var _saco: Node3D
var _sacos: Array[Node3D] = []
var _padeira_ajudada := false
## Sacos que são dela, e o jogador não pode pegar.
var _da_padeira := SACOS_DA_PADEIRA
var _mao_do_pao: Node3D
var _paes: Array[Node3D] = []
var _pano: Node3D
var _estilo: EstiloSanto

@onready var padeira: Cidadao = $Padeira
@onready var mulher: Cidadao = $Mulher
@onready var veterano: Cidadao = $Veterano
@onready var vigia: Cidadao = $Vigia
@onready var fila: FilaDaFonte = $Fila
@onready var povo: Povo = $Povo
@onready var _interacoes: Interacoes = $Interacoes


# Preparação


func _preparar() -> void:
	parte = comecar_em
	comecar_em = Parte.ABERTURA
	_estilo = santo.estilo.duplicate()
	_estilo.velocidade = ANDANDO
	santo.trocar_estilo(_estilo)
	santo.collision_mask |= CAMADA_DAS_CERCAS
	santo.tirar_controle()
	santo.boneco.mostrar_arma(false)
	santo.boneco.mostrar_escudo(false)
	santo.boneco.vestir_manto(true)
	_travar([])
	_pano = _por_o_pano_no_manto()
	_mao_do_pao = santo.boneco.palma(true)
	padeira.rotation.y = PI
	veterano.palma(false).add_child(Adereco.bengala())
	_por_os_sacos()
	_ligar_a_bica()
	_criar_pontos()
	_abrir_bancas()
	match parte:
		Parte.ABERTURA:
			santo.reaparecer(Vector3(X_DO_COMECO - 6.5, 0.02, 0))
		Parte.RUA:
			santo.reaparecer(Vector3(X_DO_COMECO, 0.02, 0))
		Parte.SAIDA:
			santo.reaparecer(Vector3(X_DA_SAIDA - 1.0, 0.02, 0))
			_por_pao_na_mao(Adereco.pao())
			tem_pao = true
			fila.sem_a_mulher(BANCO_DA_MULHER)
	_lado.call("centralizar")
	_camera.enquadrar($Tomadas/Alto if parte == Parte.ABERTURA else _lado)
	_camera.make_current()


## Golpes não têm lugar nesta cena. "Cima" também fica travado com as mãos ocupadas.
func _travar(outras: Array[String]) -> void:
	santo.travadas = ["atacar", "defender", "esquivar", "pular", "golpe_escudo"]
	santo.travadas.append_array(outras)


func _por_os_sacos() -> void:
	for i in SACOS:
		var saco := Adereco.saco()
		var em_cima := i >= 3
		saco.position = Vector3(Mercado.X_DA_CARROCA - 0.55 + 0.5 * (i % 3) + (0.25 if em_cima else 0.0), 0.95 if em_cima else 0.72, -1.6)
		add_child(saco)
		_sacos.append(saco)


func _ligar_a_bica() -> void:
	var som: AudioStreamWAV = load(SONS % "mercado_agua")
	som.loop_mode = AudioStreamWAV.LOOP_FORWARD
	som.loop_end = int(som.get_length() * som.mix_rate)
	var bica := AudioStreamPlayer3D.new()
	bica.stream = som
	bica.volume_db = -10.0
	bica.unit_size = 6.0
	bica.max_distance = 30.0
	bica.position = Mercado.FONTE + Vector3.UP
	add_child(bica)
	bica.play()


func _abrir_bancas() -> void:
	povo.nova_banca($Altares/Verdureiro, Vector3(7.6, 0, -2.25), $Verdureiro, Adereco.pao).compra = _verdura
	povo.nova_banca($Altares/Padaria, Vector3(15.0, 0, -2.2), padeira, Adereco.pao)
	povo.nova_banca($Altares/Oleiro, Vector3(51.6, 0, -2.25), $Oleiro, Adereco.jarro)
	povo.comecar()


func _verdura() -> Node3D:
	var cesto := Node3D.new()
	for i in 3:
		var maco := MeshInstance3D.new()
		var malha := BoxMesh.new()
		malha.size = Vector3(0.1, 0.1, 0.22)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.35, 0.5, 0.25).lightened(0.08 * i)
		malha.material = material
		maco.mesh = malha
		maco.position = Vector3(-0.1 + 0.1 * i, 0.02, 0)
		cesto.add_child(maco)
	return cesto


func _criar_pontos() -> void:
	for id: String in FalasMercado.RUA:
		var quem: Cidadao = get_node(id.to_pascal_case())
		_ponto(id, quem, "falar", _conversar.bind(quem, id))
	_ponto("escada", $Escada, "subir", Callable()).acao = "cima"
	pontos["escada"].alcance = 0.55
	pontos["escada"].altura = 2.3
	_ponto("veterano", veterano, "falar", _com_o_veterano, false).altura = 1.75
	_ponto("jarro", mulher, "pegar_jarro", _pegar_o_jarro, false).altura = 1.75
	_ponto("agua", mulher, "entregar", _entregar_a_agua, false).altura = 1.75
	_ponto("vigia", vigia, "dispensar", _dispensar_o_vigia, false)
	var bica := _ponto("bica", _marca(X_DA_BICA), "encher", _encher_o_jarro, false)
	bica.segurar = 1.2
	bica.altura = 2.3
	_ponto("carroca", _marca(Mercado.X_DA_CARROCA - 0.1), "pegar_saco", _pegar_um_saco, false).altura = 2.0
	_ponto("deposito", _marca(Mercado.X_DO_DEPOSITO), "largar_saco", _largar_o_saco, false).altura = 2.35
	_ponto("padeira", padeira, "aceitar", _aceitar_o_pao, false)


func _ponto(nome: String, onde: Node3D, dica: String, ao_usar: Callable, ativa := true) -> Interacao:
	var ponto := Interacao.new()
	ponto.dica = FalasMercado.DICAS[dica]
	ponto.ativa = ativa
	onde.add_child(ponto)
	if ao_usar.is_valid():
		ponto.usada.connect(ao_usar)
	pontos[nome] = ponto
	return ponto


func _marca(x: float) -> Node3D:
	var marca := Node3D.new()
	marca.position = Vector3(x, 0, -0.6)
	add_child(marca)
	return marca


func _texto_da_fala(id: String) -> Dictionary:
	return FalasMercado.FALAS[id] if FalasMercado.FALAS.has(id) else FalasMercado.RUA[id]


func _process(delta: float) -> void:
	var x := santo.global_position.x
	# Perto da fonte, a câmera olha mais à frente, para mostrar a fila inteira.
	_lado.set("olhar_a_frente", 4.8 if x > X_ONDE_VE_A_FILA - 1.0 and x < 45.0 else 2.2)
	if parte != Parte.RUA or not santo.no_controle or _ocupado:
		return
	if not tem_pao and x > X_DO_FIM_DA_RUA - 0.6 and not painel.aberto():
		_mostrar_objetivo("falta_o_pao")
	_sem_novidade += delta
	if _sem_novidade > TEMPO_DA_DICA:
		_mostrar_objetivo(_objetivo)


## Vai para a parte seguinte; na última, termina a cena.
func pular() -> void:
	if parte == Parte.SAIDA:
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
	_ambiente("mercado_povo", -17.0)
	_ambiente("casa_vento", -32.0)
	if inicio == Parte.ABERTURA:
		await _abertura()
	else:
		_clarear(0.4)
	if inicio <= Parte.RUA:
		await _rua()
	await _saida()
	pular()


## A câmera desce por entre as roupas estendidas até a rua, em uma tomada só. Na primeira banca,
## uma freguesa queima um grão e leva a compra: é assim que o jogador vê a regra.
func _abertura() -> void:
	marcou.emit("alto")
	_clarear(1.6)
	await _esperar(1.0)
	_camera.mover(_lado, 6.0)
	await _esperar(1.6)
	await santo.ir_ate(X_DO_COMECO, 1.6)
	await _esperar(1.2)


# A rua


func _rua() -> void:
	parte = Parte.RUA
	marcou.emit("rua")
	_cercar(X_DO_COMECO - 3.0, X_DO_FIM_DA_RUA)
	santo.dar_controle()
	_mostrar_objetivo("buscar", "direita")
	await _regra_da_padeira()
	_abrir_caminhos()
	while not tem_pao or santo.global_position.x < X_DA_SAIDA or not _de_maos_livres():
		await get_tree().process_frame


func _de_maos_livres() -> bool:
	return not _ocupado and _jarro == null and _saco == null


## Mostra o objetivo por alguns segundos. O último volta a aparecer se o jogador ficar perdido.
func _mostrar_objetivo(dica: String, acao := "") -> void:
	if dica != "falta_o_pao":
		_objetivo = dica
	_sem_novidade = 0.0
	painel.mostrar("objetivo", acao, FalasMercado.DICAS[dica])
	var este := FalasMercado.DICAS[dica]
	await _esperar(4.0 if dica == "falta_o_pao" else 7.0)
	if painel.mostra(este):
		painel.esconder()


## Tira o controle para uma conversa que importa.
func _parar_o_jogo() -> void:
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_sem_novidade = 0.0
	povo.abrir_espaco(santo.global_position.x - 2.6, santo.global_position.x + 3.3)


func _voltar_ao_jogo() -> void:
	santo.boneco.olhar(null)
	_virar_o_corpo(0.0, 0.4)
	_camera.mover(_lado, 1.3)
	await _esperar(0.5)
	povo.voltar_ao_normal()
	_ocupado = false
	_interacoes.pausado = false
	if parte == Parte.RUA:
		santo.dar_controle()


## Vira o corpo (e não só a cabeça) para quem está atrás da linha dele. 1 = de costas para a câmera.
func _virar_o_corpo(quanto: float, duracao := 0.5, passo := 0.0) -> void:
	santo.direcao = 1.0 if quanto > 0.0 else santo.direcao
	var virar := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	virar.tween_property(santo.boneco, "rotation:y", lerpf(-PI / 2, 0.0, quanto), duracao)
	virar.tween_property(santo.boneco, "position:z", -passo, duracao)
	await virar.finished


## Conversa curta e opcional: a pessoa fala, e o jogador pode ir embora no meio.
func _conversar(quem: Cidadao, id: String) -> void:
	pontos[id].ativa = false
	_interacoes.pausado = true
	_ocupado = true
	_sem_novidade = 0.0
	quem.olhar(santo.boneco)
	santo.boneco.olhar(quem)
	await _falar(quem, id, 0.2, true)
	quem.olhar(null)
	santo.boneco.olhar(null)
	ouvidas.append(id)
	marcou.emit("ouviu_" + id)
	_interacoes.pausado = false
	_ocupado = false


## Passa um objeto de um lugar para outro, em arco curto.
func _passar(objeto: Node3D, destino: Node3D, duracao := 0.5, onde := Vector3.ZERO) -> void:
	objeto.reparent(destino)
	var andar := objeto.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	andar.tween_property(objeto, "position", onde, duracao)
	andar.tween_property(objeto, "rotation", Vector3.ZERO, duracao)
	await andar.finished


func _regra_da_padeira() -> void:
	while santo.global_position.x < X_NA_PADARIA - 1.4 or _ocupado:
		await get_tree().process_frame
	_parar_o_jogo()
	marcou.emit("padaria")
	_camera.mover($Tomadas/Padaria, 1.8)
	padeira.olhar(santo.boneco)
	await santo.ir_ate(X_NA_PADARIA, 1.8)
	santo.boneco.olhar(padeira)
	await _virar_o_corpo(0.55)
	padeira.estender_braco(1.0, 0.5)
	await _esperar(0.3)
	_comecar_fala(padeira, "um_grao", true)
	await _esperar(0.6)
	padeira.estender_braco(0.0, 0.4)
	padeira.tocar(func() -> Vector3: return $Altares/Padaria.ponto_do_fogo(), 0.5)
	santo.boneco.olhar($Altares/Padaria.ponto_do_fogo())
	await _esperar(legenda.duracao(_texto_da_fala("um_grao")) - 0.6)
	_terminar_fala()
	padeira.soltar(0.5)
	await _esperar(0.7)
	santo.boneco.olhar(padeira)
	await _falar(santo.boneco, "esquecer", 0.6, true)
	padeira.mudar_humor(0.7, 0.6)
	await _falar(padeira, "eu_nao", 0.7, true)
	padeira.olhar(null)
	await _voltar_ao_jogo()


func _abrir_caminhos() -> void:
	_mostrar_objetivo("sem_queimar")
	pontos["veterano"].ativa = true
	_veterano_escuta()
	_trabalho_da_padeira()
	_mulher_na_fonte()


## O primeiro pão libera a saída. Os outros caminhos continuam abertos.
func _ganhar_pao(caminho: String, pao: Node3D) -> void:
	await _por_pao_na_mao(pao)
	tem_pao = true
	caminhos.append(caminho)
	marcou.emit("pao_" + caminho)
	_cercar(X_DO_COMECO - 3.0, X_DO_FIM_DA_RUA + 6.0)


func _por_pao_na_mao(pao: Node3D) -> void:
	_paes.append(pao)
	var onde := Vector3(0, -0.03 + 0.09 * (_paes.size() - 1), -0.03)
	if pao.is_inside_tree():
		await _passar(pao, _mao_do_pao, 0.5, onde)
	else:
		_mao_do_pao.add_child(pao)
		pao.position = onde


## Um pão novo nas mãos de alguém. Pela metade, é o que a pessoa tinha para si.
func _pao_de(quem: Cidadao, metade := false) -> Node3D:
	var pao := Adereco.pao()
	if metade:
		pao.scale = Vector3(0.55, 1.0, 1.0)
	quem.nas_maos().add_child(pao)
	quem.posar_para({"segurando": 1.0}, 0.4)
	return pao


# Primeiro caminho: a fonte


## Ela é mandada embora sem água na frente do jogador, e senta com o jarro vazio.
func _mulher_na_fonte() -> void:
	while santo.global_position.x < X_ONDE_VE_A_FILA:
		await get_tree().process_frame
	marcou.emit("recusa")
	await fila.recusar(BANCO_DA_MULHER)
	pontos["jarro"].ativa = true
	marcou.emit("mulher_sentada")


func _pegar_o_jarro() -> void:
	pontos["jarro"].ativa = false
	_parar_o_jogo()
	await santo.ir_ate(Mercado.X_DO_BANCO_DA_MULHER - 0.15, 1.6)
	mulher.olhar(santo.boneco)
	santo.boneco.olhar(mulher)
	await _virar_o_corpo(0.9, 0.5, 0.4)
	await _esperar(0.4)
	santo.boneco.posar_para({"segurando": 1.0}, 0.45)
	await _esperar(0.3)
	_jarro = fila.jarro_da_mulher
	_mao_do_pao.visible = false
	await _passar(_jarro, santo.boneco.nas_maos(), 0.5, Vector3(0, -0.16, 0))
	mulher.posar_para({"segurando": 0.0}, 0.5)
	mulher.mudar_humor(0.3, 0.8)
	_estilo.velocidade = COM_JARRO
	_travar(["cima", "baixo"])
	_interacoes.so_estas = [pontos["vigia"], pontos["bica"], pontos["agua"]]
	pontos["vigia"].ativa = fila.guardada
	pontos["bica"].ativa = not fila.guardada
	_liberar_sacos()
	marcou.emit("jarro")
	await _voltar_ao_jogo()
	_mostrar_objetivo("jarro_vazio")


func _dispensar_o_vigia() -> void:
	pontos["vigia"].ativa = false
	_parar_o_jogo()
	santo.boneco.olhar(vigia)
	await _virar_o_corpo(0.55)
	await fila.dispensar(santo.boneco)
	marcou.emit("vigia_dispensado")
	pontos["bica"].ativa = true
	await _voltar_ao_jogo()


func _encher_o_jarro() -> void:
	pontos["bica"].ativa = false
	_parar_o_jogo()
	await santo.ir_ate(X_DA_BICA, 1.2)
	await _virar_o_corpo(1.0, 0.4, 0.5)
	santo.boneco.posar_para({"inclinacao": -28.0}, 0.4)
	_som("mercado_encher", -6.0)
	await _esperar(1.7)
	Adereco.encher(_jarro)
	await santo.boneco.posar_para({"inclinacao": 0.0}, 0.4)
	pontos["agua"].ativa = true
	marcou.emit("jarro_cheio")
	await _voltar_ao_jogo()
	_mostrar_objetivo("jarro_cheio")


func _entregar_a_agua() -> void:
	pontos["agua"].ativa = false
	_parar_o_jogo()
	_camera.mover($Tomadas/Mulher, 1.6)
	await santo.ir_ate(Mercado.X_DO_BANCO_DA_MULHER - 0.15, 1.6)
	mulher.olhar(santo.boneco)
	santo.boneco.olhar(mulher)
	await _virar_o_corpo(0.9, 0.5, 0.4)
	mulher.posar_para({"segurando": 1.0}, 0.4)
	await _passar(_jarro, mulher.nas_maos(), 0.6, Vector3(0, -0.16, 0))
	_jarro = null
	santo.boneco.posar_para({"segurando": 0.0}, 0.5)
	_mao_do_pao.visible = true
	_estilo.velocidade = ANDANDO
	_travar([])
	_interacoes.so_estas = []
	await _esperar(0.7)
	await _falar(mulher, "por_que", 0.7, true)
	await _falar(santo.boneco, "sede", 0.9, true)
	mulher.mudar_humor(0.0, 0.8)
	# Ela põe o jarro no banco e reparte o pão que tinha.
	await _passar(mulher.nas_maos().get_child(0), mulher, 0.5, Vector3(0.48, 0.5, 0.05))
	var pao := _pao_de(mulher, true)
	await _esperar(0.7)
	await _ganhar_pao("fonte", pao)
	mulher.posar_para({"segurando": 0.0}, 0.5)
	await _esperar(0.6)
	mulher.olhar(null)
	_liberar_sacos()
	await _voltar_ao_jogo()
	_mostrar_objetivo("levar", "direita")


# Segundo caminho: o depósito


## A padeira vai descarregar a carroça sozinha e não dá conta: é o convite, sem palavra nenhuma.
func _trabalho_da_padeira() -> void:
	await _esperar(1.5)
	povo.bancas[1].aberta = false
	var ao_lado := Vector3(Mercado.X_DA_CARROCA - 1.3, 0, -1.55)
	padeira.ir([Vector3(17.45, 0, -4.1), Vector3(17.45, 0, -0.75), Vector3(ao_lado.x, 0, -0.75), ao_lado] as Array[Vector3], 1.7, ao_lado + Vector3.RIGHT)
	await padeira.chegou
	_liberar_sacos()
	while not _padeira_ajudada:
		await padeira.posar_para({"inclinacao": -30.0, "segurando": 1.0}, 0.6)
		await _esperar(0.8)
		await padeira.posar_para({"inclinacao": 6.0, "segurando": 0.0}, 0.5)
		await padeira.tocar(func() -> Vector3: return padeira.posicao_do_rosto() + Vector3(0.05, 0.08, 0.12), 0.4)
		await _esperar(0.7)
		padeira.soltar(0.4)
		await padeira.posar_para({"inclinacao": 0.0}, 0.4)
		await _esperar(1.2)
	await _esperar(1.0)
	for i in SACOS_DA_PADEIRA:
		await _padeira_leva_um()
	while sacos_no_deposito < SACOS:
		await get_tree().process_frame
	# Ela paga com pão. Não é compra: ninguém precisa queimar nada.
	padeira.ir([Vector3(Mercado.X_DO_DEPOSITO - 1.2, 0, -0.95)] as Array[Vector3], 1.4, Vector3(Mercado.X_DO_DEPOSITO - 1.2, 0, 3))
	await padeira.chegou
	_pao_de(padeira)
	padeira.olhar(santo.boneco)
	pontos["padeira"].ativa = true
	marcou.emit("deposito_cheio")


func _padeira_leva_um() -> void:
	_da_padeira -= 1
	var saco: Node3D = _sacos.pop_back()
	await _passar(saco, padeira.nas_maos(), 0.5)
	padeira.posar_para({"segurando": 1.0, "inclinacao": 8.0}, 0.2)
	var x := Mercado.X_DO_DEPOSITO + 0.75
	padeira.ir([Vector3(padeira.position.x, 0, -0.75), Vector3(x, 0, -0.75)] as Array[Vector3], 1.35, Vector3(x - 0.5, 0, -1.6))
	await padeira.chegou
	await _esperar(0.3)
	padeira.posar_para({"segurando": 0.0, "inclinacao": 0.0}, 0.4)
	await _guardar_saco(saco)
	var ao_lado := Vector3(Mercado.X_DA_CARROCA - 1.3, 0, -1.55)
	padeira.ir([Vector3(ao_lado.x, 0, -0.75), ao_lado] as Array[Vector3], 1.7, ao_lado + Vector3.RIGHT)
	await padeira.chegou


func _guardar_saco(saco: Node3D) -> void:
	var i := sacos_no_deposito
	sacos_no_deposito += 1
	await _passar(saco, self, 0.45, Vector3(Mercado.X_DO_DEPOSITO - 0.5 + 0.48 * (i % 3) + (0.24 if i >= 3 else 0.0), 0.1 + (0.23 if i >= 3 else 0.0), -1.45))
	Impacto.som("queda", -12.0)
	marcou.emit("saco")


## Dá para carregar um saco quando ainda há algum para o jogador e as mãos estão livres.
func _liberar_sacos() -> void:
	pontos["carroca"].ativa = _jarro == null and _saco == null and _sacos.size() > _da_padeira and padeira.position.x > 20.0


func _pegar_um_saco() -> void:
	pontos["carroca"].ativa = false
	_parar_o_jogo()
	_saco = _sacos.pop_back()
	await _virar_o_corpo(0.9, 0.3, 0.35)
	_mao_do_pao.visible = false
	santo.boneco.posar_para({"carregando": 1.0}, 0.5)
	await _passar(_saco, santo.boneco.no_ombro(), 0.55)
	_estilo.velocidade = COM_SACO
	_travar(["cima", "baixo"])
	_interacoes.so_estas = [pontos["deposito"]]
	pontos["deposito"].ativa = true
	padeira.olhar(santo.boneco)
	marcou.emit("saco_no_ombro")
	await _voltar_ao_jogo()
	if not _padeira_ajudada:
		_mostrar_objetivo("sacos", "")
	_padeira_ajudada = true
	padeira.olhar(null)


func _largar_o_saco() -> void:
	pontos["deposito"].ativa = false
	_parar_o_jogo()
	await _virar_o_corpo(0.9, 0.3, 0.3)
	santo.boneco.posar_para({"carregando": 0.0}, 0.45)
	await _guardar_saco(_saco)
	_saco = null
	_mao_do_pao.visible = true
	_estilo.velocidade = ANDANDO
	_travar([])
	_interacoes.so_estas = []
	await _voltar_ao_jogo()
	_liberar_sacos()


func _aceitar_o_pao() -> void:
	pontos["padeira"].ativa = false
	_parar_o_jogo()
	santo.boneco.olhar(padeira)
	await _virar_o_corpo(0.75)
	await _ganhar_pao("deposito", padeira.nas_maos().get_child(0))
	padeira.posar_para({"segurando": 0.0, "sorriso": 1.0}, 0.4)
	padeira.mudar_humor(0.0, 0.4)
	await _esperar(1.1)
	_padeira_volta()
	await _voltar_ao_jogo()
	_mostrar_objetivo("levar", "direita")


func _padeira_volta() -> void:
	padeira.olhar(null)
	padeira.ir([Vector3(17.45, 0, -0.75), Vector3(17.45, 0, -4.1), Vector3(15.6, 0, -4.1)] as Array[Vector3], 1.5, Vector3(15.6, 0, 0))
	await padeira.chegou
	padeira.sorriso = 0.0
	povo.bancas[1].aberta = true


# Terceiro caminho: o velho soldado


## Ele não vê, mas vira o rosto para os passos.
func _veterano_escuta() -> void:
	while pontos["veterano"].ativa:
		var perto := absf(santo.global_position.x - veterano.global_position.x) < 4.0 and santo.global_position.y < 1.0
		veterano.olhar(santo.boneco if perto else null)
		await _esperar(0.3)


func _com_o_veterano() -> void:
	pontos["veterano"].ativa = false
	_parar_o_jogo()
	_camera.mover($Tomadas/Veterano, 1.8)
	await santo.ir_ate(Mercado.X_DO_BANCO_DO_VELHO - 0.55, 1.5)
	veterano.olhar(santo.boneco)
	santo.boneco.olhar(veterano)
	await _virar_o_corpo(0.65, 0.5, 0.2)
	await _esperar(0.4)
	await _falar(veterano, "fala_baixo", 0.7, true)
	await _falar(santo.boneco, "sono", 0.3, true)
	veterano.posar_para({"sorriso": 1.0}, 0.3)
	veterano.rindo = true
	await _esperar(1.5)
	veterano.rindo = false
	# O almoço dele estava embrulhado no colo.
	var pao := _pao_de(veterano)
	await _esperar(0.9)
	await _ganhar_pao("soldado", pao)
	veterano.posar_para({"segurando": 0.0}, 0.5)
	santo.boneco.tocar(func() -> Vector3: return veterano.posicao_do_ombro(false), 0.5)
	await _esperar(1.3)
	await santo.boneco.soltar(0.5)
	veterano.olhar(null)
	await _voltar_ao_jogo()
	_mostrar_objetivo("levar", "direita")


# A saída


## Ele olha para trás. O vigia está no posto e a fila anda, como se nada tivesse acontecido.
func _saida() -> void:
	parte = Parte.SAIDA
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_cercar_nada()
	marcou.emit("saida")
	fila.voltar_o_vigia()
	povo.abrir_espaco(51.0, 60.0)
	await santo.ir_ate(X_DA_SAIDA + 2.6, 1.5)
	santo.direcao = -1.0
	santo.boneco.olhar(fila.altar.ponto_do_fogo())
	await _camera.mover($Tomadas/Fonte, 2.6)
	while not fila.guardada or vigia.andando():
		await get_tree().process_frame
	marcou.emit("vigia_de_volta")
	await fila.queimou
	marcou.emit("grao")
	await _esperar(1.6)
	# Guarda o pão no pano do manto, longe dos olhos de todos.
	_camera.mover($Tomadas/Manto, 2.2)
	santo.boneco.olhar(null)
	santo.direcao = 1.0
	await _esperar(1.5)
	await _guardar_o_pao()
	await _esperar(0.7)
	_camera.mover($Tomadas/Fim, 3.0)
	santo.ir_ate(X_DA_SAIDA + 12.0, 1.4)
	await _esperar(3.4)
	await _escurecer(1.6)


func _guardar_o_pao() -> void:
	santo.boneco.olhar(santo.boneco.posicao_do_rosto() + Vector3(1.0, -0.45, 0))
	# Primeiro traz o pão para a frente do corpo, com as duas mãos.
	santo.boneco.posar_para({"segurando": 1.0}, 0.5)
	for i in _paes.size():
		_passar(_paes[i], santo.boneco.nas_maos(), 0.5, Vector3(0, 0.08 * i, 0))
	await _esperar(1.3)
	santo.boneco.posar_para({"segurando": 0.0}, 0.6)
	for pao in _paes:
		pao.reparent(_pano)
		var andar := pao.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		andar.tween_property(pao, "position", Vector3(-0.02, 0.0, 0.0), 0.8)
		andar.tween_property(pao, "rotation", Vector3(0, 0, PI / 2), 0.8)
	santo.boneco.tocar(func() -> Vector3: return _pano.global_position, 0.7)
	await _esperar(1.3)
	for pao in _paes:
		pao.visible = false
	# O pano deixa de estar vazio.
	create_tween().tween_property(_pano, "scale", Vector3(2.8, 0.95, 1.0), 0.4)
	marcou.emit("pao_guardado")
	await _esperar(0.5)
	await santo.boneco.soltar(0.6)
	santo.boneco.olhar(null)
