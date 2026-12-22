class_name Interacoes
extends Node
## Escolhe com o que o santo pode mexer agora (a Interacao ativa mais próxima) e lê o botão.

## Até esta distância, o ponto dourado mostra que há algo ali.
const VISTA := 7.0

@export var santo: Santo

## Durante uma conversa, nada mais pode ser usado.
var pausado := false
## Com as mãos ocupadas, só estas podem ser usadas. Vazio: todas.
var so_estas: Array[Interacao] = []
var perto: Interacao


func _process(delta: float) -> void:
	var livre := not pausado and santo.no_controle and santo.estado == Santo.Estado.NORMAL and santo.is_on_floor()
	var onde := santo.global_position
	var melhor: Interacao = null
	var candidatas := get_tree().get_nodes_in_group("interacoes")
	for item: Interacao in candidatas:
		if livre and _permitida(item) and item.alcanca(onde) and (melhor == null or item.distancia(onde) < melhor.distancia(onde)):
			melhor = item
	if perto != melhor and is_instance_valid(perto):
		perto.progresso = 0.0
	perto = melhor
	for item: Interacao in candidatas:
		if item == perto:
			item.destacar()
		elif livre and _permitida(item) and item.distancia(onde) < VISTA:
			item.insinuar()
		else:
			item.esconder()
	if perto != null and perto.segurar > 0.0:
		_segurar(delta)


func _permitida(item: Interacao) -> bool:
	return item.ativa and (so_estas.is_empty() or item in so_estas)


func _segurar(delta: float) -> void:
	if not Input.is_action_pressed("interagir") or absf(santo.velocity.x) > 0.2:
		perto.progresso = 0.0
		return
	perto.progresso += delta / perto.segurar
	if perto.progresso >= 1.0:
		_usar()


func _unhandled_input(evento: InputEvent) -> void:
	if perto == null or perto.segurar > 0.0 or perto.acao != "interagir":
		return
	if evento.is_action_pressed("interagir") and not evento.is_echo():
		get_viewport().set_input_as_handled()
		_usar()


func _usar() -> void:
	var usada := perto
	perto = null
	usada.progresso = 0.0
	usada.esconder()
	usada.usada.emit()
