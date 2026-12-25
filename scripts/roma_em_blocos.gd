@tool
class_name RomaEmBlocos
extends ConstrutorBlocos
## Peças de cidade antiga, vistas de lado: chão cortado, fachadas com vãos de porta onde cabe um homem escondido,
## pilares, colunas, telhados, lances de escada e tochas. Cada lugar da fase herda daqui.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.
## A cor de cada bloco escolhe o material de verdade (arte/materiais/roma) e lhe dá a tinta. Janelas, portas, telhas,
## colunas e o que mais se repete são modelos de ferramentas/construir_pecas_de_roma.py.

const REBOCO := Color(0.62, 0.53, 0.44)
const REBOCO_ESCURO := Color(0.44, 0.38, 0.34)
const TIJOLO := Color(0.5, 0.32, 0.25)
const PEDRA := Color(0.36, 0.36, 0.38)
const MARMORE := Color(0.76, 0.74, 0.69)
const MARMORE_ESCURO := Color(0.34, 0.35, 0.38)
const MARMORE_AMARELO := Color(0.72, 0.57, 0.33)
const MARMORE_VERDE := Color(0.32, 0.4, 0.35)
const PORFIRO := Color(0.36, 0.18, 0.22)
const TELHA := Color(0.5, 0.29, 0.22)
const MADEIRA := Color(0.33, 0.23, 0.15)
const BRONZE := Color(0.5, 0.38, 0.2)
const VAO := Color(0.09, 0.08, 0.09)
const JANELA_ACESA := Color(0.95, 0.7, 0.36)
const GRAMA := Color(0.36, 0.42, 0.24)
const FOLHA := Color(0.26, 0.36, 0.23)
## O que a faca cortou: paredes e chão vistos de lado.
const CORTE := Color(0.17, 0.14, 0.13)
const CALCARIO := Color(0.7, 0.66, 0.57)
## A barra pintada embaixo das paredes da rua.
const BARRA_PINTADA := Color(0.4, 0.17, 0.13)

const AGUA := Color(0.3, 0.46, 0.55)

const FRENTE := 1.7
const PAREDE := -1.25
const LARGURA_DO_VAO := 1.3
const ALTO_DO_VAO := 2.3


## O material de cada cor. Uma cor mais clara ou mais escura que estas continua sendo da mesma família.
const FAMILIAS: Dictionary[Color, String] = {
	REBOCO: "reboco", REBOCO_ESCURO: "reboco", TIJOLO: "tijolo", PEDRA: "pedra", MARMORE: "marmore",
	MARMORE_ESCURO: "marmore_de_cor", MARMORE_AMARELO: "marmore_de_cor", MARMORE_VERDE: "marmore_de_cor",
	PORFIRO: "marmore_de_cor", TELHA: "telha", MADEIRA: "madeira", BRONZE: "metal", VAO: "vao", JANELA_ACESA: "janela",
	CALCARIO: "calcario", BARRA_PINTADA: "reboco_de_dentro",
	GRAMA: "mato", FOLHA: "mato", CORTE: "terra", AGUA: "agua",
}
## Estes têm juntas de laje; uma peça pequena demais para elas usa a versão lisa.
const COM_JUNTAS: Dictionary[String, String] = {"pedra": "pedra_lisa", "marmore": "marmore_liso", "calcario": "calcario_liso", "molhada": "pedra_lisa"}
const COM_VEIO: Array[String] = ["madeira", "tabua"]
const PECAS := "res://arte/modelos/cenario/roma/%s.gltf"
## Cada malha cobre só este pedaço da linha, para o que está longe da câmera não ser desenhado.
const TRECHO := 18.0
const QUINA := 0.014
const JANELAS: Array[String] = ["janela_aberta", "janela_fechada", "janela_meio_aberta", "janela_fechada"]

static var _malhas_das_pecas: Dictionary[String, Array] = {}

## Cores que só este lugar tem, e o material de cada uma. Preencher antes de comecar().
var _da_casa: Dictionary[Color, String] = {}
var _pecas: Dictionary[String, Array] = {}
var _da_familia: Dictionary[Color, String] = {}
var _sorte_da_obra := RandomNumberGenerator.new()


func comecar() -> void:
	super()
	_pecas.clear()
	_da_familia.clear()
	_sorte_da_obra.seed = 17


## Em vez de uma cor lisa por malha: a quina quebrada, a tinta em cada vértice e o material da família dela.
func malha(forma: Mesh, onde: Transform3D, cor: Color, camada := CAMADA_GERAL) -> void:
	if not aparece:
		return
	if cor.a < 1.0:
		super(forma, onde, cor, camada)
		return
	var familia := _familia_de(cor)
	var tinta := cor.srgb_to_linear()
	var pronta := forma
	if forma is BoxMesh:
		var tamanho := (forma as BoxMesh).size
		if COM_JUNTAS.has(familia) and _pequena(tamanho):
			familia = COM_JUNTAS[familia]
		tinta.a = 0.0
		if COM_VEIO.has(familia):
			tinta.a = 0.25 * (onde.basis * _eixo_comprido(tamanho)).abs().max_axis_index() + 0.25 + _sorte_da_obra.randf_range(0.01, 0.24)
		pronta = _caixa_lascada(tamanho, tinta)
	else:
		tinta.a = 0.51 if COM_VEIO.has(familia) else 0.0
		if COM_JUNTAS.has(familia) and not forma is ArrayMesh:
			familia = COM_JUNTAS[familia]
		pronta = _tingida(forma, tinta)
	var chave := "%s|%d|%d" % [familia, camada, floori((onde.origin.x) / TRECHO)]
	if not _malhas.has(chave):
		var ferramenta := SurfaceTool.new()
		ferramenta.begin(Mesh.PRIMITIVE_TRIANGLES)
		_malhas[chave] = ferramenta
	_malhas[chave].append_from(pronta, 0, onde)


func terminar() -> void:
	var transparentes: Dictionary[String, SurfaceTool] = {}
	for chave in _malhas:
		if _cores.has(chave):
			transparentes[chave] = _malhas[chave]
			continue
		var no := MeshInstance3D.new()
		no.mesh = _malhas[chave].commit()
		no.material_override = _obra(chave.get_slice("|", 0))
		no.layers = int(chave.get_slice("|", 1))
		add_child(no)
	_malhas = transparentes
	super()
	_assentar_as_pecas()


## Guarda um modelo repetido para ser desenhado de uma vez só com os iguais a ele. "trocas" muda os materiais dele.
func peca(nome: String, onde: Transform3D, trocas := {}, com_sombra := true) -> void:
	if not aparece:
		return
	var chave := "%s|%d|%s|%s" % [nome, floori(onde.origin.x / TRECHO), com_sombra, var_to_str(trocas) if not trocas.is_empty() else ""]
	if not _pecas.has(chave):
		_pecas[chave] = [nome, trocas, com_sombra, [] as Array[Transform3D]]
	_pecas[chave][3].append(onde)


func _assentar_as_pecas() -> void:
	for ficha: Array in _pecas.values():
		var lugares: Array[Transform3D] = ficha[3]
		for parte: Array in _malhas_de(ficha[0], ficha[1]):
			var varias := MultiMesh.new()
			varias.transform_format = MultiMesh.TRANSFORM_3D
			varias.mesh = parte[0]
			varias.instance_count = lugares.size()
			for i in lugares.size():
				varias.set_instance_transform(i, lugares[i] * (parte[1] as Transform3D))
			var no := MultiMeshInstance3D.new()
			no.multimesh = varias
			if not ficha[2]:
				no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(no)
	_pecas.clear()


## As malhas de um modelo, já com os materiais finais, e o lugar de cada uma dentro dele.
static func _malhas_de(nome: String, trocas: Dictionary) -> Array:
	var chave := nome + (var_to_str(trocas) if not trocas.is_empty() else "")
	if not _malhas_das_pecas.has(chave):
		var partes := []
		var caminho := nome if nome.begins_with("res://") else PECAS % nome
		var modelo := (load(caminho) as PackedScene).instantiate()
		for dela: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
			var nova := dela.mesh.duplicate() as ArrayMesh
			for i in range(nova.get_surface_count() - 1, -1, -1):
				var antiga := nova.surface_get_material(i)
				# Trocar um material por "" tira do modelo as partes feitas dele.
				if trocas.get(antiga.resource_name) is String and trocas[antiga.resource_name] == "":
					nova.surface_remove(i)
					continue
				var troca: Variant = trocas.get(antiga.resource_name, antiga.resource_name)
				var material := troca as Material if troca is Material else Mercado.material(troca)
				if material != null:
					nova.surface_set_material(i, material)
			var onde := dela.transform
			var acima := dela.get_parent() as Node3D
			while acima != null:
				onde = acima.transform * onde
				acima = acima.get_parent() as Node3D
			partes.append([nova, onde])
		modelo.free()
		_malhas_das_pecas[chave] = partes
	return _malhas_das_pecas[chave]


static func _obra(familia: String) -> Material:
	match familia:
		"vao":
			return Mercado.material("vao_escuro")
		"janela":
			return Mercado.material("janela_acesa")
		"agua":
			return Mercado.material("agua_quieta")
		"agua_escura":
			return Mercado.material("agua_da_cloaca")
		"limo":
			return Mercado.material("limo_molhado")
		"ceu":
			return Mercado.material("ceu_na_janela")
	return Mercado.material("obra_" + familia)


## A cor-mãe mais próxima, vendo se esta é ela mesma escurecida ou clareada.
func _familia_de(cor: Color) -> String:
	if _da_familia.has(cor):
		return _da_familia[cor]
	var melhor := "lisa"
	var menor := 0.03
	for lista: Dictionary[Color, String] in [_da_casa, FAMILIAS]:
		for mae: Color in lista:
			var erro := minf(_espalhamento(Vector3(cor.r / mae.r, cor.g / mae.g, cor.b / mae.b)),
				_espalhamento(Vector3((1 - cor.r) / (1 - mae.r), (1 - cor.g) / (1 - mae.g), (1 - cor.b) / (1 - mae.b))))
			if erro < menor - 0.0005:
				menor = erro
				melhor = lista[mae]
	_da_familia[cor] = melhor
	return melhor


static func _espalhamento(razao: Vector3) -> float:
	return razao[razao.max_axis_index()] - razao[razao.min_axis_index()] if razao[razao.max_axis_index()] < 1.02 else 9.0


static func _pequena(tamanho: Vector3) -> bool:
	return tamanho.x + tamanho.y + tamanho.z - tamanho[tamanho.min_axis_index()] < 2.4 or tamanho.max_axis_index() == 1 and tamanho.x < 1.2


static func _eixo_comprido(tamanho: Vector3) -> Vector3:
	var eixo := Vector3.ZERO
	eixo[tamanho.max_axis_index()] = 1.0
	return eixo


static func _tingida(forma: Mesh, tinta: Color) -> ArrayMesh:
	var dados := forma.surface_get_arrays(0)
	var cores := PackedColorArray()
	cores.resize((dados[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	cores.fill(tinta)
	return _so_o_que_se_usa(dados[Mesh.ARRAY_VERTEX], dados[Mesh.ARRAY_NORMAL], cores, dados[Mesh.ARRAY_INDEX])


static func _so_o_que_se_usa(pontos: PackedVector3Array, normais: PackedVector3Array, cores: PackedColorArray, ordem: PackedInt32Array) -> ArrayMesh:
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pontos
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_COLOR] = cores
	dados[Mesh.ARRAY_INDEX] = ordem
	var pronta := ArrayMesh.new()
	pronta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	return pronta


static var _ordem_da_caixa := PackedInt32Array()


## Caixa com as quinas quebradas. São 24 pontos, 4 por face; as tiras das quinas usam os mesmos pontos.
static func _caixa_lascada(tamanho: Vector3, tinta: Color) -> ArrayMesh:
	var meio := tamanho / 2.0
	var quina := minf(QUINA, tamanho[tamanho.min_axis_index()] * 0.2)
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	for eixo in 3:
		var a := (eixo + 1) % 3
		var b := (eixo + 2) % 3
		for sinal: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[eixo] = sinal
			for canto: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var ponto := Vector3.ZERO
				ponto[eixo] = sinal * meio[eixo]
				ponto[a] = canto.x * (meio[a] - quina)
				ponto[b] = canto.y * (meio[b] - quina)
				pontos.append(ponto)
				normais.append(normal)
				cores.append(tinta)
	if _ordem_da_caixa.is_empty():
		_ordem_da_caixa = _ordenar_a_caixa()
	return _so_o_que_se_usa(pontos, normais, cores, _ordem_da_caixa)


## Quem é vizinho de quem é igual em qualquer caixa, então isto só é contado uma vez.
static func _ordenar_a_caixa() -> PackedInt32Array:
	var indice := {}
	var i := 0
	for eixo in 3:
		for sinal: int in [-1, 1]:
			for canto: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var sinais := Vector3i.ZERO
				sinais[eixo] = sinal
				sinais[(eixo + 1) % 3] = canto.x
				sinais[(eixo + 2) % 3] = canto.y
				indice[[eixo, sinais]] = i
				i += 1
	var ordem := PackedInt32Array()
	# Os sinais dizem para onde cada triângulo olha; o Godot desenha a frente no sentido horário.
	var juntar := func(voltas: Array) -> void:
		var lugares: Array[Vector3] = []
		var fora := Vector3.ZERO
		for ponta: Array in voltas:
			var lugar := Vector3(ponta[1])
			for e in 3:
				if e != ponta[0]:
					lugar[e] *= 0.9
			lugares.append(lugar)
			fora += Vector3(ponta[1])
		for k in range(1, voltas.size() - 1):
			var trinca := [0, k, k + 1]
			if (lugares[k] - lugares[0]).cross(lugares[k + 1] - lugares[0]).dot(fora) > 0.0:
				trinca = [0, k + 1, k]
			for t: int in trinca:
				ordem.append(indice[voltas[t]])
	for eixo in 3:
		var a := (eixo + 1) % 3
		var b := (eixo + 2) % 3
		for s: int in [-1, 1]:
			var face := []
			for canto: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var sinais := Vector3i.ZERO
				sinais[eixo] = s
				sinais[a] = canto.x
				sinais[b] = canto.y
				face.append([eixo, sinais])
			juntar.call(face)
			# A quina que corre ao longo de "eixo", entre as faces a e b.
			for t: int in [-1, 1]:
				var um := Vector3i.ZERO
				um[a] = s
				um[b] = t
				var outro := um
				um[eixo] = -1
				outro[eixo] = 1
				juntar.call([[a, um], [a, outro], [b, outro], [b, um]])
	for x: int in [-1, 1]:
		for y: int in [-1, 1]:
			for z: int in [-1, 1]:
				juntar.call([[0, Vector3i(x, y, z)], [1, Vector3i(x, y, z)], [2, Vector3i(x, y, z)]])
	return ordem


## Chão com a face cortada virada para a câmera.
func chao(de_x: float, ate_x: float, y: float, cor: Color, fundo := -8.0, baixo := -6.0) -> void:
	bloco(Rect2(de_x, fundo, ate_x - de_x, FRENTE - fundo), y - 0.6, y, cor)
	bloco(Rect2(de_x, FRENTE - 1.0, ate_x - de_x, 1.02), y + baixo, y - 0.6, CORTE, false)


## Parede entre a câmera de lado e a sala. Só aparece para quem está dentro, então as tomadas internas não mostram o céu.
func parede_da_frente(de_x: float, ate_x: float, y: float, alto: float, z: float, cor: Color) -> void:
	var plano := QuadMesh.new()
	plano.size = Vector2(ate_x - de_x, alto)
	malha(plano, Transform3D(Basis(Vector3.UP, PI), Vector3((de_x + ate_x) / 2.0, y + alto / 2.0, z)), cor)


## Pedras da rua: basalto de muitos lados, com a calçada junto da parede. As lajes de mármore já vêm no material do chão.
func pedras(de_x: float, ate_x: float, y: float, cor: Color, _semente: int, _por_metro := 2.2) -> void:
	if _familia_de(cor) != "pedra":
		return
	const COMPRIDO := 7.92
	var quantos := maxi(roundi((ate_x - de_x) / COMPRIDO), 1)
	var estica := (ate_x - de_x) / quantos / COMPRIDO
	for i in quantos:
		peca("calcamento", Transform3D(Basis.from_scale(Vector3(estica, 1, 1)), Vector3(de_x + COMPRIDO * estica * i, y + 0.012, 0)), {}, false)


## Parede de prédio ao longo da rua, com vãos de porta fundos (os x em "portas") e janelas nos andares de cima.
func fachada(de_x: float, ate_x: float, y: float, alto: float, cor: Color, portas: Array = [], semente := 1, com_colisao := true) -> void:
	var largura := ate_x - de_x
	var vaos: Array[Rect2] = []
	var cursor := de_x
	for x: float in portas:
		if com_colisao:
			_so_colisao(cursor, x - LARGURA_DO_VAO / 2.0, y)
		cursor = x + LARGURA_DO_VAO / 2.0
		vaos.append(Rect2(x - LARGURA_DO_VAO / 2.0, y, LARGURA_DO_VAO, ALTO_DO_VAO))
		peca("porta_de_predio", Transform3D(Basis.IDENTITY, Vector3(x, y, PAREDE)))
	if com_colisao:
		_so_colisao(cursor, ate_x, y)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	var andar := y + 3.4
	while andar + 1.2 < y + alto:
		bloco(Rect2(de_x, PAREDE - 0.05, largura, 0.11), andar - 0.45, andar - 0.33, CALCARIO, false)
		var x := de_x + 0.9
		while x + 0.8 < ate_x:
			var acesa := sorte.randf() < 0.12
			vaos.append(Rect2(x, andar, 0.76, 1.15))
			peca("janela_acesa" if acesa else JANELAS[sorte.randi() % 4], Transform3D(Basis.IDENTITY, Vector3(x + 0.38, andar, PAREDE)))
			x += sorte.randf_range(1.8, 2.7)
		andar += 2.7
	pano(Rect2(de_x, y, largura, alto), PAREDE, cor, vaos)
	pano(Rect2(de_x, y, largura, 1.15), PAREDE + 0.012, BARRA_PINTADA, vaos)
	bloco(Rect2(de_x, PAREDE - 0.98, largura, 0.06), y, y + alto, VAO, false)
	for x: float in [de_x, ate_x - 0.05]:
		bloco(Rect2(x, PAREDE - 0.95, 0.05, 0.94), y, y + alto, cor, false)
	bloco(Rect2(de_x, PAREDE - 0.9, largura, 1.12), y + alto, y + alto + 0.14, CALCARIO, false)
	_beira(de_x, ate_x, y + alto + 0.28, PAREDE + 0.34)


## Parede lisa virada para a câmera, com buracos onde ficam portas e janelas.
func pano(area: Rect2, z: float, cor: Color, vaos: Array[Rect2] = []) -> void:
	var alturas: Array[float] = [area.position.y, area.end.y]
	for vao in vaos:
		for y: float in [vao.position.y, vao.end.y]:
			if y > area.position.y and y < area.end.y and not alturas.has(y):
				alturas.append(y)
	alturas.sort()
	for i in alturas.size() - 1:
		var meio := (alturas[i] + alturas[i + 1]) / 2.0
		var na_faixa := vaos.filter(func(v: Rect2) -> bool: return v.position.y < meio and v.end.y > meio)
		na_faixa.sort_custom(func(um: Rect2, outro: Rect2) -> bool: return um.position.x < outro.position.x)
		var x := area.position.x
		for vao: Rect2 in na_faixa + [Rect2(area.end.x, 0, 0, 0)]:
			if vao.position.x - x > 0.005:
				var quadro := QuadMesh.new()
				quadro.size = Vector2(vao.position.x - x, alturas[i + 1] - alturas[i])
				malha(quadro, Transform3D(Basis.IDENTITY, Vector3((x + vao.position.x) / 2.0, meio, z)), cor)
			x = maxf(x, vao.end.x)


func _so_colisao(de_x: float, ate_x: float, y: float) -> void:
	var forma := BoxShape3D.new()
	forma.size = Vector3(ate_x - de_x, ALTO_DO_VAO, 0.9)
	colisao(forma, Transform3D(Basis.IDENTITY, Vector3((de_x + ate_x) / 2.0, y + ALTO_DO_VAO / 2.0, PAREDE - 0.45)))


## Uma fileira de telhas, na ponta de um telhado ou em cima de um muro.
func _beira(de_x: float, ate_x: float, y: float, z: float) -> void:
	var quantos := maxi(roundi((ate_x - de_x) / 3.0), 1)
	var estica := (ate_x - de_x) / quantos / 3.0
	for i in quantos:
		peca("beira", Transform3D(Basis.from_scale(Vector3(estica, 1, 1)), Vector3(de_x + 3.0 * estica * i, y, z)))


## Pilar quadrado perto da parede, com espaço para alguém atrás.
func pilar(x: float, y: float, alto: float, cor: Color, z := -0.85) -> void:
	bloco(Rect2(x - 0.42, z - 0.2, 0.84, 0.4), y, y + 0.25, cor.darkened(0.15), false)
	bloco(Rect2(x - 0.34, z - 0.16, 0.68, 0.32), y + 0.25, y + alto - 0.25, cor, false)
	bloco(Rect2(x - 0.42, z - 0.2, 0.84, 0.4), y + alto - 0.25, y + alto, cor.lightened(0.08), false)


## Coluna coríntia. O fuste é da pedra pedida; base e capitel são sempre brancos.
func coluna(x: float, y: float, z: float, alto: float, cor: Color, raio := 0.24, _base := MARMORE) -> void:
	var estica := Vector3(raio / 0.2, alto / 3.6, raio / 0.2)
	peca("coluna", Transform3D(Basis.from_scale(estica), Vector3(x, y, z)), {} if _familia_de(cor) == "marmore_de_cor" else {"marmore_amarelo": "marmore_polido"})


## Lance de degraus que sobe para a direita (ou desce, se ate.y for menor), com o corte por baixo.
func lance(de: Vector2, ate: Vector2, cor: Color, fundo := -1.6) -> void:
	var largura := FRENTE - fundo
	var meio := (FRENTE + fundo) / 2.0
	escada(Vector3(de.x, de.y, meio), Vector3(ate.x, ate.y, meio), largura, cor)
	var quantos := maxi(roundi(absf(ate.y - de.y) / DEGRAU), 1)
	for i in quantos:
		var x := lerpf(de.x, ate.x, float(i) / quantos)
		var topo := lerpf(de.y, ate.y, (i + 0.5) / quantos) - 0.5
		var baixo := minf(de.y, ate.y) - 4.0
		bloco(Rect2(x, FRENTE - 1.0, (ate.x - de.x) / quantos + 0.01, 1.01), baixo, topo, CORTE, false)


## Telhado de telhas que cai para a câmera, atrás da parede.
func telhado(de_x: float, ate_x: float, y: float, z: float, fundo := 3.0) -> void:
	var quantos := maxi(roundi((ate_x - de_x) / 3.0), 1)
	var estica := (ate_x - de_x) / quantos / 3.0
	var agua := fundo * 1.08 / 3.1623
	var beirada := Vector3(0, y + 0.45 - agua * 0.5, z - fundo / 2.0 + agua * 1.5)
	for i in quantos:
		var x := de_x + 3.0 * estica * i
		peca("telhas", Transform3D(Basis.from_scale(Vector3(estica, agua, agua)), beirada + Vector3(x, 0, 0)))
		peca("cumeeira_de_telhas", Transform3D(Basis.from_scale(Vector3(estica, 1, 1)), beirada + Vector3(x, agua, -3.0 * agua)))


## Chaminé ou caixa de ar no telhado, onde dá para se encolher.
func anteparo(x: float, y: float, _cor := TIJOLO) -> void:
	peca("chamine", Transform3D(Basis.IDENTITY, Vector3(x, y, -0.85)))


## Tocha presa na parede, com a luz dela.
func tocha(onde: Vector3, energia := 2.2, alcance := 7.0, cor := Color(1.0, 0.66, 0.34)) -> OmniLight3D:
	peca("tocha", Transform3D(Basis.IDENTITY, onde), {}, false)
	var fogo := QuadMesh.new()
	fogo.size = Vector2(0.24, 0.5)
	fogo.center_offset = Vector3(0, 0.17, 0)
	fogo.material = Mercado.material("chama")
	var chama := MeshInstance3D.new()
	chama.mesh = fogo
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.position = onde
	add_child(chama)
	return luz(onde + Vector3(0, 0.25, 0.25), energia, alcance, cor, true)


## Chama pequena, de vela ou lamparina.
func _vela(onde: Vector3, alta := 0.13) -> void:
	var fogo := QuadMesh.new()
	fogo.size = Vector2(alta * 0.46, alta)
	fogo.center_offset = Vector3(0, alta * 0.27, 0)
	fogo.material = Mercado.material("chama")
	var chama := MeshInstance3D.new()
	chama.mesh = fogo
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.position = onde
	add_child(chama)


## Fio de água que cai da bica; "onde" é o meio dele.
func _jorro(onde: Vector3, alto: float) -> void:
	var fio := CylinderMesh.new()
	fio.top_radius = 0.028
	fio.bottom_radius = 0.028
	fio.height = alto
	fio.radial_segments = 12
	fio.rings = 24
	fio.cap_top = false
	fio.cap_bottom = false
	fio.material = Mercado.material("jorro")
	var no := MeshInstance3D.new()
	no.mesh = fio
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.position = onde
	add_child(no)


## Luz sem chama: o que volta das paredes, o luar que entra.
func luz(onde: Vector3, energia: float, alcance: float, cor := Color(1.0, 0.7, 0.42), de_fogo := false) -> OmniLight3D:
	var lume := LuzDeFogo.new() if de_fogo else OmniLight3D.new()
	lume.position = onde
	lume.light_color = cor
	lume.light_energy = energia
	lume.light_specular = 0.4 if de_fogo else 0.1
	lume.light_volumetric_fog_energy = 0.5 if de_fogo else 0.0
	lume.omni_range = alcance
	add_child(lume)
	return lume


func escada_de_mao(x: float, y: float, alto: float) -> void:
	var nova: Escada = (load("res://cenas/escada.tscn") as PackedScene).instantiate()
	nova.altura = alto
	nova.aparece = false
	nova.position = Vector3(x, y, 0)
	add_child(nova)
	for lado: float in [-0.35, 0.35]:
		caixa(Vector3(x + lado, y + (alto + 0.8) / 2.0, -0.6), Vector3(0.085, alto + 0.8, 0.075), MADEIRA.lightened(0.12), false)
	for i in int(alto / 0.4):
		caixa(Vector3(x, y + 0.3 + i * 0.4, -0.6), Vector3(0.78, 0.055, 0.05), MADEIRA.lightened(0.2), false)


## Tablado fino: dá para subir por baixo.
func tablado(de_x: float, ate_x: float, y: float) -> void:
	var novo: Plataforma = (load("res://cenas/plataforma.tscn") as PackedScene).instantiate()
	novo.tamanho = Vector3(ate_x - de_x, 0.14, 2.6)
	novo.aparece = false
	novo.position = Vector3((de_x + ate_x) / 2.0, y, 0)
	add_child(novo)
	var tabuas := maxi(roundi((ate_x - de_x) / 0.24), 1)
	var larga := (ate_x - de_x) / tabuas
	for i in tabuas:
		bloco(Rect2(de_x + larga * i + 0.004, -1.3 + 0.03 * (i % 3), larga - 0.008, 2.58), y - 0.05, y, MADEIRA.lightened(0.06 * (i % 3)), false)
	for z: float in [-1.0, 0.0, 1.0]:
		bloco(Rect2(de_x, z - 0.05, ate_x - de_x, 0.1), y - 0.15, y - 0.05, MADEIRA, false)


## Janela solta numa parede sem vão: o fundo dela fica na parede, em z, e os batentes saem para fora. "de_x" é o lado esquerdo.
func janela(de_x: float, y: float, z: float, qual: int, acesa := false, tamanho := 1.0) -> void:
	peca("janela_acesa" if acesa else JANELAS[posmod(qual, 4)], Transform3D(Basis.from_scale(Vector3(tamanho, tamanho, 0.6)), Vector3(de_x + 0.38 * tamanho, y, z + 0.19)))


## Um dos nove prédios modelados da rua do mercado, com a frente em z e o lado esquerdo em x. Têm de 8 a 11 m de largura.
func predio(qual: int, x: float, y: float, z: float, giro := 0.0) -> void:
	const ESQUERDAS: Array[float] = [-16.2, -6.4, 2.8, 10.6, 19.2, 34.8, 44.4, 53.7, 61.6]
	peca("res://arte/modelos/cenario/mercado/predio_%d.gltf" % qual,
		Transform3D(Basis(Vector3.UP, giro), Vector3(x, y, z)) * Transform3D(Basis.IDENTITY, Vector3(-ESQUERDAS[qual - 1], 0, 5.0)))


## Corda com roupa, atravessada na frente das janelas.
func varal(x: float, y: float, z: float, largura: float, sorteio: int) -> void:
	if not aparece:
		return
	var novo := Varal.new()
	novo.largura = largura
	novo.sorteio = sorteio
	novo.position = Vector3(x, y, z)
	add_child(novo)


## Um objeto já modelado de outra cena, pelo caminho dentro de arte/modelos.
func coisa(caminho: String, onde: Vector3, giro := 0.0, escala := 1.0, trocas := {}) -> void:
	peca("res://arte/modelos/%s.gltf" % caminho, Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * escala), onde), trocas)


## Uma das estátuas da casa de Cromácio, inteira. No tamanho 1 ela tem 1,85 m.
func deus(quem: String, onde: Vector3, tamanho := 1.0, trocas := {}) -> void:
	if not aparece:
		return
	var modelo := (load("res://arte/modelos/cenario/casa_do_prefeito/deus_%s.glb" % quem) as PackedScene).instantiate() as Node3D
	for pedaco: Node in modelo.get_children():
		if pedaco.name != "Inteira":
			pedaco.free()
	Mercado.gastar(modelo, trocas)
	modelo.position = onde
	modelo.scale = Vector3.ONE * tamanho
	add_child(modelo)


func vaso(x: float, y: float, z: float, planta := true) -> void:
	var qual := "casa_romana/vaso_com_louro" if planta else "mercado/vaso_a"
	peca("res://arte/modelos/cenario/%s.gltf" % qual, Transform3D(Basis(Vector3.UP, x * 2.3), Vector3(x, y, z)))


func anfora(x: float, y: float, z: float) -> void:
	var qual := absi(roundi(x * 10.0)) % 3
	peca("anfora_bojuda" if qual == 1 else "anfora", Transform3D(Basis(Vector3.UP, 0.35 * sin(x * 7.0)).scaled(Vector3.ONE * (1.0 + 0.08 * sin(x * 3.1))), Vector3(x, y, z)))
