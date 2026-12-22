extends Node
## Robô da viagem de ônibus: assiste à cena inteira e confere as regras de direção do roteiro.
## Rodar: godot --headless --fixed-fps 60 res://testes/robo_viagem.tscn

const LIMITE := 180.0
const ORDEM: Array[String] = ["janela", "celular", "virou", "parou", "ultimo_colega", "catequista_segue", "raphael_aparece", "raphael_desceu", "ombro"]
## Alto da torre e porta principal, que precisam aparecer no último quadro.
const TORRE := Vector3(5.5, 64, -18.5)
const PORTA := Vector3(0, 3, 0)

var _falhas := 0
var _cena: Viagem
var _tempo := 0.0
var _momentos: Dictionary[String, float] = {}
var _saidas: Dictionary[String, float] = {}
var _cortes: Array[String] = []
var _posicao_camera := Vector3.INF
var _giro_camera := Quaternion.IDENTITY
var _rosto_na_janela := false
var _celular_no_quadro := false
var _sol_no_rosto := 0.0
var _sombra_ao_parar := false
var _porta_ocupada := 0.0
var _falou := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	_cena = (load("res://cenas/viagem.tscn") as PackedScene).instantiate()
	add_child(_cena)
	_cena.marcou.connect(_ao_marcar)


func _process(delta: float) -> void:
	_tempo += delta
	if _cena.acabou or _tempo > LIMITE:
		_concluir()
		return
	_vigiar_cortes()
	_falou = _falou or _cena.raphael.falando
	if _momentos.has("virou") and not _momentos.has("parou") and not _na_sombra():
		_sol_no_rosto += delta
	for quem: Boneco in _cena.colegas + [_cena.catequista, _cena.raphael]:
		if quem.get_parent() == _cena and not _saidas.has(quem.name):
			_saidas[quem.name] = _tempo
	if _momentos.has("ultimo_colega") and _tempo < _momentos["ultimo_colega"] + Viagem.PORTA_VAZIA:
		var vao := _cena.onibus.to_global(Onibus.VAO_DA_PORTA)
		if _cena.raphael.global_position.distance_to(vao) < 1.5:
			_porta_ocupada += delta


func _ao_marcar(momento: String) -> void:
	_momentos[momento] = _tempo
	print("%6.1f s  %s" % [_tempo, momento])
	match momento:
		"janela":
			_rosto_na_janela = _cena.camera.is_position_in_frustum(_cena.raphael.posicao_do_rosto())
		"virou":
			_celular_no_quadro = _cena.camera.is_position_in_frustum(_cena.celular.global_position)
		"parou":
			_sombra_ao_parar = _na_sombra()


## Há alguma parede da catedral entre o rosto de Raphael e o sol?
func _na_sombra() -> bool:
	var rosto := _cena.raphael.posicao_do_rosto()
	var ate_o_sol: Vector3 = (_cena.get_node("Sol") as Node3D).global_basis.z
	var raio := PhysicsRayQueryParameters3D.create(rosto, rosto + ate_o_sol * 250.0)
	return not _cena.get_world_3d().direct_space_state.intersect_ray(raio).is_empty()


func _vigiar_cortes() -> void:
	var posicao := _cena.camera.global_position
	var giro := _cena.camera.global_basis.get_rotation_quaternion()
	if _posicao_camera != Vector3.INF and (posicao.distance_to(_posicao_camera) > 1.0 or giro.angle_to(_giro_camera) > 0.15):
		_cortes.append("%.1f s" % _tempo)
	_posicao_camera = posicao
	_giro_camera = giro


func _concluir() -> void:
	set_process(false)
	_conferir("cena chega ao fim", _cena.acabou, "%.1f s" % _tempo)
	_conferir("momentos na ordem do roteiro", _momentos.keys() == ORDEM, str(_momentos.keys()))
	_conferir("nenhum corte seco", _cortes.is_empty(), str(_cortes.slice(0, 3)))
	_conferir("Raphael não diz nada", not _falou, "")
	_conferir("rosto dele na janela do fundo", _rosto_na_janela, "")
	_conferir("celular no quadro e virado para baixo", _celular_no_quadro and _cena.celular.virado, "")
	_conferir("sol no rosto e depois a sombra da torre", _sol_no_rosto > 2.0 and _sombra_ao_parar, "%.1f s de sol antes" % _sol_no_rosto)
	_conferir("todos descem", _saidas.size() == _cena.colegas.size() + 2, "%d pessoas" % _saidas.size())
	_conferir("a catequista desce primeiro e Raphael por último", _saidas.keys().front() == "Catequista" and _saidas.keys().back() == "Raphael", "")
	if _momentos.size() == ORDEM.size():
		var vazia := _momentos["catequista_segue"] - _momentos["ultimo_colega"]
		var mais := _momentos["raphael_aparece"] - _momentos["catequista_segue"]
		_conferir("porta vazia por 5 s, e mais 3 s", absf(vazia - 5.0) < 0.2 and absf(mais - 3.0) < 0.2 and _porta_ocupada == 0.0, "%.1f s e %.1f s" % [vazia, mais])
		var na_porta := _momentos["raphael_desceu"] - _momentos["raphael_aparece"]
		_conferir("Raphael para na porta antes de descer", na_porta > 1.0, "%.1f s" % na_porta)
	_conferir_ombro()
	print("RESULTADO: ", "OK" if _falhas == 0 else "%d falha(s)" % _falhas)
	get_tree().quit(_falhas)


## O último quadro é a câmera de ombro do jogo, para a próxima cena continuar dali sem corte.
func _conferir_ombro() -> void:
	var raphael := _cena.raphael
	var camera := raphael.to_local(_cena.camera.global_position)
	_conferir("câmera no ombro direito", camera.x > 0.3 and camera.z > 1.5 and camera.z < 2.6, str(camera))
	_conferir("Raphael no começo do passeio", raphael.global_position.distance_to(Viagem.COMECO_DO_PASSEIO) < 0.05, str(raphael.global_position))
	var no_quadro := _cena.camera.is_position_in_frustum(TORRE) and _cena.camera.is_position_in_frustum(PORTA)
	_conferir("a catedral inteira no quadro", no_quadro and _cena.camera.is_position_in_frustum(raphael.posicao_do_rosto()), "")


func _conferir(nome: String, certo: bool, detalhe: String) -> void:
	print("[%s] %s: %s" % ["ok" if certo else "FALHA", nome, detalhe])
	if not certo:
		_falhas += 1
