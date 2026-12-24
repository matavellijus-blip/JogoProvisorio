class_name CenaDeExploracao
extends CenaDeFase
## Cena em que o jogador anda livre e mexe com pessoas e coisas apertando um botão.
## Junta às falas e às cercas os pontos de interação, o objetivo no painel e os gestos de dar e receber.

## Com o que o jogador pode mexer, pelo nome.
var pontos: Dictionary[String, Interacao] = {}

var _ocupado := false
var _objetivo := ""
## Objetivos que o narrador já contou nesta cena.
var _narrados: Array[String] = []
var _sem_novidade := 0.0

@onready var _interacoes: Interacoes = $Interacoes


## Explicação do jogo com "en" e "pt". Cada cena aponta para o arquivo dela.
func _dica(_id: String) -> Dictionary:
	return {}


## Golpes não têm lugar nestas cenas. "outras" são mais ações a travar.
func _travar(outras: Array[String]) -> void:
	santo.travadas = ["atacar", "defender", "esquivar", "pular", "golpe_escudo"]
	santo.travadas.append_array(outras)


func _unhandled_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	var botao := evento as InputEventJoypadButton
	var pediu := tecla != null and tecla.physical_keycode == KEY_TAB and not tecla.echo or botao != null and botao.button_index == JOY_BUTTON_BACK
	if pediu and evento.is_pressed() and _objetivo != "" and santo.no_controle and not narrador.contando():
		_mostrar_objetivo(_objetivo)


func _ponto(nome: String, onde: Node3D, dica: String, ao_usar: Callable, ativa := true) -> Interacao:
	var ponto := Interacao.new()
	ponto.dica = _dica(dica)
	ponto.ativa = ativa
	onde.add_child(ponto)
	if ao_usar.is_valid():
		ponto.usada.connect(ao_usar)
	pontos[nome] = ponto
	return ponto


func _marca(x: float) -> Node3D:
	var marca := Node3D.new()
	marca.position = Vector3(x, 0, -0.6)
	add_child(marca)
	return marca


## O que Sebastião vai fazer agora. Na primeira vez o narrador conta o que aconteceu e o motivo; depois, só uma frase
## curta no painel. "lembrar" guarda este para mostrar de novo a quem se perder ou apertar o botão de lembrar.
func _mostrar_objetivo(dica: String, acao := "", segundos := 7.0, lembrar := true) -> void:
	if lembrar:
		_objetivo = dica
	_sem_novidade = 0.0
	if _tem_narracao(dica) and dica not in _narrados:
		_narrados.append(dica)
		painel.esconder()
		await _narrar(dica)
		return
	narrador.calar()
	var este := _dica(dica)
	painel.mostrar("objetivo", acao, este)
	await _esperar(segundos)
	if painel.mostra(este):
		painel.esconder()


## Tira o controle para um momento que importa.
func _parar_o_jogo() -> void:
	_ocupado = true
	_interacoes.pausado = true
	santo.tirar_controle()
	painel.esconder()
	_sem_novidade = 0.0


func _voltar_ao_jogo() -> void:
	santo.boneco.olhar(null)
	_virar_o_corpo(0.0, 0.4)
	_camera.mover(_lado, 1.3)
	await _esperar(0.5)
	_ocupado = false
	_interacoes.pausado = false
	if _pode_jogar():
		santo.dar_controle()


## Falso nas partes em que o jogador só assiste.
func _pode_jogar() -> bool:
	return true


## Vira o corpo (e não só a cabeça) para quem está atrás da linha dele. 1 = de costas para a câmera.
func _virar_o_corpo(quanto: float, duracao := 0.5, passo := 0.0) -> void:
	santo.direcao = 1.0 if quanto > 0.0 else santo.direcao
	var virar := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	virar.tween_property(santo.boneco, "rotation:y", lerpf(-PI / 2, 0.0, quanto), duracao)
	virar.tween_property(santo.boneco, "position:z", -passo, duracao)
	await virar.finished


## Passa um objeto de um lugar para outro, em arco curto.
func _passar(objeto: Node3D, destino: Node3D, duracao := 0.5, onde := Vector3.ZERO) -> void:
	objeto.reparent(destino)
	var andar := objeto.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	andar.tween_property(objeto, "position", onde, duracao)
	andar.tween_property(objeto, "rotation", Vector3.ZERO, duracao)
	await andar.finished
