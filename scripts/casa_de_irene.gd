@tool
class_name CasaDeIrene
extends RomaEmBlocos
## A casa de Irene, junto à escada alta do palácio: um quarto só, com a cama, a mesa e uma janela para a rua.
## À esquerda fica a porta da rua, onde a carroça espera; à direita, a escada. Mais longe, o campo das flechas, à noite.

const X_DA_PORTA := -7.0
const X_DA_TROUXA := -3.35
const X_DA_MESA := -2.6
const X_DA_CAMA := 2.4
const Z_DA_CAMA := -1.35
const ALTO_DA_CAMA := 0.42
const X_DA_JANELA := 4.9
const X_DA_ESCADA := 7.0
const X_DO_CAMPO := 80.0
const FUNDO := -2.7
const TETO := 3.0
const Y_DO_ALTO := 4.0


func _ready() -> void:
	comecar()
	_quarto()
	_moveis()
	_escada_alta()
	_rua()
	_campo()
	terminar()


func _quarto() -> void:
	chao(X_DA_PORTA, X_DA_ESCADA, 0, TIJOLO.darkened(0.1), FUNDO)
	var cor := REBOCO.lightened(0.08)
	var a := X_DA_JANELA - 0.75
	var b := X_DA_JANELA + 0.75
	bloco(Rect2(X_DA_PORTA, FUNDO - 0.3, a - X_DA_PORTA, 0.3), 0, TETO, cor, false)
	bloco(Rect2(b, FUNDO - 0.3, 13.0 - b, 0.3), 0, TETO, cor, false)
	bloco(Rect2(a, FUNDO - 0.3, b - a, 0.3), 0, 0.95, cor, false)
	bloco(Rect2(a, FUNDO - 0.3, b - a, 0.3), 2.2, TETO, cor, false)
	bloco(Rect2(a - 0.08, FUNDO - 0.06, b - a + 0.16, 0.14), 0.87, 0.95, MADEIRA, false)
	bloco(Rect2(X_DA_PORTA, FUNDO, 13.0 - X_DA_PORTA, 0.03), 0, 0.7, Color(0.46, 0.22, 0.17), false)
	bloco(Rect2(X_DA_PORTA, FUNDO - 0.3, X_DA_ESCADA - X_DA_PORTA, FRENTE - FUNDO + 1.25), TETO, TETO + 0.2, MADEIRA.darkened(0.25), false)
	for i in 14:
		bloco(Rect2(X_DA_PORTA + 0.5 + i, FUNDO, 0.13, FRENTE - FUNDO), TETO - 0.14, TETO, MADEIRA, false)
	# A parede da porta da rua, com o vão aberto.
	bloco(Rect2(X_DA_PORTA - 0.3, FUNDO - 0.3, 0.3, 2.1), 0, TETO, cor)
	bloco(Rect2(X_DA_PORTA - 0.3, -0.9, 0.3, FRENTE + 0.9), 2.15, TETO, cor)
	parede_da_frente(X_DA_PORTA, X_DA_ESCADA + 6.0, 0, TETO, FRENTE + 0.9, cor)
	bloco(Rect2(X_DA_PORTA, FRENTE, X_DA_ESCADA - X_DA_PORTA, 0.9), -0.6, 0, TIJOLO.darkened(0.1), false)


func _moveis() -> void:
	# A cama, com a cabeceira à esquerda.
	bloco(Rect2(X_DA_CAMA - 1.15, Z_DA_CAMA - 0.5, 2.3, 1.0), 0.12, 0.3, MADEIRA, false)
	bloco(Rect2(X_DA_CAMA - 1.1, Z_DA_CAMA - 0.45, 2.2, 0.9), 0.3, ALTO_DA_CAMA, Color(0.76, 0.7, 0.58), false)
	bloco(Rect2(X_DA_CAMA - 1.2, Z_DA_CAMA - 0.5, 0.08, 1.0), 0.12, 0.8, MADEIRA, false)
	bloco(Rect2(X_DA_CAMA - 1.05, Z_DA_CAMA - 0.3, 0.32, 0.6), ALTO_DA_CAMA, ALTO_DA_CAMA + 0.09, Color(0.86, 0.82, 0.74), false)
	# A mesa, um banco de cada lado e os dois pratos.
	bloco(Rect2(X_DA_MESA - 0.8, -1.75, 1.6, 0.8), 0.7, 0.76, MADEIRA.lightened(0.12), false)
	for x: float in [X_DA_MESA - 0.72, X_DA_MESA + 0.64]:
		for z: float in [-1.68, -1.08]:
			bloco(Rect2(x, z, 0.08, 0.08), 0, 0.7, MADEIRA, false)
	for x: float in [X_DA_MESA - 1.15, X_DA_MESA + 1.15]:
		bloco(Rect2(x - 0.22, -1.6, 0.44, 0.44), 0.36, 0.43, MADEIRA, false)
		bloco(Rect2(x - 0.16, -1.54, 0.32, 0.32), 0, 0.36, MADEIRA.darkened(0.15), false)
	# Um fogareiro, jarros e ervas penduradas.
	bloco(Rect2(-0.6, -2.55, 1.0, 0.6), 0, 0.75, TIJOLO, false)
	bloco(Rect2(-0.35, -2.4, 0.5, 0.3), 0.75, 0.77, Color(1.0, 0.45, 0.16), false)
	cilindro(Vector3(-0.1, 0.8, -2.25), 0.13, 0.16, Color(0.24, 0.2, 0.2), 0.17, 12, false)
	for x: float in [0.75, 1.0, 6.2]:
		anfora(x, 0, -2.4)
	for i in 4:
		bloco(Rect2(-5.9 + 0.5 * i, -2.62, 0.12, 0.1), 1.7, 2.3, FOLHA.lightened(0.1), false)
		bloco(Rect2(-5.9 + 0.5 * i + 0.05, -2.6, 0.02, 0.02), 2.3, TETO, CORTE, false)
	luz(Vector3(-0.1, 1.5, -1.6), 0.7, 4.5, Color(1.0, 0.62, 0.34))


func _escada_alta() -> void:
	lance(Vector2(X_DA_ESCADA, 0), Vector2(X_DA_ESCADA + 5.2, Y_DO_ALTO), PEDRA.lightened(0.12), FUNDO)
	chao(X_DA_ESCADA + 5.2, X_DA_ESCADA + 9.0, Y_DO_ALTO, PEDRA.lightened(0.05), FUNDO)
	bloco(Rect2(X_DA_ESCADA, FUNDO - 0.3, 9.0, 0.3), TETO, 7.5, REBOCO, false)


## O que se vê pela janela e pela porta.
func _rua() -> void:
	bloco(Rect2(-22, -16, 46, 13.0), -0.6, -0.02, PEDRA.darkened(0.1), false)
	for i in 6:
		var x := -12.0 + 5.2 * i
		bloco(Rect2(x, -11.5, 5.1, 0.8), 0, 6.5 + 1.5 * (i % 3), [REBOCO, TIJOLO, REBOCO_ESCURO][i % 3], false)
		for j in 3:
			bloco(Rect2(x + 0.7 + 1.5 * j, -10.7, 0.7, 0.05), 3.2, 4.3, VAO, false)
	# A rua da carroça, à esquerda.
	bloco(Rect2(-22, -3.0, 22.0 + X_DA_PORTA - 0.3, 6.4), -0.6, 0, PEDRA.darkened(0.1))
	bloco(Rect2(-12.4, -1.7, 2.7, 1.5), 0.55, 0.72, MADEIRA, false)
	bloco(Rect2(-12.4, -1.7, 2.7, 0.08), 0.72, 1.1, MADEIRA, false)
	for z: float in [-1.8, -0.15]:
		for x: float in [-11.8, -10.3]:
			var roda := CylinderMesh.new()
			roda.top_radius = 0.42
			roda.bottom_radius = 0.42
			roda.height = 0.08
			roda.radial_segments = 14
			malha(roda, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 0.42, z)), MADEIRA.darkened(0.2))
	for i in 5:
		anfora(-12.1 + 0.5 * i, 0.72, -1.2)


func _campo() -> void:
	bloco(Rect2(X_DO_CAMPO - 40, -50, 80, 70), -0.6, 0, CampoDasFlechas.CAPIM.darkened(0.2))
	laje(circulo(Vector2(X_DO_CAMPO, 1.2), 4.6, 0, 360, 22), -0.2, 0.006, CampoDasFlechas.TERRA)
	bloco(Rect2(X_DO_CAMPO - 0.09, -0.5, 0.18, 0.18), 0, CampoDasFlechas.ALTO_DA_ESTACA, MADEIRA, false)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 62
	for i in 260:
		var onde := Vector3(X_DO_CAMPO + sorte.randf_range(-20, 20), 0, sorte.randf_range(-24, 9))
		if Vector2(onde.x - X_DO_CAMPO, onde.z - 1.2).length() < 4.9:
			continue
		var alto := sorte.randf_range(0.12, 0.34)
		caixa(onde + Vector3(0, alto / 2.0, 0), Vector3(sorte.randf_range(0.1, 0.5), alto, 0.06), CampoDasFlechas.CAPIM.darkened(sorte.randf_range(0.1, 0.3)), false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(0, PI)))
