@tool
class_name Becos
extends RomaEmBlocos
## Os lugares de fora da cena S4: o beco e os dois pátios da armadilha, os telhados da volta, a escada de serviço do
## palácio e a rua embaixo dela. Tudo em uma linha, da esquerda para a direita. À noite.

const X_DO_BECO := 60.0
const X_DO_PATIO := 84.0
const X_DO_ULTIMO := 108.0
const X_DA_ESCADA_DE_MAO := 117.4
## O portão desce aqui, na boca do túnel por baixo do prédio.
const X_DO_PORTAO := 123.0
const X_DOS_TELHADOS := 120.0
const Y_DOS_TELHADOS := 5.0
## Começo, fim e altura de cada telhado, um mais alto que o outro.
const TELHADOS: Array[Vector3] = [Vector3(120, 139, 5), Vector3(143, 159, 7), Vector3(163, 180, 9)]
const ANTEPAROS: Array[float] = [128.5, 149.0, 169.5]
const X_DA_CLARABOIA := 177.5
## A escada de serviço desce para a direita: começo, fim e altura de cada patamar.
const X_DO_POCO := 200.0
const PATAMARES: Array[Vector3] = [Vector3(200, 209, 12), Vector3(214, 226, 8), Vector3(231, 243, 4)]
const X_DA_RUA := 248.0
const X_DO_FIM := 266.0
## A janela mais alta, vista da rua.
const JANELA := Vector3(256.0, 15.2, -9.7)

var luz_da_janela: OmniLight3D
var vidro_da_janela: StandardMaterial3D


func _ready() -> void:
	comecar()
	_beco()
	_patios()
	_tunel()
	_telhados()
	_escada_de_servico()
	_rua()
	terminar()
	_janela()


func _beco() -> void:
	chao(X_DO_BECO - 6, X_DO_ULTIMO + 9.5, 0, PEDRA.darkened(0.2))
	pedras(X_DO_BECO - 6, X_DO_ULTIMO + 15, 0, PEDRA.darkened(0.05), 12)
	bloco(Rect2(X_DO_BECO - 6.4, -3, 0.4, 4.7), 0, 13, TIJOLO.darkened(0.3))
	fachada(X_DO_BECO - 6, 72, 0, 15, TIJOLO.darkened(0.12), [63.0], 51, false)
	fachada(72, X_DO_PATIO, 0, 13.5, REBOCO_ESCURO, [80.0], 52, false)
	varal(63.5, 6.2, -0.75, 4.4, 31)
	varal(74.0, 6.4, -0.75, 3.8, 32)
	for x: float in [66.0, 75.5]:
		for i in 4:
			coisa("cenario/mercado/caixote", Vector3(x + 0.35, 0.175 * i, -0.85), 0.1 * (i % 3))
		anfora(x + 1.6, 0, -1.0)
	# Arcos de tijolo entre os prédios, por cima do beco.
	for x: float in [69.0, 78.0]:
		bloco(Rect2(x, -3, 0.7, 4.7), 4.6, 5.4, TIJOLO, false)
	tocha(Vector3(70.4, 2.4, PAREDE + 0.2), 1.3, 6.0)
	luz(Vector3(78, 4, 1), 0.6, 8.0, Color(0.62, 0.74, 1))


func _patios() -> void:
	for lugar: Array in [[X_DO_PATIO, X_DO_ULTIMO, REBOCO, 61], [X_DO_ULTIMO, X_DOS_TELHADOS, TIJOLO.darkened(0.2), 62]]:
		var de: float = lugar[0]
		var ate: float = lugar[1]
		bloco(Rect2(de, -5.4, ate - de, 0.6), 0, 11, lugar[2], false)
		for i in int((ate - de) / 3.0):
			janela(de + 1.3 + 3.0 * i, 5.4, -4.8, i, i == 2)
			janela(de + 1.3 + 3.0 * i, 8.2, -4.8, i + 2)
			peca("porta_de_predio", Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(de + 1.65 + 3.0 * i, 0, -4.6)))
		bloco(Rect2(de - 0.25, -5.4, 0.5, 4.2), 0, 6.0, TIJOLO, false)
		bloco(Rect2(de - 0.25, -1.2, 0.5, 2.9), 3.2, 6.0, TIJOLO, false)
	for x: float in [89.5, 96.0, 102.5]:
		pilar(x, 0, 3.6, TIJOLO.darkened(0.1), -1.6)
	bloco(Rect2(X_DO_PATIO, -2.0, X_DO_ULTIMO - X_DO_PATIO, 0.6), 3.6, 4.1, TIJOLO.darkened(0.25), false)
	bloco(Rect2(91.5, -4.0, 1.8, 1.4), 0, 0.8, MARMORE.darkened(0.35), false)
	for x: float in [87.0, 105.6]:
		anfora(x, 0, -2.3)
	tocha(Vector3(93.0, 2.6, -4.6), 1.5, 8.0)
	tocha(Vector3(104.0, 2.6, -4.6), 1.5, 8.0)
	tocha(Vector3(112.0, 2.6, -4.6), 1.5, 8.0)
	luz(Vector3(115.0, 3.4, 1.0), 0.7, 8.0, Color(0.62, 0.74, 1))


## O prédio do último pátio: por baixo passa o túnel do portão, por cima ficam os telhados.
func _tunel() -> void:
	chao(X_DO_ULTIMO + 9.5, 141, 0, PEDRA.darkened(0.3), -3.0)
	bloco(Rect2(X_DOS_TELHADOS, -3.4, 21, 0.5), 0, 4, TIJOLO.darkened(0.35), false)
	bloco(Rect2(140, -3.4, 1, 5.1), 0, 4, CORTE)
	parede_da_frente(X_DO_ULTIMO, X_DOS_TELHADOS, 0, 5.0, FRENTE + 0.05, TIJOLO.darkened(0.1))
	parede_da_frente(X_DOS_TELHADOS, 140, 0, 3.4, FRENTE + 0.05, TIJOLO.darkened(0.2))
	for x: float in [X_DOS_TELHADOS, 122.4]:
		bloco(Rect2(x, -3.0, 0.4, 1.45), 0, 3.2, TIJOLO, false)
	bloco(Rect2(X_DOS_TELHADOS, -3.0, 21, 4.68), 3.2, Y_DOS_TELHADOS - 0.6, TIJOLO.darkened(0.2), false)
	tocha(Vector3(127.0, 2.3, -2.7), 1.8, 7.0)
	tocha(Vector3(133.0, 2.3, -2.7), 1.6, 7.0)


func _telhados() -> void:
	escada_de_mao(X_DA_ESCADA_DE_MAO, 0, Y_DOS_TELHADOS)
	tablado(X_DA_ESCADA_DE_MAO - 0.8, X_DOS_TELHADOS + 0.02, Y_DOS_TELHADOS)
	for i in TELHADOS.size():
		var trecho := TELHADOS[i]
		bloco(Rect2(trecho.x, -6, trecho.y - trecho.x, 6 + FRENTE), trecho.z - 0.6, trecho.z, REBOCO_ESCURO)
		bloco(Rect2(trecho.x, FRENTE, trecho.y - trecho.x, 0.04), trecho.z - 0.25, trecho.z, TELHA, false)
		if i > 0:
			bloco(Rect2(trecho.x, FRENTE - 1, trecho.y - trecho.x, 1.02), -6, trecho.z - 0.6, CORTE, false)
			var antes := TELHADOS[i - 1]
			lance(Vector2(antes.y, antes.z), Vector2(trecho.x, trecho.z), REBOCO, -1.6)
			bloco(Rect2(antes.y, -3.4, trecho.x - antes.y, 1.8), antes.z - 4, trecho.z + 0.6, TIJOLO.darkened(0.2), false)
		bloco(Rect2(trecho.x, -1.9, trecho.y - trecho.x, 0.2), trecho.z, trecho.z + 0.5, REBOCO, false)
		telhado(trecho.x + 1.5, trecho.y - 2.0, trecho.z + 0.3, -2.0)
		luz(Vector3((trecho.x + trecho.y) / 2.0, trecho.z + 3.6, 2.0), 0.9, 11.0, Color(0.62, 0.74, 1))
		anteparo(ANTEPAROS[i], trecho.z)
	for i in 7:
		predio([4, 2, 8, 5, 3, 7, 9][i], 111.0 + 10.6 * i, [-4.0, -2.6, -1.0, -3.4, 0.6, -0.8, 1.2][i], -11.0 - 2.5 * (i % 2))
	# A claraboia por onde as famílias descem para o esconderijo.
	bloco(Rect2(X_DA_CLARABOIA - 0.9, -1.7, 1.8, 1.0), 9, 11.3, MADEIRA, false)
	bloco(Rect2(X_DA_CLARABOIA - 0.65, -0.72, 1.3, 0.05), 9, 11.0, VAO, false)
	bloco(Rect2(180, -6, 0.5, 6 + FRENTE), 9, 14, CORTE)


func _escada_de_servico() -> void:
	bloco(Rect2(X_DO_POCO - 1, -2.6, X_DA_RUA - X_DO_POCO + 1, 0.5), -1, 17, REBOCO_ESCURO.darkened(0.1), false)
	bloco(Rect2(X_DO_POCO - 1, -2.6, 1, 4.3), 8, 17, CORTE)
	for i in PATAMARES.size():
		var patamar := PATAMARES[i]
		chao(patamar.x, patamar.y, patamar.z, PEDRA.darkened(0.1), -2.2)
		var depois := Vector2(PATAMARES[i + 1].x, PATAMARES[i + 1].z) if i < 2 else Vector2(X_DA_RUA, 0)
		lance(Vector2(patamar.y, patamar.z), depois, PEDRA, -2.1)
		for x: float in [patamar.x + 1.0, patamar.y - 1.0]:
			bloco(Rect2(x - 0.12, -2.12, 0.24, 0.2), patamar.z, patamar.z + 3.4, MADEIRA, false)
		tocha(Vector3((patamar.x + patamar.y) / 2.0, patamar.z + 2.3, -1.9), 1.9, 8.0)
		peca("porta_de_predio", Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3((patamar.x + patamar.y) / 2.0 + 2.8, patamar.z, -1.95)))
	# A porta de cima, por onde o grupo sai do sótão.
	peca("porta_de_predio", Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(X_DO_POCO + 1.25, 12, -1.95)))


func _rua() -> void:
	chao(X_DA_RUA, X_DO_FIM, 0, PEDRA.darkened(0.15), -12)
	pedras(X_DA_RUA, X_DO_FIM, 0, PEDRA, 88)
	bloco(Rect2(X_DA_RUA - 0.3, -2.6, 0.6, 1.4), 0, 17, MARMORE.darkened(0.35), false)
	bloco(Rect2(X_DA_RUA - 0.3, -2.6, 0.6, 4.3), 3.2, 17, MARMORE.darkened(0.35), false)
	bloco(Rect2(X_DA_RUA, -10.4, X_DO_FIM - X_DA_RUA, 0.6), 0, 18, MARMORE.darkened(0.5), false)
	for linha in 4:
		for i in 6:
			janela(X_DA_RUA + 1.6 + 2.9 * i, 3.0 + 3.2 * linha, -9.8, i + linha, false, 1.4)
	bloco(Rect2(X_DO_FIM, -10.4, 0.4, 12.1), 0, 12, CORTE)
	anfora(251.0, 0, -1.6)
	tocha(Vector3(252.6, 2.6, -9.6), 1.4, 9.0)
	luz(Vector3(256.0, 3.6, 2.5), 0.9, 10.0, Color(0.62, 0.74, 1))


func _janela() -> void:
	var caixilho := BoxMesh.new()
	caixilho.size = Vector3(1.3, 1.7, 0.08)
	vidro_da_janela = StandardMaterial3D.new()
	vidro_da_janela.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vidro_da_janela.albedo_color = JANELA_ACESA
	caixilho.material = vidro_da_janela
	var janela := MeshInstance3D.new()
	janela.mesh = caixilho
	janela.position = JANELA
	add_child(janela)
	luz_da_janela = luz(JANELA + Vector3(0, 0, 0.7), 1.6, 5.0)


func apagar_a_janela(duracao := 0.5) -> void:
	var apagar := create_tween().set_parallel()
	apagar.tween_property(vidro_da_janela, "albedo_color", VAO, duracao)
	apagar.tween_property(luz_da_janela, "light_energy", 0.0, duracao)
	await apagar.finished
