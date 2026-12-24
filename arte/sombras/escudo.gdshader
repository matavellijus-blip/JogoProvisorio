shader_type spatial;
// Tábuas pintadas do escudo: a cor de cada dono, um anel claro, e a tinta gasta na borda e nos talhos.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D tabua_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tabua_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cor_do_anel : source_color = vec3(0.72, 0.64, 0.48);
instance uniform vec3 cor_do_escudo : source_color, instance_index(5) = vec3(0.5, 0.2, 0.17);
instance uniform float gasto : hint_range(0.0, 1.0), instance_index(6) = 0.45;
instance uniform float semente : instance_index(7) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 q = UV * vec2(1.0, 1.45);
	vec3 madeira = texture(tabua_cor, q * 1.3 + semente).rgb;
	float mancha = texture(ruido, q * 0.8 + semente).r;
	float fino = texture(ruido, q * 5.0 + semente * 1.7).r;
	// Talhos: riscos compridos e estreitos, inclinados.
	vec2 g = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (p + semente);
	float talho = smoothstep(0.69, 0.74, texture(ruido, g * vec2(0.35, 5.0)).r) * smoothstep(0.45, 0.6, mancha);
	vec3 tinta = cor_do_escudo * (0.82 + 0.36 * mancha);
	float anel = smoothstep(0.73, 0.738, r) * smoothstep(0.80, 0.792, r) + smoothstep(0.335, 0.343, r) * smoothstep(0.375, 0.367, r);
	tinta = mix(tinta, cor_do_anel * (0.85 + 0.3 * mancha), anel);
	float falta = smoothstep(1.02 - gasto * 0.42, 1.12 - gasto * 0.3, fino * 0.55 + mancha * 0.35 + smoothstep(0.72, 1.0, r) * 0.34);
	falta = max(falta, talho * gasto * 1.6);
	falta = clamp(falta, 0.0, 1.0);
	ALBEDO = mix(tinta * (0.75 + 0.5 * dot(madeira, vec3(0.6))), madeira * vec3(0.95, 0.8, 0.62), falta);
	NORMAL_MAP = texture(tabua_relevo, q * 1.3 + semente).rgb;
	NORMAL_MAP_DEPTH = 0.45 + 0.4 * falta;
	ROUGHNESS = mix(0.55, 0.85, falta) + (fino - 0.5) * 0.15;
	SPECULAR = 0.35;
}
