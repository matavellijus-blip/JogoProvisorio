extends Node
## Autoload "Impacto": tudo que dá peso aos golpes (tempo, câmera, partículas e som).

signal tremor_pedido(forca: float)
signal aproximacao_pedida(duracao: float)

const NOMES_SONS: Array[String] = ["golpe", "acerto", "bloqueio", "parry", "execucao", "passo", "escudo", "madeira", "queda",
	"quartel_escudos", "quartel_embola"]
const SANGUE := Color(0.5, 0.02, 0.02)
const FAISCA := Color(1.0, 0.85, 0.4)

var _pedido_atual := 0
var _sons: Dictionary[String, AudioStream] = {}


func _ready() -> void:
	for nome in NOMES_SONS:
		_sons[nome] = load("res://audio/provisorio/%s.wav" % nome)


## Congela o jogo por uma fração de segundo no momento do golpe.
func congelar(duracao: float) -> void:
	_mudar_tempo(0.05, duracao)


func camera_lenta(escala: float, duracao: float) -> void:
	_mudar_tempo(escala, duracao)


func tempo_normal() -> void:
	_pedido_atual += 1
	Engine.time_scale = 1.0


func tremer(forca: float) -> void:
	tremor_pedido.emit(forca)


func aproximar_camera(duracao: float) -> void:
	aproximacao_pedida.emit(duracao)


func som(nome: String, volume := 0.0) -> void:
	var tocador := AudioStreamPlayer.new()
	tocador.stream = _sons[nome]
	tocador.volume_db = volume
	tocador.pitch_scale = randf_range(0.92, 1.08)
	add_child(tocador)
	tocador.finished.connect(tocador.queue_free)
	tocador.play()


## Espirra partículas (sangue ou faíscas) na direção do golpe.
func espirrar(ponto: Vector3, cor: Color, quantidade: int, lado: float) -> void:
	var malha := BoxMesh.new()
	malha.size = Vector3.ONE * 0.07
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material = material
	var particulas := CPUParticles3D.new()
	particulas.mesh = malha
	particulas.amount = quantidade
	particulas.one_shot = true
	particulas.explosiveness = 0.95
	particulas.lifetime = 0.7
	particulas.direction = Vector3(lado, 0.7, 0)
	particulas.spread = 35.0
	particulas.initial_velocity_min = 2.0
	particulas.initial_velocity_max = 7.0
	particulas.gravity = Vector3(0, -18, 0)
	particulas.position = ponto
	particulas.finished.connect(particulas.queue_free)
	get_tree().current_scene.add_child(particulas)
	particulas.emitting = true


func _mudar_tempo(escala: float, duracao: float) -> void:
	_pedido_atual += 1
	var meu_pedido := _pedido_atual
	Engine.time_scale = escala
	await get_tree().create_timer(duracao, true, false, true).timeout
	# Só o pedido mais recente devolve o tempo ao normal.
	if meu_pedido == _pedido_atual:
		Engine.time_scale = 1.0
