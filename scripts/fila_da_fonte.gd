class_name FilaDaFonte
extends Node3D
## A fila da água. Com o vigia no posto, cada um queima um grão antes de encher o jarro.
## Sem ele, todos passam direto pelo altar.
## (Paixão de São Sebastião, 65: os "compulsores" ficavam junto das fontes, e ninguém tirava água sem incensar.)

signal queimou
signal passou_sem_queimar

const LUGARES := 5
const ALTAR := Vector3(44.9, 0, -1.9)
const POSTO := Vector3(45.75, 0, -2.3)
const NA_BICA := Vector3(46.95, 0, -0.68)
const ENTRADA := 38.4
const SAIDA := 49.3

@export var vigia: Cidadao
## Quem está na frente da fila quando o jogador chega.
@export var mulher: Cidadao
@export var altar: AltarDeRua

var guardada := true
var jarro_da_mulher: Node3D

var _fila: Array[Cidadao] = []
var _rodando := false


func _ready() -> void:
	for i in LUGARES + 1:
		var pessoa: Cidadao = (load("res://cenas/cidadao.tscn") as PackedScene).instantiate()
		Cidadao.dar_aparencia(pessoa, 40 + i)
		add_child(pessoa)
		_fila.append(pessoa)
	_preparar.call_deferred()


func _preparar() -> void:
	mulher.position = _lugar(0)
	mulher.rotation.y = -PI / 2
	jarro_da_mulher = _dar_jarro(mulher)
	for i in _fila.size():
		_dar_jarro(_fila[i])
		_fila[i].rotation.y = -PI / 2
		_fila[i].position = _lugar(i + 1)
	vigia.position = POSTO
	vigia.rotation.y = PI * 0.8
	vigia.palma(false).add_child(Adereco.bastao())
	var tabua := Adereco.tabua_de_cera()
	tabua.rotation = Vector3(0.5, 0, 0)
	vigia.palma(true).add_child(tabua)


## A mulher não queima o grão, e o vigia a manda embora, sem uma palavra. Depois disso a fila anda.
func recusar(banco: Vector3) -> void:
	mulher.olhar(altar.ponto_do_fogo())
	vigia.olhar(mulher)
	await _esperar(1.1)
	vigia.tocar(func() -> Vector3: return altar.ponto_do_fogo() + Vector3(0.1, 0.1, 0), 0.5)
	await _esperar(1.2)
	await _negar(mulher)
	mulher.mudar_humor(1.0, 0.6)
	vigia.soltar(0.4)
	await vigia.tocar(func() -> Vector3: return vigia.global_position + Vector3(-0.5, 1.35, 0.55), 0.4)
	await _esperar(0.5)
	vigia.soltar(0.6)
	vigia.olhar(null)
	mulher.olhar(null)
	# Os outros olham para ela enquanto ela passa.
	for pessoa in _fila:
		pessoa.olhar(mulher)
	mulher.ir([Vector3(ALTAR.x - 0.6, 0, -0.5), Vector3(banco.x, 0, -0.5), banco] as Array[Vector3], 1.25, banco + Vector3(0, 0, 3))
	_avancar()
	comecar()
	await mulher.chegou
	await _esperar(0.35)
	await mulher.sentar(0.6)
	for pessoa in _fila:
		pessoa.olhar(null)


## Para começar a cena pelo fim: ela já está sentada, e a fila já anda.
func sem_a_mulher(banco: Vector3) -> void:
	await get_tree().process_frame
	mulher.position = banco
	mulher.rotation.y = PI
	mulher.sentado = 1.0
	_avancar()
	comecar()


## Balança a cabeça duas vezes.
func _negar(quem: Cidadao) -> void:
	for lado: float in [0.55, -0.55, 0.4]:
		quem.olhar(quem.posicao_do_rosto() + Vector3(1.0, -0.25, lado))
		await _esperar(0.26)
	quem.olhar(quem.posicao_do_rosto() + Vector3(1.0, -0.7, 0))
	await _esperar(0.3)


func comecar() -> void:
	if not _rodando:
		_rodando = true
		_rodar()


## Um comandante manda, e um funcionário obedece.
func dispensar(quem: Boneco) -> void:
	vigia.olhar(quem)
	await _esperar(0.5)
	await vigia.posar_para({"inclinacao": -24.0}, 0.4)
	await _esperar(0.35)
	await vigia.posar_para({"inclinacao": 0.0}, 0.35)
	guardada = false
	vigia.olhar(null)
	vigia.ir([Vector3(45.75, 0, -0.5), Vector3(SAIDA, 0, -0.5), Vector3(SAIDA, 0, Mercado.FACHADA - 0.25)] as Array[Vector3], 1.6)
	for pessoa in _fila:
		pessoa.olhar(vigia)
	await _esperar(2.4)
	for pessoa in _fila:
		pessoa.olhar(null)
	if vigia.andando():
		await vigia.chegou
	vigia.visible = false


func voltar_o_vigia() -> void:
	if guardada:
		return
	vigia.visible = true
	vigia.position = Vector3(SAIDA, 0, Mercado.FACHADA - 0.25)
	guardada = true
	vigia.ir([Vector3(SAIDA, 0, -0.5), Vector3(45.75, 0, -0.5), POSTO] as Array[Vector3], 2.0, POSTO + Vector3(-1, 0, 1.6))


func _rodar() -> void:
	while true:
		var pessoa := _fila[0]
		if pessoa.andando():
			await pessoa.chegou
		await _esperar(0.35)
		if guardada:
			# O vigia pode estar voltando para o posto.
			while vigia.andando():
				await get_tree().process_frame
			await Povo.queimar_um_grao(pessoa, altar)
			queimou.emit()
		else:
			pessoa.olhar(POSTO + Vector3.UP * 1.5)
			await _esperar(0.7)
			pessoa.olhar(null)
			passou_sem_queimar.emit()
		_fila.pop_front()
		_avancar()
		await _tirar_agua(pessoa)
		_dar_a_volta(pessoa)


func _tirar_agua(pessoa: Cidadao) -> void:
	pessoa.ir([Vector3(ALTAR.x - 0.2, 0, -0.95), NA_BICA] as Array[Vector3], 1.35, NA_BICA + Vector3(0.4, 0, -2))
	await pessoa.chegou
	await pessoa.posar_para({"inclinacao": -26.0}, 0.4)
	await _esperar(1.3)
	Adereco.encher(pessoa.nas_maos().get_child(0))
	await pessoa.posar_para({"inclinacao": 0.0}, 0.4)


## Entra em casa com a água e, mais tarde, outra pessoa igual a esta volta ao fim da fila.
func _dar_a_volta(pessoa: Cidadao) -> void:
	pessoa.ir([Vector3(SAIDA, 0, -0.68), Vector3(SAIDA, 0, Mercado.FACHADA - 0.25)] as Array[Vector3], 1.3)
	await pessoa.chegou
	pessoa.visible = false
	Adereco.encher(pessoa.nas_maos().get_child(0), false)
	await _esperar(1.5)
	pessoa.position = Vector3(ENTRADA, 0, Mercado.FACHADA - 0.25)
	pessoa.visible = true
	_fila.append(pessoa)
	_avancar()


func _avancar() -> void:
	for i in _fila.size():
		var destino := _lugar(i)
		if _fila[i].position.distance_to(destino) > 0.05:
			var caminho: Array[Vector3] = [destino]
			if _fila[i].position.z < -2.5:
				caminho = [Vector3(ENTRADA, 0, destino.z), destino]
			_fila[i].ir(caminho, 1.2, destino + Vector3.RIGHT)


func _lugar(i: int) -> Vector3:
	return Vector3(ALTAR.x - 0.62 - i * 0.82, 0, ALTAR.z + 0.12 * (i % 2))


func _dar_jarro(pessoa: Cidadao) -> Node3D:
	var jarro := Adereco.jarro()
	jarro.position.y = -0.16
	pessoa.nas_maos().add_child(jarro)
	pessoa.segurando = 1.0
	return jarro


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
