shader_type spatial;
// Pele: o mapa diz onde há mais sangue (R), pelos (G) e manchas (B). O tom muda de pessoa para pessoa.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D mapa : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec3 tom : source_color, instance_index(0) = vec3(0.68, 0.53, 0.43);
instance uniform vec3 cor_dos_pelos : source_color, instance_index(1) = vec3(0.2, 0.15, 0.1);

float poro(vec2 uv) {
	return texture(ruido, uv * 17.0).r * 0.6 + texture(ruido, uv * 43.0 + 0.3).r * 0.4;
}

void fragment() {
	vec3 m = texture(mapa, UV).rgb;
	vec3 cor = tom * (0.62 + 0.4 * m.b);
	float sangue = m.r - 0.35;
	cor *= mix(vec3(1.0), vec3(1.0, 0.7, 0.62), clamp(sangue, 0.0, 1.0));
	cor = mix(cor, cor_dos_pelos * 0.6, m.g * 0.85);
	float p = poro(UV);
	vec2 d = vec2(0.0009, 0.0);
	NORMAL_MAP = normalize(vec3((p - poro(UV + d.xy)) * 0.9, (p - poro(UV + d.yx)) * 0.9, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.7;
	ALBEDO = cor * (0.93 + 0.14 * p);
	ROUGHNESS = mix(0.52, 0.42, clamp(sangue * 1.6, 0.0, 1.0)) + 0.1 + (p - 0.5) * 0.12;
	SPECULAR = 0.42;
	SSS_STRENGTH = 0.12;
	// Luz que atravessa a pele fina.
	BACKLIGHT = vec3(0.06, 0.015, 0.01);
}
