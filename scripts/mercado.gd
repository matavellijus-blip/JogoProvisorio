@tool
class_name Mercado
extends Node3D
## Rua de mercado da Roma antiga: onde fica cada coisa e os materiais gastos das casas.
## As peças ficam soltas em cenas/rua_do_mercado.tscn, para mudar no editor. Os modelos saem de
## ferramentas/construir_mercado.py.
## x cresce para a direita da tela, z cresce para a câmera, e o santo anda em z = 0.
## Medidas conferidas: lojas de Óstia (vão largo, tábuas verticais, jirau) e fontes de Pompeia
## (tanque de lajes, com um bloco de pé e a bica). As fontes estão no roteiro da fase.

const ESQUERDA := -16.0
const DIREITA := 72.0
## Onde começa a parede dos prédios.
const FACHADA := -5.0
const ALTURA_DA_GALERIA := 3.3
const X_DO_DEPOSITO := 23.6
const X_DO_BANCO_DO_VELHO := 26.4
const X_DA_CARROCA := 30.2
const X_DO_BANCO_DA_MULHER := 37.0
const FONTE := Vector3(47.4, 0, -1.6)

## Portas por onde o povo entra e sai.
const PORTAS: Array[float] = [4.2, 12.3, 28.4, 38.4, 49.3, 56.0]

## Onde estão os materiais finais. Um nome que não aparece em nenhuma pasta fica como veio do modelo.
const PASTAS: Array[String] = [
	"res://arte/materiais/mercado/%s.tres", "res://arte/materiais/quartel/%s.tres", "res://arte/materiais/casa_romana/%s.tres",
	"res://arte/materiais/casa_do_prefeito/%s.tres", "res://arte/materiais/roma/%s.tres",
]

## Cor de cada toldo e das listras dele; a última medida é a largura da listra, em metros.
const TOLDOS: Dictionary[StringName, Array] = {
	&"ToldoDaVerdura": [Color(0.6, 0.53, 0.4), Color(0.3, 0.33, 0.2, 0.28)],
	&"ToldoDaPadaria": [Color(0.62, 0.55, 0.43), Color(0.46, 0.15, 0.1, 0.3)],
	&"ToldoDoOleiro": [Color(0.52, 0.36, 0.2), Color(0.52, 0.36, 0.2, 0.0)],
}

## Reboco e barra do térreo de cada prédio, para a rua não repetir a mesma parede.
const TERREOS: Dictionary[StringName, Dictionary] = {
	&"Predio1": {"tijolo_velho": "reboco_rosado", "vermelho": "barra_escura"},
	&"Predio3": {"vermelho": "barra_ocre"},
	&"Predio4": {"tijolo_velho": "reboco_claro"},
	&"Predio6": {"tijolo_velho": "reboco_rosado", "vermelho": "barra_escura"},
	&"Predio7": {"tijolo_velho": "reboco_claro"},
	&"Predio9": {"tijolo_velho": "reboco_ocre", "vermelho": "barra_escura"},
}
## Daqui para trás a câmera já está dentro da rua e pode ver o outro lado dela.
const Z_DO_OUTRO_LADO := 6.6

static var _prontos: Dictionary[String, Material] = {}


func _ready() -> void:
	for nome in TERREOS:
		for lado: Node in [$Predios, $DoOutroLado]:
			gastar(lado.get_node(NodePath(nome)), TERREOS[nome])
	gastar(self)
	# A sombra deles esconderia do sol a rua que a câmera de lado mostra acesa.
	_sem_sombra($DoOutroLado)
	# Estes não têm nada atrás ou embaixo que receba a sombra deles.
	for nome: String in ["Chaos", "LaDeFora", "Predios/AoLonge", "Predios/FimEsquerdo", "Predios/FimDireito"]:
		_sem_sombra(get_node(nome))
	_aliviar()
	set_process(not Engine.is_editor_hint())
	for nome in TOLDOS:
		for pano: GeometryInstance3D in find_child(nome).find_children("*", "MeshInstance3D", true, false):
			pano.set_instance_shader_parameter("tinta", TOLDOS[nome][0])
			pano.set_instance_shader_parameter("listra", TOLDOS[nome][1])


func _sem_sombra(raiz: Node) -> void:
	for peca: GeometryInstance3D in raiz.find_children("*", "GeometryInstance3D", true, false):
		peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## O que é pequeno não projeta sombra própria nem é desenhado de longe: são centenas de peças.
func _aliviar() -> void:
	for grupo: Node in [$Mercadorias, $Enfeites, $Fonte, $Galeria]:
		for peca: GeometryInstance3D in grupo.find_children("*", "GeometryInstance3D", true, false):
			var tamanho := (peca.global_transform * peca.get_aabb()).get_longest_axis_size()
			if tamanho > 1.6:
				continue
			peca.visibility_range_end = 26.0 if tamanho < 0.6 else 42.0
			if tamanho < 0.45 or peca is MultiMeshInstance3D:
				peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Os prédios da frente só aparecem para as câmeras que estão dentro da rua; a de lado olha de fora.
func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	$DoOutroLado.visible = camera != null and camera.global_position.z < Z_DO_OUTRO_LADO


## Troca os materiais dos modelos pelos do jogo, com manchas, poeira e reboco caído.
static func gastar(raiz: Node, trocas := {}) -> void:
	for peca: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		if peca.mesh == null:
			continue
		for i in peca.mesh.get_surface_count():
			var dela := peca.mesh.surface_get_material(i)
			if dela == null or peca.get_surface_override_material(i) != null:
				continue
			var nova := material(trocas.get(dela.resource_name, dela.resource_name))
			if nova != null:
				peca.set_surface_override_material(i, nova)


static func material(nome: String) -> Material:
	if not _prontos.has(nome):
		_prontos[nome] = null
		for pasta in PASTAS:
			if nome != "" and ResourceLoader.exists(pasta % nome):
				_prontos[nome] = load(pasta % nome)
				break
	return _prontos[nome]
