@tool
class_name Catedral
extends ConstrutorBlocos
## A catedral inteira em blocos cinzas, por fora e por dentro, com as medidas da planta.
## x cresce para leste a partir da porta principal; z cresce para sul a partir do meio da nave.
## Para mudar o prédio, altere as medidas aqui; a cena se refaz ao abrir.

const VIDRO := Color(0.45, 0.62, 0.9, 0.38)
const PEDRA := Color(0.62, 0.62, 0.63)
const PEDRA_CLARA := Color(0.72, 0.72, 0.72)
const PEDRA_ESCURA := Color(0.46, 0.46, 0.49)
const PISO := Color(0.54, 0.53, 0.52)
const PISO_CRIPTA := Color(0.36, 0.35, 0.36)
const TELHA := Color(0.36, 0.37, 0.41)
const MADEIRA := Color(0.43, 0.36, 0.3)
const GRAMA := Color(0.4, 0.5, 0.36)
const FOLHA := Color(0.29, 0.4, 0.27)
const PASSEIO := Color(0.74, 0.72, 0.68)
const RUA := Color(0.27, 0.28, 0.3)
const AMARELO := Color(0.88, 0.68, 0.22)
const VERMELHO := Color(0.7, 0.16, 0.2)
const AZUL := Color(0.18, 0.36, 0.72)

## Altura do teto da nave, das asas e do altar.
const NAVE := 26.0
## Altura dos corredores laterais.
const LATERAL := 11.0
## Chão do lado de fora, seis degraus abaixo do piso da igreja.
const JARDIM := -0.9
const CRIPTA := -5.0
const CORO := 11.4
const SINO := 38.0
const POCO := Rect2(45.7, 33.7, 4.6, 4.6)
const ESCADA_DA_CRIPTA := Rect2(83, -12.4, 4.6, 2.4)
## Banco de Raphael: no meio de um vão, para nenhuma coluna tapar a luz do vitral.
const BANCO := Vector3(41, 0, 3.4)


func _ready() -> void:
	montar()


func montar() -> void:
	comecar()
	_pisos()
	_frente()
	_nave()
	_asas()
	_altar()
	_fundo()
	_salas()
	_claustro()
	_batisterio()
	_torre()
	_cripta()
	_telhados()
	_exterior()
	terminar()
	for obra in ObrasCatedral.PRINCIPAIS:
		_pedestal(obra, VERMELHO)
	for obra in ObrasCatedral.SECRETAS:
		_pedestal(obra, AZUL)


func _pisos() -> void:
	piso(Rect2(0, -13, 104, 26), 0, 1, PISO, [ESCADA_DA_CRIPTA])
	piso(Rect2(68, -32, 14, 19), 0, 1, PISO)
	piso(Rect2(68, 13, 14, 19), 0, 1, PISO)
	piso(Rect2(0, -24, 11, 11), 0, 1, PISO)
	piso(Rect2(84, -26, 16, 13), 0, 1, PISO)
	piso(Rect2(84, 13, 16, 13), 0, 1, PISO)
	piso(Rect2(28, 13, 40, 38), 0, 1, PEDRA_CLARA, [Rect2(33, 18, 30, 28)])
	piso(Rect2(33, 18, 30, 28), 0, 1, GRAMA, [POCO])
	laje(circulo(Vector2(104, 0), 13.4, -90, 90, 18), -1, 0, PISO)
	for angulo: float in [-40, 0, 40]:
		laje(circulo(_capela(angulo), 4.9, 0, 330, 11), -1, 0, PISO)
	laje(circulo(Vector2(7, 20), 7.2, 22.5, 337.5, 7), -1, 0, PISO)


## Entrada, com o coro do órgão em cima.
func _frente() -> void:
	parede(Vector2(0, -13), Vector2(0, 13), 0, NAVE, PEDRA, [[13, 4.4, 0, 6]])
	parede(Vector2(8, -13), Vector2(8, 13), 0, LATERAL, PEDRA, [[13, 5, 0, 7]], 0.6, 0.0)
	piso(Rect2(0, -13, 11, 26), CORO, 0.4, PISO)
	parede(Vector2(11, -13), Vector2(11, -7), LATERAL, NAVE, PEDRA)
	parede(Vector2(11, 7), Vector2(11, 13), LATERAL, NAVE, PEDRA)
	bloco(Rect2(10.8, -6.5, 0.2, 13), CORO, CORO + 1.1, PEDRA_CLARA)
	# Rosácea: o vidro fica do lado de fora, e os tubos do órgão deixam o meio livre.
	bloco(Rect2(-0.55, -3, 0.05, 6), 15, 21, VIDRO, false)
	for lado: float in [-1, 1]:
		for i in 6:
			cilindro(Vector3(1.4, CORO, lado * (3.4 + i * 0.7)), 0.28, 7.5 - absf(i - 2.5), PEDRA_ESCURA)
	bloco(Rect2(1.0, -1.4, 0.8, 2.8), CORO, CORO + 1.1, MADEIRA)


func _nave() -> void:
	# Do lado de fora de cada lado: janelas, menos onde há uma obra encostada.
	var norte: Array = [[5.75, 2.5, 0, 3]]
	for x: float in [17, 29, 35, 41, 53, 65]:
		norte.append([x, 2.4, 3.5, 9.5, true])
	parede(Vector2(0, -13), Vector2(68, -13), 0, LATERAL, PEDRA, norte)
	var sul: Array = [[7, 3, 0, 4], [65.2, 2.5, 0, 3.5]]
	for x: float in [17, 23]:
		sul.append([x, 2.4, 3.5, 9.5, true])
	for x: float in [29, 35, 47, 59]:
		sul.append([x, 2.4, 5.6, 9.8, true])
	sul.append([BANCO.x, 4, 5.6, 9.8, true])
	parede(Vector2(0, 13), Vector2(68, 13), 0, LATERAL, PEDRA, sul)
	parede(Vector2(0, 13), Vector2(11, 13), LATERAL, NAVE, PEDRA)
	for z: float in [-7, 7]:
		_arcada(Vector2(8, z), Vector2(68, z), 10, 9)
		var altas: Array = []
		for i in 9:
			altas.append([6 + i * 6, 2.6, 17, 23.5, true])
		parede(Vector2(11, z), Vector2(68, z), LATERAL, NAVE, PEDRA, altas)
	for x in range(14, 63, 3):
		for z: float in [-3.7, 3.7]:
			var do_raphael := z > 0 and absf(x + 0.0 - BANCO.x) < 0.1
			_banco(Vector3(x, 0, z), AMARELO if do_raphael else MADEIRA)


func _asas() -> void:
	for lado: float in [-1, 1]:
		for x: float in [68, 82]:
			parede(Vector2(x, lado * 13), Vector2(x, lado * 32), 0, NAVE, PEDRA, [[5.5, 3, 8, 21, true], [13.5, 3, 8, 21, true]])
			parede(Vector2(x, lado * 7), Vector2(x, lado * 13), 0, NAVE, PEDRA, [[3, 4.4, 0, 9]])
		parede(Vector2(68, lado * 32), Vector2(82, lado * 32), 0, NAVE, PEDRA, [[7, 6, 8, 22, true]])


func _altar() -> void:
	for lado: float in [-1, 1]:
		parede(Vector2(82, lado * 13), Vector2(104, lado * 13), 0, LATERAL, PEDRA, [[9.5, 2.6, 0, 3]])
		_arcada(Vector2(82, lado * 7), Vector2(104, lado * 7), 4, 8.5)
		var altas: Array = []
		for i in 4:
			altas.append([2.75 + i * 5.5, 2.4, 14, 23.5, true])
		parede(Vector2(82, lado * 7), Vector2(104, lado * 7), LATERAL, NAVE, PEDRA, altas)
	bloco(Rect2(92, -4.5, 9, 9), 0, 0.45, PEDRA_CLARA)
	escada(Vector3(90.8, 0, 0), Vector3(92, 0.45, 0), 9, PEDRA_CLARA)
	bloco(Rect2(95.5, -2, 1.4, 4), 0.45, 1.45, PEDRA_ESCURA)
	caixa(Vector3(100.4, 4.2, 0), Vector3(0.3, 5.5, 0.35), MADEIRA)
	caixa(Vector3(100.4, 5.4, 0), Vector3(0.3, 0.35, 3), MADEIRA)


## Meia-volta atrás do altar, com as três capelas.
func _fundo() -> void:
	var centro := Vector2(104, 0)
	var fora := circulo(centro, 13, -90, 90, 9)
	for i in 9:
		var angulo := -80 + i * 20
		var largura := fora[i].distance_to(fora[i + 1])
		var vao: Array = [largura / 2, 2.6, 0, 4.5] if absi(angulo) in [0, 40] else [largura / 2, 1.8, 3.5, 9, true]
		parede(fora[i], fora[i + 1], 0, LATERAL, PEDRA, [vao], 1.0, 0.1)
	var dentro := circulo(centro, 7, -90, 90, 5)
	for i in 5:
		var largura := dentro[i].distance_to(dentro[i + 1])
		parede(dentro[i], dentro[i + 1], 0, LATERAL, PEDRA, [[largura / 2, 3, 0, 8.5]], 0.9, 0.1)
		parede(dentro[i], dentro[i + 1], LATERAL, NAVE, PEDRA, [[largura / 2, 2, 14, 23, true]], 0.9, 0.1)
	for angulo: float in [-40, 0, 40]:
		var meio := _capela(angulo)
		var volta := circulo(meio, 4.6, angulo - 180, angulo + 180, 12)
		for i in 12:
			var entre := (volta[i] + volta[i + 1]) / 2.0
			if entre.distance_to(centro) > 13.3:
				var janela: Array = [[1.2, 1, 3, 6.5, true]] if i % 2 == 0 else []
				parede(volta[i], volta[i + 1], 0, 8, PEDRA, janela, 0.6, 0.1)


## Sacristia ao norte do altar e administração ao sul.
func _salas() -> void:
	for lado: float in [-1, 1]:
		parede(Vector2(84, lado * 13), Vector2(84, lado * 26), 0, 6, PEDRA)
		parede(Vector2(100, lado * 13), Vector2(100, lado * 26), 0, 6, PEDRA, [[7, 2.4, 2, 4.5, true]])
		parede(Vector2(84, lado * 26), Vector2(100, lado * 26), 0, 6, PEDRA, [[5, 2.4, 2, 4.5, true], [11, 2.4, 2, 4.5, true]])
	bloco(Rect2(86, -25.2, 9, 1), 0, 2.6, MADEIRA)
	bloco(Rect2(90, -20.5, 4, 1.6), 0, 0.95, MADEIRA)
	# A chave da cripta.
	bloco(Rect2(91.8, -19.9, 0.4, 0.15), 0.95, 1.05, AMARELO, false)
	bloco(Rect2(93.4, 22, 3.2, 1.2), 0, 0.78, MADEIRA)
	bloco(Rect2(94.7, 22.3, 0.5, 0.35), 0.78, 0.81, PEDRA_ESCURA, false)
	caixa(Vector3(94.95, 0.98, 22.7), Vector3(0.5, 0.34, 0.03), AZUL, false)
	bloco(Rect2(85, 15, 0.8, 8), 0, 2.2, PEDRA_ESCURA)


func _claustro() -> void:
	parede(Vector2(28, 13), Vector2(28, 51), 0, 5.3, PEDRA)
	parede(Vector2(28, 51), Vector2(68, 51), 0, 5.3, PEDRA)
	parede(Vector2(68, 32), Vector2(68, 51), 0, 5.3, PEDRA)
	for z: float in [18, 46]:
		_arcada(Vector2(33, z), Vector2(63, z), 6, 3.6, 5, 0.6)
	for x: float in [33, 63]:
		_arcada(Vector2(x, 18), Vector2(x, 46), 6, 3.6, 5, 0.6)
	# Borda do poço, aberta no canto por onde se desce.
	bloco(Rect2(45.4, 33.4, 0.3, 5.2), 0, 0.8, PEDRA_ESCURA)
	bloco(Rect2(45.7, 33.4, 4.9, 0.3), 0, 0.8, PEDRA_ESCURA)
	bloco(Rect2(50.3, 33.7, 0.3, 3.3), 0, 0.8, PEDRA_ESCURA)
	bloco(Rect2(45.7, 38.3, 3.3, 0.3), 0, 0.8, PEDRA_ESCURA)


func _batisterio() -> void:
	var volta := circulo(Vector2(7, 20), 7, -67.5, 247.5, 7)
	for i in 7:
		var largura := volta[i].distance_to(volta[i + 1])
		var janela: Array = [[largura / 2, 1.6, 3, 6.5, true]] if i % 2 == 0 else []
		parede(volta[i], volta[i + 1], 0, 8, PEDRA, janela, 0.8, 0.3)
	cilindro(Vector3(7, 0, 19.5), 1.3, 1.0, PEDRA_CLARA, 1.3, 8)
	cilindro(Vector3(7, 1.0, 19.5), 1.1, 0.03, VIDRO, 1.1, 8, false)


func _torre() -> void:
	var sino: Array = [5.5, 5.5, SINO + 1.1, SINO + 7, false]
	var frestas := func(lado_do_sino: Array) -> Array: return [lado_do_sino]
	parede(Vector2(0, -24), Vector2(0, -13), 0, 48, PEDRA, frestas.call(sino))
	parede(Vector2(11, -24), Vector2(11, -13), 0, 48, PEDRA, frestas.call(sino))
	parede(Vector2(0, -24), Vector2(11, -24), 0, 48, PEDRA, frestas.call(sino))
	parede(Vector2(0, -13), Vector2(11, -13), LATERAL, SINO, PEDRA, [[9.6, 1.6, CORO, 14]])
	parede(Vector2(0, -13), Vector2(11, -13), SINO, 48, PEDRA, [sino])
	escada_quadrada(Vector2(5.5, -18.5), 10, 1.6, 0, 3.8, 10, PEDRA_CLARA, true)
	piso(Rect2(0, -24, 11, 11), SINO, 0.4, PISO, [Rect2(0, -24, 8.9, 2.1)])
	bloco(Rect2(0.5, -21.9, 8.4, 0.15), SINO, SINO + 1, PEDRA_CLARA)
	cilindro(Vector3(5.5, 42.4, -18.5), 1.3, 2.0, AMARELO, 0.6)
	cilindro(Vector3(5.5, 44.4, -18.5), 0.1, 3.6, MADEIRA)


func _cripta() -> void:
	piso(Rect2(72, -12.4, 36, 24.8), CRIPTA, 0.5, PISO_CRIPTA)
	parede(Vector2(72, -12.4), Vector2(72, 12.4), CRIPTA, -1, PEDRA_ESCURA, [], 0.5)
	parede(Vector2(108, -12.4), Vector2(108, 12.4), CRIPTA, -1, PEDRA_ESCURA, [], 0.5)
	parede(Vector2(72, -12.6), Vector2(108, -12.6), CRIPTA, -1, PEDRA_ESCURA, [], 0.4)
	parede(Vector2(72, 12.6), Vector2(108, 12.6), CRIPTA, -1, PEDRA_ESCURA, [[3, 1.8, CRIPTA, -2.6]], 0.4)
	for x in range(80, 105, 6):
		for z: float in [-4.5, 4.5]:
			cilindro(Vector3(x, CRIPTA, z), 0.5, 4, PEDRA)
	escada(Vector3(83, 0, -11.2), Vector3(89.5, CRIPTA, -11.2), 2.4, PEDRA_CLARA)
	bloco(Rect2(83, -10, 4.8, 0.2), 0, 1, PEDRA_CLARA)
	bloco(Rect2(87.6, -12.4, 0.2, 2.4), 0, 1, PEDRA_CLARA)
	# Poço do claustro e o túnel que o liga à cripta.
	piso(Rect2(45.2, 33.2, 5.6, 5.6), CRIPTA, 0.5, PISO_CRIPTA)
	parede(Vector2(45.5, 33.5), Vector2(45.5, 38.5), CRIPTA, -0.9, PEDRA_ESCURA, [], 0.4, 0.2)
	parede(Vector2(45.5, 33.5), Vector2(50.5, 33.5), CRIPTA, -0.9, PEDRA_ESCURA, [], 0.4, 0.2)
	parede(Vector2(45.5, 38.5), Vector2(50.5, 38.5), CRIPTA, -0.9, PEDRA_ESCURA, [], 0.4, 0.2)
	parede(Vector2(50.5, 33.5), Vector2(50.5, 38.5), CRIPTA, -0.9, PEDRA_ESCURA, [[2.5, 1.8, CRIPTA, -2.6]], 0.4, 0.2)
	escada_quadrada(Vector2(48, 36), 4.6, 1.1, CRIPTA, 5.0 / 3.0, 3, PEDRA_CLARA, false)
	piso(Rect2(50.3, 35, 25.7, 2), CRIPTA, 0.5, PISO_CRIPTA)
	piso(Rect2(74, 12.4, 2, 22.6), CRIPTA, 0.5, PISO_CRIPTA)
	bloco(Rect2(50.7, 34.8, 25.5, 2.4), -2.6, -2.3, PEDRA_ESCURA)
	bloco(Rect2(73.8, 12.8, 2.4, 22), -2.6, -2.3, PEDRA_ESCURA)
	bloco(Rect2(50.7, 34.8, 23.1, 0.2), CRIPTA, -2.6, PEDRA_ESCURA)
	bloco(Rect2(50.7, 37, 25.5, 0.2), CRIPTA, -2.6, PEDRA_ESCURA)
	bloco(Rect2(73.8, 12.8, 0.2, 22.2), CRIPTA, -2.6, PEDRA_ESCURA)
	bloco(Rect2(76, 12.8, 0.2, 24.4), CRIPTA, -2.6, PEDRA_ESCURA)


func _telhados() -> void:
	var alto := CAMADA_TELHADO
	bloco(Rect2(-0.5, -13.5, 12, 27), NAVE, NAVE + 0.5, TELHA, true, alto)
	bloco(Rect2(11, -7.5, 93, 15), NAVE, NAVE + 0.5, TELHA, true, alto)
	bloco(Rect2(67.5, -32.5, 15, 65), NAVE, NAVE + 0.5, TELHA, true, alto)
	for lado: float in [-1, 1]:
		bloco(Rect2(11, minf(lado * 7, lado * 13.5), 57, 6.5), LATERAL, LATERAL + 0.4, TELHA, true, alto)
		bloco(Rect2(82, minf(lado * 7, lado * 13.5), 22, 6.5), LATERAL, LATERAL + 0.4, TELHA, true, alto)
		bloco(Rect2(83.5, minf(lado * 13.5, lado * 26.5), 17, 13), 6, 6.4, TELHA, true, alto)
	var centro := Vector2(104, 0)
	laje(circulo(centro, 7.6, -90, 90, 10), NAVE, NAVE + 0.5, TELHA, alto)
	var dentro := circulo(centro, 7, -90, 90, 10)
	var fora := circulo(centro, 13.6, -90, 90, 10)
	for i in 10:
		laje([dentro[i], fora[i], fora[i + 1], dentro[i + 1]], LATERAL, LATERAL + 0.4, TELHA, alto)
	for angulo: float in [-40, 0, 40]:
		laje(circulo(_capela(angulo), 5, 0, 330, 11), 8, 8.4, TELHA, alto)
		cilindro(Vector3(_capela(angulo).x, 8.4, _capela(angulo).y), 5, 2.6, TELHA, 0.0, 12, false, alto)
	laje(circulo(Vector2(7, 20), 7.5, 22.5, 337.5, 7), 8, 8.4, TELHA, alto)
	cilindro(Vector3(7, 8.4, 20), 7.2, 4.5, TELHA, 0.0, 8, false, alto)
	for area: Rect2 in [Rect2(28, 13.5, 40, 4.8), Rect2(28, 45.7, 40, 5.6), Rect2(28, 18.3, 5.3, 27.4), Rect2(62.7, 18.3, 5.3, 27.4)]:
		bloco(area, 5, 5.3, TELHA, true, alto)
	_duas_aguas(Vector3(52, NAVE + 0.5, 0), 15, 9, 105, true)
	_duas_aguas(Vector3(75, NAVE + 0.5, 0), 15, 9, 65, false)
	cilindro(Vector3(104, NAVE + 0.5, 0), 7.5, 9, TELHA, 0.0, 20, false, alto)
	bloco(Rect2(-0.8, -24.8, 12.6, 12.6), 48, 48.5, TELHA, true, alto)
	var ponta := CylinderMesh.new()
	ponta.bottom_radius = 8.6
	ponta.top_radius = 0.0
	ponta.height = 16
	ponta.radial_segments = 4
	malha(ponta, Transform3D(Basis(Vector3.UP, PI / 4), Vector3(5.5, 56.5, -18.5)), TELHA, alto)


func _exterior() -> void:
	piso(Rect2(-110, -75, 260, 165), JARDIM, 1, GRAMA, [Rect2(1, -13, 107, 26), POCO.grow(0.2)])
	bloco(Rect2(-82, -75, 10, 165), JARDIM, JARDIM + 0.03, RUA, false)
	bloco(Rect2(-72, -75, 4, 165), JARDIM, JARDIM + 0.06, PASSEIO, false)
	bloco(Rect2(-68, -4, 65.4, 8), JARDIM, JARDIM + 0.04, PASSEIO, false)
	for z in range(-72, 88, 9):
		bloco(Rect2(-77.1, z, 0.2, 4), JARDIM, JARDIM + 0.05, PEDRA_CLARA, false)
	escada(Vector3(-2.6, JARDIM, 0), Vector3(-0.5, 0, 0), 16, PEDRA_CLARA)
	# Ônibus parado diante do passeio.
	bloco(Rect2(-75.4, -1, 2.6, 11), JARDIM + 0.5, JARDIM + 3.3, AMARELO)
	bloco(Rect2(-75.45, -0.5, 2.7, 10), JARDIM + 1.7, JARDIM + 2.6, PEDRA_ESCURA, false)
	# Marca de onde o padre alcança Raphael.
	bloco(Rect2(-37.2, -4, 0.4, 8), JARDIM, JARDIM + 0.07, VERMELHO, false)
	for i in 5:
		for z: float in [-9.5, 9.5]:
			_arvore(Vector2(-62 + i * 11, z), 2.2)
	for ponto: Vector2 in [Vector2(-60, -30), Vector2(-44, -38), Vector2(-25, -28), Vector2(-14, -42), Vector2(-58, 34), Vector2(-40, 46),
			Vector2(-24, 30), Vector2(-12, 48), Vector2(-32, 22), Vector2(14, -42), Vector2(66, -44), Vector2(98, -42), Vector2(122, -28),
			Vector2(128, 22), Vector2(110, 44), Vector2(88, 56), Vector2(-52, 20), Vector2(-16, 38)]:
		_arvore(ponto, 3.2)
	# Cemitério, ao norte.
	for x in range(23, 60, 6):
		for z: float in [-41, -35, -29]:
			bloco(Rect2(x, z, 1.1, 0.25), JARDIM, JARDIM + 1.2, PEDRA)
	# Horta murada: o esconderijo que Raphael procura. O portão fica aberto para o teste.
	parede(Vector2(-4, 27), Vector2(-4, 57), JARDIM, 1.7, PEDRA, [[6.5, 2.4, JARDIM, 3]], 0.5, 0.25)
	parede(Vector2(-4, 57), Vector2(28, 57), JARDIM, 1.7, PEDRA, [], 0.5, 0.25)
	parede(Vector2(28, 51), Vector2(28, 57), JARDIM, 1.7, PEDRA, [], 0.5, 0.25)
	parede(Vector2(-4, 27), Vector2(2, 25.3), JARDIM, 1.7, PEDRA, [], 0.5, 0.25)
	for z in range(42, 55, 4):
		bloco(Rect2(2, z, 20, 1.4), JARDIM, JARDIM + 0.4, FOLHA)
	# Limites do terreno, invisíveis.
	for lado: Array in [[Vector3(-90, 10, 7), Vector3(1, 24, 170)], [Vector3(140, 10, 7), Vector3(1, 24, 170)],
			[Vector3(20, 10, -65), Vector3(260, 24, 1)], [Vector3(20, 10, 80), Vector3(260, 24, 1)]]:
		var barreira := BoxShape3D.new()
		barreira.size = lado[1]
		colisao(barreira, Transform3D(Basis.IDENTITY, lado[0]))


func _capela(angulo: float) -> Vector2:
	return Vector2(104, 0) + Vector2.from_angle(deg_to_rad(angulo)) * 15.5


func _arcada(a: Vector2, b: Vector2, vaos: int, altura_vao: float, altura := LATERAL, espessura := 1.0) -> void:
	var passo := a.distance_to(b) / vaos
	var lista: Array = []
	for i in vaos:
		lista.append([passo * (i + 0.5), passo - 1.1, 0, altura_vao])
	parede(a, b, 0, altura, PEDRA, lista, espessura, 0.55)


func _banco(ponto: Vector3, cor: Color) -> void:
	bloco(Rect2(ponto.x - 0.25, ponto.z - 1.9, 0.5, 3.8), 0, 0.45, cor)
	bloco(Rect2(ponto.x - 0.33, ponto.z - 1.9, 0.08, 3.8), 0, 0.95, cor)


func _arvore(ponto: Vector2, raio: float) -> void:
	cilindro(Vector3(ponto.x, JARDIM, ponto.y), 0.25, 3, MADEIRA)
	var copa := SphereMesh.new()
	copa.radius = raio
	copa.height = raio * 2.0
	copa.radial_segments = 12
	copa.rings = 6
	malha(copa, Transform3D(Basis.IDENTITY, Vector3(ponto.x, JARDIM + 2.4 + raio, ponto.y)), FOLHA)


func _duas_aguas(base: Vector3, largura: float, altura: float, comprimento: float, no_eixo_x: bool) -> void:
	var forma := PrismMesh.new()
	forma.size = Vector3(largura, altura, comprimento)
	var giro := Basis(Vector3.UP, PI / 2 if no_eixo_x else 0.0)
	malha(forma, Transform3D(giro, base + Vector3.UP * altura / 2.0), TELHA, CAMADA_TELHADO)


## Marca provisória de uma obra: pedestal, uma forma simples e o nome.
func _pedestal(obra: Dictionary, cor: Color) -> void:
	var no := Node3D.new()
	no.position = obra["lugar"]
	add_child(no)
	var secreta := cor == AZUL
	var peca := func(tamanho: Vector3, centro: Vector3, tinta: Color, giro := Vector3.ZERO) -> void:
		var malha_peca := MeshInstance3D.new()
		var forma := BoxMesh.new()
		forma.size = tamanho
		var material := StandardMaterial3D.new()
		material.albedo_color = tinta
		forma.material = material
		malha_peca.mesh = forma
		malha_peca.position = centro
		malha_peca.rotation_degrees = giro
		no.add_child(malha_peca)
	if secreta:
		peca.call(Vector3(0.5, 0.35, 0.5), Vector3(0, 0.175, 0), cor)
	else:
		peca.call(Vector3(1.2, 0.8, 1.2), Vector3(0, 0.4, 0), cor)
		peca.call(Vector3(0.45, 1.1, 0.35), Vector3(0, 1.6, 0), PEDRA_CLARA)
		peca.call(Vector3(0.26, 0.3, 0.26), Vector3(0, 2.32, 0), PEDRA_CLARA)
		var corpo := StaticBody3D.new()
		var colisor := CollisionShape3D.new()
		var forma_corpo := BoxShape3D.new()
		forma_corpo.size = Vector3(1.2, 2.4, 1.2)
		colisor.shape = forma_corpo
		colisor.position.y = 1.2
		corpo.add_child(colisor)
		no.add_child(corpo)
	match obra["id"]:
		"1": # Jovem amarrado ao tronco, cravado de flechas.
			peca.call(Vector3(0.28, 2.6, 0.28), Vector3(0, 2.1, -0.35), MADEIRA)
			for i in 4:
				peca.call(Vector3(0.04, 0.04, 0.6), Vector3(-0.15 + i * 0.1, 1.25 + i * 0.22, 0.4), MADEIRA, Vector3(-15 + i * 12, i * 9 - 14, 0))
		"3": # A cavalo, com o estandarte.
			peca.call(Vector3(0.6, 0.7, 1.8), Vector3(0, 1.5, 0), PEDRA_ESCURA)
			peca.call(Vector3(0.05, 2.6, 0.05), Vector3(0.4, 2.6, 0), MADEIRA)
			peca.call(Vector3(0.9, 0.6, 0.04), Vector3(0.85, 3.5, 0), PEDRA_CLARA)
		"4": # O dragão aos pés.
			peca.call(Vector3(2.4, 0.5, 0.6), Vector3(0, 1.05, -0.5), PEDRA_ESCURA, Vector3(0, 20, 12))
			peca.call(Vector3(0.05, 2.4, 0.05), Vector3(0.35, 1.9, -0.2), MADEIRA, Vector3(20, 0, 15))
	var nome := Label3D.new()
	nome.text = obra["nome"]
	nome.position.y = 1.0 if secreta else 3.0
	if obra["id"] in ["1", "3"]:
		nome.position.y = 4.1
	nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nome.font_size = 64
	nome.outline_size = 16
	nome.pixel_size = 0.0045
	no.add_child(nome)
