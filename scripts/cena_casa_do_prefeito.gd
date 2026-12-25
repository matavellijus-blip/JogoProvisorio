class_name CenaCasaDoPrefeito
extends CenaDeExploracao
## Cena S2B da fase de São Sebastião: "A casa do prefeito". Cromácio quer comprar a cura, e Sebastião não vende.
## O jogador anda com ele pela galeria dos deuses, derruba as estátuas com Tibúrcio e segura, no pátio, a
## patrulha que ouviu o barulho. Na Paixão (47 a 60) estão a gota, o debate e os ídolos quebrados.
## Segurar Enter pula para a parte seguinte.

enum Parte { CONVERSA, GALERIA, CULPA, QUEDA, LUTA, FIM }

const PASSO_DO_PREFEITO := 0.72
const PASSO_NA_CASA := 3.4
## Em cada parada, as falas que se abrem diante da estátua.
const PARADAS: Array[Dictionary] = [
	{"estatua": "Marte", "falas": ["mil_anos", "saqueada"]},
	{"estatua": "Jupiter", "falas": ["meu_pai", "o_que_segurava", "nao_fala_assim", "todo_mundo_usa"]},
	{"estatua": "Apolo", "falas": ["me_cure", "nao_e_troca", "tudo_e_troca", "ja_estava_bom", "um_a_mais", "jarro_sujo"]},
]
## As que o jogador derruba. A do pai é de Cromácio.
const DO_JOGADOR: Array[String] = ["Marte", "Apolo", "Mercurio", "Baco", "Ceres", "Hercules"]
const X_DA_PORTA := CasaDeCromacio.X_DA_SALA + 0.4
## Daqui para a esquerda, o portão cede.
const X_DA_PATRULHA := 10.2
const X_DA_LUTA := 9.4
const Z_DE_QUEM_ANDA := -0.62
const ALCANCE_DO_ABRIGO := 0.95
const CURA_ENTRE_ONDAS := 45

## Parte em que a cena começa. Volta a zero depois de usada, para o R recomeçar do início.
static var comecar_em := Parte.CONVERSA

var parte := Parte.CONVERSA
var derrotas := 0
## Quantas estátuas o jogador já derrubou.
var derrubadas := 0
## Quantas vezes os pedaços fecharam uma passagem.
var passagens_fechadas := 0
var segurada: Estatua
var estatuas: Dictionary[String, Estatua] = {}
var guardas: Array[Inimigo] = []

var _estilo: EstiloSanto
var _bengala: Bengala
var _acompanhando := false
var _tiburcio_livre := false
var _tempo_do_tiburcio := 0.0
var _conversando := false
var _segurou_a_segunda := false
var _derrotado := false
var _abrigos: Array[Interacao] = []
var _avisou_tonto := 0
var _tontos: Array[Inimigo] = []
var _saida: StaticBody3D

@onready var cromacio: Cidadao = $Cromacio
@onready var tiburcio: Cidadao = $Tiburcio
@onready var tranquilino: Cidadao = $Tranquilino
@onready var _portao: Porta = $Portao
@onready var _barras: Control = $Tela/Barras
@onready var _vida: ColorRect = $Tela/Barras/Vida/Valor
@onready var _folego: ColorRect = $Tela/Barras/Folego/Valor


# Preparação


## Antes de os corpos serem montados: a cara e as armas de cada guarda da patrulha.
func _enter_tree() -> void:
	($Sebastiao/Visual/Boneco as Combatente).modelo = load(TurmaRecrutas.MODELOS % "sebastiao_oficial")
	var numero := 70
	for guarda: Inimigo in $Patrulha.get_children():
		var corpo := guarda.get_node("Visual/Boneco") as Combatente
		TurmaRecrutas.dar_rosto(corpo, numero)
		TurmaRecrutas.dar_corpo(corpo, numero)
		numero += 1
		corpo.cor_roupa = Color(0.84, 0.81, 0.74)
		corpo.manto = true
		corpo.cor_manto = Color(0.5, 0.39, 0.2)
		corpo.gorro = true
		corpo.tamanho_escudo = 1.0
		corpo.cor_escudo = Color(0.5, 0.2, 0.17)
		var lanceiro := (guarda.estilo.golpes[0] as GolpeInimigo).lanca
		corpo.arma = Combatente.Arma.LANCA if lanceiro else Combatente.Arma.ACO
		corpo.escudo = not lanceiro


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _preparar() -> void:
	parte = comecar_em
	comecar_em = Parte.CONVERSA
	_estilo = santo.estilo.duplicate()
	santo.trocar_estilo(_estilo)
	santo.collision_mask |= CAMADA_DAS_CERCAS
	santo.tirar_controle()
	santo.boneco.mostrar_arma(false)
	santo.boneco.mostrar_escudo(false)
	santo.boneco.vestir_manto(true)
	santo.morreu.connect(_ao_ser_derrotado)
	_travar([])
	_costurar_o_pano().visible = false
	_preparar_o_ar()
	_barras.visible = false
	for estatua: Estatua in $Estatuas.get_children():
		estatuas[String(estatua.name)] = estatua
		estatua.tombou.connect(_ao_tombar.bind(estatua))
		estatua.quebrou.connect(_ao_quebrar.bind(estatua))
	for guarda: Inimigo in $Patrulha.get_children():
		guardas.append(guarda)
		guarda.visible = false
		guarda.set_physics_process(false)
		guarda.caiu.connect(_ao_cair_guarda.bind(guarda))
	_bengala = Bengala.new()
	_bengala.dono = cromacio
	add_child(_bengala)
	_bengala.bateu.connect(func() -> void: _som("prefeito_bengala", -13.0))
	_criar_pontos()
	_arrumar_para_a_parte()
	_lado.call("centralizar")
	_camera.enquadrar($Tomadas/Deuses if parte == Parte.CONVERSA else _lado)
	_camera.make_current()


## Pó no luar do pátio e na luz das lamparinas.
func _preparar_o_ar() -> void:
	Impacto.detalhado = true
	for lugar: Array in [[Vector3(14, 4, 4.5), Vector3(7.5, 2.0, -0.4), 150], [Vector3(9, 3.6, 4.4), Vector3(19.5, 1.9, -1.2), 110], [Vector3(18, 3.6, 4), Vector3(33.5, 1.9, -0.7), 200]]:
		var po := ParticulasDeLuta.po_no_ar(lugar[0], lugar[2])
		po.position = lugar[1]
		add_child(po)


func _criar_pontos() -> void:
	for i in PARADAS.size():
		var x := estatuas[PARADAS[i]["estatua"]].position.x
		_ponto("parada_%d" % i, _marca(x - 0.5), "parar", _abrir_conversa.bind(i), false).altura = 2.3
	for nome in DO_JOGADOR:
		var ponto := _ponto(nome, estatuas[nome], "agarrar", _segurar_estatua.bind(estatuas[nome]), false)
		ponto.alcance = 0.95
		_subir_aviso(ponto, 3.15)
	_ponto("escudo", estatuas["Marte"], "escudo", _pegar_escudo, false).alcance = 1.2
	for nome: String in ["Baco", "Ceres", "Hercules"]:
		var abrigo := _ponto("abrigo_" + nome, estatuas[nome], "abrigo", Callable(), false)
		abrigo.acao = "cima"
		abrigo.alcance = ALCANCE_DO_ABRIGO
		_abrigos.append(abrigo)


## O aviso fica em cima da cabeça da estátua, e não no meio dela.
func _subir_aviso(ponto: Interacao, altura: float) -> void:
	for filho in ponto.get_children():
		(filho as Node3D).position.y += altura - ponto.altura
	ponto.altura = altura


## Põe cada um no lugar em que estaria se o jogador tivesse chegado aqui jogando.
func _arrumar_para_a_parte() -> void:
	santo.reaparecer(Vector3([12.6, X_DA_PORTA + 2.4, 34.6, 34.4, 34.8, X_DA_LUTA][parte], 0.02, 0))
	cromacio.inclinacao = -8.0
	cromacio.sentado = 1.0 if parte == Parte.CONVERSA else 0.0
	match parte:
		Parte.CONVERSA:
			_por(cromacio, CasaDeCromacio.X_DA_CADEIRA, -2.0, PI)
			_por(tiburcio, 21.55, -1.75, PI)
			_por(tranquilino, 18.55, -1.15, -PI / 2)
		Parte.GALERIA:
			_por(cromacio, CasaDeCromacio.X_DA_CADEIRA, -1.45, -PI / 2)
			_por(tiburcio, 21.55, -1.75, -PI / 2)
			_por(tranquilino, 19.0, -1.0, -PI / 2)
		Parte.CULPA:
			_por(cromacio, 36.1, Z_DE_QUEM_ANDA, PI / 2)
			_por(tiburcio, 37.1, -0.8, PI / 2)
			_por(tranquilino, 33.6, -0.8, -PI / 2)
	if parte in [Parte.QUEDA, Parte.LUTA, Parte.FIM]:
		_sentar_no_banco()
		_por(tranquilino, 34.3, -1.9, PI)
		_por(tiburcio, 32.3, -0.75, -PI / 2)
		estatuas["Jupiter"].ja_quebrada(-1)
	if parte in [Parte.LUTA, Parte.FIM]:
		derrubadas = DO_JOGADOR.size()
		for nome in DO_JOGADOR:
			estatuas[nome].ja_quebrada(-estatuas[nome].passagem if estatuas[nome].passagem != 0 else 1)
		cromacio.sentado = 0.0
	if parte == Parte.FIM:
		estatuas["Marte"].escudo.visible = false
		_armar(true)
		_bengala.largar(Vector3(34.6, 0, -0.9))
		cromacio.soltar(0.01)
	else:
		_bengala.segurar(0.01)


func _por(quem: Cidadao, x: float, z: float, giro: float) -> void:
	quem.position = Vector3(x, 0, z)
	quem.rotation.y = giro


func _sentar_no_banco() -> void:
	_por(cromacio, CasaDeCromacio.X_DO_BANCO, -2.4, PI)
	cromacio.sentado = 1.0


func _armar(sim: bool) -> void:
	santo.boneco.cobrir_rosto(sim)
	santo.boneco.mostrar_escudo(sim)


# Ajuda


func _texto_da_fala(id: String) -> Dictionary:
	return FalasCasaDoPrefeito.FALAS[id]


func _dica(id: String) -> Dictionary:
	return FalasCasaDoPrefeito.DICAS[id]


func _pode_jogar() -> bool:
	return parte in [Parte.GALERIA, Parte.QUEDA, Parte.LUTA]


func _process(delta: float) -> void:
	_vida.scale.x = maxf(float(santo.vida) / santo.estilo.vida, 0.0)
	_folego.scale.x = maxf(santo.folego / santo.estilo.folego, 0.0)
	if _acompanhando:
		_medir_o_passo()
	if _tiburcio_livre:
		_tiburcio_acompanha(delta)


func _physics_process(delta: float) -> void:
	if parte == Parte.LUTA:
		_abrigar(delta)
		_vigiar_tontos()


## Vai para a parte seguinte; na última, termina a cena.
func pular() -> void:
	if parte == Parte.FIM:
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
	_ambiente("prefeito_noite", -26.0)
	if inicio > Parte.CONVERSA:
		_clarear(0.4)
	if inicio <= Parte.CONVERSA:
		await _conversa()
	if inicio <= Parte.GALERIA:
		await _galeria()
	if inicio <= Parte.CULPA:
		await _culpa()
	if inicio <= Parte.QUEDA:
		await _queda()
	if inicio <= Parte.LUTA:
		await _luta()
	await _final()
	pular()


# A conversa


func _conversa() -> void:
	marcou.emit("conversa")
	cromacio.olhar(tranquilino)
	tiburcio.olhar(tranquilino)
	tranquilino.olhar(cromacio)
	_clarear(2.2)
	_camera.mover($Tomadas/DeusesDepois, 6.0)
	await _esperar(5.2)
	_camera.enquadrar($Tomadas/Sala)
	await _esperar(1.6)
	await _falar(cromacio, "acabaram", 0.4)
	await _camera.mover($Tomadas/Tranquilino, 1.6)
	await _falar(tranquilino, "nao_queimo", 0.3)
	_camera.mover($Tomadas/Cromacio, 1.4)
	# Ele espera a risada, que não vem. Então repara nas pernas do outro.
	await _esperar(2.2)
	cromacio.olhar(tranquilino.global_position + Vector3(0, 0.35, 0))
	await _esperar(0.7)
	_camera.mover($Tomadas/Pernas, 1.3)
	await _esperar(0.9)
	marcou.emit("pernas")
	tranquilino.ir([tranquilino.position + Vector3(0.45, 0, 0.0)] as Array[Vector3], 0.7, cromacio.position)
	await _esperar(1.9)
	cromacio.olhar(tranquilino)
	cromacio.posar_para({"inclinacao": -16.0}, 0.8)
	await _camera.mover($Tomadas/Cromacio, 1.3)
	await _falar(cromacio, "andando", 0.4)
	await _camera.mover($Tomadas/Tranquilino, 1.0)
	await _falar(tranquilino, "nenhum", 0.4)
	santo.ir_ate(X_DA_PORTA, 1.5)
	await _camera.mover($Tomadas/Cromacio, 1.0)
	await _falar(cromacio, "tudo_se_compra", 0.2)
	cromacio.posar_para({"inclinacao": -8.0}, 0.6)
	santo.boneco.olhar(cromacio)
	await _camera.mover($Tomadas/NaPorta, 0.9)
	await _falar(santo.boneco, "nao_a_venda", 0.5)
	for quem: Cidadao in [cromacio, tiburcio, tranquilino]:
		quem.olhar(santo.boneco)
	tiburcio.ir([Vector3(21.3, 0, -1.2)] as Array[Vector3], 1.6, santo.global_position)
	await _camera.mover($Tomadas/Cromacio, 1.0)
	await _falar(cromacio, "oficial", 0.4)
	await _camera.mover($Tomadas/NaPorta, 0.8)
	await _falar(santo.boneco, "devia", 0.3)
	# Ninguém chama.
	_camera.mover($Tomadas/Sala, 3.0)
	await _esperar(1.2)
	tiburcio.olhar(cromacio)
	await _esperar(2.4)
	marcou.emit("ninguem_chama")
	await cromacio.levantar(1.3)
	cromacio.ir([Vector3(CasaDeCromacio.X_DA_CADEIRA, 0, -1.45)] as Array[Vector3], 0.5, Vector3(26, 0, -0.6))
	await _esperar(1.4)
	tiburcio.olhar(null)
	tranquilino.olhar(null)


# A galeria


func _galeria() -> void:
	parte = Parte.GALERIA
	marcou.emit("galeria")
	cromacio.sentado = 0.0
	cromacio.olhar(null)
	santo.boneco.olhar(null)
	_ocupado = false
	_interacoes.pausado = false
	_cercar(X_DA_PORTA - 0.3, 41.5)
	_estilo.velocidade = 1.7
	santo.dar_controle()
	_camera.mover(_lado, 2.4)
	_mostrar_objetivo("acompanhar", "direita", 7.0)
	for i in PARADAS.size():
		await _andar_ate_a_parada(i)
		pontos["parada_%d" % i].ativa = true
		while pontos["parada_%d" % i].ativa or _ocupado:
			await get_tree().process_frame


## Cromácio vai na frente. Se o jogador fica para trás, ele para e espera.
func _andar_ate_a_parada(i: int) -> void:
	var x := estatuas[PARADAS[i]["estatua"]].position.x + 0.62
	var caminho: Array[Vector3] = []
	if i == 0:
		caminho.append(Vector3(23.0, 0, Z_DE_QUEM_ANDA))
	caminho.append(Vector3(x, 0, Z_DE_QUEM_ANDA))
	cromacio.ir(caminho, PASSO_DO_PREFEITO, Vector3(x - 0.6, 0, -3))
	# Os outros dois vão junto, um de cada lado dele.
	var saida: Array[Vector3] = []
	if i == 0:
		saida.append(Vector3(22.6, 0, -0.8))
	var a_direita := saida.duplicate()
	a_direita.append(Vector3(x + 1.0, 0, -0.8))
	tiburcio.ir(a_direita, PASSO_DO_PREFEITO + 0.12, Vector3(x - 0.6, 0, -1.5))
	var a_esquerda := saida.duplicate()
	a_esquerda.append(Vector3(x - 2.3, 0, -0.8))
	tranquilino.ir(a_esquerda, PASSO_DO_PREFEITO + 0.05, Vector3(x, 0, -1.2))
	_acompanhando = true
	while cromacio.andando():
		var falta := cromacio.global_position.x - santo.global_position.x
		cromacio.pressa = 0.0 if falta > 4.2 else 1.0
		cromacio.olhar(santo.boneco if falta > 4.2 else null)
		await get_tree().process_frame
	_acompanhando = false
	cromacio.pressa = 1.0
	_estilo.velocidade = 1.7
	cromacio.olhar(estatuas[PARADAS[i]["estatua"]].global_position + Vector3(0, 2.3, 0))


## Ao lado de Cromácio, ninguém anda mais depressa do que ele.
func _medir_o_passo() -> void:
	var falta := cromacio.global_position.x - santo.global_position.x
	var alvo := lerpf(PASSO_DO_PREFEITO * 0.25, 1.9, clampf((falta - 0.2) / 2.2, 0.0, 1.0))
	if falta > 0.6 and falta < 1.4:
		alvo = PASSO_DO_PREFEITO
	_estilo.velocidade = move_toward(_estilo.velocidade, alvo, 1.5 * get_process_delta_time())


func _abrir_conversa(i: int) -> void:
	_parar_o_jogo()
	var estatua := estatuas[PARADAS[i]["estatua"]]
	_camera.mover($Tomadas.get_node("Parada%d" % i), 1.8)
	await santo.ir_ate(estatua.position.x - 0.62, 1.4)
	santo.direcao = 1.0
	santo.boneco.olhar(estatua.global_position + Vector3(0, 2.3, 0))
	await _virar_o_corpo(0.65)
	await _esperar(0.5)
	cromacio.olhar(santo.boneco)
	var falas: Array = PARADAS[i]["falas"]
	for id: String in falas:
		await _dizer_na_galeria(id, estatua)
	marcou.emit("parada_%d" % i)
	pontos["parada_%d" % i].ativa = false
	if i + 1 < PARADAS.size():
		await _voltar_ao_jogo()
	else:
		_ocupado = false


## Quem fala e os gestos de cada fala da galeria.
func _dizer_na_galeria(id: String, estatua: Estatua) -> void:
	var quem: Boneco = {"Sebastião": santo.boneco, "Cromácio": cromacio, "Tibúrcio": tiburcio}[_texto_da_fala(id)["quem_pt"]]
	match id:
		"meu_pai":
			cromacio.olhar(estatua.ponto_do_pe())
			santo.boneco.olhar(estatua.ponto_do_pe())
			_camera.mover($Tomadas/Pe, 2.4)
		"o_que_segurava":
			# Sebastião não responde logo.
			await _esperar(1.6)
			cromacio.olhar(santo.boneco)
			santo.boneco.olhar(cromacio)
			_camera.mover($Tomadas/Parada1, 1.6)
		"nao_fala_assim":
			tiburcio.ir([tiburcio.position + Vector3(-0.35, 0, 0.1)] as Array[Vector3], 1.4, santo.global_position)
			tiburcio.olhar(santo.boneco)
			tiburcio.mudar_humor(-1.0, 0.2)
			tiburcio.estender_braco(0.9, 0.3)
		"todo_mundo_usa":
			tiburcio.estender_braco(0.0, 0.5)
			tiburcio.mudar_humor(-0.3, 1.0)
			cromacio.olhar(tiburcio)
		"me_cure", "um_a_mais":
			cromacio.olhar(santo.boneco)
			santo.boneco.olhar(cromacio)
	await _falar(quem, id, 0.35, true)


# O que ele não queria dizer


func _culpa() -> void:
	parte = Parte.CULPA
	marcou.emit("culpa")
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_cercar_nada()
	santo.boneco.olhar(cromacio)
	_camera.mover($Tomadas/Banco, 2.6)
	cromacio.olhar(null)
	cromacio.ir([Vector3(34.4, 0, -0.7), Vector3(CasaDeCromacio.X_DO_BANCO, 0, -1.75)] as Array[Vector3], 0.95, Vector3(CasaDeCromacio.X_DO_BANCO, 0, 3))
	tiburcio.ir([Vector3(34.6, 0, -0.9), Vector3(34.45, 0, -1.7)] as Array[Vector3], 1.0, Vector3(33.2, 0, -2.2))
	tranquilino.ir([Vector3(31.9, 0, -0.75)] as Array[Vector3], 0.8, Vector3(33.2, 0, -2.2))
	_virar_o_corpo(0.0, 0.4)
	await cromacio.chegou
	await _esperar(0.5)
	await _sentar_devagar()
	santo.ir_ate(35.0, 1.2)
	# Manda o filho buscar água: aponta a garganta e depois o caminho.
	cromacio.olhar(tiburcio)
	tiburcio.olhar(cromacio)
	_bengala.encostar(Vector3(CasaDeCromacio.X_DO_BANCO - 0.42, 0, -1.95))
	await cromacio.tocar(func() -> Vector3: return cromacio.posicao_do_rosto() + cromacio.global_basis * Vector3(0.0, -0.13, -0.1), 0.5)
	await _esperar(0.7)
	_bengala.segurar(0.5)
	await _esperar(0.4)
	tiburcio.olhar(santo.boneco)
	await _esperar(0.8)
	marcou.emit("agua")
	tiburcio.olhar(null)
	tiburcio.ir([Vector3(34.4, 0, -0.75), Vector3(24.4, 0, -0.5), Vector3(21.0, 0, -0.7)] as Array[Vector3], 2.1)
	cromacio.olhar(tiburcio)
	await _esperar(2.0)
	santo.boneco.olhar(cromacio)
	await _virar_o_corpo(0.0, 0.3)
	santo.direcao = -1.0
	await _esperar(1.6)
	# Só fala quando Tibúrcio sai.
	cromacio.olhar(cromacio.posicao_do_rosto() + Vector3(0, -0.8, 1.0))
	await _camera.mover($Tomadas/Confissao, 2.4)
	await _falar(cromacio, "quantos_condenei", 0.5)
	cromacio.olhar(santo.boneco)
	await _camera.mover($Tomadas/Resposta, 1.2)
	await _falar(santo.boneco, "sei", 0.6)
	await _camera.mover($Tomadas/Confissao, 1.2)
	cromacio.mudar_humor(1.0, 1.5)
	await _falar(cromacio, "inocente", 0.7)
	await _camera.mover($Tomadas/Resposta, 1.4)
	await _falar(santo.boneco, "entendo", 0.6)
	await _camera.mover($Tomadas/Confissao, 1.2)
	await _falar(cromacio, "como_dorme", 0.3)
	await _camera.mover($Tomadas/Resposta, 1.0)
	await _falar(santo.boneco, "mal", 0.4)
	# Um silêncio longo.
	cromacio.olhar(cromacio.posicao_do_rosto() + Vector3(0, -0.9, 0.9))
	await _camera.mover($Tomadas/Banco, 3.4)
	await _esperar(1.4)
	marcou.emit("silencio")
	cromacio.olhar(santo.boneco)
	await _camera.mover($Tomadas/Confissao, 1.6)
	await _falar(cromacio, "perdoa", 0.5)
	await _camera.mover($Tomadas/Resposta, 1.0)
	await _falar(santo.boneco, "martelo", 0.7)
	await _camera.mover($Tomadas/Confissao, 1.0)
	await _falar(cromacio, "justica", 0.5)
	await _camera.mover($Tomadas/Resposta, 1.0)
	await _falar(santo.boneco, "ainda_bem", 0.8)
	await _camera.mover($Tomadas/Confissao, 1.2)
	await _falar(cromacio, "souber", 0.4)
	cromacio.olhar(tranquilino)
	santo.boneco.olhar(tranquilino)
	await _camera.mover($Tomadas/TranquilinoNaGaleria, 1.6)
	await _falar(tranquilino, "trinta_dias", 0.9)
	await _o_pai_dele()


func _sentar_devagar() -> void:
	var recuar := create_tween()
	recuar.tween_property(cromacio, "position:z", -2.4, 1.0)
	await cromacio.sentar(1.2)


## Tibúrcio volta com a água, e o pai está de pé diante da estátua do avô.
func _o_pai_dele() -> void:
	var estatua := estatuas["Jupiter"]
	_camera.mover($Tomadas/Avo, 3.2)
	tranquilino.ir([Vector3(32.6, 0, -0.55), Vector3(33.4, 0, -0.8)] as Array[Vector3], 1.0, Vector3(31, 0, -1.2))
	cromacio.olhar(estatua.global_position + Vector3(0, 2.4, 0))
	cromacio.levantar(1.2)
	var ir_a_frente := create_tween()
	ir_a_frente.tween_property(cromacio, "position:z", -1.85, 1.2)
	await ir_a_frente.finished
	cromacio.ir([Vector3(32.2, 0, -0.85), Vector3(31.25, 0, -0.8)] as Array[Vector3], 0.75, Vector3(31.0, 0, -3))
	santo.ir_ate(32.7, 1.2)
	var copo := Adereco.copo()
	tiburcio.palma(false).add_child(copo)
	copo.position = Vector3(0, -0.02, -0.03)
	tiburcio.position = Vector3(24.8, 0, -0.55)
	tiburcio.ir([Vector3(28.4, 0, -0.55)] as Array[Vector3], 1.7, Vector3(31, 0, -0.8))
	tiburcio.olhar(cromacio)
	await cromacio.chegou
	marcou.emit("diante_do_avo")
	await _esperar(1.3)
	cromacio.olhar(santo.boneco)
	await _falar(cromacio, "criados", 0.4)
	santo.boneco.olhar(cromacio)
	await _falar(santo.boneco, "nao_acreditaram", 0.8)
	# Ergue a bengala, e não consegue bater.
	cromacio.olhar(estatua.global_position + Vector3(0, 2.4, 0))
	await _camera.mover($Tomadas/Erguida, 1.8)
	cromacio.mudar_humor(-0.6, 0.4)
	var erguer := create_tween()
	erguer.tween_property(_bengala, "erguida", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await erguer.finished
	marcou.emit("bengala_erguida")
	await _esperar(1.7)
	cromacio.mudar_humor(1.0, 0.8)
	var baixar := create_tween()
	baixar.tween_property(_bengala, "erguida", 0.0, 1.5).set_trans(Tween.TRANS_SINE)
	await baixar.finished
	await _esperar(0.5)
	# Encosta a mão no pé de mármore, gasto de tantas mãos.
	_bengala.encostar(estatua.global_position + Vector3(0.55, 0, 0.72))
	cromacio.olhar(estatua.ponto_do_pe())
	_camera.mover($Tomadas/Pe, 2.0)
	await cromacio.tocar(estatua.ponto_do_pe, 1.2)
	marcou.emit("mao_no_pe")
	await _esperar(1.8)
	cromacio.olhar(estatua.global_position + Vector3(0, 2.5, 0))
	_camera.mover($Tomadas/Erguida, 1.8)
	await _esperar(0.8)
	await _falar(cromacio, "desculpa_pai", 1.0)
	_camera.mover($Tomadas/Tombo, 1.6)
	await cromacio.tocar(estatua.ponto_da_mao.bind(true), 0.7)
	cromacio.posar_para({"inclinacao": -20.0}, 0.5)
	await _esperar(0.4)
	estatua.derrubar(-1)
	_som("prefeito_range", -5.0)
	await _esperar(0.9)
	cromacio.soltar(0.4)
	cromacio.posar_para({"inclinacao": -8.0}, 0.8)
	tiburcio.mudar_humor(1.0, 0.2)
	await estatua.quebrou
	marcou.emit("a_do_pai_caiu")
	await _esperar(2.6)
	copo.queue_free()
	_bengala.segurar(0.6)
	await _esperar(0.8)


# A casa vazia


func _queda() -> void:
	parte = Parte.QUEDA
	marcou.emit("queda")
	painel.esconder()
	for quem: Cidadao in [cromacio, tiburcio, tranquilino]:
		quem.olhar(null)
		quem.mudar_humor(0.0, 1.0)
	if cromacio.sentado == 0.0:
		_voltar_ao_banco()
	_estilo.velocidade = PASSO_NA_CASA
	_cercar(0.9, 41.6)
	for nome in DO_JOGADOR:
		pontos[nome].ativa = true
	_tiburcio_livre = true
	await _voltar_ao_jogo()
	_contar_estatuas()
	while derrubadas < DO_JOGADOR.size() or _ocupado or _conversando:
		await get_tree().process_frame
	await _isso_e_tudo()


func _voltar_ao_banco() -> void:
	tranquilino.ir([Vector3(34.6, 0, -0.8), Vector3(34.4, 0, -1.7)] as Array[Vector3], 0.9, Vector3(33, 0, 2))
	cromacio.ir([Vector3(32.4, 0, -0.75), Vector3(CasaDeCromacio.X_DO_BANCO, 0, -1.75)] as Array[Vector3], 0.7, Vector3(CasaDeCromacio.X_DO_BANCO, 0, 3))
	await cromacio.chegou
	await _esperar(0.6)
	await _sentar_devagar()


func _contar_estatuas() -> void:
	if "derrubar" not in _narrados:
		await _mostrar_objetivo("derrubar", "", 0.0, false)
	if not narrador.contando() and derrubadas < DO_JOGADOR.size():
		painel.mostrar("objetivo", "", _dica("derrubar"), "%d / %d" % [derrubadas, DO_JOGADOR.size()])


## Tibúrcio anda atrás do jogador, do lado da parede.
func _tiburcio_acompanha(delta: float) -> void:
	_tempo_do_tiburcio -= delta
	if _tempo_do_tiburcio > 0.0 or segurada != null:
		return
	_tempo_do_tiburcio = 0.35
	var alvo := Vector3(santo.global_position.x - 1.1 * signf(santo.global_position.x - tiburcio.position.x), 0, -0.72)
	if absf(alvo.x - tiburcio.position.x) > 1.0:
		tiburcio.ir([alvo] as Array[Vector3], 3.0, santo.global_position)


func _segurar_estatua(estatua: Estatua) -> void:
	_parar_o_jogo()
	segurada = estatua
	pontos[String(estatua.name)].ativa = false
	await santo.ir_ate(estatua.position.x, 2.0)
	await _virar_o_corpo(1.0, 0.35, 0.82)
	santo.boneco.tocar(estatua.ponto_da_mao.bind(true), 0.3)
	santo.boneco.olhar(estatua.global_position + Vector3(0, 2.0, 0))
	while _conversando:
		await get_tree().process_frame
	if derrubadas >= 1 and not _segurou_a_segunda:
		_segurou_a_segunda = true
		await _falar(tiburcio, "medo", 0.3, true)
		_tiburcio_do_outro_lado(estatua)
		await _falar(santo.boneco, "segura", 0.0, true)
	else:
		_tiburcio_do_outro_lado(estatua)
	estatua.mostrar_queda(true)
	marcou.emit("segurou")
	await _balancar(estatua)
	santo.boneco.rotation.z = 0.0
	estatua.empurrao = 0.0
	santo.boneco.soltar(0.3)
	santo.boneco.olhar(null)
	tiburcio.soltar(0.3)
	tiburcio.olhar(null)
	if estatua.de_pe():
		estatua.mostrar_queda(false)
		pontos[String(estatua.name)].ativa = true
		segurada = null
		_contar_estatuas()
		await _voltar_ao_jogo()
		return
	painel.esconder()
	# Os dois se afastam enquanto ela demora a cair.
	_virar_o_corpo(1.0, 0.5, 0.0)
	if estatua.estado == Estatua.Estado.CAINDO:
		await estatua.quebrou
	await _esperar(0.7)
	derrubadas += 1
	marcou.emit("derrubou_%d" % derrubadas)
	_soltar_tiburcio(estatua)
	segurada = null
	_contar_estatuas()
	if derrubadas == 1:
		_conversar_andando()
	await _voltar_ao_jogo()


## O jogador empurra para um lado e para o outro. O botão de mexer larga a estátua.
func _balancar(estatua: Estatua) -> void:
	var dica := "balancar_pesada" if estatua.pesada else "balancar"
	var tempo := 0.0
	var antes := 0.0
	while estatua.de_pe():
		var avisar := estatua.passagem != 0 and (tempo < 3.0 or signf(estatua.inclinada) == estatua.passagem and absf(estatua.inclinada) > 0.12)
		painel.mostrar("", "balancar", _dica("passagem" if avisar else dica))
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		tempo += delta
		if Input.is_action_just_pressed("interagir"):
			return
		var eixo := Input.get_axis("esquerda", "direita")
		eixo = eixo if absf(eixo) > 0.25 else 0.0
		var ajudado := not tiburcio.andando() and absf(tiburcio.position.x - estatua.position.x) < 0.3
		estatua.empurrao = eixo * (1.0 if ajudado else 0.3)
		santo.boneco.rotation.z = lerpf(santo.boneco.rotation.z, -0.16 * eixo, 8.0 * delta)
		if absf(estatua.inclinada) > 0.05 and tempo - antes > 1.3:
			antes = tempo
			_som("prefeito_range", -14.0)


## Dá a volta no pedestal e segura a estátua por trás.
func _tiburcio_do_outro_lado(estatua: Estatua) -> void:
	var x := estatua.position.x
	var lado := 1.0 if tiburcio.position.x > x else -1.0
	tiburcio.olhar(null)
	tiburcio.ir([Vector3(x + 0.95 * lado, 0, -0.72), Vector3(x + 0.95 * lado, 0, -2.4), Vector3(x, 0, -2.38)] as Array[Vector3], 3.0, estatua.position)
	await tiburcio.chegou
	if segurada == estatua and estatua.de_pe():
		tiburcio.tocar(estatua.ponto_da_mao.bind(false), 0.3)


func _soltar_tiburcio(estatua: Estatua) -> void:
	var lado := -estatua.lado_da_queda
	var x := estatua.position.x + 0.95 * lado
	tiburcio.ir([Vector3(x, 0, -2.4), Vector3(x, 0, -0.72)] as Array[Vector3], 2.4, santo.global_position)
	_tempo_do_tiburcio = 1.6


func _conversar_andando() -> void:
	_conversando = true
	await _esperar(1.0)
	tiburcio.mudar_humor(-0.8, 0.3)
	await _falar(tiburcio, "forno", 0.3, true)
	await _falar(santo.boneco, "justo", 0.2, true)
	tiburcio.mudar_humor(0.0, 1.0)
	_conversando = false


func _ao_tombar(_lado_da_queda: int, _estatua: Estatua) -> void:
	_som("prefeito_range", -7.0)


func _ao_quebrar(_lado_da_queda: int, estatua: Estatua) -> void:
	if not is_node_ready():
		return
	_som("prefeito_estatua", -3.0)
	Impacto.tremer(0.55)
	var meio := estatua.global_position + Vector3(1.4 * estatua.lado_da_queda, 0.3, 0.3)
	for i in 3:
		Impacto.espirrar(meio + Vector3(0.5 * (i - 1), 0, 0), Color(0.8, 0.78, 0.72), 14, estatua.lado_da_queda)
	marcou.emit("quebrou_" + String(estatua.name))
	if estatua.entulho != null:
		_pedir_ajuda(estatua)


## Caiu na passagem: os dois precisam tirar os pedaços antes de seguir.
func _pedir_ajuda(estatua: Estatua) -> void:
	passagens_fechadas += 1
	marcou.emit("fechou_a_passagem")
	var nome := "entulho_" + String(estatua.name)
	var ponto := _ponto(nome, _marca(estatua.position.x + 1.45 * estatua.lado_da_queda), "entulho", Callable())
	ponto.alcance = 1.75
	ponto.segurar = 2.4
	ponto.usada.connect(func() -> void:
		ponto.ativa = false
		_som("prefeito_range", -8.0)
		estatua.tirar_entulho()
		marcou.emit("abriu_a_passagem"))


# As batidas


## No fim, a casa é só pedestais.
func _isso_e_tudo() -> void:
	_parar_o_jogo()
	_tiburcio_livre = false
	painel.esconder()
	await _escurecer(0.7)
	_cercar_nada()
	santo.reaparecer(Vector3(34.8, 0.02, 0))
	santo.direcao = 1.0
	santo.boneco.rotation = Vector3(0, -PI / 2, 0)
	santo.boneco.position.z = 0.0
	cromacio.sentado = 0.0
	cromacio.inclinacao = -8.0
	_por(cromacio, 36.4, -0.6, PI * 0.75)
	_por(tiburcio, 33.4, -0.85, -PI / 2)
	_por(tranquilino, 32.2, -0.7, -PI / 2)
	for quem: Cidadao in [cromacio, tiburcio, tranquilino]:
		quem.ir([] as Array[Vector3])
	cromacio.ir([] as Array[Vector3], 1.0, Vector3(30, 0, 0.6))
	_bengala.segurar(0.01)
	_camera.enquadrar($Tomadas/CasaVazia)
	await _clarear(0.9)
	marcou.emit("casa_vazia")
	await _esperar(1.8)
	_camera.mover($Tomadas/PortaFechada, 3.0)
	await _falar(cromacio, "isso_e_tudo", 0.5)
	# Olha, por um instante, para a porta fechada do fundo. Sebastião percebe e não diz nada.
	santo.boneco.olhar(cromacio)
	cromacio.olhar(Vector3(CasaDeCromacio.X_DO_FIM, 1.4, -1.2))
	await _esperar(1.1)
	santo.boneco.olhar(Vector3(CasaDeCromacio.X_DO_FIM, 1.4, -1.2))
	marcou.emit("porta_fechada")
	await _esperar(1.2)
	cromacio.olhar(santo.boneco)
	await _esperar(1.0)
	santo.boneco.olhar(cromacio)
	await _esperar(0.8)


func _bater_no_portao(volume: float) -> void:
	_som("prefeito_batidas", volume)


func _luta() -> void:
	parte = Parte.LUTA
	marcou.emit("batidas")
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_bater_no_portao(-5.0)
	await _esperar(0.5)
	var portao := Vector3(0, 1.5, 0)
	for quem: Boneco in [santo.boneco, cromacio, tiburcio, tranquilino]:
		quem.olhar(portao)
	_camera.mover($Tomadas/Rosto, 1.6)
	santo.direcao = -1.0
	await _esperar(1.7)
	await _cobrir_o_rosto()
	_bater_no_portao(-7.0)
	await _esperar(0.6)
	santo.boneco.olhar(null)
	_estilo.velocidade = PASSO_NA_CASA
	_cercar(X_DA_PATRULHA - 2.0, 37.0)
	pontos["escudo"].ativa = true
	await _voltar_ao_jogo()
	_mostrar_objetivo("escudo", "", 5.0)
	_bater_de_vez_em_quando()
	while not santo.boneco.tem_escudo_na_mao() or santo.global_position.x > X_DA_PATRULHA:
		await get_tree().process_frame
	await _patrulha_entra()
	for onda in 2:
		while not await _lutar(onda):
			await _recomecar_onda(onda)
		if onda == 0:
			santo.vida = mini(santo.vida + CURA_ENTRE_ONDAS, santo.estilo.vida)
	_acabou_a_luta()


## O manto, puxado sobre a cabeça, tapa até os olhos.
func _cobrir_o_rosto() -> void:
	santo.boneco.tocar(func() -> Vector3: return santo.boneco.posicao_do_ombro(true) + Vector3(0, 0.05, 0), 0.4)
	await _esperar(0.5)
	santo.boneco.tocar(func() -> Vector3: return santo.boneco.posicao_do_rosto() + santo.boneco.global_basis * Vector3(0, 0.0, -0.12), 0.4)
	await _esperar(0.3)
	santo.boneco.cobrir_rosto(true)
	marcou.emit("rosto_coberto")
	await _esperar(0.7)
	santo.boneco.soltar(0.5)
	await _esperar(0.6)


func _bater_de_vez_em_quando() -> void:
	while parte == Parte.LUTA and not _portao.aberta:
		await _esperar(3.4)
		if not _portao.aberta:
			_bater_no_portao(lerpf(-3.0, -10.0, clampf(santo.global_position.x / 36.0, 0.0, 1.0)))


func _pegar_escudo() -> void:
	pontos["escudo"].ativa = false
	_parar_o_jogo()
	var escudo := estatuas["Marte"].escudo
	await santo.ir_ate(escudo.global_position.x + 0.1, 2.0)
	await _virar_o_corpo(1.0, 0.25, 0.25)
	santo.boneco.tocar(func() -> Vector3: return escudo.global_position, 0.3)
	santo.boneco.posar_para({"agachado": 1.0}, 0.3)
	await _esperar(0.5)
	escudo.visible = false
	santo.boneco.mostrar_escudo(true)
	Impacto.som("bloqueio", -12.0)
	marcou.emit("pegou_o_escudo")
	santo.boneco.soltar(0.3)
	await _voltar_ao_jogo()
	_mostrar_objetivo("ao_patio", "esquerda", 5.0)


# A luta no pátio


func _patrulha_entra() -> void:
	_parar_o_jogo()
	_cercar_nada()
	santo.ir_ate(X_DA_LUTA, 2.4)
	_camera.mover($Tomadas/Portao, 0.9)
	await _esperar(0.7)
	_som("prefeito_portao", -2.0)
	Impacto.tremer(0.4)
	_por_onda(0)
	await _portao.abrir(0.28)
	marcou.emit("portao_cede")
	await _esperar(0.6)
	_balao(guardas[0], Vector3(0, 2.25, 0), FalasCasaDoPrefeito.AO_VER, 1.6)
	santo.direcao = -1.0
	await _esperar(0.7)
	santo.boneco.mostrar_arma(true)
	Impacto.som("parry", -12.0)
	_camera.mover(_lado, 1.1)
	_lado.set("deslocamento", Vector3(0, 2.1, 10.4))
	await _esperar(0.7)
	santo.travadas = []
	_estilo.velocidade = 4.6
	_barras.visible = true
	_interacoes.so_estas = _abrigos
	for abrigo in _abrigos:
		abrigo.ativa = true
	_mostrar_objetivo("vencer", "", 6.0, false)


func _da_onda(onda: int) -> Array[Inimigo]:
	return guardas.slice(onda * 2, onda * 2 + 2)


## Os dois da vez ficam atrás do portão, prontos para entrar.
func _por_onda(onda: int) -> void:
	_abrir_saida()
	for i in 2:
		var guarda := _da_onda(onda)[i]
		guarda.reviver()
		guarda.global_position = Vector3(-1.6 - 1.7 * i, 0.02, 0)
		guarda.direcao = 1.0
		guarda.visible = true
		_tontos.erase(guarda)


## Verdadeiro quando os dois saem da luta; falso quando o santo cai.
func _lutar(onda: int) -> bool:
	if onda > 0 or derrotas > 0:
		_por_onda(onda)
	marcou.emit("onda_%d" % onda)
	var grupo := _da_onda(onda)
	_entrar(grupo)
	_ocupado = false
	_interacoes.pausado = false
	_cercar(0.9, CasaDeCromacio.X_DA_SALA - 0.7)
	santo.dar_controle()
	while grupo.any(func(guarda: Inimigo) -> bool: return guarda.vivo()):
		if _derrotado:
			return false
		await get_tree().process_frame
	if _derrotado:
		return false
	marcou.emit("venceu_%d" % onda)
	await _esperar(1.4)
	return not _derrotado


## Passam pelo portão correndo, e só então a luta começa.
func _entrar(grupo: Array[Inimigo]) -> void:
	var correr := create_tween().set_parallel()
	for i in grupo.size():
		correr.tween_property(grupo[i], "global_position:x", 2.7 - 1.5 * i, 1.3)
	await correr.finished
	if _derrotado:
		return
	_fechar_saida()
	for guarda in grupo:
		guarda.set_physics_process(true)


## Depois que entram, os guardas não recuam para a rua, onde o jogador não os alcança.
func _fechar_saida() -> void:
	var forma := BoxShape3D.new()
	forma.size = Vector3(0.4, 6, 4)
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	_saida = StaticBody3D.new()
	_saida.collision_layer = 8
	_saida.collision_mask = 0
	_saida.position = Vector3(0.1, 3, 0)
	_saida.add_child(colisor)
	add_child(_saida)


func _abrir_saida() -> void:
	if _saida != null:
		_saida.queue_free()
		_saida = null


func _ao_ser_derrotado() -> void:
	if _derrotado:
		return
	_derrotado = true
	derrotas += 1
	marcou.emit("derrota")


func _recomecar_onda(onda: int) -> void:
	painel.esconder()
	await _ouvir_o_anjo()
	for guarda in _da_onda(onda):
		guarda.set_physics_process(false)
	santo.reaparecer(Vector3(X_DA_LUTA, 0.02, 0))
	santo.direcao = -1.0
	_derrotado = false


## Perto de um pedestal, segurar "cima" encolhe o santo do lado oposto ao de quem atira.
func _abrigar(delta: float) -> void:
	var perto: Interacao = null
	if santo.no_controle and santo.estado == Santo.Estado.NORMAL and santo.is_on_floor() and Input.is_action_pressed("cima"):
		for abrigo in _abrigos:
			if abrigo.ativa and abrigo.alcanca(santo.global_position):
				perto = abrigo
	if perto == null:
		if santo.abrigado:
			santo.abrigado = false
			_estilo.velocidade = 4.6
		if _portao.aberta and santo.no_controle:
			santo.boneco.global_position.z = move_toward(santo.boneco.global_position.z, 0.0, 6.0 * delta)
		return
	if not santo.abrigado:
		santo.abrigado = true
		_estilo.velocidade = 0.01
		marcou.emit("abrigou")
	var longe := perto.global_position.x + 0.72 * _lado_protegido(perto.global_position.x)
	santo.global_position.x = move_toward(santo.global_position.x, longe, 5.0 * delta)
	santo.boneco.global_position.z = move_toward(santo.boneco.global_position.z, CasaDeCromacio.Z_DAS_ESTATUAS + 0.1, 6.0 * delta)


func _lado_protegido(x: float) -> float:
	for guarda in guardas:
		if guarda.vivo() and guarda.is_physics_processing() and (guarda.estilo.golpes[0] as GolpeInimigo).lanca:
			return 1.0 if guarda.global_position.x < x else -1.0
	return 1.0


func _vigiar_tontos() -> void:
	for guarda in guardas:
		if guarda.tonto() and guarda not in _tontos:
			_tontos.append(guarda)
			_balao(guarda, Vector3(0, 2.5, 0), FalasCasaDoPrefeito.TONTO[_avisou_tonto % 2], 1.4)
			_avisou_tonto += 1
			if _avisou_tonto <= 2:
				painel.mostrar("", "golpe_escudo", _dica("tonto"))
				_esconder_dica_do_tonto(guarda)
		elif not guarda.tonto():
			_tontos.erase(guarda)


func _esconder_dica_do_tonto(guarda: Inimigo) -> void:
	while guarda.tonto():
		await get_tree().process_frame
	if painel.mostra(_dica("tonto")):
		painel.esconder()


func _ao_cair_guarda(guarda: Inimigo) -> void:
	var qual := guardas.find(guarda)
	marcou.emit("caiu_%d" % qual)
	if guarda.rendido:
		_balao(guarda, Vector3(0, 1.5, 0), FalasCasaDoPrefeito.RENDIDO[qual % 2], 1.8)
	elif qual < 2 and guardas[1 - qual].vivo() == false:
		await _esperar(1.0)
		_balao(guarda, Vector3(0, 1.0, 0), FalasCasaDoPrefeito.NO_CHAO, 2.2)


func _acabou_a_luta() -> void:
	santo.tirar_controle()
	santo.abrigado = false
	_abrir_saida()
	_ocupado = true
	_interacoes.pausado = true
	_interacoes.so_estas = []
	for abrigo in _abrigos:
		abrigo.ativa = false
	_barras.visible = false
	painel.esconder()
	_cercar_nada()


# O fim


## Quando o último guarda cai, Cromácio está de pé na porta, sem a bengala.
func _final() -> void:
	parte = Parte.FIM
	marcou.emit("fim")
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	santo.boneco.mostrar_arma(false)
	_bengala.largar(Vector3(34.6, 0, -0.9))
	for quem: Cidadao in [cromacio, tiburcio, tranquilino]:
		quem.ir([] as Array[Vector3])
		quem.olhar(null)
	cromacio.soltar(0.01)
	cromacio.sentado = 0.0
	cromacio.inclinacao = 0.0
	cromacio.humor = 0.0
	_por(cromacio, 14.75, -0.55, PI / 2)
	_por(tiburcio, 16.6, -0.8, PI / 2)
	_por(tranquilino, 17.6, -0.5, PI / 2)
	await _esperar(0.6)
	santo.direcao = 1.0
	santo.boneco.olhar(cromacio)
	cromacio.olhar(santo.boneco)
	await _camera.mover($Tomadas/DePe, 2.6)
	marcou.emit("de_pe")
	await _esperar(0.9)
	tiburcio.ir([Vector3(15.65, 0, 0.3)] as Array[Vector3], 1.2, cromacio.position)
	tiburcio.olhar(cromacio.palma(false))
	await _esperar(1.5)
	await _falar(tiburcio, "a_bengala", 0.6)
	cromacio.olhar(cromacio.global_position + Vector3(-0.35, 0.2, 0))
	await _camera.mover($Tomadas/AsPernas, 1.8)
	await _esperar(1.6)
	# Não ri, não grita. Senta-se no degrau e chora.
	_camera.mover($Tomadas/Degrau, 2.6)
	var degrau := Vector3(CasaDeCromacio.X_DO_DEGRAU, 0, -1.75)
	cromacio.olhar(null)
	cromacio.ir([Vector3(14.2, 0, -1.1), degrau] as Array[Vector3], 1.0, degrau + Vector3(0, 0, 3))
	await cromacio.chegou
	marcou.emit("anda_sem_bengala")
	await _esperar(0.6)
	var recuar := create_tween()
	recuar.tween_property(cromacio, "position:z", -2.2, 0.8)
	await cromacio.sentar(0.9)
	await cromacio.posar_para({"maos_no_rosto": 1.0}, 0.9)
	marcou.emit("chora")
	for i in 5:
		await cromacio.posar_para({"inclinacao": -5.0}, 0.32)
		await cromacio.posar_para({"inclinacao": 0.0}, 0.42)
	await _escurecer(1.5)
	await _no_portao()


## Mais tarde, já no portão.
func _no_portao() -> void:
	for guarda in guardas:
		guarda.visible = false
		guarda.set_physics_process(false)
	_portao.rotation_degrees.y = _portao.giro
	santo.boneco.cobrir_rosto(false)
	santo.boneco.mostrar_escudo(false)
	santo.reaparecer(Vector3(1.5, 0.02, 0))
	santo.direcao = 1.0
	santo.boneco.position.z = 0.0
	cromacio.sentado = 0.0
	cromacio.maos_no_rosto = 0.0
	cromacio.inclinacao = 0.0
	_por(cromacio, 2.75, -0.1, PI / 2)
	_por(tiburcio, 3.5, -0.75, PI / 2)
	for quem: Cidadao in [cromacio, tiburcio]:
		quem.ir([] as Array[Vector3])
	tranquilino.visible = false
	_bengala.entregar(tiburcio)
	cromacio.olhar(santo.boneco)
	tiburcio.olhar(santo.boneco)
	santo.boneco.olhar(cromacio)
	_camera.enquadrar($Tomadas/Despedida)
	await _clarear(1.4)
	marcou.emit("portao")
	await _esperar(0.6)
	await _falar(cromacio, "entrego_o_cargo", 0.5)
	await _falar(santo.boneco, "vao_perguntar", 0.5)
	await _camera.mover($Tomadas/CromacioNoPortao, 1.4)
	await _falar(cromacio, "homens_errados", 0.9)
	# Tibúrcio estende a bengala para Sebastião.
	_camera.mover($Tomadas/Despedida, 1.4)
	tiburcio.ir([Vector3(2.15, 0, -0.72)] as Array[Vector3], 1.1, santo.global_position)
	await tiburcio.chegou
	santo.boneco.olhar(tiburcio)
	await tiburcio.estender_braco(1.0, 0.6)
	await _esperar(0.7)
	await santo.boneco.tocar(tiburcio.posicao_da_mao, 0.6)
	_bengala.entregar(santo.boneco)
	marcou.emit("recebe_a_bengala")
	tiburcio.estender_braco(0.0, 0.6)
	santo.boneco.soltar(0.8)
	await _esperar(0.7)
	santo.boneco.olhar(cromacio)
	await _falar(cromacio, "guarda", 1.0)
	santo.boneco.olhar(null)
	_camera.mover($Tomadas/Rua, 3.2)
	santo.ir_ate(-5.5, 1.4)
	await _esperar(3.4)
	await _escurecer(1.8)
