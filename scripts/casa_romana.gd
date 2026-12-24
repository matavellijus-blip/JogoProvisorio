@tool
class_name CasaRomana
extends Node3D
## O cenário modelado da casa de Nicóstrato. As medidas e a colisão são de casa_de_nicostrato.gd; os modelos, de
## ferramentas/construir_casa_romana.py. As peças ficam soltas em cenas/casa_romana.tscn, para mudar no editor.

## Vistos só ao longe, ou tão perto de uma chama que a sombra cobriria a parede.
const SEM_SOMBRA: Array[String] = ["Rua/PedrasDaRua", "Rua/CalcadasDaRua", "Rua/Terra", "Rua/AoLonge", "Moveis/Palha", "Moveis/Candeeiro"]
const LONGE := 26.0


func _ready() -> void:
	Mercado.gastar(self)
	for nome in SEM_SOMBRA:
		for peca: GeometryInstance3D in get_node(nome).find_children("*", "GeometryInstance3D", true, false):
			peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for grupo: Node in [$Moveis, $Enfeites]:
		for peca: GeometryInstance3D in grupo.find_children("*", "GeometryInstance3D", true, false):
			if (peca.global_transform * peca.get_aabb()).get_longest_axis_size() < 0.6:
				peca.visibility_range_end = LONGE
