class_name BatalhaJoana
extends Node3D
## Protótipo da batalha de Joana d'Arc: ela cavalga entre os dois exércitos e, com o estandarte,
## ajuda as companhias francesas. Vence quem empurra a linha até o fim do campo.

enum Fase { ESPERA, LUTA, VITORIA, DERROTA }

## Faixas de profundidade das companhias. Negativo = atrás de Joana na tela.
const FAIXAS: Array[float] = [-3.0, -5.4, -7.8, -10.2, 2.7, 4.9]
const INICIO: Array[float] = [6.0, -8.0, 9.0, -2.0, -7.0, 3.0]
const SONS_POR_SEGUNDO := 7.0
const CAVALEIROS_POR_COMPANHIA := 3

@export var regras: RegrasBatalha
## O robô de teste começa a batalha por conta própria.
@export var esperar_jogador := true

var fase := Fase.ESPERA
var tempo := 0.0
## 0 = Inglaterra venceu, 1 = França venceu.
var equilibrio := 0.5
var companhias: Array[Companhia] = []
## Quantas vezes o estandarte foi erguido, e quantas atenderam a um sinal.
var bencaos := 0
var certeiras := 0

var _espera_investida := 5.0
var _folga_som := 0.0
var _multidoes: Dictionary[int, Node3D] = {}

@onready var joana: JoanaMontada = $Joana
@onready var perigos: PerigosBatalha = $Perigos
@onready var _tropas: DesenhoTropas = $Tropas
@onready var _painel: PainelBatalha = $Tela/Painel


func _ready() -> void:
	for i in FAIXAS.size():
		var companhia := Companhia.new(regras, FAIXAS[i], INICIO[i])
		companhia.golpe_dado.connect(_ao_dar_golpe)
		companhias.append(companhia)
		var sinal := SinalCompanhia.new()
		sinal.companhia = companhia
		$Sinais.add_child(sinal)
	joana.preparar(regras)
	joana.estandarte_erguido.connect(_ao_erguer_estandarte)
	joana.cavalaria_chamada.connect(_ao_chamar_cavalaria)
	joana.caiu.connect(_terminar.bind(Fase.DERROTA))
	perigos.preparar(regras, joana, companhias)
	_tropas.companhias = companhias
	_tropas.joana = joana
	_painel.batalha = self
	for lado: int in [Companhia.FRANCES, Companhia.INGLES]:
		_multidoes[lado] = DesenhoTropas.criar_multidao(lado, 170)
		_multidoes[lado].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_multidoes[lado])
	if not esperar_jogador:
		comecar()


func comecar() -> void:
	fase = Fase.LUTA
	joana.ativa = true


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("recomecar"):
		Impacto.tempo_normal()
		get_tree().reload_current_scene()
	elif fase == Fase.ESPERA and evento.is_action_pressed("ui_accept"):
		# Espaço também conta como "ui_accept"; aqui ele não pode gastar a cavalaria.
		get_viewport().set_input_as_handled()
		comecar()


func lugar_na_barra(x: float) -> float:
	return clampf(remap(x, -regras.meio_campo, regras.meio_campo, 0.0, 1.0), 0.0, 1.0)


func linha_media() -> float:
	var soma := 0.0
	for companhia in companhias:
		soma += companhia.linha
	return soma / companhias.size()


func _physics_process(delta: float) -> void:
	_folga_som -= delta
	if fase == Fase.ESPERA:
		return
	var media := linha_media()
	var lutando := fase == Fase.LUTA
	if lutando:
		tempo += delta
		_mandar_investidas(delta)
	var pressao := 1.0 + regras.pressao_por_minuto * tempo / 60.0
	pressao *= 1.0 + regras.resistencia * (equilibrio * 2.0 - 1.0)
	for companhia in companhias:
		companhia.com_joana = joana.viva() and absf(companhia.linha - joana.position.x) < regras.alcance
		companhia.avancar(delta, pressao, media)
	equilibrio = lugar_na_barra(linha_media())
	for lado in _multidoes:
		_multidoes[lado].position.x = lerpf(_multidoes[lado].position.x, media, delta)
	if lutando and equilibrio >= 1.0:
		_terminar(Fase.VITORIA)
	elif lutando and equilibrio <= 0.0:
		_terminar(Fase.DERROTA)


func _terminar(resultado: Fase) -> void:
	if fase != Fase.LUTA:
		return
	fase = resultado
	joana.ativa = false


## De tempos em tempos os ingleses investem contra uma companhia, de preferência longe de Joana.
func _mandar_investidas(delta: float) -> void:
	_espera_investida -= delta
	if _espera_investida > 0.0:
		return
	_espera_investida = regras.intervalo_investida * randf_range(0.75, 1.25)
	var escolhida: Companhia = null
	var maior := -INF
	for companhia in companhias:
		if companhia.estado != Companhia.Estado.NORMAL:
			continue
		var peso := absf(companhia.linha - joana.position.x) + randf_range(0.0, 14.0)
		if peso > maior:
			maior = peso
			escolhida = companhia
	if escolhida != null:
		escolhida.comecar_investida()


func _ao_erguer_estandarte(bencao: JoanaMontada.Bencao) -> void:
	bencaos += 1
	var certeira := false
	for companhia in companhias:
		if absf(companhia.linha - joana.position.x) > regras.alcance:
			continue
		if SinalCompanhia.bencao_pedida(companhia) == bencao:
			certeira = true
		match bencao:
			JoanaMontada.Bencao.VIDA:
				companhia.abencoar_vida()
			JoanaMontada.Bencao.DEFESA:
				companhia.abencoar_defesa()
			JoanaMontada.Bencao.DANO:
				companhia.abencoar_dano()
	if certeira:
		certeiras += 1
		joana.recargas[bencao] *= regras.recarga_certeira
		_painel.avisar_certeira(bencao)
	match bencao:
		JoanaMontada.Bencao.VIDA:
			joana.curar(regras.cura_propria)
		JoanaMontada.Bencao.DEFESA:
			_painel.dizer("“Todos aos feixes e às grades!”")
		JoanaMontada.Bencao.DANO:
			_painel.dizer("“Tudo é vosso, entrai!”")
	Impacto.som("parry", -6.0)
	_abrir_onda(PainelBatalha.CORES[bencao])


## Luz no chão que se abre até o alcance do estandarte.
func _abrir_onda(cor: Color) -> void:
	var malha := BoxMesh.new()
	malha.size = Vector3(regras.alcance * 2.0, 0.03, 17.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(cor, 0.55)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malha.material = material
	var onda := MeshInstance3D.new()
	onda.mesh = malha
	onda.position = Vector3(joana.position.x, 0.02, -2.7)
	onda.scale = Vector3(0.05, 1, 1)
	onda.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(onda)
	var animacao := create_tween()
	animacao.tween_property(onda, "scale:x", 1.0, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	animacao.tween_property(material, "albedo_color:a", 0.0, 0.7)
	animacao.tween_callback(onda.queue_free)


## Os cavaleiros franceses socorrem as três companhias mais recuadas.
func _ao_chamar_cavalaria() -> void:
	_painel.dizer("“Atacai com coragem e eles fugirão!”")
	var ordem := companhias.duplicate()
	ordem.sort_custom(func(a: Companhia, b: Companhia) -> bool: return a.linha < b.linha)
	for companhia: Companhia in ordem.slice(0, 3):
		_enviar_cavaleiros(companhia)


func _enviar_cavaleiros(companhia: Companhia) -> void:
	var grupo := Node3D.new()
	grupo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	grupo.position = Vector3(companhia.linha - 26.0, 0, companhia.faixa)
	for i in CAVALEIROS_POR_COMPANHIA:
		var cavaleiro := Montaria.new()
		cavaleiro.velocidade = 14.0
		cavaleiro.position = Vector3(-2.6 * i, 0, 0.5 * (i % 2) - 0.25)
		grupo.add_child(cavaleiro)
	add_child(grupo)
	var animacao := create_tween()
	animacao.tween_property(grupo, "position:x", companhia.linha, 26.0 / 15.0)
	animacao.tween_callback(func() -> void:
		companhia.receber_carga()
		Impacto.som("execucao", -8.0)
		Impacto.tremer(0.18))
	animacao.tween_property(grupo, "position:x", companhia.linha + 34.0, 34.0 / 15.0)
	animacao.tween_callback(grupo.queue_free)


func _ao_dar_golpe(ponto: Vector3, matou: bool) -> void:
	var distancia := absf(ponto.x - joana.position.x)
	if distancia > 14.0:
		return
	if matou:
		Impacto.espirrar(ponto, Impacto.SANGUE, 8, 0.0)
	if _folga_som <= 0.0:
		_folga_som = randf_range(0.6, 1.4) / SONS_POR_SEGUNDO
		Impacto.som("acerto" if matou else "bloqueio", -16.0 - distancia * 0.6)
