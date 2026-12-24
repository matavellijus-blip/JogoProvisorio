@tool
class_name Sotao
extends RomaEmBlocos
## O esconderijo de Cástulo: um corredor baixo sob o telhado do palácio, com as oito lâmpadas nos nichos e, no fim,
## a janela que dá para o pátio. É o mesmo lugar no fim de S3 e em toda a S4.

const FIM := 31.0
const Z_DOS_NICHOS := -1.72
const X_DA_JANELA := 27.4
## De quem é cada lâmpada, na ordem do corredor. A última é a de Sebastião.
const DE_QUEM: Array[String] = ["Zoe", "Tranquilino", "Nicostrato", "Tiburcio", "Castulo", "Marcos", "Marceliano", "Sebastiao"]
const X_DA_PRIMEIRA := 4.0
const PASSO := 2.85
const PANO := Color(0.62, 0.55, 0.4)

var lampadas: Dictionary[String, Lampada] = {}
## As janelas do palácio, do outro lado do pátio, que se acendem uma a uma.
var janelas: Array[StandardMaterial3D] = []


func _ready() -> void:
	_da_casa = {PANO: "pano", Color(0.36, 0.3, 0.34): "pano", Color(0.44, 0.33, 0.22): "pano", Color(0.3, 0.36, 0.36): "pano"}
	comecar()
	janelas.clear()
	_piso()
	_paredes()
	_telhado()
	# Palha para dormir, e o que cada um trouxe.
	for i in 6:
		var x := 2.25 + 4.3 * i
		bloco(Rect2(x - 0.85, -1.95, 1.7, 0.75), 0, 0.09, PANO.darkened(0.1 * (i % 3)), false)
		bloco(Rect2(x - 0.8, -1.9, 0.36, 0.62), 0.09, 0.17, PANO.lightened(0.15), false)
		bloco(Rect2(x - 0.2, -1.97, 1.02, 0.79), 0.085, 0.115, [Color(0.36, 0.3, 0.34), Color(0.44, 0.33, 0.22), Color(0.3, 0.36, 0.36)][i % 3], false)
	for i in 4:
		peca("res://arte/modelos/cenario/casa_romana/palha_do_chao.gltf", Transform3D(Basis.IDENTITY, Vector3(-23.0 + 7.6 * i, 0.012, 0.0)), {}, false)
	for x: float in [0.4, 12.6, 22.4]:
		anfora(x, 0, -1.6)
	for i in 3:
		coisa("props/wicker_basket_01/wicker_basket_01", Vector3([1.05, 10.1, 20.6][i], 0.01, -1.5), 0.6 * i, 1.35)
	coisa("cenario/casa_romana/banqueta", Vector3(15.9, 0, -1.55), 0.3)
	coisa("cenario/casa_romana/bau", Vector3(29.7, 0, -2.1))
	_palacio_do_outro_lado()
	for nome in DE_QUEM:
		var x := x_da_lampada(nome)
		bloco(Rect2(x - 0.27, -2.12, 0.54, 0.34), 1.095, 1.145, MADEIRA.lightened(0.15), false)
		for lado: float in [-0.19, 0.19]:
			caixa(Vector3(x + lado, 1.0, -2.0), Vector3(0.045, 0.2, 0.14), MADEIRA, false)
	terminar()
	for i in DE_QUEM.size():
		var x := x_da_lampada(DE_QUEM[i])
		var lampada := Lampada.new()
		lampada.position = Vector3(x, 1.15, Z_DOS_NICHOS - 0.12)
		lampada.forca = 1.7
		lampada.alcance = 4.6
		add_child(lampada)
		lampadas[DE_QUEM[i]] = lampada
	_acender_janelas_apagadas()


func x_da_lampada(de_quem: String) -> float:
	return X_DA_PRIMEIRA + PASSO * DE_QUEM.find(de_quem)


func _piso() -> void:
	chao(-2, FIM, -0.04, MADEIRA.darkened(0.3), -2.3)
	var x := -2.0
	var i := 0
	while x < FIM:
		bloco(Rect2(x + 0.004, -2.12, 0.292, 2.12 + FRENTE + 0.01 * (i % 3)), -0.045, 0.0 - 0.002 * (i % 2), MADEIRA.lightened(0.05 + 0.05 * ((i * 7) % 4)), false)
		x += 0.3
		i += 1


func _paredes() -> void:
	pano(Rect2(-2, 0, FIM + 2, 3.0), -2.1, REBOCO_ESCURO.lightened(0.1), [Rect2(X_DA_JANELA - 1.3, 0.85, 2.6, 1.5)] as Array[Rect2])
	bloco(Rect2(-2, -2.7, X_DA_JANELA - 1.3 + 2, 0.5), 0, 3.0, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA + 1.3, -2.7, FIM - X_DA_JANELA - 1.3, 0.5), 0, 3.0, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA - 1.3, -2.6, 2.6, 0.48), 0, 0.85, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA - 1.3, -2.6, 2.6, 0.48), 2.35, 3.0, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA - 1.4, -2.7, 2.8, 0.7), 0.85, 0.93, MADEIRA, false)
	bloco(Rect2(X_DA_JANELA - 1.4, -2.2, 2.8, 0.16), 2.35, 2.47, MADEIRA, false)
	for lado: float in [-1.4, 1.28]:
		bloco(Rect2(X_DA_JANELA + lado, -2.2, 0.12, 0.16), 0.93, 2.35, MADEIRA, false)
	for lado: float in [-2.4, FIM]:
		bloco(Rect2(lado, -2.6, 0.4, 4.3), 0, 3.1, CORTE)
	for lado: float in [-9.4, FIM + 0.4]:
		bloco(Rect2(lado, FRENTE - 1.0, 7.0, 1.0), -6, 9.0, CORTE, false)
	parede_da_frente(-2, FIM, 0, 3.1, FRENTE + 0.05, REBOCO_ESCURO)


## O telhado cai para a câmera; as vigas mostram a inclinação. Em cima, as telhas vistas de fora.
func _telhado() -> void:
	bloco(Rect2(-2, -2.6, FIM + 2, 1.6), 2.96, 3.1, MADEIRA.darkened(0.35), false)
	var forro := int((FRENTE + 2.6) / 0.34)
	for i in forro:
		bloco(Rect2(-2, -2.6 + 0.34 * i, FIM + 2, 0.33), 2.98 + 0.01 * (i % 2), 3.03 + 0.01 * (i % 2), MADEIRA.darkened(0.2 + 0.08 * (i % 3)), false)
	for i in 12:
		peca("viga_do_telhado", Transform3D(Basis.IDENTITY, Vector3(-0.6 + 2.85 * i, 0, 0)))
	bloco(Rect2(-2.4, FRENTE - 0.05, FIM + 2.8, 0.1), 2.95, 3.14, MADEIRA, false)
	telhado(-2.4, FIM + 0.4, 3.35, FRENTE + 0.35, 5.2)


## A fachada vista pela janela, com cinco andares. Apagada enquanto o dono da casa não chega.
func _palacio_do_outro_lado() -> void:
	bloco(Rect2(X_DA_JANELA - 30, -26.3, 60, 0.6), -14, 10, REBOCO_ESCURO.darkened(0.2), false)
	for linha in 6:
		bloco(Rect2(X_DA_JANELA - 30, -25.75, 60, 0.35), -8.75 + 3.4 * linha, -8.45 + 3.4 * linha, MARMORE.darkened(0.3), false)
	for linha in 5:
		for coluna_da_janela in 14:
			var x := X_DA_JANELA - 16.2 + 2.5 * coluna_da_janela
			var y := -7.0 + 3.4 * linha
			for lado: float in [-0.68, 0.5]:
				bloco(Rect2(x + lado, -25.72, 0.18, 0.2), y - 0.9, y + 1.0, MARMORE.darkened(0.25), false)
			bloco(Rect2(x - 0.76, -25.72, 1.52, 0.3), y + 0.98, y + 1.16, MARMORE.darkened(0.2), false)
			bloco(Rect2(x - 0.76, -25.72, 1.52, 0.3), y - 1.05, y - 0.9, MARMORE.darkened(0.2), false)
			if coluna_da_janela < 13:
				bloco(Rect2(x + 1.05, -25.72, 0.4, 0.14), y - 1.4, y + 1.65, MARMORE.darkened(0.35), false)


func _acender_janelas_apagadas() -> void:
	for linha in 5:
		for coluna_da_janela in 14:
			var vidro := StandardMaterial3D.new()
			vidro.albedo_color = Color(0.03, 0.03, 0.05)
			vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var caixilho := BoxMesh.new()
			caixilho.size = Vector3(1.0, 1.9, 0.1)
			caixilho.material = vidro
			var janela := MeshInstance3D.new()
			janela.mesh = caixilho
			janela.position = Vector3(X_DA_JANELA - 16.2 + 2.5 * coluna_da_janela, -7.0 + 3.4 * linha, -25.7)
			janela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(janela)
			janelas.append(vidro)


## Uma janela de cada vez, em ordem embaralhada mas sempre a mesma.
func acender_o_palacio(duracao: float) -> void:
	var ordem := range(janelas.size())
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 3
	for i in range(ordem.size() - 1, 0, -1):
		var j := sorte.randi_range(0, i)
		var troca: int = ordem[i]
		ordem[i] = ordem[j]
		ordem[j] = troca
	var acender := create_tween().set_parallel()
	for i in ordem.size():
		acender.tween_property(janelas[ordem[i]], "albedo_color", JANELA_ACESA, 0.3).set_delay(duracao * i / ordem.size())
	await acender.finished
