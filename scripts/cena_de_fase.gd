class_name CenaDeFase
extends Cinematica
## O que toda cena jogada de uma fase tem: o santo, a câmera de lado, as falas (na faixa com foto ou
## na legenda), os balões, o painel de botão e as cercas que seguram o jogador.

signal falou(id: String)
signal narrou(id: String)
## Avisa cada momento da cena, para o teste e para quem quiser continuar daqui.
signal marcou(momento: String)

## Camada das paredes invisíveis: só o santo bate nelas.
const CAMADA_DAS_CERCAS := 16

## Falas do anjo na derrota, iguais em toda a fase.
const DO_ANJO: Array[Dictionary] = [
	{"quem": "Angel", "quem_pt": "Anjo", "en": "Focus. You’re only here to learn the story.", "pt": "Concentre-se. Você está aqui só para aprender a história."},
	{"quem": "Angel", "quem_pt": "Anjo", "en": "That’s not how it happened. Look again.", "pt": "Não foi assim que aconteceu. Olhe de novo."},
	{"quem": "Angel", "quem_pt": "Anjo", "en": "Easy. He needed time too.", "pt": "Calma. Ele também precisou de tempo."},
]

static var _ultima_do_anjo := -1

var quem_fala: Boneco
var narrador: Narrador

var _cercas: Array[StaticBody3D] = []
## Os dois x entre os quais o jogador está preso.
var _cercado := Vector2(-INF, INF)

@onready var santo: Santo = $Sebastiao
@onready var faixa: FaixaDialogo = $FaixaDialogo
@onready var painel: PainelDeBotao = $Painel
@onready var _camera: CameraCinematica = $Camera
@onready var _lado: Camera3D = $Lado


## Quem começa a cena pelo início ouve a abertura no escuro, antes da primeira imagem.
func _antes_de_comecar() -> void:
	narrador = Narrador.new()
	narrador.painel = painel
	add_child(narrador)
	if get("parte") == 0 and _tem_narracao("abertura"):
		await _narrar("abertura", true)


func _tem_narracao(id: String) -> bool:
	return Narracoes.existe(_nome_da_cena(), id)


func _nome_da_cena() -> String:
	return scene_file_path.get_file().get_basename()


## Conta um pedaço da história. Quem não espera segue com o jogo enquanto o texto aparece.
func _narrar(id: String, no_escuro := false) -> void:
	narrou.emit(id)
	await narrador.contar(Narracoes.paginas(_nome_da_cena(), id), no_escuro)


func _exit_tree() -> void:
	Impacto.tempo_normal()
	AudioServer.set_bus_mute(0, false)
	Vozes.silenciar_o_jogo(false)


## O texto de uma fala, com "quem", "en" e "pt". Cada cena aponta para o arquivo dela.
func _texto_da_fala(_id: String) -> Dictionary:
	return {}


func _trocar_idioma() -> void:
	super()
	faixa.atualizar_idioma()
	painel.atualizar()
	narrador.atualizar_idioma()


func _na_lingua(texto: Dictionary) -> String:
	return texto["pt" if Legenda.em_portugues else "en"]


## Na conversa durante o jogo, a fala vai na faixa com foto; na cinemática, só na legenda.
## Sem ninguém em "quem", é uma voz: Raphael e o anjo só são ouvidos.
func _falar(quem: Boneco, id: String, pausa: float, na_faixa := false) -> void:
	_comecar_fala(quem, id, na_faixa)
	await _esperar(legenda.duracao(_texto_da_fala(id)))
	_terminar_fala()
	if pausa > 0.0:
		await _esperar(pausa)


func _comecar_fala(quem: Boneco, id: String, na_faixa: bool) -> void:
	quem_fala = quem
	narrador.ocupado = true
	if quem != null:
		quem.falando = true
	if na_faixa:
		faixa.mostrar(quem, _texto_da_fala(id))
	else:
		legenda.mostrar(_texto_da_fala(id))
	falou.emit(id)


func _terminar_fala() -> void:
	narrador.ocupado = false
	if quem_fala != null:
		quem_fala.falando = false
	quem_fala = null
	legenda.esconder()
	faixa.esconder()


func _balao(dono: Node3D, onde: Vector3, texto: Dictionary, duracao: float) -> void:
	var balao := Label3D.new()
	balao.text = _na_lingua(texto)
	balao.font_size = 72
	balao.pixel_size = 0.006
	balao.outline_size = 20
	balao.width = 760
	balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	balao.no_depth_test = true
	balao.position = onde
	dono.add_child(balao)
	Vozes.dizer_de(dono, onde, texto, _nome_da_cena())
	await _esperar(duracao)
	if is_instance_valid(balao):
		balao.queue_free()


## Derrota: a imagem congela, o som some, e o anjo fala, sem repetir a última frase.
## Quem chama põe o santo de volta no ponto anterior.
## Com "so_daqui", ele diz a frase que só vale para esta cena.
func _ouvir_o_anjo(so_daqui := {}) -> void:
	await get_tree().create_timer(0.5, true, false, true).timeout
	Impacto.tempo_normal()
	Vozes.silenciar_o_jogo(true)
	get_tree().paused = true
	var sorteio := randi() % DO_ANJO.size()
	if sorteio == _ultima_do_anjo:
		sorteio = (sorteio + 1) % DO_ANJO.size()
	_ultima_do_anjo = sorteio
	var fala: Dictionary = DO_ANJO[sorteio] if so_daqui.is_empty() else so_daqui
	faixa.esconder()
	legenda.mostrar(fala)
	await get_tree().create_timer(legenda.duracao(fala), true).timeout
	legenda.esconder()
	get_tree().paused = false
	Vozes.silenciar_o_jogo(false)


## Paredes invisíveis à esquerda e à direita, até a cena liberar a passagem.
func _cercar(esquerda: float, direita: float) -> void:
	_cercar_nada()
	_cercado = Vector2(esquerda, direita)
	for x: float in [esquerda - 0.85, direita + 0.85]:
		var forma := BoxShape3D.new()
		forma.size = Vector3(1, 24, 4)
		var colisor := CollisionShape3D.new()
		colisor.shape = forma
		var cerca := StaticBody3D.new()
		cerca.collision_layer = CAMADA_DAS_CERCAS
		cerca.collision_mask = 0
		cerca.position = Vector3(x, 8, 0)
		cerca.add_child(colisor)
		add_child(cerca)
		_cercas.append(cerca)


func _cercar_nada() -> void:
	_cercado = Vector2(-INF, INF)
	for cerca in _cercas:
		cerca.queue_free()
	_cercas.clear()


## Na dobra do manto há um pano do tamanho de um pão. Fica vazio até a cena do mercado.
func _por_o_pano_no_manto() -> Node3D:
	var pano := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.025, 0.2, 0.17)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.7, 0.55)
	caixa.material = material
	pano.mesh = caixa
	pano.position = Vector3(0.262, -0.52, 0.0)
	pano.rotation = Vector3(0.12, 0, -0.06)
	santo.boneco.manto_no().add_child(pano)
	return pano


## O pano já vem costurado no manto modelado. Este é o volume que aparece nele com o pão dentro.
func _costurar_o_pano() -> Node3D:
	if not santo.boneco.costurar_remendo():
		return _por_o_pano_no_manto()
	var volume := MeshInstance3D.new()
	var bojo := SphereMesh.new()
	bojo.radius = 0.095
	bojo.height = 0.19
	bojo.radial_segments = 28
	bojo.rings = 14
	bojo.material = CorpoModelado.material("remendo")
	volume.mesh = bojo
	volume.position = Vector3(0.272, -0.55, -0.045)
	volume.rotation = Vector3(0.05, -0.38, 0.05)
	volume.scale = Vector3(0.02, 0.95, 0.8)
	volume.visible = false
	santo.boneco.manto_no().add_child(volume)
	return volume
