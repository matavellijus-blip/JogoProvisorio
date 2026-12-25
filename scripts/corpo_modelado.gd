@tool
class_name CorpoModelado
extends Node3D
## Corpo de verdade que veste o Boneco: malha com ossos, rosto que fala e pisca, e manto que balança.
## Ele só copia os pivôs do Boneco. Assim as poses, as cenas e os testes continuam iguais.
##
## Serve qualquer .glb de altura 1, de frente para -Z, com os ossos de OSSOS (ver
## ferramentas/construir_soldados.py). Para trocar a cara de alguém, basta trocar o arquivo.

const MATERIAIS := "res://arte/materiais/soldado/%s.tres"
## Altura do tornozelo e tamanho da perna do modelo, com altura 1.
const TORNOZELO := 0.046
const PERNA := 0.24
## Do quadril de quem está sentado até a tábua do banco.
const FOLGA_DO_ASSENTO := 0.016

static var _prontos: Dictionary[String, Material] = {}

var altura := 1.75
var falando := false
var sorriso := 0.0
var humor := 0.0
## Num golpe de corpo inteiro (1), a sola fica plana e virada para a frente, esteja a perna como estiver.
var pes_no_chao := 0.0

var _ossos: Skeleton3D
var _pares: Array = []
var _coxas: Array[Node3D] = []
var _joelhos: Array[Node3D] = []
var _quadril: Node3D
var _pes: Array[int] = []
var _manto_de_cima := -1
var _manto_de_baixo := -1
var _rosto: Array[MeshInstance3D] = []
var _malhas: Dictionary[String, MeshInstance3D] = {}
## Fora da câmera (com folga para a sombra), os ossos não precisam se mexer.
var _na_tela := VisibleOnScreenNotifier3D.new()
var _tempo := 0.0
var _boca := 0.0
var _assento := 0.0
## Sorteio só do visual, para piscar os olhos não mudar o que os inimigos sorteiam.
var _sorte := RandomNumberGenerator.new()
var _piscar_em := 0.0
var _lugar := Vector3.ZERO
var _tem_lugar := false
var _andar := Vector3.ZERO
## Ângulo e velocidade das duas metades do manto, para a frente (x) e para o lado (y).
var _balanco: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _impulso: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]


## O material final de cada peça, pelo nome dado na ferramenta que a modelou.
static func material(nome: String) -> Material:
	if not _prontos.has(nome):
		var caminho := MATERIAIS % nome
		_prontos[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _prontos[nome]


## Põe os materiais finais numa peça, com exceções pelo nome.
static func vestir(peca: Node, trocas: Dictionary = {}) -> void:
	for no: MeshInstance3D in peca.find_children("*", "MeshInstance3D", true, false):
		for i in no.mesh.get_surface_count():
			var dela := no.mesh.surface_get_material(i)
			if dela == null:
				continue
			var nova: Material = trocas.get(dela.resource_name, material(dela.resource_name))
			if nova != null:
				no.set_surface_override_material(i, nova)


## Chamado depois que o Boneco criou os pivôs.
func montar(modelo: PackedScene, quadril: Node3D, cabeca: Node3D, bracos: Array[Node3D], cotovelos: Array[Node3D], coxas: Array[Node3D], joelhos: Array[Node3D]) -> void:
	var corpo := modelo.instantiate()
	add_child(corpo)
	scale = Vector3.ONE * altura
	_ossos = corpo.find_children("*", "Skeleton3D", true, false)[0]
	vestir(corpo)
	for no: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		_malhas[no.name] = no
		if no.get_blend_shape_count() > 0:
			_rosto.append(no)
	mostrar("Remendo", false)
	_quadril = quadril
	_coxas = coxas
	_joelhos = joelhos
	_pares = [["Quadril", quadril], ["Cabeca", cabeca], ["BracoE", bracos[0]], ["BracoD", bracos[1]],
		["CotoveloE", cotovelos[0]], ["CotoveloD", cotovelos[1]], ["CoxaE", coxas[0]], ["CoxaD", coxas[1]],
		["JoelhoE", joelhos[0]], ["JoelhoD", joelhos[1]]]
	for par: Array in _pares:
		par[0] = _ossos.find_bone(par[0])
	_pes = [_ossos.find_bone("PeE"), _ossos.find_bone("PeD")]
	_manto_de_cima = _ossos.find_bone("Manto1")
	_manto_de_baixo = _ossos.find_bone("Manto2")
	_na_tela.aabb = AABB(Vector3(-1.5, 0, -1.5), Vector3(3, 1.5, 3))
	add_child(_na_tela)
	_tempo = _sorte.randf() * 10.0
	_piscar_em = _tempo + _sorte.randf_range(0.5, 4.0)


## Distância do meio do corpo até o ombro, com altura 1. Quem usa couraça tem os braços mais afastados.
static func largura_do_ombro(modelo: PackedScene) -> float:
	var corpo := modelo.instantiate()
	var ossos: Skeleton3D = corpo.find_children("*", "Skeleton3D", true, false)[0]
	var x := ossos.get_bone_rest(ossos.find_bone("BracoD")).origin.x
	corpo.free()
	return x


func malha(nome: String) -> MeshInstance3D:
	return _malhas.get(nome)


## Peça que esta pessoa nunca usa. Escondida, ela ainda daria trabalho à placa de vídeo.
func tirar(nome: String) -> void:
	if _malhas.has(nome):
		_rosto.erase(_malhas[nome])
		_malhas[nome].queue_free()
		_malhas.erase(nome)


func mostrar(nome: String, sim: bool) -> void:
	if _malhas.has(nome):
		_malhas[nome].visible = sim


## As cores valem só para esta pessoa.
func pintar(pele: Color, cabelo: Color, roupa: Color, manto: Color) -> void:
	# Cabelo claro e sem cor é cabelo grisalho: fios brancos no meio dos escuros.
	var grisalho := 0.0
	if cabelo.s < 0.12 and cabelo.v > 0.3:
		grisalho = clampf(cabelo.v * 1.4, 0.0, 1.0)
		cabelo = Color(0.23, 0.2, 0.18)
	else:
		cabelo = Color.from_hsv(cabelo.h, cabelo.s * 0.85, cabelo.v * 0.75)
	for no: MeshInstance3D in _malhas.values():
		no.set_instance_shader_parameter("tom", pele)
		no.set_instance_shader_parameter("cor_dos_pelos", cabelo)
		no.set_instance_shader_parameter("grisalho", grisalho)
		no.set_instance_shader_parameter("cor_do_pano", roupa)
	if _malhas.has("Manto"):
		_malhas["Manto"].set_instance_shader_parameter("cor_do_pano", manto)
	if _malhas.has("Gorro"):
		_malhas["Gorro"].set_instance_shader_parameter("cor_do_pano", Color(0.34, 0.24, 0.17))


## Valores de uma peça de roupa só desta pessoa, como a cor do avental ou as listras da túnica.
func usar_na_roupa(nome: String, valores: Dictionary) -> void:
	if _malhas.has(nome):
		for valor: String in valores:
			_malhas[nome].set_instance_shader_parameter(valor, valores[valor])


func trocar_material(de: String, para: String) -> void:
	for no: MeshInstance3D in _malhas.values():
		for i in no.mesh.get_surface_count():
			var dele := no.mesh.surface_get_material(i)
			if dele != null and dele.resource_name == de:
				no.set_surface_override_material(i, material(para))


## Onde está a parte de cima do manto, para prender coisas nele.
func ponto_do_manto() -> Transform3D:
	var osso := _ossos.get_bone_global_pose(_manto_de_cima)
	return Transform3D(osso.basis, osso.origin * altura)


## Quanto o quadril precisa ficar acima do chão para o pé mais baixo encostar nele.
func altura_do_quadril() -> float:
	var baixo := 0.0
	for lado in 2:
		var perna := _coxas[lado].basis * (Vector3(0, -PERNA, 0) + _joelhos[lado].basis * Vector3(0, TORNOZELO - PERNA, 0))
		var pe := _quadril.basis * (_coxas[lado].position / altura + perna)
		baixo = minf(baixo, pe.y - TORNOZELO)
	return -baixo * altura


## Depois de cada pose. "solto" = 1 quando os pés não estão no chão (deitado, sentado).
func acompanhar(delta: float, solto: float) -> void:
	_tempo += delta
	if delta > 0.0 and not _na_tela.is_on_screen():
		_tem_lugar = false
		return
	for par: Array in _pares:
		var pivo: Node3D = par[1]
		_ossos.set_bone_pose_rotation(par[0], pivo.basis.get_rotation_quaternion())
	_ossos.set_bone_pose_position(_pares[0][0], _quadril.position / altura)
	for lado in 2:
		var canela := _quadril.rotation.x + _coxas[lado].rotation.x + _joelhos[lado].rotation.x
		var plano := clampf(-canela, -0.6, 0.85)
		var pe := Quaternion(Vector3.RIGHT, lerpf(plano, -0.35, solto))
		if pes_no_chao > 0.0:
			var perna := _quadril.basis * _coxas[lado].basis * _joelhos[lado].basis
			pe = pe.slerp(perna.inverse().get_rotation_quaternion(), pes_no_chao)
		_ossos.set_bone_pose_rotation(_pes[lado], pe)
	_pousar_a_saia()
	if delta > 0.0:
		_animar_rosto(delta)
		_balancar_manto(delta, solto)


## Sentada em um banco, a pessoa tem as coxas deitadas e as canelas em pé: a saia de trás não atravessa a tábua.
func _pousar_a_saia() -> void:
	var sentada := _coxas[0].rotation.x > 1.35 and _joelhos[0].rotation.x < -1.35 and absf(_quadril.rotation.x) < 0.8
	var assento := _quadril.position.y / altura - FOLGA_DO_ASSENTO if sentada else 0.0
	if not is_equal_approx(assento, _assento):
		_assento = assento
		usar_na_roupa("Corpo", {"assento": assento})


func _animar_rosto(delta: float) -> void:
	var abrir := 0.0
	if falando:
		# Sílabas de tamanhos diferentes, com pausas curtas.
		var silaba := absf(sin(_tempo * 9.0 + 1.3 * sin(_tempo * 2.7)))
		abrir = clampf(silaba * (0.55 + 0.45 * sin(_tempo * 3.9)) + 0.12, 0.0, 1.0)
		if Vozes.soando():
			abrir = Vozes.boca()
	_boca = lerpf(_boca, abrir, minf(22.0 * delta, 1.0))
	var fechado := 0.0
	if _tempo > _piscar_em:
		var t := (_tempo - _piscar_em) / 0.16
		fechado = sin(clampf(t, 0.0, 1.0) * PI)
		if t > 1.0:
			_piscar_em = _tempo + _sorte.randf_range(1.6, 5.0)
	for no in _rosto:
		_mudar(no, "fala", _boca * 0.85)
		_mudar(no, "sorriso", sorriso)
		_mudar(no, "triste", maxf(humor, 0.0))
		_mudar(no, "bravo", maxf(-humor, 0.0))
		_mudar(no, "pisca", fechado)


func _mudar(no: MeshInstance3D, forma: String, valor: float) -> void:
	var qual := no.find_blend_shape_by_name(forma)
	if qual >= 0 and not is_equal_approx(no.get_blend_shape_value(qual), valor):
		no.set_blend_shape_value(qual, valor)


## O pano pende na vertical, fica para trás quando a pessoa anda e continua o movimento quando ela para.
func _balancar_manto(delta: float, solto: float) -> void:
	if not _malhas.has("Manto") or not _malhas["Manto"].visible:
		_tem_lugar = false
		return
	var agora := global_position
	if not _tem_lugar or agora.distance_to(_lugar) > 1.0:
		_lugar = agora
		_tem_lugar = true
	_andar = _andar.lerp((agora - _lugar) / delta, minf(10.0 * delta, 1.0))
	_lugar = agora
	var dele := global_basis.orthonormalized().inverse() * _andar
	var vento := sin(_tempo * 1.7) * 0.02 + sin(_tempo * 3.1 + 1.0) * 0.012
	# A perna que vai para trás empurra o pano.
	var perna := minf(minf(_coxas[0].rotation.x, _coxas[1].rotation.x), 0.0)
	# Curvado para a frente, a saia de trás abre e empurra o pano, que não chega a cair na vertical.
	var curvado := -_quadril.rotation.x
	if curvado > 0.0:
		curvado *= 0.15
	var alvo := Vector2(clampf(curvado + dele.z * 0.07 + perna * 0.25 + vento - 0.03, -1.0, 0.06), clampf(-_quadril.rotation.z - dele.x * 0.1 + vento, -0.4, 0.4))
	alvo *= 1.0 - solto
	var passos := maxi(1, ceili(delta / 0.02))
	var dt := minf(delta, 0.1) / passos
	for i in passos:
		_impulso[0] += ((alvo - _balanco[0]) * 60.0 - _impulso[0] * 9.0) * dt
		_balanco[0] += _impulso[0] * dt
		# A barra segue a parte de cima com atraso.
		var atraso := (_balanco[0] - alvo) * -0.6 + Vector2(clampf(dele.z * 0.05, -0.5, 0.1), 0.0)
		_impulso[1] += ((atraso - _balanco[1]) * 38.0 - _impulso[1] * 6.0) * dt
		_balanco[1] += _impulso[1] * dt
	# O manto que já vem rente ao corpo não tem espaço para entrar.
	var rente := _malhas.has("Remendo")
	_balanco[0].x = clampf(_balanco[0].x, -1.3, -0.02 if rente else 0.2)
	_balanco[1].x = clampf(_balanco[1].x, -0.9, 0.04 if rente else 0.25)
	_ossos.set_bone_pose_rotation(_manto_de_cima, Quaternion.from_euler(Vector3(_balanco[0].x, 0, _balanco[0].y)))
	_ossos.set_bone_pose_rotation(_manto_de_baixo, Quaternion.from_euler(Vector3(_balanco[1].x, 0, _balanco[1].y)))
