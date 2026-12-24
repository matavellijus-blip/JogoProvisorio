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
const FERRO := Color(0.2, 0.18, 0.17)
const PISO := Color(0.47, 0.34, 0.25)
const CAIADA := Color(0.66, 0.6, 0.52)
## Pedras que a água molha: as do sonho e as do canal.
const MOLHADA := Color(0.31, 0.32, 0.34)
const AGUA_DO_CANAL := Color(0.13, 0.16, 0.13)
const AGUA_DO_SONHO := Color(0.16, 0.24, 0.3)


func _ready() -> void:
	_da_casa = {PISO: "chao_batido", CAIADA: "reboco_de_dentro", TUFO: "tufo", LIMO: "limo", FERRO: "metal", MOLHADA: "molhada", AGUA_DO_CANAL: "agua_escura", AGUA_DO_SONHO: "agua"}
	comecar()
	_quarto()
	_sonho()
	_cloaca()
	_catacumba()
	terminar()


func _quarto() -> void:
	var x := X_DO_QUARTO
	bloco(Rect2(x - 4, -3, 8, 7), -0.3, 0, PISO)
	pano(Rect2(x - 4, 0, 8, 3.2), -3.0, CAIADA, [Rect2(x + 2.47, 1.3, 0.76, 1.15)] as Array[Rect2])
	peca("janela_meio_aberta", Transform3D(Basis.IDENTITY, Vector3(x + 2.85, 1.3, -3.0)))
	bloco(Rect2(x + 2.2, -3.6, 1.4, 0.05), 1.0, 2.7, Color(0.14, 0.2, 0.36), false)
	bloco(Rect2(x - 4, -3.0, 8, 0.03), 0, 0.8, BARRA_PINTADA, false)
	bloco(Rect2(x - 4.3, -3.3, 0.3, 7.3), 0, 3.2, CAIADA, false)
	bloco(Rect2(x + 4, -3.3, 0.3, 7.3), 0, 3.2, CAIADA, false)
	bloco(Rect2(x - 4, -3, 8, 7), 3.2, 3.4, MADEIRA.darkened(0.3), false)
	for i in 8:
		bloco(Rect2(x - 3.6 + i, -3, 0.14, 7), 3.05, 3.2, MADEIRA, false)
	peca("cama", Transform3D(Basis.IDENTITY, Vector3(x, 0, -2.05)))
	# A mesinha da lâmpada, o baú e o que é dela.
	peca("res://arte/modelos/cenario/casa_romana/banqueta.gltf", Transform3D(Basis.from_scale(Vector3(0.95, 0.6 / 0.48, 1.1)), Vector3(x - 1.75, 0, -2.55)))
	coisa("cenario/casa_romana/bau", Vector3(x + 3.0, 0, -3.0))
	coisa("props/wicker_basket_01/wicker_basket_01", Vector3(x - 2.7, 0, -2.6), 0.5, 1.5)
	peca("prateleira_da_casa", Transform3D(Basis.IDENTITY, Vector3(x - 3.0, 1.4, -3.0)))
	anfora(x + 1.9, 0, -2.7)


## Pedra sem fim, com água correndo dos dois lados.
func _sonho() -> void:
	var x := X_DO_SONHO
	bloco(Rect2(x - 1.3, -30, 2.6, 42), -0.3, 0, MOLHADA)
	for lado: float in [-1.0, 1.0]:
		bloco(Rect2(x + lado * 1.75 - 0.45, -30, 0.9, 42), -0.5, -0.16, AGUA_DO_SONHO, false)
		bloco(Rect2(x + lado * 2.45 - 0.25, -30, 0.5, 42), -0.5, 3.6, MOLHADA.darkened(0.2), false)
		for i in 9:
			bloco(Rect2(x + lado * 2.1 - 0.16, 8 - 4.4 * i, 0.32, 0.6), -0.4, 3.6, MOLHADA.lightened(0.05), false)
	bloco(Rect2(x - 2.7, 12, 5.4, 0.3), -0.5, 3.9, MOLHADA.lightened(0.45), false)
	bloco(Rect2(x - 2.7, -30.3, 5.4, 0.3), -0.5, 3.9, MOLHADA.lightened(0.45), false)
	bloco(Rect2(x - 2.7, -30, 5.4, 42), 3.6, 3.9, MOLHADA.darkened(0.3), false)


## A abóbada de pedra, o passeio estreito, a água embaixo e o gancho na parede.
func _cloaca() -> void:
	var de := X_DA_CLOACA
	var ate := FIM_DA_CLOACA
	bloco(Rect2(de, -0.9, ate - de, 2.6), -1.6, 0, MOLHADA)
	bloco(Rect2(de, -2.8, ate - de, 1.9), -1.6, -1.2, PEDRA.darkened(0.4), false)
	bloco(Rect2(de, -2.8, ate - de, 1.9), -1.2, Y_DA_AGUA, AGUA_DO_CANAL, false)
	for i in 4:
		peca("tramo_da_cloaca", Transform3D(Basis.from_scale(Vector3((ate - de) / 32.0, 1, 1)), Vector3(de + (ate - de) / 4.0 * i, 0, 0)))
	bloco(Rect2(de, -2.82, ate - de, 0.05), -0.72, -0.42, LIMO, false)
	# O lado da câmera, que só se vê de dentro.
	parede_da_frente(de, ate, -1.6, 4.4, FRENTE + 0.12, MOLHADA)
	# Atrás das pedras, para nenhuma fresta mostrar o céu.
	bloco(Rect2(de, -3.6, ate - de, 0.3), -1.6, 5.0, CORTE, false)
	bloco(Rect2(de - 0.4, -3.3, 0.4, 5.0), -1.6, 4.5, CORTE, false)
	bloco(Rect2(ate, -3.3, 0.4, 5.0), -1.6, 4.5, CORTE, false)
	# O gancho de ferro.
	bloco(Rect2(X_DO_GANCHO - 0.05, -2.82, 0.1, 0.36), 1.24, 1.32, FERRO, false)
	bloco(Rect2(X_DO_GANCHO - 0.05, -2.5, 0.1, 0.07), 1.24, 1.5, FERRO, false)
	bloco(Rect2(PEDRA_MOLHADA.x - 0.6, PEDRA_MOLHADA.z - 0.35, 1.2, 1.0), -1.2, PEDRA_MOLHADA.y, MOLHADA.darkened(0.15), false)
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
	bloco(Rect2(x - 1.6, ate, 3.2, 0.4), -0.3, 3.0, TUFO.darkened(0.4), false)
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
		var giro := Basis(Vector3.UP, -lado * PI / 2)
		var z := ate - 1.15
		while z > de:
			if lado < 0.0 or absf(z - Z_DO_NICHO) > 2.2:
				peca("vao_da_catacumba", Transform3D(giro, Vector3(x + lado * 0.985, 0, z)))
				for y: float in [0.5, 1.3, 2.05]:
					# Riscos curtos na argamassa: aqui entram os nomes, quando houver textura.
					for i in sorte.randi_range(3, 7):
						bloco(Rect2(x + lado * 0.978 - 0.004, z - 0.6 + 0.17 * i, 0.008, 0.012), y + 0.24, y + 0.24 + sorte.randf_range(0.06, 0.15), CORTE, false)
			z -= 2.3
