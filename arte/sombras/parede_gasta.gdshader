shader_type spatial;
// Parede de obra: a textura do modelo, manchas grandes que escondem a repetição, sujeira perto do chão,
// escorridos embaixo do telhado e, onde o reboco caiu, o tijolo de baixo.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float forca_do_relevo : hint_range(0.0, 3.0) = 1.2;
/// 0 = cor da textura, 1 = só a claridade dela, pintada com a tinta.
uniform float pintar : hint_range(0.0, 1.0) = 0.0;

group_uniforms tijolo_por_baixo;
uniform sampler2D tijolo_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tijolo_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tijolo_escala = 1.0;
uniform vec3 tijolo_tinta : source_color = vec3(1.0);
/// Quanto do reboco caiu.
uniform float falhas : hint_range(0.0, 1.0) = 0.0;

group_uniforms pintura;
/// Tinta com transparência, repetida de lado. Medida em metros; zero = sem pintura.
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_transparent;
uniform vec2 pintura_medida = vec2(0.0);
/// Lugar no mundo do canto de baixo da pintura (ao longo da parede, altura).
uniform vec2 pintura_zero = vec2(0.0);
/// Quanto da tinta já se foi.
uniform float desbotada : hint_range(0.0, 1.0) = 0.3;

group_uniforms desgaste;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float manchas : hint_range(0.0, 1.0) = 0.35;
uniform vec3 cor_da_terra : source_color = vec3(0.42, 0.31, 0.2);
uniform float altura_da_terra = 0.7;
uniform float terra : hint_range(0.0, 1.0) = 0.55;
uniform float escorrido : hint_range(0.0, 1.0) = 0.25;
/// Cada telha com o seu tom: tamanho da célula, ou zero.
uniform vec2 celula = vec2(0.0);

varying vec3 lugar;
varying vec3 para_fora;

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	para_fora = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float sorte(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 na_parede = abs(para_fora.x) > abs(para_fora.z) ? lugar.zy : lugar.xy;
	if (abs(para_fora.y) > 0.6) {
		na_parede = lugar.xz;
	}
	float grande = texture(ruido, na_parede * 0.047).r;
	float media = texture(ruido, na_parede * 0.19 + 0.37).r;
	float fina = texture(ruido, na_parede * 0.93 + 0.71).r;
	vec3 base = texture(cor, UV).rgb;
	vec3 dados = texture(arm, UV).rgb;
	vec3 normal = texture(relevo, UV).rgb;
	float cinza = dot(base, vec3(0.3, 0.59, 0.11));
	base = mix(base, vec3(cinza * 1.7), pintar) * tinta;
	if (pintura_medida.x > 0.0) {
		vec2 folha = (na_parede - pintura_zero) / pintura_medida;
		vec4 tinta_da_mao = texture(pintura, vec2(folha.x, 1.0 - folha.y));
		float gasta = smoothstep(1.05, 0.45, media * 0.65 + fina * 0.35 + desbotada * 0.5);
		base = mix(base, tinta_da_mao.rgb * (0.55 + cinza * 0.62), tinta_da_mao.a * mix(1.0, gasta, 0.85) * step(0.0, folha.y) * step(folha.y, 1.0));
	}
	float buraco = 0.0;
	if (falhas > 0.0) {
		float campo = media * 0.6 + fina * 0.25 + grande * 0.15 + smoothstep(1.4, 0.0, lugar.y) * 0.07;
		float corte = mix(0.75, 0.42, falhas);
		buraco = smoothstep(corte, corte + 0.018, campo);
		float borda = smoothstep(corte - 0.03, corte, campo) * (1.0 - buraco);
		vec2 uv = UV * tijolo_escala;
		base = mix(base * (1.0 - borda * 0.35), texture(tijolo_cor, uv).rgb * tijolo_tinta * 0.92, buraco);
		normal = mix(normal, texture(tijolo_relevo, uv).rgb, buraco);
		dados = mix(dados, vec3(0.85, 0.92, 0.0), buraco);
	}
	base *= mix(1.0, 0.62 + 0.76 * grande, manchas) * mix(1.0, 0.75 + 0.5 * media, manchas);
	if (celula.x > 0.0) {
		vec2 qual = floor(lugar.xz / celula);
		float tom = sorte(qual);
		base *= 0.72 + 0.5 * tom;
		base = mix(base, base * vec3(0.8, 0.86, 0.9), step(0.86, sorte(qual + 7.0)));
		// Poeira e limo que se juntam no telhado.
		base = mix(base, vec3(dot(base, vec3(0.4))) * vec3(0.95, 0.92, 0.7), smoothstep(0.52, 0.75, media) * 0.45);
	}
	float em_pe = 1.0 - smoothstep(0.5, 0.8, abs(para_fora.y));
	float pe = smoothstep(altura_da_terra * (0.55 + 0.9 * media), 0.0, lugar.y) * em_pe;
	base = mix(base, cor_da_terra * (0.6 + 0.8 * fina), pe * terra);
	float fio = texture(ruido, vec2(na_parede.x * 0.9, na_parede.y * 0.045)).r;
	base *= 1.0 - escorrido * em_pe * smoothstep(0.5, 0.72, fio) * smoothstep(0.3, 2.6, lugar.y);
	ALBEDO = base;
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = forca_do_relevo;
	ROUGHNESS = clamp(dados.g + 0.08, 0.35, 1.0);
	AO = dados.r;
	AO_LIGHT_AFFECT = 0.25;
	SPECULAR = 0.35;
}
