class_name Virote
extends Node3D
## Virote de besta. Voa reto e respeita bloqueio, parry e esquiva como qualquer golpe.

const VELOCIDADE := 17.0
const MASCARA_CENARIO := 1

var direcao := 1.0
var dano := 45
var _tempo := 0.0
var _ja_passou := false


func _ready() -> void:
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.7, 0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.15)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	caixa.material = material
	malha.mesh = caixa
	add_child(malha)


func _physics_process(delta: float) -> void:
	_tempo += delta
	var antes := global_position
	global_position.x += direcao * VELOCIDADE * delta
	var consulta := PhysicsRayQueryParameters3D.create(antes, global_position, MASCARA_CENARIO)
	if _tempo > 2.0 or not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty():
		queue_free()
		return
	var alvo := get_tree().get_first_node_in_group("jogador") as Santo
	if _ja_passou or alvo == null:
		return
	var distancia := alvo.global_position + Vector3(0, 0.85, 0) - global_position
	if absf(distancia.x) > 0.45 or absf(distancia.y) > 0.95:
		return
	_ja_passou = true
	var resultado := alvo.receber_golpe(dano, global_position.x - direcao, false)
	if resultado not in [Santo.Resultado.IGNORADO, Santo.Resultado.ESQUIVADO]:
		queue_free()
