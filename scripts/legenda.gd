class_name Legenda
extends CanvasLayer
## Legenda das cinemáticas: só texto embaixo da tela, sem foto nem balão.

const LETRAS_POR_SEGUNDO := 15.0
## Altura comum do texto. Uma fala mais longa cresce para cima, sem perder a última linha.
const ALTURA := 175.0
## Com voz, a legenda pode passar mais depressa do que na leitura em silêncio, mas não mais do que isto.
const LEITURA_COM_VOZ := 0.7

## Vale para todas as cenas: a escolha continua ao passar de uma para outra.
static var em_portugues := false

var _fala: Dictionary = {}

@onready var _texto: RichTextLabel = $Texto


func _ready() -> void:
	esconder()


## Cada fala tem "quem", "en" e "pt" ("quem_pt" se o nome também muda). O texto aceita [i]itálico[/i].
## A voz dela, se já existir, começa junto.
func mostrar(fala: Dictionary) -> void:
	_fala = fala
	Vozes.dizer(fala, _cena())
	_atualizar()


func esconder() -> void:
	if not _fala.is_empty():
		Vozes.calar()
	_fala = {}
	_texto.text = ""


func _exit_tree() -> void:
	esconder()


func trocar_idioma() -> void:
	em_portugues = not em_portugues
	_atualizar()


## Quanto a fala fica no ar: o tempo da voz ou, sem ela, o de leitura.
## Uma voz muito rápida não some com a legenda antes de dar para ler.
func duracao(fala: Dictionary) -> float:
	var voz := Vozes.duracao(fala, _cena())
	return tempo_de_leitura(fala) if voz <= 0.0 else maxf(voz + Vozes.RESPIRO, tempo_de_leitura(fala) * LEITURA_COM_VOZ)


## Usa sempre o inglês, para o ritmo não mudar com o idioma.
static func tempo_de_leitura(fala: Dictionary) -> float:
	return maxf(String(fala["en"]).length() / LETRAS_POR_SEGUNDO + 0.5, 1.5)


## Um gesto marcado para o segundo tal da leitura cai no mesmo ponto da frase, por mais que a voz demore.
func momento(fala: Dictionary, segundo: float) -> float:
	return segundo * duracao(fala) / tempo_de_leitura(fala)


## O nome da cena, que é também o da pasta das vozes dela.
func _cena() -> String:
	return "" if owner == null else owner.scene_file_path.get_file().get_basename()


## "quem_pt" só existe quando o nome muda de um idioma para o outro.
static func nome_de(fala: Dictionary) -> String:
	return fala.get("quem_pt", fala["quem"]) if em_portugues else fala["quem"]


func _atualizar() -> void:
	if _fala.is_empty():
		return
	var texto: String = _fala["pt" if em_portugues else "en"]
	_texto.text = "[center][color=#c9b98a]%s[/color]\n%s[/center]" % [nome_de(_fala).to_upper(), texto]
	_texto.offset_top = _texto.offset_bottom - maxf(ALTURA, _texto.get_content_height())
