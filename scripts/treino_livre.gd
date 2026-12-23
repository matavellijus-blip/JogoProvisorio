class_name TreinoLivre
extends CenaTreino
## Luta livre no pátio do treino, para experimentar o adversário que lê o corte repetido.
## Não faz parte da aula: abrir cenas/treino_livre.tscn e apertar F6. Segurar Enter recomeça.

const X_DA_LUTA := 20.0
const DICA_LUTA := {"en": "Beat him: cut, defend, shield", "pt": "Vença: corte, defesa, escudo"}
const DICA_LEU := {"en": "He read your cut. Defend, dodge or use the shield", "pt": "Ele leu o seu corte. Defenda, esquive ou use o escudo"}
const DICA_TONTO := {"en": "Dizzy! Shield strike, now!", "pt": "Tonto! Golpe de escudo, agora!"}

@export var estilo_do_adversario: EstiloInimigo

var vitorias := 0
var leituras := 0
var _aviso_ate := 0.0


func _preparar() -> void:
	comecar_em = Parte.DEFESA
	super()
	recruta.estilo = estilo_do_adversario
	recruta.leu_o_corte.connect(_ao_ser_lido)
	recruta.caiu.connect(_ao_vencer)


func pular() -> void:
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
	else:
		terminou.emit()


func _tocar_cenas() -> void:
	_ambiente("casa_manha", -20.0)
	_ambiente("casa_vento", -28.0)
	_clarear(0.4)
	_valente_junto = false
	santo.reaparecer(Vector3(X_DA_LUTA, 0.02, 0))
	_retorno = santo.global_position
	_lado.call("centralizar")
	_cercar(14.0, 30.0)
	santo.travadas = []
	_barras.visible = true
	_comecar_luta()
	santo.dar_controle()


func _process(delta: float) -> void:
	super(delta)
	if not recruta.vivo() or not santo.no_controle:
		return
	if recruta.tonto():
		painel.mostrar("sua_vez", "golpe_escudo", DICA_TONTO)
	elif _tempo < _aviso_ate:
		painel.mostrar("sua_vez", "defender", DICA_LEU)
	else:
		painel.mostrar("sua_vez", "atacar", DICA_LUTA)


func _comecar_luta() -> void:
	recruta.reviver()
	recruta.boneco.deitado = 0.0
	recruta.global_position = Vector3(santo.global_position.x + (4.0 if santo.global_position.x < 24.0 else -4.0), 0.02, 0)
	recruta.reset_physics_interpolation()
	_acordar(recruta)


func _ao_ser_lido() -> void:
	leituras += 1
	_aviso_ate = _tempo + 2.2


func _ao_vencer() -> void:
	vitorias += 1
	_aviso_ate = 0.0
	painel.esconder()
	await _esperar(3.0)
	santo.curar_tudo()
	_comecar_luta()
