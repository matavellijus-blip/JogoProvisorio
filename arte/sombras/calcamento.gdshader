shader_type spatial;
// Pedras escuras da rua. UV.x = sorte da pedra, UV.y = perto da borda (1) ou no meio (0).
// A imagem da pedra vem do lugar no mundo, girada de um jeito em cada pedra; no vão junta terra.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.215, 0.212, 0.215);
uniform vec3 tinta_quente : source_color = vec3(0.25, 0.225, 0.2);
uniform vec3 cor_da_terra : source_color = vec3(0.3, 0.24, 0.17);
uniform float escala = 0.75;
/// Chão molhado em volta da fonte: x, z, meia largura e meia profundidade.
uniform vec4 molhado = vec4(47.4, -0.65, 1.5, 0.75);

varying vec3 lugar;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float sorte = UV.x;
	// O arquivo do modelo guarda o V de cabeça para baixo.
	float beira = 1.0 - UV.y;
	float volta = floor(sorte * 57.0) * 1.7;
	vec2 p = mat2(vec2(cos(volta), sin(volta)), vec2(-sin(volta), cos(volta))) * lugar.xz * escala + vec2(sorte * 13.0, sorte * 7.0);
	vec3 base = texture(cor, p).rgb;
	float cinza = dot(base, vec3(0.3, 0.59, 0.11));
	float grande = texture(ruido, lugar.xz * 0.041).r;
	float media = texture(ruido, lugar.xz * 0.23 + 0.3).r;
	float fina = texture(ruido, lugar.xz * 1.3 + 0.7).r;
	vec3 pedra = mix(tinta, tinta_quente, step(0.7, fract(sorte * 7.31))) * (0.45 + 0.95 * cinza);
	pedra *= 0.72 + 0.56 * fract(sorte * 3.77);
	pedra *= 0.8 + 0.4 * grande;
	// As faces de cima ficam polidas de tanto pisar.
	float topo = 1.0 - smoothstep(0.0, 0.75, beira);
	float aspero = mix(0.92, 0.58, topo * smoothstep(0.35, 0.65, media * 0.6 + cinza * 0.4));
	pedra *= mix(0.72, 1.06, topo);
	float terra = smoothstep(0.55, 0.95, beira + (fina - 0.5) * 0.5);
	terra = max(terra, smoothstep(0.6, 0.78, media * 0.65 + fina * 0.35) * 0.3);
	pedra = mix(pedra, cor_da_terra * (0.5 + 0.7 * fina), terra * 0.8);
	vec2 q = abs(lugar.xz - molhado.xy) / molhado.zw;
	float agua = smoothstep(1.15, 0.75, length(q) + (media - 0.5) * 1.1 + (fina - 0.5) * 0.3);
	pedra *= 1.0 - 0.45 * agua;
	aspero = mix(aspero, 0.12 + 0.25 * cinza, agua * 0.9);
	ALBEDO = pedra;
	NORMAL_MAP = mix(texture(relevo, p).rgb, vec3(0.5, 0.5, 1.0), agua * 0.6);
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = aspero;
	SPECULAR = 0.35;
	AO = mix(1.0, 0.45, smoothstep(0.7, 1.0, beira));
	AO_LIGHT_AFFECT = 0.4;
}
