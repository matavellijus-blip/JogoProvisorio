class_name CeuDoJardim
extends Node3D
## O céu acompanha Raphael: aberto na chegada, fechado e com névoa quando ele pensa em fugir,
## e o sol de volta na bênção. "escuro" e "nevoa" vão de 0 a 1 e podem ser animados.

const CEU_ABERTO: Array[Color] = [Color(0.27, 0.47, 0.78), Color(0.74, 0.83, 0.92)]
const CEU_NUBLADO: Array[Color] = [Color(0.4, 0.44, 0.5), Color(0.6, 0.63, 0.67)]
const CEU_ESCURO: Array[Color] = [Color(0.15, 0.17, 0.21), Color(0.33, 0.35, 0.39)]
const NUVEM_CLARA := Color(0.97, 0.98, 1)
const NUVEM_ESCURA := Color(0.24, 0.26, 0.3)
## A chegada tem o sol a leste, atrás da torre. A bênção precisa dele ao sul, no vitral.
const SOL_AO_SUL := Vector3(-27, 0, 0)
## Até aqui, "escuro" só fecha as nuvens, e o sol some. Daqui em diante, anoitece.
const NUBLADO := 0.6
const SOL_DA_CHEGADA := 0.55
const SOL_NO_VITRAL := 0.42
## Luz difusa do céu fechado, que dá forma às paredes quando não há sol.
const PREENCHIMENTO := 0.24
const NEVOA_MAXIMA := 0.12
## Janelas altas da nave, por onde o sol entra em faixas.
const JANELAS_ALTAS: Array[float] = [17, 23, 29, 35, 41, 47, 53, 59, 65]

@export var escuro := 0.0:
	set(valor):
		escuro = valor
		if is_node_ready():
			_pintar()
@export var nevoa := 0.0:
	set(valor):
		nevoa = valor
		if is_node_ready():
			_pintar()
## Força das faixas de luz dentro da nave.
@export var faixas := 0.0:
	set(valor):
		faixas = valor
		if is_node_ready():
			_pintar()

var _ao_sul := false
var _luz := StandardMaterial3D.new()
var _escalas: Array[Vector3] = []

@onready var _mundo: Environment = ($Ambiente as WorldEnvironment).environment
@onready var _sol: DirectionalLight3D = $Sol
@onready var _preenchimento: DirectionalLight3D = $Preenchimento
@onready var _nuvens: Node3D = $Nuvens


func _ready() -> void:
	for nuvem: Node3D in _nuvens.get_children():
		_escalas.append(nuvem.scale)
	_criar_faixas()
	_pintar()


func mudar(propriedade: String, valor: float, duracao: float) -> void:
	var mudanca := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	mudanca.tween_property(self, propriedade, valor, duracao)
	await mudanca.finished


## Só pode ser chamado com as nuvens fechadas, para a mudança não aparecer.
func levar_sol_para_o_sul(duracao := 0.01) -> void:
	_sol.rotation_degrees = SOL_AO_SUL
	_sol.directional_shadow_pancake_size = 20.0
	_mundo.ssao_enabled = true
	_ao_sul = true
	create_tween().tween_property(_preenchimento, "light_energy", PREENCHIMENTO, duracao)


## Direção de onde a luz vem.
func rumo_do_sol() -> Vector3:
	return _sol.global_basis.z


func _pintar() -> void:
	var ceu := _mundo.sky.sky_material as ProceduralSkyMaterial
	ceu.sky_top_color = _cor_do_ceu(0)
	ceu.sky_horizon_color = _cor_do_ceu(1)
	ceu.ground_horizon_color = Color(0.6, 0.6, 0.6).lerp(CEU_ESCURO[1], escuro)
	_mundo.ambient_light_energy = lerpf(0.4, 0.3, minf(escuro / NUBLADO, 1.0))
	_sol.light_energy = lerpf(SOL_NO_VITRAL if _ao_sul else SOL_DA_CHEGADA, 0.0, minf(escuro / NUBLADO, 1.0))
	_mundo.fog_enabled = nevoa > 0.001
	_mundo.fog_density = NEVOA_MAXIMA * nevoa * nevoa
	_mundo.fog_sky_affect = nevoa
	_luz.albedo_color = Color(1, 0.88, 0.6, 0.032 * faixas)
	for i in _nuvens.get_child_count():
		var nuvem := _nuvens.get_child(i) as MeshInstance3D
		nuvem.scale = _escalas[i] * lerpf(1.0, 2.4, escuro)
		if i == 0:
			var material := (nuvem.mesh as SphereMesh).material as StandardMaterial3D
			material.albedo_color = NUVEM_CLARA.lerp(NUVEM_ESCURA, escuro)


func _cor_do_ceu(qual: int) -> Color:
	if escuro < NUBLADO:
		return CEU_ABERTO[qual].lerp(CEU_NUBLADO[qual], escuro / NUBLADO)
	return CEU_NUBLADO[qual].lerp(CEU_ESCURO[qual], (escuro - NUBLADO) / (1.0 - NUBLADO))


func _criar_faixas() -> void:
	_luz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_luz.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_luz.cull_mode = BaseMaterial3D.CULL_DISABLED
	_luz.disable_fog = true
	for x in JANELAS_ALTAS:
		_criar_faixa(Vector3(x, 20.2, 7), Vector3(2.2, 5.6, 15.0))
	for x: float in [29, 35, Catedral.BANCO.x, 47, 59]:
		_criar_faixa(Vector3(x, 7.7, 13), Vector3(2.2 if x != Catedral.BANCO.x else 3.6, 3.2, 14.0))


## Uma faixa de luz que sai do meio de uma janela e desce na direção contrária à do sol.
func _criar_faixa(janela: Vector3, tamanho: Vector3) -> void:
	var forma := BoxMesh.new()
	forma.size = tamanho
	forma.material = _luz
	var faixa := MeshInstance3D.new()
	faixa.mesh = forma
	faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	faixa.rotation_degrees = SOL_AO_SUL
	faixa.position = janela - Basis.from_euler(faixa.rotation).z * tamanho.z / 2.0
	add_child(faixa)
