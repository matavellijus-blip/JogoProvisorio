class_name PerigosBatalha
extends Node3D
## O que ameaça Joana no corredor: chuva de flechas, cavaleiro inglês e lançadas de quem está perto.
## Todo perigo avisa antes, em vermelho.

const VERMELHO := Color(1.0, 0.15, 0.08)
const ALTURA_FLECHAS := 16.0

## Desligado, nada ameaça Joana (usado nos testes).
var ligado := true

var _regras: RegrasBatalha
var _joana: JoanaMontada
var _companhias: Array[Companhia] = []
var _espera_flechas := 6.0
var _espera_cavaleiro := 14.0
var _espera_lancada := 4.0

# Chuva de flechas em andamento.
var _tempo_flechas := 0.0
var _centro_flechas := 0.0
var _faixa_flechas: MeshInstance3D
var _flechas: Array[Node3D] = []

# Cavaleiro em andamento.
var _cavaleiro: Montaria
var _tempo_cavaleiro := 0.0
var _lado_cavaleiro := 1.0
var _cavaleiro_passou := false
var _faixa_cavaleiro: MeshInstance3D

# Lançada em andamento.
var _lanceiro: Companhia.Homem
var _tempo_lancada := 0.0


func preparar(regras: RegrasBatalha, joana: JoanaMontada, companhias: Array[Companhia]) -> void:
	_regras = regras
	_joana = joana
	_companhias = companhias
	_faixa_flechas = _criar_faixa(Vector3(regras.metade_flechas * 2.0, 0.04, 3.4))
	_faixa_cavaleiro = _criar_faixa(Vector3(34.0, 0.04, 0.9))
	_criar_flechas()
	_cavaleiro = Montaria.new()
	_cavaleiro.cor_roupa = Color(0.44, 0.38, 0.3)
	_cavaleiro.cor_cruz = Color(0.8, 0.07, 0.06)
	_cavaleiro.cor_cavalo = Color(0.22, 0.2, 0.2)
	_cavaleiro.visible = false
	add_child(_cavaleiro)
	# Depois do _ready da montaria, "piscar" não pode religar a visibilidade.
	_cavaleiro.process_mode = Node.PROCESS_MODE_DISABLED


## Onde caem as próximas flechas: (centro, segundos até cair). Segundos = INF se não há nenhuma.
func flechas_previstas() -> Vector2:
	return Vector2(_centro_flechas, _tempo_flechas if _tempo_flechas > 0.0 else INF)


## Segundos até o cavaleiro chegar a Joana (INF se não vem nenhum).
func cavaleiro_chega_em() -> float:
	if not _cavaleiro_vindo() or _cavaleiro_passou:
		return INF
	var distancia := (_joana.position.x - _cavaleiro.position.x) * -_lado_cavaleiro
	return maxf(_tempo_cavaleiro, 0.0) + maxf(distancia, 0.0) / (_regras.velocidade_cavaleiro + _joana.velocidade * _lado_cavaleiro)


## De que lado o cavaleiro vem: 1 = direita, -1 = esquerda, 0 = nenhum. Para o aviso na tela.
func lado_do_cavaleiro() -> float:
	return _lado_cavaleiro if _cavaleiro_vindo() and not _cavaleiro_passou else 0.0


func lancada_chega_em() -> float:
	return _tempo_lancada if _lanceiro != null else INF


func _physics_process(delta: float) -> void:
	if _regras == null:
		return
	var pode := ligado and _joana.ativa and _joana.viva()
	_avancar_flechas(delta, pode)
	_avancar_cavaleiro(delta, pode)
	_avancar_lancada(delta, pode)


func _avancar_flechas(delta: float, pode: bool) -> void:
	if _tempo_flechas <= 0.0:
		_espera_flechas -= delta
		if pode and _espera_flechas <= 0.0:
			_espera_flechas = _regras.intervalo_flechas * randf_range(0.8, 1.2)
			_tempo_flechas = _regras.aviso_flechas
			# Miram um pouco à frente de quem está galopando.
			_centro_flechas = _joana.position.x + _joana.velocidade * 0.5
			_faixa_flechas.position = Vector3(_centro_flechas, 0.03, 0)
			_faixa_flechas.visible = true
		return
	_tempo_flechas -= delta
	_pintar(_faixa_flechas, 0.25 + 0.5 * (1.0 - _tempo_flechas / _regras.aviso_flechas))
	var altura := _tempo_flechas / 0.45 * ALTURA_FLECHAS
	for flecha in _flechas:
		var lugar: Vector3 = flecha.get_meta("lugar")
		flecha.visible = _tempo_flechas < 0.45
		flecha.position = Vector3(_centro_flechas, 0.4, 0) + lugar + Vector3(altura * 0.6, altura, 0)
	if _tempo_flechas > 0.0:
		return
	_faixa_flechas.visible = false
	Impacto.som("golpe", -4.0)
	if absf(_joana.position.x - _centro_flechas) < _regras.metade_flechas + 0.3:
		_joana.receber_golpe(_regras.dano_flechas)
	for companhia in _companhias:
		companhia.receber_flechas(_centro_flechas, _regras.metade_flechas)
	_recolher_flechas()


func _recolher_flechas() -> void:
	await get_tree().create_timer(1.2).timeout
	if _tempo_flechas <= 0.0:
		for flecha in _flechas:
			flecha.visible = false


func _avancar_cavaleiro(delta: float, pode: bool) -> void:
	if not _cavaleiro_vindo():
		_espera_cavaleiro -= delta
		if pode and _espera_cavaleiro <= 0.0:
			_espera_cavaleiro = _regras.intervalo_cavaleiro * randf_range(0.8, 1.2)
			_tempo_cavaleiro = _regras.aviso_cavaleiro
			_cavaleiro_passou = false
			_lado_cavaleiro = 1.0
			_cavaleiro.position = Vector3(_joana.position.x + 19.0, 0, 0)
			_cavaleiro.rotation.y = PI
			_cavaleiro.velocidade = _regras.velocidade_cavaleiro
			_cavaleiro.process_mode = Node.PROCESS_MODE_INHERIT
			_cavaleiro.reset_physics_interpolation()
			_faixa_cavaleiro.visible = true
			Impacto.som("parry", -8.0)
		return
	_faixa_cavaleiro.position = Vector3(_cavaleiro.position.x - _lado_cavaleiro * 17.0, 0.05, 0)
	_pintar(_faixa_cavaleiro, 0.35 + 0.2 * sin(Time.get_ticks_msec() * 0.02))
	if _tempo_cavaleiro > 0.0:
		_tempo_cavaleiro -= delta
		return
	_cavaleiro.position.x -= _lado_cavaleiro * _regras.velocidade_cavaleiro * delta
	var distancia := (_cavaleiro.position.x - _joana.position.x) * _lado_cavaleiro
	if not _cavaleiro_passou and distancia < 1.7:
		if distancia > -0.8:
			if _joana.receber_golpe(_regras.dano_cavaleiro):
				_cavaleiro_passou = true
		else:
			_cavaleiro_passou = true
	if _cavaleiro_passou:
		_faixa_cavaleiro.visible = false
	if distancia < -24.0:
		_cavaleiro.process_mode = Node.PROCESS_MODE_DISABLED
		_cavaleiro.visible = false
		_faixa_cavaleiro.visible = false


func _cavaleiro_vindo() -> bool:
	return _cavaleiro.process_mode != Node.PROCESS_MODE_DISABLED


func _avancar_lancada(delta: float, pode: bool) -> void:
	if _lanceiro == null:
		_espera_lancada -= delta
		if not pode or _espera_lancada > 0.0:
			return
		for companhia in _companhias:
			# Só as faixas coladas no corredor alcançam Joana.
			if absf(companhia.faixa) > 3.2:
				continue
			var homem := companhia.ingles_perto(_joana.position.x, _regras.alcance_lancada)
			if homem != null:
				_lanceiro = homem
				_lanceiro.mira_joana = true
				_tempo_lancada = _regras.aviso_lancada
				_espera_lancada = _regras.intervalo_lancada * randf_range(0.8, 1.3)
				return
		return
	if _lanceiro.vida <= 0.0:
		_lanceiro = null
		return
	_tempo_lancada -= delta
	if _tempo_lancada > 0.0:
		return
	_lanceiro.golpe = 1.0
	_lanceiro.mira_joana = false
	if absf(_lanceiro.x - _joana.position.x) < _regras.alcance_lancada + 0.3:
		_joana.receber_golpe(_regras.dano_lancada)
	_lanceiro = null


func _criar_faixa(tamanho: Vector3) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malha.material = material
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.visible = false
	no.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(no)
	return no


func _pintar(faixa: MeshInstance3D, alfa: float) -> void:
	((faixa.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color(VERMELHO, alfa)


func _criar_flechas() -> void:
	var malha := BoxMesh.new()
	malha.size = Vector3(0.05, 1.0, 0.05)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.85, 0.7)
	malha.material = material
	for i in 26:
		var flecha := MeshInstance3D.new()
		flecha.mesh = malha
		flecha.rotation.z = -0.54
		flecha.visible = false
		flecha.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		flecha.set_meta("lugar", Vector3(
			randf_range(-1.0, 1.0) * _regras.metade_flechas, randf_range(-0.1, 0.2), randf_range(-1.7, 1.7)))
		add_child(flecha)
		_flechas.append(flecha)
