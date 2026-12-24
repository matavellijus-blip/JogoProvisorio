class_name Investida
extends Node
## Um soldado que corre para barrar Sebastião. Ele chega, dá o último passo e golpeia. No instante em que o pé da
## frente pisa, a rasteira tira o apoio dele. Caído, só fica no chão se ouvir a ordem a tempo.

signal bateu
signal caiu
signal ficou
signal levantou

enum Estado { ESPERA, CORRE, PASSO, RECUA, CAIDO, FICA, LEVANTA }

## Distância em que o último passo começa e em que o pé pisa.
const COMECO_DO_PASSO := 2.2
const FIM_DO_PASSO := 1.0
## Depois de pisar, a lâmina ainda leva este tempo para descer.
const ATE_O_GOLPE := 0.26
const CAIDO_POR := 2.7
const LONGE := 5.2

var corpo: Cidadao
var santo: Santo
var estado := Estado.ESPERA
## Segundos antes de ele começar a correr.
var espera := 0.0
var velocidade := 4.4
var duracao_do_passo := 0.5
## De que lado ele vem: 1 é da direita.
var lado := 1.0

var _tempo := 0.0
var _de := 0.0


func _ready() -> void:
	corpo.empunhando = 1.0
	corpo.angulo_arma = 40.0


## Quanto falta para o pé pisar. Negativo quando já pisou; INF fora do passo.
func falta() -> float:
	return duracao_do_passo - _tempo if estado == Estado.PASSO else INF


## A ponta do pé da frente, onde o círculo se fecha.
func pe() -> Vector3:
	var x := santo.global_position.x + lado * (FIM_DO_PASSO - 0.25)
	return Vector3(x, Palatino.altura_em(x) + 0.12, 0)


func cair() -> void:
	_mudar(Estado.CAIDO)
	corpo.posar_para({"deitado": 1.0, "empunhando": 0.0, "investida": 0.0, "inclinacao": 0.0}, 0.32)
	corpo.position.x += lado * 0.45
	caiu.emit()


func ficar() -> void:
	_mudar(Estado.FICA)
	ficou.emit()


## Empurrado para longe pela luz, ou depois de acertar o golpe.
func recuar() -> void:
	if estado in [Estado.CORRE, Estado.PASSO]:
		_mudar(Estado.RECUA)
		corpo.posar_para({"angulo_arma": 40.0, "investida": 0.0, "inclinacao": 8.0}, 0.3)


func _mudar(novo: Estado) -> void:
	estado = novo
	_tempo = 0.0
	_de = corpo.position.x


func _process(delta: float) -> void:
	_tempo += delta
	var distancia := absf(corpo.position.x - santo.global_position.x)
	match estado:
		Estado.ESPERA:
			if _tempo >= espera:
				corpo.visible = true
				_mudar(Estado.CORRE)
		Estado.CORRE:
			corpo.position.x -= lado * velocidade * delta
			if distancia <= COMECO_DO_PASSO:
				_mudar(Estado.PASSO)
				corpo.posar_para({"angulo_arma": 150.0, "investida": 1.0, "inclinacao": -8.0}, duracao_do_passo * 0.85)
		Estado.PASSO:
			var alvo := santo.global_position.x + lado * FIM_DO_PASSO
			corpo.position.x = lerpf(_de, alvo, clampf(_tempo / duracao_do_passo, 0.0, 1.0))
			if _tempo > duracao_do_passo + ATE_O_GOLPE:
				corpo.posar_para({"angulo_arma": 5.0}, 0.1)
				bateu.emit()
				recuar()
		Estado.RECUA:
			if _tempo > 0.5 and distancia < LONGE:
				corpo.position.x += lado * 2.6 * delta
			elif distancia >= LONGE:
				corpo.inclinacao = 0.0
				espera = 0.6
				_mudar(Estado.ESPERA)
		Estado.CAIDO:
			if _tempo > CAIDO_POR:
				_mudar(Estado.LEVANTA)
				corpo.posar_para({"deitado": 0.0, "empunhando": 1.0, "angulo_arma": 40.0}, 0.7)
				levantou.emit()
		Estado.LEVANTA:
			if _tempo > 0.8:
				_mudar(Estado.RECUA)
	corpo.position.y = Palatino.altura_em(corpo.position.x)
	corpo.rotation.y = lerp_angle(corpo.rotation.y, PI / 2 * lado, minf(10.0 * delta, 1.0))
