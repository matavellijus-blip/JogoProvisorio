@tool
class_name Combatente
extends Boneco
## Boneco que luta: túnica, manto, barba, espada, escudo ou arco, e as poses de combate.
## Quem manda na pose é outro nó (Santo, Inimigo ou a Turma), que muda angulo_arma, guarda e companhia.

enum Arma { NENHUMA, MADEIRA, ACO, LANCA, BASTAO }

const APARENCIA_DE_LUTA: Array[String] = ["barba", "tunica", "gorro", "manto", "cor_manto", "bainha", "escudo_gasto", "elmo"]
const MADEIRA := Color(0.55, 0.4, 0.24)
const ACO := Color(0.75, 0.78, 0.84)
const COURO := Color(0.3, 0.2, 0.13)
const BRONZE := Color(0.72, 0.55, 0.28)
const ARMAS := "res://arte/modelos/armas/%s.gltf"

@export var barba := false
@export var tunica := true
## Gorro redondo dos soldados desta época.
@export var gorro := false
## Elmo e couraça de placas, sobre a túnica.
@export var elmo := false
@export var manto := false
@export var cor_manto := Color(0.5, 0.4, 0.2)
@export var arma := Arma.NENHUMA
@export var escudo := false
@export var cor_escudo := Color(0.5, 0.2, 0.17)
@export var tamanho_escudo := 1.0
@export var arco := false
## Espada guardada do lado esquerdo, para quem está de serviço e não em luta.
@export var bainha := false
## Escudo com a tinta gasta: 0 = novo, 1 = quase sem tinta.
@export_range(0.0, 1.0) var escudo_gasto := 0.45

## Quanto os braços obedecem à luta: 0 = braços soltos, 1 = em posição de combate.
var empunhando := 0.0
## Graus: 0 aponta para a frente, 90 para cima.
var angulo_arma := -35.0
## 0 = escudo ao lado do corpo, 1 = na frente do peito, 2 = braço esticado, no golpe de escudo.
var guarda := 0.0
## Graus de inclinação do corpo: positivo para trás.
var inclinacao := 0.0
## Graus que a luta soma à inclinação, no corpo modelado.
var balanco := 0.0
## 0 = de pé, 1 = caído sentado no chão.
var no_chao := 0.0
## Com no_chao: 1 = jogado para trás, com as mãos no chão; 0 = sentado reto, com as mãos livres.
var recostado := 1.0
## 0 = de pé, 1 = de joelhos.
var ajoelhado := 0.0
## 0 = de pé, 1 = deitado de costas.
var deitado := 0.0
## 0 = de pé, 1 = de quatro, com os joelhos e as mãos no chão. Só no corpo modelado, com "ajoelhado" em 1.
var de_quatro := 0.0
## De quatro: 1 = os cotovelos cedem, e o peito vai quase ao chão.
var cotovelos_cedem := 0.0
## De quatro: -1 = a cabeça pende, 1 = ela se ergue e olha para a frente.
var cabeca_erguida := 0.0
## 1 = caído de bruços, com o rosto de lado.
var de_brucos := 0.0
## De bruços: 1 = os braços esticados além da cabeça, um pouco acima do chão, puxados por alguém.
var arrastado := 0.0
## Quem bate com bastão segura com as duas mãos durante o golpe.
var duas_maos := false
## Ponto do mundo em que o golpe acerta, ou null. No fim do corte, a arma aponta para ele.
var mira: Variant = null
var agachado := 0.0
## Arco: 0 = solto, 1 = corda puxada.
var puxando := 0.0
var rindo := false
## 0 = boca reta, 1 = sorriso.
var sorriso := 0.0
## As duas mãos fechando a fivela do cinto.
var na_fivela := 0.0
## Braço direito em volta do pescoço de quem está na frente.
var agarrando := 0.0
## Carregando algo na frente do corpo, com as duas mãos. O objeto vai em nas_maos().
var segurando := 0.0
## Carregando um peso no ombro direito. O objeto vai em no_ombro().
var carregando := 0.0
## Quanto do sinal na testa já foi traçado com o polegar. A mão sobe com levar_a_testa().
var sinal := 0.0
## 0 = parado, 1 = passo longo à frente, com o peso no golpe. Só no corpo modelado.
var investida := 0.0
## A espada deixa um vulto no ar quando corta. Só no corpo modelado, e antes de ele entrar na cena.
var com_rastro := false
## As duas mãos cobrindo o rosto, no choro.
var maos_no_rosto := 0.0
## Os braços atrás das costas, presos a uma estaca.
var amarrado := 0.0
## A cabeça cai no peito e o tronco cede.
var desfalecido := 0.0
## A mão esquerda aberta, apontada para a frente: o gesto de mandar parar.
var apontando := 0.0
## Sentado em um trono: 1 = as mãos nos braços dele. "braco_da_cadeira" é a ponta do braço direito, em metros, a partir
## dos pés: para o lado, para cima e para trás.
var nos_bracos := 0.0
var braco_da_cadeira := Vector3(0.52, 0.76, -0.3)
## Golpe ou reação de corpo inteiro (ver MovimentosDeLuta). Vazio: valem as poses simples acima.
var movimento := ""
## Em que ponto do movimento ele está: 0 a 1 prepara, 1 a 2 corta, 2 a 3 volta.
var momento := 0.0
## Cor que avisa o golpe. Transparente: a arma fica com a cor dela.
var aviso := Color.TRANSPARENT

var _espada: Node3D
var _escudo: Node3D
var _manto: Node3D
var _arco: Node3D
var _flecha: Node3D
var _material_arma := StandardMaterial3D.new()
var _cor_da_arma := Color.WHITE
## As duas metades da corda do arco modelado.
var _corda: Array[Node3D] = []
var _caida: Node3D
var _cantos: Array[Node3D] = []
var _nas_maos: Node3D
var _no_ombro: Node3D
var _base_de_luta := 0.0
var _giro_do_tronco := 0.0
## Tranco de uma pancada: quanto o tronco cedeu e com que velocidade.
var _tranco := Vector2.ZERO
var _tranco_velocidade := Vector2.ZERO
## O quadril saiu do lugar para apoiar as mãos ou o peito no chão.
var _apoiado := false
var _pano_do_rosto: Node3D
var _cinto: Node3D
var _movimento_atual := ""
var _peso_do_movimento := 0.0
var _pose := PackedFloat32Array()
## Pose de onde saiu, para um golpe emendar no outro sem pulo.
var _pose_de_antes := PackedFloat32Array()
var _emenda := 1.0
var _cabeca_sem_movimento := Vector3.ZERO


func aparencia() -> Array[String]:
	return super() + APARENCIA_DE_LUTA


func vestir_manto(sim: bool) -> void:
	_manto.visible = sim


## Puxa o manto sobre a cabeça e cobre o rosto até os olhos.
func cobrir_rosto(sim: bool) -> void:
	_pano_do_rosto.visible = sim


## Tiras de linho no peito e num dos braços, por cima da túnica. Só no corpo modelado.
func enfaixar(sim := true) -> void:
	if _corpo_modelado != null:
		_corpo_modelado.usar_na_roupa("Corpo", {"enfaixado": 1.0 if sim else 0.0})


## Terra na roupa: 0 = limpa, 1 = imunda. Só no corpo modelado.
func sujar(quanto: float) -> void:
	if _corpo_modelado != null:
		_corpo_modelado.usar_na_roupa("Corpo", {"poeira": quanto})


## Sangue que encharca a túnica, no tronco: 0 = nenhum, 1 = quase inteira. Só no corpo modelado.
func ensanguentar(quanto: float) -> void:
	if _corpo_modelado != null and not Ajustes.sem_sangue:
		_corpo_modelado.usar_na_roupa("Corpo", {"ensanguentado": quanto})


## O cinto com a fivela, que era a marca do soldado.
func mostrar_cinto(sim: bool) -> void:
	_cinto.visible = sim


## Parte do corpo em que se prende alguma coisa: uma flecha, uma atadura.
func membro(nome: String) -> Node3D:
	match nome:
		"cabeca":
			return _cabeca
		"braco_e":
			return _bracos[0]
		"braco_d":
			return _bracos[1]
		"coxa_e":
			return _coxas[0]
		"coxa_d":
			return _coxas[1]
	return _quadril


func manto_no() -> Node3D:
	return _manto


## Mostra o pano costurado que já vem no manto modelado. Falso se o modelo não tem um.
func costurar_remendo() -> bool:
	if _corpo_modelado == null or _corpo_modelado.malha("Remendo") == null:
		return false
	_corpo_modelado.mostrar("Remendo", true)
	return true


func mostrar_arma(sim: bool) -> void:
	_espada.visible = sim


func mostrar_escudo(sim: bool) -> void:
	_escudo.visible = sim


func tem_arma_na_mao() -> bool:
	return _espada.visible


func tem_escudo_na_mao() -> bool:
	return escudo and _escudo.visible


## Uma espada igual à dele, para jogar ou segurar com a outra mão.
func espada_solta() -> Node3D:
	var solta := Node3D.new()
	_criar_espada(solta)
	return solta


## Nó que acompanha a mão. O zero dele fica na palma.
func palma(esquerda: bool) -> Node3D:
	return _pivo(_cotovelos[0 if esquerda else 1], Vector3(0, -0.17 * altura, 0))


## Ponto entre as duas mãos, na frente da barriga.
func nas_maos() -> Node3D:
	return _nas_maos


func no_ombro() -> Node3D:
	return _no_ombro


## A espada fica no chão, ao lado dele.
func largar_arma() -> void:
	if not _espada.visible or arma == Arma.NENHUMA:
		return
	_espada.visible = false
	_caida = espada_solta()
	get_parent().add_child(_caida)
	_caida.top_level = true
	_caida.global_transform = _espada.global_transform
	var chao := global_position + global_basis * Vector3(0.45, 0.04, -0.5) * altura / 1.7
	var cair := _caida.create_tween().set_parallel()
	cair.tween_property(_caida, "global_position", chao, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	cair.tween_property(_caida, "global_rotation", Vector3(0, global_rotation.y + 0.7, PI / 2), 0.35)


func pegar_arma() -> void:
	if _caida != null:
		_caida.queue_free()
		_caida = null
	_espada.visible = arma != Arma.NENHUMA


## Leva a mão direita à testa. O traço segue "sinal": de cima para baixo e depois da esquerda para a direita
## de quem faz o sinal, como no costume latino de hoje. soltar() desce a mão.
func levar_a_testa(duracao := 0.6) -> void:
	sinal = 0.0
	await tocar(_ponto_do_sinal, duracao)


func fazer_sinal(duracao := 1.1) -> void:
	await levar_a_testa()
	var tracar := create_tween()
	tracar.tween_property(self, "sinal", 1.0, duracao)
	await tracar.finished
	await soltar(0.6)


func _ponto_do_sinal() -> Vector3:
	var baixo := clampf(sinal / 0.4, 0.0, 1.0)
	var volta := clampf((sinal - 0.4) / 0.2, 0.0, 1.0)
	var lado := clampf((sinal - 0.6) / 0.4, 0.0, 1.0)
	var y := lerpf(lerpf(0.135, 0.085, baixo), 0.112, volta)
	# O boneco olha para -Z, então a esquerda dele é o lado negativo de X.
	var x := lerpf(lerpf(0.0, -0.03, volta), 0.03, lado)
	return _cabeca.global_transform * (Vector3(x, y, -0.085) * altura)


## O corpo cede a uma pancada e volta. "forca" positiva joga o tronco para trás; 1 é um golpe médio.
func levar_pancada(forca: float) -> void:
	_tranco_velocidade += Vector2(forca * 5.0, forca * randf_range(-3.5, 3.5))


func posicao_do_peito() -> Vector3:
	return _quadril.global_transform * Vector3(0, 0.24 * altura, -0.07 * altura)


func posicao_da_cintura() -> Vector3:
	return _quadril.global_transform * Vector3(0, 0.03 * altura, -0.08 * altura)


## Ponto na superfície das costas: "lado" e "alto" em partes da altura, a partir do quadril.
func ponto_das_costas(lado: float, alto: float) -> Vector3:
	return _quadril.global_transform * (Vector3(lado, alto, 0.07) * altura)


## Muda várias poses de uma vez, por exemplo {"no_chao": 1.0, "guarda": 0.0}.
func posar_para(poses: Dictionary, duracao := 0.4) -> void:
	var animacao := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for pose: String in poses:
		animacao.tween_property(self, pose, poses[pose], duracao)
	await animacao.finished


func _posar(delta: float) -> void:
	_desfazer_movimento()
	_cabeca.rotation.y += _giro_do_tronco
	_giro_do_tronco = 0.0
	super(delta)
	if _espada == null:
		return
	_posar_tronco()
	if arco:
		_posar_arco()
	elif empunhando > 0.0:
		_posar_espada()
	if escudo:
		_posar_escudo()
	_posar_maos()
	if nos_bracos > 0.0:
		_apoiar_nos_bracos()
	for lado in 2:
		_cantos[lado].rotation.z = (-0.75 if lado == 0 else 0.75) * sorriso
	if modelo == null:
		_material_arma.albedo_color = aviso if aviso.a > 0.0 else (MADEIRA if arma in [Arma.MADEIRA, Arma.BASTAO] else ACO)
	else:
		_material_arma.albedo_color = _cor_da_arma.lerp(aviso, 0.6) if aviso.a > 0.0 else _cor_da_arma
	_material_arma.emission_enabled = aviso.a > 0.0
	_material_arma.emission = aviso
	if modelo != null:
		_assentar(delta)
	_mover_no_golpe(delta)
	if maxf(de_quatro, de_brucos) > 0.0:
		_apoiar_no_chao()
	elif _apoiado:
		_apoiado = false
		_quadril.position.z = 0.0


func _apoiar_nos_bracos() -> void:
	for lado in 2:
		var sinal := -1.0 if lado == 0 else 1.0
		var ponto := _quadril.transform.affine_inverse() * (braco_da_cadeira * Vector3(sinal, 1, 1))
		# A mão direita larga o braço do trono quando ele a estende.
		_mover_braco(lado, ponto, Vector3(sinal, -0.5, 0.8), nos_bracos * (1.0 - _estender if lado == 1 else 1.0))


## Só no corpo modelado: posição de luta, tronco que gira com o golpe e os pés no chão.
func _assentar(delta: float) -> void:
	var de_pe := (1.0 - maxf(no_chao, maxf(deitado, ajoelhado))) * (1.0 - sentado)
	var parado := 1.0 - _intensidade_passo
	var luta := maxf(empunhando, puxando) * de_pe
	_base_de_luta = lerpf(_base_de_luta, luta * parado * (1.0 - agachado), minf(9.0 * delta, 1.0))
	_coxas[0].rotation.x += 0.42 * _base_de_luta
	_joelhos[0].rotation.x -= 0.5 * _base_de_luta
	_coxas[1].rotation.x -= 0.2 * _base_de_luta
	_joelhos[1].rotation.x -= 0.34 * _base_de_luta
	# O ombro da espada vai para trás quando ela sobe e entra com o corte. No golpe de escudo, entra o outro.
	var giro := 0.0
	if arco:
		giro = -1.05 * puxando
	else:
		giro = remap(clampf(angulo_arma, -60.0, 130.0), -60.0, 130.0, 0.32, -0.42)
		giro = lerpf(giro, -0.5, clampf(guarda - 1.0, 0.0, 1.0))
	giro *= luta
	_quadril.rotation.y = giro
	# A cabeça continua olhando para onde olhava.
	_cabeca.rotation.y -= giro
	_giro_do_tronco = giro
	for lado in 2:
		_coxas[lado].rotation.y = -giro * 0.75
		_coxas[lado].rotation.z = (-0.09 if lado == 0 else 0.09) * _base_de_luta
	# O passo do golpe: a perna da frente avança e a de trás empurra.
	_coxas[0].rotation.x += 0.42 * investida * de_pe
	_joelhos[0].rotation.x -= 0.38 * investida * de_pe
	_coxas[1].rotation.x -= 0.42 * investida * de_pe
	_joelhos[1].rotation.x += 0.18 * investida * de_pe
	_ceder(delta)
	# Respiração.
	if deitado < 0.5:
		_quadril.rotation.x += sin(_tempo * 1.9 + altura * 40.0) * 0.007 * parado
	var peso := de_pe
	if peso > 0.0:
		_quadril.position.y = lerpf(_quadril.position.y, _corpo_modelado.altura_do_quadril(), peso)


## Devolve o que o movimento mexeu e a pose comum não refaz sozinha a cada quadro.
func _desfazer_movimento() -> void:
	if _peso_do_movimento <= 0.0 or _espada == null:
		return
	_cabeca.rotation = _cabeca_sem_movimento
	_quadril.position.x = 0.0
	_quadril.position.z = 0.0
	_quadril.rotation = Vector3.ZERO
	_espada.rotation = Vector3.ZERO
	for lado in 2:
		_coxas[lado].rotation = Vector3.ZERO


## O golpe desenhado entra por cima da pose comum: primeiro o quadril, depois os pés no chão,
## os braços e, por fim, a lâmina, que aponta para onde o quadro manda.
func _mover_no_golpe(delta: float) -> void:
	var ligado := movimento != ""
	if ligado and movimento != _movimento_atual:
		if _peso_do_movimento > 0.0:
			_pose_de_antes = _pose
			_emenda = 0.0
		_movimento_atual = movimento
	_peso_do_movimento = move_toward(_peso_do_movimento, 1.0 if ligado else 0.0, delta / (0.07 if ligado else 0.22))
	if _peso_do_movimento <= 0.0:
		_emenda = 1.0
		if _corpo_modelado != null:
			_corpo_modelado.pes_no_chao = 0.0
		return
	if ligado:
		_pose = MovimentosDeLuta.pose(movimento, momento)
	_emenda = minf(_emenda + delta / 0.09, 1.0)
	var pose := _pose
	if _emenda < 1.0:
		pose = _pose.duplicate()
		for i in pose.size():
			pose[i] = lerpf(_pose_de_antes[i], _pose[i], smoothstep(0.0, 1.0, _emenda))
		_pose = pose
	var peso := smoothstep(0.0, 1.0, _peso_do_movimento) * (1.0 - maxf(no_chao, maxf(deitado, sentado)))
	_cabeca_sem_movimento = _cabeca.rotation
	_mover_quadril(pose, peso)
	_mover_braco(1, _lugar(pose, "mao"), Vector3(0.6, -0.7, 0.45), peso)
	if escudo and _escudo.visible:
		var face := _lugar_cru(pose, "face")
		_escudo.position = _escudo.position.lerp(_lugar(pose, "escudo"), peso)
		var virado := Basis.from_euler(Vector3(deg_to_rad(face.y), deg_to_rad(-face.x), deg_to_rad(-face.z)))
		_escudo.quaternion = _escudo.quaternion.slerp((_quadril.basis.inverse() * virado).get_rotation_quaternion(), peso)
		_mover_braco(0, _escudo.transform * Vector3(0, 0, 0.03 * altura), Vector3(-0.6, -0.7, 0.45), peso)
	else:
		# Sem escudo, o braço esquerdo só faz o contrapeso.
		_mover_braco(0, _lugar(pose, "escudo"), Vector3(-0.6, -0.7, 0.45), peso)
	var lamina := _lugar_cru(pose, "lamina")
	var apontar := Basis(Vector3.UP, deg_to_rad(-lamina.x)) * Basis(Vector3.RIGHT, deg_to_rad(lamina.y)) * Basis(Vector3.BACK, deg_to_rad(lamina.z))
	if mira != null:
		var daqui := global_transform.affine_inverse() * (mira as Vector3) - _quadril.transform * (_bracos[1].transform * (_cotovelos[1].transform * _espada.position))
		var acerto := smoothstep(1.3, 1.95, momento) * (1.0 - smoothstep(2.3, 2.8, momento))
		apontar = apontar.slerp(Basis.looking_at(daqui, Vector3.UP), acerto)
	var mao := _quadril.basis * _bracos[1].basis * _cotovelos[1].basis
	_espada.quaternion = _espada.quaternion.slerp((mao.inverse() * apontar).get_rotation_quaternion(), peso)
	if duas_maos:
		# A mão esquerda segura o bastão logo à frente da direita.
		var no_cabo := _bracos[1].transform * (_cotovelos[1].transform * (_espada.transform * Vector3(0, 0, -0.12 * altura)))
		_mover_braco(0, no_cabo, Vector3(-0.6, -0.7, 0.45), peso)


## De quatro e de bruços: o tronco deita, e as mãos ficam presas a pontos do chão enquanto o corpo balança.
func _apoiar_no_chao() -> void:
	_apoiado = true
	var a := altura
	var quatro := de_quatro * (1.0 - de_brucos)
	var peso := maxf(de_quatro, de_brucos)
	var folego := sin(_tempo * 3.4)
	var curva := lerpf(-deg_to_rad(82.0 + 23.0 * cotovelos_cedem), -PI / 2.0 + 0.17 * arrastado, de_brucos) + 0.012 * folego * quatro
	var tomba := _tranco.y * lerpf(0.5, 0.25, de_brucos)
	var tronco := Basis(Vector3.UP, 0.0) * Basis(Vector3.RIGHT, curva + _tranco.x * 0.35) * Basis(Vector3.UP, tomba)
	_quadril.quaternion = _quadril.quaternion.slerp(tronco.get_rotation_quaternion(), peso)
	_quadril.position.y = lerpf(_quadril.position.y, lerpf(0.275, 0.077 + 0.002 * folego, de_brucos) * a, peso)
	_quadril.position.z = -0.14 * a * de_brucos
	for lado in 2:
		var sinal := -1.0 if lado == 0 else 1.0
		# De quatro, as coxas continuam em pé. De bruços, uma perna fica esticada e a outra, dobrada ao lado.
		var em_pe := _quadril.quaternion.inverse() * Quaternion(Vector3.BACK, 0.05 * sinal)
		var dobrada := Basis(Vector3.BACK, 0.5) * Basis(Vector3.UP, -1.5) if lado == 1 else Basis(Vector3.BACK, -0.14) * Basis(Vector3.UP, 0.4)
		_coxas[lado].quaternion = _coxas[lado].quaternion.slerp(em_pe.slerp(dobrada.get_rotation_quaternion(), de_brucos), peso)
		_joelhos[lado].rotation.x = lerpf(_joelhos[lado].rotation.x, lerpf(-PI / 2.0, -1.25 if lado == 1 else -0.06, de_brucos), peso)
	var para_ele := _quadril.transform.affine_inverse()
	for lado in 2:
		var sinal := -1.0 if lado == 0 else 1.0
		var no_punho := Vector3(0.14 * sinal, 0.05, -0.35)
		var no_antebraco := Vector3(0.1 * sinal, 0.03, -0.49)
		var caido := Vector3(0.27, 0.025, -0.5) if lado == 1 else Vector3(-0.17, 0.025, -0.68)
		var puxado := Vector3(0.12 * sinal, 0.24, -0.8)
		var onde := no_punho.lerp(no_antebraco, cotovelos_cedem).lerp(caido.lerp(puxado, arrastado), de_brucos) * a
		var cotovelo := Vector3(0.5 * sinal, -0.2 - 0.8 * cotovelos_cedem, 0.8).lerp(Vector3(sinal, 0.1, 0.2), de_brucos)
		_mover_braco(lado, para_ele * onde, para_ele.basis * cotovelo, peso * (1.0 - (_alcance if lado == 1 else apontando) * (1.0 - de_brucos)))
	var caida := Vector3(lerpf(-0.55, 0.75, cabeca_erguida * 0.5 + 0.5) - clampf(_tranco_velocidade.x * 0.04, -0.4, 0.4), _cabeca.rotation.y, _tranco.y)
	var no_chao_de_lado := Vector3(0.1 - 0.75 * arrastado, -1.25 * (1.0 - arrastado), 0.0)
	_cabeca.rotation = _cabeca.rotation.lerp(caida.lerp(no_chao_de_lado, de_brucos), peso)


func _mover_quadril(pose: PackedFloat32Array, peso: float) -> void:
	var tronco := _lugar_cru(pose, "tronco")
	var corpo: int = MovimentosDeLuta.CAMPOS["corpo"]
	var giro := Basis(Vector3.UP, deg_to_rad(tronco.y) + _tranco.y * 0.6)
	giro = Basis(Vector3.RIGHT, deg_to_rad(-tronco.x) + _tranco.x) * Basis(Vector3.BACK, deg_to_rad(-tronco.z)) * giro
	_quadril.quaternion = _quadril.quaternion.slerp(giro.get_rotation_quaternion(), peso)
	var pes: Array[Vector3] = [_lugar(pose, "pe_e"), _lugar(pose, "pe_d")]
	var tornozelo := Vector3(0, CorpoModelado.TORNOZELO * altura, 0)
	var cima := CorpoModelado.PERNA * altura
	var baixo := (CorpoModelado.PERNA - CorpoModelado.TORNOZELO) * altura
	var alto := (0.48 - pose[corpo + 1]) * altura
	var frente := -pose[corpo] * altura
	for lado in 2:
		# Pernas abertas não chegam ao chão com o quadril alto.
		pes[lado] += tornozelo
		var raiz := _quadril.basis * _coxas[lado].position
		var longe := Vector2(pes[lado].x - raiz.x, pes[lado].z - raiz.z - frente).length()
		var perna := (cima + baixo) * 0.995
		alto = minf(alto, pes[lado].y - raiz.y + sqrt(maxf(perna * perna - longe * longe, 0.01)))
	_quadril.position = _quadril.position.lerp(Vector3(0, alto, frente), peso)
	var para_ele := _quadril.transform.affine_inverse()
	for lado in 2:
		var joelho := para_ele.basis * Vector3(-0.12 if lado == 0 else 0.12, 0, -1)
		_dobrar(_coxas[lado], _joelhos[lado], para_ele * pes[lado], cima, baixo, joelho, -1.0, peso)
	if _corpo_modelado != null:
		_corpo_modelado.pes_no_chao = peso
	# O rosto continua no adversário, com um pouco do balanço do corpo.
	var olhando := Basis.from_euler(_cabeca_sem_movimento * Vector3(1, 0, 1))
	var firme := (_quadril.basis.inverse() * olhando).get_rotation_quaternion()
	_cabeca.quaternion = _cabeca.quaternion.slerp(Quaternion.IDENTITY.slerp(firme, 0.85), peso)


func _mover_braco(lado: int, ponto: Vector3, cotovelo: Vector3, peso: float) -> void:
	_dobrar(_bracos[lado], _cotovelos[lado], ponto, 0.16 * altura, 0.17 * altura, cotovelo, 1.0, peso)


## Dobra braço ou perna até a ponta cair no alvo, com a junta virada para "para_onde". Tudo no espaço do quadril.
## "sentido" é o lado para onde a junta fecha: 1 no cotovelo, -1 no joelho.
func _dobrar(raiz: Node3D, junta: Node3D, alvo: Vector3, cima: float, baixo: float, para_onde: Vector3, sentido: float, peso: float) -> void:
	var trecho := alvo - raiz.position
	var distancia := clampf(trecho.length(), absf(cima - baixo) + 0.12 * cima, (cima + baixo) * 0.998)
	var reto := trecho.normalized()
	var fora := (para_onde - reto * para_onde.dot(reto)).normalized()
	var angulo := acos(clampf((cima * cima + distancia * distancia - baixo * baixo) / (2.0 * cima * distancia), -1.0, 1.0))
	var osso := reto * cos(angulo) + fora * sin(angulo)
	var resto := (reto * distancia - osso * cima).normalized()
	var dobra := acos(clampf(osso.dot(resto), -1.0, 1.0))
	# Com a junta fechando no sentido certo, a ponta vai para -Z (cotovelo) ou +Z (joelho) do osso de cima.
	var z := -sentido * (resto - osso * resto.dot(osso)).normalized()
	var y := -osso
	var giro := Basis(y.cross(z), y, z).orthonormalized().get_rotation_quaternion()
	raiz.quaternion = raiz.quaternion.slerp(giro, peso)
	junta.rotation.x = lerpf(junta.rotation.x, sentido * dobra, peso)


func _lugar_cru(pose: PackedFloat32Array, campo: String) -> Vector3:
	var i: int = MovimentosDeLuta.CAMPOS[campo]
	return Vector3(pose[i], pose[i + 1], pose[i + 2])


## De [direita, cima, frente], em partes da altura, para metros.
func _lugar(pose: PackedFloat32Array, campo: String) -> Vector3:
	return _lugar_cru(pose, campo) * Vector3(1, 1, -1) * altura


func _ceder(delta: float) -> void:
	var passos := maxi(1, ceili(delta / 0.02))
	for i in passos:
		var dt := delta / passos
		_tranco_velocidade += (-_tranco * 190.0 - _tranco_velocidade * 15.0) * dt
		_tranco += _tranco_velocidade * dt
	_tranco = _tranco.clampf(-0.5, 0.5)
	_quadril.rotation.x += _tranco.x
	_quadril.rotation.y += _tranco.y * 0.6
	# A cabeça chega atrasada.
	_cabeca.rotation.x -= clampf(_tranco_velocidade.x * 0.03, -0.35, 0.35)
	_cabeca.rotation.z = lerpf(_cabeca.rotation.z, _tranco.y, 0.5)


func _acompanhar_modelo(delta: float) -> void:
	_corpo_modelado.sorriso = maxf(sorriso, 0.8 if rindo else 0.0)
	_corpo_modelado.falando = falando or rindo
	_corpo_modelado.humor = humor
	_corpo_modelado.mostrar("Manto", _manto.visible)
	_corpo_modelado.acompanhar(delta, maxf(maxf(sentado, de_brucos), maxf(deitado, no_chao)))
	if _manto.visible:
		# O que está preso no manto balança com ele.
		_manto.transform = _quadril.transform.affine_inverse() * _corpo_modelado.ponto_do_manto().translated_local(Vector3(0, 0.01, 0.015) * altura)


func _vestir_modelo() -> void:
	super()
	_corpo_modelado.pintar(cor_pele, cor_cabelo, cor_roupa, cor_manto)
	if not barba:
		_corpo_modelado.tirar("Barba")
	if not gorro:
		_corpo_modelado.tirar("Gorro")
	_corpo_modelado.mostrar("Manto", manto)
	if com_rastro:
		var rastro := RastroDaArma.new()
		rastro.espada = _espada
		add_child(rastro)


## Uma peça de arte/modelos/armas, já com os materiais finais.
func _peca(nome: String, pai: Node3D) -> Node3D:
	var peca: Node3D = (load(ARMAS % nome) as PackedScene).instantiate()
	pai.add_child(peca)
	CorpoModelado.vestir(peca, {"lamina": _material_arma})
	return peca


func _posar_tronco() -> void:
	var a := altura
	_quadril.rotation.x += deg_to_rad(inclinacao + balanco)
	if rindo:
		_quadril.position.y += absf(sin(_tempo * 14.0)) * 0.012 * a
		_quadril.rotation.x += 0.12
		_cabeca.rotation.x = lerpf(_cabeca.rotation.x, 0.3, 0.2)
	if agachado > 0.0:
		_quadril.position.y -= 0.075 * a * agachado
		_quadril.rotation.x -= 0.3 * agachado
		for lado in 2:
			_coxas[lado].rotation.x += 0.95 * agachado
			_joelhos[lado].rotation.x -= 1.25 * agachado
	if ajoelhado > 0.0:
		_quadril.position.y = lerpf(_quadril.position.y, 0.275 * a, ajoelhado)
		for lado in 2:
			# As coxas ficam em pé, mesmo com o corpo curvado para a frente.
			_coxas[lado].rotation.x = lerpf(_coxas[lado].rotation.x, -deg_to_rad(inclinacao + balanco), ajoelhado)
			_joelhos[lado].rotation.x = lerpf(_joelhos[lado].rotation.x, -PI / 2.0, ajoelhado)
	if no_chao > 0.0:
		_quadril.position.y = lerpf(_quadril.position.y, 0.05 * a, no_chao)
		_quadril.rotation.x = lerpf(_quadril.rotation.x, 0.42 * recostado, no_chao)
		for lado in 2:
			_coxas[lado].rotation.x = lerpf(_coxas[lado].rotation.x, 1.5 if lado == 0 else 1.25, no_chao)
			_joelhos[lado].rotation.x = lerpf(_joelhos[lado].rotation.x, -0.5 if lado == 0 else -0.05, no_chao)
			# As mãos apoiam atrás do corpo.
			_bracos[lado].rotation.x = lerpf(_bracos[lado].rotation.x, -0.85, no_chao * recostado)
			_cotovelos[lado].rotation.x = lerpf(_cotovelos[lado].rotation.x, 0.1, no_chao * recostado)
	if deitado > 0.0:
		var respirar := sin(_tempo * 4.5) * 0.004 * a
		_quadril.position.y = lerpf(_quadril.position.y, 0.075 * a + respirar, deitado)
		_quadril.rotation.x = lerpf(_quadril.rotation.x, PI / 2.0, deitado)
		for lado in 2:
			_coxas[lado].rotation.x = lerpf(_coxas[lado].rotation.x, 0.0 if lado == 0 else 0.75, deitado)
			_joelhos[lado].rotation.x = lerpf(_joelhos[lado].rotation.x, 0.0 if lado == 0 else -1.4, deitado)
			_bracos[lado].rotation = _bracos[lado].rotation.lerp(Vector3(0, 0, -0.7 if lado == 0 else 0.7), deitado)
			_cotovelos[lado].rotation.x = lerpf(_cotovelos[lado].rotation.x, 0.15, deitado)


## O braço direito acompanha a espada; o punho gira para ela ficar exatamente no ângulo pedido.
func _posar_espada() -> void:
	var peso := empunhando * (1.0 - maxf(no_chao, deitado)) * (1.0 - _alcance)
	var antebraco := deg_to_rad(62.0 + angulo_arma * 0.6)
	_bracos[1].rotation = _bracos[1].rotation.lerp(Vector3(antebraco - 0.6, 0, 0), peso)
	_cotovelos[1].rotation.x = lerpf(_cotovelos[1].rotation.x, 0.6, peso)
	_espada.rotation.x = deg_to_rad(angulo_arma) - _bracos[1].rotation.x - _cotovelos[1].rotation.x


func _posar_maos() -> void:
	var a := altura
	if na_fivela > 0.0:
		var puxao := sin(_tempo * 3.0) * 0.008 * a
		_levar_mao(0, Vector3(-0.035 * a - puxao, 0.035 * a, -0.1 * a), na_fivela)
		_levar_mao(1, Vector3(0.04 * a + puxao, 0.03 * a, -0.105 * a), na_fivela)
	if agarrando > 0.0:
		_levar_mao(1, Vector3(-0.03, 0.33, -0.27) * a, agarrando)
	if segurando > 0.0:
		_levar_mao(0, Vector3(-0.075, 0.12, -0.17) * a, segurando)
		_levar_mao(1, Vector3(0.075, 0.12, -0.17) * a, segurando)
	if apontando > 0.0:
		_levar_mao(0, Vector3(-0.05, 0.33, -0.33) * a, apontando)
	if maos_no_rosto > 0.0:
		var rosto := _quadril.global_transform.affine_inverse() * posicao_do_rosto()
		for lado in 2:
			_levar_mao(lado, rosto + Vector3(-0.026 if lado == 0 else 0.026, 0.0, -0.085) * a, maos_no_rosto)
		_quadril.rotation.x -= 0.4 * maos_no_rosto
		_cabeca.rotation.x = lerpf(_cabeca.rotation.x, -0.5, maos_no_rosto)
	if amarrado > 0.0:
		_levar_mao(0, Vector3(-0.04, -0.01, 0.15) * a, amarrado)
		_levar_mao(1, Vector3(0.04, -0.01, 0.15) * a, amarrado)
	if desfalecido > 0.0:
		_quadril.rotation.x -= 0.22 * desfalecido
		_cabeca.rotation.x = lerpf(_cabeca.rotation.x, -0.85, desfalecido)
		_cabeca.rotation.z = lerpf(_cabeca.rotation.z, 0.12, desfalecido)
	if carregando > 0.0:
		_levar_mao(1, Vector3(0.16, 0.4, -0.13) * a, carregando)
		_quadril.rotation.x -= 0.16 * carregando
		_cabeca.rotation.z = lerpf(_cabeca.rotation.z, 0.22, carregando)


func _posar_escudo() -> void:
	var a := altura
	var de_pe := 1.0 - maxf(no_chao, deitado)
	var ao_lado := Vector3(-0.215, 0.06, -0.03) * a
	var na_frente := Vector3(-0.05, 0.2, -0.25) * a
	var esticado := Vector3(-0.02, 0.23, -0.4) * a
	var frente := clampf(guarda, 0.0, 1.0)
	var onde := ao_lado.lerp(na_frente, frente).lerp(esticado, clampf(guarda - 1.0, 0.0, 1.0))
	_escudo.position = onde
	_escudo.rotation = Vector3(0, lerpf(PI / 2.0, 0.0, frente), 0)
	if de_pe < 1.0:
		_escudo.position = onde.lerp(Vector3(-0.32, 0.0, 0.02) * a, 1.0 - de_pe)
		if modelo != null:
			_pousar_escudo(1.0 - de_pe)
	if _escudo.visible:
		_levar_mao(0, _escudo.position + Vector3(0, 0, 0.03 * a), de_pe * maxf(frente, 0.35 * empunhando))


## Caído: sentado, o escudo fica apoiado no chão, ao lado; deitado, fica no chão com a frente para cima.
func _pousar_escudo(peso: float) -> void:
	var em_pe := Basis.from_euler(Vector3(-_quadril.rotation.x, 0, 0)) * Basis.from_euler(Vector3(0, PI / 2.0, 0)) * Basis.from_euler(Vector3(-0.3, 0, 0))
	var apoiado := _quadril.basis.inverse() * Vector3(-0.3 * altura, 0.5 * tamanho_escudo - _quadril.position.y, 0.02)
	var largado := Vector3(-0.42, -0.05, 0.045) * altura
	_escudo.position = _escudo.position.lerp(apoiado.lerp(largado, deitado), peso)
	_escudo.quaternion = _escudo.quaternion.slerp(em_pe.get_rotation_quaternion().slerp(Quaternion.IDENTITY, deitado), peso)


func _posar_arco() -> void:
	var a := altura
	_levar_mao(0, Vector3(-0.08, 0.3, -0.4) * a, maxf(puxando, 0.0))
	_levar_mao(1, Vector3(0.06, 0.32, lerpf(-0.3, -0.02, puxando)) * a, puxando)
	_arco.position = Vector3(-0.08, lerpf(0.05, 0.3, puxando), lerpf(-0.12, -0.42, puxando)) * a
	_flecha.visible = puxando > 0.05
	_flecha.position.z = lerpf(0.05, 0.22, puxando) * a
	if not _corda.is_empty():
		var meio := Vector3(0, 0, _flecha.position.z + 0.07 if _flecha.visible else 0.135)
		for lado in 2:
			var ponta := Vector3(0, -0.525 if lado == 0 else 0.525, 0.135)
			_corda[lado].position = (ponta + meio) / 2.0
			_corda[lado].basis = Basis(Quaternion(Vector3.UP, (ponta - meio).normalized())).scaled_local(Vector3(1, ponta.distance_to(meio), 1))


func _montar() -> void:
	super()
	if modelo != null:
		_material_arma = CorpoModelado.material("aco" if arma == Arma.ACO else "madeira").duplicate()
		_cor_da_arma = _material_arma.albedo_color
	var a := altura
	var pano := cor_roupa
	_cinto = _pivo(_quadril, Vector3.ZERO)
	if tunica:
		_caixa(_quadril, Vector3(0.23, 0.2, 0.16) * a, Vector3(0, -0.07 * a, 0), pano)
		_caixa(_cinto, Vector3(0.225, 0.03, 0.15) * a, Vector3(0, 0.03 * a, 0), COURO)
		# Fivela em anel, no meio do cinto.
		_caixa(_cinto, Vector3(0.036, 0.04, 0.012) * a, Vector3(0, 0.03 * a, -0.08 * a), BRONZE)
		_caixa(_cinto, Vector3(0.018, 0.022, 0.014) * a, Vector3(0, 0.03 * a, -0.0805 * a), COURO)
	if barba:
		_caixa(_cabeca, Vector3(0.104, 0.05, 0.075) * a, Vector3(0, 0.018 * a, -0.024 * a), cor_cabelo)
		_caixa(_cabeca, Vector3(0.05, 0.01, 0.008) * a, Vector3(0, 0.05 * a, -0.058 * a), cor_cabelo)
	for lado in 2:
		var canto := _pivo(_cabeca, Vector3((-0.016 if lado == 0 else 0.016) * a, 0.037 * a, -0.0575 * a))
		_caixa(canto, Vector3(0.012, 0.004, 0.002) * a, Vector3((-0.005 if lado == 0 else 0.005) * a, 0, 0), Color(0.35, 0.18, 0.16))
		_cantos.append(canto)
	if gorro:
		_caixa(_cabeca, Vector3(0.122, 0.055, 0.13) * a, Vector3(0, 0.165 * a, 0.004 * a), COURO)
	if elmo:
		var ferro := Color(0.56, 0.58, 0.62)
		_caixa(_cabeca, Vector3(0.126, 0.07, 0.136) * a, Vector3(0, 0.155 * a, 0.004 * a), ferro)
		_caixa(_cabeca, Vector3(0.126, 0.09, 0.03) * a, Vector3(0, 0.085 * a, 0.06 * a), ferro.darkened(0.1))
		_caixa(_cabeca, Vector3(0.016, 0.06, 0.014) * a, Vector3(0, 0.1 * a, -0.066 * a), ferro)
		_caixa(_quadril, Vector3(0.226, 0.25, 0.155) * a, Vector3(0, 0.2 * a, 0), ferro.darkened(0.15))
		for i in 4:
			_caixa(_quadril, Vector3(0.23, 0.012, 0.16) * a, Vector3(0, (0.11 + 0.055 * i) * a, 0), ferro.darkened(0.35))
	_manto = _pivo(_quadril, Vector3(0, 0.33 * a, 0.075 * a))
	_caixa(_manto, Vector3(0.29, 0.05, 0.2) * a, Vector3(0, -0.005 * a, -0.065 * a), cor_manto)
	_caixa(_manto, Vector3(0.29, 0.62, 0.035) * a, Vector3(0, -0.3 * a, 0.03 * a), cor_manto)
	_manto.visible = manto
	_pano_do_rosto = _pivo(_cabeca, Vector3.ZERO)
	_caixa(_pano_do_rosto, Vector3(0.13, 0.03, 0.135) * a, Vector3(0, 0.172 * a, 0.01 * a), cor_manto)
	_caixa(_pano_do_rosto, Vector3(0.13, 0.2, 0.03) * a, Vector3(0, 0.08 * a, 0.072 * a), cor_manto)
	for lado: float in [-1.0, 1.0]:
		_caixa(_pano_do_rosto, Vector3(0.016, 0.19, 0.11) * a, Vector3(0.062 * lado * a, 0.085 * a, 0.022 * a), cor_manto)
	_caixa(_pano_do_rosto, Vector3(0.126, 0.075, 0.05) * a, Vector3(0, 0.03 * a, -0.046 * a), cor_manto.darkened(0.12))
	_pano_do_rosto.visible = false
	_espada = _pivo(_cotovelos[1], Vector3(0, -0.17 * a, 0))
	_criar_espada(_espada)
	_espada.visible = arma != Arma.NENHUMA
	_escudo = _pivo(_quadril, Vector3.ZERO)
	_criar_escudo()
	_escudo.visible = escudo
	_arco = _pivo(_quadril, Vector3.ZERO)
	_arco.visible = arco
	_criar_arco()
	_nas_maos = _pivo(_quadril, Vector3(0, 0.13, -0.19) * a)
	_no_ombro = _pivo(_quadril, Vector3(0.12, 0.4, 0.02) * a)
	if bainha and modelo != null:
		var guardada := _pivo(_quadril, Vector3(-0.125, 0.02, 0.0) * a)
		guardada.rotation = Vector3(-0.95, 0.0, 0.0)
		_peca("bainha", guardada)
	elif bainha:
		var bainha_no := _pivo(_quadril, Vector3(-0.135, 0.03, 0.02) * a)
		bainha_no.rotation.x = -0.95
		_caixa(bainha_no, Vector3(0.016, 0.034, 0.4) * a, Vector3(0, 0, 0.13 * a), COURO)
		_caixa(bainha_no, Vector3(0.024, 0.055, 0.018) * a, Vector3(0, 0, -0.08 * a), BRONZE)
		_caixa(bainha_no, Vector3(0.022, 0.026, 0.07) * a, Vector3(0, 0, -0.12 * a), MADEIRA)


func _criar_espada(pai: Node3D) -> void:
	if arma == Arma.BASTAO and modelo != null:
		# O cajado do mercado, encurtado: a mão segura perto de uma das pontas.
		var bastao := Adereco.bastao()
		bastao.scale = Vector3(0.85, 0.64, 0.85)
		bastao.rotation.x = -PI / 2.0
		bastao.position.z = -0.42
		pai.add_child(bastao)
		return
	if arma == Arma.BASTAO:
		_caixa(pai, Vector3(0.05, 0.05, 1.05), Vector3(0, 0, -0.42), MADEIRA)
		return
	if modelo != null and arma != Arma.LANCA:
		_peca("espata" if arma == Arma.ACO else "espada_de_madeira", pai)
		return
	if modelo != null:
		# Mais curta do que a de guarda, que vai de pé: esta é de arremesso.
		var lanca := Adereco.lanca()
		lanca.scale = Vector3(1, 0.72, 1)
		lanca.rotation.x = -PI / 2.0
		pai.add_child(lanca)
		return
	if arma == Arma.LANCA:
		# Lança leve, de arremesso. A mão segura no meio.
		_caixa(pai, Vector3(0.028, 0.028, 1.5), Vector3(0, 0, -0.05), MADEIRA)
		_caixa_com(pai, Vector3(0.05, 0.02, 0.2), Vector3(0, 0, -0.88), _material_arma)
		return
	var tamanho := 0.78
	_caixa_com(pai, Vector3(0.045, 0.05, tamanho), Vector3(0, 0, -tamanho / 2.0 - 0.08), _material_arma)
	_caixa(pai, Vector3(0.13, 0.06, 0.05), Vector3(0, 0, -0.07), COURO)
	_caixa(pai, Vector3(0.05, 0.05, 0.08), Vector3(0, 0, 0.07), COURO)


## Escudo oval, com a peça redonda de metal no meio.
func _criar_escudo() -> void:
	var t := tamanho_escudo
	if modelo != null:
		var peca := _peca("escudo", _escudo)
		peca.scale = Vector3.ONE * t
		for no: MeshInstance3D in peca.find_children("*", "MeshInstance3D", true, false):
			no.set_instance_shader_parameter("cor_do_escudo", cor_escudo)
			no.set_instance_shader_parameter("gasto", escudo_gasto)
			no.set_instance_shader_parameter("semente", fposmod(altura * 37.0, 1.0))
		return
	_disco(_escudo, Vector3(0.36, 0.52, 0.02) * t, Vector3.ZERO, cor_escudo.darkened(0.45))
	_disco(_escudo, Vector3(0.33, 0.49, 0.025) * t, Vector3(0, 0, -0.006), cor_escudo)
	_disco(_escudo, Vector3(0.1, 0.1, 0.09) * t, Vector3(0, 0, -0.02), BRONZE)


func _criar_arco() -> void:
	if modelo != null:
		_peca("arco", _arco)
		for lado in 2:
			var metade := _pivo(_arco, Vector3.ZERO)
			var fio := MeshInstance3D.new()
			var malha := CylinderMesh.new()
			malha.top_radius = 0.0022
			malha.bottom_radius = 0.0022
			malha.height = 1.0
			malha.radial_segments = 6
			malha.rings = 1
			malha.material = CorpoModelado.material("corda")
			fio.mesh = malha
			metade.add_child(fio)
			_corda.append(metade)
		_flecha = _pivo(_arco, Vector3.ZERO)
		_peca("flecha", _flecha)
		return
	for lado: float in [-1.0, 1.0]:
		var haste := _pivo(_arco, Vector3(0, 0.27 * lado, 0.05))
		haste.rotation.x = 0.4 * lado
		_caixa(haste, Vector3(0.025, 0.56, 0.03), Vector3.ZERO, COURO)
	_flecha = _pivo(_arco, Vector3.ZERO)
	_caixa_com(_flecha, Vector3(0.02, 0.02, 0.75), Vector3(0, 0, -0.3), _material_arma)
	_caixa(_flecha, Vector3(0.09, 0.09, 0.1), Vector3(0, 0, -0.68), Color(0.88, 0.85, 0.78))


## Medidas: meia largura, meia altura e espessura.
func _disco(pai: Node3D, medidas: Vector3, posicao: Vector3, cor: Color) -> void:
	var malha := CylinderMesh.new()
	malha.top_radius = 1.0
	malha.bottom_radius = 1.0
	malha.height = 1.0
	malha.radial_segments = 20
	malha.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.basis = Basis(Vector3(medidas.x, 0, 0), Vector3(0, 0, -medidas.z), Vector3(0, medidas.y, 0))
	no.position = posicao
	pai.add_child(no)


func _caixa_com(pai: Node3D, tamanho: Vector3, posicao: Vector3, material: Material) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = posicao
	pai.add_child(no)
