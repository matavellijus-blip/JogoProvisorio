extends Node
## Robô da cena em casa: assiste à cena inteira e confere as regras de direção do roteiro.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_casa.tscn

const LIMITE := 240.0
## Falas em que a voz vem de fora do quadro de propósito.
const VOZ_FORA_DO_QUADRO: Array[String] = ["recusa", "aprende"]

var _falhas := 0
var _cena: CenaCasa
var _tempo := 0.0
var _ditas: Array[String] = []
var _fala_atual := ""
var _tempo_na_fala := 0.0
var _visto_na_fala := 0.0
var _fora_do_quadro: Array[String] = []
var _quadros_juntos: Array[String] = []
var _cortes: Array[String] = []
var _posicao_camera := Vector3.INF
var _giro_camera := Quaternion.IDENTITY


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	_cena = (load("res://cenas/casa.tscn") as PackedScene).instantiate()
	add_child(_cena)
	_cena.falou.connect(_ao_falar)


func _process(delta: float) -> void:
	_tempo += delta
	if _cena.acabou or _tempo > LIMITE:
		_concluir()
		return
	_vigiar_quadro()
	_vigiar_cortes()
	if _cena.quem_fala != null:
		_tempo_na_fala += delta
		if _aparece(_cena.quem_fala):
			_visto_na_fala += delta


func _ao_falar(id: String) -> void:
	_fechar_fala()
	_ditas.append(id)
	_fala_atual = id
	print("%6.1f s  %s" % [_tempo, id])


func _fechar_fala() -> void:
	if _fala_atual != "" and _visto_na_fala < _tempo_na_fala * 0.6 and _fala_atual not in VOZ_FORA_DO_QUADRO:
		_fora_do_quadro.append(_fala_atual)
	_tempo_na_fala = 0.0
	_visto_na_fala = 0.0


func _aparece(quem: Boneco) -> bool:
	if not quem.is_visible_in_tree():
		return false
	var rosto := quem.posicao_do_rosto()
	for ponto: Vector3 in [rosto, rosto + Vector3(0, -0.45, 0), rosto + Vector3(0, -0.3, 0.2), rosto + Vector3(0, -0.3, -0.2)]:
		if _cena.camera.is_position_in_frustum(ponto):
			return true
	return false


func _vigiar_quadro() -> void:
	# No quintal o telhado esconde os pais.
	if _ditas.has("te_amo") and _cena.camera.position.x > 3.6:
		return
	if _aparece(_cena.raphael) and (_aparece(_cena.reginald) or _aparece(_cena.fatima)):
		_quadros_juntos.append("%.1f s" % _tempo)


func _vigiar_cortes() -> void:
	var posicao := _cena.camera.position
	var giro := _cena.camera.quaternion
	if _posicao_camera != Vector3.INF and (posicao.distance_to(_posicao_camera) > 1.0 or giro.angle_to(_giro_camera) > 0.35):
		_cortes.append("%.1f s, depois de %s" % [_tempo, _ditas.back()])
	_posicao_camera = posicao
	_giro_camera = giro


func _concluir() -> void:
	set_process(false)
	_fechar_fala()
	_conferir("cena chega ao fim", _cena.acabou, "%.1f s" % _tempo)
	_conferir("todas as falas, na ordem do roteiro", _ditas == FalasCasa.FALAS.keys(), "%d de %d" % [_ditas.size(), FalasCasa.FALAS.size()])
	_conferir("Raphael e os pais nunca no mesmo quadro", _quadros_juntos.is_empty(), "%d quadros juntos %s" % [_quadros_juntos.size(), _quadros_juntos.slice(0, 3)])
	_conferir("um único corte seco, depois do te amo", _cortes.size() == 1 and _ditas.back() == "te_amo" and _cortes[0].ends_with("te_amo"), str(_cortes))
	_conferir("quem fala aparece", _fora_do_quadro.is_empty(), str(_fora_do_quadro))
	var lugar := _cena.raphael.position
	_conferir("Raphael no último banco", lugar.distance_to(CenaCasa.VIDRO_DO_FUNDO) < 0.05 and _cena.raphael.sentado > 0.99, str(lugar))
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1
