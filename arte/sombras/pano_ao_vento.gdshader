shader_type spatial;
// Pano preso em cima: quanto mais longe da travessa, mais ele balança.
render_mode cull_disabled, diffuse_burley;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.6, 0.1, 0.07);
uniform vec3 cor_da_barra : source_color = vec3(0.72, 0.5, 0.2);
/// Altura da travessa e tamanho do pano, em metros, no próprio modelo.
uniform float topo = 3.83;
uniform vec2 tamanho = vec2(0.86, 1.05);
uniform float vento = 0.16;

varying vec2 no_pano;

float onda(float x, float queda, float t) {
	return (sin(x * 4.2 - t * 2.3 + queda * 2.6) * 0.6 + sin(x * 9.1 - t * 3.7 + queda * 4.4) * 0.25 + 0.55 + 0.3 * sin(t * 0.6)) * vento * queda;
}

void vertex() {
	float t = TIME + MODEL_MATRIX[3].x * 0.7;
	float queda = clamp((topo - VERTEX.y) / tamanho.y, 0.0, 1.0);
	no_pano = vec2(VERTEX.x / tamanho.x + 0.5, queda);
	float d = 0.02;
	float aqui = onda(VERTEX.x, queda, t);
	float ao_lado = onda(VERTEX.x + d, queda, t);
	float abaixo = onda(VERTEX.x, min(queda + d, 1.0), t);
	NORMAL = normalize(vec3(-(ao_lado - aqui) / d, (abaixo - aqui) / (d * tamanho.y), 1.0));
	VERTEX.z += aqui;
	VERTEX.x += sin(t * 1.3 + queda * 2.0) * 0.03 * queda;
	VERTEX.y += aqui * 0.25 * queda;
}

void fragment() {
	vec3 base = tinta * (0.55 + 0.75 * texture(cor, UV).g);
	vec2 da_borda = min(no_pano, 1.0 - no_pano) * tamanho;
	float borda = min(da_borda.x, da_borda.y);
	float barra = smoothstep(0.045, 0.05, borda) * smoothstep(0.085, 0.08, borda);
	base = mix(base, cor_da_barra * (0.6 + 0.6 * texture(cor, UV).g), barra);
	// Franja desfiada embaixo.
	if (no_pano.y > 0.965 && fract(UV.x * 46.0) > 0.55) {
		discard;
	}
	ALBEDO = base * (0.86 + 0.14 * sin(no_pano.x * 21.0));
	NORMAL_MAP = texture(relevo, UV).rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	BACKLIGHT = tinta * 0.45;
}
