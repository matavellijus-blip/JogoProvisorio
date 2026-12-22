class_name PainelDeBotao
extends CanvasLayer
## Mostra o botão da lição no alto da tela. "Observe" na demonstração, "Sua vez" na prática.

const FASES := {
	"observe": {"en": "WATCH", "pt": "OBSERVE"},
	"sua_vez": {"en": "YOUR TURN", "pt": "SUA VEZ"},
	"": {"en": "", "pt": ""},
}
const CONTROLE := {
	"atacar": "X", "defender": "LB", "esquivar": "B", "golpe_escudo": "RT", "baixo": "LS", "direita": "LS"}
const TECLADO := {
	"atacar": "J", "defender": "L", "esquivar": "K", "golpe_escudo": "I", "baixo": "S+D", "direita": "D"}
const MOUSE := {
	"atacar": {"en": "or left click", "pt": "ou clique esquerdo"},
	"defender": {"en": "or right click", "pt": "ou clique direito"},
	"esquivar": {"en": "or Shift", "pt": "ou Shift"},
	"golpe_escudo": {"en": "or F", "pt": "ou F"},
}
const COR_OBSERVE := Color(0.72, 0.76, 0.84)
const COR_SUA_VEZ := Color(1.0, 0.84, 0.42)

var _fase := ""
var _acao := ""
var _dica: Dictionary = {}
var _contagem := ""
var _no_controle := false

@onready var _caixa: Control = $Caixa
@onready var _texto_fase: Label = $Caixa/Fase
@onready var _tecla: Label = $Caixa/Tecla
@onready var _ou: Label = $Caixa/Ou
@onready var _texto: Label = $Caixa/Texto
@onready var _conta: Label = $Caixa/Conta


func _ready() -> void:
	esconder()


func _input(evento: InputEvent) -> void:
	var antes := _no_controle
	if evento is InputEventJoypadButton or evento is InputEventJoypadMotion and absf((evento as InputEventJoypadMotion).axis_value) > 0.5:
		_no_controle = true
	elif evento is InputEventKey or evento is InputEventMouseButton:
		_no_controle = false
	if antes != _no_controle:
		atualizar()


func mostrar(fase: String, acao: String, dica: Dictionary, contagem := "") -> void:
	_fase = fase
	_acao = acao
	_dica = dica
	_contagem = contagem
	_caixa.visible = true
	atualizar()


func contar(feitos: int, total: int) -> void:
	_contagem = "%d / %d" % [feitos, total]
	atualizar()


func esconder() -> void:
	_dica = {}
	_caixa.visible = false


func aberto() -> bool:
	return _caixa.visible


## Pisca quando o jogador acerta (verde) ou erra (vermelho).
func piscar(certo: bool) -> void:
	_caixa.modulate = Color(0.55, 1.0, 0.6) if certo else Color(1.0, 0.45, 0.4)
	create_tween().tween_property(_caixa, "modulate", Color.WHITE, 0.6)


func atualizar() -> void:
	if _dica.is_empty():
		return
	var idioma := "pt" if Legenda.em_portugues else "en"
	_texto_fase.text = FASES[_fase][idioma]
	_texto_fase.modulate = COR_OBSERVE if _fase == "observe" else COR_SUA_VEZ
	_tecla.visible = _acao != ""
	_tecla.text = (CONTROLE if _no_controle else TECLADO).get(_acao, "")
	_ou.text = "" if _no_controle or not MOUSE.has(_acao) else MOUSE[_acao][idioma]
	_texto.text = _dica[idioma]
	_conta.text = _contagem
