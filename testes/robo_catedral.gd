extends Node
## Robô que passeia pela catedral com os botões do jogador e confere se todas as obras são alcançáveis.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_catedral.tscn

const LIMITE_POR_TRECHO := 25.0

## Cada passeio começa em um ponto e segue os outros a pé. Só x, altura e z.
const PASSEIOS: Dictionary[String, Array] = {
	"Do ônibus às asas": [
		Vector3(-66, -0.8, 0), Vector3(-8, -0.9, 0), Vector3(4, 0, 0), Vector3(11.5, 0, 0), Vector3(12, 0, -9.5), Vector3(23, 0, -9),
		Vector3(47, 0, -9.2), Vector3(59, 0, -9.2), Vector3(75, 0, -10), Vector3(75, 0, -26), Vector3(75, 0, 26), Vector3(75, 0, 10),
		Vector3(54, 0, 9.2)],
	"Claustro, poço, túnel e cripta": [
		Vector3(54, 0.1, 9.2), Vector3(65.2, 0, 10), Vector3(65.2, 0, 15.5), Vector3(65.2, 0, 41), Vector3(65.2, 0, 20.4), Vector3(60, 0, 20.4),
		Vector3(49.5, 0, 24), Vector3(53, 0, 39), Vector3(50.2, 0, 38.2), Vector3(49.75, 0, 37.75), Vector3(49.75, -1.6, 34.25),
		Vector3(46.25, -3.3, 34.25), Vector3(46.25, -5, 37.6), Vector3(48, -5, 36), Vector3(52, -5, 36), Vector3(75, -5, 36), Vector3(75, -5, 0),
		Vector3(75, -5, -6), Vector3(75, -5, 0), Vector3(103.2, -5, 0), Vector3(91.5, -5, 0), Vector3(91.5, -5, -11.2), Vector3(81.8, 0, -11.2)],
	"Sacristia, capelas e administração": [
		Vector3(81.8, 0.1, -9), Vector3(91.5, 0, -9), Vector3(91.5, 0, -17), Vector3(91.5, 0, -10), Vector3(104, 0, -10), Vector3(111.7, 0, -6.4),
		Vector3(115, 0, -9.2), Vector3(111.7, 0, -6.4), Vector3(114, 0, 0), Vector3(119, 0, 0), Vector3(114, 0, 0), Vector3(111.7, 0, 6.4),
		Vector3(115, 0, 9.2), Vector3(111.7, 0, 6.4), Vector3(104, 0, 10), Vector3(91.5, 0, 10), Vector3(91.5, 0, 17), Vector3(94, 0, 19.4)],
	"Batistério, órgão e torre": [
		Vector3(12, 0.1, 0), Vector3(6, 0, 0), Vector3(6.8, 0, 10), Vector3(7, 0, 15.5), Vector3(9.8, 0, 19.5), Vector3(8.4, 0, 23),
		Vector3(9.8, 0, 19.5), Vector3(7, 0, 15.5), Vector3(6, 0, 9), Vector3(5.75, 0, -10), Vector3(5.75, 0, -14.5), Vector3(1.3, 0, -14.3),
		Vector3(1.3, 3.8, -22.7), Vector3(9.7, 7.6, -22.7), Vector3(9.7, 11.4, -14.3), Vector3(9.6, 11.4, -11), Vector3(5, 11.4, -8),
		Vector3(4.6, 11.4, 0), Vector3(5, 11.4, -8), Vector3(9.6, 11.4, -11), Vector3(9.8, 11.4, -14.0), Vector3(1.3, 15.2, -14.3),
		Vector3(1.3, 19, -22.7), Vector3(9.7, 22.8, -22.7), Vector3(9.7, 26.6, -14.3), Vector3(1.3, 30.4, -14.3), Vector3(1.3, 34.2, -22.7),
		Vector3(9.7, 38, -22.7), Vector3(9.6, 38, -19), Vector3(4.6, 38, -16)],
	"Horta e cemitério": [
		Vector3(-20, -0.8, 0), Vector3(-20, -0.9, 33.5), Vector3(-1.5, -0.9, 33.5), Vector3(17, -0.9, 37), Vector3(-1.5, -0.9, 33.5),
		Vector3(-9, -0.9, 33.5), Vector3(-9, -0.9, -32), Vector3(39.5, -0.9, -32)],
}

var _falhas := 0
var _visita: VisitaCatedral


func _ready() -> void:
	_visita = (load("res://cenas/catedral.tscn") as PackedScene).instantiate()
	add_child(_visita)
	await _esperar(0.3)
	for nome in PASSEIOS:
		await _passear(nome, PASSEIOS[nome])
	await _conferir_nave()
	_conferir_luz()
	var esperadas := ObrasCatedral.PRINCIPAIS.size() + ObrasCatedral.SECRETAS.size()
	var faltam: Array[String] = []
	for obra: Dictionary in ObrasCatedral.PRINCIPAIS + ObrasCatedral.SECRETAS:
		if not _visita.achadas.has(obra["id"]):
			faltam.append(obra["nome"])
	_conferir("Obras alcançadas a pé", faltam.is_empty(), "%d de %d %s" % [_visita.achadas.size(), esperadas, faltam])
	for i in VisitaCatedral.ATALHOS.size():
		_visita.ir_para(i)
		await _esperar(1.0)
		var queda: float = absf(_visita.raphael.global_position.y - VisitaCatedral.ATALHOS[i][1].y)
		_conferir("Atalho %d (%s)" % [i + 1, VisitaCatedral.ATALHOS[i][0]], queda < 0.3 and _visita.raphael.is_on_floor(),
			"em pé, área \"%s\"" % _visita.nome_da_area(_visita.raphael.global_position))
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _passear(nome: String, pontos: Array) -> void:
	var raphael := _visita.raphael
	raphael.levar_para(pontos[0], 0)
	await _esperar(0.3)
	var total := 0.0
	for i in range(1, pontos.size()):
		var alvo: Vector3 = pontos[i]
		var tempo := 0.0
		Input.action_press("cima")
		while Vector2(raphael.global_position.x - alvo.x, raphael.global_position.z - alvo.z).length() > 0.3 and tempo < LIMITE_POR_TRECHO:
			raphael.olhar_para(alvo)
			# Chega andando, como uma pessoa faria, para não passar direto nas curvas das escadas.
			var perto := Vector2(raphael.global_position.x - alvo.x, raphael.global_position.z - alvo.z).length() < 1.3
			if perto:
				Input.action_release("esquivar")
			else:
				Input.action_press("esquivar")
			await get_tree().physics_frame
			tempo += get_physics_process_delta_time()
		total += tempo
		var desnivel := absf(raphael.global_position.y - alvo.y)
		if tempo >= LIMITE_POR_TRECHO or desnivel > 0.7:
			_conferir(nome, false, "parou em %s a caminho de %s" % [raphael.global_position, alvo])
			break
		if i == pontos.size() - 1:
			_conferir(nome, true, "%d trechos em %.0f s correndo" % [i, total])
	Input.action_release("cima")
	Input.action_release("esquivar")
	await _esperar(0.3)


## Da porta até o banco de Raphael, andando sem correr: é o tempo disponível para a conversa com o padre.
func _conferir_nave() -> void:
	var raphael := _visita.raphael
	raphael.levar_para(Vector3(0, 0.1, 0), -90)
	await _esperar(0.3)
	var tempo := 0.0
	Input.action_press("cima")
	while raphael.global_position.x < Catedral.BANCO.x and tempo < 90.0:
		await get_tree().physics_frame
		tempo += get_physics_process_delta_time()
	Input.action_release("cima")
	_conferir("Porta até o banco", tempo < 90.0, "%.0f s andando a %.1f m/s" % [tempo, raphael.passo])


## O sol precisa chegar ao rosto de Raphael, sentado no banco, sem nada opaco no caminho.
func _conferir_luz() -> void:
	var sol: DirectionalLight3D = _visita.get_node("Sol")
	var rosto := Catedral.BANCO + Vector3.UP * 1.25
	var ate_o_sol := sol.global_basis.z
	var na_parede := rosto + ate_o_sol * ((13.0 - rosto.z) / ate_o_sol.z)
	# Para antes do vidro: ele tem colisão, mas não faz sombra. Depois recomeça do lado de fora.
	var espaco := _visita.get_world_3d().direct_space_state
	var dentro := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(rosto, na_parede - ate_o_sol * 0.7, 1))
	var fora := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(na_parede + ate_o_sol * 0.7, na_parede + ate_o_sol * 200.0, 1))
	var no_vidro := absf(na_parede.x - Catedral.BANCO.x) < 1.9 and na_parede.y > 5.7 and na_parede.y < 9.7
	_conferir("Luz da bênção no rosto", dentro.is_empty() and fora.is_empty() and no_vidro, "entra a %.1f m de altura" % na_parede.y)


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, true).timeout
