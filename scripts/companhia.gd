class_name Companhia
extends RefCounted
## Um grupo de franceses contra um grupo de ingleses, em uma faixa do campo.
## A linha entre os dois anda conforme a força de cada lado. A média das companhias é a batalha.

signal golpe_dado(ponto: Vector3, matou: bool)

enum Estado { NORMAL, AVISO, INVESTIDA, CANSADO }

const FRANCES := 1
const INGLES := -1
const HOMENS_POR_FILEIRA := 2
const TEMPO_CORPO := 9.0


class Homem:
	var lado := FRANCES
	var x := 0.0
	var z := 0.0
	var vida := 1.0
	var espera := 0.0
	## 1 no instante do golpe, desce até 0.
	var golpe := 0.0
	## 1 quando apanha, desce até 0.
	var dor := 0.0
	var passo := 0.0
	var andando := false
	var desvio := 0.0
	## Vai atacar Joana: aparece em vermelho.
	var mira_joana := false
	## Tempo desde a morte.
	var morto := 0.0


var regras: RegrasBatalha
## Profundidade no campo (z) e lugar da linha (x).
var faixa := 0.0
var linha := 0.0
var velocidade := 0.0
var estado := Estado.NORMAL
var tempo_estado := 0.0
var franceses: Array[Homem] = []
var ingleses: Array[Homem] = []
var corpos: Array[Homem] = []
## Quanto ainda dura cada bênção do estandarte.
var tempo_dano := 0.0
var tempo_defesa := 0.0
var tempo_vida := 0.0
## Joana está perto: os franceses lutam um pouco melhor.
var com_joana := false
var ingleses_mortos := 0
var franceses_mortos := 0

## A investida encontrou a defesa pronta.
var _repelida := false
var _reforco := {FRANCES: 0.0, INGLES: 0.0}


func _init(novas_regras: RegrasBatalha, z: float, x: float) -> void:
	regras = novas_regras
	faixa = z
	linha = x
	for i in regras.franceses_por_companhia:
		_entrar(FRANCES, _lugar(FRANCES, i))
	for i in regras.ingleses_por_companhia:
		_entrar(INGLES, _lugar(INGLES, i))


## "pressao" cresce com o tempo de batalha e multiplica o golpe inglês. "media" é a linha geral.
func avancar(delta: float, pressao: float, media: float) -> void:
	tempo_dano = maxf(tempo_dano - delta, 0.0)
	tempo_defesa = maxf(tempo_defesa - delta, 0.0)
	tempo_vida = maxf(tempo_vida - delta, 0.0)
	_avancar_estado(delta)
	_avancar_lado(franceses, ingleses, delta, _dano_frances())
	_avancar_lado(ingleses, franceses, delta, _dano_ingles(pressao))
	_reforcar(FRANCES, franceses, regras.franceses_por_companhia, regras.reforco_frances, delta)
	_reforcar(INGLES, ingleses, regras.ingleses_por_companhia, regras.reforco_ingles, delta)
	for corpo in corpos:
		corpo.morto += delta
	while not corpos.is_empty() and corpos[0].morto > TEMPO_CORPO:
		corpos.pop_front()

	var nossa := forca(FRANCES)
	var deles := forca(INGLES)
	var vantagem := (nossa - deles) / maxf(nossa + deles, 0.01)
	var alvo := clampf(vantagem * 2.5, -1.0, 1.0) * regras.velocidade_linha
	velocidade = lerpf(velocidade, alvo, minf(2.0 * delta, 1.0))
	linha += (velocidade + (media - linha) * regras.coesao) * delta


func forca(lado: int) -> float:
	var soma := 0.0
	for homem in _homens(lado):
		if absf(homem.x - linha) < 9.0:
			soma += homem.vida
	return soma


func saude() -> float:
	var soma := 0.0
	for homem in franceses:
		soma += homem.vida
	return soma / regras.franceses_por_companhia


func comecar_investida() -> void:
	estado = Estado.AVISO
	tempo_estado = regras.aviso_investida


func abencoar_dano() -> void:
	tempo_dano = regras.duracao_dano


func abencoar_defesa() -> void:
	tempo_defesa = regras.duracao_defesa


func abencoar_vida() -> void:
	tempo_vida = 1.2
	for homem in franceses:
		homem.vida = minf(homem.vida + regras.cura, 1.0)


## A cavalaria francesa passa: derruba parte dos ingleses e quebra a investida deles.
func receber_carga() -> void:
	for homem: Homem in ingleses.duplicate():
		ferir(homem, regras.dano_cavalaria * randf_range(0.7, 1.3))
	estado = Estado.CANSADO
	tempo_estado = regras.duracao_cansaco


func receber_flechas(centro: float, metade: float) -> void:
	for homem: Homem in franceses.duplicate():
		if absf(homem.x - centro) < metade:
			ferir(homem, regras.dano_flecha_tropa * (regras.protecao if tempo_defesa > 0.0 else 1.0))


func ferir(homem: Homem, dano: float) -> void:
	homem.vida -= dano
	homem.dor = 1.0
	if homem.vida > 0.0:
		return
	homem.morto = 0.001
	homem.mira_joana = false
	_homens(homem.lado).erase(homem)
	corpos.append(homem)
	if homem.lado == INGLES:
		ingleses_mortos += 1
	else:
		franceses_mortos += 1


## O inglês em condição de dar uma lançada em quem está no corredor, neste x. Pode ser null.
func ingles_perto(x: float, alcance: float) -> Homem:
	for homem in ingleses:
		if absf(homem.x - x) < alcance:
			return homem
	return null


func _homens(lado: int) -> Array[Homem]:
	return franceses if lado == FRANCES else ingleses


func _dano_frances() -> float:
	var dano := regras.dano_frances
	if com_joana:
		dano *= regras.bonus_presenca
	if estado == Estado.CANSADO and tempo_dano > 0.0:
		dano *= regras.bonus_dano_certeiro
	elif estado == Estado.CANSADO:
		dano *= regras.fraqueza_cansaco
	elif tempo_dano > 0.0:
		dano *= regras.bonus_dano
	return dano


func _dano_ingles(pressao: float) -> float:
	var dano := regras.dano_ingles * pressao
	if estado == Estado.INVESTIDA:
		dano *= regras.bonus_investida
	if tempo_defesa > 0.0:
		dano *= regras.protecao_investida if estado == Estado.INVESTIDA else regras.protecao
	return dano


func _avancar_estado(delta: float) -> void:
	if estado == Estado.NORMAL:
		return
	tempo_estado -= delta
	if tempo_estado > 0.0:
		return
	match estado:
		Estado.AVISO:
			estado = Estado.INVESTIDA
			_repelida = tempo_defesa > 0.0
			tempo_estado = regras.duracao_repelida if _repelida else regras.duracao_investida
			if _repelida:
				for homem: Homem in ingleses.duplicate():
					ferir(homem, regras.choque_repelida)
		Estado.INVESTIDA:
			estado = Estado.CANSADO
			tempo_estado = regras.cansaco_repelida if _repelida else regras.duracao_cansaco
		Estado.CANSADO:
			estado = Estado.NORMAL


func _avancar_lado(homens: Array[Homem], outros: Array[Homem], delta: float, dano: float) -> void:
	for i in homens.size():
		var homem := homens[i]
		homem.golpe = maxf(homem.golpe - 3.5 * delta, 0.0)
		homem.dor = maxf(homem.dor - 4.0 * delta, 0.0)
		var lugar := _lugar(homem.lado, i)
		var falta := lugar.x - homem.x
		var andado := clampf(falta, -regras.corrida * delta, regras.corrida * delta)
		homem.andando = absf(falta) > 0.12
		homem.passo += absf(andado) * 4.0
		homem.x += andado
		homem.z = lerpf(homem.z, lugar.y + homem.desvio, minf(3.0 * delta, 1.0))
		if i >= HOMENS_POR_FILEIRA * 2 or absf(falta) > 1.2 or homem.mira_joana:
			continue
		homem.espera -= delta
		if homem.espera > 0.0 or outros.is_empty():
			continue
		homem.espera = regras.intervalo_golpe * randf_range(0.75, 1.25)
		homem.golpe = 1.0
		var alvo := outros[randi() % mini(outros.size(), HOMENS_POR_FILEIRA + 1)]
		var ponto := Vector3(alvo.x, 1.2, alvo.z)
		ferir(alvo, dano * randf_range(0.8, 1.2))
		golpe_dado.emit(ponto, alvo.vida <= 0.0)


## Os mortos são repostos por homens que chegam correndo de trás.
func _reforcar(lado: int, homens: Array[Homem], total: int, intervalo: float, delta: float) -> void:
	if homens.size() >= total:
		_reforco[lado] = 0.0
		return
	_reforco[lado] += delta
	if _reforco[lado] >= intervalo:
		_reforco[lado] = 0.0
		_entrar(lado, Vector2(linha - lado * 15.0, faixa))


func _entrar(lado: int, lugar: Vector2) -> void:
	var homem := Homem.new()
	homem.lado = lado
	homem.x = lugar.x
	homem.z = lugar.y
	homem.desvio = randf_range(-0.22, 0.22)
	homem.espera = randf_range(0.0, regras.intervalo_golpe)
	_homens(lado).append(homem)


## Lugar (x, z) do homem de número "indice": os primeiros ficam cara a cara com o inimigo.
func _lugar(lado: int, indice: int) -> Vector2:
	@warning_ignore("integer_division")
	var fileira := indice / HOMENS_POR_FILEIRA
	var coluna := indice % HOMENS_POR_FILEIRA - 0.5
	return Vector2(linha - lado * (0.75 + fileira * 1.25 + coluna * 0.3), faixa + coluna * 0.85)
