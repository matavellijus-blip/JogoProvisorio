extends Node
## Robô das vozes: confere se a lista do que gravar (audio/vozes/lista.json) está em dia com as falas do jogo, diz o que
## ainda falta gravar e toca uma voz de teste na legenda, na faixa e no narrador, para ver se tudo segue a duração dela.
## Rodar (sem --fixed-fps, porque o som corre no tempo real): godot --headless res://testes/robo_vozes.tscn
## Com "-- despejar", só escreve todas as falas do jogo em user://falas.json, para refazer a lista.

const LISTA := "res://audio/vozes/lista.json"

var _falhas := 0


func _ready() -> void:
	var falas := RoteiroDeVozes.todas()
	if "despejar" in OS.get_cmdline_user_args():
		FileAccess.open("user://falas.json", FileAccess.WRITE).store_string(JSON.stringify(falas, " ", false))
		print(ProjectSettings.globalize_path("user://falas.json"))
		get_tree().quit()
		return
	_conferir_a_lista(falas)
	await _conferir_o_tempo()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe := "") -> void:
	print("[%s] %s%s" % ["ok" if certo else "FALHA", nome, "" if detalhe == "" else ": " + detalhe])
	if not certo:
		_falhas += 1


func _conferir_a_lista(falas: Dictionary[String, Dictionary]) -> void:
	var lista: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LISTA))
	var na_lista: Dictionary[String, Dictionary] = {}
	var codigos: Dictionary[String, bool] = {}
	for linha: Dictionary in lista["falas"]:
		na_lista[linha["chave"]] = linha
		codigos[linha["codigo"]] = true
	_conferir("nenhum código repetido", codigos.size() == lista["falas"].size())
	var faltam := falas.keys().filter(func(chave: String) -> bool: return not na_lista.has(chave))
	_conferir("toda fala do jogo está na lista", faltam.is_empty(), ", ".join(faltam))
	var sobram := na_lista.keys().filter(func(chave: String) -> bool: return not falas.has(chave))
	_conferir("a lista não tem fala que saiu do jogo", sobram.is_empty(), ", ".join(sobram))
	var mudaram := falas.keys().filter(func(chave: String) -> bool: return na_lista.has(chave) and na_lista[chave]["en"] != falas[chave]["en"])
	_conferir("nenhum texto mudou depois da lista", mudaram.is_empty(), ", ".join(mudaram))
	var sem_voz := falas.keys().filter(func(chave: String) -> bool: return Vozes.som(chave) == null)
	print("Gravadas: %d de %d" % [falas.size() - sem_voz.size(), falas.size()])


## Um som que dura o tempo pedido.
func _apito(segundos: float) -> AudioStreamWAV:
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_8_BITS
	som.mix_rate = 8000
	var dados := PackedByteArray()
	dados.resize(int(segundos * 8000))
	for i in dados.size():
		dados[i] = 90 if i % 40 < 20 else 166
	som.data = dados
	return som


func _conferir_o_tempo() -> void:
	var cena: CenaDeFase = (load("res://cenas/lucina.tscn") as PackedScene).instantiate()
	add_child(cena)
	await get_tree().process_frame
	cena.narrador.calar()
	var fala := FalasLucina.FALAS["no_esgoto"]
	var leitura := Legenda.tempo_de_leitura(fala)
	for chave: String in RoteiroDeVozes.todas():
		Vozes.de_teste[chave] = null
	_conferir("sem voz, vale o tempo de leitura", is_equal_approx(cena.legenda.duracao(fala), leitura))
	Vozes.de_teste["lucina/no_esgoto"] = _apito(7.0)
	_conferir("com voz, a legenda espera a voz", is_equal_approx(cena.legenda.duracao(fala), 7.0 + Vozes.RESPIRO))
	_conferir("o gesto do meio da frase acompanha", cena.legenda.momento(fala, 1.0) > 1.0)
	cena.legenda.mostrar(fala)
	await get_tree().create_timer(0.3).timeout
	_conferir("a voz toca com a legenda", Vozes.soando())
	_conferir("o resto do jogo abaixa", AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Jogo")) < -3.0)
	_conferir("a boca abre com a voz", Vozes.boca() > 0.3, "%.2f" % Vozes.boca())
	cena.legenda.esconder()
	_conferir("a voz cala com a legenda", not Vozes.soando())
	var metade := {"quem": "Sebastian", "en": "In the sewer, beside...", "pt": "No esgoto..."}
	_conferir("frase cortada usa só o começo da voz", is_equal_approx(Vozes.duracao(metade, "lucina"), 7.0 * metade["en"].length() / fala["en"].length()))
	_conferir("a mesma frase em duas cenas: vale a da cena", Vozes.chave({"en": "No."}, "o_fim") == "o_fim/nao" and Vozes.chave({"en": "No."}, "casa_de_irene") == "casa_de_irene/nao")
	var pagina := Narracoes.paginas("lucina", "busca")[0]
	Vozes.de_teste["lucina/narrador_busca_1"] = _apito(3.0)
	_conferir("o narrador segue a voz", is_equal_approx(Narrador.duracao(pagina), 3.0 + Narrador.FOLGA_COM_VOZ))
	cena.queue_free()
	Vozes.de_teste.clear()
