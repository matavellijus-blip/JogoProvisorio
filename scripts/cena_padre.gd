class_name CenaPadre
extends Cinematica
## Cenas 4 a 10 do roteiro: o jardim, o padre, os degraus, a nave, a bênção e a acolhida.
## Começa no último quadro da viagem de ônibus, com a câmera no ombro de Raphael, e termina com
## o jogador livre para explorar a catedral. A câmera nunca corta.
## Segurar Enter pula para a parte seguinte, e não para o fim.

signal falou(id: String)
## Avisa cada momento da cena, para o teste e para quem quiser continuar daqui.
signal marcou(momento: String)

enum Parte { JARDIM, NAVE, BENCAO, EXPLORACAO }

const COMECO := Vector3(-66, Catedral.JARDIM + 0.04, 0)
## Onde o braço se arrepia, onde ele para e onde resmunga, a caminho dos degraus.
const X_DO_ARREPIO := -53.0
const X_DA_PARADA := -37.0
const X_DO_RESMUNGO := -21.0
const PADRE_RECEBE := Vector3(-27, Catedral.JARDIM, -5.4)
## Diante da mesa do altar, para aparecer de corpo inteiro mesmo de longe.
const PADRE_NO_ALTAR := Vector3(93.7, 0.45, 0)
## Onde o padre se despede: no corredor, ao lado do banco de Raphael.
const LUGAR_DA_BENCAO := Vector3(41, 0, 0.6)
const ASSENTO := Vector3(41.08, 0, 3.4)
const NA_FRENTE_DO_ASSENTO := Vector3(42.0, 0, 3.4)
## Segundos entre o começo da frase da bênção e a palavra "Spirit".
const ATE_A_PALAVRA := 1.5
const SEGUNDOS_DE_LUZ := 1.0
## Camada das paredes invisíveis: só o corpo de Raphael bate nelas, a câmera não.
const CAMADA_DAS_CERCAS := 16

## Turma no primeiro quadro, onde a viagem de ônibus a deixou.
const LUGARES_DA_TURMA: Array[Vector2] = [
	Vector2(-35.37, -0.9), Vector2(-33.92, 0.6), Vector2(-37.38, -0.5), Vector2(-37.32, 1.2), Vector2(-37.85, -1.3), Vector2(-39.53, 0.3),
	Vector2(-40.23, -0.6), Vector2(-41.48, 1.1), Vector2(-43.21, -1.2), Vector2(-43.46, 0.41), Vector2(-45.44, -0.5), Vector2(-47.27, 0.64),
]
const BANCOS_DA_TURMA: Array[Vector2] = [
	Vector2(56, -2.6), Vector2(56, 2.6), Vector2(56, -3.8), Vector2(56, 3.8), Vector2(53, -2.6), Vector2(53, 2.6),
	Vector2(53, -3.8), Vector2(53, 3.8), Vector2(50, -2.6), Vector2(50, 2.6), Vector2(50, -3.8), Vector2(53, 4.9),
]
## Para onde cada um vai quando o padre libera a visita.
const VISITAS: Array[Array] = [
	[Vector2(57.3, 0), Vector2(73, -3), Vector2(74.2, -24.5)], [Vector2(57.3, 0), Vector2(73, 3), Vector2(74.2, 24.5)],
	[Vector2(57.3, 0), Vector2(74, -3), Vector2(76, -25)], [Vector2(57.3, 0), Vector2(74, 3), Vector2(76, 25)],
	[Vector2(54, -8), Vector2(48.4, -8.9)], [Vector2(54, 8), Vector2(53.6, 9)],
	[Vector2(53.4, -8), Vector2(46.6, -8.7)], [Vector2(53.4, 8), Vector2(52.2, 8.8)],
	[Vector2(51, 0), Vector2(66, 0.6)], [Vector2(51, 0), Vector2(67, -0.6)],
	[Vector2(52, -8), Vector2(58.6, -9)], [Vector2(54, 8), Vector2(54.6, 9.2)],
]

## Parte em que a cena começa. Volta a zero depois de usada, para o R recomeçar do jardim.
static var comecar_em := Parte.JARDIM

var parte := Parte.JARDIM
var quem_fala: Boneco
var luz_na_testa := false

var _padre_junto := false
var _lado_do_padre := -1.0
var _tempo := 0.0
var _fim_da_conversa := 0.0
var _conversando := false
var _cercas: Array[StaticBody3D] = []
var _turma: Array[Boneco] = []
var _sorte := RandomNumberGenerator.new()

@onready var raphael: Andarilho = $Raphael
@onready var padre: Boneco = $Padre
@onready var ceu: CeuDoJardim = $Ceu
@onready var faixa: FaixaDialogo = $FaixaDialogo
@onready var _camera: CameraCinematica = $Camera
@onready var _junto: Node3D = $JuntoDeRaphael
@onready var _junto_do_braco: Node3D = $JuntoDoBraco
@onready var _tomadas: Node3D = $Tomadas
@onready var _raio: MeshInstance3D = $RaioNaTesta
@onready var _brilho: OmniLight3D = $BrilhoNaTesta
@onready var _titulo: Label = $Tela/Titulo
@onready var _dica: Label = $Tela/Dica


func _preparar() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	parte = comecar_em
	comecar_em = Parte.JARDIM
	_sorte.seed = 4
	raphael.corpo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	raphael.no_controle = false
	raphael.pode_correr = false
	raphael.corpo.humor = 0.4
	raphael.corpo.pisou.connect(_ao_pisar.bind(raphael, -13.0))
	padre.pisou.connect(_ao_pisar.bind(padre, -20.0))
	_raio.visible = false
	_brilho.light_energy = 0.0
	_titulo.modulate.a = 0.0
	_dica.modulate.a = 0.0
	_mostrar_nomes_das_obras(false)
	for colega: Boneco in $Onibus/Colegas.get_children() + [$Catequista]:
		colega.reparent(self)
		_turma.append(colega)
	match parte:
		Parte.JARDIM:
			_turma_no_passeio()
			padre.position = PADRE_RECEBE
			raphael.levar_para(COMECO, -90)
			raphael.apontar(-90, 14.3)
		Parte.NAVE:
			_comecar_dentro(Vector3(0.9, 0.02, 0.5))
		Parte.BENCAO:
			_comecar_dentro(LUGAR_DA_BENCAO + Vector3(-1.2, 0.02, -0.1))
		Parte.EXPLORACAO:
			_comecar_dentro(NA_FRENTE_DO_ASSENTO + Vector3.UP * 0.02)
			padre.position = PADRE_NO_ALTAR
			padre.rotation_degrees.y = 90
			ceu.escuro = 0.0
			ceu.faixas = 1.0
	_seguir_raphael()
	_camera.enquadrar(raphael.camera, raphael)
	_camera.make_current()


## Começo no meio da cena: todo mundo já está nos seus lugares.
func _comecar_dentro(lugar: Vector3) -> void:
	raphael.levar_para(lugar, -90)
	raphael.apontar(-90, 8)
	padre.position = Vector3(lugar.x + 0.3, 0, lugar.z - 1.05)
	padre.rotation_degrees.y = -90
	ceu.escuro = 0.6
	ceu.levar_sol_para_o_sul()
	for i in _turma.size():
		_turma[i].position = _no_banco(i)
		_turma[i].rotation_degrees.y = -90
		_turma[i].olhar(PADRE_NO_ALTAR + Vector3.UP * 1.5)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Esc solta o mouse; um clique o prende de novo.
func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_tempo += delta
	if _padre_junto:
		_padre_acompanha(delta)
	_seguir_raphael()


func _seguir_raphael() -> void:
	_junto.global_position = raphael.get_global_transform_interpolated().origin
	# O braço balança ao andar; a câmera acompanha só parte disso.
	var braco := raphael.corpo.posicao_do_braco()
	_junto_do_braco.global_position = braco.lerp(_junto.global_position + Vector3(0, 0.95, 0.23), 0.3)


func _trocar_idioma() -> void:
	super()
	faixa.atualizar_idioma()


## Vai para a parte seguinte. A exploração já é o jogo livre, então não há o que pular.
func pular() -> void:
	if parte == Parte.EXPLORACAO:
		return
	comecar_em = (parte + 1) as Parte
	# Dentro de um teste, a cena não é a principal e só avisa.
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
	else:
		terminou.emit()


func _tocar_cenas() -> void:
	var inicio := parte
	_cortina.color.a = 0.0
	_esconder_aviso()
	if inicio == Parte.JARDIM:
		await _jardim()
		await _vontade_de_fugir()
		await _padre_chega()
		await _degraus()
	if inicio <= Parte.NAVE:
		await _nave()
	if inicio <= Parte.BENCAO:
		await _bencao()
		await _acolhida()
	_explorar()


# Cena 4: o jardim

func _jardim() -> void:
	_ambiente("casa_manha", -16.0)
	_ambiente("casa_vento", -24.0)
	_turma_entra()
	padre.olhar(_turma[6])
	_cercar(Rect2(-68.5, -3.6, 67, 7.2), Catedral.JARDIM)
	_dar_controle()
	_mostrar_dica("WASD ou analógico: andar     Mouse: olhar", 5.0)
	await _ate_x(X_DO_ARREPIO)
	await _arrepio()
	_falar(raphael.corpo, "nao_acredito", 0.0, true)
	await _ate_x(X_DA_PARADA)


## Raphael continua andando enquanto a câmera desce até o braço e volta.
func _arrepio() -> void:
	_tirar_controle()
	marcou.emit("arrepio")
	padre.olhar(raphael.corpo)
	raphael.ir_ate(raphael.global_position + Vector3(6, 0, 0), 0.75)
	await _camera.mover($JuntoDoBraco/Braco, 1.1, true, 0, _junto)
	_som("igreja_arrepio", -10.0)
	raphael.corpo.arrepiar(1.0, 0.6)
	await _esperar(1.5)
	raphael.corpo.arrepiar(0.0, 2.0)
	raphael.apontar(-90, 12)
	await _camera.mover(raphael.camera, 1.2, true, 0, raphael)
	_dar_controle()


## A catedral some, a luz escurece e ele procura um esconderijo.
func _vontade_de_fugir() -> void:
	_tirar_controle()
	marcou.emit("parou")
	var corpo := raphael.corpo
	raphael.ir_ate(raphael.global_position + Vector3(0.7, 0, 0), 0.8)
	corpo.olhar(raphael.global_position + Vector3(2.2, 0, 0))
	corpo.mudar_humor(0.8, 1.5)
	# Os colegas entram sem olhar para trás.
	await _camera.mover($JuntoDeRaphael/Grandeza, 2.6)
	while quem_fala != null:
		await get_tree().process_frame
	_cercar_nada()
	corpo.olhar(Vector3(0, 22, -4))
	await _esperar(1.2)
	marcou.emit("escurece")
	_som("igreja_escurece", -7.0)
	_ambiente("casa_manha", -50.0, 4.0)
	_ambiente("casa_vento", -11.0, 4.0)
	ceu.mudar("escuro", 1.0, 4.5)
	ceu.mudar("nevoa", 1.0, 5.5)
	await _esperar(4.4)
	corpo.olhar(raphael.global_position + Vector3(1.5, 1.4, 6))
	raphael.virar_corpo(raphael.global_position + Vector3(2, 0, 1.6), 1.2)
	_padre_da_a_volta()
	ceu.levar_sol_para_o_sul(2.0)
	await _camera.mover($JuntoDeRaphael/Esconderijo, 2.6)
	_falar(corpo, "esconder", 0.0)
	await _esperar(2.0)
	corpo.olhar(raphael.global_position + Vector3(2.2, 1.3, 2.4))
	await _camera.mover($JuntoDeRaphael/Rosto, 3.4, true)
	while quem_fala != null:
		await get_tree().process_frame


func _padre_da_a_volta() -> void:
	padre.olhar(raphael.corpo)
	var y := Catedral.JARDIM + 0.04
	var onde := raphael.global_position
	await padre.andar_por([Vector3(-31, y, onde.z - 6.5), Vector3(onde.x - 2.6, y, onde.z - 5.8), Vector3(onde.x - 3.0, y, onde.z - 1.6)] as Array[Vector3], 2.4)


# Cena 5: o padre

func _padre_chega() -> void:
	var corpo := raphael.corpo
	var onde := raphael.global_position
	await _esperar(0.3)
	padre.olhar(corpo)
	await padre.andar_por([Vector3(onde.x - 0.36, padre.position.y, onde.z - 0.62)] as Array[Vector3], 1.5)
	padre.virar_para(onde + Vector3(1.2, 0, 0.1), 0.4)
	# Ele vai se virar para a esquerda, e a mão chega antes.
	corpo.olhar(onde + Vector3(1.0, 1.5, -2.5))
	raphael.virar_corpo(onde + Vector3(2, 0, -0.5), 0.8)
	await _esperar(0.35)
	await padre.tocar(func() -> Vector3: return corpo.posicao_do_ombro(true), 0.55)
	marcou.emit("mao_no_ombro")
	corpo.olhar(padre)
	corpo.mudar_humor(0.2, 0.3)
	await _esperar(0.9)
	_camera.mover($JuntoDeRaphael/Dois, 2.2)
	ceu.mudar("nevoa", 0.0, 11.0)
	ceu.mudar("escuro", 0.6, 9.0)
	_ambiente("casa_vento", -20.0, 6.0)
	await _falar(padre, "vamos", 0.3)
	padre.olhar(Vector3(0, 4, 0))
	await _falar(padre, "entrar", 0.9)


# Cena 6: os degraus

func _degraus() -> void:
	var corpo := raphael.corpo
	padre.soltar(0.9)
	padre.olhar(null)
	corpo.olhar(null)
	corpo.mudar_humor(-0.3)
	_padre_junto = true
	_andar_ate_a_porta()
	_camera.mover($JuntoDeRaphael/Lado, 4.0, true)
	await _esperar(4.0)
	_som("igreja_sino", -12.0)
	_camera.mover($JuntoDeRaphael/LadoPerto, 9.0)
	await _ate_x(X_DO_RESMUNGO)
	corpo.olhar(raphael.global_position + Vector3(12, 0.2, 2))
	await _falar(corpo, "quem_liga", 0.5)
	padre.olhar(corpo)
	await _falar(padre, "nunca", 0.0)
	corpo.olhar(padre)
	await _esperar(0.7)
	_camera.mover($JuntoDeRaphael/Atras, 3.6, true)
	await _falar(padre, "escolhendo", 0.6)
	corpo.olhar(null)
	padre.olhar(null)
	await _ate_x(-1.0)


func _andar_ate_a_porta() -> void:
	await raphael.ir_ate(Vector3(-3.2, 0, 0.5), 1.75)
	await raphael.ir_ate(Vector3(1.4, 0, 0.5), 1.35)


# Cenas 7 e 8: a entrada e a nave

func _nave() -> void:
	parte = Parte.NAVE
	marcou.emit("entrada")
	_ambiente("igreja_nave", -14.0, 3.0)
	_ambiente("casa_vento", -45.0, 3.0)
	raphael.apontar(-90, 8)
	if not _camera.parada() or _camera.tomada != raphael.camera:
		await _camera.mover(raphael.camera, 2.4, true, 0, raphael)
	await _ate_x(0.8)
	_cercar(Rect2(0.7, -1.75, 41.5, 3.5), 0.0)
	_padre_junto = true
	raphael.passo = 1.6
	_dar_controle()
	await _ate_x(4.0)
	_conversa_na_nave()
	await _ate_x(LUGAR_DA_BENCAO.x - 1.6)
	while _conversando:
		await get_tree().process_frame
	_tirar_controle()
	_cercar_nada()


## O passo se ajusta à conversa, para ela terminar perto do banco sem ninguém esperar parado.
func _conversa_na_nave() -> void:
	var corpo := raphael.corpo
	_conversando = true
	_fim_da_conversa = _tempo + _duracao_da_conversa()
	_ajustar_passo()
	padre.olhar(corpo)
	await _falar(corpo, "e_voce", 0.0, true)
	await _falar(corpo, "preso_aqui", 0.6, true)
	await _falar(padre, "preso", 0.2, true)
	padre.olhar(PADRE_NO_ALTAR + Vector3.UP * 3.0)
	await _falar(padre, "escolho", 0.2, true)
	await _falar(padre, "toda_manha", 0.9, true)
	corpo.mudar_humor(-0.2)
	await _falar(corpo, "dificil", 0.7, true)
	corpo.mudar_humor(0.7, 0.3)
	corpo.olhar(padre)
	padre.olhar(corpo)
	await _falar(corpo, "desculpa", 0.4, true)
	await _falar(padre, "nao_precisa", 0.1, true)
	padre.olhar(ObrasCatedral.PRINCIPAIS[0]["lugar"] + Vector3.UP * 2.0)
	corpo.olhar(ObrasCatedral.PRINCIPAIS[0]["lugar"] + Vector3.UP * 2.0)
	await _falar(padre, "alguns_deles", 0.5, true)
	corpo.olhar(null)
	_conversando = false


func _duracao_da_conversa() -> float:
	var total := 4.0
	for id: String in ["e_voce", "preso_aqui", "preso", "escolho", "toda_manha", "dificil", "desculpa", "nao_precisa", "alguns_deles"]:
		total += legenda.duracao(FalasPadre.FALAS[id])
	return total


func _ajustar_passo() -> void:
	while raphael.no_controle:
		var falta := LUGAR_DA_BENCAO.x - 1.6 - raphael.global_position.x
		raphael.passo = clampf(falta / maxf(_fim_da_conversa - _tempo, 0.1), 0.7, 1.9)
		await get_tree().process_frame


# Cena 9: a bênção

func _bencao() -> void:
	parte = Parte.BENCAO
	marcou.emit("bencao")
	if not _ambientes.has("igreja_nave"):
		_ambiente("igreja_nave", -14.0)
	var corpo := raphael.corpo
	_padre_junto = false
	_padre_se_poe_ao_lado()
	_camera.mover($Tomadas/Despedida, 2.6, true, 0, _junto)
	await raphael.ir_ate(LUGAR_DA_BENCAO, 1.1)
	corpo.olhar(padre)
	raphael.virar_corpo(padre.global_position, 0.5)
	await _esperar(1.5)
	padre.tocar(func() -> Vector3: return Catedral.BANCO + Vector3(0, 0.8, 0), 0.6)
	await _falar(padre, "senta_ali", 0.3)
	padre.soltar(0.5)
	_padre_chega_perto()
	corpo.olhar(Catedral.BANCO + Vector3.UP)
	# Ele se vira para o banco enquanto o padre fala, e a câmera fica de frente para ele.
	raphael.virar_corpo(LUGAR_DA_BENCAO + Vector3(0, 0, 3), 1.6)
	_camera.mover($Tomadas/Bencao, 3.0, true)
	await _esperar(1.2)
	padre.olhar(corpo)
	padre.tocar(func() -> Vector3: return corpo.posicao_do_rosto() + Vector3(-0.02, 0.17, -0.03), 0.9)
	# O silêncio é marcado.
	_ambiente("igreja_nave", -50.0, 1.6)
	await _esperar(2.2)
	corpo.olhar(_testa() + ceu.rumo_do_sol() * 6.0)
	_comecar_fala(padre, "bencao", false)
	await _esperar(legenda.momento(FalasPadre.FALAS["bencao"], ATE_A_PALAVRA))
	_luz_na_testa()
	_mostrar_titulo()
	await _esperar(legenda.duracao(FalasPadre.FALAS["bencao"]) - legenda.momento(FalasPadre.FALAS["bencao"], ATE_A_PALAVRA) + 0.6)
	_terminar_fala()
	padre.soltar(1.0)
	await _esperar(0.9)
	padre.olhar(null)
	# O padre sai do quadro andando; quando a câmera voltar a achá-lo, ele já estará no altar.
	await padre.andar_por([Vector3(44.6, 0, -0.4)] as Array[Vector3], 1.7)
	padre.position = PADRE_NO_ALTAR
	padre.rotation_degrees.y = 90


## Um segundo só. O sol, que as nuvens tapavam desde o jardim, volta nesse instante e fica.
func _luz_na_testa() -> void:
	marcou.emit("luz")
	_som("igreja_luz", -8.0)
	ceu.mudar("escuro", 0.0, 1.2)
	ceu.mudar("faixas", 1.0, 1.6)
	var testa := _testa()
	var janela := testa + ceu.rumo_do_sol() * ((13.0 - testa.z) / ceu.rumo_do_sol().z)
	var forma := _raio.mesh as CylinderMesh
	forma.height = testa.distance_to(janela)
	var eixo := (janela - testa).normalized()
	_raio.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, eixo)), (testa + janela) / 2.0)
	_raio.visible = true
	_brilho.global_position = testa + eixo * 0.09
	var material := forma.material as StandardMaterial3D
	var acender := create_tween().set_parallel()
	acender.tween_property(_brilho, "light_energy", 1.0, 0.15)
	acender.tween_property(material, "albedo_color:a", 0.32, 0.15).from(0.0)
	luz_na_testa = true
	await _esperar(SEGUNDOS_DE_LUZ)
	luz_na_testa = false
	var apagar := create_tween().set_parallel()
	apagar.tween_property(_brilho, "light_energy", 0.0, 0.35)
	apagar.tween_property(material, "albedo_color:a", 0.0, 0.35)
	await apagar.finished
	_raio.visible = false


func _mostrar_titulo() -> void:
	var titulo := create_tween()
	titulo.tween_property(_titulo, "modulate:a", 1.0, 0.7)
	titulo.tween_interval(4.6)
	titulo.tween_property(_titulo, "modulate:a", 0.0, 1.2)


# Cena 10: a acolhida

func _acolhida() -> void:
	var corpo := raphael.corpo
	marcou.emit("sentar")
	corpo.olhar(null)
	corpo.mudar_humor(0.2, 1.0)
	await raphael.ir_ate(Vector3(NA_FRENTE_DO_ASSENTO.x, 0, 0.9), 1.1)
	_camera.mover($Tomadas/AltarAoLonge, 5.0, false, -1)
	await raphael.ir_ate(NA_FRENTE_DO_ASSENTO, 1.1)
	await raphael.virar_corpo(NA_FRENTE_DO_ASSENTO + Vector3.RIGHT, 0.6)
	await _sentar()
	corpo.olhar(ASSENTO + Vector3(1.2, 0.5, 0))
	_ambiente("igreja_nave", -16.0, 3.0)
	await _esperar(1.4)
	# Quando houver vozes, a do padre deve soar ao lado de Raphael, e não vinda do altar.
	_camera.mover($Tomadas/AltarMaisPerto, 14.0)
	await _falar(padre, "bem_vindos", 0.3)
	_comecar_fala(padre, "exposicao", false)
	await _esperar(legenda.momento(FalasPadre.FALAS["exposicao"], 3.6))
	_camera.mover($Tomadas/Obras, 3.8)
	await _esperar(legenda.duracao(FalasPadre.FALAS["exposicao"]) - legenda.momento(FalasPadre.FALAS["exposicao"], 3.6))
	_terminar_fala()
	await _falar(padre, "santos", 0.8)
	_camera.mover($Tomadas/OlhosDeRaphael, 4.2)
	await _falar(padre, "nasceram_santos", 0.5)
	_comecar_fala(padre, "praca", false)
	await _esperar(legenda.momento(FalasPadre.FALAS["praca"], 2.3))
	marcou.emit("levanta_os_olhos")
	corpo.olhar(padre)
	corpo.mudar_humor(0.0, 0.8)
	await _esperar(legenda.duracao(FalasPadre.FALAS["praca"]) - legenda.momento(FalasPadre.FALAS["praca"], 2.3))
	_terminar_fala()
	await _esperar(1.1)
	_camera.mover($Tomadas/AltarMaisPerto, 4.5)
	await _falar(padre, "cada_obra", 0.2)
	await _falar(padre, "meditem", 0.4)
	await _falar(padre, "nao_toquem", 0.3)
	await _falar(padre, "boa_conversa", 0.6)
	_turma_se_espalha()
	await _esperar(1.0)
	await _levantar()


func _sentar() -> void:
	# O banco é sólido: a física para enquanto ele está sentado.
	raphael.set_physics_process(false)
	raphael.corpo.sentar(0.8)
	await _deslizar_raphael(ASSENTO, 0.8)


func _levantar() -> void:
	raphael.corpo.levantar(0.7)
	await _deslizar_raphael(NA_FRENTE_DO_ASSENTO, 0.7)
	raphael.velocity = Vector3.ZERO
	raphael.set_physics_process(true)


func _deslizar_raphael(ponto: Vector3, duracao: float) -> void:
	var deslizar := create_tween().set_trans(Tween.TRANS_SINE).set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	deslizar.tween_property(raphael, "global_position", Vector3(ponto.x, raphael.global_position.y, ponto.z), duracao)
	await deslizar.finished


func _explorar() -> void:
	parte = Parte.EXPLORACAO
	if not _ambientes.has("igreja_nave"):
		_ambiente("igreja_nave", -16.0)
		_turma_se_espalha()
	raphael.corpo.olhar(null)
	raphael.apontar(-90, 2)
	if _camera.tomada != raphael.camera:
		await _camera.mover(raphael.camera, 2.6, true, 0, raphael)
	raphael.passo = 2.2
	raphael.pode_correr = true
	_mostrar_nomes_das_obras(true)
	_dar_controle()
	acabou = true
	marcou.emit("exploracao")
	terminou.emit()
	_mostrar_dica("Explore a catedral     Shift: correr     R: rever desde o jardim", 8.0)


# Turma

func _turma_no_passeio() -> void:
	for i in _turma.size():
		_turma[i].sentado = 0.0
		_turma[i].position = Vector3(LUGARES_DA_TURMA[i].x, Catedral.JARDIM + 0.06, LUGARES_DA_TURMA[i].y)
		_turma[i].rotation_degrees.y = -90


func _turma_entra() -> void:
	for i in _turma.size():
		_entrar_e_sentar(i)


func _entrar_e_sentar(i: int) -> void:
	var quem := _turma[i]
	var z := LUGARES_DA_TURMA[i].y
	var banco := _no_banco(i)
	await quem.andar_por([
		Vector3(-2.7, quem.position.y, z), Vector3(-0.4, 0, z), Vector3(banco.x + 0.95, 0, z * 0.8),
		Vector3(banco.x + 0.95, 0, banco.z)] as Array[Vector3], _sorte.randf_range(1.14, 1.24))
	await quem.virar_para(quem.position + Vector3.RIGHT)
	var recuar := create_tween()
	recuar.tween_property(quem, "position", banco, 0.6)
	await quem.sentar(0.6)
	quem.olhar(PADRE_NO_ALTAR + Vector3.UP * 1.5)


func _no_banco(i: int) -> Vector3:
	return Vector3(BANCOS_DA_TURMA[i].x + 0.08, 0, BANCOS_DA_TURMA[i].y)


func _turma_se_espalha() -> void:
	for i in _turma.size():
		_visitar(i)


func _visitar(i: int) -> void:
	var quem := _turma[i]
	await _esperar(0.3 + _sorte.randf_range(0.0, 2.5))
	quem.olhar(null)
	await quem.levantar(0.6)
	var caminho: Array[Vector3] = [Vector3(quem.position.x + 0.95, 0, quem.position.z)]
	for ponto: Vector2 in VISITAS[i]:
		if caminho.size() == 1:
			caminho.append(Vector3(caminho[0].x, 0, ponto.y))
		caminho.append(Vector3(ponto.x, 0, ponto.y))
	await quem.andar_por(caminho, _sorte.randf_range(1.1, 1.3))
	var perto := _obra_mais_perto(quem.position)
	quem.virar_para(perto)
	quem.olhar(perto + Vector3.UP * 1.8)


func _obra_mais_perto(ponto: Vector3) -> Vector3:
	var melhor := PADRE_NO_ALTAR
	for obra in ObrasCatedral.PRINCIPAIS:
		if ponto.distance_to(obra["lugar"]) < minf(ponto.distance_to(melhor), 8.0):
			melhor = obra["lugar"]
	return melhor


# Padre

## Anda ao lado de Raphael, um pouco à frente, e para quando ele para.
func _padre_acompanha(delta: float) -> void:
	var com_quem := raphael.global_position
	if com_quem.z < -0.45:
		_lado_do_padre = 1.0
	elif com_quem.z > 0.45:
		_lado_do_padre = -1.0
	var alvo := Vector3(com_quem.x + 0.3, 0, com_quem.z + _lado_do_padre * 0.95)
	var falta := Vector2(alvo.x - padre.position.x, alvo.z - padre.position.z)
	var passo := (falta * 3.5).limit_length(2.8) * delta
	if falta.length() < 0.08:
		passo = Vector2.ZERO
	padre.position.x += passo.x
	padre.position.z += passo.y
	padre.position.y = _altura_do_chao(padre.position.x)
	var rumo := -PI / 2
	if passo.length() > 0.4 * delta:
		rumo = atan2(-passo.x, -passo.y)
	padre.rotation.y = lerp_angle(padre.rotation.y, rumo, minf(5.0 * delta, 1.0))


func _padre_se_poe_ao_lado() -> void:
	await padre.andar_por([Vector3(LUGAR_DA_BENCAO.x - 1.0, 0, LUGAR_DA_BENCAO.z - 0.35)] as Array[Vector3], 1.0)
	padre.olhar(raphael.corpo)
	await padre.virar_para(LUGAR_DA_BENCAO + Vector3(0.1, 0, 0.7), 0.5)


func _padre_chega_perto() -> void:
	var lugar := Vector3(LUGAR_DA_BENCAO.x - 0.3, 0, LUGAR_DA_BENCAO.z - 0.5)
	await padre.andar_por([lugar] as Array[Vector3], 0.9)
	await padre.virar_para(LUGAR_DA_BENCAO + Vector3(0.1, 0, 0.2), 0.4)


func _altura_do_chao(x: float) -> float:
	return lerpf(Catedral.JARDIM + 0.04, 0.0, clampf(inverse_lerp(-2.6, -0.5, x), 0.0, 1.0))


# Controle, falas e sons

func _dar_controle() -> void:
	raphael.no_controle = true


func _tirar_controle() -> void:
	raphael.no_controle = false


func _ate_x(x: float) -> void:
	while raphael.global_position.x < x:
		await get_tree().process_frame


## Na conversa durante o jogo, a fala vai na faixa com foto; na cinemática, só na legenda.
func _falar(quem: Boneco, id: String, pausa: float, na_faixa := false) -> void:
	_comecar_fala(quem, id, na_faixa)
	await _esperar(legenda.duracao(FalasPadre.FALAS[id]))
	_terminar_fala()
	if pausa > 0.0:
		await _esperar(pausa)


func _comecar_fala(quem: Boneco, id: String, na_faixa: bool) -> void:
	quem_fala = quem
	# O pensamento não mexe a boca.
	quem.falando = id != "esconder"
	if na_faixa:
		faixa.mostrar(quem, FalasPadre.FALAS[id])
	else:
		legenda.mostrar(FalasPadre.FALAS[id])
	falou.emit(id)


func _terminar_fala() -> void:
	quem_fala.falando = false
	quem_fala = null
	legenda.esconder()
	faixa.esconder()


func _ao_pisar(quem: Node3D, volume: float) -> void:
	_som("igreja_passo_nave" if quem.global_position.x > -0.5 else "viagem_passo_pedra", volume)


# Miudezas

func _testa() -> Vector3:
	return raphael.corpo.posicao_do_rosto() + Vector3(0, 0.075, 0.095)


func _esconder_aviso() -> void:
	var sumir := create_tween()
	sumir.tween_interval(5.0)
	sumir.tween_property(_aviso, "modulate:a", 0.0, 1.0)


func _mostrar_dica(texto: String, duracao: float) -> void:
	_dica.text = texto
	var dica := create_tween()
	dica.tween_property(_dica, "modulate:a", 1.0, 0.5)
	dica.tween_interval(duracao)
	dica.tween_property(_dica, "modulate:a", 0.0, 1.0)


func _mostrar_nomes_das_obras(visivel: bool) -> void:
	for nome: Label3D in $Catedral.find_children("*", "Label3D", true, false):
		nome.visible = visivel


## Paredes invisíveis em volta do caminho, enquanto a história está sendo contada.
func _cercar(area: Rect2, chao: float) -> void:
	var meio := area.get_center()
	var paredes: Array[Array] = [
		[Vector3(meio.x, 0, area.position.y - 0.5), Vector3(area.size.x + 2, 6, 1)], [Vector3(meio.x, 0, area.end.y + 0.5), Vector3(area.size.x + 2, 6, 1)],
		[Vector3(area.position.x - 0.5, 0, meio.y), Vector3(1, 6, area.size.y + 2)], [Vector3(area.end.x + 0.5, 0, meio.y), Vector3(1, 6, area.size.y + 2)]]
	for parede in paredes:
		_criar_cerca(parede[0] + Vector3.UP * chao, parede[1])


func _criar_cerca(centro: Vector3, tamanho: Vector3) -> void:
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	var cerca := StaticBody3D.new()
	cerca.collision_layer = CAMADA_DAS_CERCAS
	cerca.collision_mask = 0
	cerca.position = centro
	cerca.add_child(colisor)
	add_child(cerca)
	_cercas.append(cerca)


func _cercar_nada() -> void:
	for cerca in _cercas:
		cerca.queue_free()
	_cercas.clear()
