class_name TreinoLivre
extends CenaTreino
## Luta livre no pátio do treino: a mesma luta da aula, quantas vezes quiser.
## Abrir cenas/treino_livre.tscn e apertar F6. Segurar Enter recomeça.

const X_DA_LUTA := 20.0

var vitorias := 0
var leituras := 0


func _preparar() -> void:
	comecar_em = Parte.DEFESA
	super()
	recruta.estilo = estilo_da_luta
	recruta.leu_o_corte.connect(func() -> void: leituras += 1)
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
	santo.reaparecer(Vector3(X_DA_LUTA, 0.02, 0))
	_retorno = santo.global_position
	_lado.call("abrir", ABERTURA_DA_CAMERA[Parte.ESCUDO])
	_lado.call("centralizar")
	_cercar(14.0, 30.0)
	santo.travadas = []
	santo.golpes_de_situacao = true
	_barras.visible = true
	_lutando = true
	_comecar_luta()
	santo.dar_controle()


func _comecar_luta() -> void:
	recruta.reviver()
	recruta.boneco.deitado = 0.0
	recruta.global_position = Vector3(santo.global_position.x + (4.0 if santo.global_position.x < 24.0 else -4.0), 0.02, 0)
	recruta.reset_physics_interpolation()
	_acordar(recruta)


func _ao_vencer() -> void:
	vitorias += 1
	painel.esconder()
	await _esperar(3.0)
	santo.curar_tudo()
	_comecar_luta()
