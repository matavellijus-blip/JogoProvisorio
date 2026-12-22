@tool
class_name CasaDeCromacio
extends ConstrutorBlocos
## Casa rica da Roma antiga em blocos cinzas, cortada ao meio: rua, portão, pátio com colunas, sala de receber
## e a galeria dos deuses. x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.
## Desenho conferido nas casas ricas de Óstia do século IV (domus della Fortuna Annonaria): entrada, pátio
## cercado de colunas com estátuas e, no fundo, uma sala principal revestida de mármore.

const REBOCO := Color(0.72, 0.62, 0.5)
const PINTURA := Color(0.5, 0.2, 0.16)
const PINTURA_DA_SALA := Color(0.24, 0.31, 0.33)
const PINTURA_DA_GALERIA := Color(0.42, 0.18, 0.15)
const FILETE := Color(0.82, 0.68, 0.38)
const MARMORE := Color(0.8, 0.78, 0.73)
const MARMORE_ESCURO := Color(0.35, 0.36, 0.38)
const MARMORE_VERDE := Color(0.33, 0.41, 0.36)
const MARMORE_AMARELO := Color(0.72, 0.58, 0.36)
const RUA := Color(0.3, 0.3, 0.32)
const TELHA := Color(0.5, 0.29, 0.22)
const MADEIRA := Color(0.33, 0.23, 0.15)
const BRONZE := Color(0.5, 0.38, 0.2)
const VAO := Color(0.09, 0.08, 0.08)
const FOLHA := Color(0.26, 0.36, 0.23)
## O que a faca cortou: paredes e chão vistos de lado.
const CORTE := Color(0.17, 0.14, 0.13)

const ESQUERDA := -26.0
const X_DO_PORTAO := 0.0
const X_DA_SALA := 15.0
const X_DA_GALERIA := 24.0
## A porta que Cromácio olha e não explica: a sala de vidro, o segredo da fase.
const X_DO_FIM := 43.0
const FRENTE := 1.7
const BATENTE := -1.0
## Linha dos pedestais, na galeria e no pátio.
const Z_DAS_ESTATUAS := -1.5
const COLUNAS := -3.0
const FUNDO_DO_PATIO := -5.0
const FUNDO_DA_SALA := -4.4
const FUNDO_DA_GALERIA := -3.2
const ALTO_DO_PATIO := 3.7
const ALTO_DA_SALA := 4.3
const ALTO_DAS_PORTAS := 2.75

const X_DA_CADEIRA := 20.6
const X_DO_BANCO := 33.2
const X_DO_DEGRAU := 14.05


func _ready() -> void:
	comecar()
	_chao()
	_rua()
	_patio()
	_sala()
	_galeria()
	_paredes_da_frente()
	terminar()


func _chao() -> void:
	bloco(Rect2(ESQUERDA, -40, -ESQUERDA, 46), -1.0, 0.0, RUA)
	bloco(Rect2(0, -9, X_DO_FIM + 9, 9 + FRENTE), -1.2, 0.0, MARMORE.darkened(0.22))
	bloco(Rect2(0.0, FRENTE, X_DO_FIM + 9, 0.05), -6.0, 0.0, CORTE, false)
	bloco(Rect2(-0.05, FRENTE, 0.05, 6.0 - FRENTE), -6.0, 0.0, CORTE, false)
	bloco(Rect2(ESQUERDA, 6.0, -ESQUERDA, 0.05), -6.0, 0.0, CORTE, false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 8
	for i in 70:
		var onde := Vector3(sorte.randf_range(-13.0, -0.8), 0.001 + 0.00003 * i, sorte.randf_range(-12.0, 5.0))
		var tom := RUA.lightened(0.07) if i % 2 == 0 else RUA.darkened(0.14)
		caixa(onde, Vector3(sorte.randf_range(0.5, 1.0), 0.01, sorte.randf_range(0.45, 0.85)), tom, false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(-0.3, 0.3)))


func _rua() -> void:
	bloco(Rect2(-13.5, -40, 0.5, 46), 0.0, 3.2, REBOCO.darkened(0.25))
	bloco(Rect2(-13.6, -40, 0.7, 46), 3.2, 3.34, TELHA, false)
	for i in 5:
		arvore(Vector2(-16.5 - (i % 3), -3.0 - i * 6.0), 0.0, 1.7 + 0.25 * (i % 3), false)
	for i in 3:
		var z := -15.0 - i * 8.0
		bloco(Rect2(0.0, z - 4.0, 9.0, 7.9), 0.0, 8.0 + 2.4 * (i % 2), REBOCO.darkened(0.15 + 0.1 * (i % 2)))
		for j in 2:
			bloco(Rect2(-0.04, z - 2.6 + 3.4 * j, 0.1, 0.9), 4.0, 5.2, VAO, false)
	bloco(Rect2(-13.5, -42, 24.0, 2.0), 0.0, 9.0, REBOCO.darkened(0.3))


func _patio() -> void:
	# Fachada e portão, com moldura de mármore.
	bloco(Rect2(-0.25, -11.0, 0.5, 11.0 + BATENTE), 0.0, ALTO_DO_PATIO + 0.5, REBOCO)
	bloco(Rect2(-0.25, BATENTE, 0.5, FRENTE - BATENTE), ALTO_DAS_PORTAS, ALTO_DO_PATIO + 0.5, REBOCO)
	_moldura(X_DO_PORTAO, 0.5)
	bloco(Rect2(-0.4, -11.0, 0.8, 11.0 + FRENTE), ALTO_DO_PATIO + 0.5, ALTO_DO_PATIO + 0.66, TELHA, false)
	# Parede do fundo, atrás das colunas.
	var largura := X_DA_SALA - X_DO_PORTAO
	bloco(Rect2(0.25, FUNDO_DO_PATIO - 0.3, largura, 0.3), 0.0, 6.4, REBOCO)
	_paineis(0.25, X_DA_SALA - 0.2, FUNDO_DO_PATIO, ALTO_DO_PATIO - 0.4, PINTURA, 2.4)
	for x: float in [2.6, 9.0]:
		bloco(Rect2(x - 0.55, FUNDO_DO_PATIO + 0.03, 1.1, 0.03), 0.0, 2.3, VAO, false)
		bloco(Rect2(x - 0.68, FUNDO_DO_PATIO, 1.36, 0.09), 2.3, 2.45, MARMORE, false)
	# Mosaico de borda escura no meio do pátio.
	bloco(Rect2(0.9, -2.35, largura - 1.9, 3.6), 0.0, 0.004, MARMORE_ESCURO, false)
	bloco(Rect2(1.2, -2.1, largura - 2.5, 3.1), 0.004, 0.008, MARMORE.darkened(0.1), false)
	for i in 14:
		bloco(Rect2(1.45 + 0.95 * i, -1.9, 0.5, 2.7), 0.008, 0.011, MARMORE_AMARELO.darkened(0.12) if i % 2 == 0 else MARMORE_VERDE, false)
	# Colunas e o telhado que cai para o pátio.
	for i in 6:
		_coluna(1.1 + 2.55 * i, COLUNAS)
	bloco(Rect2(0.25, COLUNAS - 0.25, largura - 0.4, 0.5), ALTO_DO_PATIO - 0.3, ALTO_DO_PATIO, MARMORE.darkened(0.08))
	for i in 14:
		caixa(Vector3(0.8 + 1.07 * i, ALTO_DO_PATIO + 0.36, (COLUNAS + FUNDO_DO_PATIO) / 2.0), Vector3(1.02, 0.1, 2.75), TELHA.lightened(0.04 * (i % 2)), false, CAMADA_GERAL, Basis(Vector3.RIGHT, 0.24))
	# Vasos e o degrau da porta da sala, onde ele vai se sentar.
	for x: float in [1.35, 5.75, 10.25]:
		cilindro(Vector3(x, 0, -2.45), 0.22, 0.5, Color(0.56, 0.33, 0.23), 0.3)
		var copa := SphereMesh.new()
		copa.radius = 0.45
		copa.height = 1.1
		copa.radial_segments = 9
		copa.rings = 5
		malha(copa, Transform3D(Basis.IDENTITY, Vector3(x, 0.98, -2.45)), FOLHA)
	bloco(Rect2(X_DO_DEGRAU - 0.65, -2.6, 1.45, 0.62), 0.0, 0.46, MARMORE)


func _sala() -> void:
	_divisoria(X_DA_SALA, FUNDO_DO_PATIO, 6.4)
	var largura := X_DA_GALERIA - X_DA_SALA
	bloco(Rect2(X_DA_SALA, FUNDO_DA_SALA - 0.3, largura, 0.3), 0.0, ALTO_DA_SALA, REBOCO)
	_paineis(X_DA_SALA + 0.2, X_DA_GALERIA - 0.2, FUNDO_DA_SALA, ALTO_DA_SALA - 0.3, PINTURA_DA_SALA, 2.1)
	_piso_de_marmore(X_DA_SALA + 0.2, X_DA_GALERIA - 0.2, FUNDO_DA_SALA)
	_teto(X_DA_SALA - 0.2, X_DA_GALERIA, FUNDO_DA_SALA - 0.3, ALTO_DA_SALA)
	# Estrado e cadeira de encosto alto do prefeito.
	bloco(Rect2(X_DA_CADEIRA - 1.1, -2.75, 2.2, 1.65), 0.0, 0.004, MARMORE_VERDE.darkened(0.2), false)
	bloco(Rect2(X_DA_CADEIRA - 0.33, -2.35, 0.66, 0.6), 0.36, 0.46, MADEIRA)
	bloco(Rect2(X_DA_CADEIRA - 0.33, -2.35, 0.66, 0.6), 0.0, 0.36, MADEIRA.darkened(0.25))
	bloco(Rect2(X_DA_CADEIRA - 0.36, -2.43, 0.72, 0.1), 0.0, 1.55, MADEIRA)
	bloco(Rect2(X_DA_CADEIRA - 0.3, -2.33, 0.6, 0.02), 0.55, 1.45, PINTURA, false)
	for lado: float in [-0.38, 0.3]:
		bloco(Rect2(X_DA_CADEIRA + lado, -2.35, 0.08, 0.6), 0.46, 0.72, MADEIRA)
	# Mesa com os papéis do cargo.
	bloco(Rect2(22.35, -2.7, 1.2, 0.6), 0.74, 0.8, MARMORE)
	for x: float in [22.45, 23.33]:
		bloco(Rect2(x, -2.6, 0.12, 0.4), 0.0, 0.74, BRONZE)
	for i in 4:
		bloco(Rect2(22.55 + 0.12 * i, -2.62, 0.08, 0.42), 0.8, 0.87, Color(0.84, 0.77, 0.6), false)
	bloco(Rect2(23.12, -2.55, 0.26, 0.34), 0.8, 0.84, MADEIRA, false)
	_candelabro(18.9, -3.2)
	_candelabro(22.0, -3.6)


func _galeria() -> void:
	_divisoria(X_DA_GALERIA, FUNDO_DA_SALA, ALTO_DA_SALA)
	var largura := X_DO_FIM - X_DA_GALERIA
	bloco(Rect2(X_DA_GALERIA, FUNDO_DA_GALERIA - 0.3, largura, 0.3), 0.0, ALTO_DA_SALA, REBOCO)
	_paineis(X_DA_GALERIA + 0.2, X_DO_FIM - 0.2, FUNDO_DA_GALERIA, ALTO_DA_SALA - 0.3, PINTURA_DA_GALERIA, 2.35)
	_piso_de_marmore(X_DA_GALERIA + 0.2, X_DO_FIM - 0.2, FUNDO_DA_GALERIA)
	_teto(X_DA_GALERIA - 0.2, X_DO_FIM + 0.4, FUNDO_DA_GALERIA - 0.3, ALTO_DA_SALA)
	# Banco de mármore, perto da estátua do pai dele.
	bloco(Rect2(X_DO_BANCO - 0.75, -2.75, 1.5, 0.5), 0.36, 0.46, MARMORE)
	for x: float in [-0.62, 0.44]:
		bloco(Rect2(X_DO_BANCO + x, -2.7, 0.18, 0.4), 0.0, 0.36, MARMORE.darkened(0.15))
	for x: float in [24.95, 28.6, 37.5, 41.6]:
		_candelabro(x, -2.75)
	# O fim: parede cortada, com a porta fechada.
	bloco(Rect2(X_DO_FIM, FUNDO_DA_GALERIA - 0.3, 9.0, FRENTE - FUNDO_DA_GALERIA + 0.3), 0.0, ALTO_DA_SALA + 0.2, CORTE)
	bloco(Rect2(X_DO_FIM - 0.02, FUNDO_DA_GALERIA, 0.04, FRENTE - FUNDO_DA_GALERIA), 0.0, ALTO_DA_SALA, PINTURA_DA_GALERIA.darkened(0.15), false)
	bloco(Rect2(X_DO_FIM - 0.1, -1.95, 0.1, 1.5), 0.0, 2.4, BRONZE.darkened(0.1), false)
	for z: float in [-2.07, -0.45]:
		bloco(Rect2(X_DO_FIM - 0.14, z, 0.14, 0.12), 0.0, 2.4, MARMORE, false)
	bloco(Rect2(X_DO_FIM - 0.16, -2.12, 0.16, 1.84), 2.4, 2.56, MARMORE, false)
	for y: float in [0.25, 1.3]:
		for z: float in [-1.85, -1.13]:
			bloco(Rect2(X_DO_FIM - 0.12, z, 0.03, 0.58), y, y + 0.85, BRONZE.darkened(0.35), false)
	bloco(Rect2(X_DO_FIM - 0.17, -1.24, 0.08, 0.08), 1.14, 1.22, FILETE, false)


## Parede pintada em grandes painéis, com barra escura embaixo e filete claro.
func _paineis(de_x: float, ate_x: float, z: float, alto: float, cor: Color, passo: float) -> void:
	bloco(Rect2(de_x, z, ate_x - de_x, 0.015), 0.0, alto, cor.darkened(0.25), false)
	bloco(Rect2(de_x, z, ate_x - de_x, 0.02), 0.0, 0.8, MARMORE_ESCURO.darkened(0.2), false)
	bloco(Rect2(de_x, z, ate_x - de_x, 0.05), 0.8, 0.88, MARMORE, false)
	bloco(Rect2(de_x, z, ate_x - de_x, 0.08), alto, alto + 0.12, MARMORE, false)
	var quantos := maxi(roundi((ate_x - de_x) / passo), 1)
	var cada := (ate_x - de_x) / quantos
	for i in quantos:
		var x := de_x + cada * i
		bloco(Rect2(x + 0.16, z, cada - 0.32, 0.022), 1.04, alto - 0.16, FILETE.darkened(0.2), false)
		bloco(Rect2(x + 0.19, z, cada - 0.38, 0.03), 1.07, alto - 0.19, cor, false)


## Quadrados de mármore de cores diferentes, como nos pisos caros da época.
func _piso_de_marmore(de_x: float, ate_x: float, fundo: float) -> void:
	bloco(Rect2(de_x, fundo, ate_x - de_x, FRENTE - fundo), 0.0, 0.004, MARMORE.darkened(0.18), false)
	var cores: Array[Color] = [MARMORE_VERDE, MARMORE_AMARELO.darkened(0.2), MARMORE_ESCURO]
	var colunas := int((ate_x - de_x) / 1.1)
	for i in colunas:
		for j in 4:
			var z := fundo + 0.35 + 1.1 * j
			if z + 0.75 < FRENTE:
				bloco(Rect2(de_x + 0.2 + 1.1 * i, z, 0.75, 0.75), 0.004, 0.008, cores[(i + 2 * j) % 3], false)


func _coluna(x: float, z: float) -> void:
	bloco(Rect2(x - 0.29, z - 0.29, 0.58, 0.58), 0.0, 0.16, MARMORE)
	cilindro(Vector3(x, 0.16, z), 0.21, ALTO_DO_PATIO - 0.72, MARMORE_AMARELO.lightened(0.18), 0.18)
	cilindro(Vector3(x, ALTO_DO_PATIO - 0.56, z), 0.19, 0.2, MARMORE, 0.28, 12, false)
	bloco(Rect2(x - 0.28, z - 0.28, 0.56, 0.56), ALTO_DO_PATIO - 0.36, ALTO_DO_PATIO - 0.3, MARMORE, false)


## Pé alto de bronze com a lamparina em cima. A luz fica na cena.
func _candelabro(x: float, z: float) -> void:
	cilindro(Vector3(x, 0, z), 0.17, 0.04, BRONZE)
	cilindro(Vector3(x, 0.04, z), 0.025, 1.4, BRONZE, -1.0, 8)
	cilindro(Vector3(x, 1.44, z), 0.04, 0.05, BRONZE, 0.12, 10)


func _moldura(x: float, grossura: float) -> void:
	var g := grossura / 2.0 + 0.06
	bloco(Rect2(x - g, BATENTE - 0.2, 2.0 * g, 0.22), 0.0, ALTO_DAS_PORTAS, MARMORE)
	bloco(Rect2(x - g, BATENTE - 0.2, 2.0 * g, FRENTE - BATENTE + 0.2), ALTO_DAS_PORTAS - 0.02, ALTO_DAS_PORTAS + 0.2, MARMORE, false)


## Parede atravessada, com a passagem do lado da câmera e a verga por cima.
func _divisoria(x: float, fundo: float, alto: float) -> void:
	bloco(Rect2(x - 0.18, fundo - 0.3, 0.36, BATENTE - fundo + 0.3), 0.0, alto, REBOCO)
	bloco(Rect2(x - 0.18, BATENTE, 0.36, FRENTE - BATENTE), ALTO_DAS_PORTAS, alto, REBOCO)
	_moldura(x, 0.36)
	bloco(Rect2(x - 0.17, FRENTE - 0.01, 0.34, 0.04), ALTO_DAS_PORTAS + 0.2, alto, CORTE, false)


## O lado de cá da casa. São planos virados para dentro: a câmera de lado vê através deles, e as tomadas
## feitas dentro da casa veem uma parede.
func _paredes_da_frente() -> void:
	for trecho: Array in [
		[0.25, X_DA_SALA, 6.4, PINTURA.darkened(0.2)], [X_DA_SALA, X_DA_GALERIA, ALTO_DA_SALA, PINTURA_DA_SALA],
		[X_DA_GALERIA, X_DO_FIM, ALTO_DA_SALA, PINTURA_DA_GALERIA],
	]:
		var plano := QuadMesh.new()
		plano.size = Vector2(trecho[1] - trecho[0], trecho[2])
		var meio := Vector3((trecho[0] + trecho[1]) / 2.0, trecho[2] / 2.0, FRENTE - 0.02)
		malha(plano, Transform3D(Basis(Vector3.UP, PI), meio), trecho[3])


func _teto(de_x: float, ate_x: float, fundo: float, alto: float) -> void:
	bloco(Rect2(de_x, fundo, ate_x - de_x, FRENTE - fundo), alto, alto + 0.2, MADEIRA.darkened(0.3))
	bloco(Rect2(de_x, FRENTE - 0.01, ate_x - de_x, 0.04), alto, alto + 0.25, CORTE, false)
	var x := de_x + 0.7
	while x < ate_x:
		bloco(Rect2(x, fundo + 0.3, 0.16, FRENTE - fundo - 0.4), alto - 0.18, alto, MADEIRA, false)
		x += 1.2
