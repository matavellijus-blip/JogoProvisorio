@tool
class_name Mercado
extends ConstrutorBlocos
## Rua de mercado da Roma antiga em blocos cinzas: prédios altos com lojas embaixo, padaria com moinho e
## forno, galeria de madeira com o depósito embaixo e a fonte pública.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.
## Medidas conferidas: lojas de Óstia (vão largo, tábuas verticais, jirau) e fontes de Pompeia
## (tanque de lajes, com um bloco de pé e a bica). As fontes estão no roteiro da fase.

const RUA := Color(0.36, 0.36, 0.37)
const PEDRA := Color(0.68, 0.66, 0.61)
const TIJOLO := Color(0.62, 0.42, 0.32)
const REBOCO := Color(0.76, 0.69, 0.57)
const OCRE := Color(0.74, 0.58, 0.38)
const ROSADO := Color(0.7, 0.52, 0.44)
const TELHA := Color(0.55, 0.32, 0.24)
const VAO := Color(0.12, 0.1, 0.09)
const FUNDO := Color(0.24, 0.2, 0.17)
const MADEIRA := Color(0.42, 0.31, 0.2)
const MADEIRA_CLARA := Color(0.55, 0.43, 0.29)
const MOINHO := Color(0.42, 0.41, 0.4)
const AGUA := Color(0.3, 0.45, 0.52)
const BRASA := Color(0.95, 0.5, 0.18)
const PANOS: Array[Color] = [
	Color(0.85, 0.8, 0.7), Color(0.62, 0.28, 0.2), Color(0.72, 0.58, 0.32), Color(0.4, 0.46, 0.54), Color(0.55, 0.42, 0.3)]

const ESQUERDA := -16.0
const DIREITA := 72.0
## Onde começa a parede dos prédios.
const FACHADA := -5.0
const TERREO := 3.9
const ANDAR := 2.9

const X_DA_VERDURA := 8.0
const X_DO_ALTAR_DA_RUA := 11.0
const X_DA_PADARIA := 15.6
const GALERIA := Rect2(19.4, -5.0, 8.2, 5.6)
const ALTURA_DA_GALERIA := 3.3
const X_DO_DEPOSITO := 23.6
const X_DO_BANCO_DO_VELHO := 26.4
const X_DA_CARROCA := 30.2
const X_DA_OBRA := 33.6
const X_DO_BANCO_DA_MULHER := 37.0
const FONTE := Vector3(47.4, 0, -1.6)
const X_DO_OLEIRO := 51.6

## Portas por onde o povo entra e sai.
const PORTAS: Array[float] = [4.2, 12.3, 28.4, 38.4, 49.3, 56.0]


func _ready() -> void:
	comecar()
	_chao()
	# x, largura, andares, cor
	_predio(-16.0, 9.6, 5, REBOCO)
	_predio(-6.2, 9.0, 4, TIJOLO)
	_predio(3.0, 7.6, 5, OCRE)
	_predio(10.8, 8.4, 4, REBOCO)
	_predio(19.4, 11.0, 5, TIJOLO)
	_predio(35.0, 9.4, 5, ROSADO)
	_predio(44.6, 7.8, 4, REBOCO)
	_predio(52.6, 9.0, 5, OCRE)
	_predio(61.8, 9.0, 4, TIJOLO)
	_palacio()
	for x in PORTAS:
		_porta(x)
	_verdureiro()
	_padaria()
	_galeria()
	_obra()
	_bancos()
	_fonte()
	_oleiro()
	_varais()
	terminar()


func _chao() -> void:
	bloco(Rect2(ESQUERDA, -40, DIREITA - ESQUERDA, 50), -1.0, 0.0, RUA)
	# Calçada junto às lojas, de enfeite: o povo anda na altura da rua.
	bloco(Rect2(ESQUERDA, FACHADA, DIREITA - ESQUERDA, 1.1), 0.0, 0.02, PEDRA.darkened(0.15), false)
	# Pedras grandes da rua, de tons diferentes.
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 11
	for i in 190:
		var x := sorte.randf_range(ESQUERDA, DIREITA)
		var z := sorte.randf_range(-3.7, 5.5)
		var lado := Vector3(sorte.randf_range(0.5, 1.0), 0.01, sorte.randf_range(0.45, 0.85))
		var tom := RUA.lightened(0.06) if i % 3 == 0 else (RUA.darkened(0.14) if i % 3 == 1 else RUA.lightened(0.13))
		caixa(Vector3(x, 0.001 + 0.00003 * i, z), lado, tom, false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(-0.3, 0.3)))


## Prédio de apartamentos: loja no térreo, janelas pequenas em cima, telhado de telha.
func _predio(x: float, largura: float, andares: int, cor: Color) -> void:
	var alto := TERREO + ANDAR * (andares - 1)
	bloco(Rect2(x, FACHADA - 8.0, largura, 8.0), 0.0, alto, cor, false)
	bloco(Rect2(x, FACHADA, largura, 0.05), 0.0, 1.0, cor.darkened(0.3), false)
	bloco(Rect2(x - 0.1, FACHADA, largura + 0.2, 0.22), TERREO - 0.3, TERREO - 0.08, cor.lightened(0.12), false)
	caixa(Vector3(x + largura / 2.0, alto + 0.2, FACHADA - 0.4), Vector3(largura + 0.6, 0.18, 2.4), TELHA, false, CAMADA_GERAL, Basis(Vector3.RIGHT, 0.3))
	var janelas := int(largura / 2.1)
	for andar in range(1, andares):
		var y := TERREO + ANDAR * (andar - 1) + 0.9
		for i in janelas:
			var meio := x + (i + 0.5) * largura / janelas
			bloco(Rect2(meio - 0.38, FACHADA, 0.76, 0.04), y, y + 1.15, VAO, false)
			if (i + andar) % 3 != 0:
				# Folhas de madeira abertas.
				for lado: float in [-0.6, 0.6]:
					bloco(Rect2(meio + lado - 0.19, FACHADA, 0.38, 0.09), y - 0.03, y + 1.18, MADEIRA, false)
		if andar == 1 and andares == 5:
			# Balcão de madeira no primeiro andar.
			bloco(Rect2(x + 0.6, FACHADA, largura - 1.2, 1.0), TERREO - 0.05, TERREO + 0.07, MADEIRA, false)
			bloco(Rect2(x + 0.6, FACHADA + 0.94, largura - 1.2, 0.06), TERREO + 0.75, TERREO + 0.83, MADEIRA, false)
			for i in 9:
				bloco(Rect2(x + 0.65 + i * (largura - 1.36) / 8.0, FACHADA + 0.94, 0.06, 0.06), TERREO, TERREO + 0.8, MADEIRA, false)


## O palácio na colina, longe, por cima da rua. Aparece no vão entre os prédios.
func _palacio() -> void:
	bloco(Rect2(6, -95, 70, 20), 0.0, 13.0, Color(0.58, 0.56, 0.5), false)
	bloco(Rect2(18, -90, 34, 12), 13.0, 25.0, PEDRA.lightened(0.1), false)
	for i in 9:
		bloco(Rect2(20.0 + i * 3.6, -78, 1.5, 0.1), 14.5, 22.5, PEDRA.darkened(0.35), false)
	caixa(Vector3(35, 25.6, -84), Vector3(36, 1.0, 14), TELHA, false)


func _porta(x: float) -> void:
	bloco(Rect2(x - 0.62, FACHADA, 1.24, 0.06), 0.0, 2.5, PEDRA, false)
	bloco(Rect2(x - 0.48, FACHADA, 0.96, 0.08), 0.0, 2.35, VAO, false)


## Vão largo de loja, com as tábuas que o fecham à noite encostadas ao lado e um toldo.
func _loja(x: float, largura: float, toldo: Color) -> void:
	bloco(Rect2(x - largura / 2.0 - 0.15, FACHADA, largura + 0.3, 0.05), 0.0, 3.1, PEDRA, false)
	bloco(Rect2(x - largura / 2.0, FACHADA, largura, 0.07), 0.0, 2.95, FUNDO, false)
	for i in 5:
		caixa(Vector3(x + largura / 2.0 + 0.22 + i * 0.13, 1.35, FACHADA + 0.22), Vector3(0.11, 2.7, 0.05), MADEIRA, false, CAMADA_GERAL, Basis(Vector3.RIGHT, -0.07))
	caixa(Vector3(x, 3.02, FACHADA + 1.05), Vector3(largura + 0.7, 0.05, 2.2), toldo, false, CAMADA_GERAL, Basis(Vector3.RIGHT, 0.2))
	for lado: float in [-1.0, 1.0]:
		cilindro(Vector3(x + lado * (largura / 2.0 + 0.25), 0, FACHADA + 2.05), 0.035, 2.82, MADEIRA, -1.0, 6, false)


func _verdureiro() -> void:
	_loja(7.4, 3.0, PANOS[1])
	bloco(Rect2(6.0, -3.5, 3.1, 0.75), 0.0, 0.88, MADEIRA, false)
	var cores: Array[Color] = [Color(0.35, 0.5, 0.25), Color(0.62, 0.2, 0.22), Color(0.8, 0.62, 0.25), Color(0.45, 0.56, 0.3)]
	for i in 4:
		var x := 6.4 + i * 0.75
		caixa(Vector3(x, 0.96, -3.12), Vector3(0.62, 0.16, 0.55), MADEIRA_CLARA, false)
		for k in 7:
			caixa(Vector3(x - 0.2 + 0.2 * (k % 3), 1.07 + 0.05 * (k % 2), -3.3 + 0.17 * (k / 3)), Vector3.ONE * 0.13, cores[i], false, CAMADA_GERAL, Basis(Vector3.UP, k * 0.7))
	for i in 3:
		cilindro(Vector3(4.9 + i * 0.1, 0, -3.9 + i * 0.6), 0.24, 0.42, MADEIRA_CLARA, 0.3, 10, false)


## Balcão na rua, prateleira de pães, o forno em cúpula aceso no fundo e o moinho de pedra ao lado.
func _padaria() -> void:
	_loja(15.6, 4.2, PANOS[2])
	bloco(Rect2(13.9, -3.5, 3.3, 0.8), 0.0, 0.95, TIJOLO, false)
	bloco(Rect2(13.8, -3.55, 3.5, 0.9), 0.95, 1.03, PEDRA, false)
	for i in 7:
		_pao(Vector3(14.15 + i * 0.3, 1.03, -3.25 + 0.3 * (i % 2)))
	bloco(Rect2(16.3, -4.9, 1.3, 0.35), 1.35, 1.41, MADEIRA, false)
	bloco(Rect2(16.3, -4.9, 1.3, 0.35), 1.85, 1.91, MADEIRA, false)
	for i in 6:
		_pao(Vector3(16.5 + 0.42 * (i % 3), 1.41 if i < 3 else 1.91, -4.7))
	# Forno.
	var cupula := SphereMesh.new()
	cupula.radius = 0.85
	cupula.height = 1.7
	cupula.radial_segments = 14
	cupula.rings = 7
	bloco(Rect2(13.75, -4.95, 1.8, 0.9), 0.0, 0.9, TIJOLO.darkened(0.1), false)
	malha(cupula, Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.5)), Vector3(14.65, 0.95, -4.55)), TIJOLO.darkened(0.15))
	bloco(Rect2(14.35, -4.16, 0.6, 0.06), 0.95, 1.35, BRASA, false)
	# Moinho em forma de ampulheta.
	var m := Vector3(18.6, 0, -3.9)
	cilindro(m, 0.62, 0.35, PEDRA.darkened(0.1), -1.0, 14, false)
	cilindro(m + Vector3(0, 0.35, 0), 0.4, 0.5, MOINHO, 0.17, 12, false)
	cilindro(m + Vector3(0, 0.85, 0), 0.17, 0.5, MOINHO, 0.4, 12, false)
	caixa(m + Vector3(0, 0.85, 0), Vector3(1.7, 0.09, 0.09), MADEIRA, false, CAMADA_GERAL, Basis(Vector3.UP, 0.5))


func _pao(onde: Vector3) -> void:
	cilindro(onde, 0.125, 0.07, Adereco.CROSTA, 0.09, 10, false)


## Galeria de madeira no primeiro andar. O piso é a Plataforma da cena; aqui vão os apoios e o depósito.
func _galeria() -> void:
	var y := ALTURA_DA_GALERIA
	for x: float in [19.55, 27.45]:
		for z: float in [0.5, -2.2]:
			bloco(Rect2(x - 0.07, z - 0.07, 0.14, 0.14), 0.0, y - 0.2, MADEIRA, false)
	bloco(Rect2(GALERIA.position.x, 0.44, GALERIA.size.x, 0.14), y - 0.36, y - 0.2, MADEIRA, false)
	# Parapeito nas pontas e no fundo.
	for x: float in [GALERIA.position.x, GALERIA.end.x - 0.08]:
		bloco(Rect2(x, GALERIA.position.y, 0.08, GALERIA.size.y), y + 0.85, y + 0.93, MADEIRA, false)
		for z: float in [-3.4, -1.6, 0.4]:
			bloco(Rect2(x, z, 0.08, 0.08), y, y + 0.9, MADEIRA, false)
	# Tanque e roupa da lavadeira.
	bloco(Rect2(22.1, -2.6, 1.3, 0.8), y, y + 0.55, PEDRA, false)
	bloco(Rect2(22.2, -2.5, 1.1, 0.6), y + 0.5, y + 0.56, AGUA, false)
	# Depósito da padaria.
	bloco(Rect2(X_DO_DEPOSITO - 1.35, FACHADA, 2.7, 0.06), 0.0, 2.85, PEDRA, false)
	bloco(Rect2(X_DO_DEPOSITO - 1.2, FACHADA, 2.4, 0.08), 0.0, 2.7, VAO, false)
	for i in 5:
		caixa(Vector3(X_DO_DEPOSITO + 1.5 + i * 0.13, 1.3, FACHADA + 0.22), Vector3(0.11, 2.6, 0.05), MADEIRA, false, CAMADA_GERAL, Basis(Vector3.RIGHT, -0.07))
	# Estrado onde os sacos são largados.
	bloco(Rect2(X_DO_DEPOSITO - 0.9, -2.0, 1.8, 1.1), 0.0, 0.1, MADEIRA_CLARA, false)
	# Carroça de duas rodas, com os varais no chão.
	var c := X_DA_CARROCA
	bloco(Rect2(c - 0.95, -2.3, 1.9, 1.3), 0.62, 0.72, MADEIRA, false)
	bloco(Rect2(c - 0.95, -2.3, 1.9, 0.06), 0.72, 1.05, MADEIRA, false)
	for z: float in [-2.4, -0.92]:
		var roda := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(c, 0.55, z))
		var disco := CylinderMesh.new()
		disco.top_radius = 0.55
		disco.bottom_radius = 0.55
		disco.height = 0.09
		disco.radial_segments = 18
		disco.rings = 1
		malha(disco, roda, MADEIRA.darkened(0.15))
		caixa(Vector3(c + 1.7, 0.36, z * 0.55 - 0.78), Vector3(1.6, 0.07, 0.07), MADEIRA, false, CAMADA_GERAL, Basis(Vector3.BACK, -0.38))


## Parede em conserto, com andaime e tijolos.
func _obra() -> void:
	bloco(Rect2(30.5, -6.4, 4.4, 1.2), 0.0, 1.7, TIJOLO, false)
	bloco(Rect2(30.5, -6.4, 1.6, 1.2), 1.7, 2.5, TIJOLO, false)
	for x: float in [32.3, 34.6]:
		cilindro(Vector3(x, 0, -4.4), 0.05, 4.2, MADEIRA, -1.0, 6, false)
	bloco(Rect2(32.1, -4.9, 2.7, 0.9), 1.9, 1.97, MADEIRA_CLARA, false)
	for i in 14:
		caixa(Vector3(34.4 + 0.24 * (i % 4), 0.06 + 0.11 * (i / 4), -2.6), Vector3(0.22, 0.1, 0.32), TIJOLO.lightened(0.08 * (i % 2)), false)
	cilindro(Vector3(32.4, 0, -2.4), 0.3, 0.3, PEDRA, 0.34, 12, false)


func _bancos() -> void:
	for x: float in [X_DO_BANCO_DO_VELHO, X_DO_BANCO_DA_MULHER]:
		bloco(Rect2(x - 0.75, -1.95, 1.5, 0.45), 0.4, 0.5, PEDRA, false)
		for lado: float in [-0.55, 0.4]:
			bloco(Rect2(x + lado, -1.9, 0.16, 0.36), 0.0, 0.4, PEDRA.darkened(0.12), false)


## Tanque de lajes com um bloco de pé, onde fica a carranca com a bica.
func _fonte() -> void:
	var f := FONTE
	for lado: float in [-0.95, 0.82]:
		bloco(Rect2(f.x + lado, f.z - 0.7, 0.13, 1.4), 0.0, 0.82, PEDRA, false)
	for z: float in [-0.7, 0.57]:
		bloco(Rect2(f.x - 0.95, f.z + z, 1.9, 0.13), 0.0, 0.82, PEDRA.lightened(0.05), false)
	bloco(Rect2(f.x - 0.82, f.z - 0.57, 1.64, 1.14), 0.0, 0.68, AGUA, false)
	bloco(Rect2(f.x - 0.3, f.z - 1.05, 0.6, 0.4), 0.0, 1.55, PEDRA.darkened(0.08), false)
	bloco(Rect2(f.x - 0.17, f.z - 0.66, 0.34, 0.08), 1.02, 1.36, PEDRA.lightened(0.1), false)
	bloco(Rect2(f.x - 0.035, f.z - 0.59, 0.07, 0.16), 1.1, 1.16, VAO, false)
	caixa(f + Vector3(0, 0.9, -0.42), Vector3(0.05, 0.46, 0.05), AGUA.lightened(0.35), false)
	# Respingos na rua.
	bloco(Rect2(f.x - 1.4, f.z + 0.7, 2.7, 0.9), 0.0, 0.013, RUA.darkened(0.3), false)


func _oleiro() -> void:
	_loja(51.9, 2.9, PANOS[3])
	bloco(Rect2(50.6, -3.4, 2.6, 0.7), 0.0, 0.75, MADEIRA, false)
	for i in 5:
		var x := 50.9 + i * 0.5
		cilindro(Vector3(x, 0.75, -3.05), 0.08, 0.17, Adereco.BARRO, 0.14, 10, false)
		cilindro(Vector3(x, 0.92, -3.05), 0.14, 0.14, Adereco.BARRO, 0.06, 10, false)
	for i in 4:
		cilindro(Vector3(53.7 + 0.42 * (i % 2), 0, -4.2 + 0.5 * (i / 2)), 0.1, 0.35, Adereco.BARRO.darkened(0.1), 0.18, 10, false)
		cilindro(Vector3(53.7 + 0.42 * (i % 2), 0.35, -4.2 + 0.5 * (i / 2)), 0.18, 0.4, Adereco.BARRO.darkened(0.1), 0.07, 10, false)


## Roupa estendida por cima da rua.
func _varais() -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	for varal: Vector3 in [Vector3(-3.5, 6.6, 8), Vector3(5.0, 5.7, 7), Vector3(11.5, 7.6, 7), Vector3(28.5, 7.2, 8), Vector3(38.0, 5.6, 7), Vector3(45.5, 7.4, 8), Vector3(54.0, 5.9, 8)]:
		var largura := varal.z
		caixa(Vector3(varal.x + largura / 2.0, varal.y, -3.2), Vector3(largura, 0.02, 0.02), MADEIRA, false)
		var x := varal.x + 0.4
		while x < varal.x + largura - 0.9:
			var pano := Vector3(sorte.randf_range(0.5, 1.1), sorte.randf_range(0.6, 1.25), 0.03)
			caixa(Vector3(x + pano.x / 2.0, varal.y - pano.y / 2.0, -3.2), pano, PANOS[sorte.randi() % PANOS.size()].lightened(0.08), false, CAMADA_GERAL, Basis(Vector3.RIGHT, sorte.randf_range(-0.12, 0.12)))
			x += pano.x + sorte.randf_range(0.12, 0.5)
