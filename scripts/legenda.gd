class_name Legenda
extends CanvasLayer
## Legenda das cinemáticas: só texto embaixo da tela, sem foto nem balão.

const LETRAS_POR_SEGUNDO := 15.0

var em_portugues := false

var _fala: Dictionary = {}

@onready var _texto: RichTextLabel = $Texto


func _ready() -> void:
	esconder()


## Cada fala tem "quem", "en" e "pt". O texto aceita [i]itálico[/i].
func mostrar(fala: Dictionary) -> void:
	_fala = fala
	_atualizar()


func esconder() -> void:
	_fala = {}
	_texto.text = ""


func trocar_idioma() -> void:
	em_portugues = not em_portugues
	_atualizar()


## Tempo de leitura. Usa sempre o inglês, para o ritmo não mudar com o idioma.
func duracao(fala: Dictionary) -> float:
	return maxf(String(fala["en"]).length() / LETRAS_POR_SEGUNDO + 0.5, 1.5)


func _atualizar() -> void:
	if _fala.is_empty():
		return
	var texto: String = _fala["pt" if em_portugues else "en"]
	_texto.text = "[center][color=#c9b98a]%s[/color]\n%s[/center]" % [String(_fala["quem"]).to_upper(), texto]
