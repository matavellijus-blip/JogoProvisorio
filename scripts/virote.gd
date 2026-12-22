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
var _tempo := 0.0
var _ja_passou := false


func _ready() -> void:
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
	if alvo.abrigado:
		chegou_ao_santo.emit(Santo.Resultado.IGNORADO)
		return
	var resultado := alvo.receber_golpe(dano, global_position.x - direcao, false)
	chegou_ao_santo.emit(resultado)
	if resultado not in [Santo.Resultado.IGNORADO, Santo.Resultado.ESQUIVADO]:
		queue_free()
