@tool
class_name Cidade
extends ConstrutorBlocos
## As ruas quase vazias por onde o ônibus passa, ao sul da catedral, em blocos cinzas.
## Usa as mesmas medidas da planta: a avenida da catedral continua para o sul (z cresce para sul).

const CHAO := Catedral.JARDIM
const RUA := CHAO + 0.03
const CALCADA := CHAO + 0.06
const LARGURA_DA_CALCADA := 4.0
## Quarteirões: x, z, largura, fundo. O espaço entre eles é rua.
const QUADRAS: Array[Rect2] = [
	Rect2(-150, -75, 68, 158), Rect2(-150, 91, 68, 67), Rect2(-150, 166, 68, 62), Rect2(-150, 236, 68, 59), Rect2(-150, 305, 68, 60),
	Rect2(-72, 91, 62, 67), Rect2(-72, 166, 62, 62), Rect2(-72, 236, 62, 59), Rect2(-72, 305, 62, 60),
	Rect2(-2, 91, 62, 67), Rect2(-2, 166, 62, 62), Rect2(-2, 236, 62, 59), Rect2(-2, 305, 62, 60),
	Rect2(-226, 166, 68, 62), Rect2(-226, 236, 68, 59), Rect2(-226, 305, 68, 60),
	Rect2(-302, 166, 68, 62), Rect2(-302, 236, 68, 59), Rect2(-302, 305, 68, 60),
]
const PAREDES: Array[Color] = [Color(0.6, 0.59, 0.57), Color(0.53, 0.53, 0.54), Color(0.66, 0.64, 0.6), Color(0.57, 0.55, 0.52)]
const TELHADOS: Array[Color] = [Color(0.38, 0.36, 0.38), Color(0.42, 0.35, 0.33), Color(0.47, 0.46, 0.45), Color(0.34, 0.35, 0.38)]
const CARROS: Array[Color] = [Color(0.3, 0.33, 0.38), Color(0.7, 0.7, 0.7), Color(0.42, 0.26, 0.25)]
## Lado de cada lote. Em cada um cabe uma casa, uma árvore ou nada.
const LOTE := 14.0

var _sorte := RandomNumberGenerator.new()


func _ready() -> void:
	montar()


func montar() -> void:
	_sorte.seed = 7
	comecar()
	bloco(Rect2(-302, 90, 362, 275), CHAO - 1, RUA, Catedral.RUA, false)
	for quadra in QUADRAS:
		_quadra(quadra)
	_faixas()
	_carros()
	terminar()


func _quadra(area: Rect2) -> void:
	bloco(area, CHAO - 1, CALCADA, Catedral.PASSEIO, false)
	var dentro := area.grow(-LARGURA_DA_CALCADA)
	bloco(dentro, CHAO - 1, CALCADA + 0.02, Catedral.GRAMA, false)
	var colunas := int(dentro.size.x / LOTE)
	var linhas := int(dentro.size.y / LOTE)
	var lote := Vector2(dentro.size.x / colunas, dentro.size.y / linhas)
	for coluna in colunas:
		for linha in linhas:
			var centro := dentro.position + lote * Vector2(coluna + 0.5, linha + 0.5)
			var tipo := _sorte.randf()
			if tipo < 0.72:
				_casa(centro, lote)
			elif tipo < 0.92:
				arvore(centro + Vector2(_sorte.randf_range(-2, 2), _sorte.randf_range(-2, 2)), CHAO, _sorte.randf_range(2.2, 3.4), false)


func _casa(centro: Vector2, lote: Vector2) -> void:
	var tamanho := lote - Vector2(_sorte.randf_range(1.5, 4.5), _sorte.randf_range(1.5, 4.5))
	var area := Rect2(centro - tamanho / 2.0, tamanho)
	var altura := CHAO + 3.1 * _sorte.randi_range(1, 3)
	bloco(area, CHAO, altura, PAREDES[_sorte.randi() % PAREDES.size()], false)
	var telhado := TELHADOS[_sorte.randi() % TELHADOS.size()]
	bloco(area.grow(0.3), altura, altura + 0.3, telhado, false)
	bloco(area.grow(-minf(tamanho.x, tamanho.y) * 0.28), altura + 0.3, altura + 0.9, telhado.lightened(0.08), false)


func _faixas() -> void:
	var tinta := Catedral.PEDRA_CLARA
	for z in range(93, 362, 9):
		if not _tem_esquina(z, 158, 166) and not _tem_esquina(z, 228, 236) and not _tem_esquina(z, 295, 305):
			bloco(Rect2(-77.1, z, 0.2, 4), RUA, RUA + 0.02, tinta, false)
	for x in range(-300, 58, 9):
		if not _tem_esquina(x, -82, -72) and not _tem_esquina(x, -10, -2) and not _tem_esquina(x, -158, -150) and not _tem_esquina(x, -234, -226):
			bloco(Rect2(x, 299.9, 4, 0.2), RUA, RUA + 0.02, tinta, false)
	# Faixas de pedestres nas esquinas da avenida.
	for i in 8:
		for z: float in [86.0, 155.5, 167.5, 292.0]:
			bloco(Rect2(-81.6 + i * 1.2, z, 0.6, 2.5), RUA, RUA + 0.02, tinta, false)


func _tem_esquina(inicio: float, de: float, ate: float) -> bool:
	return inicio + 5.0 > de and inicio - 1.0 < ate


## Poucos carros, todos parados: é sábado de manhã cedo.
func _carros() -> void:
	for vaga: Array in [[-81, 272, 0], [-81, 214, 0], [-81, 205, 0], [-81, 128, 0], [-81, 40, 0], [-81, -14, 0],
			[-176, 296, 90], [-122, 296, 90], [-112, 304, 90], [-40, 296, 90], [-6, 262, 0]]:
		var giro := Basis(Vector3.UP, deg_to_rad(vaga[2]))
		var cor := CARROS[_sorte.randi() % CARROS.size()]
		var onde := Vector3(vaga[0], RUA, vaga[1])
		caixa(onde + Vector3.UP * 0.6, Vector3(1.75, 0.7, 4.2), cor, false, CAMADA_GERAL, giro)
		caixa(onde + Vector3.UP * 1.2, Vector3(1.5, 0.55, 2.2), cor.darkened(0.5), false, CAMADA_GERAL, giro)
