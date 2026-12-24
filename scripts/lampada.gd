class_name Lampada
extends Node3D
## Lâmpada pequena de barro, com a chama no bico. Pode ser acesa e apagada, e treme quando alguém respira perto.

const MODELO := "res://arte/modelos/cenario/roma/lampada_de_barro.gltf"
## Um pouco maior que as de verdade, para ser vista do outro lado do corredor.
const TAMANHO := 1.35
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
	var corpo := (load(MODELO) as PackedScene).instantiate() as Node3D
	corpo.scale = Vector3.ONE * TAMANHO
	add_child(corpo)
	Mercado.gastar(corpo)
	var fogo := QuadMesh.new()
	fogo.size = Vector2(0.055, 0.13)
	fogo.center_offset = Vector3(0, 0.045, 0)
	fogo.material = Mercado.material("chama_da_lampada")
	_chama = MeshInstance3D.new()
	_chama.mesh = fogo
	_chama.position = Vector3(0.088, 0.047, 0) * TAMANHO
	_chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_chama)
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
	_chama.set_instance_shader_parameter("inclinada", sopro * 0.9 + 0.05 * sin(_tempo * 5.0))
	_luz.visible = _brilho > 0.02
	_luz.light_energy = forca * _brilho * tremor
