class_name Lampada
extends Node3D
## Lâmpada pequena de barro, com a chama no bico. Pode ser acesa e apagada, e treme quando alguém respira perto.

const BARRO := Color(0.62, 0.36, 0.24)
const COR := Color(1.0, 0.7, 0.38)

@export var acesa := false
@export var forca := 1.3
@export var alcance := 4.2

## 0 = chama reta; positivo e negativo a inclinam para os lados, com o sopro.
var sopro := 0.0

var _chama: MeshInstance3D
var _luz: OmniLight3D
var _brilho := 0.0
var _tempo := randf() * 9.0


func _ready() -> void:
	var corpo := CylinderMesh.new()
	corpo.bottom_radius = 0.045
	corpo.top_radius = 0.065
	corpo.height = 0.045
	corpo.radial_segments = 12
	_peca(corpo, Vector3(0, 0.022, 0), BARRO)
	var bico := BoxMesh.new()
	bico.size = Vector3(0.05, 0.03, 0.035)
	_peca(bico, Vector3(0.075, 0.03, 0), BARRO.darkened(0.15))
	var fogo := CylinderMesh.new()
	fogo.bottom_radius = 0.017
	fogo.top_radius = 0.0
	fogo.height = 0.075
	fogo.radial_segments = 7
	_chama = _peca(fogo, Vector3(0.09, 0.085, 0), Color(1, 0.8, 0.42))
	(fogo.material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz = OmniLight3D.new()
	_luz.light_color = COR
	_luz.omni_range = alcance
	_luz.position = Vector3(0.09, 0.2, 0.06)
	add_child(_luz)
	_brilho = 1.0 if acesa else 0.0
	_process(0.0)


func acender(duracao := 0.5) -> void:
	acesa = true
	await _mudar(1.0, duracao)


func apagar(duracao := 0.25) -> void:
	acesa = false
	await _mudar(0.0, duracao)


func _mudar(valor: float, duracao: float) -> void:
	var mudar := create_tween()
	mudar.tween_property(self, "_brilho", valor, duracao)
	await mudar.finished


func _process(delta: float) -> void:
	_tempo += delta
	var tremor := 0.93 + 0.05 * sin(_tempo * 9.0) + 0.04 * sin(_tempo * 23.0 + 1.0)
	_chama.visible = _brilho > 0.02
	_chama.scale = Vector3.ONE * maxf(_brilho * tremor, 0.01)
	_chama.rotation.z = -sopro * 0.9 + 0.05 * sin(_tempo * 5.0)
	_luz.visible = _brilho > 0.02
	_luz.light_energy = forca * _brilho * tremor


func _peca(malha: PrimitiveMesh, onde: Vector3, cor: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	add_child(no)
	return no
