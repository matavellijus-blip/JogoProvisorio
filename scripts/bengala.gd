class_name Bengala
extends Node3D
## A bengala de Cromácio. A ponta fica parada no chão enquanto ele passa por ela, e só então vai para a frente,
## com uma batida no mármore. O zero do nó é a ponta, e a mão segura em cima.

signal bateu

const COMPRIDA := 0.86
const MADEIRA := Color(0.36, 0.25, 0.16)

var dono: Combatente
## Na mão dele. Falso: caída ou com outra pessoa, e então ela não se mexe sozinha.
var na_mao := true
## 0 = apoiada, 1 = erguida para bater.
var erguida := 0.0
## Maior que 0: a rasteira. A ponta corre rente ao chão, de um lado ao outro, até 1.
var varrida := 0.0
## Quem a leva pelo meio, sem se apoiar nela.
var carregada_por: Combatente

var _ponta := Vector3.INF
var _de := Vector3.ZERO
var _avanco := 1.0


func _ready() -> void:
	top_level = true
	var haste := BoxMesh.new()
	haste.size = Vector3(0.032, COMPRIDA, 0.032)
	_peca(haste, Vector3(0, COMPRIDA / 2.0, 0), MADEIRA)
	var punho := BoxMesh.new()
	punho.size = Vector3(0.045, 0.045, 0.15)
	_peca(punho, Vector3(0, COMPRIDA, 0), Color(0.86, 0.82, 0.72))


## Onde a mão dele tem de estar.
func punho() -> Vector3:
	return global_transform * Vector3(0, COMPRIDA, 0)


func segurar(duracao := 0.4) -> void:
	na_mao = true
	_ponta = Vector3.INF
	_acompanhar(0.0)
	dono.tocar(punho, duracao)


func _process(delta: float) -> void:
	if na_mao:
		_acompanhar(delta)
	elif carregada_por != null:
		var mao := carregada_por.posicao_da_mao()
		var cima := (Vector3.UP + carregada_por.global_basis * Vector3(0, 0, -0.5)).normalized()
		var lado := cima.cross(carregada_por.global_basis.z).normalized()
		global_transform = Transform3D(Basis(lado, cima, lado.cross(cima)), mao - cima * COMPRIDA * 0.55)


## Fica no chão, onde cair.
func largar(onde: Vector3) -> void:
	na_mao = false
	carregada_por = null
	global_transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0).rotated(Vector3.UP, 0.7), onde + Vector3(0, 0.02, 0))


## De pé, encostada em alguma coisa que está atrás dela (em -Z), enquanto ele usa a mão.
func encostar(onde: Vector3) -> void:
	na_mao = false
	carregada_por = null
	global_transform = Transform3D(Basis(Vector3.RIGHT, -0.32), onde)


func entregar(quem: Combatente) -> void:
	na_mao = false
	carregada_por = quem


func _acompanhar(delta: float) -> void:
	var alvo := dono.global_transform * Vector3(0.24, 0, -0.3)
	if _ponta == Vector3.INF:
		_ponta = alvo
	if _avanco < 1.0:
		_avanco = minf(_avanco + delta / 0.32, 1.0)
		if _avanco == 1.0:
			bateu.emit()
	elif _ponta.distance_to(alvo) > (0.34 if _dono_anda() else 0.12):
		_de = _ponta
		_ponta = dono.global_transform * Vector3(0.24, 0, -0.52 if _dono_anda() else -0.3)
		_avanco = 0.0
	var onde := _de.lerp(_ponta, _avanco) if _avanco < 1.0 else _ponta
	onde.y = dono.global_position.y + 0.1 * sin(PI * _avanco)
	var mao := (alvo + Vector3(0, COMPRIDA, 0)).lerp(onde + Vector3(0, COMPRIDA, 0), 0.5)
	# Erguida, ela sai do chão e aponta para cima e para trás.
	var no_alto := dono.global_transform * Vector3(0.28, 1.78, -0.12)
	var cima := (mao - onde).normalized().slerp((dono.global_transform.basis * Vector3(0, -0.55, -0.6)).normalized(), erguida * 0.999)
	mao = mao.lerp(no_alto, erguida)
	if varrida > 0.0:
		# A mão desce, e a ponta gira em volta dela, da direita para a esquerda de quem varre.
		var volta := lerpf(-1.3, 1.1, varrida)
		mao = dono.global_transform * Vector3(0.12, 0.62, -0.4)
		cima = -(dono.global_basis.orthonormalized() * Vector3(-sin(volta) * 0.75, -0.62, -cos(volta) * 0.75)).normalized()
	var lado := cima.cross(dono.global_basis.z).normalized()
	global_transform = Transform3D(Basis(lado, cima, lado.cross(cima)), mao - cima * COMPRIDA)


## Um Cidadao sabe se está andando; no santo, é o corpo dele que conta.
func _dono_anda() -> bool:
	if dono is Cidadao:
		return (dono as Cidadao).andando()
	var corpo := dono.owner as Santo
	return corpo != null and absf(corpo.velocity.x) > 0.1


func _peca(malha: BoxMesh, onde: Vector3, cor: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	add_child(no)
