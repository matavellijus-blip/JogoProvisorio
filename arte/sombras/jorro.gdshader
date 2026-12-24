shader_type spatial;
// Fio de água que cai da bica: tubo transparente que ondula e afina.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

void vertex() {
	float queda = UV.y;
	float t = TIME * 5.0;
	float onda = sin(VERTEX.y * 38.0 + t * 3.1) * 0.16 + sin(VERTEX.y * 71.0 + t * 4.7 + UV.x * 6.28) * 0.12;
	VERTEX.xz *= (1.0 - 0.35 * queda) * (1.0 + onda * (0.3 + queda));
	// Sai para a frente e cai em arco.
	VERTEX.z += 0.09 * sqrt(clamp(queda, 0.0, 1.0));
}

void fragment() {
	float corre = texture(ruido, vec2(UV.x * 1.4, UV.y * 0.5 - TIME * 1.5)).r;
	float fino = texture(ruido, vec2(UV.x * 3.0 + 0.4, UV.y * 1.1 - TIME * 2.3)).r;
	NORMAL = normalize(NORMAL + (vec3(corre, fino, 0.5) - 0.5) * 0.9);
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = vec3(0.72, 0.8, 0.82);
	ALPHA = clamp(0.22 + 0.5 * borda + 0.45 * smoothstep(0.52, 0.75, fino), 0.0, 0.9);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
