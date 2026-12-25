class_name Virote
extends Node3D
## Virote de besta, flecha ou lança. Voa reto e respeita bloqueio, parry e esquiva como qualquer golpe.

## Passou pelo santo, com o que aconteceu.
signal chegou_ao_santo(resultado: Santo.Resultado)

const VELOCIDADE := 17.0
const MASCARA_CENARIO := 1

var direcao := 1.0
var dano := 45
var velocidade := VELOCIDADE
## Flecha de treino, com uma bola de pano na ponta.
var ponta_de_pano := false
## Lança de arremesso: maior e com a cor da madeira. Quem está abrigado não é atingido.
var lanca := false
## Com o modelo de verdade, e não a barra de cor viva das cenas ainda em blocos.
var modelado := false
var _corpo: Node3D
var _risco: MeshInstance3D
var _tempo := 0.0
var _ja_passou := false


func _ready() -> void:
	if modelado:
		_modelar()
		return
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.7, 0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.15)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if lanca:
		caixa.size = Vector3(1.6, 0.04, 0.04)
		material.albedo_color = Color(0.86, 0.66, 0.36)
	caixa.material = material
	malha.mesh = caixa
	add_child(malha)
	if ponta_de_pano:
		var pano := MeshInstance3D.new()
		var bola := BoxMesh.new()
		bola.size = Vector3.ONE * 0.17
		pano.mesh = bola
		pano.position.x = direcao * 0.38
		add_child(pano)


func _physics_process(delta: float) -> void:
	_tempo += delta
	var antes := global_position
	global_position.x += direcao * velocidade * delta
	if _corpo != null:
		_corpo.rotation.z = -direcao * 0.12 * minf(_tempo * 3.0, 1.0)
		(_corpo.get_child(0) as Node3D).rotate_object_local(Vector3.UP if lanca else Vector3.BACK, 9.0 * delta)
	var consulta := PhysicsRayQueryParameters3D.create(antes, global_position, MASCARA_CENARIO)
	var parede := get_world_3d().direct_space_state.intersect_ray(consulta)
	if _tempo > 2.0 or not parede.is_empty():
		if _corpo != null and not parede.is_empty():
			_fincar(parede["position"])
		else:
			queue_free()
		return
	var alvo := get_tree().get_first_node_in_group("jogador") as Santo
	if _ja_passou or alvo == null:
		return
	var distancia := alvo.global_position + Vector3(0, 0.85, 0) - global_position
	if absf(distancia.x) > 0.45 or absf(distancia.y) > 0.95:
		return
	_ja_passou = true
	if alvo.abrigado:
		chegou_ao_santo.emit(Santo.Resultado.IGNORADO)
		return
	var resultado := alvo.receber_golpe(dano, global_position.x - direcao, false)
	chegou_ao_santo.emit(resultado)
	if resultado in [Santo.Resultado.IGNORADO, Santo.Resultado.ESQUIVADO]:
		return
	if _corpo != null and resultado in [Santo.Resultado.APARADO, Santo.Resultado.BLOQUEADO]:
		_ricochetear(resultado == Santo.Resultado.APARADO)
	else:
		queue_free()


## A haste de verdade e um risco claro de ar atrás dela, para o jogador a ver chegar.
func _modelar() -> void:
	_corpo = Node3D.new()
	add_child(_corpo)
	var haste: Node3D
	if lanca:
		haste = Adereco.lanca()
		haste.scale = Vector3(1, 0.72, 1)
		haste.rotation.z = -direcao * PI / 2.0
	else:
		haste = FlechaCravada.haste(ponta_de_pano)
		haste.rotation.y = -direcao * PI / 2.0
	_corpo.add_child(haste)
	var degrade := Gradient.new()
	degrade.colors = PackedColorArray([Color(1, 0.95, 0.82, 0), Color(1, 0.95, 0.82, 0.55)])
	var pintura := GradientTexture2D.new()
	pintura.gradient = degrade
	pintura.height = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = pintura
	var risco := QuadMesh.new()
	risco.size = Vector2(1.7, 0.035 if lanca else 0.025)
	risco.material = material
	_risco = MeshInstance3D.new()
	_risco.mesh = risco
	_risco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_risco.scale.x = direcao
	_risco.position.x = -direcao * 1.1
	add_child(_risco)


## O modelo fica no mundo sem o Virote: já não fere ninguém, é só um objeto.
func _largar() -> Node3D:
	_corpo.reparent(get_parent())
	queue_free()
	return _corpo


## Entra na parede, treme e fica um tempo ali.
func _fincar(onde: Vector3) -> void:
	global_position = onde - Vector3(direcao * (0.85 if lanca else 0.6), 0, 0)
	Impacto.som("bloqueio", -16.0)
	var solta := _largar()
	var graus := solta.rotation_degrees.z
	var tremer := solta.create_tween()
	for desvio: float in [5.0, -4.0, 2.5, -1.5, 0.0]:
		tremer.tween_property(solta, "rotation_degrees:z", graus + desvio, 0.05)
	tremer.tween_interval(4.0)
	tremer.tween_callback(solta.queue_free)


## Bate no escudo e volta girando até o chão. Quem apara no tempo certo a manda mais longe.
func _ricochetear(longe: bool) -> void:
	var chao := (get_tree().get_first_node_in_group("jogador") as Node3D).global_position.y + 0.04
	var solta := _largar()
	var de := solta.global_position
	var dura := 0.62 if longe else 0.5
	var cair := solta.create_tween().set_parallel()
	cair.tween_property(solta, "global_position:x", de.x - direcao * (2.6 if longe else 1.0), dura)
	cair.tween_property(solta, "global_position:z", de.z + 0.35, dura)
	cair.tween_property(solta, "rotation:z", direcao * (TAU * 1.5 if longe else PI), dura)
	cair.tween_property(solta, "global_position:y", de.y + (0.9 if longe else 0.35), dura * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	cair.tween_property(solta, "global_position:y", chao, dura * 0.6).set_delay(dura * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cair.chain().tween_interval(3.0)
	cair.chain().tween_callback(solta.queue_free)
