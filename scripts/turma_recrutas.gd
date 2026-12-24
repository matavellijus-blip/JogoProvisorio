class_name TurmaRecrutas
extends Node3D
## Os trinta recrutas do quartel, com escudos grandes demais. A fila copia o que o santo faz,
## cada um com o seu atraso, bate os escudos junto quando ele acerta e se embola quando ele erra.
## Os rostos saem sempre iguais, porque estes homens voltam no fim da fase.

const MODELOS := "res://arte/modelos/personagens/soldados/%s.glb"
const QUANTOS := 30
const POR_FILA := 10
const ESPACO := 1.42
const CABELOS: Array[Color] = [
	Color(0.13, 0.1, 0.08), Color(0.24, 0.16, 0.1), Color(0.36, 0.24, 0.13), Color(0.5, 0.36, 0.2), Color(0.42, 0.2, 0.12)]
const PELES: Array[Color] = [
	Color(0.76, 0.61, 0.5), Color(0.68, 0.52, 0.41), Color(0.58, 0.42, 0.32), Color(0.46, 0.32, 0.24), Color(0.8, 0.66, 0.56)]
## Segundos de pose guardados para a cópia atrasada.
const MEMORIA := 1.0

var recrutas: Array[Combatente] = []
var santo: Santo
var copiando := false

var _poses: Array[Dictionary] = []
var _atrasos: Array[float] = []
var _tempo := 0.0
## Enquanto passa uma reação (acerto, erro, espanto), a fila não copia.
var _reagindo := 0.0
var _sorte := RandomNumberGenerator.new()


func _ready() -> void:
	_sorte.seed = 30
	for i in QUANTOS:
		var recruta: Combatente = (load("res://cenas/combatente.tscn") as PackedScene).instantiate()
		dar_rosto(recruta, i)
		dar_corpo(recruta, i)
		recruta.position = lugar(i)
		recruta.rotation_degrees.y = -90
		recruta.empunhando = 1.0
		add_child(recruta)
		recrutas.append(recruta)
		_atrasos.append(_sorte.randf_range(0.09, 0.3))


## Troca os blocos por um dos quatro corpos modelados de recruta.
static func dar_corpo(quem: Combatente, numero: int) -> void:
	quem.modelo = load(MODELOS % ["recruta_a", "recruta_b", "recruta_c", "recruta_d"][numero % 4])
	if numero % 4 == 1:
		# O segundo rosto tem traços africanos; a pele acompanha.
		quem.cor_pele = PELES[3].lerp(PELES[2], fposmod(numero * 0.37, 1.0))
	quem.escudo_gasto = 0.35 + 0.5 * fposmod(numero * 0.61, 1.0)


## A mesma pessoa para o mesmo número, em qualquer cena.
static func dar_rosto(quem: Combatente, numero: int) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 900 + numero
	quem.altura = sorte.randf_range(1.6, 1.82)
	quem.cor_cabelo = CABELOS[sorte.randi() % CABELOS.size()]
	quem.cor_pele = PELES[sorte.randi() % PELES.size()]
	quem.cabelo_longo = sorte.randf() < 0.15
	quem.barba = sorte.randf() < 0.2
	quem.cor_roupa = Color(0.66, 0.6, 0.5).lerp(Color(0.5, 0.43, 0.34), sorte.randf())
	quem.arma = Combatente.Arma.MADEIRA
	quem.escudo = true
	quem.tamanho_escudo = 1.22
	quem.cor_escudo = Color(0.5, 0.36, 0.22).lerp(Color(0.42, 0.24, 0.18), sorte.randf())


func lugar(i: int) -> Vector3:
	var fila := i / POR_FILA
	return Vector3((i % POR_FILA) * ESPACO + fila * 0.45, 0, -fila * 1.35)


func olhar(alvo: Variant) -> void:
	for recruta in recrutas:
		recruta.olhar(alvo)


## A turma toda anda até o novo lugar e volta a se alinhar.
func mudar_para(x: float) -> void:
	copiando = false
	for i in QUANTOS:
		_andar(i, Vector3(x - position.x, 0, 0) + lugar(i))


func _andar(i: int, ponto: Vector3) -> void:
	var recruta := recrutas[i]
	recruta.posar_para({"guarda": 0.0, "angulo_arma": -35.0}, 0.3)
	await get_tree().create_timer(_sorte.randf_range(0.0, 0.9), false).timeout
	await recruta.andar_por([ponto] as Array[Vector3], _sorte.randf_range(2.0, 2.5))
	recruta.virar_para(recruta.global_position + Vector3.RIGHT, 0.3)


## Trinta escudos batem juntos.
func acertar() -> void:
	_reagindo = 0.95
	for recruta in recrutas:
		var bater := recruta.create_tween()
		bater.tween_property(recruta, "guarda", 0.75, 0.12)
		bater.parallel().tween_property(recruta, "angulo_arma", 95.0, 0.12)
		bater.tween_property(recruta, "guarda", 1.45, 0.05)
		bater.tween_interval(0.25)
		bater.tween_property(recruta, "guarda", 0.0, 0.25)
		bater.parallel().tween_property(recruta, "angulo_arma", -35.0, 0.25)
	await get_tree().create_timer(0.15, false).timeout
	Impacto.som("quartel_escudos", 3.0)
	Impacto.tremer(0.1)


## Cada um erra do seu jeito; uns poucos caem sentados.
func errar() -> void:
	_reagindo = 1.9
	Impacto.som("quartel_embola", -2.0)
	for i in QUANTOS:
		_atrapalhar(recrutas[i], _sorte.randf())


func _atrapalhar(recruta: Combatente, sorteio: float) -> void:
	await get_tree().create_timer(_sorte.randf_range(0.0, 0.35), false).timeout
	if sorteio < 0.13:
		await recruta.posar_para({"no_chao": 1.0, "guarda": 0.0}, 0.3)
		await get_tree().create_timer(0.6, false).timeout
		await recruta.posar_para({"no_chao": 0.0}, 0.45)
		return
	var torto := -PI / 2 + _sorte.randf_range(-1.3, 1.3)
	var bagunca := recruta.create_tween()
	bagunca.tween_property(recruta, "rotation:y", torto, 0.25)
	bagunca.parallel().tween_property(recruta, "inclinacao", _sorte.randf_range(-22.0, 22.0), 0.25)
	bagunca.parallel().tween_property(recruta, "guarda", _sorte.randf_range(0.0, 1.4), 0.25)
	bagunca.parallel().tween_property(recruta, "angulo_arma", _sorte.randf_range(-70.0, 140.0), 0.25)
	bagunca.tween_interval(0.5)
	bagunca.tween_property(recruta, "rotation:y", -PI / 2, 0.35)
	bagunca.parallel().tween_property(recruta, "inclinacao", 0.0, 0.35)
	bagunca.parallel().tween_property(recruta, "guarda", 0.0, 0.35)
	bagunca.parallel().tween_property(recruta, "angulo_arma", -35.0, 0.35)


## Susto: todos recuam o corpo.
func espantar() -> void:
	_reagindo = 1.5
	for recruta in recrutas:
		var susto := recruta.create_tween()
		susto.tween_interval(_sorte.randf_range(0.0, 0.12))
		susto.tween_property(recruta, "inclinacao", 13.0, 0.15)
		susto.tween_interval(0.7)
		susto.tween_property(recruta, "inclinacao", 0.0, 0.4)


func _process(delta: float) -> void:
	_tempo += delta
	_reagindo -= delta
	if santo == null or not copiando:
		if not _poses.is_empty():
			_soltar_movimentos()
		_poses.clear()
		return
	_poses.append({"tempo": _tempo, "angulo": santo.angulo_da_arma(), "guarda": santo.guarda_do_escudo(), "corpo": _inclinacao_do_santo(),
		"movimento": santo.movimento(), "momento": santo.momento_do_golpe()})
	while _poses[0]["tempo"] < _tempo - MEMORIA:
		_poses.pop_front()
	if _reagindo > 0.0:
		_soltar_movimentos()
		return
	var peso := minf(16.0 * delta, 1.0)
	for i in QUANTOS:
		var pose := _pose_de(_tempo - _atrasos[i])
		var recruta := recrutas[i]
		recruta.movimento = pose["movimento"]
		recruta.momento = pose["momento"]
		recruta.angulo_arma = lerpf(recruta.angulo_arma, pose["angulo"], peso)
		recruta.guarda = lerpf(recruta.guarda, pose["guarda"], peso)
		recruta.inclinacao = lerpf(recruta.inclinacao, pose["corpo"], peso)


func _soltar_movimentos() -> void:
	for recruta in recrutas:
		recruta.movimento = ""


func _inclinacao_do_santo() -> float:
	return 20.0 if santo.estado == Santo.Estado.ESQUIVA else 0.0


func _pose_de(quando: float) -> Dictionary:
	for i in range(_poses.size() - 1, -1, -1):
		if _poses[i]["tempo"] <= quando:
			return _poses[i]
	return _poses[0]
