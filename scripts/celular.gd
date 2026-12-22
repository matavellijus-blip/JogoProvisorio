class_name Celular
extends Node3D
## O celular de Raphael. Deitado com a tela para cima; o alto da tela é -Z.

const TAMANHO := Vector3(0.086, 0.009, 0.17)
const AVISO := {
	"en": ["Dad", "1 new message"],
	"pt": ["Pai", "1 nova mensagem"],
}

var virado := false

var _tremor := 0.0
var _corpo: Node3D
var _tela: Node3D
var _nome: Label3D
var _texto: Label3D


func _ready() -> void:
	_corpo = Node3D.new()
	add_child(_corpo)
	_placa(_corpo, TAMANHO, 0.0, Color(0.07, 0.07, 0.08), false)
	_tela = Node3D.new()
	_corpo.add_child(_tela)
	var frente := TAMANHO.y / 2.0
	_placa(_tela, Vector3(0.08, 0.001, 0.16), frente, Color(0.13, 0.17, 0.26), true)
	_placa(_tela, Vector3(0.076, 0.001, 0.046), frente + 0.001, Color(0.9, 0.91, 0.93), true)
	_nome = _letra(-0.009, 44)
	_texto = _letra(0.008, 32)
	mudar_idioma(false)
	_tela.visible = false


func _process(_delta: float) -> void:
	_corpo.position.x = randf_range(-1.0, 1.0) * 0.0015 * _tremor
	_corpo.rotation.y = randf_range(-1.0, 1.0) * 0.02 * _tremor


func mudar_idioma(portugues: bool) -> void:
	var aviso: Array = AVISO["pt" if portugues else "en"]
	_nome.text = aviso[0]
	_texto.text = aviso[1]


## A tela acende e o aparelho treme duas vezes, junto com o som.
func vibrar() -> void:
	_tela.visible = true
	var tremer := create_tween()
	for i in 2:
		tremer.tween_property(self, "_tremor", 1.0, 0.03)
		tremer.tween_interval(0.37)
		tremer.tween_property(self, "_tremor", 0.0, 0.05)
		tremer.tween_interval(0.17)
	await tremer.finished


## Vira a tela para baixo, sem abrir a mensagem.
func virar(duracao := 0.6) -> void:
	virado = true
	var girar := create_tween().set_trans(Tween.TRANS_SINE)
	girar.tween_property(_corpo, "rotation:z", PI, duracao)
	girar.parallel().tween_method(
		func(t: float) -> void: _corpo.position.y = sin(t * PI) * 0.05, 0.0, 1.0, duracao)
	await girar.finished
	_tela.visible = false


func _placa(pai: Node3D, tamanho: Vector3, altura: float, cor: Color, acesa: bool) -> void:
	var forma := BoxMesh.new()
	forma.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	if acesa:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	forma.material = material
	var no := MeshInstance3D.new()
	no.mesh = forma
	no.position.y = altura
	pai.add_child(no)


func _letra(z: float, tamanho: int) -> Label3D:
	var letra := Label3D.new()
	letra.font_size = tamanho
	letra.pixel_size = 0.00028
	letra.outline_size = 0
	letra.modulate = Color(0.08, 0.09, 0.12)
	letra.position = Vector3(0, TAMANHO.y / 2.0 + 0.0025, z)
	letra.rotation.x = -PI / 2.0
	_tela.add_child(letra)
	return letra
