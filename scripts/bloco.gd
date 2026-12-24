@tool
class_name Bloco
extends StaticBody3D
## Bloco cinza para montar fases. A posição do nó é o centro do TOPO do bloco.

@export var tamanho := Vector3(4, 1, 4):
	set(valor):
		tamanho = valor
		_atualizar()
@export var cor := Color(0.45, 0.46, 0.5):
	set(valor):
		cor = valor
		_atualizar()
## Desligado: vira só cenário de fundo, sem colisão.
@export var solido := true:
	set(valor):
		solido = valor
		_atualizar()
## Desligado: só a colisão, para quando um modelo pronto fica no lugar do bloco.
@export var aparece := true:
	set(valor):
		aparece = valor
		_atualizar()

var _malha: MeshInstance3D
var _colisao: CollisionShape3D


func _ready() -> void:
	_malha = MeshInstance3D.new()
	_malha.mesh = BoxMesh.new()
	_malha.material_override = StandardMaterial3D.new()
	add_child(_malha)
	_colisao = CollisionShape3D.new()
	_colisao.shape = BoxShape3D.new()
	add_child(_colisao)
	_atualizar()


func _atualizar() -> void:
	if _malha == null:
		return
	var centro := Vector3(0, -tamanho.y / 2.0, 0)
	(_malha.mesh as BoxMesh).size = tamanho
	(_malha.material_override as StandardMaterial3D).albedo_color = cor
	_malha.position = centro
	_malha.visible = aparece
	(_colisao.shape as BoxShape3D).size = tamanho
	_colisao.position = centro
	_colisao.disabled = not solido
