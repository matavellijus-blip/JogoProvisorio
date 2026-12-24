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

var lampadas: Dictionary[String, Lampada] = {}
## As janelas do palácio, do outro lado do pátio, que se acendem uma a uma.
var janelas: Array[StandardMaterial3D] = []


func _ready() -> void:
	comecar()
	janelas.clear()
	chao(-2, FIM, 0, MADEIRA.lightened(0.12), -2.3)
	for i in 22:
		bloco(Rect2(-2 + 1.5 * i, -2.3, 0.03, 2.3 + FRENTE), 0.0, 0.006, MADEIRA.darkened(0.4), false)
	bloco(Rect2(-2, -2.6, X_DA_JANELA - 1.3 + 2, 0.5), 0, 2.9, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA + 1.3, -2.6, FIM - X_DA_JANELA - 1.3, 0.5), 0, 2.9, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA - 1.3, -2.6, 2.6, 0.5), 0, 0.85, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA - 1.3, -2.6, 2.6, 0.5), 2.35, 2.9, REBOCO_ESCURO, false)
	bloco(Rect2(X_DA_JANELA - 1.4, -2.7, 2.8, 0.7), 0.85, 0.93, MADEIRA, false)
	# O telhado cai para a câmera; as vigas mostram a inclinação.
	bloco(Rect2(-2, -2.6, FIM + 2, 1.6), 2.9, 3.1, MADEIRA.darkened(0.35), false)
	for i in 12:
		var x := -0.6 + 2.85 * i
		caixa(Vector3(x, 2.72, -0.6), Vector3(0.16, 0.2, 3.4), MADEIRA, false, CAMADA_GERAL, Basis(Vector3.RIGHT, 0.12))
		bloco(Rect2(x - 0.08, -2.12, 0.16, 0.14), 0, 2.8, MADEIRA, false)
	for lado: float in [-2.4, FIM]:
		bloco(Rect2(lado, -2.6, 0.4, 4.3), 0, 3.1, CORTE)
	# Palha, cestos e o que cada um trouxe.
	for i in 6:
		bloco(Rect2(1.4 + 4.3 * i, -1.95, 1.7, 0.75), 0, 0.14, Color(0.6, 0.52, 0.32), false)
	for x: float in [0.4, 12.6, 22.4]:
		anfora(x, 0, -1.6)
	terminar()
	for i in DE_QUEM.size():
		var x := x_da_lampada(DE_QUEM[i])
		var tabua := MeshInstance3D.new()
		var malha_da_tabua := BoxMesh.new()
		malha_da_tabua.size = Vector3(0.5, 0.05, 0.3)
		var material := StandardMaterial3D.new()
		material.albedo_color = MADEIRA.lightened(0.1)
		malha_da_tabua.material = material
		tabua.mesh = malha_da_tabua
		tabua.position = Vector3(x, 1.12, Z_DOS_NICHOS - 0.2)
		add_child(tabua)
		var lampada := Lampada.new()
		lampada.position = Vector3(x, 1.15, Z_DOS_NICHOS - 0.12)
		lampada.forca = 1.7
		lampada.alcance = 4.6
		add_child(lampada)
		lampadas[DE_QUEM[i]] = lampada
	_palacio_do_outro_lado()


func x_da_lampada(de_quem: String) -> float:
	return X_DA_PRIMEIRA + PASSO * DE_QUEM.find(de_quem)


## A fachada vista pela janela. Apagada enquanto o dono da casa não chega.
func _palacio_do_outro_lado() -> void:
	var parede := MeshInstance3D.new()
	var malha_da_parede := BoxMesh.new()
	malha_da_parede.size = Vector3(60, 24, 0.5)
	parede.mesh = malha_da_parede
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.13, 0.14, 0.2)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha_da_parede.material = material
	parede.position = Vector3(X_DA_JANELA, -2, -26)
	add_child(parede)
	for linha in 5:
		for coluna_da_janela in 14:
			var vidro := StandardMaterial3D.new()
			vidro.albedo_color = Color(0.05, 0.05, 0.08)
			vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var caixilho := BoxMesh.new()
			caixilho.size = Vector3(1.0, 1.8, 0.1)
			caixilho.material = vidro
			var janela := MeshInstance3D.new()
			janela.mesh = caixilho
			janela.position = Vector3(X_DA_JANELA - 16.2 + 2.5 * coluna_da_janela, -7.0 + 3.4 * linha, -25.7)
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
