class_name AltarDeRua
extends Node3D
## Altar pequeno, com a imagem de um deus e um braseiro. Pela regra, quem quer comprar ou tirar água
## deixa cair um grão de incenso no fogo. (Paixão de São Sebastião, 65: estatuetas postas nos lugares de compra.)

const MODELOS := "res://arte/modelos/cenario/mercado/%s.gltf"
const CHAMA := preload("res://arte/materiais/quartel/chama.tres")

var queimados := 0

var _fogo: OmniLight3D
var _chama: MeshInstance3D
var _fio: CPUParticles3D
var _som: AudioStreamPlayer3D
var _forca := 1.0
var _tempo := randf() * 9.0


func _ready() -> void:
	for nome: String in ["altar_de_rua", "estatueta"]:
		var peca: Node3D = (load(MODELOS % nome) as PackedScene).instantiate()
		if nome == "estatueta":
			peca.position = Vector3(-0.13, 0.9, -0.03)
		add_child(peca)
		Mercado.gastar(peca)
	_chama = MeshInstance3D.new()
	var malha := QuadMesh.new()
	malha.size = Vector2(0.13, 0.2)
	malha.center_offset = Vector3(0, 0.085, 0)
	malha.material = CHAMA
	_chama.mesh = malha
	_chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chama.position = Vector3(0.06, 0.99, 0.02)
	add_child(_chama)
	_fogo = OmniLight3D.new()
	_fogo.light_color = Color(1, 0.6, 0.25)
	_fogo.omni_range = 2.2
	_fogo.position = Vector3(0.06, 1.2, 0.1)
	add_child(_fogo)
	_fogo.light_volumetric_fog_energy = 0.3
	_fio = ParticulasDeLuta.fio_de_fumaca()
	_fio.position = Vector3(0.06, 1.12, 0.02)
	_fio.amount = 22
	_fio.scale = Vector3.ONE * 0.3
	_fio.color.a = randf_range(0.1, 0.17)
	_fio.speed_scale = randf_range(0.8, 1.1)
	add_child(_fio)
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
	_soltar_fumaca()
	_som.pitch_scale = randf_range(0.9, 1.1)
	_som.play()


## A baforada some sozinha quando acaba.
func _soltar_fumaca() -> void:
	var baforada := ParticulasDeLuta.poeira(0.12, Color(0.9, 0.88, 0.85))
	baforada.gravity = Vector3(0.1, 0.7, 0)
	baforada.lifetime = 1.9
	baforada.position = Vector3(0.06, 1.1, 0.02)
	add_child(baforada)
	baforada.emitting = true
