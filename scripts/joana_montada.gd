class_name JoanaMontada
extends Node3D
## Joana a cavalo, com o estandarte. Não ataca ninguém: cavalga, desvia e ergue o estandarte.

signal estandarte_erguido(bencao: Bencao)
signal cavalaria_chamada
signal ferida
signal caiu

enum Bencao { VIDA, DEFESA, DANO }

const ACOES: Dictionary[Bencao, String] = {
	Bencao.VIDA: "estandarte_vida",
	Bencao.DEFESA: "estandarte_defesa",
	Bencao.DANO: "estandarte_dano",
}
## Recarga curta de quem foi atingida antes de terminar de erguer o estandarte.
const RECARGA_INTERROMPIDA := 2.0

var regras: RegrasBatalha
var vida := 100.0
var velocidade := 0.0
var direcao := 1.0
## Falso antes da batalha e depois do fim.
var ativa := false
## Segundos que faltam para cada bênção voltar.
var recargas: Dictionary[Bencao, float] = {Bencao.VIDA: 0.0, Bencao.DEFESA: 0.0, Bencao.DANO: 0.0}
var recarga_cavalaria := 0.0

var _erguendo := false
var _bencao := Bencao.VIDA
var _tempo_erguer := 0.0
var _tempo_esquiva := 0.0
var _recarga_esquiva := 0.0
var _lado_esquiva := 1.0
var _protegida := 0.0
var _fase_casco := 0.0

@onready var _montaria: Montaria = $Montaria


func preparar(novas_regras: RegrasBatalha) -> void:
	regras = novas_regras
	vida = regras.vida


func viva() -> bool:
	return vida > 0.0


func esquivando() -> bool:
	return _tempo_esquiva > 0.0


func erguendo() -> bool:
	return _erguendo


func recarga_total(bencao: Bencao) -> float:
	match bencao:
		Bencao.VIDA:
			return regras.recarga_vida
		Bencao.DEFESA:
			return regras.recarga_defesa
		_:
			return regras.recarga_dano


func _unhandled_input(evento: InputEvent) -> void:
	if not ativa or not viva():
		return
	if evento.is_action_pressed("esquivar"):
		_esquivar()
	elif evento.is_action_pressed("chamar_cavalaria"):
		if recarga_cavalaria <= 0.0:
			recarga_cavalaria = regras.recarga_cavalaria
			cavalaria_chamada.emit()
	else:
		for bencao in ACOES:
			if evento.is_action_pressed(ACOES[bencao]):
				_erguer(bencao)


func _physics_process(delta: float) -> void:
	if regras == null:
		return
	for bencao in recargas:
		recargas[bencao] = maxf(recargas[bencao] - delta, 0.0)
	recarga_cavalaria = maxf(recarga_cavalaria - delta, 0.0)
	_recarga_esquiva = maxf(_recarga_esquiva - delta, 0.0)
	_protegida = maxf(_protegida - delta, 0.0)
	_avancar_estandarte(delta)
	_mover(delta)
	_montaria.velocidade = velocidade
	_montaria.erguido = move_toward(_montaria.erguido, 1.0 if _erguendo else 0.0, 4.0 * delta)
	_montaria.piscar = _protegida > 0.0 and viva()
	if not viva():
		_montaria.queda = move_toward(_montaria.queda, 1.0, 1.8 * delta)


## Devolve verdadeiro se o golpe pegou.
func receber_golpe(dano: float) -> bool:
	if not ativa or not viva() or esquivando() or _protegida > 0.0:
		return false
	vida = maxf(vida - dano, 0.0)
	_protegida = 0.9
	velocidade *= 0.4
	if _erguendo:
		_erguendo = false
		recargas[_bencao] = RECARGA_INTERROMPIDA
	Impacto.som("acerto")
	Impacto.tremer(0.25)
	Impacto.espirrar(global_position + Vector3(0, 1.9, 0.2), Impacto.SANGUE, 14, -direcao)
	Impacto.congelar(0.06)
	ferida.emit()
	if not viva():
		caiu.emit()
	return true


func curar(valor: float) -> void:
	vida = minf(vida + valor, regras.vida)


func _erguer(bencao: Bencao) -> void:
	if _erguendo or esquivando() or recargas[bencao] > 0.0:
		return
	_erguendo = true
	_bencao = bencao
	_tempo_erguer = regras.tempo_erguer


func _avancar_estandarte(delta: float) -> void:
	if not _erguendo:
		return
	_tempo_erguer -= delta
	if _tempo_erguer <= 0.0:
		_erguendo = false
		for bencao in recargas:
			recargas[bencao] = maxf(recargas[bencao], regras.recarga_comum)
		recargas[_bencao] = recarga_total(_bencao)
		estandarte_erguido.emit(_bencao)


## O cavalo dá um passo para o lado, para o fundo ou para a frente da tela, e volta.
func _esquivar() -> void:
	if _recarga_esquiva > 0.0 or _erguendo:
		return
	_tempo_esquiva = regras.duracao_esquiva
	_recarga_esquiva = regras.recarga_esquiva
	_lado_esquiva = -_lado_esquiva
	Impacto.som("golpe", -10.0)


func _mover(delta: float) -> void:
	var vontade := Input.get_axis("esquerda", "direita") if ativa and viva() else 0.0
	var alvo := vontade * regras.galope * (0.35 if _erguendo else 1.0)
	var freando := absf(alvo) < absf(velocidade) or alvo * velocidade < 0.0
	velocidade = move_toward(velocidade, alvo, (regras.freada if freando else regras.arranque) * delta)
	if absf(vontade) > 0.2:
		direcao = signf(vontade)
	var limite := regras.meio_campo + 8.0
	position.x = clampf(position.x + velocidade * delta, -limite, limite)
	if absf(position.x) >= limite:
		velocidade = 0.0

	_tempo_esquiva = maxf(_tempo_esquiva - delta, 0.0)
	var parte := 1.0 - _tempo_esquiva / regras.duracao_esquiva
	position.z = sin(parte * PI) * _lado_esquiva if esquivando() else 0.0
	_montaria.rotation.y = lerp_angle(_montaria.rotation.y, 0.0 if direcao > 0.0 else PI, minf(11.0 * delta, 1.0))

	var antes := _fase_casco
	_fase_casco += absf(velocidade) * delta
	if floorf(antes / 1.7) != floorf(_fase_casco / 1.7):
		Impacto.som("passo", -9.0)
