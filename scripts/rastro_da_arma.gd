class_name RastroDaArma
extends MeshInstance3D
## Vulto claro que a lâmina deixa no ar quando corta depressa. A malha é sempre a mesma; só os pontos
## mudam, no shader, porque refazer a malha a cada quadro trava a imagem.

## Metade de fora da lâmina, no espaço da espada.
const DE := Vector3(0, 0, -0.42)
const ATE := Vector3(0, 0, -0.85)
const DURACAO := 0.1
## Metros por segundo da ponta: o vulto começa a aparecer no primeiro valor e fica inteiro no segundo.
const DEVAGAR := 6.0
const DEPRESSA := 14.0
const PEDACOS := 24

var espada: Node3D

var _material := ShaderMaterial.new()
## Da mais nova para a mais velha: [idade, pose, força].
var _poses: Array[Array] = []


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	var fita := PlaneMesh.new()
	fita.subdivide_width = PEDACOS - 1
	mesh = fita
	_material.shader = load("res://arte/sombras/rastro_da_arma.gdshader")
	material_override = _material
	visible = false


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	if not espada.is_visible_in_tree():
		_poses.clear()
		visible = false
		return
	for antiga in _poses:
		antiga[0] += delta
	var pose := espada.global_transform
	var forca := 0.0
	if not _poses.is_empty():
		var antes: Transform3D = _poses[0][1]
		forca = smoothstep(DEVAGAR, DEPRESSA, (pose * ATE).distance_to(antes * ATE) / delta)
	_poses.push_front([0.0, pose, forca])
	while _poses.size() > 2 and _poses[-2][0] > DURACAO:
		_poses.pop_back()
	visible = _poses.any(func(p: Array) -> bool: return p[2] > 0.0 and p[0] < DURACAO)
	if visible:
		_passar_pontos()


func _passar_pontos() -> void:
	var pontas := PackedVector4Array()
	var meios := PackedVector4Array()
	var j := 0
	for i in PEDACOS + 1:
		var idade := DURACAO * i / PEDACOS
		while j < _poses.size() - 2 and _poses[j + 1][0] < idade:
			j += 1
		var nova: Array = _poses[j]
		var velha: Array = _poses[mini(j + 1, _poses.size() - 1)]
		var trecho: float = velha[0] - nova[0]
		var t := clampf((idade - nova[0]) / trecho, 0.0, 1.0) if trecho > 0.0 else 0.0
		# A ponta percorre um arco, e não uma reta, entre um quadro e outro.
		var pose: Transform3D = (nova[1] as Transform3D).interpolate_with(velha[1], t)
		var forca := lerpf(nova[2], velha[2], t)
		var ponta := pose * ATE
		var meio := pose * DE
		pontas.append(Vector4(ponta.x, ponta.y, ponta.z, forca))
		meios.append(Vector4(meio.x, meio.y, meio.z, forca))
	_material.set_shader_parameter("pontas", pontas)
	_material.set_shader_parameter("meios", meios)
