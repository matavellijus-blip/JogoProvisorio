class_name CirculoDeTempo
extends Control
## Um círculo que se fecha sobre alguém. O instante certo é quando ele encosta no anel de dentro.

const RAIO := 46.0
const LARGO := 210.0
const COR := Color(1.0, 0.92, 0.72)
const CERTO := Color(0.62, 0.95, 0.66)
const ERRADO := Color(0.9, 0.32, 0.26)

## Quem ele acompanha, no espaço do jogo.
var alvo := Callable()
var _quanto := 0.0
var _cor := COR
var _forca := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## "quanto" vai de 0 (aberto) a 1 (na hora).
func mostrar(quanto: float) -> void:
	if not visible or _cor != COR and quanto < 0.05:
		_cor = COR
	visible = true
	_forca = 1.0
	_quanto = quanto
	queue_redraw()


func responder(certo: bool) -> void:
	_cor = CERTO if certo else ERRADO
	queue_redraw()


func esconder() -> void:
	visible = false
	_cor = COR


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not alvo.is_valid():
		return
	var meio := camera.unproject_position(alvo.call()) * get_viewport_rect().size / Vector2(get_viewport().get_visible_rect().size)
	draw_arc(meio, RAIO, 0, TAU, 48, Color(_cor, 0.55), 5.0, true)
	var raio := lerpf(LARGO, RAIO, clampf(_quanto, 0.0, 1.0))
	draw_arc(meio, raio, 0, TAU, 64, Color(_cor, clampf(_quanto * 4.0, 0.0, 1.0)), 4.0, true)
