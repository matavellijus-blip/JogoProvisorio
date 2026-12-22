@tool
class_name Estatua
extends Node3D
## Estátua de um deus, em blocos, sobre um pedestal. Balança como um peso de verdade: empurrada no ritmo,
## passa do ponto e cai para o lado em que estava. No chão, quebra nos próprios blocos, e fica o pedestal.
## O zero é o chão embaixo do pedestal, e a frente dela é +Z. "lado" é sempre -1 (esquerda) ou 1 (direita).

## Passou do ponto: agora cai sozinha.
signal tombou(lado: int)
signal quebrou(lado: int)

enum Deus { JUPITER, MARTE, APOLO, MERCURIO, BACO, CERES, HERCULES }
enum Estado { PARADA, SOLTA, CAINDO, QUEBRADA }

const MARMORE := Color(0.86, 0.84, 0.79)
const PEDRA := Color(0.62, 0.59, 0.54)
const BRONZE := Color(0.62, 0.46, 0.22)
const ALTURA_DO_PEDESTAL := 0.95
const ALTURA := 1.95
## Metade da base. É a quina em que ela se apoia ao balançar.
const QUINA := 0.27
## Inclinação, em radianos, em que o peso passa da quina.
const LIMITE := 0.26
const RITMO := 2.4
const ATRITO := 0.25
const EMPURRAO_LEVE := 1.95
const EMPURRAO_PESADO := 0.7
const COR_LIVRE := Color(1.0, 0.82, 0.4)
const COR_PASSAGEM := Color(1.0, 0.16, 0.1)
## Onde os pedaços param, a contar do centro.
const QUEDA_DE := 0.45
const QUEDA_ATE := 2.3

@export var deus := Deus.JUPITER
## A pesada não cai com um empurrão só: é preciso balançar.
@export var pesada := false
## Lado em que os pedaços fechariam uma passagem: -1, 1 ou 0 para nenhum.
@export var passagem := 0

var estado := Estado.PARADA
## Inclinação atual, em radianos. Positiva para a direita.
var inclinada := 0.0
## De -1 a 1: para onde estão empurrando agora.
var empurrao := 0.0
var lado_da_queda := 0
## Os pedaços caíram na passagem, e alguém precisa tirá-los.
var entulho: StaticBody3D
## Só Marte tem: é de bronze de verdade e não quebra.
var escudo: Node3D

var _giro := 0.0
var _corpo: Node3D
var _pedacos: Array[Node3D] = []
var _no_caminho: Array[Node3D] = []
var _avisos: Array[MeshInstance3D] = []
var _mostrando := false


func _ready() -> void:
	for filho in get_children():
		filho.queue_free()
	_montar_pedestal()
	_corpo = Node3D.new()
	_corpo.position.y = ALTURA_DO_PEDESTAL
	add_child(_corpo)
	_montar_deus()
	for lado: int in [-1, 1]:
		_avisos.append(_criar_aviso(lado))


## Pé de mármore que passa da beira do pedestal, à altura da mão.
func ponto_do_pe() -> Vector3:
	return _corpo.global_transform * Vector3(0.09, 0.07, 0.26)


## Onde a mão empurra, do lado de cá (perto da câmera) ou do lado da parede.
func ponto_da_mao(de_frente: bool) -> Vector3:
	return _corpo.global_transform * Vector3(0, 0.42, 0.17 if de_frente else -0.17)


func de_pe() -> bool:
	return estado in [Estado.PARADA, Estado.SOLTA]


## Mostra no chão os dois lugares em que ela pode cair. Vermelho: fecharia a passagem.
func mostrar_queda(sim: bool) -> void:
	_mostrando = sim
	for aviso in _avisos:
		aviso.visible = sim


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	match estado:
		Estado.PARADA:
			if empurrao != 0.0:
				estado = Estado.SOLTA
		Estado.SOLTA:
			_balancar(delta)
		Estado.CAINDO:
			_cair(delta)
	if _mostrando:
		for i in 2:
			var perto := clampf(inclinada / LIMITE * (-1.0 if i == 0 else 1.0), 0.0, 1.0)
			(_avisos[i].material_override as StandardMaterial3D).albedo_color.a = lerpf(0.13, 0.5, perto)


func _balancar(delta: float) -> void:
	var forca := EMPURRAO_PESADO if pesada else EMPURRAO_LEVE
	_giro += (-RITMO * RITMO * inclinada - ATRITO * _giro + forca * empurrao) * delta
	inclinada += _giro * delta
	if absf(inclinada) > LIMITE:
		lado_da_queda = 1 if inclinada > 0.0 else -1
		estado = Estado.CAINDO
		tombou.emit(lado_da_queda)
	elif empurrao == 0.0 and absf(inclinada) < 0.004 and absf(_giro) < 0.02:
		inclinada = 0.0
		_giro = 0.0
		estado = Estado.PARADA
	_apoiar()


func _cair(delta: float) -> void:
	_giro += 4.6 * sin(inclinada) * delta
	inclinada += _giro * delta
	_apoiar()
	if absf(inclinada) > 1.95:
		_quebrar()


## Gira em volta da quina do lado para onde ela pende.
func _apoiar() -> void:
	var quina := Vector3(QUINA * signf(inclinada), 0, 0)
	var giro := Basis(Vector3.BACK, -inclinada)
	_corpo.transform = Transform3D(giro, Vector3(0, ALTURA_DO_PEDESTAL, 0) + quina - giro * quina)


## Empurra para lá de uma vez, sem esperar pelo ritmo. É assim que Cromácio derruba a do pai.
func derrubar(lado: int) -> void:
	estado = Estado.CAINDO
	lado_da_queda = lado
	inclinada = 0.03 * lado
	_giro = 0.12 * lado
	tombou.emit(lado)


## Põe tudo no lugar final, sem animação, para começar a cena mais adiante.
func ja_quebrada(lado := 1) -> void:
	inclinada = 1.95 * lado
	lado_da_queda = lado
	_apoiar()
	_quebrar(true)


func _quebrar(pronta := false) -> void:
	estado = Estado.QUEBRADA
	mostrar_queda(false)
	var fecha := passagem != 0 and passagem == lado_da_queda and not pronta
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 31 + deus
	var mexer: Tween = null
	if not pronta:
		mexer = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in _pedacos.size():
		var pedaco := _pedacos[i]
		var onde := pedaco.global_transform
		pedaco.reparent(self)
		pedaco.global_transform = onde
		var medida := (pedaco as MeshInstance3D).mesh.get_aabb().size
		var x := clampf(pedaco.position.x * sorte.randf_range(0.8, 1.12), -QUEDA_ATE, QUEDA_ATE)
		if absf(x) < QUEDA_DE + 0.12:
			x = (QUEDA_DE + sorte.randf_range(0.12, 0.5)) * lado_da_queda
		var z := sorte.randf_range(-0.55, 0.45)
		if fecha and i % 2 == 0:
			z = sorte.randf_range(1.2, 1.85)
			_no_caminho.append(pedaco)
		var fim := Vector3(x, minf(medida.y, minf(medida.x, medida.z)) * 0.5 + 0.005, z)
		var giro := Vector3(0, sorte.randf_range(-PI, PI), sorte.randf_range(-0.12, 0.12))
		if medida.y > maxf(medida.x, medida.z):
			giro.x = PI / 2.0
			fim.y = medida.z / 2.0 + 0.005
		if pronta:
			pedaco.position = fim
			pedaco.rotation = giro
		else:
			var tempo := sorte.randf_range(0.28, 0.6)
			mexer.tween_property(pedaco, "position", fim, tempo)
			mexer.tween_property(pedaco, "rotation", giro, tempo)
	if escudo != null:
		_soltar_escudo(mexer)
	if fecha:
		_fechar_a_passagem()
	if not pronta:
		quebrou.emit(lado_da_queda)


## O escudo rola e para encostado no pedestal, do lado de cá.
func _soltar_escudo(mexer: Tween) -> void:
	var onde := escudo.global_transform
	escudo.reparent(self)
	escudo.global_transform = onde
	var fim := Vector3(0.1, 0.44, 0.56)
	var giro := Vector3(-0.3, 0, 0)
	if mexer == null:
		escudo.position = fim
		escudo.rotation = giro
		return
	mexer.tween_property(escudo, "position", fim, 0.8)
	mexer.tween_property(escudo, "rotation", giro, 0.8)


func _fechar_a_passagem() -> void:
	entulho = StaticBody3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.5, 6.0, 2.0)
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	entulho.add_child(colisor)
	entulho.position = Vector3(1.45 * lado_da_queda, 3.0, 1.5)
	add_child(entulho)


## Arrasta os pedaços para junto da parede e abre a passagem.
func tirar_entulho(duracao := 0.9) -> void:
	if entulho == null:
		return
	entulho.queue_free()
	entulho = null
	var arrastar := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i in _no_caminho.size():
		var fim := _no_caminho[i].position
		fim.z = -0.6 + 0.13 * (i % 7)
		arrastar.tween_property(_no_caminho[i], "position", fim, duracao)
	_no_caminho.clear()
	await arrastar.finished


# As formas


func _montar_pedestal() -> void:
	_bloco(self, Vector3(0.86, 0.14, 0.78), Vector3(0, 0.07, 0), PEDRA)
	_bloco(self, Vector3(0.7, 0.67, 0.62), Vector3(0, 0.475, 0), PEDRA.lightened(0.08))
	_bloco(self, Vector3(0.5, 0.3, 0.02), Vector3(0, 0.48, 0.315), PEDRA.darkened(0.12))
	_bloco(self, Vector3(0.84, 0.14, 0.76), Vector3(0, 0.88, 0), PEDRA.lightened(0.02))


## Corpo comum a todos, já em pedaços do tamanho em que se partem, e o sinal de cada deus.
func _montar_deus() -> void:
	_pedaco(Vector3(0.54, 0.09, 0.42), Vector3(0, 0.045, 0))
	var comprida := deus in [Deus.CERES, Deus.JUPITER]
	if comprida:
		_pedaco(Vector3(0.4, 0.4, 0.28), Vector3(0, 0.28, 0))
		_pedaco(Vector3(0.38, 0.4, 0.27), Vector3(0, 0.66, 0))
	else:
		for lado: float in [-1.0, 1.0]:
			_pedaco(Vector3(0.14, 0.38, 0.16), Vector3(0.1 * lado, 0.27, 0.02 * lado))
			_pedaco(Vector3(0.16, 0.38, 0.18), Vector3(0.1 * lado, 0.64, 0.01 * lado))
		# Tronco de árvore atrás da perna, que nas cópias de mármore segura o peso.
		_pedaco(Vector3(0.13, 0.6, 0.12), Vector3(-0.2, 0.38, -0.08), MARMORE.darkened(0.16))
	for lado: float in [-1.0, 1.0]:
		_pedaco(Vector3(0.1, 0.07, 0.2), Vector3(0.09 * lado, 0.12, 0.16))
	_pedaco(Vector3(0.38, 0.28, 0.25), Vector3(0, 0.98, 0))
	_pedaco(Vector3(0.44, 0.34, 0.27), Vector3(0, 1.28, 0))
	_pedaco(Vector3(0.12, 0.1, 0.12), Vector3(0, 1.49, 0))
	_pedaco(Vector3(0.2, 0.26, 0.22), Vector3(0, 1.65, 0.01))
	match deus:
		Deus.JUPITER:
			_barba_e_cabelo()
			_pedaco(Vector3(0.16, 0.8, 0.31), Vector3(-0.18, 1.02, 0), MARMORE.darkened(0.08))
			_braco(Vector3(-0.4, 1.35, 0.06), Vector3(0.36, 0.11, 0.12))
			_pedaco(Vector3(0.035, 1.75, 0.035), Vector3(-0.56, 0.95, 0.08), BRONZE)
			_braco(Vector3(0.29, 1.16, 0.03), Vector3(0.12, 0.52, 0.13))
			_pedaco(Vector3(0.09, 0.09, 0.24), Vector3(0.29, 0.86, 0.12), BRONZE)
		Deus.MARTE:
			_pedaco(Vector3(0.24, 0.13, 0.27), Vector3(0, 1.79, 0), BRONZE)
			_pedaco(Vector3(0.04, 0.15, 0.34), Vector3(0, 1.91, -0.02), BRONZE.darkened(0.25))
			_pedaco(Vector3(0.46, 0.18, 0.29), Vector3(0, 0.84, 0), BRONZE.darkened(0.15))
			_braco(Vector3(-0.32, 1.3, 0.06), Vector3(0.2, 0.12, 0.14))
			_pedaco(Vector3(0.035, 1.95, 0.035), Vector3(-0.43, 1.0, 0.08), BRONZE)
			_braco(Vector3(0.29, 1.14, 0.03), Vector3(0.12, 0.5, 0.13))
			escudo = _criar_escudo()
		Deus.APOLO:
			_cachos()
			_braco(Vector3(-0.28, 1.16, 0.05), Vector3(0.11, 0.52, 0.12))
			_braco(Vector3(0.3, 1.24, 0.1), Vector3(0.12, 0.12, 0.34))
			for lado: float in [-0.1, 0.1]:
				_pedaco(Vector3(0.035, 0.4, 0.04), Vector3(0.32 + lado, 1.32, 0.26), BRONZE)
			_pedaco(Vector3(0.25, 0.04, 0.05), Vector3(0.32, 1.53, 0.26), BRONZE)
			_pedaco(Vector3(0.22, 0.13, 0.08), Vector3(0.32, 1.1, 0.26), BRONZE)
		Deus.MERCURIO:
			_pedaco(Vector3(0.3, 0.04, 0.32), Vector3(0, 1.79, 0), BRONZE)
			_pedaco(Vector3(0.19, 0.08, 0.2), Vector3(0, 1.84, 0), BRONZE)
			for lado: float in [-1.0, 1.0]:
				_pedaco(Vector3(0.14, 0.09, 0.03), Vector3(0.2 * lado, 1.88, 0), BRONZE.lightened(0.15))
			_braco(Vector3(-0.28, 1.14, 0.03), Vector3(0.11, 0.5, 0.12))
			_pedaco(Vector3(0.14, 0.16, 0.1), Vector3(-0.29, 0.82, 0.08), BRONZE.darkened(0.2))
			_braco(Vector3(0.29, 1.2, 0.12), Vector3(0.11, 0.12, 0.36))
			_pedaco(Vector3(0.03, 0.66, 0.03), Vector3(0.29, 1.36, 0.3), BRONZE)
		Deus.BACO:
			_cachos()
			for i in 5:
				_pedaco(Vector3(0.07, 0.07, 0.07), Vector3(-0.12 + 0.06 * i, 1.79 + 0.02 * (i % 2), 0.09), Color(0.36, 0.26, 0.42))
			_braco(Vector3(0.33, 1.42, 0.05), Vector3(0.24, 0.12, 0.13))
			_pedaco(Vector3(0.13, 0.17, 0.13), Vector3(0.45, 1.56, 0.07), BRONZE)
			_braco(Vector3(-0.29, 1.16, 0.04), Vector3(0.12, 0.5, 0.13))
			_pedaco(Vector3(0.2, 0.6, 0.18), Vector3(-0.3, 0.5, -0.02), MARMORE.darkened(0.12))
		Deus.CERES:
			_pedaco(Vector3(0.25, 0.1, 0.27), Vector3(0, 1.8, -0.02), MARMORE.darkened(0.1))
			_pedaco(Vector3(0.27, 0.4, 0.08), Vector3(0, 1.6, -0.13), MARMORE.darkened(0.1))
			_braco(Vector3(-0.3, 1.34, 0.08), Vector3(0.18, 0.12, 0.15))
			_pedaco(Vector3(0.05, 1.3, 0.05), Vector3(-0.42, 1.12, 0.1), BRONZE)
			_braco(Vector3(0.26, 1.14, 0.1), Vector3(0.12, 0.4, 0.14))
			for i in 3:
				_pedaco(Vector3(0.03, 0.34, 0.03), Vector3(0.21 + 0.05 * i, 1.06, 0.2), Color(0.76, 0.6, 0.26))
		Deus.HERCULES:
			_barba_e_cabelo()
			_pedaco(Vector3(0.52, 0.2, 0.3), Vector3(0, 1.39, 0))
			_pedaco(Vector3(0.24, 0.12, 0.26), Vector3(0, 1.81, 0), Color(0.6, 0.5, 0.34))
			_braco(Vector3(-0.33, 1.14, 0.04), Vector3(0.15, 0.54, 0.16))
			_pedaco(Vector3(0.15, 0.75, 0.15), Vector3(-0.34, 0.52, 0.06), MARMORE.darkened(0.25))
			_braco(Vector3(0.33, 1.14, 0.04), Vector3(0.15, 0.54, 0.16))
			_pedaco(Vector3(0.12, 0.5, 0.26), Vector3(0.37, 0.72, 0), Color(0.6, 0.5, 0.34))


## Oval, do tamanho do escudo dos soldados, com a peça redonda no meio.
func _criar_escudo() -> Node3D:
	var no := Node3D.new()
	no.position = Vector3(0.42, 0.52, 0.1)
	no.rotation.y = 0.5
	_corpo.add_child(no)
	for medidas: Vector3 in [Vector3(0.36, 0.52, 0.02), Vector3(0.32, 0.48, 0.035), Vector3(0.1, 0.1, 0.1)]:
		var disco := CylinderMesh.new()
		disco.top_radius = 1.0
		disco.bottom_radius = 1.0
		disco.height = 1.0
		disco.radial_segments = 20
		disco.rings = 1
		var material := StandardMaterial3D.new()
		material.albedo_color = BRONZE.darkened(0.35) if medidas.x > 0.35 else BRONZE.lightened(0.12 if medidas.x < 0.2 else 0.0)
		material.roughness = 0.4
		disco.material = material
		var peca := MeshInstance3D.new()
		peca.mesh = disco
		peca.basis = Basis(Vector3(medidas.x, 0, 0), Vector3(0, 0, medidas.z), Vector3(0, -medidas.y, 0))
		no.add_child(peca)
	return no


func _barba_e_cabelo() -> void:
	_pedaco(Vector3(0.17, 0.12, 0.08), Vector3(0, 1.55, 0.11), MARMORE.darkened(0.12))
	_pedaco(Vector3(0.25, 0.1, 0.27), Vector3(0, 1.79, 0), MARMORE.darkened(0.12))


func _cachos() -> void:
	_pedaco(Vector3(0.25, 0.1, 0.27), Vector3(0, 1.78, 0), MARMORE.darkened(0.12))
	_pedaco(Vector3(0.24, 0.24, 0.07), Vector3(0, 1.62, -0.11), MARMORE.darkened(0.12))


func _braco(onde: Vector3, tamanho: Vector3) -> void:
	_pedaco(tamanho, onde)


func _pedaco(tamanho: Vector3, onde: Vector3, cor := MARMORE) -> void:
	_pedacos.append(_bloco(_corpo, tamanho, onde, cor))


func _bloco(pai: Node3D, tamanho: Vector3, onde: Vector3, cor: Color) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.6
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	pai.add_child(no)
	return no


func _criar_aviso(lado: int) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = Vector3(QUEDA_ATE - QUEDA_DE, 0.5, 0.9)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(COR_PASSAGEM if lado == passagem else COR_LIVRE, 0.13)
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.position = Vector3((QUEDA_DE + QUEDA_ATE) / 2.0 * lado, 0.27, 0)
	no.visible = false
	add_child(no)
	return no
