class_name AltarDeRua
extends Node3D
## Altar pequeno, com a imagem de um deus e um braseiro. Pela regra, quem quer comprar ou tirar água
## deixa cair um grão de incenso no fogo. (Paixão de São Sebastião, 65: estatuetas postas nos lugares de compra.)

const PEDRA := Color(0.72, 0.7, 0.65)
const BRONZE := Color(0.5, 0.4, 0.24)

var queimados := 0

var _fogo: OmniLight3D
var _chama: MeshInstance3D
var _fumaca: CPUParticles3D
var _som: AudioStreamPlayer3D
var _forca := 1.0
var _tempo := randf() * 9.0


func _ready() -> void:
	_peca(Vector3(0.52, 0.14, 0.42), Vector3(0, 0.07, 0), PEDRA)
	_peca(Vector3(0.38, 0.66, 0.3), Vector3(0, 0.47, 0), PEDRA)
	_peca(Vector3(0.5, 0.1, 0.4), Vector3(0, 0.85, 0), PEDRA.lightened(0.12))
	_peca(Vector3(0.2, 0.07, 0.2), Vector3(0.06, 0.935, 0.02), BRONZE)
	# O deus: pés, corpo, cabeça e um braço erguido.
	var imagem := Vector3(-0.15, 0.9, -0.05)
	_peca(Vector3(0.1, 0.04, 0.1), imagem + Vector3(0, 0.02, 0), BRONZE.darkened(0.2))
	_peca(Vector3(0.07, 0.2, 0.05), imagem + Vector3(0, 0.14, 0), BRONZE.lightened(0.1))
	_peca(Vector3(0.05, 0.06, 0.05), imagem + Vector3(0, 0.275, 0), BRONZE.lightened(0.1))
	_peca(Vector3(0.02, 0.12, 0.02), imagem + Vector3(0.05, 0.27, 0), BRONZE.lightened(0.1))
	_chama = MeshInstance3D.new()
	var malha := CylinderMesh.new()
	malha.top_radius = 0.0
	malha.bottom_radius = 0.055
	malha.height = 0.16
	malha.radial_segments = 6
	malha.rings = 1
	var brasa := StandardMaterial3D.new()
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brasa.albedo_color = Color(1, 0.62, 0.2)
	malha.material = brasa
	_chama.mesh = malha
	_chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chama.position = Vector3(0.06, 1.04, 0.02)
	add_child(_chama)
	_fogo = OmniLight3D.new()
	_fogo.light_color = Color(1, 0.6, 0.25)
	_fogo.omni_range = 2.2
	_fogo.position = Vector3(0.06, 1.2, 0.1)
	add_child(_fogo)
	_criar_fumaca()
	_som = AudioStreamPlayer3D.new()
	_som.stream = load("res://audio/provisorio/quartel_incenso.wav")
	_som.volume_db = -8.0
	_som.unit_size = 7.0
	_som.position.y = 1.0
	add_child(_som)


func _process(delta: float) -> void:
	_tempo += delta
	_forca = lerpf(_forca, 1.0, minf(1.6 * delta, 1.0))
	_chama.scale = Vector3.ONE * _forca * (1.0 + 0.16 * sin(_tempo * 11.0) + 0.08 * sin(_tempo * 23.0))
	_fogo.light_energy = 0.5 * _forca


## Onde a mão solta o grão, no espaço do mundo.
func ponto_do_fogo() -> Vector3:
	return global_transform * Vector3(0.06, 1.14, 0.02)


## Um grão no fogo: a chama cresce e sobe um fio de fumaça.
func queimar() -> void:
	queimados += 1
	_forca = 2.6
	_fumaca.restart()
	_fumaca.emitting = true
	_som.pitch_scale = randf_range(0.9, 1.1)
	_som.play()


func _criar_fumaca() -> void:
	_fumaca = CPUParticles3D.new()
	var malha := SphereMesh.new()
	malha.radius = 0.035
	malha.height = 0.07
	malha.radial_segments = 6
	malha.rings = 3
	var cinza := StandardMaterial3D.new()
	cinza.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cinza.albedo_color = Color(0.9, 0.88, 0.85, 0.35)
	malha.material = cinza
	_fumaca.mesh = malha
	_fumaca.amount = 14
	_fumaca.one_shot = true
	_fumaca.emitting = false
	_fumaca.explosiveness = 0.2
	_fumaca.lifetime = 1.8
	_fumaca.direction = Vector3.UP
	_fumaca.spread = 8.0
	_fumaca.gravity = Vector3(0.12, 0.1, 0)
	_fumaca.initial_velocity_min = 0.4
	_fumaca.initial_velocity_max = 0.7
	_fumaca.scale_amount_min = 0.8
	_fumaca.scale_amount_max = 2.0
	_fumaca.position = Vector3(0.06, 1.1, 0.02)
	add_child(_fumaca)


func _peca(tamanho: Vector3, onde: Vector3, cor: Color) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	add_child(no)
