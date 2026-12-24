shader_type spatial;
// Pano de linho costurado no manto: borda desfiada, bainha escura e pontos de linha grossa.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D trama_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trama_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cor : source_color = vec3(0.42, 0.36, 0.27);
uniform vec3 linha : source_color = vec3(0.1, 0.07, 0.05);
/// Largura e altura do pano, em metros.
uniform vec2 tamanho = vec2(0.17, 0.2);
/// 0 quando a malha já tem as dobras do manto.
uniform float ondula = 1.0;

void vertex() {
	// O pano acompanha as dobras do manto.
	VERTEX.z += ondula * (0.004 * sin(UV.x * 9.0 + UV.y * 2.0) - 0.012 * pow(abs(UV.x - 0.5) * 2.0, 2.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * tamanho;
	vec2 falha = vec2(texture(ruido, UV * 0.55).r, texture(ruido, UV.yx * 0.55 + 0.3).r) - 0.5;
	float fio = texture(ruido, UV * 5.0).r - 0.5;
	// Distância até a borda, que é torta e desfiada.
	vec2 q = tamanho * 0.5 - abs(p + falha * 0.022);
	float borda = min(q.x, q.y) - 0.005 + fio * 0.005;
	if (borda < 0.0) {
		discard;
	}
	float ao_longo = q.x < q.y ? p.y : p.x;
	float ponto = smoothstep(0.0052, 0.0036, abs(borda - 0.011)) * smoothstep(0.3, 0.45, abs(fract(ao_longo / 0.017 + borda * 14.0) - 0.5) * 2.0 - 0.15);
	vec3 trama = texture(trama_cor, UV * 0.55).rgb;
	float t = dot(trama, vec3(0.33));
	float mancha = texture(ruido, UV * 0.8 + 0.6).r;
	vec3 c = cor * (0.5 + 0.7 * t) * (0.68 + 0.6 * mancha);
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.009, borda));
	ALBEDO = mix(c, linha, ponto);
	NORMAL_MAP = texture(trama_relevo, UV * 0.55).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
