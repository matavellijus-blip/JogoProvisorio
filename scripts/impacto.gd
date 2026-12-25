extends Node
## Autoload "Impacto": tudo que dá peso aos golpes (tempo, câmera, partículas e som).

signal tremor_pedido(forca: float)
signal aproximacao_pedida(duracao: float)

const NOMES_SONS: Array[String] = ["pombo_voo", "golpe", "acerto", "bloqueio", "parry", "execucao", "passo", "escudo", "madeira", "queda",
	"quartel_escudos", "quartel_embola"]
const SANGUE := Color(0.5, 0.02, 0.02)
const LASCA := Color(0.72, 0.55, 0.36)
const FAISCA := Color(1.0, 0.85, 0.4)

## Ligado pelas cenas com acabamento final: lascas, gotas e poeira no lugar dos quadradinhos coloridos.
var detalhado := false
## Com "detalhado": as armas são de madeira, e o choque solta lascas em vez de faíscas.
var de_madeira := false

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
	for controle in Input.get_connected_joypads():
		Input.start_joy_vibration(controle, clampf(forca * 1.2, 0.0, 1.0), clampf(forca * 1.6 - 0.2, 0.0, 1.0), 0.08 + 0.2 * forca)


func aproximar_camera(duracao: float) -> void:
	aproximacao_pedida.emit(duracao)


## "tom" abaixo de 1 deixa o som mais grave e pesado.
func som(nome: String, volume := 0.0, tom := 1.0) -> void:
	var tocador := AudioStreamPlayer.new()
	tocador.stream = _sons[nome]
	tocador.volume_db = volume
	tocador.pitch_scale = tom * randf_range(0.92, 1.08)
	add_child(tocador)
	tocador.finished.connect(tocador.queue_free)
	tocador.play()


## Espirra partículas (sangue ou faíscas) na direção do golpe.
func espirrar(ponto: Vector3, cor: Color, quantidade: int, lado: float) -> void:
	if cor == SANGUE and Ajustes.sem_sangue:
		return
	if detalhado:
		if cor == SANGUE:
			_soltar(ParticulasDeLuta.gotas(cor, quantidade, lado), ponto)
		elif de_madeira:
			_soltar(ParticulasDeLuta.estilhacos(LASCA, quantidade, lado, false), ponto)
			_soltar(ParticulasDeLuta.poeira(0.12, LASCA), ponto)
		else:
			_soltar(ParticulasDeLuta.estilhacos(cor, quantidade, lado, true), ponto)
		return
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


## Terra levantada por um passo (0,2) até uma queda (1).
func poeira(ponto: Vector3, forca: float) -> void:
	if detalhado:
		_soltar(ParticulasDeLuta.poeira(forca), ponto)


func _soltar(particulas: CPUParticles3D, ponto: Vector3) -> void:
	if get_tree().current_scene == null:
		particulas.free()
		return
	particulas.position = ponto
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
