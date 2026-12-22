class_name MedidorTontura
extends Node3D
## Barras em cima da cabeça do inimigo: a vida e, embaixo, a tontura que enche.
## Cheia, ela pisca em branco azulado: é a hora do golpe de escudo.

const LARGURA := 0.95
const COR_VIDA := Color(0.7, 0.2, 0.18)
const COR_TONTURA := Color(0.95, 0.78, 0.3)

var _vida: MeshInstance3D
var _tontura: MeshInstance3D
var _tempo := 0.0

@onready var _dono: Inimigo = get_parent()


func _ready() -> void:
	_barra(0.09, 0.07, Color(0.08, 0.07, 0.07), -0.01)
	_barra(0.0, 0.1, Color(0.08, 0.07, 0.07), -0.01)
	_vida = _barra(0.09, 0.045, COR_VIDA, 0.0)
	_tontura = _barra(0.0, 0.075, COR_TONTURA, 0.0)


func _process(delta: float) -> void:
	_tempo += delta
	var santo := get_tree().get_first_node_in_group("jogador") as Santo
	visible = santo != null and santo.estilo.golpe_escudo != null and _dono.em_combate() and _dono.is_physics_processing()
	if not visible:
		return
	_encher(_vida, float(_dono.vida) / _dono.estilo.vida)
	_encher(_tontura, 1.0 if _dono.tonto() else _dono.tontura(santo.estilo) / 100.0)
	var material := _tontura.material_override as StandardMaterial3D
	material.albedo_color = Inimigo.COR_ABERTO.lerp(Color.WHITE, 0.5 + 0.5 * sin(_tempo * 16.0)) if _dono.tonto() else COR_TONTURA


func _encher(barra: MeshInstance3D, parte: float) -> void:
	barra.scale.x = maxf(parte, 0.001)
	barra.position.x = -LARGURA / 2.0 * (1.0 - parte)


func _barra(altura: float, grossura: float, cor: Color, z: float) -> MeshInstance3D:
	var malha := QuadMesh.new()
	malha.size = Vector2(LARGURA + (0.04 if z < 0.0 else 0.0), grossura)
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	material.render_priority = 0 if z < 0.0 else 1
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.material_override = material
	no.position = Vector3(0, altura, z)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	return no
