@tool
class_name Monte
extends MultiMeshInstance3D
## Várias peças iguais empilhadas: frutas em um caixote, pães no balcão. Uma só chamada de desenho para todas.
## Zero no meio de baixo da pilha.

@export var peca: PackedScene:
	set(valor):
		peca = valor
		_refazer()
@export var fileiras := Vector3i(4, 2, 3):
	set(valor):
		fileiras = valor
		_refazer()
## Distância entre as peças.
@export var passo := Vector3(0.08, 0.06, 0.08):
	set(valor):
		passo = valor
		_refazer()
@export var escala := 1.0:
	set(valor):
		escala = valor
		_refazer()
## 0 = todas de pé; 1 = viradas para qualquer lado.
@export_range(0.0, 1.0) var tombadas := 1.0:
	set(valor):
		tombadas = valor
		_refazer()
## Peças que faltam, como se já tivessem sido vendidas.
@export_range(0.0, 1.0) var vendidas := 0.0:
	set(valor):
		vendidas = valor
		_refazer()
@export var sorteio := 1:
	set(valor):
		sorteio = valor
		_refazer()


func _ready() -> void:
	_refazer()


func _refazer() -> void:
	if not is_inside_tree() or peca == null:
		return
	var modelo := peca.instantiate()
	var malhas: Array[Node] = modelo.find_children("*", "MeshInstance3D", true, false)
	if modelo is MeshInstance3D:
		malhas.append(modelo)
	var origem: MeshInstance3D = malhas[0]
	Mercado.gastar(modelo)
	var malha := origem.mesh
	var troca := origem.get_surface_override_material(0)
	modelo.free()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = sorteio
	var lugares: Array[Transform3D] = []
	for y in fileiras.y:
		# Cada camada de cima é uma peça menor e fica nos vãos da de baixo.
		var na_camada := Vector2i(maxi(fileiras.x - y, 1), maxi(fileiras.z - y, 1))
		for i in na_camada.x:
			for k in na_camada.y:
				if y == fileiras.y - 1 and sorte.randf() < vendidas:
					continue
				var onde := Vector3(i - (na_camada.x - 1) / 2.0, y, k - (na_camada.y - 1) / 2.0) * passo
				onde += Vector3(sorte.randf_range(-0.12, 0.12) * passo.x, sorte.randf_range(-0.05, 0.05) * passo.y * tombadas, sorte.randf_range(-0.12, 0.12) * passo.z)
				var giro := Basis(Vector3.UP, sorte.randf() * TAU)
				giro = Basis.from_euler(Vector3(sorte.randf_range(-1, 1), 0, sorte.randf_range(-1, 1)) * 1.2 * tombadas) * giro
				lugares.append(Transform3D(giro.scaled(Vector3.ONE * escala * sorte.randf_range(0.92, 1.07)), onde))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = malha
	multimesh.instance_count = lugares.size()
	for i in lugares.size():
		multimesh.set_instance_transform(i, lugares[i])
	material_override = troca if malha.get_surface_count() == 1 else null
