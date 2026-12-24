shader_type spatial;
// Cabelo e barba em camadas: cada camada mais alta tem menos fios. COLOR.r = altura, COLOR.g = quanto cabelo nasce ali.
render_mode alpha_to_coverage, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D fios : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec3 cor_dos_pelos : source_color, instance_index(1) = vec3(0.2, 0.15, 0.1);
instance uniform float grisalho : hint_range(0.0, 1.0), instance_index(2) = 0.0;

varying vec2 nasce;

void vertex() {
	nasce = COLOR.rg;
}

void fragment() {
	vec2 fio = texture(fios, UV * 7.0).rg;
	float mecha = texture(fios, UV * 1.6 + 0.2).g;
	float altura = nasce.r;
	float existe = fio.r * (0.75 + 0.5 * mecha) - altura * 0.62 - (1.0 - smoothstep(0.0, 0.7, nasce.g)) * 0.75;
	ALPHA = smoothstep(0.02, 0.2, existe) * step(0.03, nasce.g);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = UV * 7.0 * vec2(textureSize(fios, 0));
	vec3 cor = mix(cor_dos_pelos, vec3(0.42, 0.4, 0.375), grisalho * (0.45 + 0.55 * smoothstep(0.25, 0.75, fio.r * 0.6 + mecha * 0.4)));
	ALBEDO = cor * (0.28 + 0.95 * altura) * (0.75 + 0.5 * fio.g);
	AO = 0.3 + 0.7 * altura;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = 0.58;
	SPECULAR = 0.3;
}
