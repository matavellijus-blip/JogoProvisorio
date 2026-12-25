class_name Pombo
extends Node3D
## Pombo que cisca, vira a cabeça e levanta voo quando alguém chega perto. O bico fica para -Z.

const CINZA := Color(0.36, 0.39, 0.45)
const ASA := Color(0.5, 0.53, 0.58)
const ESCURO := Color(0.13, 0.14, 0.17)
const PESCOCO := Color(0.12, 0.27, 0.24)
const BICO := Color(0.22, 0.2, 0.2)
const PE := Color(0.55, 0.2, 0.17)
## Anéis do corpo, da cauda ao pescoço: altura, avanço, meia largura, meia altura, cor.
const CORPO: Array[Array] = [
	[0.095, 0.1, 0.012, 0.008, ASA], [0.094, 0.07, 0.034, 0.024, ASA], [0.092, 0.03, 0.048, 0.04, CINZA], [0.092, -0.015, 0.053, 0.049, CINZA],
	[0.1, -0.055, 0.047, 0.047, CINZA], [0.12, -0.082, 0.033, 0.035, PESCOCO], [0.142, -0.093, 0.022, 0.024, PESCOCO]]
const PERTO := 2.6
const FUGA := 2.6
const POUSO := 1.7

static var _malhas: Dictionary[String, ArrayMesh] = {}

## Este não foge de quem chega: só voa quando a cena manda.
var manso := false
var voando := false
## Volta a pousar no mesmo lugar, tempos depois, quando não há ninguém por perto.
var volta := false

var _cabeca := Node3D.new()
var _asas: Array[Node3D] = []
var _fechadas: MeshInstance3D
var _tempo := randf() * 20.0
var _voo := 0.0
var _pouso := 0.0
var _casa := Vector3.ZERO
var _frente := 0.0
var _rumo := Vector3.ZERO
var _ciscando := 0.0
var _giro := 0.0


func _ready() -> void:
	if _malhas.is_empty():
		_modelar()
	_por(self, "corpo")
	_cabeca.position = Vector3(0, 0.15, -0.095)
	add_child(_cabeca)
	_por(_cabeca, "cabeca")
	for lado: float in [-1.0, 1.0]:
		var ombro := Node3D.new()
		ombro.position = Vector3(0.036 * lado, 0.115, -0.045)
		ombro.scale.x = lado
		ombro.visible = false
		add_child(ombro)
		_por(ombro, "asa")
		_asas.append(ombro)
	_fechadas = _por(self, "asas_fechadas")


func _process(delta: float) -> void:
	_tempo += delta
	if _pouso > 0.0:
		_pousar(delta)
		return
	if voando:
		_voar(delta)
		return
	var quem := _quem_assusta(1.0)
	if not manso and quem != null:
		levantar_voo(signf(global_position.x - quem.global_position.x))
		return
	# A cabeça de um pombo anda aos arrancos: para, olha, para.
	var instante := floorf(_tempo * 1.3)
	_giro = lerpf(_giro, (fposmod(sin(instante * 12.9) * 437.5, 1.0) - 0.5) * 1.9, minf(16.0 * delta, 1.0))
	var cisca := fposmod(sin(floorf(_tempo * 0.45) * 78.2) * 137.1, 1.0) > 0.62 and not manso
	_ciscando = move_toward(_ciscando, maxf(sin(_tempo * 11.0), 0.0) if cisca else 0.0, 7.0 * delta)
	_cabeca.rotation = Vector3(-1.2 * _ciscando, _giro * (1.0 - _ciscando), 0)
	_cabeca.position = Vector3(0, 0.15 - 0.075 * _ciscando, -0.095 - 0.035 * _ciscando)


## "lado" é para onde ele foge: -1 esquerda, 1 direita.
func levantar_voo(lado := 1.0) -> void:
	if voando:
		return
	voando = true
	_voo = 0.0
	_casa = position
	_frente = rotation.y
	_rumo = Vector3((1.0 if lado == 0.0 else lado) * randf_range(1.6, 2.6), randf_range(2.0, 2.8), randf_range(0.3, 0.7))
	var ouvinte := get_tree().get_first_node_in_group("jogador") as Node3D
	var longe := 0.0 if ouvinte == null else ouvinte.global_position.distance_to(global_position)
	if longe < 12.0:
		Impacto.som("pombo_voo", (-15.0 if volta else -9.0) - longe)
	_fechadas.visible = false
	for asa in _asas:
		asa.visible = true
	_cabeca.rotation = Vector3.ZERO
	_cabeca.position = Vector3(0, 0.145, -0.1)


func _voar(delta: float) -> void:
	_voo += delta
	if not visible:
		if _voo > FUGA + 9.0 and _quem_assusta(2.6) == null:
			_descer()
		return
	var embalo := smoothstep(0.0, 0.5, _voo)
	position += _rumo * (0.35 + 0.9 * embalo) * delta
	rotation.y = lerp_angle(rotation.y, atan2(-_rumo.x, -_rumo.z), minf(7.0 * delta, 1.0))
	rotation.x = lerpf(rotation.x, 0.45, minf(8.0 * delta, 1.0))
	_bater_as_asas(_voo)
	if _voo > FUGA:
		if volta:
			visible = false
		else:
			queue_free()


func _descer() -> void:
	visible = true
	_pouso = POUSO
	rotation = Vector3(0.25, atan2(_rumo.x, _rumo.z), 0)
	position = _casa + _rumo * 1.4


## Plana de volta pelo caminho por onde fugiu, abre as asas para frear e as fecha no chão.
func _pousar(delta: float) -> void:
	_pouso = maxf(_pouso - delta, 0.0)
	var falta := _pouso / POUSO
	position = _casa + _rumo * 1.4 * falta * falta
	_bater_as_asas(_pouso if falta < 0.45 else 0.0)
	if _pouso > 0.0:
		return
	position = _casa
	rotation = Vector3(0, _frente, 0)
	voando = false
	_fechadas.visible = true
	for asa in _asas:
		asa.visible = false


## Quem está perto demais: Sebastião de longe, o povo só quando quase pisa.
func _quem_assusta(folga: float) -> Node3D:
	var santo := get_tree().get_first_node_in_group("jogador") as Node3D
	if santo != null and santo.global_position.distance_to(global_position) < PERTO * folga:
		return santo
	for alguem: Node3D in get_tree().get_nodes_in_group("povo"):
		if alguem.visible and alguem.global_position.distance_squared_to(global_position) < folga * folga:
			return alguem
	return null


func _bater_as_asas(quando: float) -> void:
	var batida := sin(quando * 52.0)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		_asas[i].rotation = Vector3(0.12 * cos(quando * 52.0), 0, lado * (0.25 + 0.95 * batida))


func _por(pai: Node3D, nome: String) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = _malhas[nome]
	pai.add_child(no)
	return no


static func _modelar() -> void:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.72
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var corpo := SurfaceTool.new()
	corpo.begin(Mesh.PRIMITIVE_TRIANGLES)
	_aneis(corpo, CORPO)
	# Cauda em leque, com a faixa escura na ponta.
	for i in 5:
		var de := lerpf(-0.03, 0.03, i / 5.0)
		var ate := lerpf(-0.03, 0.03, (i + 1) / 5.0)
		_folha(corpo, Vector3(de * 0.6, 0.097, 0.08), Vector3(ate * 0.6, 0.097, 0.08), Vector3(ate * 1.2, 0.087, 0.155), Vector3(de * 1.2, 0.087, 0.155), ASA)
		_folha(corpo, Vector3(de * 1.2, 0.087, 0.155), Vector3(ate * 1.2, 0.087, 0.155), Vector3(ate * 1.35, 0.084, 0.178), Vector3(de * 1.35, 0.084, 0.178), ESCURO)
	for lado: float in [-0.02, 0.02]:
		_aneis(corpo, [[0.06, -0.01, 0.005, 0.005, PE, lado], [0.0, -0.014, 0.004, 0.004, PE, lado]])
		_folha(corpo, Vector3(lado - 0.012, 0.003, -0.04), Vector3(lado + 0.012, 0.003, -0.04), Vector3(lado + 0.004, 0.004, 0.012), Vector3(lado - 0.004, 0.004, 0.012), PE)
	_malhas["corpo"] = _fechar(corpo, material)
	var cabeca := SurfaceTool.new()
	cabeca.begin(Mesh.PRIMITIVE_TRIANGLES)
	_aneis(cabeca, [[-0.012, 0.004, 0.02, 0.018, PESCOCO], [0.008, 0.004, 0.02, 0.02, CINZA], [0.016, -0.01, 0.019, 0.019, CINZA], [0.015, -0.024, 0.012, 0.012, CINZA],
		[0.011, -0.03, 0.005, 0.005, BICO], [0.006, -0.05, 0.001, 0.001, BICO]])
	for lado: float in [-1.0, 1.0]:
		_aneis(cabeca, [[0.02, -0.012, 0.003, 0.004, Color(0.75, 0.3, 0.1), 0.0175 * lado], [0.02, -0.018, 0.003, 0.004, Color(0.75, 0.3, 0.1), 0.0165 * lado]])
	_malhas["cabeca"] = _fechar(cabeca, material)
	# Asas dobradas: uma casca justa em cada lado, do ombro à ponta, que passa um pouco do corpo.
	var dobradas := SurfaceTool.new()
	dobradas.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Por linha: avanço, meia largura, altura de cima, altura de baixo.
	const DOBRA: Array[Vector4] = [Vector4(-0.075, 0.041, 0.125, 0.112), Vector4(-0.055, 0.054, 0.136, 0.084), Vector4(-0.015, 0.06, 0.136, 0.072), Vector4(0.03, 0.056, 0.13, 0.075),
		Vector4(0.045, 0.054, 0.127, 0.077), Vector4(0.058, 0.05, 0.124, 0.08), Vector4(0.072, 0.045, 0.12, 0.084), Vector4(0.135, 0.016, 0.104, 0.098)]
	const TINTAS: Array[Color] = [ASA, ASA, ASA, ESCURO, ASA, ESCURO, Color(0.27, 0.29, 0.33)]
	for lado: float in [-1.0, 1.0]:
		for i in DOBRA.size() - 1:
			var de := DOBRA[i]
			var ate := DOBRA[i + 1]
			var meio_de := lerpf(de.z, de.w, 0.5)
			var meio_ate := lerpf(ate.z, ate.w, 0.5)
			_folha(dobradas, Vector3(lado * de.y * 0.6, de.z, de.x), Vector3(lado * ate.y * 0.6, ate.z, ate.x), Vector3(lado * ate.y, meio_ate, ate.x), Vector3(lado * de.y, meio_de, de.x), TINTAS[i])
			_folha(dobradas, Vector3(lado * de.y, meio_de, de.x), Vector3(lado * ate.y, meio_ate, ate.x), Vector3(lado * ate.y * 0.86, ate.w, ate.x), Vector3(lado * de.y * 0.86, de.w, de.x), TINTAS[i])
	_malhas["asas_fechadas"] = _fechar(dobradas, material)
	# Asa direita, aberta para +X: penas de dentro, duas faixas escuras e a ponta.
	var asa := SurfaceTool.new()
	asa.begin(Mesh.PRIMITIVE_TRIANGLES)
	const FRENTE: Array[Vector3] = [Vector3(0, 0, -0.01), Vector3(0.08, 0.012, -0.03), Vector3(0.15, 0.01, -0.02), Vector3(0.24, 0, 0.035)]
	const ATRAS: Array[Vector3] = [Vector3(0, -0.004, 0.09), Vector3(0.08, 0.002, 0.095), Vector3(0.15, 0, 0.09), Vector3(0.25, -0.004, 0.05)]
	for i in 3:
		var passos: Array[float] = [0.0, 0.5, 0.62, 0.85, 1.0]
		for j in 4:
			var cor := ASA if j % 2 == 0 else ESCURO
			if i == 2:
				cor = ASA.lerp(ESCURO, 0.55)
			_folha(asa, FRENTE[i].lerp(ATRAS[i], passos[j]), FRENTE[i + 1].lerp(ATRAS[i + 1], passos[j]), FRENTE[i + 1].lerp(ATRAS[i + 1], passos[j + 1]), FRENTE[i].lerp(ATRAS[i], passos[j + 1]), cor)
	_malhas["asa"] = _fechar(asa, material)


static func _fechar(pincel: SurfaceTool, material: Material) -> ArrayMesh:
	pincel.index()
	pincel.generate_normals()
	var malha := pincel.commit()
	malha.surface_set_material(0, material)
	return malha


static func _folha(pincel: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
	pincel.set_smooth_group(0)
	for ponto: Vector3 in [a, b, c, a, c, d]:
		pincel.set_color(cor)
		pincel.add_vertex(ponto)


## Casca lisa que passa por anéis de pé, um depois do outro. O sexto valor de um anel o desloca para o lado.
static func _aneis(pincel: SurfaceTool, aneis: Array) -> void:
	const VOLTA := 12
	pincel.set_smooth_group(0)
	for i in aneis.size() - 1:
		for j in VOLTA:
			for canto: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var anel: Array = aneis[i + canto.x]
				var angulo := TAU * ((j + canto.y) % VOLTA) / VOLTA
				var meio: float = anel[5] if anel.size() > 5 else 0.0
				pincel.set_color(anel[4])
				pincel.add_vertex(Vector3(meio + cos(angulo) * anel[2], anel[0] + sin(angulo) * anel[3], anel[1]))
