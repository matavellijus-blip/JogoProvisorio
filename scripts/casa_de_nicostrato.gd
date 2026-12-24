@tool
class_name CasaDeNicostrato
extends ConstrutorBlocos
## Casa comum da Roma antiga em blocos cinzas, cortada ao meio como uma casa de bonecas: rua, porta,
## vestíbulo com bancos, pátio aberto com pórtico, corredor e o quarto do fundo, tudo em um só eixo.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.
## Desenho conferido em Óstia: do século III ao V, a casa vai da entrada ao vestíbulo e ao pátio com pórtico,
## com poucas janelas para a rua. As fontes estão no roteiro da fase.

const REBOCO := Color(0.77, 0.69, 0.57)
const REBOCO_DE_DENTRO := Color(0.72, 0.62, 0.5)
const BARRA := Color(0.5, 0.24, 0.18)
const PISO := Color(0.55, 0.47, 0.39)
const PISO_DO_PATIO := Color(0.6, 0.58, 0.53)
const PISO_DO_QUARTO := Color(0.42, 0.37, 0.32)
const RUA := Color(0.36, 0.36, 0.37)
const PEDRA := Color(0.68, 0.66, 0.61)
const TELHA := Color(0.55, 0.32, 0.24)
const MADEIRA := Color(0.4, 0.29, 0.19)
const VAO := Color(0.12, 0.1, 0.09)
## O que a faca cortou: paredes e chão vistos de lado.
const CORTE := Color(0.2, 0.17, 0.15)
const FOLHA := Color(0.33, 0.42, 0.26)

const ESQUERDA := -34.0
const X_DA_PORTA := 0.0
const X_DO_PATIO := 5.0
const X_DO_CORREDOR := 16.0
const X_DO_QUARTO := 19.5
const X_DO_FIM := 31.0
const PE_DIREITO := 3.3
const ANDAR_DE_CIMA := 6.6
## Até onde vai o piso, no lado da câmera.
const FRENTE := 1.7
## Os vãos das portas vão deste z até a frente cortada.
const BATENTE := -0.8
const FUNDO_DO_VESTIBULO := -2.6
const PORTICO := -2.3
const FUNDO_DO_PATIO := -4.6
const FUNDO_DO_CORREDOR := -1.5
const FUNDO_DO_QUARTO := -3.3

const X_DO_POCO := 11.4
const X_DA_MESA := 14.0
## Janela alta do quarto, por onde entra o fim da tarde.
const X_DA_JANELA := 24.2
const X_DOS_GEMEOS := 28.5


func _ready() -> void:
	comecar()
	_chao()
	_rua()
	_vestibulo()
	_patio()
	_corredor()
	_quarto()
	_paredes_da_frente()
	terminar()


func _chao() -> void:
	bloco(Rect2(ESQUERDA, -46, -ESQUERDA, 52), -1.0, 0.0, RUA)
	bloco(Rect2(0, -9, X_DO_FIM + 9, 9 + FRENTE), -1.2, 0.0, PISO)
	bloco(Rect2(X_DO_PATIO, PORTICO, X_DO_CORREDOR - X_DO_PATIO, FRENTE - PORTICO), 0.0, 0.004, PISO_DO_PATIO, false)
	bloco(Rect2(X_DO_QUARTO, FUNDO_DO_QUARTO, X_DO_FIM - X_DO_QUARTO, FRENTE - FUNDO_DO_QUARTO), 0.0, 0.004, PISO_DO_QUARTO, false)
	# A terra embaixo da casa, no corte.
	bloco(Rect2(0.0, FRENTE, X_DO_FIM + 9, 0.05), -6.0, 0.0, CORTE, false)
	bloco(Rect2(-0.05, FRENTE, 0.05, 6.0 - FRENTE), -6.0, 0.0, CORTE, false)
	bloco(Rect2(ESQUERDA, 6.0, -ESQUERDA, 0.05), -6.0, 0.0, CORTE, false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	for i in 90:
		var onde := Vector3(sorte.randf_range(-13.5, -0.8), 0.001 + 0.00003 * i, sorte.randf_range(-12.0, 5.0))
		var tom := RUA.lightened(0.08) if i % 2 == 0 else RUA.darkened(0.14)
		caixa(onde, Vector3(sorte.randf_range(0.5, 1.0), 0.01, sorte.randf_range(0.45, 0.85)), tom, false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(-0.3, 0.3)))


## A rua vai para o fundo da tela. Do outro lado há só um muro baixo, e o sol da tarde passa por cima.
func _rua() -> void:
	bloco(Rect2(-16.0, -46, 0.5, 52), 0.0, 2.3, REBOCO.darkened(0.1))
	bloco(Rect2(-16.1, -46, 0.7, 52), 2.3, 2.42, TELHA, false)
	for i in 7:
		arvore(Vector2(-19.0 - (i % 3), -4.0 - i * 5.5), 0.0, 1.5 + 0.25 * (i % 3), false)
	# Fachadas vizinhas, em fila.
	var cores: Array[Color] = [Color(0.74, 0.58, 0.38), Color(0.62, 0.42, 0.32), Color(0.76, 0.69, 0.57), Color(0.7, 0.52, 0.44)]
	for i in 4:
		var z := -14.5 - i * 8.0
		var alto := 8.0 + 2.6 * (i % 2)
		bloco(Rect2(0.0, z - 4.0, 8.0, 7.9), 0.0, alto, cores[i])
		for andar in 3:
			for j in 2:
				bloco(Rect2(-0.04, z - 2.6 + 3.4 * j, 0.1, 0.9), 1.4 + 2.6 * andar, 2.6 + 2.6 * andar, VAO, false)
	bloco(Rect2(-16.0, -48, 24.0, 2.0), 0.0, 9.0, cores[2].darkened(0.1))


func _vestibulo() -> void:
	# Fachada: a porta e, no resto, parede lisa com uma janela alta e pequena.
	bloco(Rect2(-0.2, -10.4, 0.4, 10.4 + BATENTE), 0.0, PE_DIREITO, REBOCO)
	bloco(Rect2(-0.2, BATENTE, 0.4, FRENTE - BATENTE), 2.35, PE_DIREITO, REBOCO)
	bloco(Rect2(-0.24, -4.6, 0.1, 0.5), 2.1, 2.7, VAO, false)
	bloco(Rect2(-0.32, BATENTE - 0.2, 0.62, 0.2), 0.0, 2.35, PEDRA)
	bloco(Rect2(-0.34, BATENTE - 0.25, 0.66, FRENTE - BATENTE + 0.25), 2.35, 2.55, PEDRA, false)
	bloco(Rect2(-0.6, BATENTE - 0.1, 1.0, FRENTE - BATENTE + 0.1), -0.02, 0.012, PEDRA, false)
	bloco(Rect2(0.2, FUNDO_DO_VESTIBULO - 0.3, 4.8, 0.3), 0.0, PE_DIREITO, REBOCO_DE_DENTRO)
	_barra(0.2, X_DO_PATIO, FUNDO_DO_VESTIBULO)
	# Bancos de pedra, para quem espera ser recebido.
	bloco(Rect2(1.4, FUNDO_DO_VESTIBULO, 2.6, 0.5), 0.0, 0.46, PEDRA)
	_teto(-0.2, X_DO_PATIO + 0.2, FUNDO_DO_VESTIBULO - 0.3)
	# Telhado de uma água, que cai para o pátio.
	for i in 7:
		bloco(Rect2(-0.55, -10.4 + i * 1.75, 6.0, 1.7), PE_DIREITO + 0.25, PE_DIREITO + 0.4 + 0.03 * (i % 2), TELHA, false)
	_divisoria(X_DO_PATIO, REBOCO_DE_DENTRO, FUNDO_DO_PATIO)


func _patio() -> void:
	var largura := X_DO_CORREDOR - X_DO_PATIO
	bloco(Rect2(X_DO_PATIO, FUNDO_DO_PATIO - 0.3, largura, 0.3), 0.0, ANDAR_DE_CIMA, REBOCO)
	_barra(X_DO_PATIO + 0.2, X_DO_CORREDOR - 0.2, FUNDO_DO_PATIO)
	# Portas dos quartos da casa, atrás do pórtico.
	for x: float in [6.9, 10.2, 12.6]:
		bloco(Rect2(x - 0.45, FUNDO_DO_PATIO, 0.9, 0.03), 0.0, 2.1, VAO, false)
		bloco(Rect2(x - 0.55, FUNDO_DO_PATIO, 1.1, 0.06), 2.1, 2.22, MADEIRA, false)
	# Pórtico com o andar de cima.
	for x: float in [5.6, 8.6, 12.4, 15.4]:
		bloco(Rect2(x - 0.24, PORTICO - 0.24, 0.48, 0.48), 0.0, 0.14, PEDRA)
		cilindro(Vector3(x, 0.14, PORTICO), 0.17, PE_DIREITO - 0.44, PEDRA, 0.145)
		bloco(Rect2(x - 0.22, PORTICO - 0.22, 0.44, 0.44), PE_DIREITO - 0.3, PE_DIREITO - 0.16, PEDRA, false)
	bloco(Rect2(X_DO_PATIO, PORTICO - 0.2, largura, 0.4), PE_DIREITO - 0.16, PE_DIREITO + 0.2, MADEIRA)
	bloco(Rect2(X_DO_PATIO, FUNDO_DO_PATIO, largura, PORTICO - FUNDO_DO_PATIO), PE_DIREITO, PE_DIREITO + 0.2, MADEIRA)
	bloco(Rect2(X_DO_PATIO, PORTICO - 0.08, largura, 0.16), PE_DIREITO + 0.2, ANDAR_DE_CIMA, REBOCO)
	for x: float in [7.1, 10.5, 13.9]:
		bloco(Rect2(x - 0.5, PORTICO + 0.07, 1.0, 0.04), 4.3, 5.5, VAO, false)
	_poco()
	_lararium()
	# Mesa de Nicóstrato, com tábuas de cera e rolos.
	bloco(Rect2(X_DA_MESA - 0.75, -2.95, 1.5, 0.6), 0.7, 0.76, MADEIRA)
	for x: float in [-0.65, 0.57]:
		bloco(Rect2(X_DA_MESA + x, -2.9, 0.08, 0.5), 0.0, 0.7, MADEIRA)
	bloco(Rect2(X_DA_MESA - 0.4, -2.75, 0.24, 0.32), 0.76, 0.79, MADEIRA.darkened(0.3), false)
	for i in 3:
		bloco(Rect2(X_DA_MESA + 0.12 + 0.1 * i, -2.8, 0.07, 0.36), 0.76, 0.83, Color(0.86, 0.79, 0.62), false)
	bloco(Rect2(X_DA_MESA - 0.3, -3.6, 0.6, 0.45), 0.0, 0.48, MADEIRA.lightened(0.05))
	# Vasos com plantas.
	for x: float in [5.75, 15.35]:
		cilindro(Vector3(x, 0, -1.45), 0.2, 0.42, Color(0.62, 0.36, 0.25), 0.27)
		var copa := SphereMesh.new()
		copa.radius = 0.4
		copa.height = 0.85
		copa.radial_segments = 9
		copa.rings = 5
		malha(copa, Transform3D(Basis.IDENTITY, Vector3(x, 0.78, -1.45)), FOLHA)


func _poco() -> void:
	cilindro(Vector3(X_DO_POCO, 0, -1.75), 0.48, 0.72, PEDRA, 0.44, 18)
	cilindro(Vector3(X_DO_POCO, 0.72, -1.75), 0.34, 0.005, VAO, -1.0, 18, false)
	for lado: float in [-0.52, 0.52]:
		bloco(Rect2(X_DO_POCO + lado - 0.04, -1.79, 0.08, 0.08), 0.0, 1.75, MADEIRA)
	bloco(Rect2(X_DO_POCO - 0.62, -1.8, 1.24, 0.1), 1.68, 1.78, MADEIRA)
	bloco(Rect2(X_DO_POCO - 0.01, -1.76, 0.02, 0.02), 0.8, 1.7, Color(0.7, 0.62, 0.46), false)


## O altar dos deuses da casa: um nicho com duas estatuetas.
func _lararium() -> void:
	var x := 8.6
	var z := FUNDO_DO_PATIO
	bloco(Rect2(x - 0.5, z, 1.0, 0.24), 1.0, 1.1, PEDRA)
	bloco(Rect2(x - 0.4, z, 0.8, 0.03), 1.1, 1.85, BARRA.darkened(0.2), false)
	for lado: float in [-0.46, 0.38]:
		bloco(Rect2(x + lado, z, 0.08, 0.2), 1.1, 1.85, PEDRA, false)
	bloco(Rect2(x - 0.52, z, 1.04, 0.24), 1.85, 1.98, PEDRA, false)
	for lado: float in [-0.16, 0.16]:
		bloco(Rect2(x + lado - 0.035, z + 0.09, 0.07, 0.05), 1.1, 1.36, Color(0.5, 0.4, 0.24), false)


func _corredor() -> void:
	_divisoria(X_DO_CORREDOR, REBOCO, FUNDO_DO_PATIO)
	bloco(Rect2(X_DO_CORREDOR, FUNDO_DO_CORREDOR - 0.3, X_DO_QUARTO - X_DO_CORREDOR, 0.3), 0.0, PE_DIREITO, REBOCO_DE_DENTRO)
	_barra(X_DO_CORREDOR + 0.2, X_DO_QUARTO - 0.2, FUNDO_DO_CORREDOR)
	_teto(X_DO_CORREDOR - 0.2, X_DO_FIM + 0.4, FUNDO_DO_QUARTO - 0.3)
	# Andar de cima, no corte.
	bloco(Rect2(X_DO_CORREDOR - 0.2, FUNDO_DO_PATIO - 0.3, X_DO_FIM + 9.2 - X_DO_CORREDOR, FRENTE - FUNDO_DO_PATIO + 0.3), PE_DIREITO + 0.2, ANDAR_DE_CIMA, REBOCO)
	bloco(Rect2(X_DO_CORREDOR + 0.02, FRENTE - 0.02, X_DO_FIM + 9.0 - X_DO_CORREDOR, 0.06), PE_DIREITO + 0.01, ANDAR_DE_CIMA, CORTE, false)
	bloco(Rect2(X_DO_CORREDOR - 0.25, -1.9, 0.06, 0.9), 4.3, 5.5, VAO, false)


func _quarto() -> void:
	_divisoria(X_DO_QUARTO, REBOCO_DE_DENTRO, FUNDO_DO_QUARTO)
	var parede := REBOCO_DE_DENTRO.darkened(0.12)
	var z := FUNDO_DO_QUARTO - 0.3
	# A parede do fundo, com o vão da janela alta.
	bloco(Rect2(X_DO_QUARTO, z, X_DO_FIM - X_DO_QUARTO, 0.3), 0.0, 2.2, parede)
	bloco(Rect2(X_DO_QUARTO, z, X_DA_JANELA - 0.45 - X_DO_QUARTO, 0.3), 2.2, PE_DIREITO, parede)
	bloco(Rect2(X_DA_JANELA + 0.45, z, X_DO_FIM - X_DA_JANELA - 0.45, 0.3), 2.2, PE_DIREITO, parede)
	bloco(Rect2(X_DA_JANELA - 0.45, z, 0.9, 0.3), 2.85, PE_DIREITO, parede)
	for i in 3:
		bloco(Rect2(X_DA_JANELA - 0.25 + 0.23 * i, z + 0.12, 0.04, 0.04), 2.2, 2.85, MADEIRA.darkened(0.4), false)
	bloco(Rect2(X_DO_FIM, FUNDO_DO_QUARTO - 0.3, 9.0, FRENTE - FUNDO_DO_QUARTO + 0.3), 0.0, PE_DIREITO + 0.2, CORTE)
	bloco(Rect2(X_DO_FIM - 0.02, FUNDO_DO_QUARTO, 0.04, FRENTE - FUNDO_DO_QUARTO), 0.0, PE_DIREITO, parede.darkened(0.08), false)
	# Banco onde os gêmeos ficam, com os anéis de ferro na parede.
	bloco(Rect2(X_DOS_GEMEOS - 1.35, FUNDO_DO_QUARTO, 2.7, 0.62), 0.38, 0.47, MADEIRA)
	for x: float in [-1.2, 1.08]:
		bloco(Rect2(X_DOS_GEMEOS + x, FUNDO_DO_QUARTO, 0.12, 0.58), 0.0, 0.38, MADEIRA.darkened(0.2))
	for x: float in [-1.5, 1.5]:
		bloco(Rect2(X_DOS_GEMEOS + x - 0.06, FUNDO_DO_QUARTO, 0.12, 0.05), 0.94, 1.06, Color(0.23, 0.22, 0.22), false)
	# Baú, talhas e o pé da lamparina.
	bloco(Rect2(22.2, FUNDO_DO_QUARTO + 0.05, 1.1, 0.55), 0.0, 0.55, MADEIRA)
	bloco(Rect2(22.15, FUNDO_DO_QUARTO + 0.03, 1.2, 0.6), 0.55, 0.62, MADEIRA.darkened(0.2))
	for x: float in [25.55, 26.05]:
		cilindro(Vector3(x, 0, -2.95), 0.13, 0.35, Color(0.62, 0.38, 0.26), 0.22)
		cilindro(Vector3(x, 0.35, -2.95), 0.22, 0.3, Color(0.62, 0.38, 0.26), 0.1)
	cilindro(Vector3(30.45, 0, -2.7), 0.14, 0.03, Color(0.45, 0.36, 0.22))
	cilindro(Vector3(30.45, 0.03, -2.7), 0.022, 1.15, Color(0.45, 0.36, 0.22), -1.0, 8)
	cilindro(Vector3(30.45, 1.18, -2.7), 0.07, 0.05, Color(0.62, 0.38, 0.26), 0.1, 10)


## Parede atravessada, com a passagem do lado da câmera e a verga por cima.
func _divisoria(x: float, cor: Color, fundo: float) -> void:
	bloco(Rect2(x - 0.15, fundo - 0.3, 0.3, BATENTE - fundo + 0.3), 0.0, PE_DIREITO, cor)
	bloco(Rect2(x - 0.15, BATENTE, 0.3, FRENTE - BATENTE), 2.35, PE_DIREITO, cor)
	bloco(Rect2(x - 0.2, BATENTE - 0.12, 0.4, 0.14), 0.0, 2.35, MADEIRA)
	bloco(Rect2(x - 0.2, BATENTE - 0.12, 0.4, FRENTE - BATENTE + 0.12), 2.27, 2.39, MADEIRA, false)
	bloco(Rect2(x - 0.14, FRENTE - 0.01, 0.28, 0.04), 2.39, PE_DIREITO, CORTE, false)


## O lado de cá da casa. São planos virados para dentro: a câmera de lado vê através deles, e as tomadas
## feitas dentro da casa veem uma parede.
func _paredes_da_frente() -> void:
	for trecho: Array in [
		[0.2, X_DO_PATIO, PE_DIREITO, REBOCO_DE_DENTRO], [X_DO_PATIO, X_DO_CORREDOR, ANDAR_DE_CIMA, REBOCO],
		[X_DO_CORREDOR, X_DO_QUARTO, PE_DIREITO, REBOCO_DE_DENTRO], [X_DO_QUARTO, X_DO_FIM, PE_DIREITO, REBOCO_DE_DENTRO.darkened(0.12)],
	]:
		var plano := QuadMesh.new()
		plano.size = Vector2(trecho[1] - trecho[0], trecho[2])
		var meio := Vector3((trecho[0] + trecho[1]) / 2.0, trecho[2] / 2.0, FRENTE - 0.02)
		malha(plano, Transform3D(Basis(Vector3.UP, PI), meio), trecho[3])


func _teto(de_x: float, ate_x: float, fundo: float) -> void:
	bloco(Rect2(de_x, fundo, ate_x - de_x, FRENTE - fundo), PE_DIREITO, PE_DIREITO + 0.2, MADEIRA.darkened(0.3))
	bloco(Rect2(de_x, FRENTE - 0.01, ate_x - de_x, 0.04), PE_DIREITO, PE_DIREITO + 0.25, CORTE, false)
	var x := de_x + 0.6
	while x < ate_x:
		bloco(Rect2(x, fundo + 0.3, 0.14, FRENTE - fundo - 0.4), PE_DIREITO - 0.16, PE_DIREITO, MADEIRA, false)
		x += 0.9


## Faixa vermelha na parte de baixo da parede.
func _barra(de_x: float, ate_x: float, z: float) -> void:
	bloco(Rect2(de_x, z, ate_x - de_x, 0.02), 0.0, 0.95, BARRA, false)
	bloco(Rect2(de_x, z, ate_x - de_x, 0.025), 0.95, 0.99, Color(0.86, 0.78, 0.62), false)
