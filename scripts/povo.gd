class_name Povo
extends Node3D
## Gente que passa pela rua: sai de uma porta, às vezes para em uma banca, queima um grão, compra e segue.

const QUANTOS := 11
## Linhas livres por onde se anda, atrás e na frente do santo.
const ATRAS := -0.62
const NA_FRENTE: Array[float] = [0.95, 1.35, 1.8]
## Daqui para a direita a fila ocupa a linha de trás.
const X_DA_FILA := 38.5

## Uma banca onde o povo compra: o altar dela, o lugar no balcão e o que se leva.
class Banca:
	var altar: AltarDeRua
	var balcao: Vector3
	var vendedor: Boneco
	var compra: Callable
	var aberta := true
	var ocupada := false

var bancas: Array[Banca] = []
var gente: Array[Cidadao] = []

## Trecho da rua que fica livre durante uma conversa filmada de perto. Vazio: a rua toda é do povo.
var _trecho_livre := Vector2.ZERO
var _sorte := RandomNumberGenerator.new()


func _ready() -> void:
	_sorte.seed = 77


func nova_banca(altar: AltarDeRua, balcao: Vector3, vendedor: Boneco, compra: Callable) -> Banca:
	var banca := Banca.new()
	banca.altar = altar
	banca.balcao = balcao
	banca.vendedor = vendedor
	banca.compra = compra
	bancas.append(banca)
	return banca


## A primeira pessoa já está chegando à primeira banca: é ela que mostra a regra ao jogador.
func comecar() -> void:
	for i in QUANTOS:
		var pessoa: Cidadao = (load("res://cenas/cidadao.tscn") as PackedScene).instantiate()
		Cidadao.dar_aparencia(pessoa, i)
		pessoa.visible = false
		add_child(pessoa)
		gente.append(pessoa)
		_viver(pessoa, i)


## Quem está no trecho apressa o passo e sai; quem ia entrar espera.
func abrir_espaco(de: float, ate: float) -> void:
	_trecho_livre = Vector2(de, ate)


func voltar_ao_normal() -> void:
	_trecho_livre = Vector2.ZERO


func _process(_delta: float) -> void:
	for pessoa in gente:
		pessoa.pressa = _pressa_de(pessoa)


func _pressa_de(pessoa: Cidadao) -> float:
	var x := pessoa.position.x
	if _trecho_livre == Vector2.ZERO or pessoa.position.z < ATRAS - 0.1:
		return 1.0
	if x > _trecho_livre.x and x < _trecho_livre.y:
		return 2.2
	var vai_entrar := pessoa.sentido() > 0.0 and x < _trecho_livre.x or pessoa.sentido() < 0.0 and x > _trecho_livre.y
	var perto := minf(absf(x - _trecho_livre.x), absf(x - _trecho_livre.y)) < 0.5
	return 0.0 if vai_entrar and perto else 1.0


func _viver(pessoa: Cidadao, numero: int) -> void:
	if numero == 0:
		pessoa.position = Vector3(12.3, 0, ATRAS)
		pessoa.visible = true
		await _comprar(pessoa, bancas[0], ATRAS)
		await _entrar(pessoa, 0, ATRAS)
	else:
		# Alguns já estão no meio da rua quando a cena abre.
		pessoa.position = Vector3(_sorte.randf_range(-6.0, 56.0), 0, NA_FRENTE[numero % 3])
		pessoa.visible = true
		await _entrar(pessoa, _sorte.randi() % Mercado.PORTAS.size(), pessoa.position.z)
	while true:
		await _esperar(_sorte.randf_range(0.5, 5.0))
		await _passear(pessoa)


func _passear(pessoa: Cidadao) -> void:
	var de := _sorte.randi() % Mercado.PORTAS.size()
	var ate := (de + _sorte.randi_range(1, Mercado.PORTAS.size() - 1)) % Mercado.PORTAS.size()
	var por_tras := maxf(Mercado.PORTAS[de], Mercado.PORTAS[ate]) < X_DA_FILA and _sorte.randf() < 0.6
	var linha: float = ATRAS if por_tras else NA_FRENTE[_sorte.randi() % 3]
	# Ninguém sai de casa no meio de uma conversa filmada de perto.
	while Mercado.PORTAS[de] > _trecho_livre.x and Mercado.PORTAS[de] < _trecho_livre.y:
		await _esperar(0.5)
	pessoa.position = _soleira(de)
	pessoa.visible = true
	await _andar(pessoa, [Vector3(Mercado.PORTAS[de], 0, linha)] as Array[Vector3])
	for banca in bancas:
		if banca.aberta and not banca.ocupada and _entre(banca.balcao.x, Mercado.PORTAS[de], Mercado.PORTAS[ate]) and _sorte.randf() < 0.6:
			await _comprar(pessoa, banca, linha)
			break
	await _entrar(pessoa, ate, linha)


func _comprar(pessoa: Cidadao, banca: Banca, linha: float) -> void:
	banca.ocupada = true
	var altar := banca.altar.position
	var ao_lado := altar + Vector3(0.62 if pessoa.position.x > altar.x else -0.52, 0, 0.35)
	pessoa.ir([Vector3(ao_lado.x, 0, linha), ao_lado] as Array[Vector3], 1.25, altar)
	await pessoa.chegou
	await _esperar(0.4)
	await queimar_um_grao(pessoa, banca.altar)
	pessoa.ir([banca.balcao] as Array[Vector3], 1.1, banca.vendedor.position)
	await pessoa.chegou
	pessoa.olhar(banca.vendedor)
	if banca.aberta:
		banca.vendedor.olhar(pessoa)
		await _esperar(0.7)
		banca.vendedor.estender_braco(1.0, 0.4)
		await _esperar(0.5)
		var compra: Node3D = banca.compra.call()
		pessoa.nas_maos().add_child(compra)
		pessoa.posar_para({"segurando": 1.0}, 0.3)
		banca.vendedor.estender_braco(0.0, 0.5)
		await _esperar(0.8)
	pessoa.olhar(null)
	banca.ocupada = false
	await _andar(pessoa, [Vector3(pessoa.position.x, 0, linha)] as Array[Vector3])


## Usado também pela fila da fonte.
static func queimar_um_grao(pessoa: Cidadao, altar: AltarDeRua) -> void:
	pessoa.olhar(altar.ponto_do_fogo())
	await pessoa.tocar(func() -> Vector3: return altar.ponto_do_fogo() + Vector3(0, 0.08, 0), 0.55)
	altar.queimar()
	await pessoa.get_tree().create_timer(0.35, false).timeout
	pessoa.olhar(null)
	await pessoa.soltar(0.45)


func _entrar(pessoa: Cidadao, porta: int, linha: float) -> void:
	await _andar(pessoa, [Vector3(Mercado.PORTAS[porta], 0, linha), _soleira(porta)] as Array[Vector3])
	pessoa.visible = false
	pessoa.segurando = 0.0
	for filho in pessoa.nas_maos().get_children():
		filho.queue_free()


func _andar(pessoa: Cidadao, pontos: Array[Vector3]) -> void:
	pessoa.ir(pontos, _sorte.randf_range(1.05, 1.5))
	await pessoa.chegou


func _soleira(porta: int) -> Vector3:
	return Vector3(Mercado.PORTAS[porta], 0, Mercado.FACHADA - 0.25)


func _entre(x: float, a: float, b: float) -> bool:
	return x > minf(a, b) + 1.0 and x < maxf(a, b) - 1.0


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
