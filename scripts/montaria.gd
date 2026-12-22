class_name Montaria
extends Node3D
## Cavalo e cavaleiro de blocos cinzas. A frente é +X. Será trocado pelo modelo 3D final.

enum Carga { ESTANDARTE, LANCA }

const PELE := Color(0.72, 0.62, 0.55)

@export var cor_cavalo := Color(0.42, 0.38, 0.35)
@export var cor_roupa := Color(0.72, 0.74, 0.78)
@export var cor_cruz := Color(0.95, 0.95, 0.95)
@export var carga := Carga.LANCA

## Metros por segundo, para o galope.
var velocidade := 0.0
## 0 = estandarte apoiado, 1 = erguido no alto.
var erguido := 0.0
## 0 = de pé, 1 = caído.
var queda := 0.0
var piscar := false

var _corpo: Node3D
var _pescoco: Node3D
var _cavaleiro: Node3D
var _braco: Node3D
var _pano: Array[Node3D] = []
var _pernas: Array[Node3D] = []
var _canelas: Array[Node3D] = []
var _fase := 0.0
var _tempo := 0.0


func _ready() -> void:
	_montar()


func _process(delta: float) -> void:
	_tempo += delta
	var rapidez := absf(velocidade)
	var forca := clampf(rapidez / 7.0, 0.0, 1.0)
	_fase += rapidez * delta * 1.35
	_corpo.position.y = 1.15 + absf(sin(_fase)) * 0.13 * forca - 0.75 * queda
	_corpo.rotation.z = sin(_fase * 2.0 + 0.6) * 0.05 * forca
	_corpo.rotation.x = 1.35 * queda
	_pescoco.rotation.z = -0.65 + sin(_fase * 2.0) * 0.1 * forca + sin(_tempo * 1.3) * 0.03
	for i in 4:
		var atraso := 0.5 if i < 2 else 2.6
		var giro := sin(_fase * 2.0 + atraso + (i % 2) * 0.5)
		_pernas[i].rotation.z = giro * 0.65 * forca
		_canelas[i].rotation.z = -maxf(cos(_fase * 2.0 + atraso + (i % 2) * 0.5), 0.0) * 0.9 * forca
	_cavaleiro.rotation.z = -0.12 * forca
	if carga == Carga.ESTANDARTE:
		_braco.rotation.z = lerpf(-0.12, 0.12, erguido)
		_braco.position.y = 0.35 + 0.4 * erguido
		for i in _pano.size():
			_pano[i].position.y = 2.75 + sin(_tempo * 7.0 - i * 0.9) * 0.025 * (i + 1)
			_pano[i].rotation.y = sin(_tempo * 6.0 - i * 0.8) * 0.3
	visible = not piscar or fmod(_tempo, 0.14) < 0.09


func ponta() -> Vector3:
	return _braco.global_transform * Vector3(0, 3.2, 0)


func _montar() -> void:
	_corpo = _pivo(self, Vector3(0, 1.15, 0))
	_caixa(_corpo, Vector3(1.5, 0.62, 0.52), Vector3.ZERO, cor_cavalo)
	_caixa(_corpo, Vector3(0.12, 0.7, 0.12), Vector3(-0.8, -0.1, 0), cor_cavalo.darkened(0.5), 0.25)
	_pescoco = _pivo(_corpo, Vector3(0.62, 0.15, 0))
	_caixa(_pescoco, Vector3(0.34, 0.85, 0.28), Vector3(0, 0.4, 0), cor_cavalo)
	_caixa(_pescoco, Vector3(0.1, 0.85, 0.1), Vector3(-0.2, 0.45, 0), cor_cavalo.darkened(0.5))
	_caixa(_pescoco, Vector3(0.62, 0.26, 0.22), Vector3(0.2, 0.86, 0), cor_cavalo, 0.2)
	for i in 4:
		var lado := 0.17 if i % 2 == 0 else -0.17
		var perna := _pivo(_corpo, Vector3(0.6 if i < 2 else -0.6, -0.2, lado))
		_caixa(perna, Vector3(0.19, 0.52, 0.17), Vector3(0, -0.24, 0), cor_cavalo)
		var canela := _pivo(perna, Vector3(0, -0.46, 0))
		_caixa(canela, Vector3(0.13, 0.5, 0.13), Vector3(0, -0.24, 0), cor_cavalo.darkened(0.35))
		_pernas.append(perna)
		_canelas.append(canela)

	_cavaleiro = _pivo(_corpo, Vector3(-0.08, 0.36, 0))
	_caixa(_cavaleiro, Vector3(0.3, 0.62, 0.42), Vector3(0, 0.33, 0), cor_roupa)
	_caixa(_cavaleiro, Vector3(0.6, 0.1, 0.56), Vector3(0, 0, 0), Color(0.3, 0.2, 0.15))
	for lado: float in [-1.0, 1.0]:
		_caixa(_cavaleiro, Vector3(0.2, 0.75, 0.15), Vector3(0.12, -0.25, lado * 0.34), cor_roupa.darkened(0.2), 0.2)
		_caixa(_cavaleiro, Vector3(0.07, 0.42, 0.02), Vector3(0, 0.36, lado * 0.22), cor_cruz)
		_caixa(_cavaleiro, Vector3(0.24, 0.07, 0.02), Vector3(0, 0.42, lado * 0.22), cor_cruz)
	_caixa(_cavaleiro, Vector3(0.22, 0.26, 0.2), Vector3(0.02, 0.8, 0), PELE)
	if carga == Carga.ESTANDARTE:
		# Sem elmo, com o cabelo curto, para ser reconhecida no meio dos soldados.
		_caixa(_cavaleiro, Vector3(0.27, 0.16, 0.25), Vector3(-0.02, 0.91, 0), Color(0.15, 0.11, 0.09))
		_caixa(_cavaleiro, Vector3(0.1, 0.22, 0.25), Vector3(-0.12, 0.8, 0), Color(0.15, 0.11, 0.09))
	else:
		_caixa(_cavaleiro, Vector3(0.27, 0.2, 0.25), Vector3(0, 0.9, 0), cor_roupa.darkened(0.35))
	_braco = _pivo(_cavaleiro, Vector3(0.2, 0.35, 0.27))
	_caixa(_braco, Vector3(0.45, 0.13, 0.13), Vector3(-0.1, 0.08, -0.03), cor_roupa)
	if carga == Carga.ESTANDARTE:
		_montar_estandarte()
	else:
		_caixa(_braco, Vector3(3.1, 0.06, 0.06), Vector3(0.9, 0.08, 0), Color(0.45, 0.32, 0.2))


func _montar_estandarte() -> void:
	_caixa(_braco, Vector3(0.06, 3.7, 0.06), Vector3(0, 1.3, 0), Color(0.45, 0.32, 0.2))
	# Pano branco, mais estreito na ponta, que ondula para trás.
	for i in 6:
		var pedaco := _pivo(_braco, Vector3(-0.17 - i * 0.29, 2.75, 0))
		_caixa(pedaco, Vector3(0.31, 0.78 - i * 0.09, 0.03), Vector3.ZERO, Color(0.97, 0.96, 0.92), 0.0, true)
		if i in [1, 3]:
			_caixa(pedaco, Vector3(0.1, 0.1, 0.05), Vector3(0, 0.12, 0), Color(0.85, 0.68, 0.2), PI / 4.0)
			_caixa(pedaco, Vector3(0.1, 0.1, 0.05), Vector3(0, -0.12, 0), Color(0.85, 0.68, 0.2), PI / 4.0)
		_pano.append(pedaco)


func _pivo(pai: Node3D, posicao: Vector3) -> Node3D:
	var no := Node3D.new()
	no.position = posicao
	pai.add_child(no)
	return no


func _caixa(pai: Node3D, tamanho: Vector3, posicao: Vector3, cor: Color, giro := 0.0, brilha := false) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	if brilha:
		material.emission_enabled = true
		material.emission = cor
		material.emission_energy_multiplier = 0.35
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = posicao
	no.rotation.z = giro
	pai.add_child(no)
