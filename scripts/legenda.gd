class_name Legenda
extends CanvasLayer
## Legenda das cinemáticas: só texto embaixo da tela, sem foto nem balão.

const LETRAS_POR_SEGUNDO := 15.0
## Altura comum do texto. Uma fala mais longa cresce para cima, sem perder a última linha.
const ALTURA := 175.0

## Vale para todas as cenas: a escolha continua ao passar de uma para outra.
static var em_portugues := false

var _fala: Dictionary = {}

@onready var _texto: RichTextLabel = $Texto


func _ready() -> void:
	esconder()


## Cada fala tem "quem", "en" e "pt" ("quem_pt" se o nome também muda). O texto aceita [i]itálico[/i].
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


## "quem_pt" só existe quando o nome muda de um idioma para o outro.
static func nome_de(fala: Dictionary) -> String:
	return fala.get("quem_pt", fala["quem"]) if em_portugues else fala["quem"]


func _atualizar() -> void:
	if _fala.is_empty():
		return
	var texto: String = _fala["pt" if em_portugues else "en"]
	_texto.text = "[center][color=#c9b98a]%s[/color]\n%s[/center]" % [nome_de(_fala).to_upper(), texto]
	_texto.offset_top = _texto.offset_bottom - maxf(ALTURA, _texto.get_content_height())
