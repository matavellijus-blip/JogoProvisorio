shader_type spatial;
// Rosto com a cor e o relevo de um modelo pintado: a pele ganha poros, e o cabelo, fios.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;

float poro(vec2 uv) {
	return texture(ruido, uv * 17.0).r * 0.6 + texture(ruido, uv * 43.0 + 0.3).r * 0.4;
}

void fragment() {
	vec3 c = texture(cor, UV).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.84);
	// A pele é bem mais vermelha que azul; o cabelo grisalho, não.
	float pele = smoothstep(0.02, 0.10, c.r - c.b);
	float p = poro(UV);
	vec2 d = vec2(0.0009, 0.0);
	vec2 fino = vec2(p - poro(UV + d.xy), p - poro(UV + d.yx)) * 0.1;
	NORMAL_MAP = vec3(clamp(texture(relevo, UV).xy + fino, 0.0, 1.0), 1.0);
	ALBEDO = c * mix(0.75 + 0.5 * p, 0.93 + 0.14 * p, pele);
	ROUGHNESS = mix(0.62, 0.55 + (p - 0.5) * 0.12, pele);
	SPECULAR = mix(0.3, 0.42, pele);
	SSS_STRENGTH = 0.12 * pele;
	BACKLIGHT = vec3(0.06, 0.015, 0.01) * pele;
}
