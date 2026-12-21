extends Node
## Autoload "Impacto": efeitos que dão peso aos golpes (congelar o tempo e tremer a câmera).

signal tremor_pedido(forca: float)

var _pedido_atual := 0


## Congela o jogo por uma fração de segundo no momento do golpe.
func congelar(duracao: float) -> void:
	_pedido_atual += 1
	var meu_pedido := _pedido_atual
	Engine.time_scale = 0.05
	await get_tree().create_timer(duracao, true, false, true).timeout
	# Só o pedido mais recente devolve o tempo ao normal.
	if meu_pedido == _pedido_atual:
		Engine.time_scale = 1.0


func tremer(forca: float) -> void:
	tremor_pedido.emit(forca)
