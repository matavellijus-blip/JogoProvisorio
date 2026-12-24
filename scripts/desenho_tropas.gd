class_name DesenhoTropas
extends Node3D
## Desenha todos os soldados de blocos de uma vez só, para caberem muitos na tela.
## As companhias à frente de Joana ficam transparentes perto dela.

const MAXIMO := 2600
const PELE := Color(0.72, 0.62, 0.55)
const MADEIRA := Color(0.45, 0.32, 0.2)
const ACO := Color(0.6, 0.62, 0.66)
const COR_ROUPA: Dictionary[int, Color] = {
	Companhia.FRANCES: Color(0.2, 0.28, 0.45),
	Companhia.INGLES: Color(0.36, 0.3, 0.23),
}
const COR_CRUZ: Dictionary[int, Color] = {
	Companhia.FRANCES: Color(0.97, 0.97, 0.97),
	Companhia.INGLES: Color(0.8, 0.07, 0.06),
}
const COR_VIDA := Color(0.35, 0.85, 0.4)
const COR_DEFESA := Color(0.35, 0.6, 1.0)
const COR_DANO := Color(1.0, 0.6, 0.15)

var companhias: Array[Companhia] = []
var joana: JoanaMontada

var _solidos: MultiMesh
var _transparentes: MultiMesh
var _malha: MultiMesh
var _usados: Dictionary[MultiMesh, int] = {}
var _alfa := 1.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_solidos = _criar_malha(false)
	_transparentes = _criar_malha(true)


func _process(_delta: float) -> void:
	_usados = {_solidos: 0, _transparentes: 0}
	for companhia in companhias:
		var na_frente := companhia.faixa > 0.0
		_malha = _transparentes if na_frente else _solidos
		for grupo: Array[Companhia.Homem] in [companhia.franceses, companhia.ingleses, companhia.corpos]:
			for homem in grupo:
				_alfa = 1.0
				if na_frente:
					_alfa = clampf(remap(absf(homem.x - joana.position.x), 1.5, 5.0, 0.3, 1.0), 0.3, 1.0)
				_desenhar(homem, companhia)
	for malha in _usados:
		malha.visible_instance_count = _usados[malha]


## Multidão parada ao fundo, que só acompanha a linha geral.
static func criar_multidao(lado: int, quantidade: int) -> MultiMeshInstance3D:
	var no := MultiMeshInstance3D.new()
	var malha := _nova_malha(false, quantidade * 4)
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 5 + lado
	for i in quantidade:
		var lugar := Vector3(-lado * (2.5 + sorteio.randf() * 26.0), 0, -13.0 - sorteio.randf() * 13.0)
		var cor := COR_ROUPA[lado].darkened(sorteio.randf_range(0.15, 0.35))
		var partes: Array = [
			[Vector3(0.3, 0.75, 0.35), Vector3(0, 0.4, 0), cor.darkened(0.3)],
			[Vector3(0.32, 0.65, 0.45), Vector3(0, 1.08, 0), cor],
			[Vector3(0.24, 0.3, 0.24), Vector3(0, 1.58, 0), ACO.darkened(0.3)],
			[Vector3(0.05, 2.7, 0.05), Vector3(lado * 0.25, 1.7, 0.2), MADEIRA.darkened(0.3)],
		]
		for p in 4:
			var base := Basis.from_scale(partes[p][0])
			malha.set_instance_transform(i * 4 + p, Transform3D(base, lugar + partes[p][1]))
			malha.set_instance_color(i * 4 + p, partes[p][2])
	malha.visible_instance_count = quantidade * 4
	no.multimesh = malha
	return no


static func _nova_malha(transparente: bool, tamanho: int) -> MultiMesh:
	var caixa := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	if transparente:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	caixa.material = material
	var malha := MultiMesh.new()
	malha.transform_format = MultiMesh.TRANSFORM_3D
	malha.use_colors = true
	malha.mesh = caixa
	malha.instance_count = tamanho
	return malha


func _criar_malha(transparente: bool) -> MultiMesh:
	var malha := _nova_malha(transparente, MAXIMO)
	malha.visible_instance_count = 0
	var no := MultiMeshInstance3D.new()
	no.multimesh = malha
	# Os soldados andam pelo campo todo, então a caixa de visibilidade cobre tudo.
	no.custom_aabb = AABB(Vector3(-70, -1, -15), Vector3(140, 6, 30))
	add_child(no)
	return malha


func _desenhar(homem: Companhia.Homem, companhia: Companhia) -> void:
	var lado := float(homem.lado)
	var corpo := Transform3D(Basis(Vector3.UP, 0.0 if lado > 0.0 else PI), Vector3(homem.x, 0, homem.z))
	var cor := COR_ROUPA[homem.lado]
	if homem.morto > 0.0:
		# Cai para trás e, no fim, afunda no chão.
		var caido := minf(homem.morto * 2.5, 1.0)
		corpo = corpo * Transform3D(Basis(Vector3.BACK, caido * PI * 0.48), Vector3(0, 0.14 * caido, 0))
		corpo.origin.y -= maxf(homem.morto - Companhia.TEMPO_CORPO + 1.5, 0.0) * 0.4
		cor = cor.darkened(0.3)
	else:
		corpo = corpo * Transform3D(Basis(Vector3.BACK, homem.dor * 0.25 - homem.golpe * 0.2), Vector3(homem.golpe * 0.25, 0, 0))
		_desenhar_bencao(homem, companhia)
	if homem.mira_joana:
		cor = Color(1.0, 0.12, 0.08)
	elif homem.dor > 0.5:
		cor = cor.lightened(0.4)
	var passada := sin(homem.passo) * 0.5 if homem.andando else 0.18
	_perna(corpo, passada, -0.1, cor)
	_perna(corpo, -passada, 0.1, cor)
	_peca(corpo, Vector3(0.28, 0.62, 0.42), Vector3(0, 1.1, 0), cor)
	# A cruz fica dos dois lados do tronco, porque a câmera vê os soldados de perfil.
	var cruz := COR_CRUZ[homem.lado]
	_peca(corpo, Vector3(0.09, 0.5, 0.45), Vector3(0, 1.12, 0), cruz)
	_peca(corpo, Vector3(0.3, 0.09, 0.45), Vector3(0, 1.2, 0), cruz)
	_peca(corpo, Vector3(0.21, 0.24, 0.2), Vector3(0.02, 1.55, 0), PELE)
	_peca(corpo, Vector3(0.27, 0.14, 0.27), Vector3(0, 1.68, 0), ACO)
	var estocada := homem.golpe * 0.6
	_peca(corpo, Vector3(0.5, 0.12, 0.12), Vector3(0.2 + estocada * 0.5, 1.25, 0.24), cor.darkened(0.15))
	_peca(corpo, Vector3(1.7, 0.05, 0.05), Vector3(0.45 + estocada, 1.25, 0.28), MADEIRA)
	_peca(corpo, Vector3(0.22, 0.09, 0.07), Vector3(1.35 + estocada, 1.25, 0.28), ACO)


## Placa colorida sob os pés de quem está abençoado.
func _desenhar_bencao(homem: Companhia.Homem, companhia: Companhia) -> void:
	if homem.lado != Companhia.FRANCES:
		return
	var tempos: Array[float] = [companhia.tempo_vida, companhia.tempo_defesa, companhia.tempo_dano]
	var cores: Array[Color] = [COR_VIDA, COR_DEFESA, COR_DANO]
	var chao := Transform3D(Basis.IDENTITY, Vector3(homem.x, 0.0, homem.z))
	for i in 3:
		if tempos[i] > 0.0:
			_peca(chao, Vector3(0.75 - i * 0.18, 0.04, 0.75 - i * 0.18), Vector3(0, 0.02 + i * 0.025, 0), cores[i])


func _perna(corpo: Transform3D, giro: float, z: float, cor: Color) -> void:
	var quadril := corpo * Transform3D(Basis(Vector3.BACK, giro), Vector3(0, 0.8, z))
	_peca(quadril, Vector3(0.16, 0.8, 0.15), Vector3(0, -0.4, 0), cor.darkened(0.45))


func _peca(onde: Transform3D, tamanho: Vector3, centro: Vector3, cor: Color) -> void:
	var numero := _usados[_malha]
	if numero >= MAXIMO:
		return
	_malha.set_instance_transform(numero, onde * Transform3D(Basis.from_scale(tamanho), centro))
	cor.a = _alfa
	_malha.set_instance_color(numero, cor)
	_usados[_malha] = numero + 1
