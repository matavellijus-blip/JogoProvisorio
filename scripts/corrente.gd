class_name Corrente
extends Node3D
## Corrente de ferro entre dois pontos que se mexem, como um anel na parede e um pulso.
## Ela pende mais quando as pontas se aproximam. "meio" é um ponto por onde alguém a segura.

const ELO := 0.05
const MODELO := preload("res://arte/modelos/cenario/casa_romana/elo.gltf")
const ALGEMA := preload("res://arte/modelos/cenario/casa_romana/algema.gltf")

## Cada um devolve um ponto do mundo (Vector3).
var de: Callable
var ate: Callable
var meio := Callable()
var comprimento := 0.8
## 0 = ninguém segura, 1 = passa por "meio".
var puxada := 0.0

var _elos: MultiMesh


static func entre(ponta: Callable, outra: Callable, tamanho: float) -> Corrente:
	var nova := Corrente.new()
	nova.de = ponta
	nova.ate = outra
	nova.comprimento = tamanho
	return nova


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	var modelo := MODELO.instantiate()
	var malha := (modelo.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	modelo.free()
	# Uma malha repetida, para a corrente inteira ser desenhada de uma vez.
	_elos = MultiMesh.new()
	_elos.transform_format = MultiMesh.TRANSFORM_3D
	_elos.mesh = malha
	_elos.instance_count = roundi(comprimento / ELO)
	var no := MultiMeshInstance3D.new()
	no.multimesh = _elos
	no.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	add_child(no)


func _process(_delta: float) -> void:
	var anterior := _lugar(0.0)
	for i in _elos.instance_count:
		var proximo := _lugar(float(i + 1) / _elos.instance_count)
		var rumo := proximo - anterior
		if rumo.length() > 0.001:
			var giro := Basis.looking_at(rumo, Vector3.UP if absf(rumo.normalized().y) < 0.95 else Vector3.RIGHT)
			giro = giro * Basis(Vector3.BACK, PI / 2.0 * (i % 2)) * Basis.from_scale(Vector3(1, 1, clampf(rumo.length() / ELO, 0.3, 1.4)))
			_elos.set_instance_transform(i, Transform3D(giro, (anterior + proximo) / 2.0))
		anterior = proximo


func _lugar(t: float) -> Vector3:
	var a: Vector3 = de.call()
	var b: Vector3 = ate.call()
	var solta := _pendida(a, b, comprimento, t)
	if puxada == 0.0 or not meio.is_valid():
		return solta
	var m: Vector3 = meio.call()
	var metade := comprimento / 2.0
	var presa := _pendida(a, m, metade, t * 2.0) if t < 0.5 else _pendida(m, b, metade, t * 2.0 - 1.0)
	return solta.lerp(presa, puxada)


## Parábola com a folga que sobra, sem atravessar o chão.
func _pendida(a: Vector3, b: Vector3, tamanho: float, t: float) -> Vector3:
	var vao := a.distance_to(b)
	var queda := sqrt(maxf(tamanho * tamanho - vao * vao, 0.0)) * 0.45
	var ponto := a.lerp(b, t) + Vector3.DOWN * queda * 4.0 * t * (1.0 - t)
	ponto.y = maxf(ponto.y, 0.02)
	return ponto


## Argola de ferro para o pulso. O braço passa pelo eixo Y dela.
static func algema() -> Node3D:
	return ALGEMA.instantiate()
