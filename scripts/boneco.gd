@tool
class_name Boneco
extends Node3D
## Personagem de blocos cinzas para cinemáticas: anda, senta, vira a cabeça e "fala".
## A posição do nó fica entre os pés, e a frente dele é -Z. Com "modelo", um corpo modelado veste os pivôs
## (ver CorpoModelado) e os blocos não aparecem.

signal pisou

const PELE := Color(0.72, 0.62, 0.55)
const ESCURO := Color(0.12, 0.11, 0.11)
const ALTURA_DO_ASSENTO := 0.5
## O que define a aparência, para fazer a cópia que aparece na foto da faixa de diálogo.
const APARENCIA: Array[String] = ["altura", "cor_pele", "cor_roupa", "cor_cabelo", "cabelo_longo", "mochila", "manga_curta", "batina", "pernas_nuas", "modelo"]

@export var altura := 1.75
@export var cor_pele := PELE
@export var cor_roupa := Color(0.5, 0.5, 0.55)
@export var cor_cabelo := Color(0.2, 0.17, 0.15)
@export var cabelo_longo := false
@export var mochila := false
@export var comeca_sentado := false
@export var manga_curta := false
## Batina preta comprida, com o colarinho branco.
@export var batina := false
## Só a túnica, sem calça.
@export var pernas_nuas := false
## Corpo modelado, no lugar dos blocos.
@export var modelo: PackedScene

## 0 = neutro, 1 = triste, -1 = com raiva. Muda a inclinação das sobrancelhas.
var humor := 0.0
var falando := false
## 0 = em pé, 1 = sentado.
var sentado := 0.0
## Quem se desloca de verdade, quando o boneco é só o corpo de um personagem (como o Andarilho).
var quem_anda: Node3D = self

var _quadril: Node3D
var _cabeca: Node3D
var _boca: Node3D
var _sobrancelhas: Array[Node3D] = []
var _coxas: Array[Node3D] = []
var _joelhos: Array[Node3D] = []
var _bracos: Array[Node3D] = []
var _cotovelos: Array[Node3D] = []
var _alvo_olhar: Variant = null
var _fase_passo := 0.0
var _intensidade_passo := 0.0
var _posicao_anterior := Vector3.ZERO
var _pai_anterior: Node
var _tempo := 0.0
var _estender := 0.0
var _colo := 0.0
var _encostar := 0.0
var _alcance := 0.0
var _ponto_da_mao: Callable
var _pelos: Array[Node3D] = []
var _corpo_modelado: CorpoModelado
## Falso enquanto se montam peças que o corpo modelado já tem.
var _com_blocos := true


func _ready() -> void:
	_com_blocos = modelo == null
	_montar()
	_com_blocos = true
	if modelo != null:
		_vestir_modelo()
	sentado = 1.0 if comeca_sentado else 0.0
	_posicao_anterior = quem_anda.position
	_posar(0.0)
	if _corpo_modelado != null:
		_acompanhar_modelo(0.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_tempo += delta
	_posar(delta)
	if _corpo_modelado != null:
		_acompanhar_modelo(delta)


## Anda pelos pontos (no espaço do nó pai), virando o corpo em cada trecho.
func andar_por(pontos: Array[Vector3], velocidade: float) -> void:
	var animacao := create_tween()
	var origem := position
	for ponto in pontos:
		var trecho := ponto - origem
		var duracao := maxf(trecho.length() / velocidade, 0.01)
		var plano := Vector2(trecho.x, trecho.z)
		if plano.length() > 0.01:
			_girar(animacao, atan2(-trecho.x, -trecho.z), minf(0.25, duracao))
			animacao.parallel().tween_property(self, "position", ponto, duracao)
		else:
			animacao.tween_property(self, "position", ponto, duracao)
		origem = ponto
	await animacao.finished


## Vira o corpo para um ponto do mundo.
func virar_para(ponto: Vector3, duracao := 0.4) -> void:
	var trecho := ponto - global_position
	var animacao := create_tween()
	_girar(animacao, atan2(-trecho.x, -trecho.z), duracao)
	await animacao.finished


func sentar(duracao := 0.7) -> void:
	await _mudar("sentado", 1.0, duracao)


func levantar(duracao := 0.45) -> void:
	await _mudar("sentado", 0.0, duracao)


func mudar_humor(valor: float, duracao := 0.5) -> void:
	await _mudar("humor", valor, duracao)


## Estica (1) ou recolhe (0) o braço direito, para mexer em algo à frente.
func estender_braco(valor: float, duracao := 0.4) -> void:
	await _mudar("_estender", valor, duracao)


## Leva a mão direita ao colo (1), quando está sentado, ou de volta para a perna (0).
func mao_no_colo(valor: float, duracao := 0.5) -> void:
	await _mudar("_colo", valor, duracao)


## Tomba o corpo e a cabeça para a direita, até a testa encostar no vidro (1).
func encostar(valor: float, duracao := 0.8) -> void:
	await _mudar("_encostar", valor, duracao)


## Leva a mão direita a um ponto do mundo e a mantém lá. "ponto" devolve um Vector3 a cada quadro,
## para a mão acompanhar quem se mexe. Se for longe demais, o braço só aponta.
func tocar(ponto: Callable, duracao := 0.6) -> void:
	_ponto_da_mao = ponto
	await _mudar("_alcance", 1.0, duracao)


func soltar(duracao := 0.5) -> void:
	await _mudar("_alcance", 0.0, duracao)


## Os pelos do antebraço direito se levantam (1) ou se deitam até sumir (0).
func arrepiar(valor: float, duracao := 0.5) -> void:
	if _pelos.is_empty():
		_criar_pelos()
	var animacao := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _pelos.size():
		animacao.tween_property(_pelos[i], "rotation:z", lerpf(-0.12, -1.45, valor), duracao).set_delay(i * 0.004)
		animacao.tween_property(_pelos[i], "scale", Vector3.ONE * maxf(valor, 0.01), duracao).set_delay(i * 0.004)
	await animacao.finished


## Aceita um Vector3 (ponto fixo), um Boneco (olha para o rosto), qualquer outro nó
## (acompanha, mesmo em movimento) ou null (olha para a frente).
func olhar(alvo: Variant) -> void:
	_alvo_olhar = alvo


## Outro boneco com a mesma cara e a mesma roupa.
func copiar() -> Boneco:
	var copia: Boneco = (get_script() as GDScript).new()
	for propriedade in aparencia():
		copia.set(propriedade, get(propriedade))
	return copia


func aparencia() -> Array[String]:
	return APARENCIA


func posicao_do_rosto() -> Vector3:
	return _cabeca.global_position + Vector3(0, 0.07 * altura, 0)


## Meio do antebraço direito.
func posicao_do_braco() -> Vector3:
	return _cotovelos[1].global_transform * Vector3(0, -0.08 * altura, 0)


func posicao_da_mao() -> Vector3:
	return _cotovelos[1].global_transform * Vector3(0, -0.17 * altura, 0)


func posicao_do_ombro(esquerdo: bool) -> Vector3:
	return _bracos[0 if esquerdo else 1].global_position + Vector3(0, 0.015 * altura, 0)


func _mudar(propriedade: String, valor: float, duracao: float) -> void:
	var animacao := create_tween().set_trans(Tween.TRANS_SINE)
	animacao.tween_property(self, propriedade, valor, duracao)
	await animacao.finished


func _girar(animacao: Tween, angulo: float, duracao: float) -> void:
	# O ângulo inicial só é lido quando o trecho começa.
	var inicio := [0.0]
	animacao.tween_callback(func() -> void: inicio[0] = rotation.y)
	animacao.tween_method(
		func(t: float) -> void: rotation.y = lerp_angle(inicio[0], angulo, t), 0.0, 1.0, duracao)


func _posar(delta: float) -> void:
	# Ao entrar ou sair do ônibus a posição muda de referência, e isso não é um passo.
	if quem_anda.get_parent() != _pai_anterior:
		_pai_anterior = quem_anda.get_parent()
		_posicao_anterior = quem_anda.position
	var trecho := quem_anda.position - _posicao_anterior
	var andado := Vector2(trecho.x, trecho.z).length()
	_posicao_anterior = quem_anda.position
	var andando := delta > 0.0 and andado / delta > 0.15
	_intensidade_passo = move_toward(_intensidade_passo, 1.0 if andando else 0.0, 6.0 * delta)
	var fase_antiga := _fase_passo
	_fase_passo += andado * PI / (0.42 * altura)
	if andando and floorf(fase_antiga / PI) != floorf(_fase_passo / PI):
		pisou.emit()

	var passada := sin(_fase_passo) * 0.55 * _intensidade_passo
	var perna := 0.24 * altura
	_quadril.position.y = lerpf(0.48 * altura, ALTURA_DO_ASSENTO, sentado) + absf(cos(_fase_passo)) * 0.025 * _intensidade_passo
	_quadril.rotation.x = -0.06 * _intensidade_passo
	for lado in 2:
		var sinal := 1.0 if lado == 0 else -1.0
		var dobra := maxf(-sinal * cos(_fase_passo), 0.0) * 0.7 * _intensidade_passo
		_coxas[lado].rotation.x = lerpf(sinal * passada, PI / 2.0, sentado)
		_joelhos[lado].position.y = -perna
		_joelhos[lado].rotation.x = lerpf(-dobra, -PI / 2.0, sentado)
		_bracos[lado].rotation = Vector3(lerpf(-sinal * passada * 0.8, 0.55, sentado), 0, 0)
		_cotovelos[lado].rotation.x = lerpf(0.2 + 0.3 * _intensidade_passo, 1.0, sentado)
	_bracos[1].rotation.x = lerpf(_bracos[1].rotation.x, 0.9, _estender)
	_cotovelos[1].rotation.x = lerpf(_cotovelos[1].rotation.x, 0.35, _estender)
	_bracos[1].rotation.x = lerpf(_bracos[1].rotation.x, 0.28, _colo)
	_bracos[1].rotation.z = -0.4 * _colo
	_cotovelos[1].rotation.x = lerpf(_cotovelos[1].rotation.x, 0.75, _colo)
	_quadril.rotation.z = -0.24 * _encostar
	if _alcance > 0.0:
		_levar_mao(1, _quadril.global_transform.affine_inverse() * (_ponto_da_mao.call() as Vector3), _alcance)

	_posar_cabeca(delta)


## Dobra o cotovelo na medida da distância e gira o ombro até a mão cair no ponto (no espaço do quadril).
func _levar_mao(lado: int, ponto: Vector3, peso: float) -> void:
	var braco := _bracos[lado]
	var alvo := ponto - braco.position
	var cima := 0.16 * altura
	var baixo := 0.17 * altura
	var distancia := clampf(alvo.length(), 0.1 * altura, cima + baixo - 0.005)
	var dobra := acos((distancia * distancia - cima * cima - baixo * baixo) / (2.0 * cima * baixo))
	var mao := Vector3(0, -cima - baixo * cos(dobra), -baixo * sin(dobra))
	var giro := Quaternion(mao.normalized(), alvo.normalized())
	braco.quaternion = braco.quaternion.slerp(giro, peso)
	_cotovelos[lado].rotation.x = lerpf(_cotovelos[lado].rotation.x, dobra, peso)


func _posar_cabeca(delta: float) -> void:
	var giro := 0.0
	var inclinacao := 0.0
	if _alvo_olhar != null:
		var ponto := _ponto_do_olhar()
		var local := global_transform.affine_inverse() * ponto - global_transform.affine_inverse() * posicao_do_rosto()
		giro = clampf(atan2(-local.x, -local.z), -1.3, 1.3)
		inclinacao = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.6, 0.5)
	if falando:
		inclinacao += sin(_tempo * 7.0) * 0.035 + sin(_tempo * 3.1) * 0.03
		giro += sin(_tempo * 2.3) * 0.04
	var suavidade := minf(6.0 * delta, 1.0)
	_cabeca.rotation.y = lerpf(_cabeca.rotation.y, giro, suavidade)
	_cabeca.rotation.x = lerpf(_cabeca.rotation.x, inclinacao, suavidade)
	_cabeca.rotation.z = -0.5 * _encostar
	var boca := Vozes.boca() if Vozes.soando() else absf(sin(_tempo * 11.0))
	_boca.scale.y = 1.0 + (boca * 3.0 if falando else 0.0)
	for lado in 2:
		_sobrancelhas[lado].rotation.z = (1.0 if lado == 0 else -1.0) * 0.4 * humor


func _vestir_modelo() -> void:
	_corpo_modelado = CorpoModelado.new()
	_corpo_modelado.altura = altura
	add_child(_corpo_modelado)
	_corpo_modelado.montar(modelo, _quadril, _cabeca, _bracos, _cotovelos, _coxas, _joelhos)
	_corpo_modelado.pintar(cor_pele, cor_cabelo, cor_roupa, cor_roupa)


func _acompanhar_modelo(delta: float) -> void:
	_corpo_modelado.falando = falando
	_corpo_modelado.humor = humor
	_corpo_modelado.acompanhar(delta, sentado)


func _ponto_do_olhar() -> Vector3:
	if _alvo_olhar is Boneco:
		return (_alvo_olhar as Boneco).posicao_do_rosto()
	if _alvo_olhar is Node3D:
		return (_alvo_olhar as Node3D).global_position
	return _alvo_olhar


func _montar() -> void:
	var a := altura
	_quadril = _pivo(self, Vector3(0, 0.48 * a, 0))
	_caixa(_quadril, Vector3(0.21, 0.34, 0.13) * a, Vector3(0, 0.17 * a, 0), cor_roupa)
	if mochila:
		_caixa(_quadril, Vector3(0.18, 0.25, 0.1) * a, Vector3(0, 0.19 * a, 0.115 * a), Color(0.25, 0.3, 0.4))
	if batina:
		_caixa(_quadril, Vector3(0.225, 0.46, 0.17) * a, Vector3(0, -0.2 * a, 0), cor_roupa)
		_caixa(_quadril, Vector3(0.075, 0.025, 0.075) * a, Vector3(0, 0.347 * a, 0), Color(0.95, 0.95, 0.93))
	_cabeca = _pivo(_quadril, Vector3(0, 0.36 * a, 0))
	# Assim ela tomba para o ombro mesmo quando está virada para o lado.
	_cabeca.rotation_order = EULER_ORDER_ZYX
	_caixa(_cabeca, Vector3(0.05, 0.05, 0.05) * a, Vector3(0, -0.01 * a, 0), cor_pele)
	_caixa(_cabeca, Vector3(0.1, 0.135, 0.11) * a, Vector3(0, 0.075 * a, 0), cor_pele)
	_caixa(_cabeca, Vector3(0.11, 0.045, 0.12) * a, Vector3(0, 0.14 * a, 0.006 * a), cor_cabelo)
	var comprimento := 0.2 if cabelo_longo else 0.08
	_caixa(_cabeca, Vector3(0.11, comprimento, 0.035) * a, Vector3(0, (0.16 - comprimento / 2.0) * a, 0.052 * a), cor_cabelo)
	_caixa(_cabeca, Vector3(0.014, 0.025, 0.018) * a, Vector3(0, 0.07 * a, -0.06 * a), cor_pele)
	_boca = _pivo(_cabeca, Vector3(0, 0.037 * a, -0.0555 * a))
	_caixa(_boca, Vector3(0.036, 0.004, 0.002) * a, Vector3.ZERO, Color(0.35, 0.18, 0.16))
	var ombro := 0.13 if modelo == null else CorpoModelado.largura_do_ombro(modelo)
	for lado in 2:
		var x := (-1.0 if lado == 0 else 1.0) * a
		_caixa(_cabeca, Vector3(0.014, 0.014, 0.003) * a, Vector3(x * 0.024, 0.086 * a, -0.055 * a), ESCURO)
		var sobrancelha := _pivo(_cabeca, Vector3(x * 0.024, 0.102 * a, -0.056 * a))
		_caixa(sobrancelha, Vector3(0.026, 0.005, 0.004) * a, Vector3.ZERO, cor_cabelo)
		_sobrancelhas.append(sobrancelha)
		var braco := _pivo(_quadril, Vector3(x * ombro, 0.32 * a, 0))
		_caixa(braco, Vector3(0.055, 0.17, 0.06) * a, Vector3(0, -0.08 * a, 0), cor_roupa)
		var cotovelo := _pivo(braco, Vector3(0, -0.16 * a, 0))
		_caixa(cotovelo, Vector3(0.045, 0.15, 0.05) * a, Vector3(0, -0.07 * a, 0), cor_pele if manga_curta else cor_roupa.darkened(0.1))
		_caixa(cotovelo, Vector3(0.04, 0.05, 0.05) * a, Vector3(0, -0.165 * a, 0), cor_pele)
		_bracos.append(braco)
		_cotovelos.append(cotovelo)
		var coxa := _pivo(_quadril, Vector3(x * 0.055, 0, 0))
		_caixa(coxa, Vector3(0.085, 0.25, 0.09) * a, Vector3(0, -0.12 * a, 0), cor_pele if pernas_nuas else cor_roupa.darkened(0.45))
		var joelho := _pivo(coxa, Vector3(0, -0.24 * a, 0))
		_caixa(joelho, Vector3(0.075, 0.22, 0.08) * a, Vector3(0, -0.11 * a, 0), cor_pele if pernas_nuas else cor_roupa.darkened(0.5))
		_caixa(joelho, Vector3(0.08, 0.035, 0.14) * a, Vector3(0, -0.2225 * a, -0.025 * a), ESCURO)
		_coxas.append(coxa)
		_joelhos.append(joelho)


func _criar_pelos() -> void:
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 7
	for i in 130:
		var raiz := Vector3(0.0228, -sorteio.randf_range(0.01, 0.135), sorteio.randf_range(-0.022, 0.022)) * altura
		var pelo := _pivo(_cotovelos[1], raiz)
		pelo.rotation = Vector3(sorteio.randf_range(-0.25, 0.25), 0, -0.12)
		pelo.scale = Vector3.ONE * 0.01
		_caixa(pelo, Vector3(0.0003, 0.008, 0.0003) * altura, Vector3(0, 0.004 * altura, 0), cor_cabelo.lerp(cor_pele, 0.35))
		_pelos.append(pelo)


func _pivo(pai: Node3D, posicao: Vector3) -> Node3D:
	var no := Node3D.new()
	no.position = posicao
	pai.add_child(no)
	return no


func _caixa(pai: Node3D, tamanho: Vector3, posicao: Vector3, cor: Color) -> void:
	if not _com_blocos:
		return
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = posicao
	pai.add_child(no)
