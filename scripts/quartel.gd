@tool
class_name Quartel
extends Node3D
## Quartel dos pretorianos: o chão onde se pisa e os materiais gastos das paredes.
## As peças ficam soltas em cenas/quartel.tscn, para mudar no editor. Os modelos saem de ferramentas/construir_quartel.py.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.

const ESQUERDA := -14.0
const DIREITA := 66.0
const X_DO_POSTE := 15.0
const X_DO_PORTAO := 54.0
const ALTAR := Vector3(45.0, 0, -7.6)
const MATERIAIS := "res://arte/materiais/quartel/%s.tres"
## Materiais dos modelos que recebem desgaste. Os outros ficam como vieram.
const COM_DESGASTE: Array[String] = [
	"tijolo_velho", "tijolo_novo", "arco_de_tijolo", "reboco", "vermelho", "telha", "marmore", "travertino", "viga", "porta_velha"]


func _ready() -> void:
	for peca: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_gastar(peca)


func _gastar(peca: MeshInstance3D) -> void:
	if peca.mesh == null:
		return
	for i in peca.mesh.get_surface_count():
		var material := peca.mesh.surface_get_material(i)
		if material != null and material.resource_name in COM_DESGASTE:
			peca.set_surface_override_material(i, load(MATERIAIS % material.resource_name))
		elif material != null and peca.name == &"pano":
			peca.set_surface_override_material(i, load(MATERIAIS % "estandarte"))
