class_name Claridade
extends Node3D
## A claridade em volta de Sebastião, que não vem do sol. Só o jogador e Raphael a veem: ela ilumina o santo e o chão,
## mas ninguém na cena olha para ela.

const COR := Color(1.0, 0.95, 0.82)

## De perto, uma luz mansa do lado da câmera, para o rosto não escurecer contra o clarão ou o céu.
const DE_PERTO := 7.0
const ALTURA_DO_ROSTO := 1.62

@export var forca := 0.25
@export var no_rosto := true

var _luz := OmniLight3D.new()
var _rosto := OmniLight3D.new()
var _halo := MeshInstance3D.new()
var _tinta := StandardMaterial3D.new()
var _pulso := 0.0
var _tempo := 0.0


func _ready() -> void:
	_luz.light_color = COR
	_luz.omni_range = 5.0
	# Acima da cabeça: de dentro do corpo, ela acenderia só o queixo.
	_luz.position.y = 2.35
	add_child(_luz)
	_rosto.light_color = COR
	_rosto.omni_range = 2.6
	_rosto.light_specular = 0.2
	_rosto.visible = false
	add_child(_rosto)
	var degrade := Gradient.new()
	degrade.colors = PackedColorArray([Color(COR, 1.0), Color(COR, 0.42), Color(COR, 0.0)])
	degrade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var redondo := GradientTexture2D.new()
	redondo.gradient = degrade
	redondo.fill = GradientTexture2D.FILL_RADIAL
	redondo.fill_from = Vector2(0.5, 0.5)
	redondo.fill_to = Vector2(0.5, 0.0)
	_tinta.albedo_texture = redondo
	_tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tinta.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_tinta.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_tinta.billboard_keep_scale = true
	# Sem isto, o clarão corta o chão numa linha reta.
	_tinta.proximity_fade_enabled = true
	_tinta.proximity_fade_distance = 1.2
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE * 3.4
	quadro.material = _tinta
	_halo.mesh = quadro
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position.y = 1.0
	add_child(_halo)
	_process(0.0)


## Um clarão curto, que se apaga sozinho.
func pulsar(quanto := 1.0, duracao := 0.9) -> void:
	_pulso = quanto
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(self, "_pulso", 0.0, duracao)


func crescer(ate: float, duracao: float) -> void:
	var animacao := create_tween().set_trans(Tween.TRANS_SINE)
	animacao.tween_property(self, "forca", ate, duracao)
	await animacao.finished


func _process(delta: float) -> void:
	_tempo += delta
	var agora := forca * (1.0 + 0.06 * sin(_tempo * 1.7)) + _pulso
	# A luz tem teto e o clarão não: quem está na frente dele vira sombra, em vez de ficar branco.
	_luz.light_energy = minf(agora * 2.6, 1.8)
	_luz.omni_range = 4.0 + 2.5 * agora
	_iluminar_o_rosto(agora)
	_tinta.albedo_color = Color(COR, clampf(agora * 0.55, 0.0, 1.0))
	_halo.scale = Vector3.ONE * (0.9 + 0.5 * agora)


func _iluminar_o_rosto(agora: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not no_rosto or camera == null:
		return
	var rosto := global_position + Vector3(0, ALTURA_DO_ROSTO, 0)
	var ate_ela := camera.global_position - rosto
	_rosto.visible = ate_ela.length() < DE_PERTO
	_rosto.light_energy = 1.0 * smoothstep(DE_PERTO, DE_PERTO * 0.6, ate_ela.length()) * smoothstep(0.0, 0.4, agora)
	_rosto.global_position = rosto + Vector3(ate_ela.x, 0, ate_ela.z).normalized() * 1.4 + Vector3(0, 0.35, 0)
