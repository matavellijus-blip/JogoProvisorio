@tool
class_name Subterraneo
extends RomaEmBlocos
## Os lugares da cena S10, longe uns dos outros: o quarto de Lucina, o corredor do sonho, a Cloaca Máxima e a
## catacumba da Via Ápia. A mesa de Irene é a mesma casa da cena S7.

const X_DO_QUARTO := 0.0
const X_DO_SONHO := 40.0
const X_DA_CLOACA := 80.0
const FIM_DA_CLOACA := 112.0
const X_DO_GANCHO := 98.0
const Z_DO_GANCHO := -2.35
const Y_DA_AGUA := -0.6
## A pedra molhada em que Lucina sobe para soltar o corpo.
const PEDRA_MOLHADA := Vector3(X_DO_GANCHO + 0.1, -0.15, -1.55)
const X_DA_CATACUMBA := 150.0
const COMECO_DA_CATACUMBA := 6.0
const FIM_DA_CATACUMBA := -30.0
## O nicho onde ela o deixa, na parede da direita.
const Z_DO_NICHO := -12.0
const Y_DO_NICHO := 0.62
const TUFO := Color(0.42, 0.33, 0.25)
const LIMO := Color(0.25, 0.3, 0.22)


func _ready() -> void:
	comecar()
	_quarto()
	_sonho()
	_cloaca()
	_catacumba()
	terminar()


func _quarto() -> void:
	var x := X_DO_QUARTO
	bloco(Rect2(x - 4, -3, 8, 7), -0.3, 0, TIJOLO.darkened(0.2))
	bloco(Rect2(x - 4, -3.3, 8, 0.3), 0, 3.2, REBOCO, false)
	bloco(Rect2(x - 4.3, -3.3, 0.3, 7.3), 0, 3.2, REBOCO, false)
	bloco(Rect2(x + 4, -3.3, 0.3, 7.3), 0, 3.2, REBOCO, false)
	bloco(Rect2(x - 4, -3, 8, 7), 3.2, 3.4, MADEIRA.darkened(0.3), false)
	bloco(Rect2(x - 1.2, -2.6, 2.4, 1.1), 0.12, 0.3, MADEIRA, false)
	bloco(Rect2(x - 1.15, -2.55, 2.3, 1.0), 0.3, 0.42, Color(0.7, 0.62, 0.55), false)
	bloco(Rect2(x - 1.1, -2.35, 0.32, 0.6), 0.42, 0.51, Color(0.84, 0.8, 0.72), false)
	bloco(Rect2(x + 2.4, -3.0, 0.9, 0.05), 1.3, 2.4, Color(0.14, 0.2, 0.36), false)
	bloco(Rect2(x - 2.0, -2.8, 0.5, 0.5), 0, 0.6, MADEIRA, false)


## Pedra sem fim, com água correndo dos dois lados.
func _sonho() -> void:
	var x := X_DO_SONHO
	bloco(Rect2(x - 1.3, -30, 2.6, 42), -0.3, 0, PEDRA)
	for lado: float in [-1.0, 1.0]:
		bloco(Rect2(x + lado * 1.75 - 0.45, -30, 0.9, 42), -0.5, -0.16, Color(0.16, 0.24, 0.3), false)
		bloco(Rect2(x + lado * 2.45 - 0.25, -30, 0.5, 42), -0.5, 3.6, PEDRA.darkened(0.2), false)
		for i in 9:
			bloco(Rect2(x + lado * 2.1 - 0.16, 8 - 4.4 * i, 0.32, 0.6), -0.4, 3.6, PEDRA.lightened(0.05), false)
	bloco(Rect2(x - 2.7, -30, 5.4, 42), 3.6, 3.9, PEDRA.darkened(0.3), false)


## A abóbada de pedra, o passeio estreito, a água embaixo e o gancho na parede.
func _cloaca() -> void:
	var de := X_DA_CLOACA
	var ate := FIM_DA_CLOACA
	bloco(Rect2(de, -0.9, ate - de, 2.6), -1.6, 0, PEDRA.darkened(0.1))
	bloco(Rect2(de, -2.8, ate - de, 1.9), -1.6, -1.2, PEDRA.darkened(0.4), false)
	bloco(Rect2(de, -2.8, ate - de, 1.9), -1.2, Y_DA_AGUA, Color(0.13, 0.16, 0.13), false)
	bloco(Rect2(de, -3.3, ate - de, 0.5), -1.6, 3.2, PEDRA.darkened(0.05), false)
	bloco(Rect2(de, -2.8, ate - de, 0.03), -0.7, 0.1, LIMO, false)
	# A abóbada, em aduelas.
	for i in 7:
		var volta := PI * (i + 0.5) / 7.0
		var x_meio := (de + ate) / 2.0
		caixa(Vector3(x_meio, 2.4 + sin(volta) * 1.7, -0.55 + cos(volta) * 2.4), Vector3(ate - de, 0.35, 1.25), PEDRA.darkened(0.12 + 0.04 * (i % 2)), false, CAMADA_GERAL, Basis(Vector3.RIGHT, -(volta - PI / 2)))
	var x := de + 1.0
	while x < ate:
		bloco(Rect2(x, -2.82, 0.05, 0.05), -0.4, 3.0, PEDRA.darkened(0.3), false)
		x += 1.9
	bloco(Rect2(de - 0.4, -3.3, 0.4, 5.0), -1.6, 4.5, CORTE, false)
	bloco(Rect2(ate, -3.3, 0.4, 5.0), -1.6, 4.5, CORTE, false)
	# O gancho de ferro.
	bloco(Rect2(X_DO_GANCHO - 0.05, -2.82, 0.1, 0.36), 1.24, 1.32, Color(0.2, 0.18, 0.17), false)
	bloco(Rect2(X_DO_GANCHO - 0.05, -2.5, 0.1, 0.07), 1.24, 1.5, Color(0.2, 0.18, 0.17), false)
	bloco(Rect2(PEDRA_MOLHADA.x - 0.6, PEDRA_MOLHADA.z - 0.35, 1.2, 1.0), -1.2, PEDRA_MOLHADA.y, PEDRA.darkened(0.25), false)
	bloco(Rect2(PEDRA_MOLHADA.x - 0.6, PEDRA_MOLHADA.z - 0.35, 1.2, 1.0), PEDRA_MOLHADA.y, PEDRA_MOLHADA.y + 0.01, LIMO, false)


## Corredor estreito cavado no tufo, com nichos fechados nas duas paredes e riscos de quem passou por ali.
func _catacumba() -> void:
	var x := X_DA_CATACUMBA
	var de := FIM_DA_CATACUMBA
	var ate := COMECO_DA_CATACUMBA
	bloco(Rect2(x - 1.0, de, 2.0, ate - de), -0.3, 0, TUFO.darkened(0.25))
	bloco(Rect2(x - 1.0, de, 2.0, ate - de), 2.7, 3.0, TUFO.darkened(0.3), false)
	bloco(Rect2(x - 1.6, de, 0.6, ate - de), -0.3, 3.0, TUFO, false)
	bloco(Rect2(x - 1.6, de - 0.4, 3.2, 0.4), -0.3, 3.0, TUFO.darkened(0.4), false)
	# A parede da direita tem o vão do nicho.
	var a := Z_DO_NICHO - 1.05
	var b := Z_DO_NICHO + 1.05
	bloco(Rect2(x + 1.0, de, 0.9, a - de), -0.3, 3.0, TUFO, false)
	bloco(Rect2(x + 1.0, b, 0.9, ate - b), -0.3, 3.0, TUFO, false)
	bloco(Rect2(x + 1.0, a, 0.9, b - a), -0.3, Y_DO_NICHO, TUFO, false)
	bloco(Rect2(x + 1.0, a, 0.9, b - a), Y_DO_NICHO + 0.75, 3.0, TUFO, false)
	bloco(Rect2(x + 1.75, a, 0.3, b - a), Y_DO_NICHO, Y_DO_NICHO + 0.75, TUFO.darkened(0.5), false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 95
	for lado: float in [-1.0, 1.0]:
		var z := ate - 1.6
		while z > de + 1.5:
			if lado < 0.0 or absf(z - Z_DO_NICHO) > 2.3:
				for y: float in [0.5, 1.3, 2.05]:
					var tampa := TUFO.lightened(sorte.randf_range(0.12, 0.3))
					bloco(Rect2(x + lado * 0.985 - 0.03, z - 0.92, 0.06, 1.84), y, y + 0.6, tampa, false)
					# Riscos curtos na argamassa: aqui entram os nomes, quando houver textura.
					for i in sorte.randi_range(3, 7):
						bloco(Rect2(x + lado * 0.95 - 0.005, z - 0.6 + 0.17 * i, 0.012, 0.02), y + 0.24, y + 0.24 + sorte.randf_range(0.08, 0.2), CORTE, false)
			z -= 2.3
