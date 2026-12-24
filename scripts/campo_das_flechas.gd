@tool
class_name CampoDasFlechas
extends RomaEmBlocos
## O campo aberto da cena S6, no fim da tarde: capim baixo, céu enorme, uma estaca simples e nenhum abrigo.
## O sol fica atrás da estaca, para a sombra dela cair na direção da câmera.

const ALTO_DA_ESTACA := 2.5
const CAPIM := Color(0.5, 0.45, 0.24)
const TERRA := Color(0.42, 0.34, 0.24)


func _ready() -> void:
	comecar()
	bloco(Rect2(-90, -90, 180, 130), -0.6, 0, CAPIM)
	# Terra batida em volta da estaca, onde a sombra se desenha limpa.
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 61
	laje(circulo(Vector2(0, 2.2), 4.6, 0, 360, 22), -0.2, 0.006, TERRA)
	bloco(Rect2(-0.09, -0.24, 0.18, 0.18), 0, ALTO_DA_ESTACA, MADEIRA, false)
	for i in 420:
		var onde := Vector3(sorte.randf_range(-34, 34), 0, sorte.randf_range(-40, 12))
		if Vector2(onde.x, onde.z - 2.2).length() < 4.9:
			continue
		var alto := sorte.randf_range(0.12, 0.34)
		caixa(onde + Vector3(0, alto / 2.0, 0), Vector3(sorte.randf_range(0.1, 0.5), alto, 0.06), CAPIM.lightened(sorte.randf_range(-0.05, 0.16)), false, CAMADA_GERAL, Basis(Vector3.UP, sorte.randf_range(0, PI)))
	# Colinas baixas, muito longe.
	for i in 9:
		var monte := SphereMesh.new()
		monte.radius = 16.0
		monte.height = 9.0
		monte.radial_segments = 14
		monte.rings = 6
		malha(monte, Transform3D(Basis.IDENTITY, Vector3(-80 + 20 * i, -1.5 + 0.6 * (i % 3), -84 - 3 * (i % 2))), Color(0.4, 0.4, 0.36).lightened(0.05 * (i % 3)))
	terminar()
