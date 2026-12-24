@tool
class_name RomaEmBlocos
extends ConstrutorBlocos
## Peças de cidade antiga em blocos cinzas, vistas de lado: chão cortado, fachadas com vãos de porta onde cabe
## um homem escondido, pilares, colunas, telhados, lances de escada e tochas. Cada lugar da fase herda daqui.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.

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

const FRENTE := 1.7
const PAREDE := -1.25
const LARGURA_DO_VAO := 1.3
const ALTO_DO_VAO := 2.3


## Chão com a face cortada virada para a câmera.
func chao(de_x: float, ate_x: float, y: float, cor: Color, fundo := -8.0, baixo := -6.0) -> void:
	bloco(Rect2(de_x, fundo, ate_x - de_x, FRENTE - fundo), y - 0.6, y, cor)
	bloco(Rect2(de_x, FRENTE - 1.0, ate_x - de_x, 1.02), y + baixo, y - 0.6, CORTE, false)


## Parede entre a câmera de lado e a sala. Só aparece para quem está dentro, então as tomadas internas não mostram o céu.
func parede_da_frente(de_x: float, ate_x: float, y: float, alto: float, z: float, cor: Color) -> void:
	var plano := QuadMesh.new()
	plano.size = Vector2(ate_x - de_x, alto)
	malha(plano, Transform3D(Basis(Vector3.UP, PI), Vector3((de_x + ate_x) / 2.0, y + alto / 2.0, z)), cor)


## Pedras da rua ou lajes do piso, desenhadas por cima do chão.
func pedras(de_x: float, ate_x: float, y: float, cor: Color, semente: int, por_metro := 2.2) -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	for i in int((ate_x - de_x) * por_metro):
		var tom := cor.lightened(0.07) if i % 2 == 0 else cor.darkened(0.14)
		var onde := Vector3(sorte.randf_range(de_x + 0.5, ate_x - 0.5), y + 0.003 + 0.00005 * i, sorte.randf_range(PAREDE + 0.35, FRENTE - 0.4))
		caixa(onde, Vector3(sorte.randf_range(0.5, 0.95), 0.012, sorte.randf_range(0.4, 0.8)), tom, false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(-0.25, 0.25)))


## Parede de prédio ao longo da rua, com vãos de porta fundos (os x em "portas") e janelas nos andares de cima.
func fachada(de_x: float, ate_x: float, y: float, alto: float, cor: Color, portas: Array = [], semente := 1, com_colisao := true) -> void:
	var cursor := de_x
	for x: float in portas:
		bloco(Rect2(cursor, PAREDE - 0.9, x - LARGURA_DO_VAO / 2.0 - cursor, 0.9), y, y + ALTO_DO_VAO, cor, com_colisao)
		cursor = x + LARGURA_DO_VAO / 2.0
		bloco(Rect2(x - LARGURA_DO_VAO / 2.0, PAREDE - 0.9, LARGURA_DO_VAO, 0.06), y, y + ALTO_DO_VAO, MADEIRA.darkened(0.25), false)
		for i in 3:
			bloco(Rect2(x - LARGURA_DO_VAO / 2.0 + 0.05, PAREDE - 0.84, LARGURA_DO_VAO - 0.1, 0.03), y + 0.35 + 0.75 * i, y + 0.45 + 0.75 * i, MADEIRA, false)
		bloco(Rect2(x - LARGURA_DO_VAO / 2.0 - 0.12, PAREDE - 0.02, 0.12, 0.1), y, y + ALTO_DO_VAO, cor.lightened(0.18), false)
		bloco(Rect2(x + LARGURA_DO_VAO / 2.0, PAREDE - 0.02, 0.12, 0.1), y, y + ALTO_DO_VAO, cor.lightened(0.18), false)
	bloco(Rect2(cursor, PAREDE - 0.9, ate_x - cursor, 0.9), y, y + ALTO_DO_VAO, cor, com_colisao)
	bloco(Rect2(de_x, PAREDE - 0.9, ate_x - de_x, 0.92), y + ALTO_DO_VAO, y + alto, cor, false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = semente
	var andar := y + 3.4
	while andar + 1.2 < y + alto:
		bloco(Rect2(de_x, PAREDE, ate_x - de_x, 0.08), andar - 0.45, andar - 0.33, cor.darkened(0.2), false)
		var x := de_x + 0.9
		while x + 0.8 < ate_x:
			var acesa := sorte.randf() < 0.12
			bloco(Rect2(x, PAREDE, 0.75, 0.05), andar, andar + 1.05, JANELA_ACESA if acesa else VAO, false)
			bloco(Rect2(x - 0.08, PAREDE, 0.91, 0.12), andar - 0.1, andar, cor.lightened(0.15), false)
			x += sorte.randf_range(1.8, 2.7)
		andar += 2.7


## Pilar quadrado perto da parede, com espaço para alguém atrás.
func pilar(x: float, y: float, alto: float, cor: Color, z := -0.85) -> void:
	bloco(Rect2(x - 0.42, z - 0.2, 0.84, 0.4), y, y + 0.25, cor.darkened(0.15), false)
	bloco(Rect2(x - 0.34, z - 0.16, 0.68, 0.32), y + 0.25, y + alto - 0.25, cor, false)
	bloco(Rect2(x - 0.42, z - 0.2, 0.84, 0.4), y + alto - 0.25, y + alto, cor.lightened(0.08), false)


func coluna(x: float, y: float, z: float, alto: float, cor: Color, raio := 0.24, base := MARMORE) -> void:
	bloco(Rect2(x - raio * 1.35, z - raio * 1.35, raio * 2.7, raio * 2.7), y, y + 0.18, base, false)
	cilindro(Vector3(x, y + 0.18, z), raio, alto - 0.6, cor, raio * 0.86, 14, false)
	cilindro(Vector3(x, y + alto - 0.42, z), raio * 0.9, 0.24, base, raio * 1.35, 12, false)
	bloco(Rect2(x - raio * 1.4, z - raio * 1.4, raio * 2.8, raio * 2.8), y + alto - 0.18, y + alto, base, false)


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
	var fileiras := int((ate_x - de_x) / 0.9)
	for i in fileiras:
		caixa(Vector3(de_x + 0.45 + 0.9 * i, y + 0.45, z - fundo / 2.0), Vector3(0.84, 0.12, fundo * 1.08), TELHA.lightened(0.05 * (i % 2)), false, CAMADA_GERAL, Basis(Vector3.RIGHT, 0.32))


## Chaminé ou caixa de ar no telhado, onde dá para se encolher.
func anteparo(x: float, y: float, cor := TIJOLO) -> void:
	bloco(Rect2(x - 0.55, -1.1, 1.1, 0.5), y, y + 1.75, cor, false)
	bloco(Rect2(x - 0.65, -1.2, 1.3, 0.7), y + 1.75, y + 1.9, cor.darkened(0.2), false)


## Tocha presa na parede, com a luz dela.
func tocha(onde: Vector3, energia := 2.2, alcance := 7.0, cor := Color(1.0, 0.66, 0.34)) -> OmniLight3D:
	caixa(onde + Vector3(0, -0.3, 0), Vector3(0.05, 0.5, 0.05), MADEIRA, false)
	caixa(onde + Vector3(0, -0.1, -0.12), Vector3(0.05, 0.05, 0.24), BRONZE, false)
	var chama := MeshInstance3D.new()
	var fogo := CylinderMesh.new()
	fogo.bottom_radius = 0.07
	fogo.top_radius = 0.0
	fogo.height = 0.3
	fogo.radial_segments = 7
	var brasa := StandardMaterial3D.new()
	brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brasa.albedo_color = Color(1, 0.74, 0.34)
	fogo.material = brasa
	chama.mesh = fogo
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chama.position = onde + Vector3(0, 0.08, 0)
	add_child(chama)
	return luz(onde + Vector3(0, 0.25, 0.25), energia, alcance, cor)


## Luz sem chama: o que volta das paredes, o luar que entra.
func luz(onde: Vector3, energia: float, alcance: float, cor := Color(1.0, 0.7, 0.42)) -> OmniLight3D:
	var lume := OmniLight3D.new()
	lume.position = onde
	lume.light_color = cor
	lume.light_energy = energia
	lume.omni_range = alcance
	add_child(lume)
	return lume


func escada_de_mao(x: float, y: float, alto: float) -> void:
	var nova: Escada = (load("res://cenas/escada.tscn") as PackedScene).instantiate()
	nova.altura = alto
	nova.position = Vector3(x, y, 0)
	add_child(nova)


## Tablado fino: dá para subir por baixo.
func tablado(de_x: float, ate_x: float, y: float) -> void:
	var novo: Plataforma = (load("res://cenas/plataforma.tscn") as PackedScene).instantiate()
	novo.tamanho = Vector3(ate_x - de_x, 0.14, 2.6)
	novo.position = Vector3((de_x + ate_x) / 2.0, y, 0)
	add_child(novo)


func vaso(x: float, y: float, z: float, planta := true) -> void:
	cilindro(Vector3(x, y, z), 0.2, 0.46, Color(0.56, 0.33, 0.23), 0.28, 12, false)
	if planta:
		var copa := SphereMesh.new()
		copa.radius = 0.38
		copa.height = 0.9
		copa.radial_segments = 8
		copa.rings = 4
		malha(copa, Transform3D(Basis.IDENTITY, Vector3(x, y + 0.85, z)), FOLHA)


func anfora(x: float, y: float, z: float) -> void:
	cilindro(Vector3(x, y, z), 0.05, 0.5, Color(0.66, 0.42, 0.28), 0.17, 10, false)
	cilindro(Vector3(x, y + 0.5, z), 0.17, 0.14, Color(0.66, 0.42, 0.28), 0.06, 10, false)
	cilindro(Vector3(x, y + 0.64, z), 0.05, 0.16, Color(0.7, 0.46, 0.31), 0.07, 10, false)
