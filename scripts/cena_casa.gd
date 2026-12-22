class_name CenaCasa
extends Cinematica
## Cenas 1 e 2 do roteiro (cozinha e porta) e a ida até o último banco do ônibus.
## Regras de direção: Raphael e os pais nunca dividem o quadro, e o único corte seco vem
## depois do "I love you, son". Cada enquadramento é uma câmera dentro do nó Tomadas.

signal falou(id: String)

var quem_fala: Boneco

var _tempo_camera := 0.0
var _tomada_posicao := Vector3.ZERO
var _tomada_giro := Vector3.ZERO
var _movimento: Tween
var _fora_de_casa := false

@onready var raphael: Boneco = $Raphael
@onready var reginald: Boneco = $Reginald
@onready var fatima: Boneco = $Fatima
@onready var onibus: Onibus = $Onibus
@onready var _tomadas: Node3D = $Tomadas
@onready var _porta: Node3D = $Casa/Porta
@onready var _terco: Terco = $Casa/Terco


func _preparar() -> void:
	raphael.visible = false
	raphael.pisou.connect(_ao_pisar)
	fatima.pisou.connect(func() -> void: _som("casa_passo_madeira", -16.0))
	_enquadrar("Abertura")
	_atualizar_camera(0.0)


func _process(delta: float) -> void:
	_atualizar_camera(delta)


func _tocar_cenas() -> void:
	await _cena_1_os_pais()
	await _cena_1_raphael()
	await _cena_2_a_porta()
	await _quintal()
	pular()


func _cena_1_os_pais() -> void:
	_ambiente("casa_manha", -20.0)
	_ambiente("casa_relogio", -14.0)
	reginald.olhar(fatima)
	fatima.olhar(Vector3(0.95, 0.76, 0.2))
	fatima.estender_braco(1.0, 0.1)
	_clarear(1.8)
	await _esperar(1.2)
	_som("casa_prato", -10.0)
	fatima.estender_braco(0.0)
	await _esperar(1.0)
	await _falar(reginald, "acordar", 0.3)
	fatima.olhar(reginald)
	await _falar(fatima, "nao_vai_ser_facil", 0.0)
	await _falar(fatima, "descer_la", 0.2)
	# Ela arruma um prato que já estava arrumado.
	_mover_camera("PratoArrumado", 1.8)
	fatima.olhar(Vector3(0.95, 0.76, 0.2))
	await fatima.estender_braco(1.0, 0.6)
	_som("casa_prato", -14.0)
	await _girar_prato()
	fatima.mudar_humor(0.7)
	await _falar(fatima, "menino_doce", 0.4)
	fatima.estender_braco(0.0)
	_mover_camera("Pais", 2.2)
	_fatima_volta_para_o_marido()
	await _esperar(1.3)
	await _falar(reginald, "idade", 0.0)
	await _falar(reginald, "sagrado", 0.3)


func _cena_1_raphael() -> void:
	# A voz chega antes dele.
	raphael.visible = true
	raphael.humor = -0.3
	_raphael_sobe()
	await _esperar(0.7)
	reginald.olhar(Vector3(1.0, 1.0, 2.5))
	fatima.olhar(Vector3(1.0, 1.0, 2.5))
	await _falar(raphael, "recusa", 0.0, 1.2)
	raphael.olhar(reginald)
	await _falar(raphael, "professor", 0.2)

	reginald.olhar(raphael)
	fatima.olhar(raphael)
	raphael.olhar(null)
	_raphael_senta()
	fatima.mudar_humor(0.2)
	await _mover_camera("Fatima", 1.1)
	await _falar(fatima, "senta", 0.5)

	await _mover_camera("Raphael", 1.2)
	await _esperar(0.6)
	raphael.olhar(reginald)
	await _falar(raphael, "nevoa", 0.2)

	reginald.olhar(Vector3(-0.95, 0.75, 0.2))
	reginald.mudar_humor(0.8)
	await _mover_camera("Reginald", 1.3)
	await _falar(reginald, "sei_da_nevoa", 0.9)

	raphael.olhar(fatima)
	await _mover_camera("Raphael", 1.2)
	await _falar(raphael, "voces_dois", 0.0)
	await _falar(raphael, "mudar_tanto", 0.2)

	# Os pais se olham. Nenhum dos dois responde a isso.
	reginald.olhar(fatima)
	await _mover_camera("Pais", 1.3)
	fatima.olhar(reginald)
	fatima.mudar_humor(0.8)
	await _esperar(2.0)
	fatima.olhar(raphael)
	await _mover_camera("Fatima", 0.9)
	await _falar(fatima, "humilde", 0.2)

	raphael.mudar_humor(-1.0, 0.3)
	reginald.olhar(raphael)
	await _mover_camera("Raphael", 0.9)
	_mover_camera("RaphaelRaiva", 5.0)
	await _falar(raphael, "zombando", 0.0)
	# A buzina corta a frase antes do insulto.
	_comecar_fala(raphael, "bando_de")
	await _esperar(3.0)
	_som("casa_buzina", -3.0)
	_terminar_fala()
	raphael.olhar(Vector3(3.4, 1.4, -1.3))
	await _esperar(1.1)


func _cena_2_a_porta() -> void:
	await _mover_camera("OlhosDoPai", 1.5)
	_som("casa_cadeira", -8.0)
	await raphael.levantar()
	raphael.olhar(null)
	_raphael_vai_ate_a_porta()
	await _falar(reginald, "aprende", 0.0)
	_som("casa_porta_abre", -8.0)
	_ambiente("casa_vento", -18.0)
	raphael.olhar(Vector3(3.6, 1.5, 2.0))
	await _girar_porta(-88.0, 0.55, Tween.EASE_IN_OUT)
	await _falar(raphael, "duvido", 0.0)
	raphael.olhar(null)
	await raphael.andar_por([Vector3(4.3, 0, -1.3)] as Array[Vector3], 1.9)
	await _girar_porta(0.0, 0.16, Tween.EASE_IN)
	_som("casa_porta_bate", 2.0)
	_som("casa_terco", -10.0)
	_parar_ambiente("casa_vento")
	_terco.balancar()
	_fora_de_casa = true
	raphael.andar_por([Vector3(5.2, -0.15, -1.3)] as Array[Vector3], 1.9)
	await _esperar(0.7)
	reginald.olhar(Vector3(3.5, 1.3, -1.3))
	reginald.humor = 1.0
	await _mover_camera("Terco", 2.6)
	await _esperar(0.9)
	await _mover_camera("PratoIntocado", 2.2)
	await _esperar(0.8)
	await _mover_camera("RostoDoPai", 2.8, true)
	await _esperar(1.6)
	await _falar(reginald, "te_amo", 1.3)


func _quintal() -> void:
	# O único corte seco do prólogo.
	_parar_ambiente("casa_manha")
	_parar_ambiente("casa_relogio")
	_ambiente("casa_vento", -12.0)
	_ambiente("casa_motor", -13.0)
	_enquadrar("Alto")
	raphael.mudar_humor(-0.5)
	_mover_camera("AltoOnibus", 5.6)
	await raphael.andar_por([Vector3(6.4, -0.15, -1.0), Vector3(11.3, -0.15, 3.65)] as Array[Vector3], 1.45)
	_mover_camera("JanelaFrente", 2.8)
	await raphael.andar_por([Vector3(12.1, 0.6, 3.65), Vector3(13.2, 0.6, 3.45)] as Array[Vector3], 1.2)
	raphael.reparent(onibus)
	_som("casa_porta_onibus", -8.0)
	onibus.fechar_porta()
	_mover_camera("JanelaFundo", 7.4)
	await raphael.andar_por([Onibus.CORREDOR_DO_FUNDO] as Array[Vector3], 1.25)
	await raphael.andar_por([Onibus.BANCO_DO_FUNDO] as Array[Vector3], 1.0)
	raphael.virar_para(raphael.global_position + Vector3(0, 0, 5), 0.5)
	await raphael.sentar(0.7)
	raphael.olhar(Vector3(8.0, 1.2, -4.0))
	raphael.mudar_humor(0.4, 1.0)
	await _esperar(1.8)
	_parar_ambiente("casa_motor")
	_som("casa_motor_parte", -8.0)
	raphael.olhar(null)
	var partida := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	partida.tween_property(onibus, "position:z", 32.0, 5.5).as_relative()
	await _esperar(3.8)
	_parar_ambiente("casa_vento")
	await _escurecer(1.7)


func _girar_prato() -> void:
	var prato: Node3D = $Casa/PratoDeRaphael
	var giro := create_tween().set_trans(Tween.TRANS_SINE)
	giro.tween_property(prato, "rotation:y", 0.5, 0.5)
	giro.tween_property(prato, "rotation:y", 0.0, 0.6)
	await giro.finished


func _fatima_volta_para_o_marido() -> void:
	fatima.olhar(null)
	await fatima.andar_por([Vector3(-1.2, 0, -0.75)] as Array[Vector3], 1.0)
	fatima.olhar(reginald)
	await fatima.virar_para(Vector3(0.6, 0, 0.4))


func _raphael_sobe() -> void:
	await raphael.andar_por([Vector3(1.8, 0, 2.5), Vector3(2.35, 0, 2.3)] as Array[Vector3], 0.62)


func _raphael_senta() -> void:
	await raphael.andar_por([Vector3(2.35, 0, 0.9), Vector3(1.62, 0, 0.75), Vector3(1.6, 0, 0.2)] as Array[Vector3], 1.3)
	await raphael.virar_para(Vector3(-1.6, 0, 0.2), 0.3)
	_som("casa_cadeira", -12.0)
	await raphael.sentar()


func _raphael_vai_ate_a_porta() -> void:
	await raphael.andar_por([Vector3(1.6, 0, -0.55), Vector3(2.5, 0, -1.25)] as Array[Vector3], 1.5)


func _girar_porta(graus: float, duracao: float, curva: Tween.EaseType) -> void:
	var giro := create_tween().set_trans(Tween.TRANS_SINE).set_ease(curva)
	giro.tween_property(_porta, "rotation_degrees:y", graus, duracao)
	await giro.finished


## Mostra a fala inteira e espera a leitura, mais uma pausa em silêncio.
## Com "atraso_camera", a voz começa fora do quadro e a câmera vai até a escada.
func _falar(quem: Boneco, id: String, pausa: float, atraso_camera := 0.0) -> void:
	var tempo := legenda.duracao(FalasCasa.FALAS[id])
	_comecar_fala(quem, id)
	if atraso_camera > 0.0:
		await _esperar(atraso_camera)
		_mover_camera("Escada", 1.6)
	await _esperar(tempo - atraso_camera)
	_terminar_fala()
	if pausa > 0.0:
		await _esperar(pausa)


func _comecar_fala(quem: Boneco, id: String) -> void:
	quem.falando = true
	quem_fala = quem
	legenda.mostrar(FalasCasa.FALAS[id])
	falou.emit(id)


func _terminar_fala() -> void:
	quem_fala.falando = false
	quem_fala = null
	legenda.esconder()


## Corte: usado só na abertura e na passagem para o quintal.
func _enquadrar(nome: String) -> void:
	if _movimento != null:
		_movimento.kill()
	var tomada: Camera3D = _tomadas.get_node(nome)
	_tomada_posicao = tomada.position
	_tomada_giro = tomada.rotation
	camera.fov = tomada.fov


## Movimento contínuo até outra tomada. Gira pelos ângulos, para a câmera nunca tombar de lado.
## "volta_longa" gira pelo lado maior (aqui, passando pela escada vazia em vez de Fátima).
func _mover_camera(nome: String, duracao: float, volta_longa := false) -> void:
	if _movimento != null:
		_movimento.kill()
	var tomada: Camera3D = _tomadas.get_node(nome)
	var posicao := _tomada_posicao
	var giro := _tomada_giro
	var curva := angle_difference(giro.y, tomada.rotation.y)
	if volta_longa:
		curva -= signf(curva) * TAU
	var abertura := camera.fov
	var mover := func(t: float) -> void:
		_tomada_posicao = posicao.lerp(tomada.position, t)
		_tomada_giro.x = lerp_angle(giro.x, tomada.rotation.x, t)
		_tomada_giro.y = giro.y + curva * t
		camera.fov = lerpf(abertura, tomada.fov, t)
	_movimento = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_movimento.tween_method(mover, 0.0, 1.0, duracao)
	# Espera pelo tempo, porque um movimento novo pode interromper este.
	await _esperar(duracao)


func _atualizar_camera(delta: float) -> void:
	# Um balanço quase invisível, como câmera na mão.
	_tempo_camera += delta
	var balanco := Vector3(sin(_tempo_camera * 0.7), sin(_tempo_camera * 0.9 + 1.0), 0) * 0.004
	camera.position = _tomada_posicao
	camera.rotation = _tomada_giro + balanco


func _ao_pisar() -> void:
	if _fora_de_casa:
		_som("casa_passo_grama", -14.0)
	else:
		_som("casa_passo_madeira", -7.0)
