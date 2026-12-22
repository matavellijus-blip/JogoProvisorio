class_name Vigilancia
extends Node3D
## Os guardas que reparam no jeito de andar do santo. Quem anda em passo de oficial passa, e eles abrem
## caminho. Quem corre ou fica parado perto deles levanta suspeita: um "?" cresce sobre a cabeça do guarda e,
## se encher, ele barra o caminho. Não há derrota: o oficial o encara, e ele volta ao posto.

signal abriu(guarda: Cidadao)
signal estranhou(guarda: Cidadao)
## A suspeita encheu. A cena chama encarar() para resolver.
signal barrou(guarda: Cidadao)

const PASSO_DE_OFICIAL := 2.0
const CORRENDO := 4.3
## Acima desta velocidade, já não é passo de oficial.
const PRESSA := 2.8
const VISTA := 6.0
## Segundos parado até eles repararem.
const PACIENCIA := 2.2
const POR_CORRER := 1.15
const POR_PARAR := 0.32
const ESQUECER := 0.4
## Com mais suspeita que isto, eles não abrem caminho.
const DESCONFIADO := 0.55
const COR_CALMA := Color(1.0, 0.95, 0.8)
const COR_TENSA := Color(1.0, 0.42, 0.25)

class Posto:
	var guarda: Cidadao
	var ao_lado: Vector3
	var no_caminho := false
	var distancia := 3.2
	var aberto := false
	var avisou := false
	var suspeita := 0.0
	var duvida: Label3D
	var cerca: StaticBody3D

@export var santo: Santo

## Desligada durante as conversas.
var ativa := false
var postos: Array[Posto] = []

var _parado := 0.0


## Um guarda no posto. Se estiver "no_caminho", ele sai para "ao_lado" quando o oficial chega à "distancia".
func por(guarda: Cidadao, ao_lado: Vector3, no_caminho: bool, distancia := 3.2) -> Posto:
	var posto := Posto.new()
	posto.guarda = guarda
	posto.ao_lado = ao_lado
	posto.no_caminho = no_caminho
	posto.distancia = distancia
	posto.duvida = _criar_duvida(guarda)
	if no_caminho:
		posto.cerca = _criar_cerca(guarda.position.x)
	postos.append(posto)
	return posto


func _process(delta: float) -> void:
	var velocidade := absf(santo.velocity.x)
	_parado = _parado + delta if ativa and velocidade < 0.25 else 0.0
	for posto in postos:
		var falta := posto.guarda.global_position.x - santo.global_position.x
		var perto := ativa and absf(falta) < VISTA
		if perto and velocidade > PRESSA:
			posto.suspeita += POR_CORRER * delta
		elif perto and _parado > PACIENCIA:
			posto.suspeita += POR_PARAR * delta
		else:
			posto.suspeita = maxf(posto.suspeita - ESQUECER * delta, 0.0)
		if perto:
			posto.guarda.olhar(santo.boneco)
		elif ativa:
			posto.guarda.olhar(null)
		_mostrar_duvida(posto)
		if posto.suspeita >= 1.0:
			_esquecer_tudo()
			barrou.emit(posto.guarda)
			return
		if perto and posto.no_caminho and not posto.aberto and absf(falta) < posto.distancia and velocidade <= PRESSA and posto.suspeita < DESCONFIADO:
			_abrir_caminho(posto)
		if posto.cerca != null and posto.aberto and absf(posto.guarda.position.z) > 0.7:
			posto.cerca.queue_free()
			posto.cerca = null


## Ele sai da frente e fica em sentido, virado para quem passa.
func _abrir_caminho(posto: Posto) -> void:
	posto.aberto = true
	if posto.guarda.no_chao > 0.0:
		await posto.guarda.posar_para({"no_chao": 0.0}, 0.45)
	posto.guarda.ir([posto.ao_lado] as Array[Vector3], 1.9, posto.ao_lado + Vector3(0, 0, 2))
	abriu.emit(posto.guarda)


## O guarda entra na frente, os dois se olham, e ele cede.
func encarar(guarda: Cidadao) -> void:
	var lado := signf(guarda.global_position.x - santo.global_position.x)
	lado = lado if absf(guarda.global_position.x - santo.global_position.x) > 0.4 else santo.direcao
	var volta := guarda.position
	var frente := Vector3(santo.global_position.x + 1.05 * lado, 0, 0)
	if guarda.no_chao > 0.0:
		await guarda.posar_para({"no_chao": 0.0}, 0.4)
	guarda.ir([frente] as Array[Vector3], 2.8, santo.global_position)
	santo.direcao = lado
	guarda.olhar(santo.boneco)
	santo.boneco.olhar(guarda)
	await get_tree().create_timer(2.4, false).timeout
	# Ele baixa os olhos e sai.
	guarda.olhar(guarda.posicao_do_rosto() + Vector3(-lado * 0.6, -0.6, 0))
	await get_tree().create_timer(0.7, false).timeout
	for posto in postos:
		if posto.guarda == guarda and posto.no_caminho:
			posto.aberto = true
			volta = posto.ao_lado
	guarda.ir([volta] as Array[Vector3], 1.6, volta + Vector3(0, 0, 2))
	santo.boneco.olhar(null)
	await guarda.chegou


func maior_suspeita() -> float:
	var maior := 0.0
	for posto in postos:
		maior = maxf(maior, posto.suspeita)
	return maior


func _esquecer_tudo() -> void:
	_parado = 0.0
	for posto in postos:
		posto.suspeita = 0.0
		posto.avisou = false
		posto.duvida.visible = false


func _mostrar_duvida(posto: Posto) -> void:
	posto.duvida.visible = posto.suspeita > 0.2
	posto.duvida.scale = Vector3.ONE * lerpf(0.6, 1.5, posto.suspeita)
	posto.duvida.modulate = COR_CALMA.lerp(COR_TENSA, posto.suspeita)
	if posto.suspeita > 0.2 and not posto.avisou:
		posto.avisou = true
		estranhou.emit(posto.guarda)
	elif posto.suspeita == 0.0:
		posto.avisou = false


func _criar_duvida(guarda: Cidadao) -> Label3D:
	var duvida := Label3D.new()
	duvida.text = "?"
	duvida.font_size = 96
	duvida.pixel_size = 0.005
	duvida.outline_size = 24
	duvida.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	duvida.no_depth_test = true
	duvida.position.y = guarda.altura + 0.38
	duvida.visible = false
	guarda.add_child(duvida)
	return duvida


func _criar_cerca(x: float) -> StaticBody3D:
	var forma := BoxShape3D.new()
	forma.size = Vector3(0.5, 4, 3)
	var colisor := CollisionShape3D.new()
	colisor.shape = forma
	var cerca := StaticBody3D.new()
	cerca.collision_layer = CenaDeFase.CAMADA_DAS_CERCAS
	cerca.collision_mask = 0
	cerca.position = Vector3(x, 1.5, 0)
	cerca.add_child(colisor)
	add_child(cerca)
	return cerca
