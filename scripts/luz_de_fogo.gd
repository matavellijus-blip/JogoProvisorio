class_name LuzDeFogo
extends OmniLight3D
## Luz que treme como a de uma fogueira, em volta da força posta no editor.

@export_range(0.0, 1.0) var tremor := 0.22

var _forca := 1.0
var _tempo := RandomNumberGenerator.new().randf() * 20.0


func _ready() -> void:
	_forca = light_energy


func _process(delta: float) -> void:
	_tempo += delta
	var onda := sin(_tempo * 9.1) * 0.4 + sin(_tempo * 15.7 + 1.0) * 0.3 + sin(_tempo * 4.3) * 0.3
	light_energy = _forca * (1.0 + tremor * onda)
