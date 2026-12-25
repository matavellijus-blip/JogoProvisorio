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
## Casa simples, mas bem cuidada: chão de terra batida e paredes sem buraco.
## Cacos de telha moídos na cal, alisados com o uso.
const PISO := Color(0.44, 0.33, 0.27)
const CAIADA := Color(0.72, 0.64, 0.53)
const BARRA_DELA := Color(0.46, 0.22, 0.17)


## Na cena S10 a casa aparece só por dentro.
@export var com_campo := true


func _ready() -> void:
	_da_casa = {PISO: "chao_de_caco", CAIADA: "reboco_de_dentro", BARRA_DELA: "reboco_de_dentro"}
	comecar()
	_quarto()
	_moveis()
	_escada_alta()
	_rua()
	if com_campo:
		_campo()
	terminar()


func _quarto() -> void:
	chao(X_DA_PORTA, X_DA_ESCADA, 0, PISO, FUNDO)
	var cor := CAIADA
	var a := X_DA_JANELA - 0.75
	var b := X_DA_JANELA + 0.75
	bloco(Rect2(X_DA_PORTA, FUNDO - 0.3, a - X_DA_PORTA, 0.3), 0, TETO, cor, false)
	bloco(Rect2(b, FUNDO - 0.3, 13.0 - b, 0.3), 0, TETO, cor, false)
	bloco(Rect2(a, FUNDO - 0.3, b - a, 0.3), 0, 0.95, cor, false)
	bloco(Rect2(a, FUNDO - 0.3, b - a, 0.3), 2.2, TETO, cor, false)
	bloco(Rect2(a - 0.08, FUNDO - 0.06, b - a + 0.16, 0.14), 0.87, 0.95, MADEIRA, false)
	bloco(Rect2(X_DA_PORTA, FUNDO, 13.0 - X_DA_PORTA, 0.03), 0, 0.7, BARRA_DELA, false)
	bloco(Rect2(X_DA_PORTA, FUNDO - 0.3, X_DA_ESCADA - X_DA_PORTA, FRENTE - FUNDO + 1.25), TETO, TETO + 0.2, MADEIRA.darkened(0.25), false)
	for i in 14:
		bloco(Rect2(X_DA_PORTA + 0.5 + i, FUNDO, 0.13, FRENTE - FUNDO), TETO - 0.14, TETO, MADEIRA, false)
	# A parede da porta da rua, com o vão aberto.
	bloco(Rect2(X_DA_PORTA - 0.3, FUNDO - 0.3, 0.3, 2.1), 0, TETO, cor)
	bloco(Rect2(X_DA_PORTA - 0.3, -0.9, 0.3, FRENTE + 0.9), 2.15, TETO, cor)
	parede_da_frente(X_DA_PORTA, X_DA_ESCADA + 6.0, 0, TETO, FRENTE + 0.9, cor)
	bloco(Rect2(X_DA_PORTA, FRENTE, X_DA_ESCADA - X_DA_PORTA, 0.9), -0.6, 0, PISO, false)


func _moveis() -> void:
	peca("cama", Transform3D(Basis.IDENTITY, Vector3(X_DA_CAMA, 0, Z_DA_CAMA)))
	peca("res://arte/modelos/cenario/casa_romana/mesa_de_trabalho.gltf", Transform3D(Basis.from_scale(Vector3(1.04, 1, 1.25)), Vector3(X_DA_MESA, 0, -1.35)),
			{"papiro": "", "madeira_escura": "", "cera": "", "pano_vermelho": "", "bronze": "", "poste": ""})
	for lado: float in [-1.15, 1.15]:
		coisa("cenario/casa_romana/banqueta", Vector3(X_DA_MESA + lado, 0, -1.38), PI / 2 + 0.08 * lado, 0.9)
	peca("fogareiro", Transform3D(Basis.IDENTITY, Vector3(-0.1, 0, -2.32)))
	peca("ervas", Transform3D(Basis.IDENTITY, Vector3(-5.2, 2.34, -2.55)))
	peca("prateleira_da_casa", Transform3D(Basis.IDENTITY, Vector3(-2.6, 1.45, FUNDO)))
	coisa("cenario/casa_romana/bau", Vector3(6.0, 0, FUNDO))
	coisa("props/wicker_basket_01/wicker_basket_01", Vector3(-0.95, 0.0, -2.35), 0.4, 1.5)
	coisa("props/wooden_bucket_02/wooden_bucket_02", Vector3(1.05, 0.06, -2.3), 0.0, 0.85)
	coisa("cenario/quartel/lenha", Vector3(-6.0, 0, -2.3), 0.0, 0.6)
	for x: float in [0.62, 6.75]:
		anfora(x, 0, -2.45)
	luz(Vector3(-0.1, 1.5, -1.6), 0.7, 4.5, Color(1.0, 0.62, 0.34))


func _escada_alta() -> void:
	lance(Vector2(X_DA_ESCADA, 0), Vector2(X_DA_ESCADA + 5.2, Y_DO_ALTO), PEDRA.lightened(0.12), FUNDO)
	chao(X_DA_ESCADA + 5.2, X_DA_ESCADA + 9.0, Y_DO_ALTO, PEDRA.lightened(0.05), FUNDO)
	bloco(Rect2(X_DA_ESCADA, FUNDO - 0.3, 9.0, 0.3), TETO, 7.5, REBOCO, false)


## O que se vê pela janela e pela porta.
func _rua() -> void:
	bloco(Rect2(-22, -16, 46, 13.0), -0.6, -0.02, PEDRA.darkened(0.1), false)
	for i in 5:
		predio([5, 2, 4, 7, 3][i], -13.0 + 9.6 * i, 0, -10.8)
	# A rua da carroça, à esquerda.
	bloco(Rect2(-22, -3.0, 22.0 + X_DA_PORTA - 0.3, 6.4), -0.6, 0, PEDRA.darkened(0.1))
	coisa("cenario/mercado/carroca", Vector3(-11.6, 0, 0.75))
	for i in 5:
		anfora(-12.1 + 0.5 * i, 0.72, -1.2)


## O mesmo campo da cena S6, com a estaca no lugar que esta cena usa.
func _campo() -> void:
	var campo := CampoDasFlechas.new()
	campo.aparece = aparece
	campo.esquerda = -34.0
	campo.tufos = 4200
	campo.position = Vector3(X_DO_CAMPO, 0, -0.27)
	add_child(campo)
