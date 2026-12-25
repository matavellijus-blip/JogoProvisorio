class_name CenaOFim
extends CenaDeLuta
## Cena S9 da fase de São Sebastião: "O fim". Ele anda entre duas fileiras de soldados com bastões e é morto no
## hipódromo do palácio. O botão de comandar fica aceso o tempo todo: ele pode parar aquilo, e não para.
## Da Paixão: a ordem, o hipódromo, os bastões e o corpo no esgoto. Valente, os recrutas e o botão são criação.
## Nota do roteiro: sem câmera lenta, sem música, sem ângulo bonito.

enum Parte { CAMINHO, VALENTE, GOLPES, DEPOIS }
enum Postura { DE_PE, DE_JOELHOS, DE_QUATRO, NO_CHAO }

const PASSO := 1.35
const X_DE_VALENTE := 99.0
const X_DO_FIM := X_DE_VALENTE - 1.1
const FILEIRA := 13
const ESPACO := 1.7
## O recruta curioso do treino.
const RECRUTA := 8
const QUEM_BATE := 7
## Distância dos que batem até o meio do corpo dele, que está um pouco à frente dos joelhos.
const RODA := Vector2(1.5, 1.38)
const MEIO := X_DO_FIM + 0.2
## Depois da tela preta: a espera antes de cada pancada. Os homens se cansam, e o último golpe demora.
const NO_ESCURO: Array[float] = [0.7, 0.45, 0.8, 0.4, 0.95, 0.5, 0.45, 1.1, 0.7, 1.3, 0.55, 1.6, 1.2, 2.3, 3.2]
const PASSO_DO_RASTRO := 0.8

var postura := Postura.DE_PE
var golpes := 0
var usou_o_botao := false
var parado := false

var _claridade: Claridade
var _botao: BotaoDeComandar
var _fileiras: Array[Cidadao] = []
var _roda: Array[Cidadao] = []
var _escolta: Array[Cidadao] = []
var _batendo := false
var _luz_agora := 0.75
var _mancha_no_chao: ManchaDeSangue
var _escuro := false
var _reacao: Tween
var _vez := 0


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
		"DePe": [Vector3(x - 0.9, y + 1.25, 3.4), Vector3(x + 0.0, y + 1.0, 0), 44.0],
		"DeJoelhos": [Vector3(x + 1.7, y + 0.95, 2.4), Vector3(x + 0.05, y + 0.72, 0), 42.0],
		"DeQuatro": [Vector3(x + 2.0, y + 0.42, 1.75), Vector3(x + 0.35, y + 0.45, -0.05), 40.0],
		"NoChao": [Vector3(x + 1.5, y + 0.42, 2.0), Vector3(x + 0.35, y + 0.3, 0), 42.0],
		"Sair": [Vector3(x + 5.2, y + 0.75, 2.75), Vector3(x + 4.4, y + 0.6, 0.2), 42.0],
		"Olhar": [Vector3(x + 1.7, y + 1.5, 2.4), Vector3(x, y + 1.1, 0), 42.0],
		"Depois": [Vector3(x + 0.6, y + 1.5, 5.2), Vector3(x + 0.1, y + 0.5, -0.4), 46.0],
		"Alto": [Vector3(x + 5.0, y + 21.0, 9.5), Vector3(x + 9.0, y, -1.0), 50.0],
	}


# Preparação


func _exit_tree() -> void:
	super()
	Impacto.detalhado = false


func _montar_cena() -> void:
	Impacto.detalhado = true
	_estilo.velocidade = PASSO
	var boneco := santo.boneco
	boneco.vestir_manto(false)
	boneco.mostrar_cinto(false)
	boneco.inclinacao = -5.0
	boneco.segurando = 1.0
	_claridade = Claridade.new()
	_claridade.no_rosto = false
	_claridade.forca = 0.45
	santo.add_child(_claridade)
	_botao = BotaoDeComandar.new()
	_botao.dica = _dica("comandar")
	$Tela.add_child(_botao)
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
	if _batendo:
		_claridade.forca = move_toward(_claridade.forca, _luz_agora, delta * 0.4)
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


## De pé, ele espera. O primeiro golpe o põe de joelhos, outro o põe de quatro, e ele tenta não cair. Caído, continuam
## a bater. A câmera sai de lado, a tela fica preta, e só restam as pancadas (pedido de Rafael, 25/12/2026).
func _golpes() -> void:
	_comecar_parte(Parte.GOLPES, "golpes")
	if santo.no_controle:
		_parar_o_jogo()
	_botao.acender()
	_batendo = true
	_camera.sacode = 1.0
	santo.boneco.mudar_humor(0.35, 2.0)
	_luz_agora = 0.6
	santo.boneco.olhar(Vector3(X_DO_FIM + 3.0, Palatino.Y_DO_ALTO + 1.2, 1.6))
	_fechar_a_roda()
	if Ajustes.martirio_escuro:
		_escuro = true
		await _escurecer(1.6)
	else:
		await _ver("DePe", 2.2)
	await _esperar(1.8)
	await _de_pe()
	await _de_joelhos()
	await _de_quatro()
	await _no_chao()
	await _so_as_pancadas()


## Sete homens saem das fileiras e ficam em volta dele. Os outros não se mexem.
func _fechar_a_roda() -> void:
	var perto := _fileiras.duplicate()
	perto.sort_custom(func(um: Cidadao, outro: Cidadao) -> bool: return absf(um.position.x - X_DO_FIM) < absf(outro.position.x - X_DO_FIM))
	var recruta := _fileiras.filter(func(quem: Cidadao) -> bool: return quem == _o_recruta())
	perto = recruta + perto.filter(func(quem: Cidadao) -> bool: return quem != _o_recruta())
	for i in QUEM_BATE:
		var quem: Cidadao = perto[i]
		# Ninguém fica entre ele e a câmera.
		var volta := lerpf(0.3, PI + 0.04, float(i) / (QUEM_BATE - 1))
		var onde := Vector3(MEIO + cos(volta) * RODA.x, Palatino.Y_DO_ALTO, -sin(volta) * RODA.y)
		_mandar(quem, [onde], 1.3, Vector3(MEIO, Palatino.Y_DO_ALTO, 0))
		quem.olhar(santo.boneco)
		quem.mudar_humor(-0.5, 0.5)
		_roda.append(quem)


## Na fileira, o número dele é o mesmo do treino.
func _o_recruta() -> Cidadao:
	return _fileiras[RECRUTA / 2]


func _mudar_postura(qual: Postura, tomada_dela := "", duracao := 1.0) -> void:
	postura = qual
	marcou.emit(["em_pe", "de_joelhos", "de_quatro", "no_chao"][qual])
	if tomada_dela != "" and not _escuro:
		_camera.mover(tomada(tomada_dela), duracao)


## Ninguém quer ser o primeiro. Quem está atrás dele começa.
func _de_pe() -> void:
	_mudar_postura(Postura.DE_PE)
	await _esperar(2.4)
	await _bater(_roda.back(), "paulada_alta", Vector2(0.0, 0.14), 1.7, 0.95)
	_abrir_as_feridas()
	_reagir({"inclinacao": 9.0, "segurando": 0.0}, 0.12)
	await _esperar(0.14)
	_reagir({"ajoelhado": 1.0, "inclinacao": -24.0}, 0.3)
	santo.boneco.mudar_humor(1.0, 0.3)
	await _esperar(0.26)
	_cair_no_chao(0.45)


func _de_joelhos() -> void:
	_mudar_postura(Postura.DE_JOELHOS, "DeJoelhos", 1.8)
	await _esperar(1.5)
	_reagir({"inclinacao": -8.0}, 1.2)
	await _esperar(0.9)
	await _bater(_quem_bate(), "paulada_alta", Vector2(-0.08, 0.28), 1.1)
	await _esperar(1.3)
	await _bater(_quem_bate(), "paulada_de_lado", Vector2(-0.09, 0.14), 1.1)
	await _esperar(1.1)
	await _quebrar_o_braco()
	_vozes()
	for espera: float in [1.5, 1.1, 1.4, 0.8]:
		await _esperar(espera)
		await _bater(_quem_bate(), "paulada_alta" if _vez % 2 == 0 else "paulada_de_lado", Vector2(randf_range(-0.09, 0.05), randf_range(0.12, 0.28)), randf_range(1.0, 1.25))
	while not legenda_livre():
		await get_tree().process_frame
	await _esperar(0.5)
	# Nas costas, com toda a força: ele vai com as mãos ao chão.
	await _bater(_roda.back(), "paulada_alta", Vector2(0.0, 0.26), 1.6, 0.7)
	_reagir({"de_quatro": 1.0, "cotovelos_cedem": 0.75, "cabeca_erguida": -1.0, "apontando": 0.0}, 0.26)
	await _esperar(0.24)
	_cair_no_chao(0.5)


## Cada golpe dobra os cotovelos dele, e ele torna a esticar os braços, cada vez mais devagar.
func _de_quatro() -> void:
	_mudar_postura(Postura.DE_QUATRO, "DeQuatro", 2.2)
	await _esperar(0.5)
	await _reerguer(1.7, 0.1)
	await _bater(_quem_bate(), "paulada_baixa", Vector2(0.0, 0.2), 1.1)
	await _esperar(0.35)
	await _reerguer(1.3, -0.3)
	await _bater(_quem_bate(), "pontape", Vector2(-0.1, 0.16), 1.3)
	await _esperar(0.4)
	await _bater(_quem_bate(), "paulada_baixa", Vector2(0.03, 0.12), 1.1, 0.4)
	await _esperar(0.3)
	await _bater(_quem_bate(), "paulada_baixa", Vector2(-0.04, 0.24), 1.2, 0.4)
	await _esperar(0.5)
	# Eles param um instante, porque ele ergue a cabeça.
	await _reerguer(2.4, 0.9)
	marcou.emit("resiste")
	await _esperar(1.7)
	for espera: float in [0.0, 0.1, 0.05, 0.2]:
		await _esperar(espera)
		await _bater(_quem_bate(), "paulada_baixa", Vector2(randf_range(-0.05, 0.05), randf_range(0.08, 0.28)), 1.15, 0.36)
	await _reerguer(1.5, -0.6)
	await _bater(_quem_bate(), "paulada_baixa", Vector2(0.0, 0.27), 1.8, 0.75)
	_reagir({"de_brucos": 1.0, "cotovelos_cedem": 1.0}, 0.26)
	await _esperar(0.2)
	_cair_no_chao(0.8)
	marcou.emit("caiu")


## Ele ainda tenta apoiar as mãos, e não deixam. Então a câmera vai embora, porque ninguém devia olhar.
func _no_chao() -> void:
	_mudar_postura(Postura.NO_CHAO, "NoChao", 2.2)
	await _esperar(1.5)
	_reagir({"de_brucos": 0.45, "cabeca_erguida": -0.4}, 1.7)
	await _esperar(1.75)
	await _bater(_quem_bate(), "paulada_no_chao", Vector2(0.0, 0.26), 1.7, 0.45)
	_reagir({"de_brucos": 1.0}, 0.16)
	await _esperar(0.12)
	_cair_no_chao(0.6)
	_o_recruta_nao_aguenta()
	for espera: float in [0.7, 0.35, 0.5, 0.2, 0.4, 0.15, 0.3]:
		await _esperar(espera)
		await _mais_uma()
	marcou.emit("camera_sai")
	if not _escuro:
		_camera.mover(tomada("Sair"), 4.6)
	for espera: float in [0.2, 0.3, 0.15]:
		await _esperar(espera)
		await _mais_uma()
	if not _escuro:
		_escurecer(1.7)
	for espera: float in [0.3, 0.15, 0.35]:
		await _esperar(espera)
		await _mais_uma()
	while _cortina.color.a < 1.0:
		await get_tree().process_frame


func _mais_uma() -> void:
	await _bater(_quem_bate(), "pontape" if _vez % 4 == 3 else "paulada_no_chao", Vector2(randf_range(-0.06, 0.06), randf_range(0.0, 0.28)), randf_range(1.0, 1.4), randf_range(0.34, 0.46))


## A tela está preta. O vento some, e só se ouvem os bastões, cada vez mais espaçados, até não haver nem isso.
func _so_as_pancadas() -> void:
	_escuro = true
	_botao.apagar()
	_ambiente("casa_vento", -60.0, 1.2)
	marcou.emit("preto")
	for i in NO_ESCURO.size():
		await _esperar(NO_ESCURO[i])
		golpes += 1
		var ultimo := i == NO_ESCURO.size() - 1
		_som_de_pancada(1.6 if ultimo else randf_range(0.9, 1.3))
	_batendo = false
	marcou.emit("ultimo")
	await _esperar(4.0)
	marcou.emit("silencio")
	_claridade.queue_free()


## Um golpe inteiro de um dos homens. Volta no instante em que acerta; ele termina o movimento sozinho.
## "onde" é nas costas dele, em partes da altura: para a direita e para cima do quadril.
func _bater(quem: Cidadao, movimento: String, onde: Vector2, forca: float, preparo := 0.55) -> void:
	golpes += 1
	var boneco := santo.boneco
	quem.set_meta("batendo", true)
	quem.duas_maos = movimento != "pontape"
	quem.mira = null
	quem.momento = 0.0
	quem.movimento = movimento
	quem.ir([] as Array[Vector3], 1.0, boneco.ponto_das_costas(onde.x, onde.y) * Vector3(1, 0, 1) + Vector3.UP * quem.position.y)
	await quem.create_tween().set_trans(Tween.TRANS_SINE).tween_property(quem, "momento", 1.0, preparo).finished
	if movimento != "pontape":
		quem.mira = boneco.ponto_das_costas(onde.x, onde.y)
	_som("golpe", -13.0)
	await quem.create_tween().tween_property(quem, "momento", 1.95, 0.13).finished
	_apanhar(quem, onde, forca, movimento)
	_recolher(quem)


func _recolher(quem: Cidadao) -> void:
	await quem.create_tween().tween_property(quem, "momento", 3.0, 0.75).finished
	quem.movimento = ""
	quem.set_meta("batendo", false)


## Um de cada vez, sem ordem certa. Quem ainda não recolheu o bastão espera.
func _quem_bate() -> Cidadao:
	for i in _roda.size():
		_vez += 3 if _vez % 5 != 0 else 2
		var quem := _roda[_vez % _roda.size()]
		if not quem.get_meta("batendo", false):
			return quem
	return _roda[0]


func _som_de_pancada(forca: float) -> void:
	_som("fim_pancada_%d" % randi_range(1, 5), lerpf(-6.0, 1.0, clampf(forca - 0.8, 0.0, 1.0)))


func _apanhar(quem: Cidadao, onde: Vector2, forca: float, movimento: String) -> void:
	var boneco := santo.boneco
	var lado := signf(quem.position.x - santo.global_position.x)
	if movimento == "pontape":
		_som("fim_pontape", 0.0)
	else:
		_som_de_pancada(forca)
	boneco.levar_pancada(forca * (-1.3 if postura != Postura.DE_JOELHOS or lado < 0.0 else 1.0))
	if not _escuro:
		Impacto.tremer(0.3 * forca)
	Impacto.espirrar(boneco.ponto_das_costas(onde.x, onde.y), Impacto.SANGUE, roundi(18 * forca), -lado)
	Impacto.poeira(boneco.ponto_das_costas(onde.x, onde.y), 0.18)
	_luz_agora = minf(_luz_agora + 0.006, 0.8)
	_claridade.pulsar(0.2, 0.5)
	if golpes > 1:
		_ferir_as_costas(onde)
	boneco.ensanguentar(minf(0.12 + 0.024 * golpes, 0.85))
	if golpes % 3 == 0:
		_ferir(golpes)
	match postura:
		Postura.DE_JOELHOS:
			_reagir({"inclinacao": -34.0 if lado <= 0.0 else -4.0}, 0.09, {"inclinacao": -12.0}, 1.1)
		Postura.DE_QUATRO:
			_reagir({"cotovelos_cedem": clampf(0.55 * forca, 0.4, 1.0), "cabeca_erguida": -1.0}, 0.09)
		Postura.NO_CHAO:
			_escurecer_a_grama()


## O corpo vai a uma pose e, se houver "volta", retorna devagar. Uma reação nova interrompe a de antes.
func _reagir(pose: Dictionary, duracao: float, volta := {}, duracao_da_volta := 1.0) -> void:
	if _reacao != null:
		_reacao.kill()
	_reacao = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for parte_do_corpo: String in pose:
		_reacao.tween_property(santo.boneco, parte_do_corpo, pose[parte_do_corpo], duracao)
	if volta.is_empty():
		return
	_reacao.chain().tween_interval(0.12)
	_reacao.chain()
	for parte_do_corpo: String in volta:
		_reacao.tween_property(santo.boneco, parte_do_corpo, volta[parte_do_corpo], duracao_da_volta)


## Ele estica os braços de novo. No meio do caminho, eles tremem.
func _reerguer(duracao: float, cabeca: float) -> void:
	_reagir({"cotovelos_cedem": 0.45, "cabeca_erguida": lerpf(-1.0, cabeca, 0.3)}, duracao * 0.45)
	await _esperar(duracao * 0.45)
	_reagir({"cotovelos_cedem": 0.58}, duracao * 0.12)
	await _esperar(duracao * 0.12)
	_reagir({"cotovelos_cedem": 0.0, "cabeca_erguida": cabeca}, duracao * 0.43)
	await _esperar(duracao * 0.43)


## Joelhos, mãos ou peito batem no chão e levantam terra.
func _cair_no_chao(forca: float) -> void:
	_som("fim_tombo", lerpf(-7.0, 0.0, forca))
	Impacto.poeira(Vector3(MEIO, Palatino.Y_DO_ALTO + 0.05, 0.1), forca)
	if not _escuro:
		Impacto.tremer(0.35 * forca)
	santo.boneco.sujar(0.5 + 0.5 * forca)


## O primeiro golpe pega nas costas, onde as feridas das flechas mal fecharam.
func _abrir_as_feridas() -> void:
	for i in [0, 2, 5, 7, 8, 12, 14]:
		_marca_de_sangue(FlechaCravada.FERIDAS[i][0], (FlechaCravada.FERIDAS[i][1] as Vector3) * Vector3(1, 1, -1.3), 0.034)
		_marca_de_sangue(FlechaCravada.FERIDAS[i][0], FlechaCravada.FERIDAS[i][1], 0.024)


## O pano se abre e mancha onde o bastão pegou.
func _ferir_as_costas(onde: Vector2) -> void:
	_marca_de_sangue("", Vector3(onde.x, clampf(onde.y, 0.05, 0.28), 0.06), randf_range(0.022, 0.036))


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
	var mancha := ManchaDeSangue.nova(raio * 1.5 * santo.boneco.altura / 1.76, Vector3(0, 0, signf(onde.z)))
	mancha.position = onde * santo.boneco.altura
	santo.boneco.membro(membro).add_child(mancha)
	mancha.espalhar(Vector2(1.5, 1.9), 8.0)


func _escurecer_a_grama() -> void:
	if Ajustes.sem_sangue:
		return
	if _mancha_no_chao == null:
		_mancha_no_chao = ManchaDeSangue.nova(0.15, Vector3.UP, 0.12)
		_mancha_no_chao.modulate = Color(0.12, 0.02, 0.015)
		_mancha_no_chao.position = Vector3(X_DO_FIM + 0.55, Palatino.Y_DO_ALTO, 0.12)
		add_child(_mancha_no_chao)
	var atual := _mancha_no_chao.size.x
	_mancha_no_chao.create_tween().tween_property(_mancha_no_chao, "size", Vector3(minf(atual + 0.12, 2.4), 0.12, minf(atual * 0.7 + 0.08, 1.6)), 0.8)


## Ele ergue um braço por reflexo, e o braço se quebra. O outro, ele baixa por vontade própria.
func _quebrar_o_braco() -> void:
	var boneco := santo.boneco
	boneco.apontando = 0.0
	boneco.tocar(func() -> Vector3: return boneco.posicao_do_rosto() + Vector3(0.12, 0.24, 0.05), 0.22)
	boneco.posar_para({"apontando": 0.7}, 0.35)
	await _esperar(0.3)
	await _bater(_roda[2], "paulada_alta", Vector2(0.1, 0.3), 1.2, 0.5)
	_som("fim_osso", 0.0)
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
	while recruta.get_meta("batendo", false):
		await get_tree().process_frame
	_mandar(recruta, [Vector3(X_DO_FIM + 2.7, y, -1.6), Vector3(X_DO_FIM + 2.9, y, -2.5)], 2.0, Vector3(X_DO_FIM + 3.6, y, -4.0))
	await recruta.chegou
	recruta.posar_para({"inclinacao": -58.0, "maos_no_rosto": 0.8, "empunhando": 0.0}, 0.3)
	marcou.emit("recruta")
	await _esperar(2.8)
	var oficial := pessoas["Oficial"]
	_mandar(oficial, [Vector3(X_DO_FIM + 2.1, y, -3.1)], 2.4, recruta.position)
	await oficial.chegou
	recruta.posar_para({"inclinacao": -8.0, "maos_no_rosto": 0.0}, 0.5)
	oficial.estender_braco(0.9, 0.2)
	await _esperar(0.3)
	recruta.levar_pancada(0.8)
	oficial.estender_braco(0.0, 0.5)
	_mandar(recruta, [recruta.get_meta("lugar")], 1.4, santo.global_position)
	recruta.empunhando = 0.5


# Depois


func _depois() -> void:
	_comecar_parte(Parte.DEPOIS, "depois")
	var boneco := santo.boneco
	_botao.apagar()
	santo.tirar_controle()
	_reagir({"ajoelhado": 1.0, "de_quatro": 1.0, "de_brucos": 1.0, "cotovelos_cedem": 1.0, "inclinacao": 0.0, "segurando": 0.0, "apontando": 0.0}, 0.01)
	boneco.sujar(1.0)
	boneco.ensanguentar(0.85)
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
	_cortina.color.a = 1.0
	_camera.sacode = 0.0
	_cortar_para("Depois")
	await _esperar(0.3)
	_ambiente("casa_vento", -24.0, 3.0)
	_clarear(3.5)
	await _esperar(6.5)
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


## Dois homens arrastam o corpo pelos braços. O rastro atravessa o jardim inteiro.
func _arrastar() -> void:
	var y := Palatino.Y_DO_ALTO
	var dois: Array[Cidadao] = [_roda[0], _roda[1]]
	for quem in _roda.slice(2):
		var z := -2.6 if quem.position.z < 0.0 else 2.6
		_mandar(quem, [Vector3(quem.position.x, y, z)], 1.0, Vector3(X_DO_FIM, y, 0))
	for i in 2:
		dois[i].mostrar_arma(false)
		_mandar(dois[i], [Vector3(X_DO_FIM + 2.05, y, -0.32 + 0.64 * i)], 1.2, Vector3(X_DO_FIM, y, 0))
	await _esperar(1.8)
	for quem in dois:
		quem.posar_para({"empunhando": 0.0, "inclinacao": -44.0, "segurando": 0.6}, 0.6)
	await _esperar(0.5)
	for i in 2:
		var pulso := santo.boneco.palma(i == 0)
		dois[i].tocar(func() -> Vector3: return pulso.global_position, 0.5)
	santo.boneco.posar_para({"arrastado": 1.0}, 1.1)
	await _esperar(1.2)
	marcou.emit("arrasta")
	_ambiente("fase_arrasto", -16.0, 0.6)
	var rastros := 0
	var corpo := santo.boneco
	var andado := 0.0
	var tempo := 0.0
	while tempo < 13.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		tempo += delta
		andado += 1.15 * delta
		corpo.position.x = andado
		if andado > rastros * PASSO_DO_RASTRO:
			_deixar_rastro(X_DO_FIM - 0.5 + rastros * PASSO_DO_RASTRO)
			rastros += 1
		for i in 2:
			dois[i].position = Vector3(X_DO_FIM + 2.05 + andado, y, -0.32 + 0.64 * i)
			dois[i].rotation.y = PI / 2
	_ambiente("fase_arrasto", -60.0, 4.0)


## A grama amassada e escura por onde o corpo passou, um pedaço por vez.
func _deixar_rastro(x: float) -> void:
	var pedaco := ManchaDeSangue.nova(0.34 + 0.05 * sin(x * 5.3), Vector3.UP, 0.12)
	pedaco.rotation = Vector3(0, 0.2 * sin(x * 3.1), 0)
	pedaco.modulate = Color(0.1, 0.12, 0.05, 0.75) if Ajustes.sem_sangue else Color(0.12, 0.03, 0.018, 0.85)
	pedaco.position = Vector3(x, Palatino.Y_DO_ALTO, 0.05 * sin(x * 2.3))
	add_child(pedaco)
	pedaco.espalhar(Vector2(2.4, 1.0), 0.7)


## Com o martírio em tela preta, a imagem só volta com o jardim vazio. A fala e o som do arrasto ficam no escuro.
func _so_o_jardim_vazio() -> void:
	_cortina.color.a = 1.0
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
