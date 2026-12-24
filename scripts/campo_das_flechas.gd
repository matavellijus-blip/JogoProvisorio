@tool
class_name CampoDasFlechas
extends RomaEmBlocos
## O campo aberto da cena S6, no fim da tarde: capim baixo, céu enorme, uma estaca simples e nenhum abrigo.
## O sol fica atrás da estaca, para a sombra dela cair na direção da câmera.

const ALTO_DA_ESTACA := 2.5
const CAPIM := Color(0.42, 0.41, 0.2)
const TERRA := Color(0.42, 0.34, 0.24)

## Até onde o campo vai para a esquerda. Na cena S7 ele divide o lugar com a casa de Irene.
@export var esquerda := -200.0
@export var tufos := 9500


func _ready() -> void:
	_da_casa = {CAPIM: "capim_seco", TERRA: "chao_batido"}
	comecar()
	_terreno()
	laje(circulo(Vector2(0, 2.2), 4.6, 0, 360, 40), -0.2, 0.006, TERRA)
	peca("estaca", Transform3D.IDENTITY)
	_capim()
	_horizonte()
	terminar()


## O chão é plano até onde a cena acontece e, mais longe, sobe em ondas até virar colina.
static func altura_em(x: float, z: float) -> float:
	var longe := smoothstep(20.0, 95.0, Vector2(x, z).length())
	var onda := 1.0 + 0.6 * sin(x * 0.043 + 1.0) * cos(z * 0.051) + 0.4 * sin(x * 0.11 - z * 0.07)
	var colina := smoothstep(-70.0, -190.0, z) * (7.0 + 5.0 * sin(x * 0.027 + 0.8) + 2.5 * sin(x * 0.071))
	return longe * onda * 1.6 + colina


func _terreno() -> void:
	const PASSO := 4.0
	var forma := BoxShape3D.new()
	var ate_onde := maxf(esquerda, -90.0)
	forma.size = Vector3(90.0 - ate_onde, 0.6, 130)
	colisao(forma, Transform3D(Basis.IDENTITY, Vector3((90.0 + ate_onde) / 2.0, -0.3, -25)))
	var chao_dele := SurfaceTool.new()
	chao_dele.begin(Mesh.PRIMITIVE_TRIANGLES)
	chao_dele.set_smooth_group(0)
	for i in 100:
		for j in 66:
			var x := -200.0 + PASSO * i
			var z := -218.0 + PASSO * j
			if x < esquerda:
				continue
			for canto: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var onde := Vector2(x, z) + canto * PASSO
				chao_dele.add_vertex(Vector3(onde.x, altura_em(onde.x, onde.y), onde.y))
	chao_dele.index()
	chao_dele.generate_normals()
	malha(chao_dele.commit(), Transform3D.IDENTITY, CAPIM)


## Baixo perto da estaca, para não esconder a sombra, e mais alto em volta. Ninguém fica de pé dentro do capim alto.
func _capim() -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 61
	for i in tufos:
		var raio := 3.9 + 46.0 * pow(sorte.randf(), 1.5)
		var giro := sorte.randf() * TAU
		var x := cos(giro) * raio
		var z := 2.2 + sin(giro) * raio
		if z > 20.0 or x < esquerda:
			continue
		var tamanho := sorte.randf_range(0.6, 1.25) * lerpf(0.35, 1.0, smoothstep(3.9, 7.0, raio))
		var alto := raio > 14.0 and sorte.randf() < 0.3
		peca("tufo_alto" if alto else "tufo_de_capim", Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3(1.3, 1, 1.3) * tamanho), Vector3(x, altura_em(x, z) - 0.01, z)), {}, false)


## Pinheiros, ciprestes e um aqueduto, tão longe que nada disso serve de abrigo.
func _horizonte() -> void:
	# De tão longe, as folhas da copa sumiriam: aqui elas ficam mais cheias.
	var copa: Material = (_malhas_de("res://arte/modelos/cenario/quartel/pinheiro.gltf", {})[0][0] as ArrayMesh).surface_get_material(1).duplicate()
	copa.set("alpha_scissor_threshold", 0.06)
	for arvore: Array in [["pinheiro", -58, -74, 1.0], ["pinheiro", -49, -82, 1.15], ["cipreste", -66, -78, 1.0], ["cipreste", -38, -92, 1.1], ["cipreste", -35, -94, 0.9],
			["pinheiro", 47, -76, 1.1], ["cipreste", 56, -72, 1.0], ["cipreste", 59, -74, 1.2], ["pinheiro", 74, -88, 1.2], ["pinheiro", 22, -118, 1.1], ["pinheiro", -14, -126, 1.2], ["cipreste", 30, -116, 1.1]]:
		if arvore[1] > esquerda:
			coisa("cenario/quartel/" + arvore[0], Vector3(arvore[1], altura_em(arvore[1], arvore[2]) - 0.3, arvore[2]), arvore[1], arvore[3], {"pinheiro": copa})
	# Moitas nas colinas.
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 17
	for i in 420:
		var x := sorte.randf_range(-150, 150)
		var z := sorte.randf_range(-170, -46)
		if x > esquerda:
			peca("tufo_alto", Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3(9, 2.2, 9) * sorte.randf_range(0.7, 2.0)), Vector3(x, altura_em(x, z) - 0.1, z)), {"capim": "moita"}, false)
	for i in 34:
		var x := -152.0 + 8.9 * i
		if x < esquerda:
			continue
		var z := -178.0 + 0.16 * x
		peca("arco_do_aqueduto", Transform3D(Basis(Vector3.UP, -0.16), Vector3(x, 3.0, z)), {}, false)
