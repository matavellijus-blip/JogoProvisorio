extends Node
## Robô da fase inteira de São Sebastião: abre o treino como o jogo abre, pula parte por parte e confere que uma cena
## puxa a outra, na ordem do roteiro, até o resgate do corpo.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_da_fase.tscn

const CENAS: Array[String] = [
	"treino", "mercado", "sob_o_manto", "casa_do_prefeito", "esconderijo", "lampadas", "denuncia", "flechas",
	"casa_de_irene", "degraus", "o_fim", "lucina",
]
## Mais do que qualquer cena tem de partes.
const PULOS := 20

var _falhas := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Sai de dentro da cena principal, para não ir embora com ela na primeira troca.
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://cenas/%s.tscn" % CENAS[0])
	for i in CENAS.size():
		if not await _chegar_em(CENAS[i]):
			break
		await _pular_tudo(CENAS[i], i == CENAS.size() - 1)
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().paused = false
	get_tree().quit(_falhas)


func _esta_em(nome: String) -> bool:
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path == "res://cenas/%s.tscn" % nome


func _chegar_em(nome: String) -> bool:
	for i in 600:
		if _esta_em(nome):
			print("[ok] entra ", nome)
			return true
		await get_tree().process_frame
	_falhas += 1
	print("[FALHA] não entra ", nome)
	return false


## Um segundo e meio em cada parte: dá tempo de a parte começar de verdade. Cada pulo abre a cena de novo na parte
## seguinte, e o último passa para a próxima cena.
func _pular_tudo(nome: String, ultima: bool) -> void:
	for i in PULOS:
		for j in 90:
			await get_tree().process_frame
		if not _esta_em(nome):
			return
		var cena := get_tree().current_scene as Cinematica
		if cena.acabou:
			_conferir_fim(nome, ultima)
			return
		cena.pular.call_deferred()
	_conferir_fim(nome, false)


func _conferir_fim(nome: String, certo: bool) -> void:
	if not certo:
		_falhas += 1
	print("[%s] a fase termina em %s" % ["ok" if certo else "FALHA", nome])
