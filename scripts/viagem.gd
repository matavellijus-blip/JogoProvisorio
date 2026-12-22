class_name Viagem
extends Cinematica
## Cena 3 do roteiro (o ônibus) e a chegada, até Raphael ser o último a descer.
## A câmera nunca corta: começa no alto, desce até a janela do fundo, volta ao alto sobre o
## jardim e pousa no ombro direito dele. Raphael não diz nenhuma palavra.

## Avisa cada momento da cena, para o teste e para quem quiser continuar daqui.
signal marcou(momento: String)

const CRUZEIRO := 11.0
const NA_ESQUINA := 6.0
const ACELERA := 1.5
const FREIA := 1.4

## Distância entre um crismando e outro na porta, em segundos.
const INTERVALO_NA_PORTA := 1.35
## Tempos do roteiro: a porta fica vazia por 5 s, a catequista vai embora, e mais 3 s.
const PORTA_VAZIA := 5.0
const MAIS_UM_POUCO := 3.0

## Lugares da turma no passeio, do mais longe do ônibus para o mais perto.
const LUGARES: Array[Vector2] = [
	Vector2(-59.6, -0.9), Vector2(-59.9, 0.6), Vector2(-61.2, -0.5), Vector2(-61.5, 1.2), Vector2(-62.7, -1.3), Vector2(-62.9, 0.3),
	Vector2(-64.2, -0.6), Vector2(-64.4, 1.1), Vector2(-65.6, -1.2), Vector2(-65.9, 0.4), Vector2(-67.2, -0.5),
]
const LUGAR_DA_CATEQUISTA := Vector2(-69.6, 3.2)
## O mesmo ponto em que o passeio pela catedral começa.
const COMECO_DO_PASSEIO := Vector3(-66, Catedral.JARDIM + 0.04, 0)

## Em que parte do movimento a câmera gira para o lado.
const NO_COMECO := Vector2(0, 0.6)
const NO_FIM := Vector2(0.4, 1)

const CEU_FECHADO: Array[Color] = [Color(0.5, 0.54, 0.6), Color(0.7, 0.73, 0.76)]
const CEU_ABERTO: Array[Color] = [Color(0.27, 0.47, 0.78), Color(0.74, 0.83, 0.92)]

var velocidade := CRUZEIRO
var parado := false

var _avanco := 70.0
var _comeco_da_esquina := 0.0
var _fim_da_esquina := 0.0
var _ponto_final := 0.0
var _tempo_camera := 0.0
var _de: Node3D
var _para: Camera3D
var _de_abertura := 0.0
var _mistura := 1.0
var _foco: Node3D
var _virada := Vector2(0, 1)
var _arco := Vector3.ZERO
var _movimento: Tween
var _posicao := Vector3.ZERO
var _inclinacao := 0.0
var _giro := 0.0
var _sorte := RandomNumberGenerator.new()

@onready var onibus: Onibus = $Onibus
@onready var raphael: Boneco = $Onibus/Raphael
@onready var catequista: Boneco = $Onibus/Catequista
@onready var celular: Celular = $Onibus/Celular
@onready var colegas: Array[Node] = $Onibus/Colegas.get_children()
@onready var _caminho: Curve3D = ($Percurso as Path3D).curve
@onready var _seguidor: Node3D = $Seguidor
@onready var _sol: DirectionalLight3D = $Sol
@onready var _ambiente_do_mundo: Environment = ($Ambiente as WorldEnvironment).environment


func _preparar() -> void:
	_sorte.seed = 3
	_comeco_da_esquina = _caminho.get_closest_offset(_caminho.get_point_position(1))
	_fim_da_esquina = _caminho.get_closest_offset(_caminho.get_point_position(2))
	_ponto_final = _caminho.get_closest_offset(Catedral.PARADA)
	onibus.seguir(_caminho, _avanco)
	onibus.fechar_porta(0.01)
	_seguidor.position = onibus.position
	raphael.encostar(1.0, 0.01)
	raphael.mudar_humor(0.4, 0.01)
	raphael.olhar($Onibus/LaFora)
	_pintar_ceu(0.0)
	celular.mudar_idioma(Legenda.em_portugues)
	for quem: Boneco in colegas + [raphael, catequista]:
		quem.pisou.connect(_ao_pisar.bind(quem))
	_enquadrar($Seguidor/AltoCidade)
	_atualizar_camera(0.0)


func _process(delta: float) -> void:
	_andar_onibus(delta)
	_atualizar_camera(delta)


func _trocar_idioma() -> void:
	super()
	celular.mudar_idioma(Legenda.em_portugues)


func _tocar_cenas() -> void:
	_conversa_da_turma()
	await _ruas()
	await _janela_do_fundo()
	await _sombra_da_torre()
	await _a_turma_desce()
	await _raphael_desce()
	# Com uma próxima cena, ela continua deste mesmo quadro, sem escurecer.
	if proxima_cena == "":
		await _escurecer(1.6)
	pular()


## Do alto, pequeno no quadro, por ruas quase vazias.
func _ruas() -> void:
	_ambiente("viagem_motor", -15.0, 2.5)
	_ambiente("casa_vento", -24.0, 2.5)
	_ambiente("viagem_conversas", -30.0, 3.0)
	_clarear(2.2)
	_mover_camera($Seguidor/AltoCidadePerto, 15.0)
	await _ate(_fim_da_esquina + 4.0)


## Raphael, sozinho no último banco, com a testa no vidro. O celular vibra e ele não abre.
func _janela_do_fundo() -> void:
	_ambiente("viagem_conversas", -13.0, 4.5)
	await _mover_camera($Onibus/Janela, 5.2, raphael, NO_COMECO)
	marcou.emit("janela")
	await _esperar(2.4)
	_som("viagem_celular", -12.0)
	celular.vibrar()
	marcou.emit("celular")
	await _esperar(0.7)
	raphael.olhar(celular)
	raphael.encostar(0.25, 0.7)
	await _esperar(0.5)
	await _mover_camera($Onibus/JanelaCelular, 1.6, celular)
	await _esperar(2.2)
	await raphael.mao_no_colo(1.0, 0.55)
	celular.virar()
	marcou.emit("virou")
	await _esperar(1.3)
	raphael.mudar_humor(0.8, 1.0)
	raphael.olhar($Onibus/LaFora)
	raphael.encostar(1.0, 1.4)
	_abrir_ceu(7.0)
	await _mover_camera($Onibus/Janela, 2.2, raphael)


## O sol abre, e logo a sombra da torre passa pelo ônibus, da frente até o último banco.
func _sombra_da_torre() -> void:
	await _ate(_ponto_final - 7.0)
	_som("viagem_freio", -12.0)
	while not parado:
		await get_tree().process_frame
	marcou.emit("parou")
	_ambiente("viagem_motor", -40.0, 2.0)
	_ambiente("viagem_conversas", -20.0, 4.0)
	_ambiente("casa_manha", -16.0, 5.0)
	_a_porta_abre()
	await _mover_camera($Tomadas/AltoJardim, 6.0, onibus, NO_FIM)


func _a_porta_abre() -> void:
	await _esperar(1.6)
	_som("casa_porta_onibus", -12.0)
	onibus.abrir_porta()


## A catequista desce primeiro e conta a turma na calçada, mas não conta quem falta.
func _a_turma_desce() -> void:
	_mover_camera($Tomadas/AltoPorta, 17.0)
	_descer(catequista, 0.0, LUGAR_DA_CATEQUISTA)
	for i in colegas.size() - 1:
		_descer(colegas[i], _espera_para_a_porta(colegas[i], 5.0 + i * INTERVALO_NA_PORTA), LUGARES[i])
	var ultimo: Boneco = colegas.back()
	var quando := 5.0 + (colegas.size() - 1) * INTERVALO_NA_PORTA
	await _descer(ultimo, _espera_para_a_porta(ultimo, quando), LUGARES[colegas.size() - 1], true)


func _raphael_desce() -> void:
	marcou.emit("ultimo_colega")
	_ambiente("viagem_conversas", -45.0, 9.0)
	_raphael_vai_ate_a_porta(PORTA_VAZIA + MAIS_UM_POUCO)
	await _esperar(1.4)
	_a_turma_segue()
	await _esperar(1.2)
	# Ela olha para a porta vazia e acha que não falta ninguém.
	catequista.olhar(onibus.to_global(Onibus.VAO_DA_PORTA + Vector3.UP * 1.3))
	await _esperar(PORTA_VAZIA - 2.6)
	catequista.olhar(null)
	marcou.emit("catequista_segue")
	catequista.andar_por([Vector3(-66, catequista.position.y, 0.8), Vector3(-20, catequista.position.y, 0.4)] as Array[Vector3], 1.3)
	await _esperar(MAIS_UM_POUCO)
	marcou.emit("raphael_aparece")
	await _esperar(1.3)
	_mover_camera($Onibus/Raphael/Ombro, 8.0, raphael, NO_COMECO, Vector3(-9, 3, 0))
	await _sair(raphael, 0.95)
	marcou.emit("raphael_desceu")
	raphael.olhar(Vector3(0, 20, -6))
	await raphael.andar_por([COMECO_DO_PASSEIO] as Array[Vector3], 1.1)
	raphael.virar_para(raphael.global_position + Vector3.RIGHT, 0.5)
	while _mistura < 1.0:
		await get_tree().process_frame
	marcou.emit("ombro")
	await _esperar(3.8)


func _raphael_vai_ate_a_porta(chegar_em: float) -> void:
	raphael.olhar(null)
	raphael.encostar(0.0, 0.4)
	raphael.mao_no_colo(0.0, 0.3)
	celular.visible = false
	await _ir_ate_a_porta(raphael, _espera_para_a_porta(raphael, chegar_em, 1.4), 1.4)


func _descer(quem: Boneco, espera: float, lugar: Vector2, so_ate_a_calcada := false) -> void:
	await _ir_ate_a_porta(quem, espera, 1.15)
	await _sair(quem, 1.1)
	if so_ate_a_calcada:
		_alcancar_a_turma(quem, lugar)
	else:
		await _ir_ao_lugar(quem, lugar)


## O último colega não para: passa pelo lugar dele e segue atrás dos outros.
func _alcancar_a_turma(quem: Boneco, lugar: Vector2) -> void:
	await _ir_ao_lugar(quem, lugar)
	_seguir_viagem(quem, 0.0, lugar)


func _ir_ate_a_porta(quem: Boneco, espera: float, passo: float) -> void:
	if espera > 0.0:
		await _esperar(espera)
	quem.falando = false
	quem.olhar(null)
	await quem.levantar(0.5)
	await quem.andar_por([Vector3(0, Onibus.PISO, quem.position.z), Onibus.CORREDOR_DA_PORTA, Onibus.VAO_DA_PORTA] as Array[Vector3], passo)


## Quanto esperar sentado para chegar à porta na hora certa.
func _espera_para_a_porta(quem: Boneco, chegar_em: float, passo := 1.15) -> float:
	var caminho := absf(quem.position.x) + absf(Onibus.CORREDOR_DA_PORTA.z - quem.position.z) + absf(Onibus.VAO_DA_PORTA.x)
	return maxf(chegar_em - 0.5 - caminho / passo, 0.0)


func _sair(quem: Boneco, passo: float) -> void:
	await quem.andar_por([Onibus.FORA_DA_PORTA + Vector3.UP * (Cidade.CALCADA - Cidade.RUA)] as Array[Vector3], passo)
	quem.reparent(self)


func _ir_ao_lugar(quem: Boneco, lugar: Vector2) -> void:
	await quem.andar_por([Vector3(lugar.x, quem.position.y, lugar.y)] as Array[Vector3], 1.25)
	if quem == catequista:
		quem.virar_para(onibus.to_global(Onibus.FORA_DA_PORTA))
	elif colegas.find(quem) < colegas.size() - 2:
		# Os dois últimos mal chegam e a turma já está saindo.
		await quem.virar_para(Vector3(quem.position.x + _sorte.randf_range(-1, 1), 0, _sorte.randf_range(-0.6, 0.6)))


func _a_turma_segue() -> void:
	for i in colegas.size() - 1:
		_seguir_viagem(colegas[i], 0.45 * floorf(i / 2.0), LUGARES[i])


func _seguir_viagem(quem: Boneco, espera: float, lugar: Vector2) -> void:
	await _esperar(espera + 0.01)
	quem.andar_por([Vector3(lugar.x + 48.0, quem.position.y, lugar.y)] as Array[Vector3], _sorte.randf_range(1.12, 1.22))


## Dois a dois, os colegas conversam e riem. Ninguém olha para o último banco.
func _conversa_da_turma() -> void:
	while not parado:
		var i := _sorte.randi_range(0, colegas.size() - 2)
		var fala: Boneco = colegas[i]
		var ouve: Boneco = colegas[i + 1]
		fala.olhar(ouve)
		ouve.olhar(fala)
		fala.falando = true
		await _esperar(_sorte.randf_range(0.9, 2.0))
		fala.falando = false


func _andar_onibus(delta: float) -> void:
	if parado:
		return
	var falta := _ponto_final - _avanco
	var limite := minf(CRUZEIRO, sqrt(2.0 * FREIA * maxf(falta, 0.0)))
	if _avanco < _fim_da_esquina:
		limite = minf(limite, sqrt(NA_ESQUINA * NA_ESQUINA + 2.0 * FREIA * maxf(_comeco_da_esquina - _avanco, 0.0)))
	velocidade = minf(move_toward(velocidade, limite, ACELERA * delta), limite)
	_avanco += velocidade * delta
	if falta < 0.02:
		parado = true
		velocidade = 0.0
	onibus.seguir(_caminho, _avanco)
	_seguidor.position = onibus.position
	if _ambientes.has("viagem_motor"):
		_ambientes["viagem_motor"].pitch_scale = lerpf(0.62, 1.05, velocidade / CRUZEIRO)


func _ate(avanco: float) -> void:
	while _avanco < avanco:
		await get_tree().process_frame


func _abrir_ceu(duracao: float) -> void:
	var abrir := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	abrir.tween_method(_pintar_ceu, 0.0, 1.0, duracao)


## 0 = manhã nublada, 1 = céu aberto.
func _pintar_ceu(aberto: float) -> void:
	var ceu := _ambiente_do_mundo.sky.sky_material as ProceduralSkyMaterial
	ceu.sky_top_color = CEU_FECHADO[0].lerp(CEU_ABERTO[0], aberto)
	ceu.sky_horizon_color = CEU_FECHADO[1].lerp(CEU_ABERTO[1], aberto)
	_ambiente_do_mundo.ambient_light_energy = lerpf(0.85, 0.4, aberto)
	_sol.light_energy = lerpf(0.35, 0.55, aberto)


func _enquadrar(tomada: Camera3D) -> void:
	_para = tomada
	_mistura = 1.0


## Movimento contínuo até outra tomada, que pode estar presa a algo que anda.
## Com "foco", a câmera acompanha esse nó no meio do caminho. "virada" é o trecho do movimento
## (de 0 a 1) em que ela gira para o lado: ainda no alto na descida, só no alto na subida.
## "arco" desvia o meio do caminho.
func _mover_camera(tomada: Camera3D, duracao: float, foco: Node3D = null, virada := Vector2(0, 1), arco := Vector3.ZERO) -> void:
	if _movimento != null:
		_movimento.kill()
	# Parte de onde a câmera está agora, presa ao mesmo nó que ela acompanhava.
	var preso_a: Node3D = _para.get_parent()
	if _de != null:
		_de.queue_free()
	_de = Node3D.new()
	preso_a.add_child(_de)
	_de.global_position = _posicao
	_de.rotation = Vector3(_inclinacao, _giro - preso_a.global_rotation.y, 0)
	_de_abertura = camera.fov
	_para = tomada
	_foco = foco
	_virada = virada
	_arco = arco
	_mistura = 0.0
	_movimento = create_tween()
	_movimento.tween_property(self, "_mistura", 1.0, duracao)
	# Espera pelo tempo, porque um movimento novo pode interromper este.
	await _esperar(duracao)


func _atualizar_camera(delta: float) -> void:
	_tempo_camera += delta
	_posicao = _para.global_position
	_inclinacao = _para.rotation.x
	_giro = _giro_no_mundo(_para)
	camera.fov = _para.fov
	if _mistura < 1.0:
		var suave := smoothstep(0.0, 1.0, _mistura)
		_posicao = _de.global_position.lerp(_posicao, suave) + _arco * 4.0 * suave * (1.0 - suave)
		_giro = lerp_angle(_giro_no_mundo(_de), _giro, smoothstep(_virada.x, _virada.y, _mistura))
		_inclinacao = lerpf(_de.rotation.x, _inclinacao, suave)
		camera.fov = lerpf(_de_abertura, _para.fov, suave)
		if _foco != null:
			var no_foco := smoothstep(0.0, 0.35, _mistura) * (1.0 - smoothstep(0.65, 1.0, _mistura))
			_inclinacao = lerpf(_inclinacao, _inclinacao_ate_o_foco(), no_foco)
	# Um balanço quase invisível, como câmera na mão.
	var balanco := Vector3(sin(_tempo_camera * 0.7), sin(_tempo_camera * 0.9 + 1.0), 0) * 0.004
	camera.global_position = _posicao
	camera.global_rotation = Vector3(_inclinacao, _giro, 0) + balanco


func _inclinacao_ate_o_foco() -> float:
	var ponto := (_foco as Boneco).posicao_do_rosto() if _foco is Boneco else _foco.global_position
	var trecho := ponto - _posicao
	# Se o foco ficou para trás, olha direto para baixo.
	var adiante := maxf(trecho.dot(Vector3(-sin(_giro), 0, -cos(_giro))), 0.001)
	return atan2(trecho.y, adiante)


func _giro_no_mundo(no: Node3D) -> float:
	return (no.get_parent() as Node3D).global_rotation.y + no.rotation.y


func _ao_pisar(quem: Boneco) -> void:
	if quem.get_parent() != self:
		return
	_som("viagem_passo_pedra", -12.0 if quem == raphael else -30.0)
