class_name ControlesCinematica
extends Node
## Teclas de qualquer cinemática: segurar para pular, trocar o idioma da legenda e recomeçar.
## Funciona mesmo com o jogo pausado (process_mode = Always), para o R valer na tela de fim.

signal pulou
signal trocou_idioma

const SEGURAR_PARA_PULAR := 0.8

var _segurando := false
var _tempo := 0.0


func _process(delta: float) -> void:
	_tempo = _tempo + delta if _segurando else 0.0
	if _tempo >= SEGURAR_PARA_PULAR:
		_segurando = false
		pulou.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("recomecar"):
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif evento is InputEventKey and not evento.is_echo():
		var tecla := evento as InputEventKey
		if tecla.physical_keycode == KEY_ENTER:
			_segurando = tecla.pressed
		elif tecla.physical_keycode == KEY_T and tecla.pressed:
			trocou_idioma.emit()
	elif evento is InputEventJoypadButton:
		var botao := evento as InputEventJoypadButton
		if botao.button_index == JOY_BUTTON_START:
			_segurando = botao.pressed
		elif botao.button_index == JOY_BUTTON_Y and botao.pressed:
			trocou_idioma.emit()
