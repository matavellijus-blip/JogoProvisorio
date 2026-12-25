class_name ManchaDeSangue
extends Decal
## Sangue que se espalha no pano, na pele ou na grama: uma mancha pintada sobre o que está embaixo dela.

const COR := Color(0.3, 0.015, 0.02)
const LADO := 128

static var _pintura: ImageTexture


## "raio" em metros; "para_fora" é o lado para onde a superfície olha; "fundo" é até onde a tinta alcança.
static func nova(raio: float, para_fora: Vector3, fundo := 0.15) -> ManchaDeSangue:
	var mancha := ManchaDeSangue.new()
	mancha.texture_albedo = _pintar()
	mancha.modulate = COR
	mancha.size = Vector3(raio * 2.6, fundo, raio * 2.6)
	mancha.normal_fade = 0.25
	mancha.upper_fade = 0.05
	mancha.lower_fade = 0.05
	# Cada mancha cai com outro giro, para não se repetirem.
	mancha.quaternion = Quaternion(Vector3.UP, para_fora) * Quaternion(Vector3.UP, raio * 971.0)
	return mancha


## Cresce até "vezes" o tamanho; no pano, escorre mais para baixo do que para os lados.
func espalhar(vezes: Vector2, duracao: float) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(self, "size", Vector3(size.x * vezes.x, size.y, size.z * vezes.y), duracao)


static func _pintar() -> ImageTexture:
	if _pintura != null:
		return _pintura
	var borda := FastNoiseLite.new()
	borda.seed = 4
	borda.frequency = 0.03
	borda.fractal_octaves = 4
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 11
	# Respingos em volta: [lugar, raio].
	var respingos: Array[Vector3] = []
	for i in 16:
		var longe := sorte.randf_range(0.55, 0.9)
		var angulo := sorte.randf() * TAU
		respingos.append(Vector3(cos(angulo) * longe, sin(angulo) * longe, sorte.randf_range(0.02, 0.07)))
	var imagem := Image.create_empty(LADO, LADO, true, Image.FORMAT_RGBA8)
	for y in LADO:
		for x in LADO:
			var do_meio := Vector2(x + 0.5, y + 0.5) / LADO * 2.0 - Vector2.ONE
			var longe := do_meio.length() + 0.75 * borda.get_noise_2d(x, y)
			var tinta := 1.0 - smoothstep(0.3, 0.6, longe)
			for gota in respingos:
				tinta = maxf(tinta, 1.0 - smoothstep(gota.z * 0.6, gota.z, do_meio.distance_to(Vector2(gota.x, gota.y))))
			# No meio há mais sangue; na orla, o pano ou a grama só puxou a umidade.
			var tom := lerpf(1.0, 0.62, 1.0 - tinta)
			imagem.set_pixel(x, y, Color(tom, tom, tom, 0.94 * smoothstep(0.0, 0.55, tinta) * (1.0 - smoothstep(0.88, 0.99, do_meio.length()))))
	imagem.generate_mipmaps()
	_pintura = ImageTexture.create_from_image(imagem)
	return _pintura
