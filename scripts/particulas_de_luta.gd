class_name ParticulasDeLuta
## Lascas, faíscas, gotas e poeira das cenas com acabamento final. Quem pede é o Impacto.

const FUMACA := "res://arte/materiais/quartel/fumaca.tres"
const TERRA := Color(0.62, 0.5, 0.36)


## Estilhaços na direção do golpe. "riscos" são faíscas compridas e brilhantes; sem isso, são lascas que giram.
static func estilhacos(cor: Color, quantidade: int, lado: float, riscos: bool) -> CPUParticles3D:
	var p := _base(quantidade, 0.55 if riscos else 0.9)
	var malha := BoxMesh.new()
	malha.size = Vector3(0.006, 0.09, 0.006) if riscos else Vector3(0.012, 0.05, 0.006)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	if riscos:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = cor
		material.emission_energy_multiplier = 4.0
	malha.material = material
	p.mesh = malha
	p.color = cor
	p.direction = Vector3(lado, 0.75, 0.15)
	p.spread = 42.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 6.5 if riscos else 4.2
	p.gravity = Vector3(0, -11, 0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.2
	p.scale_amount_curve = _curva([Vector2(0, 1), Vector2(0.75, 0.9), Vector2(1, 0)])
	if riscos:
		p.particle_flag_align_y = true
	else:
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -900.0
		p.angular_velocity_max = 900.0
	return p


static func gotas(cor: Color, quantidade: int, lado: float) -> CPUParticles3D:
	var p := estilhacos(cor, quantidade, lado, false)
	var malha := SphereMesh.new()
	malha.radius = 0.012
	malha.height = 0.034
	malha.radial_segments = 8
	malha.rings = 4
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.12
	malha.material = material
	p.mesh = malha
	p.particle_flag_align_y = true
	p.angular_velocity_min = 0.0
	p.angular_velocity_max = 0.0
	return p


## Nuvem baixa de terra. "forca" 1 é uma queda; 0,2 é um passo.
static func poeira(forca: float, cor := TERRA) -> CPUParticles3D:
	var p := _base(maxi(3, roundi(18.0 * forca)), lerpf(0.7, 1.9, forca))
	p.mesh = _fiapo()
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = lerpf(0.05, 0.3, forca)
	p.direction = Vector3.UP
	p.spread = 78.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = lerpf(0.45, 1.7, forca)
	p.damping_min = 1.2
	p.damping_max = 2.4
	p.gravity = Vector3(0.12, 0.12, 0)
	p.scale_amount_min = lerpf(0.16, 0.45, forca)
	p.scale_amount_max = lerpf(0.34, 1.0, forca)
	p.scale_amount_curve = _curva([Vector2(0, 0.35), Vector2(0.3, 0.8), Vector2(1, 1)])
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.color = Color(cor, lerpf(0.22, 0.42, forca))
	p.color_ramp = _sumir()
	return p


## Fio de fumaça contínuo, como o do altar.
static func fio_de_fumaca() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _fiapo()
	p.amount = 34
	p.lifetime = 5.5
	p.preprocess = 5.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.07
	p.direction = Vector3.UP
	p.spread = 6.0
	p.initial_velocity_min = 0.55
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.09, 0.03, 0.02)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 0.8
	p.scale_amount_curve = _curva([Vector2(0, 0.25), Vector2(0.5, 1), Vector2(1, 2)])
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.color = Color(0.72, 0.7, 0.68, 0.3)
	p.color_ramp = _sumir()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Grãos de pó que o sol acende, parados no ar da manhã.
static func po_no_ar(tamanho: Vector3, quantos: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var malha := QuadMesh.new()
	malha.size = Vector2.ONE * 0.011
	var material := StandardMaterial3D.new()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _bolinha()
	malha.material = material
	p.mesh = malha
	p.amount = quantos
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = tamanho / 2.0
	p.gravity = Vector3.ZERO
	p.direction = Vector3(1, 0.15, 0.2)
	p.spread = 70.0
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.13
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	p.color = Color(1.0, 0.9, 0.72, 0.5)
	p.color_ramp = _sumir(0.2)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _base(quantidade: int, vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(quantidade, 1)
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.96
	p.lifetime = vida
	p.lifetime_randomness = 0.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.finished.connect(p.queue_free)
	return p


static func _fiapo() -> QuadMesh:
	var malha := QuadMesh.new()
	malha.material = load(FUMACA)
	return malha


static func _curva(pontos: Array[Vector2]) -> Curve:
	var curva := Curve.new()
	curva.max_value = 4.0
	for ponto in pontos:
		curva.add_point(ponto)
	return curva


static func _sumir(entrada := 0.08) -> Gradient:
	var faixa := Gradient.new()
	faixa.offsets = PackedFloat32Array([0.0, entrada, 0.45, 1.0])
	faixa.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	return faixa


static func _bolinha() -> GradientTexture2D:
	var faixa := Gradient.new()
	faixa.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var imagem := GradientTexture2D.new()
	imagem.gradient = faixa
	imagem.fill = GradientTexture2D.FILL_RADIAL
	imagem.fill_from = Vector2(0.5, 0.5)
	imagem.fill_to = Vector2(0.5, 0.0)
	imagem.width = 32
	imagem.height = 32
	return imagem
