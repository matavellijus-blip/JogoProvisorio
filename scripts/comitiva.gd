class_name Comitiva
extends Node3D
## O grupo que o santo conduz. Cada um pisa onde ele pisou, a alguns passos de distância, então sobe a escada
## de mão e os degraus sozinho. Ninguém anda diante de um guarda que esteja olhando.

## Todos alcançaram o santo depois de um chamado.
signal chegaram

## Distância entre os pontos guardados do caminho.
const PEGADA := 0.15
const DO_PRIMEIRO := 1.5
const ENTRE_ELES := 0.62

@export var santo: Santo

var gente: Array[Cidadao] = []
var velocidade := 2.6
## Parados, esperam o chamado. A cena também os para durante as lutas.
var seguindo := false
## Com guardas por perto, andam abaixados.
var abaixados := false
## Recebe o ponto para onde alguém vai pisar; devolve se dá para ir.
var pode_pisar := Callable()

var _caminho: Array[Vector2] = []
var _onde: Array[float] = []
var _linhas: Array[float] = []
var _chamados := false


## Entra no fim da fila. "linha" é a distância da linha do santo, para o lado da parede.
func juntar(quem: Cidadao, linha: float) -> void:
	if _caminho.is_empty():
		_caminho.append(Vector2(quem.global_position.x, quem.global_position.y))
	gente.append(quem)
	_linhas.append(linha)
	_onde.append(0.0)


## Põe todos atrás do santo, sem andar.
func arrumar(direcao := 1.0) -> void:
	_caminho.clear()
	var fim := Vector2(santo.global_position.x, santo.global_position.y)
	var comprido := DO_PRIMEIRO + ENTRE_ELES * gente.size()
	for i in ceili(comprido / PEGADA) + 1:
		_caminho.append(fim - Vector2(direcao * (comprido - i * PEGADA), 0))
	for i in gente.size():
		_onde[i] = _alvo(i)
		_por(i)
		gente[i].rotation.y = -PI / 2 * direcao


func chamar() -> void:
	_chamados = true
	seguindo = true


func parar() -> void:
	seguindo = false
	_chamados = false


func juntos() -> bool:
	for i in gente.size():
		if _alvo(i) - _onde[i] > 0.7:
			return false
	return true


func _alvo(i: int) -> float:
	return maxf((_caminho.size() - 1) * PEGADA - DO_PRIMEIRO - ENTRE_ELES * i, 0.0)


func _physics_process(delta: float) -> void:
	if gente.is_empty():
		return
	_marcar_o_caminho()
	for i in gente.size():
		var agachar := 0.75 if abaixados else 0.0
		gente[i].agachado = move_toward(gente[i].agachado, agachar, 3.0 * delta)
		if seguindo:
			_andar(i, delta)
	if _chamados and juntos():
		_chamados = false
		chegaram.emit()


func _marcar_o_caminho() -> void:
	var aqui := Vector2(santo.global_position.x, santo.global_position.y)
	if santo.estado in [Santo.Estado.MORTO] or _caminho.is_empty():
		return
	while _caminho[-1].distance_to(aqui) >= PEGADA:
		if _voltou_por_cima(aqui):
			return
		_caminho.append(_caminho[-1].move_toward(aqui, PEGADA))


## Quem volta sobre os próprios passos apaga a volta, para a fila não andar em círculo.
func _voltou_por_cima(aqui: Vector2) -> bool:
	for i in range(_caminho.size() - 2, maxi(_caminho.size() - 160, 0), -1):
		if _caminho[i].distance_to(aqui) < PEGADA * 0.9:
			_caminho.resize(i + 1)
			for k in _onde.size():
				_onde[k] = minf(_onde[k], i * PEGADA)
			return true
	return false


func _andar(i: int, delta: float) -> void:
	var falta := _alvo(i) - _onde[i]
	if falta < 0.05:
		return
	var passo := minf(velocidade * clampf(falta * 1.4, 0.3, 1.0) * delta, falta)
	var adiante := _ponto_em(_onde[i] + passo + 0.25)
	if pode_pisar.is_valid() and not pode_pisar.call(Vector3(adiante.x, adiante.y, 0)):
		return
	var antes := gente[i].position
	_onde[i] += passo
	_por(i)
	var andado := gente[i].position - antes
	if absf(andado.x) > 0.002:
		gente[i].rotation.y = lerp_angle(gente[i].rotation.y, atan2(-andado.x, -andado.z), minf(9.0 * delta, 1.0))


func _por(i: int) -> void:
	var ponto := _ponto_em(_onde[i])
	gente[i].global_position = Vector3(ponto.x, ponto.y, move_toward(gente[i].global_position.z, _linhas[i], 0.06))


func _ponto_em(metros: float) -> Vector2:
	var casa := clampf(metros / PEGADA, 0.0, _caminho.size() - 1.0)
	var antes := int(casa)
	return _caminho[antes].lerp(_caminho[mini(antes + 1, _caminho.size() - 1)], casa - antes)
