extends Node
## As vozes do jogo. Cada fala procura sozinha o seu áudio em audio/vozes/<cena>/<fala>.ogg (ou .mp3, ou .wav).
## Sem áudio, tudo segue como antes, no tempo de leitura; com áudio, a legenda, a boca e a cena seguem a voz.
## As chaves de todas as falas estão em scripts/roteiro_de_vozes.gd, e o que gravar, em audio/vozes/lista.json.

const PASTA := "res://audio/vozes/"
const TIPOS: Array[String] = ["ogg", "mp3", "wav"]
const CANAL := &"Vozes"
const CANAL_DO_JOGO := &"Jogo"
## Silêncio depois da voz, antes de a legenda sumir.
const RESPIRO := 0.35
## Enquanto alguém fala, os outros sons baixam até aqui.
const ABAIXAR := -7.0
## Do quase silêncio ao grito: o quanto a boca abre.
const BOCA_FECHADA := -38.0
const BOCA_ABERTA := -12.0

## Vozes criadas na hora, só para teste: chave -> som.
var de_teste: Dictionary[String, AudioStream] = {}

## Texto em inglês -> chaves. A mesma frase pode existir em duas cenas.
var _indice: Dictionary[String, Array] = {}
var _sons: Dictionary[String, AudioStream] = {}
var _tocador: AudioStreamPlayer
var _fim := INF
var _boca := 0.0
var _abaixado := 0.0


func _enter_tree() -> void:
	# Tudo o que não é voz vai para o canal do jogo, que abaixa quando alguém fala.
	get_tree().node_added.connect(_por_no_canal)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tocador = novo_tocador()
	add_child(_tocador)
	var falas := RoteiroDeVozes.todas()
	for chave in falas:
		var chaves: Array = _indice.get_or_add(falas[chave]["en"], [])
		chaves.append(chave)


func novo_tocador() -> AudioStreamPlayer:
	var tocador := AudioStreamPlayer.new()
	tocador.bus = CANAL
	return tocador


## A chave de uma fala. Com a mesma frase em duas cenas, vale a da cena de agora. Vazio se ela não tem voz.
func chave(fala: Dictionary, cena := "") -> String:
	var chaves: Array = _indice.get(fala.get("en", ""), [])
	for qual: String in chaves:
		if qual.get_slice("/", 0) == cena:
			return qual
	return "" if chaves.is_empty() else chaves[0]


func som(qual: String) -> AudioStream:
	if de_teste.has(qual):
		return de_teste[qual]
	if qual == "":
		return null
	if not _sons.has(qual):
		_sons[qual] = null
		for tipo in TIPOS:
			var caminho := "%s%s.%s" % [PASTA, qual, tipo]
			if ResourceLoader.exists(caminho):
				_sons[qual] = load(caminho)
				break
	return _sons[qual]


## Quantos segundos dura a voz desta fala. Zero se ainda não foi gravada.
## Uma frase cortada no meio ("I told them...") usa a voz da frase inteira, só até ali.
func duracao(fala: Dictionary, cena := "") -> float:
	var inteira := _inteira(fala, cena)
	var voz := som(chave(inteira, cena))
	return 0.0 if voz == null else voz.get_length() * _parte(fala, inteira)


## Diz uma fala, no lugar da que estiver sendo dita. Falso se ela ainda não tem voz.
func dizer(fala: Dictionary, cena := "") -> bool:
	calar()
	var inteira := _inteira(fala, cena)
	var voz := som(chave(inteira, cena))
	if voz == null:
		return false
	var parte := _parte(fala, inteira)
	_fim = voz.get_length() * parte if parte < 1.0 else INF
	_tocador.stream = voz
	_tocador.play()
	return true


func calar() -> void:
	_tocador.stop()
	_fim = INF


## Uma fala solta, que vem de onde a pessoa está. Não abaixa a fala principal nem espera por ela.
func dizer_de(dono: Node3D, onde: Vector3, fala: Dictionary, cena := "") -> void:
	var voz := som(chave(fala, cena))
	if voz == null:
		return
	var tocador := AudioStreamPlayer3D.new()
	tocador.bus = CANAL
	tocador.stream = voz
	tocador.position = onde
	tocador.unit_size = 14.0
	dono.add_child(tocador)
	tocador.finished.connect(tocador.queue_free)
	tocador.play()


## Verdadeiro enquanto a fala principal soa: a boca segue o volume dela, em vez de abrir e fechar sozinha.
func soando() -> bool:
	return _tocador.playing


## De 0 (fechada) a 1 (aberta).
func boca() -> float:
	return _boca


## Na derrota, só o anjo é ouvido.
func silenciar_o_jogo(sim: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(CANAL_DO_JOGO), sim)


func _process(delta: float) -> void:
	var canal := AudioServer.get_bus_index(CANAL)
	var volume := AudioServer.get_bus_peak_volume_left_db(canal, 0)
	var abrir := clampf(inverse_lerp(BOCA_FECHADA, BOCA_ABERTA, volume), 0.0, 1.0) if soando() else 0.0
	_boca = lerpf(_boca, abrir, minf(26.0 * delta, 1.0))
	if _tocador.playing and _tocador.get_playback_position() >= _fim:
		calar()
	# Desce depressa e volta devagar, sem dar tranco.
	var alvo := ABAIXAR if volume > BOCA_FECHADA else 0.0
	_abaixado = move_toward(_abaixado, alvo, delta * (30.0 if alvo < _abaixado else 7.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(CANAL_DO_JOGO), _abaixado)


func _por_no_canal(no: Node) -> void:
	if (no is AudioStreamPlayer or no is AudioStreamPlayer3D) and no.get("bus") == &"Master":
		no.set("bus", CANAL_DO_JOGO)


## A fala completa de que esta é o começo, ou ela mesma.
func _inteira(fala: Dictionary, cena: String) -> Dictionary:
	var texto := String(fala.get("en", ""))
	if cena == "" or _indice.has(texto) or not texto.ends_with("..."):
		return fala
	var comeco := texto.trim_suffix("...")
	for completo in _indice:
		if completo.begins_with(comeco) and chave({"en": completo}, cena).begins_with(cena + "/"):
			return {"en": completo}
	return fala


func _parte(fala: Dictionary, inteira: Dictionary) -> float:
	return minf(float(String(fala.get("en", "")).length()) / maxf(String(inteira.get("en", "")).length(), 1.0), 1.0)
