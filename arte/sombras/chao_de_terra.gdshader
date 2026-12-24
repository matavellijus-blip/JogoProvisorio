shader_type spatial;
// Pátio de terra: chão batido onde a turma treina, terra solta em volta, cascalho junto das paredes e
// os sulcos de carroça que saem do portão. Tudo vai pela posição no mundo, então não há emenda.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D solta_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D solta_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D solta_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D batida_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D batida_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D batida_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cascalho_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cascalho_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta_solta : source_color = vec3(1.0);
uniform vec3 tinta_batida : source_color = vec3(1.0);
uniform vec3 tinta_cascalho : source_color = vec3(1.0);
/// Área de treino: x e z do meio, metade da largura e da profundidade.
uniform vec4 treino = vec4(20.0, -3.0, 12.0, 4.2);
/// Linha do caminho até o portão.
uniform float z_do_caminho = 0.3;

varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Duas leituras giradas e trocadas por manchas: a repetição da imagem some.
vec3 ler(sampler2D imagem, vec2 p, float escala, float troca) {
	vec2 a = p / escala;
	vec2 b = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / (escala * 1.31) + 0.37;
	return mix(texture(imagem, a).rgb, texture(imagem, b).rgb, troca);
}

void fragment() {
	vec2 p = lugar.xz;
	float grande = texture(ruido, p * 0.031).r;
	float media = texture(ruido, p * 0.13 + 0.21).r;
	float fina = texture(ruido, p * 0.71 + 0.53).r;
	float troca = smoothstep(0.42, 0.58, texture(ruido, p * 0.17 + 0.83).r);

	float torto = (media - 0.5) * 3.4 + (fina - 0.5) * 0.9;
	vec2 fora = abs(p - treino.xy) - treino.zw;
	float longe_do_treino = max(fora.x, fora.y) + torto;
	float longe_do_caminho = abs(p.y - z_do_caminho) - 1.5 + torto * 0.8;
	float batida = 1.0 - smoothstep(-0.7, 1.1, min(longe_do_treino, longe_do_caminho));
	float pedras = clamp(smoothstep(0.56, 0.72, grande * 0.55 + fina * 0.45) + smoothstep(-13.2, -14.6, p.y + torto * 0.4) * 0.8, 0.0, 1.0) * (1.0 - batida);

	vec3 cor = ler(solta_cor, p, 3.1, troca) * tinta_solta;
	vec3 normal = ler(solta_relevo, p, 3.1, troca);
	float aspero = ler(solta_arm, p, 3.1, troca).g;
	vec3 cor_b = ler(batida_cor, p, 2.6, troca) * tinta_batida;
	vec3 normal_b = ler(batida_relevo, p, 2.6, troca);
	float altura = dot(cor, vec3(0.6));
	float mistura = smoothstep(0.35, 0.65, batida + (0.35 - altura) * 0.5 * (1.0 - abs(batida * 2.0 - 1.0)));
	cor = mix(cor, cor_b, mistura);
	normal = mix(normal, normal_b, mistura);
	aspero = mix(aspero, ler(batida_arm, p, 2.6, troca).g, mistura);
	cor = mix(cor, ler(cascalho_cor, p, 2.3, troca) * tinta_cascalho, pedras);
	normal = mix(normal, ler(cascalho_relevo, p, 2.3, troca), pedras);

	// Sulcos das carroças, perto do portão, um pouco à frente da linha do santo.
	float curva = 1.55 + 0.25 * sin(p.x * 0.11) + (media - 0.5) * 0.25;
	float perto = smoothstep(26.0, 44.0, p.x);
	float sulco = 0.0;
	for (int i = 0; i < 2; i++) {
		float d = abs(p.y - curva - float(i) * 1.35);
		sulco = max(sulco, smoothstep(0.13, 0.05, d + (fina - 0.5) * 0.08));
	}
	sulco *= perto * (0.55 + 0.45 * media);
	cor *= 1.0 - 0.3 * sulco;

	cor *= (0.74 + 0.52 * grande) * (0.84 + 0.32 * media);
	// Terra mais úmida e escura em algumas manchas.
	float umida = smoothstep(0.6, 0.72, texture(ruido, p * 0.057 + 0.6).r) * 0.2;
	ALBEDO = cor * (1.0 - umida);
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = 1.35;
	ROUGHNESS = clamp(aspero + 0.1 - umida * 0.35, 0.4, 1.0);
	SPECULAR = 0.3;
}
