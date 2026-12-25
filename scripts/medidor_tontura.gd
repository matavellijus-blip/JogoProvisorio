class_name MedidorTontura
extends Node3D
## Barras em cima da cabeça do inimigo: a vida e, embaixo, a tontura que enche.
## Cheia, ela pisca em branco azulado: é a hora do golpe de escudo.

const LARGURA := 0.95
const COR_VIDA := Color(0.7, 0.2, 0.18)
const COR_TONTURA := Color(0.95, 0.78, 0.3)

const BRONZE := Color(0.6, 0.46, 0.25)
const FUNDO := Color(0.06, 0.05, 0.05)
## O que ele acabou de perder, à vista por um instante.
const COR_PERDIDA := Color(0.95, 0.82, 0.6)

var _vida: MeshInstance3D
var _rastro: MeshInstance3D
var _perdida := 1.0
var _espera := 0.0
var _tontura: MeshInstance3D
var _tempo := 0.0

@onready var _dono: Inimigo = get_parent()


func _ready() -> void:
	_barra(0.041, 0.186, BRONZE, 0, 0.05)
	_barra(0.041, 0.164, FUNDO, 1, 0.028)
	_rastro = _barra(0.09, 0.045, COR_PERDIDA, 2)
	_vida = _barra(0.09, 0.045, COR_VIDA, 3)
	_tontura = _barra(0.0, 0.075, COR_TONTURA, 3)


func _process(delta: float) -> void:
	_tempo += delta
	var santo := get_tree().get_first_node_in_group("jogador") as Santo
	visible = santo != null and santo.estilo.golpe_escudo != null and _dono.em_combate() and _dono.is_physics_processing()
	if not visible:
		return
	var agora := float(_dono.vida) / _dono.estilo.vida
	if agora < _vida.scale.x - 0.002:
		_espera = 0.4
	_espera -= delta
	_perdida = maxf(agora, _perdida if _espera > 0.0 else move_toward(_perdida, agora, 0.9 * delta))
	_encher(_vida, agora)
	_encher(_rastro, _perdida)
	_encher(_tontura, 1.0 if _dono.tonto() else _dono.tontura(santo.estilo) / 100.0)
	var material := _tontura.material_override as StandardMaterial3D
	material.albedo_color = Inimigo.COR_ABERTO.lerp(Color.WHITE, 0.5 + 0.5 * sin(_tempo * 16.0)) if _dono.tonto() else COR_TONTURA


func _encher(barra: MeshInstance3D, parte: float) -> void:
	barra.scale.x = maxf(parte, 0.001)
	barra.position.x = -LARGURA / 2.0 * (1.0 - parte)


func _barra(altura: float, grossura: float, cor: Color, camada: int, sobra := 0.0) -> MeshInstance3D:
	var malha := QuadMesh.new()
	malha.size = Vector2(LARGURA + sobra, grossura)
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	material.render_priority = camada
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = material
	no.position = Vector3(0, altura, 0.002 * camada)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no
