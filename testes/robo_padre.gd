extends Node
## Robô da cena do padre: joga do jardim ao altar e confere as regras de direção do roteiro.
## Fica o tempo todo com o botão de andar apertado, então também prova que as cinemáticas o ignoram.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_padre.tscn

const LIMITE := 300.0
const ORDEM: Array[String] = [
	"arrepio", "parou", "escurece", "mao_no_ombro", "entrada", "bencao", "luz", "sentar", "levanta_os_olhos", "exploracao"]
## Do altar, a voz do padre continua mesmo quando a câmera mostra outra coisa.
const PRIMEIRA_FALA_DO_ALTAR := "bem_vindos"
const ALTAR_NO_QUADRO: Array[String] = ["bem_vindos", "exposicao", "meditem", "nao_toquem", "boa_conversa"]
const PENSAMENTO := "esconder"

var _falhas := 0
var _cena: CenaPadre
var _tempo := 0.0
var _ditas: Array[String] = []
var _momentos: Dictionary[String, float] = {}
var _fala_atual := ""
var _tempo_na_fala := 0.0
var _visto_na_fala := 0.0
var _fora_do_quadro: Array[String] = []
var _cortes: Array[String] = []
var _posicao_camera := Vector3.INF
var _giro_camera := Quaternion.IDENTITY
var _padre_antes := Vector3.INF
var _saltos_do_padre: Array[String] = []
var _longe_do_padre := 0.0
var _espera_na_nave := 0.0
var _x_no_fim_da_conversa := 0.0
var _tempo_de_luz := 0.0
var _luz_tapada := 0.0
var _titulo_com_luz := false
var _mao_no_ombro := INF
var _mao_na_cabeca := INF
var _sentou := false
var _padre_no_altar := false
var _fora_da_turma := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	await _assistir_tudo()
	await _parar_na_nave()
	await _comecar_em_cada_parte()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _abrir(parte: CenaPadre.Parte) -> void:
	CenaPadre.comecar_em = parte
	_cena = (load("res://cenas/padre.tscn") as PackedScene).instantiate()
	add_child(_cena)


func _fechar() -> void:
	Input.action_release("cima")
	_cena.queue_free()
	await get_tree().process_frame


func _assistir_tudo() -> void:
	_abrir(CenaPadre.Parte.JARDIM)
	_cena.falou.connect(_ao_falar)
	_cena.marcou.connect(_ao_marcar)
	Input.action_press("cima")
	while not _cena.acabou and _tempo < LIMITE:
		await get_tree().process_frame
		_vigiar(get_process_delta_time())
	_concluir()
	var antes := _cena.raphael.global_position
	_cena.raphael.apontar(0, 0)
	await _esperar(1.0)
	_conferir("jogador livre no fim", antes.distance_to(_cena.raphael.global_position) > 1.0, "")
	await _fechar()


func _vigiar(delta: float) -> void:
	_tempo += delta
	_vigiar_cortes()
	_vigiar_padre(delta)
	if _cena.quem_fala != null:
		_tempo_na_fala += delta
		if _aparece(_cena.quem_fala.posicao_do_rosto()):
			_visto_na_fala += delta
	if _cena.luz_na_testa:
		_tempo_de_luz += delta
		_titulo_com_luz = _titulo_com_luz or (_cena.get_node("Tela/Titulo") as Label).modulate.a > 0.5
		if _testa_tapada():
			_luz_tapada += delta
	_sentou = _sentou or _cena.raphael.corpo.sentado > 0.99 and _cena.raphael.global_position.distance_to(CenaPadre.ASSENTO) < 0.1


func _vigiar_cortes() -> void:
	var posicao := _cena.camera.global_position
	var giro := _cena.camera.global_basis.get_rotation_quaternion()
	if _posicao_camera != Vector3.INF and (posicao.distance_to(_posicao_camera) > 0.4 or giro.angle_to(_giro_camera) > 0.1):
		_cortes.append("%.1f s, depois de %s" % [_tempo, _momentos.keys().back()])
	_posicao_camera = posicao
	_giro_camera = giro


func _vigiar_padre(delta: float) -> void:
	var onde := _cena.padre.global_position
	if _padre_antes != Vector3.INF and onde.distance_to(_padre_antes) > 0.5:
		if _aparece(onde + Vector3.UP) or _aparece(_padre_antes + Vector3.UP):
			_saltos_do_padre.append("%.1f s" % _tempo)
	_padre_antes = onde
	if _cena.parte == CenaPadre.Parte.NAVE and _cena.raphael.no_controle:
		var perto := Vector2(onde.x - _cena.raphael.global_position.x, onde.z - _cena.raphael.global_position.z).length()
		_longe_do_padre = maxf(_longe_do_padre, perto)
		if _cena.quem_fala != null:
			_x_no_fim_da_conversa = _cena.raphael.global_position.x
		if _cena.raphael.velocity.length() < 0.3:
			_espera_na_nave += delta


func _testa_tapada() -> bool:
	var testa := _cena.raphael.corpo.posicao_do_rosto()
	var rumo := _cena.ceu.rumo_do_sol()
	var vidro := testa + rumo * ((13.0 - testa.z) / rumo.z)
	# O vidro tem colisão, mas não faz sombra: a conta para antes dele e recomeça do lado de fora.
	var espaco := _cena.get_world_3d().direct_space_state
	var dentro := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(testa + rumo * 0.4, vidro - rumo * 0.7, 1))
	var fora := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(vidro + rumo * 0.7, vidro + rumo * 200.0, 1))
	return not dentro.is_empty() or not fora.is_empty()


func _aparece(ponto: Vector3) -> bool:
	return _cena.camera.is_position_in_frustum(ponto)


func _ao_falar(id: String) -> void:
	_fechar_fala()
	_ditas.append(id)
	if id in ALTAR_NO_QUADRO and not _aparece(_cena.padre.posicao_do_rosto()):
		_fora_do_quadro.append(id)
	_fala_atual = id
	print("%6.1f s  x %6.1f  %s" % [_tempo, _cena.raphael.global_position.x, id])


func _fechar_fala() -> void:
	# Na conversa com foto, quem fala aparece na faixa, e o jogador olha para onde quiser.
	var na_faixa := _cena.parte == CenaPadre.Parte.NAVE or _fala_atual == "nao_acredito"
	if _fala_atual != "" and not na_faixa and not _ditas.has(PRIMEIRA_FALA_DO_ALTAR) and _fala_atual != PENSAMENTO:
		if _visto_na_fala < _tempo_na_fala * 0.8:
			_fora_do_quadro.append(_fala_atual)
	_tempo_na_fala = 0.0
	_visto_na_fala = 0.0


func _ao_marcar(momento: String) -> void:
	_momentos[momento] = _tempo
	print("%6.1f s  [%s]" % [_tempo, momento])
	match momento:
		"levanta_os_olhos":
			_padre_no_altar = _cena.padre.global_position.distance_to(CenaPadre.PADRE_NO_ALTAR) < 0.1
		"mao_no_ombro":
			_mao_no_ombro = _cena.padre.posicao_da_mao().distance_to(_cena.raphael.corpo.posicao_do_ombro(true))
		"luz":
			_mao_na_cabeca = _cena.padre.posicao_da_mao().distance_to(_cena.raphael.corpo.posicao_do_rosto() + Vector3.UP * 0.15)
		"sentar":
			for quem in _cena._turma:
				if quem.sentado < 0.99 or quem.position.x < 49.0:
					_fora_da_turma += 1


func _concluir() -> void:
	_fechar_fala()
	_conferir("cena chega ao fim", _cena.acabou, "%.1f s" % _tempo)
	_conferir("momentos na ordem do roteiro", _momentos.keys() == ORDEM, str(_momentos.keys()))
	_conferir("todas as falas, na ordem do roteiro", _ditas == FalasPadre.FALAS.keys(), "%d de %d" % [_ditas.size(), FalasPadre.FALAS.size()])
	_conferir("nenhum corte seco", _cortes.is_empty(), "%d %s" % [_cortes.size(), _cortes.slice(0, 4)])
	_conferir("quem fala aparece", _fora_do_quadro.is_empty(), str(_fora_do_quadro))
	_conferir("mão no ombro esquerdo", _mao_no_ombro < 0.12, "a %.2f m" % _mao_no_ombro)
	_conferir("mão na cabeça durante a bênção", _mao_na_cabeca < 0.14, "a %.2f m" % _mao_na_cabeca)
	_conferir("padre ao lado na nave", _longe_do_padre < 1.7, "no máximo a %.1f m" % _longe_do_padre)
	_conferir("conversa acaba perto do banco, sem espera", _x_no_fim_da_conversa > 33.0 and _espera_na_nave < 1.5,
		"em x %.1f, %.1f s parado" % [_x_no_fim_da_conversa, _espera_na_nave])
	_conferir("luz na testa por um segundo", absf(_tempo_de_luz - 1.0) < 0.1, "%.2f s" % _tempo_de_luz)
	_conferir("nada entre a testa e o vitral", _luz_tapada == 0.0, "%.2f s tapada" % _luz_tapada)
	_conferir("título junto com a luz", _titulo_com_luz, "")
	_conferir("ninguém vê o padre pular para o altar", _saltos_do_padre.is_empty(), str(_saltos_do_padre))
	_conferir("padre no altar durante a acolhida", _padre_no_altar, "")
	_conferir("turma sentada antes de Raphael", _fora_da_turma == 0, "%d em pé" % _fora_da_turma)
	_conferir("Raphael no banco dele", _sentou, "")


## Um jogador que para no meio da nave: a conversa termina, e a cena espera por ele sem travar.
func _parar_na_nave() -> void:
	_abrir(CenaPadre.Parte.NAVE)
	Input.action_press("cima")
	while _cena.raphael.global_position.x < 12.0:
		await get_tree().process_frame
	Input.action_release("cima")
	await _esperar(50.0)
	_conferir("a cena espera quem para na nave", _cena.parte == CenaPadre.Parte.NAVE and _cena.raphael.no_controle, "")
	Input.action_press("cima")
	var espera := 0.0
	while _cena.parte == CenaPadre.Parte.NAVE and espera < 40.0:
		await get_tree().process_frame
		espera += get_process_delta_time()
	_conferir("e continua quando ele volta a andar", _cena.parte == CenaPadre.Parte.BENCAO, "%.0f s até o banco" % espera)
	await _fechar()


func _comecar_em_cada_parte() -> void:
	for parte: CenaPadre.Parte in [CenaPadre.Parte.NAVE, CenaPadre.Parte.BENCAO, CenaPadre.Parte.EXPLORACAO]:
		_abrir(parte)
		await _esperar(2.0)
		_conferir("começar na parte %d" % parte, _cena.parte == parte and _cena.raphael.global_position.y > -0.2, str(_cena.raphael.global_position))
		_cena.pular()
		_conferir("pular leva à seguinte", CenaPadre.comecar_em == mini(parte + 1, CenaPadre.Parte.EXPLORACAO) or parte == CenaPadre.Parte.EXPLORACAO, "")
		await _fechar()


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1
