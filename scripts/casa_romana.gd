@tool
class_name CasaRomana
extends Node3D
## O cenário modelado das duas casas da fase: a de Nicóstrato (cenas/casa_romana.tscn) e a do prefeito Cromácio
## (cenas/casa_de_cromacio.tscn). As medidas e a colisão são de casa_de_nicostrato.gd e casa_de_cromacio.gd; os modelos,
## de ferramentas/construir_casa_romana.py e construir_casa_do_prefeito.py. As peças ficam soltas, para mudar no editor.

## Vistos só ao longe, ou tão perto de uma chama que a sombra cobriria a parede.
const SEM_SOMBRA: Array[String] = ["Rua/PedrasDaRua", "Rua/CalcadasDaRua", "Rua/Terra", "Rua/AoLonge", "Moveis/Palha", "Moveis/Candeeiro"]
const LONGE := 26.0
const NA_RUA := 45.0

## Outras peças da rua que não precisam fazer sombra, nem aparecer quando se está no fundo da casa.
@export var so_da_rua: PackedStringArray = []


func _ready() -> void:
	Mercado.gastar(self)
	for nome in SEM_SOMBRA + Array(so_da_rua):
		if not has_node(nome):
			continue
		for peca: GeometryInstance3D in get_node(nome).find_children("*", "GeometryInstance3D", true, false):
			peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if nome in so_da_rua:
				peca.visibility_range_end = NA_RUA
	for grupo: Node in [$Moveis, $Enfeites]:
		for peca: GeometryInstance3D in grupo.find_children("*", "GeometryInstance3D", true, false):
			if (peca.global_transform * peca.get_aabb()).get_longest_axis_size() < 0.6:
				peca.visibility_range_end = LONGE
