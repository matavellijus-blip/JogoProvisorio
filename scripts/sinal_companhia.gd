class_name SinalCompanhia
extends Node3D
## Sinal em cima de cada companhia: mostra qual bênção ela mais precisa agora.
## Cruz verde = vida, escudo azul = defesa, espada laranja = dano.

enum Pedido { NENHUM, VIDA, DEFESA, DANO }

var companhia: Companhia
var pedido := Pedido.NENHUM

var _desenhos: Dictionary[Pedido, Node3D] = {}
var _tempo := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_desenhos[Pedido.VIDA] = _criar([
		[Vector3(0.2, 0.7, 0.05), Vector3.ZERO, 0.0], [Vector3(0.7, 0.2, 0.05), Vector3.ZERO, 0.0],
	], DesenhoTropas.COR_VIDA)
	_desenhos[Pedido.DEFESA] = _criar([
		[Vector3(0.62, 0.42, 0.05), Vector3(0, 0.12, 0), 0.0],
		[Vector3(0.438, 0.438, 0.05), Vector3(0, -0.09, 0), PI / 4.0],
	], DesenhoTropas.COR_DEFESA)
	_desenhos[Pedido.DANO] = _criar([
		[Vector3(0.13, 0.62, 0.05), Vector3(0, 0.12, 0), 0.0],
		[Vector3(0.46, 0.1, 0.05), Vector3(0, -0.2, 0), 0.0],
		[Vector3(0.1, 0.2, 0.05), Vector3(0, -0.33, 0), 0.0],
	], DesenhoTropas.COR_DANO)


func _process(delta: float) -> void:
	_tempo += delta
	pedido = pedido_de(companhia)
	for tipo in _desenhos:
		_desenhos[tipo].visible = tipo == pedido
	position = Vector3(companhia.linha - 1.0, 2.7, companhia.faixa)
	var pulso := 1.0
	if companhia.estado == Companhia.Estado.AVISO:
		pulso = 1.25 + 0.25 * sin(_tempo * 16.0)
	scale = Vector3.ONE * pulso


static func pedido_de(alvo: Companhia) -> Pedido:
	var ameacada := alvo.estado in [Companhia.Estado.AVISO, Companhia.Estado.INVESTIDA]
	if ameacada and alvo.tempo_defesa <= 0.0:
		return Pedido.DEFESA
	if alvo.saude() < 0.5:
		return Pedido.VIDA
	if alvo.estado == Companhia.Estado.CANSADO and alvo.tempo_dano <= 0.0:
		return Pedido.DANO
	return Pedido.NENHUM


## A bênção que atende ao sinal (JoanaMontada.Bencao), ou -1 se ela não pede nada.
static func bencao_pedida(alvo: Companhia) -> int:
	match pedido_de(alvo):
		Pedido.VIDA:
			return JoanaMontada.Bencao.VIDA
		Pedido.DEFESA:
			return JoanaMontada.Bencao.DEFESA
		Pedido.DANO:
			return JoanaMontada.Bencao.DANO
	return -1


func _criar(caixas: Array, cor: Color) -> Node3D:
	var grupo := Node3D.new()
	grupo.visible = false
	add_child(grupo)
	for dados: Array in caixas:
		# Contorno escuro por trás, para o sinal aparecer sobre qualquer fundo.
		for contorno: bool in [true, false]:
			var malha := BoxMesh.new()
			malha.size = dados[0] + (Vector3(0.1, 0.1, -0.02) if contorno else Vector3.ZERO)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.05, 0.05, 0.07) if contorno else cor
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.no_depth_test = true
			material.render_priority = 1 if contorno else 2
			malha.material = material
			var no := MeshInstance3D.new()
			no.mesh = malha
			no.position = dados[1]
			no.rotation.z = dados[2]
			grupo.add_child(no)
	return grupo
