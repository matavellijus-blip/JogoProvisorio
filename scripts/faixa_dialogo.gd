class_name FaixaDialogo
extends CanvasLayer
## Conversa durante o jogo: faixa embaixo da tela, com a foto de quem fala e o texto passando.
## A foto é o próprio modelo 3D, filmado em um estúdio à parte, então mexe a boca e muda de humor.

const LETRAS_POR_SEGUNDO := 34.0
## Com voz, o texto termina de aparecer neste ponto da fala: um pouco à frente, para dar tempo de ler a tradução.
const PONTO_FINAL := 0.7

var _fala: Dictionary = {}
var _retratos: Dictionary[Boneco, Boneco] = {}
var _original: Boneco
var _ritmo := LETRAS_POR_SEGUNDO

@onready var _faixa: Control = $Faixa
@onready var _nome: Label = $Faixa/Nome
@onready var _texto: RichTextLabel = $Faixa/Texto
@onready var _estudio: SubViewport = $Faixa/Foto/Estudio


func _ready() -> void:
	esconder()


func _process(delta: float) -> void:
	if _original == null:
		return
	_retratos[_original].falando = _original.falando
	_retratos[_original].humor = _original.humor
	if _texto.visible_characters >= 0:
		var total := _texto.get_total_character_count()
		_texto.visible_ratio = minf(_texto.visible_ratio + _ritmo * delta / maxf(total, 1.0), 1.0)


## Cada fala tem "quem", "en" e "pt", como na Legenda.
func mostrar(quem: Boneco, fala: Dictionary) -> void:
	_original = quem
	_fala = fala
	if not _retratos.has(quem):
		_retratos[quem] = _fotografar(quem)
	for pessoa in _retratos:
		_retratos[pessoa].visible = pessoa == quem
	_escrever()
	var cena := owner.scene_file_path.get_file().get_basename()
	var voz := Vozes.duracao(fala, cena)
	_ritmo = LETRAS_POR_SEGUNDO if voz <= 0.0 else minf(LETRAS_POR_SEGUNDO, _texto.get_total_character_count() / (voz * PONTO_FINAL))
	Vozes.dizer(fala, cena)
	_texto.visible_ratio = 0.0
	_faixa.visible = true
	_estudio.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func esconder() -> void:
	if not _fala.is_empty():
		Vozes.calar()
	_original = null
	_fala = {}
	_faixa.visible = false
	_estudio.render_target_update_mode = SubViewport.UPDATE_DISABLED


func aberta() -> bool:
	return _faixa.visible


## Reescreve a fala aberta, depois que a Legenda troca o idioma.
func atualizar_idioma() -> void:
	if not _fala.is_empty():
		_escrever()


func _escrever() -> void:
	_nome.text = Legenda.nome_de(_fala).to_upper()
	_texto.text = String(_fala["pt" if Legenda.em_portugues else "en"]).replace("\n", " ")


## Uma cópia da pessoa, com a cabeça sempre na mesma altura do quadro.
func _fotografar(quem: Boneco) -> Boneco:
	var copia := quem.copiar()
	copia.position.y = -0.92 * quem.altura
	copia.rotation_degrees.y = 180.0 - 18.0
	_estudio.add_child(copia)
	return copia
