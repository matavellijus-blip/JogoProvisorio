class_name CenaTreino
extends CenaDeFase
## Cena S1 da fase de São Sebastião: "O treino". Uma aula de luta no quartel dos pretorianos.
## Em cada lição, Sebastião mostra o golpe uma vez e o jogador repete, com trinta recrutas copiando.
## Segurar Enter pula para a parte seguinte.

enum Parte { ABERTURA, CORTE, DEFESA, ESQUIVA, ESCUDO, COSTAS, INCENSO }

const X_DO_COMECO := 1.0
const X_DO_CORTE := Quartel.X_DO_POSTE - 1.35
const X_DA_DEFESA := 19.2
const X_DO_RECRUTA := 22.4
const X_DA_ESQUIVA := 24.6
const X_DO_ARQUEIRO := 33.8
const X_DO_ESCUDO := 24.2
const X_DO_VOLUNTARIO := 25.75
const X_ANTES_DA_SENTINELA := 39.5
const X_DA_SENTINELA := 46.0
const X_DO_PORTAO_FECHADO := 52.0
const X_DA_CONVERSA := 43.9
const VELOCIDADE_DA_FLECHA := 13.0
## Nas lições de perto, a câmera fecha no golpe. Com o arqueiro, tudo precisa caber.
const ABERTURA_DA_CAMERA: Array[float] = [38.0, 32.0, 33.0, 38.0, 32.0, 36.0, 38.0]
## Quanto tempo o voluntário passa com o escudo alto e com ele baixo.
const ESCUDO_ALTO := 1.7
const ESCUDO_BAIXO := 1.35
## Na luta, o painel ensina um golpe novo de cada vez.
const DICAS_DA_LUTA: Array[String] = ["luta", "carregado", "pernas", "da_guarda", "da_esquiva"]
const TEMPO_DA_DICA := 4.5

## Parte em que a cena começa. Volta a zero depois de usada, para o R recomeçar do início.
static var comecar_em := Parte.ABERTURA
static var _ultima_derrota := -1

## Luta de verdade depois da lição do escudo, contra quem lê o corte repetido. Sem ela, a aula fica como era.
@export var com_luta := true
## Para ele só não ler os cortes, ponha zero em cortes_ate_ler neste estilo.
@export var estilo_da_luta: EstiloInimigo = preload("res://estilos/inimigos/veterano.tres")

var parte := Parte.ABERTURA
## O jogador está repetindo a lição (e não olhando a demonstração).
var praticando := false
var certos := 0
var erros := 0
var derrotas := 0
## Lição do voluntário: o escudo dele está baixo, é a hora do golpe.
var escudo_baixo := false

var _meta := 0
var _lutando := false
var _lido_ate := 0.0
var _combo := false
var _parry := false
var _sequencia := 0
var _sem_erro_ate := 0.0
var _tempo := 0.0
var _retorno := Vector3.ZERO
var _derrotado := false
var _valente_junto := false
var _valente_parado := false
var _conversando := false
var _flecha: Virote
var _fila: Array[Combatente] = []
var _estilo: EstiloSanto
var _fumaca: CPUParticles3D

@onready var valente: Combatente = $Valente
@onready var turma: TurmaRecrutas = $Turma
@onready var recruta: Inimigo = $Recruta
@onready var sentinela: Inimigo = $Sentinela
@onready var arqueiro: Combatente = $Arqueiro
@onready var _poste: AlvoDeTreino = $Poste
@onready var _voluntario: AlvoDeTreino = $Valente/Alvo
@onready var _epoca: Label = $Tela/Epoca
@onready var _barras: Control = $Tela/Barras
@onready var _vida: ColorRect = $Tela/Barras/Vida/Valor
@onready var _folego: ColorRect = $Tela/Barras/Folego/Valor
@onready var _fogo: OmniLight3D = $Fogo
@onready var _chama: MeshInstance3D = $Fogo/Chama
@onready var _madeiro: Node3D = $Quartel/Patio/PosteDeTreino


# Preparação


## Antes de os corpos serem montados: cada soldado desta cena tem a sua cara.
func _enter_tree() -> void:
	var numero := TurmaRecrutas.QUANTOS
	for quem: Combatente in [$Recruta/Visual/Boneco, $Sentinela/Visual/Boneco, $Arqueiro]:
		TurmaRecrutas.dar_rosto(quem, numero)
		TurmaRecrutas.dar_corpo(quem, numero)
		quem.tamanho_escudo = 1.0
		quem.cor_escudo = Color(0.5, 0.2, 0.17)
		numero += 1
	($Arqueiro as Combatente).arma = Combatente.Arma.NENHUMA
	($Arqueiro as Combatente).escudo = false
	($Sebastiao/Visual/Boneco as Combatente).modelo = load(TurmaRecrutas.MODELOS % "sebastiao_oficial")
	($Valente as Combatente).modelo = load(TurmaRecrutas.MODELOS % "valente")
	($Sebastiao/Visual/Boneco as Combatente).com_rastro = true
	($Recruta/Visual/Boneco as Combatente).com_rastro = true


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false
	Impacto.de_madeira = false


## O ar do quartel: pó na luz da manhã, a fumaça do altar e a terra que os pés levantam.
func _preparar_o_ar() -> void:
	Impacto.detalhado = true
	Impacto.de_madeira = true
	var po := ParticulasDeLuta.po_no_ar(Vector3(56, 3.6, 9), 520)
	po.position = Vector3(26, 1.9, -1.5)
	add_child(po)
	_fumaca = ParticulasDeLuta.fio_de_fumaca()
	_fumaca.position = _fogo.position + Vector3(0, 0.25, 0)
	add_child(_fumaca)
	for quem: Combatente in [santo.boneco, valente, recruta.boneco, sentinela.boneco]:
		quem.pisou.connect(_levantar_poeira.bind(quem))


func _levantar_poeira(quem: Node3D) -> void:
	Impacto.poeira(quem.global_position, 0.16)


func _preparar() -> void:
	_preparar_o_ar()
	parte = comecar_em
	comecar_em = Parte.ABERTURA
	_estilo = santo.estilo.duplicate()
	_estilo.arma_de_treino = true
	santo.trocar_estilo(_estilo)
	santo.collision_mask |= CAMADA_DAS_CERCAS
	santo.travadas = ["golpe_escudo"]
	santo.golpes_de_situacao = false
	santo.tirar_controle()
	santo.golpeou.connect(_ao_golpear)
	santo.recebeu.connect(_ao_receber)
	santo.morreu.connect(_ao_ser_derrotado)
	santo.agarrou.connect(_ao_agarrar)
	var molduras := MoldurasDeLuta.new()
	molduras.santo = santo
	_barras.add_child(molduras)
	recruta.leu_o_corte.connect(func() -> void: _lido_ate = _tempo + 2.2)
	sentinela.percebeu.connect(_ao_ser_percebido)
	_voluntario.atingido.connect(_ao_atingir_valente)
	_poste.atingido.connect(_ao_atingir_poste)
	_voluntario.ligar(false)
	turma.santo = santo
	turma.olhar(santo.boneco)
	for guarda: Inimigo in [recruta, sentinela]:
		guarda.set_physics_process(false)
	_montar_fila()
	_epoca.modulate.a = 0.0
	_barras.visible = false
	match parte:
		Parte.ABERTURA:
			santo.boneco.mostrar_arma(false)
			santo.boneco.mostrar_escudo(false)
			santo.boneco.rotation.y = PI
			santo.boneco.na_fivela = 1.0
			valente.position = Vector3(13, 0, -1.3)
		Parte.CORTE:
			_comecar_no_patio(X_DO_CORTE - 1.5)
		Parte.DEFESA:
			_comecar_no_patio(X_DO_CORTE)
		Parte.ESQUIVA:
			_comecar_no_patio(X_DA_DEFESA)
		Parte.ESCUDO:
			_comecar_no_patio(X_DA_ESQUIVA)
		Parte.COSTAS:
			_comecar_no_patio(X_DO_ESCUDO)
		Parte.INCENSO:
			_comecar_no_patio(X_DA_SENTINELA - 1.0)
			turma.position.x = 27.0
	_camera.enquadrar($Tomadas/Fivela if parte == Parte.ABERTURA else _lado)
	_camera.make_current()


func _comecar_no_patio(x: float) -> void:
	santo.reaparecer(Vector3(x, 0.02, 0))
	_lado.call("centralizar")
	valente.position = _lugar_do_valente()
	valente.rotation_degrees.y = -90 if x > 12.0 else 90


## Soldados que vão queimar incenso no fim. Só aparecem quando a trombeta toca.
func _montar_fila() -> void:
	for i in 8:
		var soldado: Combatente = (load("res://cenas/combatente.tscn") as PackedScene).instantiate()
		TurmaRecrutas.dar_rosto(soldado, 50 + i)
		TurmaRecrutas.dar_corpo(soldado, 50 + i)
		soldado.cor_roupa = Color(0.86, 0.83, 0.77)
		soldado.manto = true
		soldado.gorro = i % 2 == 0
		soldado.arma = Combatente.Arma.NENHUMA
		soldado.escudo = false
		add_child(soldado)
		soldado.visible = false
		_fila.append(soldado)


func _process(delta: float) -> void:
	_tempo += delta
	if _valente_junto:
		_valente_acompanha(delta)
	if _barras.visible:
		_vida.anchor_right = lerpf(_vida.anchor_right, float(santo.vida) / santo.estilo.vida, minf(14.0 * delta, 1.0))
		_folego.anchor_right = santo.folego / santo.estilo.folego
		_folego.color = Color(0.5, 0.5, 0.5) if santo.exausto else Color(0.35, 0.7, 0.4)
	_chama.scale = Vector3(1.0, 1.0 + 0.22 * sin(_tempo * 11.0) + 0.1 * sin(_tempo * 23.0), 1.0) * (0.6 + _fogo.light_energy * 0.35)
	if _lutando:
		_mostrar_dica_da_luta()
	elif praticando and parte == Parte.CORTE and _combo:
		_vigiar_combo()
	elif praticando and parte == Parte.COSTAS and certos == 0:
		var perto := sentinela.global_position.x - santo.global_position.x < 1.3
		painel.mostrar("sua_vez", "golpe_escudo" if perto else "baixo", FalasTreino.DICAS["agarrar" if perto else "furtivo"])


func _texto_da_fala(id: String) -> Dictionary:
	return FalasTreino.FALAS[id]


func _trocar_idioma() -> void:
	super()
	_epoca.text = _na_lingua(FalasTreino.EPOCA)


## Vai para a parte seguinte; na última, termina a cena.
func pular() -> void:
	if parte == Parte.INCENSO:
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
	_epoca.text = _na_lingua(FalasTreino.EPOCA)
	_ambiente("casa_manha", -20.0)
	_ambiente("casa_vento", -28.0)
	if inicio == Parte.ABERTURA:
		await _abertura()
		await _caminho_do_patio()
	else:
		_clarear(0.4)
	if inicio <= Parte.CORTE:
		await _licao_do_corte()
	if inicio <= Parte.DEFESA:
		await _licao_da_defesa()
	if inicio <= Parte.ESQUIVA:
		await _licao_da_esquiva()
	if inicio <= Parte.ESCUDO:
		await _licao_do_escudo()
		if com_luta:
			await _luta()
		await _homem_cansado()
	if inicio <= Parte.COSTAS:
		await _licao_das_costas()
	await _incenso()
	pular()


# Abertura


## A luz da escultura vira a luz do sol; a câmera sobe da fivela para o rosto e termina de lado.
func _abertura() -> void:
	marcou.emit("fivela")
	_cortina.color = Color(1.0, 0.97, 0.88, 1.0)
	_clarear(2.6)
	await _esperar(1.5)
	_som("quartel_fivela", -8.0)
	_mostrar_epoca()
	await _esperar(1.9)
	santo.boneco.posar_para({"na_fivela": 0.0}, 0.7)
	santo.boneco.olhar(Vector3(X_DO_COMECO, 0.9, 1.2))
	await _camera.mover($Tomadas/Rosto, 2.4)
	marcou.emit("rosto")
	santo.boneco.olhar(null)
	await _esperar(0.7)
	await _falar(null, "estatua", 0.5)
	await _falar(null, "nunca_o_viu", 0.6)
	await _falar(null, "quem_falou", 0.4)
	santo.boneco.olhar(Vector3(8, 1.7, 2.0))
	_comecar_fala(null, "olhe", false)
	_valente_entra()
	_virar_santo_de_lado(1.3)
	await _camera.mover(_lado, 3.4)
	_terminar_fala()
	_cortina.color = Color(0, 0, 0, 0)
	marcou.emit("de_lado")


func _mostrar_epoca() -> void:
	var titulo := create_tween()
	titulo.tween_property(_epoca, "modulate:a", 1.0, 0.8)
	titulo.tween_interval(3.0)
	titulo.tween_property(_epoca, "modulate:a", 0.0, 0.8)


func _virar_santo_de_lado(duracao: float) -> void:
	await _esperar(0.6)
	var virar := create_tween().set_trans(Tween.TRANS_SINE)
	virar.tween_property(santo.boneco, "rotation:y", PI * 1.5, duracao)
	await virar.finished
	santo.boneco.rotation.y = -PI / 2


## Valente chega com duas espadas de madeira e joga uma.
func _valente_entra() -> void:
	var segunda := valente.espada_solta()
	valente.palma(true).add_child(segunda)
	valente.olhar(santo.boneco)
	await valente.andar_por([Vector3(4.6, 0, -0.5)] as Array[Vector3], 2.5)
	santo.boneco.olhar(valente)
	marcou.emit("espada")
	valente.posar_para({"sorriso": 1.0}, 0.4)
	await _esperar(0.25)
	Impacto.som("golpe", -10.0)
	segunda.reparent(self)
	var de := segunda.global_position
	var voar := create_tween()
	voar.tween_method(
		func(t: float) -> void:
			var ate := santo.boneco.posicao_da_mao()
			segunda.global_position = de.lerp(ate, t) + Vector3.UP * 1.1 * sin(t * PI)
			segunda.rotation = Vector3(-TAU * 1.0 * t, PI / 2, 0),
		0.0, 1.0, 0.75)
	santo.boneco.estender_braco(1.0, 0.5)
	await voar.finished
	segunda.queue_free()
	santo.boneco.estender_braco(0.0, 0.3)
	santo.boneco.mostrar_arma(true)
	santo.boneco.mostrar_escudo(true)
	Impacto.som("madeira", -6.0)


## Os dois andam até a turma conversando. O jogador já controla Sebastião.
func _caminho_do_patio() -> void:
	while not santo.boneco.tem_arma_na_mao():
		await get_tree().process_frame
	marcou.emit("controle")
	_cercar(X_DO_COMECO - 1.5, X_DO_CORTE)
	_estilo.velocidade = 1.45
	santo.travadas = ["golpe_escudo", "atacar", "esquivar", "pular", "defender"]
	_valente_junto = true
	santo.dar_controle()
	painel.mostrar("", "direita", FalasTreino.DICAS["andar"])
	_conversa_no_caminho()
	while _conversando or santo.global_position.x < X_DO_CORTE - 1.2:
		if santo.global_position.x > X_DO_COMECO + 2.5 and painel.aberto():
			painel.esconder()
		await get_tree().process_frame
	santo.tirar_controle()
	painel.esconder()
	_estilo.velocidade = 4.6


func _conversa_no_caminho() -> void:
	_conversando = true
	await _esperar(0.4)
	santo.boneco.olhar(valente)
	await _falar(valente, "dormiu_mal", 0.2, true)
	await _falar(santo.boneco, "os_dois", 0.3, true)
	valente.olhar(turma.recrutas[4])
	await _falar(valente, "os_novos", 0.3, true)
	santo.boneco.olhar(turma.recrutas[4])
	await _falar(santo.boneco, "ninguem_errado", 0.4, true)
	santo.boneco.olhar(null)
	valente.olhar(santo.boneco)
	_conversando = false


# Primeira lição: corte e combo


func _licao_do_corte() -> void:
	_comecar_parte(Parte.CORTE)
	_valente_junto = true
	santo.ir_ate(X_DO_CORTE, 1.6)
	santo.boneco.olhar(turma.recrutas[6])
	await _falar(santo.boneco, "olhem_primeiro", 0.2, true)
	santo.boneco.olhar(null)
	_cercar(X_DO_CORTE - 3.0, X_DO_CORTE + 0.15)
	painel.mostrar("observe", "atacar", FalasTreino.DICAS["corte"])
	await _demonstrar_combo(1, 0.45)
	await _esperar(0.4)
	_combo = false
	await _praticar("atacar", "corte", 2, ["golpe_escudo", "esquivar", "pular"])
	painel.mostrar("observe", "atacar", FalasTreino.DICAS["combo"])
	await _voltar_ao_lugar(X_DO_CORTE)
	await _demonstrar_combo(3, 0.6)
	await _esperar(0.4)
	_combo = true
	_sequencia = 0
	await _praticar("atacar", "combo", 2, ["golpe_escudo", "esquivar", "pular"])
	_combo = false
	_cercar_nada()


func _demonstrar_combo(cortes: int, ritmo: float) -> void:
	santo.ritmo = ritmo
	for i in cortes:
		while santo.golpe_em_curso() != i:
			santo.comandar("atacar")
			await get_tree().physics_frame
	while santo.golpe_em_curso() != -2:
		await get_tree().physics_frame
	santo.ritmo = 1.0


func _ao_atingir_poste(_golpe: GolpeSanto) -> void:
	Impacto.som("madeira", -1.0)
	Impacto.espirrar(Vector3(Quartel.X_DO_POSTE - 0.2, 1.1, 0.3), Impacto.FAISCA, 5, -1.0)
	Impacto.congelar(0.04)
	Impacto.tremer(0.16)
	# O poste cravado no chão balança e para.
	var balancar := create_tween().set_trans(Tween.TRANS_SINE)
	for graus: float in [-1.5, 0.9, -0.45, 0.0]:
		balancar.tween_property(_madeiro, "rotation_degrees:z", graus, 0.055)


func _ao_golpear(_golpe: GolpeSanto, indice: int, acertou: bool) -> void:
	if not praticando or parte != Parte.CORTE:
		return
	if not acertou:
		_sequencia = 0
		_errou()
	elif not _combo:
		_acertou()
	elif indice == _sequencia:
		_sequencia += 1
		if _sequencia == 3:
			_sequencia = 0
			_acertou()


## Parou no meio do combo: a sequência se perde.
func _vigiar_combo() -> void:
	if _sequencia > 0 and santo.golpe_em_curso() == -2:
		_sequencia = 0
		_errou()


# Segunda lição: bloqueio e parry


func _licao_da_defesa() -> void:
	_comecar_parte(Parte.DEFESA)
	recruta.boneco.olhar(santo.boneco)
	_valente_junto = true
	_ao_plano(recruta, X_DO_RECRUTA)
	await santo.ir_ate(X_DA_DEFESA, 1.9)
	_cercar(16.4, 27.0)
	santo.defender(true)
	painel.mostrar("observe", "defender", FalasTreino.DICAS["bloqueio"])
	_acordar(recruta)
	await _receber_ate(Santo.Resultado.BLOQUEADO)
	santo.defender(false)
	painel.mostrar("observe", "defender", FalasTreino.DICAS["parry"])
	_aparar_sozinho()
	await _receber_ate(Santo.Resultado.APARADO)
	await _esperar(0.5)
	santo.defender(false)
	recruta.descansar()
	_parry = false
	await _praticar("defender", "bloqueio", 2, ["golpe_escudo", "atacar", "pular"])
	_parry = true
	await _praticar("defender", "parry", 2, ["golpe_escudo", "atacar", "pular"], false)
	# Sejam quantos forem os acertos, a lição termina com a barra cheia.
	recruta.tontear(100.0, _estilo)
	marcou.emit("tonto")
	painel.mostrar("", "", FalasTreino.DICAS["tonto"])
	santo.tirar_controle()
	await _esperar(_estilo.tempo_tonto - 0.2)
	painel.esconder()
	await _voltar_a_posicao(recruta, X_DO_RECRUTA - 0.6, -2.0)
	_cercar_nada()


func _receber_ate(esperado: Santo.Resultado) -> void:
	var resultado := Santo.Resultado.IGNORADO
	while resultado != esperado:
		resultado = await santo.recebeu


## Na demonstração, ele levanta o escudo no último instante.
func _aparar_sozinho() -> void:
	while parte == Parte.DEFESA and not praticando:
		var agora := recruta.tempo_ate_golpe() < 0.05
		if agora:
			santo.defender(true)
			await _esperar(0.5)
			santo.defender(false)
		await get_tree().physics_frame


func _ao_receber(resultado: Santo.Resultado) -> void:
	if not praticando or _lutando:
		return
	if parte == Parte.ESCUDO:
		if resultado == Santo.Resultado.BLOQUEADO:
			recruta.cansar(12.0, _estilo)
		elif resultado == Santo.Resultado.APARADO:
			recruta.cansar(20.0, _estilo)
	elif parte == Parte.DEFESA:
		if resultado == Santo.Resultado.ACERTO:
			_errou()
		elif resultado == Santo.Resultado.APARADO or resultado == Santo.Resultado.BLOQUEADO and not _parry:
			_acertou()


# Terceira lição: esquiva


func _licao_da_esquiva() -> void:
	_comecar_parte(Parte.ESQUIVA)
	_lado.set("olhar_a_frente", 4.6)
	arqueiro.olhar(santo.boneco)
	_valente_junto = true
	await santo.ir_ate(X_DA_ESQUIVA, 2.4)
	_cercar(20.4, 27.5)
	painel.mostrar("observe", "esquivar", FalasTreino.DICAS["esquiva"])
	await _esperar(0.6)
	await _atirar()
	while is_instance_valid(_flecha) and _flecha.global_position.x - santo.global_position.x > VELOCIDADE_DA_FLECHA * 0.1:
		await get_tree().physics_frame
	santo.comandar("esquivar")
	await _esperar(0.9)
	await santo.ir_ate(X_DA_ESQUIVA, 1.8)
	santo.direcao = 1.0
	_tiroteio()
	await _praticar("esquivar", "esquiva", 3, ["golpe_escudo", "atacar", "defender", "pular"])
	arqueiro.posar_para({"puxando": 0.0}, 0.5)
	_lado.set("olhar_a_frente", 2.2)
	_cercar_nada()


func _atirar() -> void:
	arqueiro.aviso = Color(1.0, 0.8, 0.15)
	await arqueiro.posar_para({"puxando": 1.0}, 0.9)
	await _esperar(0.35)
	arqueiro.aviso = Color.TRANSPARENT
	arqueiro.puxando = 0.15
	_som("quartel_arco", -2.0)
	_flecha = Virote.new()
	_flecha.direcao = -1.0
	_flecha.dano = 9
	_flecha.velocidade = VELOCIDADE_DA_FLECHA
	_flecha.ponta_de_pano = true
	_flecha.modelado = true
	_flecha.chegou_ao_santo.connect(_ao_chegar_flecha)
	add_child(_flecha)
	_flecha.global_position = Vector3(X_DO_ARQUEIRO - 0.8, 1.15, 0)


func _tiroteio() -> void:
	while not praticando:
		await get_tree().process_frame
	while praticando and parte == Parte.ESQUIVA:
		await _atirar()
		await _esperar(1.5)


func _ao_chegar_flecha(resultado: Santo.Resultado) -> void:
	if not praticando:
		return
	if santo.estado == Santo.Estado.ESQUIVA and resultado != Santo.Resultado.ACERTO:
		_acertou()
	elif resultado == Santo.Resultado.ACERTO:
		_errou()


# Quarta lição: golpe de escudo


func _licao_do_escudo() -> void:
	_comecar_parte(Parte.ESCUDO)
	_valente_junto = false
	santo.ir_ate(X_DO_ESCUDO - 0.8, 2.0)
	valente.olhar(null)
	valente.mostrar_escudo(true)
	await valente.andar_por([Vector3(X_DO_VOLUNTARIO + 1.0, 0, -1.4), Vector3(X_DO_VOLUNTARIO, 0, 0)] as Array[Vector3], 2.2)
	await valente.virar_para(Vector3(X_DO_ESCUDO, 0, 0), 0.4)
	santo.direcao = 1.0
	valente.olhar(turma.recrutas[8])
	_bater_no_peito()
	await _falar(valente, "quem_apanha", 0.3, true)
	valente.olhar(santo.boneco)
	valente.empunhando = 1.0
	await valente.posar_para({"guarda": 1.0}, 0.4)
	painel.mostrar("observe", "golpe_escudo", FalasTreino.DICAS["escudo_mostra"])
	_comecar_fala(santo.boneco, "esperem", true)
	await _esperar(legenda.momento(FalasTreino.FALAS["esperem"], 1.4))
	valente.posar_para({"guarda": 0.0}, 0.25)
	await _esperar(legenda.duracao(FalasTreino.FALAS["esperem"]) - legenda.momento(FalasTreino.FALAS["esperem"], 1.4))
	_terminar_fala()
	# Mostra devagar, a um passo de distância, sem encostar nele.
	santo.ritmo = 0.4
	_comecar_fala(santo.boneco, "no_peito", true)
	await _esperar(legenda.momento(FalasTreino.FALAS["no_peito"], 0.5))
	santo.direcao = 1.0
	santo.comandar("golpe_escudo")
	await _esperar(legenda.duracao(FalasTreino.FALAS["no_peito"]) - legenda.momento(FalasTreino.FALAS["no_peito"], 0.5))
	_terminar_fala()
	santo.ritmo = 1.0
	await santo.ir_ate(X_DO_ESCUDO, 1.5)
	# Longe demais, o escudo não chega; perto demais, ele o atravessaria.
	_cercar(X_DO_ESCUDO - 2.0, X_DO_VOLUNTARIO - 0.35)
	_voluntario.ligar(true)
	_ciclo_do_voluntario()
	await _praticar("golpe_escudo", "espere", 1, ["atacar", "esquivar", "pular"])
	_voluntario.ligar(false)
	_cercar_nada()
	await _conversa_depois_da_queda()


func _bater_no_peito() -> void:
	valente.tocar(func() -> Vector3: return valente.posicao_do_peito(), 0.3)
	for i in 2:
		await _esperar(0.45)
		Impacto.som("queda", -14.0)
	valente.soltar(0.4)


func _ciclo_do_voluntario() -> void:
	while not praticando:
		await get_tree().process_frame
	while praticando and parte == Parte.ESCUDO:
		escudo_baixo = false
		painel.mostrar("sua_vez", "golpe_escudo", FalasTreino.DICAS["espere"])
		valente.posar_para({"guarda": 1.0}, 0.2)
		await _esperar(ESCUDO_ALTO)
		if not praticando:
			return
		escudo_baixo = true
		painel.mostrar("sua_vez", "golpe_escudo", FalasTreino.DICAS["escudo"])
		valente.posar_para({"guarda": 0.0}, 0.15)
		await _esperar(ESCUDO_BAIXO)


func _ao_atingir_valente(golpe: GolpeSanto) -> void:
	if not praticando or parte != Parte.ESCUDO or not golpe.escudo:
		return
	if not escudo_baixo:
		Impacto.som("escudo", -5.0)
		Impacto.espirrar(valente.global_position + Vector3(-0.5, 1.2, 0.2), Impacto.FAISCA, 6, -1.0)
		valente.levar_pancada(0.6)
		Impacto.congelar(0.05)
		_errou()
		return
	Impacto.som("escudo", 3.0)
	Impacto.camera_lenta(0.2, 0.4)
	Impacto.aproximar_camera(0.7)
	Impacto.tremer(0.6)
	valente.levar_pancada(2.0)
	_derrubar_valente()
	_acertou()


func _derrubar_valente() -> void:
	valente.posar_para({"no_chao": 1.0, "guarda": 0.0, "empunhando": 0.0, "sorriso": 0.0}, 0.4)
	var empurrar := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	empurrar.tween_property(valente, "position:x", valente.position.x + 0.95, 0.4)
	await empurrar.finished
	Impacto.som("queda")
	Impacto.poeira(valente.global_position, 1.0)
	valente.largar_arma()
	marcou.emit("valente_no_chao")


func _conversa_depois_da_queda() -> void:
	santo.tirar_controle()
	turma.copiando = false
	await _esperar(0.35)
	turma.espantar()
	_balao(turma, Vector3(6.5, 2.4, 0), FalasTreino.OH, 1.3)
	await _esperar(1.3)
	valente.posar_para({"sorriso": 1.0}, 0.5)
	_camera.mover($Tomadas/Roda, 2.2)
	valente.olhar(turma.recrutas[8])
	await _falar(valente, "vinte_anos", 0.6)
	var curioso := turma.recrutas[8]
	santo.boneco.olhar(curioso)
	curioso.olhar(santo.boneco)
	valente.posar_para({"no_chao": 0.0}, 0.8)
	valente.pegar_arma()
	await _falar(curioso, "e_se", 0.3)
	await _falar(santo.boneco, "entao_espere", 0.5)
	await _falar(curioso, "mais_facil", 0.4)
	await _falar(santo.boneco, "qualquer_um", 0.9)
	turma.olhar(santo.boneco)


## Tudo o que foi ensinado, junto: o recruta da segunda lição luta a sério e aprende com quem se repete.
func _luta() -> void:
	marcou.emit("luta")
	await _chamar_o_recruta()
	var de_antes := recruta.estilo
	recruta.estilo = estilo_da_luta
	recruta.descansar()
	_acordar(recruta)
	santo.golpes_de_situacao = true
	_preparar_pratica("atacar", "luta", [], 0)
	_lutando = true
	while recruta.vivo():
		await get_tree().process_frame
	_lutando = false
	_terminar_pratica()
	painel.esconder()
	marcou.emit("venceu_a_luta")
	await _esperar(1.6)
	recruta.estilo = de_antes
	await _levantar_o_recruta()


func _mostrar_dica_da_luta() -> void:
	if not santo.no_controle or not recruta.vivo():
		return
	if recruta.tonto():
		painel.mostrar("sua_vez", "golpe_escudo", FalasTreino.DICAS["tonto_agora"])
	elif _tempo < _lido_ate:
		painel.mostrar("sua_vez", "atacar", FalasTreino.DICAS["leu"])
	else:
		var qual := DICAS_DA_LUTA[int(_tempo / TEMPO_DA_DICA) % DICAS_DA_LUTA.size()]
		painel.mostrar("sua_vez", "atacar", FalasTreino.DICAS[qual])


## Ele se levanta onde caiu e recua um passo, do mesmo lado do santo.
func _levantar_o_recruta() -> void:
	var onde := recruta.global_position
	recruta.set_physics_process(false)
	recruta.reviver()
	recruta.global_position = Vector3(onde.x, 0.02, 0)
	recruta.reset_physics_interpolation()
	recruta.boneco.posar_para({"deitado": 0.0, "inclinacao": 0.0}, 0.8)
	await _esperar(0.9)
	var lado := recruta_do_lado_do_santo()
	if santo.global_position.x + 3.3 * lado < 17.6 or santo.global_position.x + 3.3 * lado > 26.4:
		await santo.ir_ate(clampf(santo.global_position.x, 20.9, 23.1), 1.6)
	recruta.direcao = -lado
	santo.direcao = lado
	await _ao_plano(recruta, santo.global_position.x + 3.3 * lado)


func recruta_do_lado_do_santo() -> float:
	return 1.0 if recruta.global_position.x > santo.global_position.x else -1.0


func _chamar_o_recruta() -> void:
	valente.olhar(santo.boneco)
	valente.andar_por([Vector3(X_DO_VOLUNTARIO + 1.8, 0, -1.5)] as Array[Vector3], 1.8)
	_camera.mover(_lado, 1.6)
	santo.boneco.olhar(null)
	await recruta.boneco.virar_para(Vector3(X_DO_ESCUDO, 0, 0), 0.2)
	recruta.boneco.rotation_degrees.y = -90
	_cercar(17.0, 27.0)
	await _ao_plano(recruta, 20.9)
	recruta.direcao = 1.0


## O recruta da segunda lição ataca de novo. Ninguém precisa derrubá-lo: ele mesmo desiste.
func _homem_cansado() -> void:
	marcou.emit("homem_cansado")
	if not com_luta:
		await _chamar_o_recruta()
	recruta.vida = 60
	_acordar(recruta)
	_preparar_pratica("defender", "cansar", ["golpe_escudo", "atacar", "pular"], 0)
	while recruta.vivo():
		await get_tree().process_frame
	_terminar_pratica()
	marcou.emit("rendido")
	painel.esconder()
	await _esperar(1.0)
	await _falar(recruta.boneco, "eu_me_rendo", 0.3, true)
	valente.posar_para({"sorriso": 1.0}, 0.3)
	valente.olhar(turma.recrutas[8])
	await _falar(valente, "ele_cansa", 0.4, true)
	_cercar_nada()
	recruta.set_physics_process(false)
	recruta.descansar()
	recruta.boneco.pegar_arma()
	recruta.boneco.posar_para({"deitado": 0.0, "empunhando": 0.0}, 0.8)


# Quinta lição: chegar por trás


func _licao_das_costas() -> void:
	_comecar_parte(Parte.COSTAS)
	_cercar(X_DO_ESCUDO - 3.0, X_ANTES_DA_SENTINELA + 0.3)
	_valente_junto = true
	turma.mudar_para(27.0)
	santo.travadas = ["golpe_escudo", "atacar", "esquivar", "pular", "defender"]
	santo.dar_controle()
	painel.mostrar("", "direita", FalasTreino.DICAS["ir_ao_portao"])
	while santo.global_position.x < X_ANTES_DA_SENTINELA - 0.3:
		await get_tree().process_frame
	santo.tirar_controle()
	_cercar_nada()
	turma.olhar(santo.boneco)
	_acordar(sentinela)
	_lado.set("olhar_a_frente", 3.4)
	painel.mostrar("observe", "baixo", FalasTreino.DICAS["furtivo"])
	await _esperar(0.8)
	santo.furtivo_do_roteiro = true
	santo.ir_ate(X_DA_SENTINELA - 0.95, 1.5)
	while santo.global_position.x < X_DA_SENTINELA - 1.1:
		await get_tree().physics_frame
	painel.mostrar("observe", "golpe_escudo", FalasTreino.DICAS["agarrar"])
	santo.comandar("golpe_escudo")
	await santo.agarrou
	santo.furtivo_do_roteiro = false
	await _esperar(1.0)
	await santo.ir_ate(X_ANTES_DA_SENTINELA, 2.4)
	santo.direcao = 1.0
	sentinela.reviver()
	await _esperar(1.0)
	_cercar(X_ANTES_DA_SENTINELA - 2.0, X_DO_PORTAO_FECHADO)
	await _praticar("baixo", "furtivo", 1, ["atacar", "esquivar", "pular", "defender"])
	_cercar_nada()
	santo.tirar_controle()
	await _esperar(0.8)


func _ao_agarrar(_quem: Inimigo) -> void:
	marcou.emit("agarrou")
	if praticando and parte == Parte.COSTAS:
		_acertou()


## Fez barulho: a sentinela se vira, e a lição recomeça de longe.
func _ao_ser_percebido() -> void:
	if parte != Parte.COSTAS or not praticando:
		return
	sentinela.set_physics_process(false)
	sentinela.velocity = Vector3.ZERO
	_balao(sentinela, Vector3(0, 2.2, 0), FalasTreino.OUVIU, 1.2)
	_errou()
	santo.tirar_controle()
	await _esperar(1.1)
	await santo.ir_ate(X_ANTES_DA_SENTINELA, 3.0)
	santo.direcao = 1.0
	sentinela.reviver()
	sentinela.set_physics_process(true)
	if praticando:
		santo.dar_controle()


# O fim: a fila do incenso


func _incenso() -> void:
	_comecar_parte(Parte.INCENSO)
	_valente_junto = false
	marcou.emit("trombeta")
	_som("quartel_trombeta", -6.0)
	sentinela.set_physics_process(false)
	for i in _fila.size():
		_fila[i].visible = true
		_fila[i].position = Vector3(59.0 + i * 1.1, 0, Quartel.ALTAR.z + 0.2)
		_entrar_na_fila(i)
	santo.boneco.olhar(Quartel.ALTAR + Vector3.UP)
	valente.olhar(Quartel.ALTAR + Vector3.UP)
	await _esperar(1.2)
	await _camera.mover($Tomadas/Fila, 3.0)
	# Fora do quadro, ele deixa as armas de treino e pega o manto.
	santo.boneco.mostrar_arma(false)
	santo.boneco.mostrar_escudo(false)
	santo.boneco.vestir_manto(true)
	valente.mostrar_arma(false)
	valente.mostrar_escudo(false)
	if not santo.boneco.costurar_remendo():
		_costurar(_por_o_pano_no_manto() as MeshInstance3D)
	# A sentinela já se levantou e voltou para perto do portão.
	sentinela.reviver()
	sentinela.global_position = Vector3(51.6, 0.02, -2.9)
	# Com a física desligada, é a cena que o põe de pé.
	sentinela.boneco.deitado = 0.0
	sentinela.boneco.inclinacao = 0.0
	santo.reaparecer(Vector3(X_DA_CONVERSA - 2.6, 0.02, 0))
	valente.position = Vector3(X_DA_CONVERSA + 1.9, 0, -0.45)
	valente.rotation_degrees.y = 90
	santo.boneco.na_fivela = 0.0
	_queimar_incenso()
	await _esperar(3.6)
	santo.boneco.olhar(null)
	santo.boneco.tocar(func() -> Vector3: return santo.boneco.posicao_do_peito() + Vector3(0, 0.12, 0), 0.4)
	_camera.mover($Tomadas/Conversa, 2.6)
	await santo.ir_ate(X_DA_CONVERSA, 1.4)
	santo.boneco.soltar(0.5)
	santo.boneco.olhar(valente)
	valente.olhar(santo.boneco)
	valente.sorriso = 1.0
	await _falar(valente, "na_fila", 0.7)
	await _falar(santo.boneco, "servico", 0.7)
	# Ele diz isso sorrindo. O sorriso acaba antes da frase.
	valente.posar_para({"sorriso": 0.0}, 0.9)
	await _falar(valente, "sempre_aparece", 1.1)
	valente.mudar_humor(0.5, 1.0)
	valente.olhar(Quartel.ALTAR + Vector3.UP * 1.2)
	_comecar_fala(valente, "imperador", false)
	await _esperar(legenda.momento(FalasTreino.FALAS["imperador"], 2.6))
	valente.olhar(santo.boneco)
	await _esperar(legenda.duracao(FalasTreino.FALAS["imperador"]) - legenda.momento(FalasTreino.FALAS["imperador"], 2.6))
	_terminar_fala()
	await _esperar(0.9)
	await santo.ir_ate(X_DA_CONVERSA + 1.3, 1.1)
	santo.boneco.tocar(func() -> Vector3: return valente.posicao_do_ombro(true), 0.6)
	marcou.emit("mao_no_ombro")
	await _esperar(1.9)
	santo.boneco.soltar(0.6)
	santo.boneco.olhar(null)
	_camera.mover($Sebastiao/Manto, 3.2, false, 0, santo)
	santo.ir_ate(Quartel.X_DO_PORTAO + 3.0, 1.35)
	valente.olhar(santo.boneco)
	await _esperar(5.6)
	await _escurecer(1.6)


## O pano fica rente ao manto modelado, na lateral que a câmera vê.
func _costurar(pano: MeshInstance3D) -> void:
	var retalho := QuadMesh.new()
	retalho.size = Vector2(0.17, 0.2)
	retalho.subdivide_width = 12
	retalho.subdivide_depth = 4
	pano.mesh = retalho
	pano.material_override = CorpoModelado.material("remendo")
	pano.position = Vector3(0.287, -0.55, -0.045)
	# O retalho nasce virado para +Z; o quarto de volta o encosta no lado do manto.
	pano.basis = Basis.from_euler(Vector3(0.05, -0.38, 0.05)) * Basis(Vector3.UP, PI / 2)


## O grão queima e a fumaça engrossa por um momento.
func _soltar_baforada() -> void:
	var baforada := ParticulasDeLuta.poeira(0.35, Color(0.85, 0.83, 0.8))
	baforada.gravity = Vector3(0.1, 0.9, 0)
	baforada.lifetime = 2.6
	baforada.position = _fumaca.position
	add_child(baforada)
	baforada.emitting = true


func _entrar_na_fila(i: int) -> void:
	await _esperar(0.15 * i)
	await _fila[i].andar_por([_lugar_na_fila(i)] as Array[Vector3], 3.0)


func _lugar_na_fila(i: int) -> Vector3:
	return Quartel.ALTAR + Vector3(0.95 + i * 0.95, 0, 0.35)


## Um de cada vez deixa cair um grão no fogo e sai; a fila anda.
func _queimar_incenso() -> void:
	for vez in _fila.size():
		await _esperar(1.2)
		var soldado := _fila[vez]
		var fogo := Quartel.ALTAR + Vector3(0, 1.25, 0)
		soldado.olhar(fogo)
		await soldado.tocar(func() -> Vector3: return fogo + Vector3(0.12, 0.1, 0), 0.5)
		_som("quartel_incenso", -17.0)
		create_tween().tween_property(_fogo, "light_energy", 1.2, 0.8).from(4.0)
		_soltar_baforada()
		soldado.soltar(0.4)
		soldado.olhar(null)
		await _esperar(0.4)
		soldado.andar_por([soldado.position + Vector3(-0.3, 0, -1.7), Vector3(34, 0, Quartel.ALTAR.z - 1.6)] as Array[Vector3], 1.7)
		for i in range(vez + 1, _fila.size()):
			_fila[i].andar_por([_lugar_na_fila(i - vez - 1)] as Array[Vector3], 1.1)


# Prática: acertos, erros e derrota


func _comecar_parte(nova: Parte) -> void:
	parte = nova
	marcou.emit(Parte.keys()[nova].to_lower())
	_lado.call("abrir", ABERTURA_DA_CAMERA[nova])
	santo.tirar_controle()
	_retorno = Vector3(santo.global_position.x, 0.02, 0)
	turma.copiando = nova in [Parte.CORTE, Parte.DEFESA, Parte.ESQUIVA, Parte.ESCUDO]


## "Agora comigo": o jogador repete até acertar o número pedido de vezes.
func _praticar(acao: String, dica: String, meta: int, travadas: Array[String], chamar := true) -> void:
	_preparar_pratica(acao, dica, travadas, meta)
	if chamar:
		_chamar_a_turma()
	while certos < meta:
		await get_tree().process_frame
	_terminar_pratica()
	if parte == Parte.DEFESA:
		# O recruta continua atacando até a próxima ordem.
		santo.defender(true)
	await _esperar(1.1)
	painel.esconder()


func _preparar_pratica(acao: String, dica: String, travadas: Array[String], meta: int) -> void:
	certos = 0
	_meta = meta
	santo.travadas = travadas
	_retorno = Vector3(santo.global_position.x, 0.02, 0)
	painel.mostrar("sua_vez", acao, FalasTreino.DICAS[dica], "0 / %d" % meta if meta > 1 else "")
	_barras.visible = true
	praticando = true
	santo.dar_controle()


func _terminar_pratica() -> void:
	praticando = false
	santo.tirar_controle()
	santo.curar_tudo()
	_barras.visible = false


func _chamar_a_turma() -> void:
	await _falar(santo.boneco, "agora_comigo", 0.0, true)


func _acertou() -> void:
	certos += 1
	if _meta > 1:
		painel.contar(mini(certos, _meta), _meta)
	painel.piscar(true)
	marcou.emit("acertou")
	turma.acertar()


func _errou() -> void:
	if _tempo < _sem_erro_ate:
		return
	_sem_erro_ate = _tempo + 2.2
	erros += 1
	painel.piscar(false)
	marcou.emit("errou")
	turma.errar()
	_valente_ri()


func _valente_ri() -> void:
	valente.rindo = true
	valente.sorriso = 1.0
	_balao(valente, Vector3(0, 2.05, 0), FalasTreino.RISO, 1.4)
	await _esperar(1.5)
	valente.rindo = false


## A imagem congela, o som some, e o anjo fala. Depois o santo volta ao ponto anterior.
func _ao_ser_derrotado() -> void:
	if _derrotado:
		return
	_derrotado = true
	derrotas += 1
	marcou.emit("derrota")
	await get_tree().create_timer(0.5, true, false, true).timeout
	Impacto.tempo_normal()
	Vozes.silenciar_o_jogo(true)
	get_tree().paused = true
	var sorteio := randi() % FalasTreino.DERROTA.size()
	if sorteio == _ultima_derrota:
		sorteio = (sorteio + 1) % FalasTreino.DERROTA.size()
	_ultima_derrota = sorteio
	var fala := FalasTreino.DERROTA[sorteio]
	faixa.esconder()
	legenda.mostrar(fala)
	await get_tree().create_timer(legenda.duracao(fala), true).timeout
	legenda.esconder()
	get_tree().paused = false
	Vozes.silenciar_o_jogo(false)
	santo.reaparecer(_retorno)
	if recruta.is_physics_processing():
		var vida := recruta.vida
		recruta.global_position.x = _retorno.x + 3.0 * recruta_do_lado()
		recruta.descansar()
		recruta.vida = vida
	_derrotado = false


func recruta_do_lado() -> float:
	return signf(recruta.global_position.x - _retorno.x) if recruta.global_position.x != _retorno.x else 1.0


# Gente


func _acordar(guarda: Inimigo) -> void:
	guarda.boneco.olhar(null)
	guarda.set_physics_process(true)


## Fim da luta: ele larga a posição de combate e anda até o lugar dele, atrás da linha do santo.
func _voltar_a_posicao(guarda: Inimigo, x: float, z: float) -> void:
	guarda.set_physics_process(false)
	guarda.descansar()
	guarda.velocity = Vector3.ZERO
	guarda.boneco.aviso = Color.TRANSPARENT
	guarda.boneco.posar_para({"empunhando": 0.0, "inclinacao": 0.0, "guarda": 0.0}, 0.4)
	await _levar(guarda, Vector3(x, 0, z), 0.9)


func _ao_plano(guarda: Inimigo, x: float) -> void:
	await _levar(guarda, Vector3(x, 0, 0), 1.3)


func _levar(guarda: Inimigo, ponto: Vector3, duracao: float) -> void:
	var andar := create_tween()
	andar.tween_property(guarda, "global_position", ponto, duracao)
	await andar.finished


func _voltar_ao_lugar(x: float) -> void:
	await santo.ir_ate(x, 1.6)
	santo.direcao = 1.0


func _lugar_do_valente() -> Vector3:
	return Vector3(santo.global_position.x - 1.5, 0, -1.25)


## Valente anda um pouco atrás, sem entrar na frente do jogador.
func _valente_acompanha(delta: float) -> void:
	var alvo := _lugar_do_valente()
	if parte == Parte.ABERTURA:
		alvo.x = santo.global_position.x + 0.9
	var falta := Vector2(alvo.x - valente.position.x, alvo.z - valente.position.z)
	var longe := falta.length() > (0.7 if parte != Parte.ABERTURA else 0.15)
	if not longe and _valente_parado:
		return
	_valente_parado = falta.length() < 0.1
	var passo := (falta * 3.0).limit_length(4.0) * delta
	valente.position.x += passo.x
	valente.position.z += passo.y
	var rumo := -PI / 2
	if passo.length() > 0.5 * delta:
		rumo = atan2(-passo.x, -passo.y)
	valente.rotation.y = lerp_angle(valente.rotation.y, rumo, minf(6.0 * delta, 1.0))
