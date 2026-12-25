@tool
class_name Cidadao
extends Combatente
## Gente comum da Roma antiga: túnica curta ou comprida, véu, avental, barba.
## Sem o cinto de fivela, que nesta época era a marca do soldado.
## Com "soldado", veste a túnica militar com o cinto; com "crianca", a cabeça é maior para o corpo.
## Anda por um caminho com ir(), que pode ser trocado no meio sem confusão.

signal chegou

## Os corpos modelados do povo (ferramentas/construir_povo.py).
const MODELOS := "res://arte/modelos/personagens/povo/%s.glb"
## Em alturas da pessoa: meia largura e meio comprimento da cabeça, e a altura da testa.
const RAIO_DOS_LOUROS := Vector2(0.0445, 0.0635)
const ALTO_DOS_LOUROS := 0.112
const HOMENS: Array[String] = ["homem_a", "homem_b", "homem_c"]
const MULHERES: Array[String] = ["mulher_a", "mulher_b", "mulher_c"]
const LINHO := Color(0.8, 0.75, 0.66)
const APARENCIA_DE_RUA: Array[String] = ["comprida", "veu", "cor_veu", "avental", "cego", "listras", "soldado", "crianca"]
const PANOS: Array[Color] = [
	Color(0.78, 0.71, 0.58), Color(0.66, 0.54, 0.4), Color(0.55, 0.42, 0.3), Color(0.72, 0.6, 0.36),
	Color(0.56, 0.32, 0.25), Color(0.42, 0.47, 0.4), Color(0.44, 0.48, 0.56), Color(0.82, 0.78, 0.7)]

## Túnica até os tornozelos.
@export var comprida := false
## Manto que cobre a cabeça.
@export var veu := false
@export var cor_veu := Color(0.55, 0.42, 0.3)
@export var avental := false
@export var cego := false
## As duas faixas verticais das túnicas romanas.
@export var listras := false
## Guarda de serviço: túnica de manga comprida, cinto, manto, gorro e espada na bainha.
@export var soldado := false
@export var crianca := false
## Coroa de louros dourada, a dos imperadores.
@export var louros := false

## Quanta poeira da rua a barra da roupa juntou. Só no corpo modelado.
@export_range(0.0, 1.0) var poeira := 0.35

## Multiplica o passo: 0 espera parado, 2 anda depressa.
var pressa := 1.0

var _rota: Array[Vector3] = []
var _passo := 1.2
var _virar_no_fim: Variant = null


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		add_to_group("povo")


func _init() -> void:
	tunica = false
	pernas_nuas = true


## Uma pessoa sorteada, sempre a mesma para o mesmo número.
static func dar_aparencia(quem: Cidadao, numero: int) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 4200 + numero
	var mulher := sorte.randf() < 0.45
	quem.altura = sorte.randf_range(1.5, 1.66) if mulher else sorte.randf_range(1.58, 1.78)
	quem.cor_pele = TurmaRecrutas.PELES[sorte.randi() % TurmaRecrutas.PELES.size()]
	quem.cor_cabelo = TurmaRecrutas.CABELOS[sorte.randi() % TurmaRecrutas.CABELOS.size()]
	if sorte.randf() < 0.18:
		quem.cor_cabelo = Color(0.6, 0.58, 0.55)
	quem.cor_roupa = PANOS[sorte.randi() % PANOS.size()].lightened(sorte.randf_range(-0.05, 0.12))
	quem.cor_veu = PANOS[sorte.randi() % PANOS.size()].darkened(sorte.randf_range(0.0, 0.2))
	quem.comprida = mulher
	quem.cabelo_longo = mulher
	quem.veu = mulher and sorte.randf() < 0.7
	quem.barba = not mulher and sorte.randf() < 0.5
	quem.listras = sorte.randf() < 0.45
	var idoso := quem.cor_cabelo == Color(0.6, 0.58, 0.55)
	var corpo: String = (MULHERES if mulher else HOMENS)[sorte.randi() % 3]
	if idoso:
		corpo = "velha" if mulher else "velho"
	quem.modelo = load(MODELOS % corpo)
	quem.poeira = sorte.randf_range(0.2, 0.6)


func aparencia() -> Array[String]:
	return super() + APARENCIA_DE_RUA


## Anda pelos pontos, no espaço do nó pai. "virar" é para onde ele olha ao chegar (Vector3), ou null.
func ir(pontos: Array[Vector3], velocidade := 1.2, virar: Variant = null) -> void:
	_rota = pontos.duplicate()
	_passo = velocidade
	_virar_no_fim = virar


## Para onde ele está indo agora: -1 para a esquerda, 1 para a direita, 0 parado ou em outra direção.
func sentido() -> float:
	return 0.0 if _rota.is_empty() or absf(_rota[0].x - position.x) < 0.05 else signf(_rota[0].x - position.x)


func andando() -> bool:
	return not _rota.is_empty()


func _process(delta: float) -> void:
	if not Engine.is_editor_hint():
		_seguir_rota(delta)
	super(delta)


func _seguir_rota(delta: float) -> void:
	if not _rota.is_empty():
		if pressa == 0.0:
			return
		var falta := _rota[0] - position
		_virar_aos_poucos(falta, delta)
		var passo := _passo * pressa * delta
		if falta.length() > passo:
			position += falta.normalized() * passo
			return
		position = _rota[0]
		_rota.pop_front()
		if _rota.is_empty():
			chegou.emit()
	elif _virar_no_fim != null:
		_virar_aos_poucos((_virar_no_fim as Vector3) - position, delta)


func _virar_aos_poucos(rumo: Vector3, delta: float) -> void:
	if Vector2(rumo.x, rumo.z).length() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(-rumo.x, -rumo.z), minf(8.0 * delta, 1.0))


func _vestir_modelo() -> void:
	super()
	var corpo := _corpo_modelado
	if not avental:
		corpo.tirar("Avental")
	if not manto:
		corpo.tirar("Manto")
	# O véu cobre o cabelo preso atrás da cabeça.
	corpo.tirar("Coque" if veu else "Veu")
	corpo.usar_na_roupa("Corpo", {"listras": 1.0 if listras else 0.0, "poeira": poeira})
	corpo.usar_na_roupa("Avental", {"cor_do_pano": LINHO, "poeira": poeira * 1.3})
	corpo.usar_na_roupa("Veu", {"cor_do_pano": cor_veu, "poeira": 0.0})
	if cego:
		corpo.trocar_material("olho", "olho_cego")


func _montar() -> void:
	if soldado:
		tunica = true
		pernas_nuas = false
	super()
	if crianca:
		_cabeca.scale = Vector3.ONE * 1.3
	if louros:
		_coroar()
	if soldado:
		return
	var a := altura
	if comprida:
		_caixa(_quadril, Vector3(0.228, 0.43, 0.172) * a, Vector3(0, -0.185 * a, 0), cor_roupa)
	else:
		_caixa(_quadril, Vector3(0.23, 0.23, 0.165) * a, Vector3(0, -0.085 * a, 0), cor_roupa)
	# Cinto de corda.
	_caixa(_quadril, Vector3(0.232, 0.014, 0.174) * a, Vector3(0, 0.032 * a, 0), cor_roupa.darkened(0.45))
	if listras:
		var tinta := Color(0.4, 0.16, 0.2)
		var barra := 0.4 if comprida else 0.2
		for lado: float in [-0.055, 0.055]:
			_caixa(_quadril, Vector3(0.018, 0.29, 0.134) * a, Vector3(lado * a, 0.19 * a, 0), tinta)
			_caixa(_quadril, Vector3(0.018, barra, 0.176) * a, Vector3(lado * a, (0.02 - barra / 2.0) * a, 0), tinta)
	if avental:
		_caixa(_quadril, Vector3(0.17, 0.3, 0.182) * a, Vector3(0, -0.1 * a, 0), Color(0.86, 0.82, 0.74))
	if veu:
		_caixa(_cabeca, Vector3(0.132, 0.03, 0.135) * a, Vector3(0, 0.172 * a, 0.012 * a), cor_veu)
		_caixa(_cabeca, Vector3(0.132, 0.2, 0.03) * a, Vector3(0, 0.08 * a, 0.075 * a), cor_veu)
		for lado: float in [-1.0, 1.0]:
			_caixa(_cabeca, Vector3(0.016, 0.18, 0.1) * a, Vector3(0.063 * lado * a, 0.09 * a, 0.032 * a), cor_veu)
		_caixa(_quadril, Vector3(0.27, 0.12, 0.17) * a, Vector3(0, 0.29 * a, 0.006 * a), cor_veu)
	if cego:
		for lado: float in [-0.024, 0.024]:
			_caixa(_cabeca, Vector3(0.017, 0.015, 0.004) * a, Vector3(lado * a, 0.086 * a, -0.0555 * a), Color(0.82, 0.83, 0.84))


## Duas fileiras de folhas em volta da cabeça, que se encontram na testa.
func _coroar() -> void:
	var folha := PrismMesh.new()
	folha.size = Vector3(0.0105, 0.027, 0.0022) * altura
	var ouro := StandardMaterial3D.new()
	ouro.albedo_color = Color(0.83, 0.62, 0.24)
	ouro.metallic = 0.9
	ouro.roughness = 0.32
	folha.material = ouro
	const FOLHAS := 34
	var todas := MultiMesh.new()
	todas.transform_format = MultiMesh.TRANSFORM_3D
	todas.mesh = folha
	todas.instance_count = FOLHAS * 2
	for i in FOLHAS * 2:
		var lado := -1.0 if i % 2 == 0 else 1.0
		# 0 na testa, PI na nuca, onde fica aberta para o laço.
		var angulo := lerpf(0.06, 2.75, (i / 2) / float(FOLHAS - 1))
		var fora := Vector3(sin(angulo) * lado, 0, -cos(angulo))
		var adiante := Vector3(-cos(angulo) * lado, 0, -sin(angulo))
		var sobe := 0.35 if (i / 2) % 2 == 0 else -0.25
		var ponta := (adiante + Vector3(0, sobe, 0) + fora * 0.22).normalized()
		var base := Basis(ponta.cross(fora).normalized(), ponta, fora)
		var onde := Vector3(fora.x * RAIO_DOS_LOUROS.x, ALTO_DOS_LOUROS + 0.012 * cos(angulo) + 0.003 * signf(sobe), fora.z * RAIO_DOS_LOUROS.y - 0.0275)
		todas.set_instance_transform(i, Transform3D(base.orthonormalized(), onde * altura))
	var coroa := MultiMeshInstance3D.new()
	coroa.multimesh = todas
	_cabeca.add_child(coroa)
