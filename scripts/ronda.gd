class_name Ronda
extends Node3D
## Os guardas que fazem a ronda com uma lanterna. Quem entra na luz, ou faz barulho perto, levanta suspeita: um "?"
## cresce. No meio, o guarda desconfia e se vira; se a suspeita encher, ele tem um segundo para gritar.
## Dá para passar por trás, segurar pelo pescoço, ou derrubar com o escudo antes do grito.

signal desconfiou(guarda: Inimigo)
signal gritou(guarda: Inimigo)

const ALCANCE_DA_LUZ := 5.4
const LINHA_DA_PAREDE := -0.95
const PASSO := 1.15
## Quanto a suspeita sobe por segundo: na ponta da luz e colado no guarda.
const DE_LONGE := 0.55
const DE_PERTO := 1.7
const POR_BARULHO := 1.1
const ESQUECER := 0.3
const DESCONFIADO := 0.5
const TEMPO_DO_GRITO := 1.0
const COR_CALMA := Color(1.0, 0.82, 0.5)
const COR_TENSA := Color(1.0, 0.3, 0.16)

class Vigia:
	var guarda: Inimigo
	## Os dois extremos da ronda. Iguais: ele fica parado, e só vira a cabeça.
	var de := 0.0
	var ate := 0.0
	var espera := 2.0
	## Parado que nunca olha para trás.
	var so_um_lado := false
	var suspeita := 0.0
	var grito := 0.0
	var pausa := 0.0
	var procura := 0.0
	var duvida: Label3D
	var luz: SpotLight3D
	var mancha: StandardMaterial3D

@export var santo: Santo

var ativa := false
var vigias: Array[Vigia] = []
## Entre estes dois x, o barulho da água cobre os passos.
var abafado := Vector2(INF, INF)


func por(guarda: Inimigo, de: float, ate: float, espera := 2.0, so_um_lado := false) -> Vigia:
	var vigia := Vigia.new()
	vigia.guarda = guarda
	vigia.de = de
	vigia.ate = ate
	vigia.espera = espera
	vigia.so_um_lado = so_um_lado
	vigia.pausa = espera
	_dar_lanterna(vigia)
	vigias.append(vigia)
	recomecar(vigia)
	return vigia


## De volta ao posto, sem lembrar de nada.
func recomecar(vigia: Vigia) -> void:
	var guarda := vigia.guarda
	guarda.reviver()
	guarda.conduzido = true
	guarda.linha = LINHA_DA_PAREDE
	guarda.global_position = guarda.get_meta("posto")
	guarda.visible = true
	guarda.set_physics_process(true)
	vigia.suspeita = 0.0
	vigia.grito = 0.0
	vigia.procura = 0.0
	vigia.pausa = vigia.espera
	vigia.luz.visible = true


## Verdadeiro se alguém de ronda está olhando para este ponto.
func iluminado(ponto: Vector3) -> bool:
	return vigias.any(func(vigia: Vigia) -> bool: return _na_luz(vigia, ponto))


func de_pe(vigia: Vigia) -> bool:
	return vigia.guarda.vivo() and vigia.guarda.conduzido and vigia.guarda.estado == Inimigo.Estado.PATRULHA


func maior_suspeita() -> float:
	var maior := 0.0
	for vigia in vigias:
		if de_pe(vigia):
			maior = maxf(maior, vigia.suspeita)
	return maior


func _physics_process(delta: float) -> void:
	for vigia in vigias:
		vigia.luz.visible = vigia.guarda.vivo() and vigia.guarda.conduzido
		vigia.duvida.visible = de_pe(vigia) and vigia.suspeita > 0.12
		if not de_pe(vigia):
			vigia.suspeita = 0.0
			continue
		if ativa:
			_desconfiar(vigia, delta)
			if not ativa:
				return
		_andar(vigia, delta)
		_mostrar(vigia)


func _na_luz(vigia: Vigia, ponto: Vector3) -> bool:
	if not de_pe(vigia):
		return false
	var distancia := ponto - vigia.guarda.global_position
	return absf(distancia.y) < 1.6 and distancia.x * vigia.guarda.direcao > -0.25 and absf(distancia.x) < ALCANCE_DA_LUZ


func _desconfiar(vigia: Vigia, delta: float) -> void:
	var onde := santo.global_position
	var falta := onde - vigia.guarda.global_position
	var visto := _na_luz(vigia, onde) and not santo.abrigado
	var ouvido := absf(falta.y) < 1.6 and absf(falta.x) < santo.barulho() and not (onde.x > abafado.x and onde.x < abafado.y)
	var antes := vigia.suspeita
	if visto:
		vigia.suspeita += lerpf(DE_PERTO, DE_LONGE, clampf(absf(falta.x) / ALCANCE_DA_LUZ, 0.0, 1.0)) * delta
	elif ouvido and santo.estado != Santo.Estado.AGARRANDO:
		vigia.suspeita += POR_BARULHO * delta
	else:
		vigia.suspeita = maxf(vigia.suspeita - ESQUECER * delta, 0.0)
	vigia.suspeita = minf(vigia.suspeita, 1.0)
	if antes < DESCONFIADO and vigia.suspeita >= DESCONFIADO:
		vigia.procura = 2.2
		vigia.guarda.direcao = signf(falta.x) if falta.x != 0.0 else vigia.guarda.direcao
		desconfiou.emit(vigia.guarda)
	if vigia.suspeita >= 1.0 and visto:
		vigia.guarda.direcao = signf(falta.x) if falta.x != 0.0 else vigia.guarda.direcao
		vigia.grito += delta
		if vigia.grito >= TEMPO_DO_GRITO:
			ativa = false
			gritou.emit(vigia.guarda)
	else:
		vigia.grito = 0.0


func _andar(vigia: Vigia, delta: float) -> void:
	var guarda := vigia.guarda
	guarda.passo_da_ronda = 0.0
	if vigia.procura > 0.0:
		vigia.procura -= delta
		if vigia.procura <= 0.0:
			vigia.pausa = 0.6
		return
	if vigia.pausa > 0.0:
		vigia.pausa -= delta
		if vigia.pausa <= 0.0 and vigia.de == vigia.ate and not vigia.so_um_lado:
			guarda.direcao = -guarda.direcao
			vigia.pausa = vigia.espera
		return
	if vigia.de == vigia.ate:
		if vigia.so_um_lado:
			guarda.direcao = 1.0 if guarda.olha_para_direita else -1.0
		vigia.pausa = vigia.espera
		return
	var destino := vigia.ate if guarda.direcao > 0.0 else vigia.de
	if (destino - guarda.global_position.x) * guarda.direcao <= 0.05:
		guarda.direcao = -guarda.direcao
		vigia.pausa = vigia.espera
		return
	guarda.passo_da_ronda = guarda.direcao * PASSO


func _mostrar(vigia: Vigia) -> void:
	var cor := COR_CALMA.lerp(COR_TENSA, clampf(vigia.suspeita * 1.3, 0.0, 1.0))
	vigia.duvida.text = "!" if vigia.grito > 0.0 else "?"
	vigia.duvida.scale = Vector3.ONE * lerpf(0.6, 1.6, vigia.suspeita)
	vigia.duvida.modulate = cor
	vigia.luz.light_color = cor
	vigia.mancha.albedo_color = Color(cor, 0.2)


## A lanterna fica na mão esquerda, e a mancha no chão mostra até onde ela alcança.
func _dar_lanterna(vigia: Vigia) -> void:
	var visual := vigia.guarda.get_node("Visual") as Node3D
	var luz := SpotLight3D.new()
	luz.position = Vector3(0.35, 1.15, 0.2)
	luz.rotation_degrees = Vector3(-14, -90, 0)
	luz.spot_range = ALCANCE_DA_LUZ + 1.5
	luz.spot_angle = 27.0
	luz.light_energy = 5.0
	luz.shadow_enabled = true
	visual.add_child(luz)
	vigia.luz = luz
	var vidro := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.13, 0.2, 0.13)
	var brasa := StandardMaterial3D.new()
	brasa.albedo_color = Color(1, 0.76, 0.36)
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	caixa.material = brasa
	vidro.mesh = caixa
	vidro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	luz.add_child(vidro)
	vidro.position = Vector3(0, -0.12, 0.05)
	var ferramenta := SurfaceTool.new()
	ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perto := [Vector3(0.2, 0, -0.2), Vector3(0.2, 0, 0.2)]
	var longe := [Vector3(ALCANCE_DA_LUZ, 0, -0.75), Vector3(ALCANCE_DA_LUZ, 0, 1.75)]
	for ponto: Vector3 in [perto[0], longe[0], longe[1], perto[0], longe[1], perto[1]]:
		ferramenta.set_normal(Vector3.UP)
		ferramenta.add_vertex(ponto)
	var mancha := MeshInstance3D.new()
	mancha.mesh = ferramenta.commit()
	vigia.mancha = StandardMaterial3D.new()
	vigia.mancha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vigia.mancha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vigia.mancha.cull_mode = BaseMaterial3D.CULL_DISABLED
	mancha.material_override = vigia.mancha
	mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Presa à luz, some com ela; o giro da luz é desfeito para a mancha ficar deitada no chão.
	luz.add_child(mancha)
	mancha.top_level = false
	mancha.transform = luz.transform.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0))
	vigia.duvida = Label3D.new()
	vigia.duvida.font_size = 110
	vigia.duvida.pixel_size = 0.005
	vigia.duvida.outline_size = 26
	vigia.duvida.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vigia.duvida.no_depth_test = true
	vigia.duvida.position.y = 2.35
	vigia.guarda.add_child(vigia.duvida)
