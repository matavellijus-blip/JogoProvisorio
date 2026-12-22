@tool
class_name Quartel
extends ConstrutorBlocos
## Quartel dos pretorianos em blocos cinzas: pátio de terra, alojamentos meio vazios e a muralha alta.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.

const TERRA := Color(0.55, 0.46, 0.35)
const TERRA_BATIDA := Color(0.6, 0.51, 0.4)
const MURO := Color(0.62, 0.5, 0.42)
const REBOCO := Color(0.72, 0.68, 0.61)
const TELHA := Color(0.55, 0.32, 0.24)
const VAO := Color(0.13, 0.11, 0.1)
const PEDRA := Color(0.66, 0.65, 0.62)
const MADEIRA := Color(0.42, 0.31, 0.2)
const PALHA := Color(0.75, 0.64, 0.38)
const PANO := Color(0.55, 0.24, 0.2)

const ESQUERDA := -14.0
const DIREITA := 66.0
const X_DO_POSTE := 15.0
const X_DO_PORTAO := 54.0
const ALTAR := Vector3(45.0, 0, -7.6)


func _ready() -> void:
	comecar()
	bloco(Rect2(ESQUERDA, -22, DIREITA - ESQUERDA, 30), -1.0, 0.0, TERRA)
	bloco(Rect2(9, -7.5, 21, 9.2), 0.0, 0.012, TERRA_BATIDA, false)
	_muralha()
	_alojamento(Rect2(-13, -8.5, 17.5, 5.0), 3.7, 4)
	_alojamento(Rect2(8.5, -15.5, 26, 4.0), 4.2, 7)
	_poste()
	_campo_de_tiro()
	_altar()
	_miudezas()
	terminar()


func _muralha() -> void:
	bloco(Rect2(ESQUERDA, -20, DIREITA - ESQUERDA, 1.8), 0.0, 7.4, MURO, false)
	var x := ESQUERDA
	while x < DIREITA:
		bloco(Rect2(x, -18.6, 1.1, 0.4), 7.4, 8.3, MURO, false)
		x += 2.0
	for torre: float in [4.0, 39.0]:
		bloco(Rect2(torre, -20.6, 5, 3.4), 0.0, 10.2, MURO.darkened(0.08), false)
		bloco(Rect2(torre - 0.3, -20.9, 5.6, 4.0), 10.2, 10.6, MURO.darkened(0.2), false)
		bloco(Rect2(torre + 2.1, -17.18, 0.8, 0.05), 6.6, 8.2, VAO, false)
	# Muro do portão, visto de lado. O santo passa na frente dele.
	bloco(Rect2(X_DO_PORTAO, -20, 1.6, 18.2), 0.0, 6.2, MURO.lightened(0.05), false)
	bloco(Rect2(X_DO_PORTAO - 0.5, -3.6, 2.6, 2.0), 0.0, 7.4, MURO.darkened(0.06), false)
	bloco(Rect2(X_DO_PORTAO - 0.7, -3.8, 3.0, 2.4), 7.4, 7.8, MURO.darkened(0.2), false)


## Fileira de quartos com porta e janela. Só alguns ainda têm gente: os outros estão fechados com tábuas.
func _alojamento(area: Rect2, altura: float, quartos: int) -> void:
	bloco(area, 0.0, altura, REBOCO, false)
	bloco(area, 0.0, 0.7, PANO.darkened(0.25), false)
	var frente := area.end.y
	bloco(Rect2(area.position.x, frente, area.size.x, 0.03), 0.0, 0.75, PANO.darkened(0.2), false)
	caixa(Vector3(area.get_center().x, altura + 0.25, frente - 0.3), Vector3(area.size.x + 0.8, 0.16, 3.0), TELHA, false, CAMADA_GERAL, Basis(Vector3.RIGHT, 0.32))
	for i in quartos:
		var x := area.position.x + (i + 0.5) * area.size.x / quartos
		bloco(Rect2(x - 0.5, frente, 1.0, 0.05), 0.0, 2.15, VAO, false)
		bloco(Rect2(x + 1.0, frente, 0.6, 0.05), 1.3, 1.95, VAO, false)
		if i % 2 == 1:
			for k in 3:
				caixa(Vector3(x, 0.5 + k * 0.6, frente + 0.09), Vector3(1.35, 0.16, 0.05), MADEIRA, false, CAMADA_GERAL, Basis(Vector3.BACK, 0.12 * (k - 1)))


## Poste de treino, com as faixas nos braços e nas pernas: são os únicos lugares onde se corta.
func _poste() -> void:
	var base := Vector3(X_DO_POSTE, 0, 0)
	cilindro(base, 0.13, 1.95, MADEIRA, -1.0, 10, false)
	caixa(base + Vector3(0, 1.38, 0), Vector3(0.14, 0.14, 0.95), MADEIRA, false)
	for lado: float in [-1.0, 1.0]:
		caixa(base + Vector3(0, 1.38, 0.33 * lado), Vector3(0.21, 0.21, 0.26), PANO, false)
	caixa(base + Vector3(0, 0.45, 0), Vector3(0.36, 0.42, 0.36), PANO, false)


func _campo_de_tiro() -> void:
	for z: float in [-9.6, -10.4]:
		for i in 3:
			var x := 26.0 + i * 2.6
			cilindro(Vector3(x, 0.5, z), 0.55, 0.9, PALHA, -1.0, 12, false)
	caixa(Vector3(36.6, 0.55, -1.7), Vector3(1.6, 0.08, 0.5), MADEIRA, false)
	for lado: float in [-0.7, 0.7]:
		caixa(Vector3(36.6 + lado, 0.27, -1.7), Vector3(0.08, 0.54, 0.4), MADEIRA, false)


func _altar() -> void:
	bloco(Rect2(ALTAR.x - 0.75, ALTAR.z - 0.6, 1.5, 1.2), 0.0, 0.18, PEDRA, false)
	bloco(Rect2(ALTAR.x - 0.42, ALTAR.z - 0.36, 0.84, 0.72), 0.18, 1.0, PEDRA, false)
	bloco(Rect2(ALTAR.x - 0.52, ALTAR.z - 0.45, 1.04, 0.9), 1.0, 1.12, PEDRA.lightened(0.1), false)


func _miudezas() -> void:
	# Cavalete com espadas de madeira, escudos encostados e barris.
	caixa(Vector3(6.2, 0.95, -2.9), Vector3(1.9, 0.08, 0.1), MADEIRA, false)
	for i in 6:
		caixa(Vector3(5.45 + i * 0.3, 0.62, -2.75), Vector3(0.05, 0.95, 0.05), Combatente.MADEIRA, false, CAMADA_GERAL, Basis(Vector3.RIGHT, -0.2))
	for ponto: Vector2 in [Vector2(31.5, -8.6), Vector2(32.4, -8.3), Vector2(52.6, -5.4)]:
		cilindro(Vector3(ponto.x, 0, ponto.y), 0.36, 0.95, MADEIRA, -1.0, 12, false)
	for x: float in [10.5, 37.5]:
		cilindro(Vector3(x, 0, -8.8), 0.05, 4.4, MADEIRA, -1.0, 6, false)
		caixa(Vector3(x + 0.42, 3.5, -8.8), Vector3(0.75, 1.3, 0.03), PANO, false)
