class_name CenaDeLuta
extends CenaDeExploracao
## Cena de fase dividida em partes, em que se anda, se conversa e se luta. Cuida das partes, das tomadas, das
## barras, dos grupos de inimigos, da volta depois da derrota e dos abrigos. Cada cena herda daqui.
## Segurar Enter pula para a parte seguinte.

const CENA_DO_GUARDA := "res://cenas/guarda.tscn"
const ESTILOS := "res://estilos/inimigos/%s.tres"
const VELOCIDADE_NA_LUTA := 4.6
## Balões da luta, que se revezam. São as "falas soltas" do roteiro.
const AO_VER := {"en": "Who goes there?", "pt": "Quem vem lá?"}
const TONTO: Array[Dictionary] = [{"en": "Wait...", "pt": "Espera..."}, {"en": "My head...", "pt": "Minha cabeça..."}]
const RENDIDO: Array[Dictionary] = [{"en": "Enough! I yield.", "pt": "Chega! Eu me rendo."}, {"en": "I can’t take any more.", "pt": "Não aguento mais."}]
const NO_CHAO := {"en": "Why didn’t he kill me?", "pt": "Por que ele não me matou?"}

## Parte em que a próxima cena começa. Volta a zero depois de usada, para o R recomeçar do início.
static var comecar_em := 0

var parte := 0
var derrotas := 0
## Todos os inimigos que a cena já criou.
var guardas: Array[Inimigo] = []
## Os que estão na luta de agora.
var na_luta: Array[Inimigo] = []
var pessoas: Dictionary[String, Cidadao] = {}

var _estilo: EstiloSanto
var _icones: IconesDeLuta
var _derrotado := false
var _abrigos: Array[Interacao] = []
var _tomadas_prontas: Dictionary[String, Camera3D] = {}
var _tontos: Array[Inimigo] = []
var _avisou_tonto := 0
var _dica_do_tonto := false
var _avisou_no_chao := false
## Velocidade fora do abrigo, para devolver ao sair dele.
var _velocidade := 3.0

@onready var _barras: Control = $Tela/Barras
@onready var _vida: ColorRect = $Tela/Barras/Vida/Valor
@onready var _folego: ColorRect = $Tela/Barras/Folego/Valor


# O que cada cena define


func _quantas_partes() -> int:
	return 1


## Cada tomada é [onde a câmera fica, para onde olha, abertura].
func _tomadas() -> Dictionary:
	return {}


## Cria pessoas e pontos e põe cada um no lugar da parte em que a cena começa.
func _montar_cena() -> void:
	pass


## A sequência, a partir da parte em que a cena começou.
func _tocar_partes() -> void:
	pass


# Partes


func _preparar() -> void:
	parte = comecar_em
	comecar_em = 0
	_estilo = santo.estilo.duplicate()
	santo.trocar_estilo(_estilo)
	santo.collision_mask |= CAMADA_DAS_CERCAS
	santo.tirar_controle()
	santo.morreu.connect(_ao_ser_derrotado)
	santo.boneco.mostrar_arma(false)
	santo.boneco.mostrar_escudo(false)
	_ocupado = true
	_interacoes.pausado = true
	_travar([])
	_barras.visible = false
	var molduras := MoldurasDeLuta.new()
	molduras.santo = santo
	_barras.add_child(molduras)
	_icones = IconesDeLuta.new()
	_barras.add_child(_icones)
	var tomadas := _tomadas()
	for nome: String in tomadas:
		_criar_tomada(nome, tomadas[nome][0], tomadas[nome][1], tomadas[nome][2])
	_montar_cena()
	_lado.call("centralizar")
	if _camera.tomada == null:
		_camera.enquadrar(_lado)
	_camera.make_current()


func _tocar_cenas() -> void:
	await _tocar_partes()
	pular()


func _comecar_parte(qual: int, nome: String) -> void:
	parte = qual
	marcou.emit(nome)


## Vai para a parte seguinte; na última, termina a cena.
func pular() -> void:
	if parte >= _quantas_partes() - 1:
		super()
		return
	comecar_em = parte + 1
	# Dentro de um teste, a cena não é a principal e só avisa.
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
	else:
		terminou.emit()


# Câmera


func _criar_tomada(nome: String, onde: Vector3, alvo: Vector3, abertura: float) -> void:
	var tomada := Camera3D.new()
	tomada.name = nome
	tomada.fov = abertura
	add_child(tomada)
	tomada.look_at_from_position(onde, alvo)
	_tomadas_prontas[nome] = tomada


func tomada(nome: String) -> Camera3D:
	return _tomadas_prontas[nome]


## Movimento sem corte. A fala que vem depois só começa quando a câmera chega.
func _ver(nome: String, duracao: float) -> void:
	await _camera.mover(tomada(nome), duracao)


## Corte, só com a tela escura ou no primeiro quadro.
func _cortar_para(nome: String) -> void:
	_camera.enquadrar(tomada(nome))


func _de_lado(deslocamento: Vector3) -> void:
	_lado.set("deslocamento", deslocamento)


# Gente


func _pessoa(nome: String, onde: Vector3, giro := 0.0) -> Cidadao:
	var quem := Elenco.criar(nome)
	quem.position = onde
	quem.rotation.y = giro
	add_child(quem)
	pessoas[nome] = quem
	return quem


func _por(quem: Node3D, onde: Vector3, giro: float) -> void:
	if quem is Cidadao:
		(quem as Cidadao).ir([] as Array[Vector3])
	quem.position = onde
	quem.rotation.y = giro


## Anda por estes pontos e fica virado para "virar".
func _mandar(quem: Cidadao, pontos: Array, velocidade := 1.2, virar: Variant = null) -> void:
	var caminho: Array[Vector3] = []
	caminho.assign(pontos)
	quem.ir(caminho, velocidade, virar)


func _todos_olham(quem: Array, alvo: Variant) -> void:
	for boneco: Boneco in quem:
		boneco.olhar(alvo)


## Todos traçam o sinal na testa, cada um no seu tempo.
func _fazer_o_sinal(quem: Array) -> void:
	for i in quem.size():
		_sinal_atrasado(quem[i], 0.13 * i)
	await _esperar(0.13 * quem.size() + 2.4)


func _sinal_atrasado(quem: Combatente, espera: float) -> void:
	await _esperar(espera + 0.01)
	await quem.fazer_sinal(1.0)


# Inimigos


## Ele nasce parado no lugar, à espera de _vencer() ou da Ronda.
func _inimigo(tipo: String, onde: Vector3, numero: int, para_a_direita := false) -> Inimigo:
	var guarda: Inimigo = (load(CENA_DO_GUARDA) as PackedScene).instantiate()
	guarda.estilo = load(ESTILOS % tipo)
	guarda.position = onde
	guarda.sentinela = true
	guarda.olha_para_direita = para_a_direita
	var corpo := guarda.get_node("Visual/Boneco") as Combatente
	Elenco.fardar(corpo, numero)
	corpo.arma = Combatente.Arma.ACO
	corpo.escudo = true
	match tipo:
		"lanceiro":
			corpo.arma = Combatente.Arma.LANCA
			corpo.escudo = false
		"arqueiro":
			corpo.arma = Combatente.Arma.NENHUMA
			corpo.escudo = false
			corpo.arco = true
		"blindado":
			corpo.cor_roupa = Color(0.5, 0.52, 0.56)
			corpo.gorro = false
			corpo.elmo = true
		"valente":
			Elenco.vestir(corpo, "Valente")
	add_child(guarda)
	guarda.set_physics_process(false)
	guarda.set_meta("posto", onde)
	guarda.caiu.connect(_ao_cair_guarda.bind(guarda))
	guardas.append(guarda)
	return guarda


## Quem entrou no espaço da luta não sai mais dele, e quem perdeu o santo de vista volta a procurá-lo.
func _segurar_na_luta() -> void:
	for guarda in na_luta:
		if not guarda.vivo():
			continue
		var x := guarda.global_position.x
		if x > _cercado.x + 0.2 and x < _cercado.y - 0.2:
			guarda.collision_mask |= CAMADA_DAS_CERCAS
			if guarda.conduzido:
				guarda.entrar_na_luta()
		elif guarda.collision_mask & CAMADA_DAS_CERCAS == 0:
			guarda.conduzir(4.2 if x < _cercado.x + 1.0 else -4.2)
			continue
		if guarda.estado == Inimigo.Estado.PATRULHA and not guarda.conduzido and not _derrotado and guarda.is_physics_processing():
			guarda.entrar_na_luta()


func _voltar_ao_posto(guarda: Inimigo) -> void:
	guarda.collision_mask &= ~CAMADA_DAS_CERCAS
	guarda.set_physics_process(false)
	guarda.reviver()
	guarda.global_position = guarda.get_meta("posto")
	guarda.visible = true
	_tontos.erase(guarda)


## Tira da cena quem ainda não entrou na luta.
func _esconder(quais: Array[Inimigo], sim := true) -> void:
	for guarda in quais:
		guarda.visible = not sim
		guarda.set_physics_process(false)


## Quem está fora de cena não aparece nem barra o caminho.
func _tirar_de_cena(quais: Array[Inimigo], sim: bool) -> void:
	for guarda in quais:
		guarda.visible = not sim
		if sim:
			guarda.remove_from_group("inimigos")
		else:
			guarda.add_to_group("inimigos")


## Arma na mão, barras na tela e todos os golpes liberados.
func _preparar_para_lutar(sim: bool) -> void:
	santo.boneco.mostrar_arma(sim)
	santo.boneco.mostrar_escudo(sim)
	_barras.visible = sim
	_velocidade = VELOCIDADE_NA_LUTA if sim else 3.0
	_estilo.velocidade = _velocidade
	if sim:
		santo.travadas = []
	else:
		_travar([])


## Luta até todos do grupo saírem. Quando o santo cai, o anjo fala, e o grupo recomeça dos seus postos.
func _vencer(grupo: Array[Inimigo], volta: Vector3, nome := "luta") -> void:
	na_luta = grupo
	_derrotado = false
	_ocupado = false
	_interacoes.pausado = false
	_preparar_para_lutar(true)
	santo.dar_controle()
	marcou.emit("comeca_" + nome)
	while true:
		for guarda in grupo:
			guarda.visible = true
			guarda.set_physics_process(true)
			if guarda.vivo() and not guarda.em_combate():
				guarda.entrar_na_luta()
		if await _ate_o_fim(grupo):
			break
		painel.esconder()
		await _ouvir_o_anjo()
		for guarda in grupo:
			_voltar_ao_posto(guarda)
		_ao_recomecar(volta)
		santo.reaparecer(volta)
		santo.direcao = 1.0 if grupo[0].global_position.x > volta.x else -1.0
		_derrotado = false
		marcou.emit("recomeca_" + nome)
	na_luta = []
	marcou.emit("venceu_" + nome)


## Para a cena arrumar o que mais tiver mudado antes de a luta recomeçar.
func _ao_recomecar(_volta: Vector3) -> void:
	pass


func _ate_o_fim(grupo: Array[Inimigo]) -> bool:
	while grupo.any(func(guarda: Inimigo) -> bool: return guarda.vivo()):
		if _derrotado:
			return false
		await get_tree().process_frame
	await _esperar(0.9)
	return not _derrotado


func _curar(quanto: int) -> void:
	santo.vida = mini(santo.vida + quanto, santo.estilo.vida)


func _ao_ser_derrotado() -> void:
	if _derrotado:
		return
	_derrotado = true
	derrotas += 1
	marcou.emit("derrota")


func _ao_cair_guarda(guarda: Inimigo) -> void:
	marcou.emit("caiu")
	if guarda.rendido:
		_balao(guarda, Vector3(0, 1.5, 0), RENDIDO[guardas.find(guarda) % 2], 1.8)
	elif not _avisou_no_chao and guarda in na_luta:
		_avisou_no_chao = true
		await _esperar(1.2)
		if is_instance_valid(guarda):
			_balao(guarda, Vector3(0, 1.0, 0), NO_CHAO, 2.2)


func _vigiar_tontos() -> void:
	if na_luta.is_empty():
		_tontos.clear()
	for guarda in na_luta:
		if guarda.tonto() and guarda not in _tontos:
			_tontos.append(guarda)
			_balao(guarda, Vector3(0, 2.5, 0), TONTO[_avisou_tonto % 2], 1.4)
			_avisou_tonto += 1
			if _avisou_tonto <= 2:
				painel.mostrar("", "golpe_escudo", _dica("tonto"))
				_dica_do_tonto = true
		elif not guarda.tonto():
			_tontos.erase(guarda)
	# Sem esperar por um guarda só: ele pode sair da cena enquanto está tonto.
	if _dica_do_tonto and _tontos.is_empty():
		_dica_do_tonto = false
		if painel.mostra(_dica("tonto")):
			painel.esconder()


# Abrigos


## Vão de porta ou pilar: segurar "cima" encolhe o santo junto à parede.
func _abrigo(nome: String, onde: Vector3, dica: String) -> Interacao:
	var marca := _marca(onde.x)
	marca.position.y = onde.y
	var abrigo := _ponto(nome, marca, dica, Callable())
	abrigo.acao = "cima"
	abrigo.alcance = 0.9
	_abrigos.append(abrigo)
	return abrigo


func _abrigar(delta: float) -> void:
	var perto: Interacao = null
	if santo.no_controle and santo.estado == Santo.Estado.NORMAL and santo.is_on_floor() and Input.is_action_pressed("cima"):
		for abrigo in _abrigos:
			if abrigo.ativa and abrigo.alcanca(santo.global_position):
				perto = abrigo
	if perto == null:
		if santo.abrigado:
			santo.abrigado = false
			_estilo.velocidade = _velocidade
		if santo.no_controle:
			santo.boneco.global_position.z = move_toward(santo.boneco.global_position.z, 0.0, 6.0 * delta)
			santo.boneco.agachado = move_toward(santo.boneco.agachado, 0.0, 5.0 * delta)
		return
	if not santo.abrigado:
		santo.abrigado = true
		_estilo.velocidade = 0.01
		marcou.emit("abrigou")
	santo.global_position.x = move_toward(santo.global_position.x, perto.global_position.x, 5.0 * delta)
	santo.boneco.global_position.z = move_toward(santo.boneco.global_position.z, -1.55, 6.0 * delta)
	santo.boneco.agachado = move_toward(santo.boneco.agachado, 0.7, 5.0 * delta)


# Sempre


func _process(_delta: float) -> void:
	_vida.scale.x = maxf(float(santo.vida) / santo.estilo.vida, 0.0)
	_folego.scale.x = maxf(santo.folego / santo.estilo.folego, 0.0)


func _physics_process(delta: float) -> void:
	if not _abrigos.is_empty():
		_abrigar(delta)
	if narrador != null:
		narrador.em_luta = not na_luta.is_empty()
	_vigiar_tontos()
	if not na_luta.is_empty():
		_segurar_na_luta()
