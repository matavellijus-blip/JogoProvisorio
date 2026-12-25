shader_type spatial;
// Paredes, pisos e móveis montados por código: a textura vem do lugar no mundo, então dois blocos vizinhos continuam
// o mesmo desenho e nenhum tamanho a estica. COLOR.rgb = tinta da peça; COLOR.a = sentido do veio (0, 0.25 = x,
// 0.5 = y, 0.75 = z) mais um pouco de sorte, para cada tábua pegar um pedaço da imagem.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
/// Cor média da textura, para a tinta mandar na claridade.
uniform vec3 cor_media = vec3(0.3);
/// 0 = só a claridade da textura; 1 = as cores dela, puxadas para a tinta.
uniform float cor_da_textura : hint_range(0.0, 1.0) = 0.3;
uniform float contraste : hint_range(0.0, 2.0) = 1.0;
/// Quantos metros a imagem cobre.
uniform float metros = 2.0;
uniform float forca_do_relevo : hint_range(0.0, 3.0) = 1.0;
uniform float aspereza : hint_range(0.0, 2.0) = 1.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
/// Placas ou lajes: largura e altura. Zero = sem juntas.
uniform vec2 laje = vec2(0.0);
uniform float junta = 0.006;
uniform float tom_da_laje : hint_range(0.0, 1.0) = 0.25;
uniform float manchas : hint_range(0.0, 1.0) = 0.4;
uniform float escorrido : hint_range(0.0, 1.0) = 0.2;
/// Umidade que escurece e faz brilhar.
uniform float molhado : hint_range(0.0, 1.0) = 0.0;

group_uniforms tijolo_por_baixo;
uniform sampler2D tijolo_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tijolo_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float falhas : hint_range(0.0, 1.0) = 0.0;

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
	vec3 n = normalize(para_fora);
	vec3 lado = abs(n);
	// Para onde crescem o u e o v da imagem nesta face.
	vec3 u = vec3(1.0, 0.0, 0.0);
	vec3 v = vec3(0.0, -1.0, 0.0);
	int face = 2;
	if (lado.y > lado.x && lado.y > lado.z) {
		v = vec3(0.0, 0.0, 1.0);
		face = 1;
	} else if (lado.x > lado.z) {
		u = vec3(0.0, 0.0, 1.0);
		face = 0;
	}
	vec2 desvio = vec2(0.0);
	int veio = int(COLOR.a * 4.0 + 0.001) - 1;
	if (veio >= 0) {
		desvio = vec2(fract(COLOR.a * 37.0) * 7.3, fract(COLOR.a * 91.0) * 3.1);
		vec3 fibra = veio == 0 ? vec3(1.0, 0.0, 0.0) : (veio == 1 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
		if (veio != face) {
			u = abs(cross(n, fibra));
			u = u.x > u.y && u.x > u.z ? vec3(1.0, 0.0, 0.0) : (u.y > u.z ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
			v = fibra;
		}
	}
	vec2 m = vec2(dot(lugar, u), dot(lugar, v));
	vec2 dx = vec2(dot(dFdx(lugar), u), dot(dFdx(lugar), v));
	vec2 dy = vec2(dot(dFdy(lugar), u), dot(dFdy(lugar), v));

	float grande = texture(ruido, m * 0.047).r;
	float media = texture(ruido, m * 0.19 + 0.37).r;
	float fina = texture(ruido, m * 0.93 + 0.71).r;

	float sulco = 0.0;
	float tom = 1.0;
	vec2 quina = vec2(0.0);
	if (laje.x > 0.0) {
		float fiada = floor(m.y / laje.y);
		vec2 p = vec2(m.x / laje.x + 0.5 * mod(fiada, 2.0), m.y / laje.y);
		vec2 qual = vec2(floor(p.x), fiada);
		vec2 dentro = fract(p) - 0.5;
		vec2 falta = (0.5 - abs(dentro)) * laje;
		float pixel = max(length(dx), length(dy));
		float larga = junta * (0.7 + 0.8 * fina);
		sulco = 1.0 - smoothstep(larga * 0.5, larga + pixel, min(falta.x, falta.y));
		sulco *= clamp(junta * 2.5 / max(pixel, 0.0001), 0.0, 1.0);
		quina = sign(dentro) * (1.0 - smoothstep(vec2(0.0), vec2(junta * 2.2), falta));
		tom = 1.0 + (sorte(qual) - 0.5) * 2.0 * tom_da_laje;
		desvio += vec2(sorte(qual + 3.0), sorte(qual + 11.0)) * 5.0;
	}

	vec2 uv = m / metros + desvio;
	vec2 gx = dx / metros;
	vec2 gy = dy / metros;
	vec3 base = textureGrad(cor, uv, gx, gy).rgb;
	vec3 dados = textureGrad(arm, uv, gx, gy).rgb;
	vec3 normal = textureGrad(relevo, uv, gx, gy).rgb * 2.0 - 1.0;
	float claro = dot(base, vec3(0.3, 0.59, 0.11)) / dot(cor_media, vec3(0.3, 0.59, 0.11));
	base = mix(vec3(claro), base / cor_media, cor_da_textura);
	base = max(mix(vec3(1.0), base, contraste), vec3(0.0)) * COLOR.rgb * tom;

	if (falhas > 0.0) {
		float campo = media * 0.6 + fina * 0.25 + grande * 0.15;
		float corte = mix(0.75, 0.42, falhas);
		float buraco = smoothstep(corte, corte + 0.018, campo) * step(lado.y, 0.6);
		float borda = smoothstep(corte - 0.03, corte, campo) * (1.0 - buraco);
		vec2 tuv = m / 1.7;
		vec3 tijolo = textureGrad(tijolo_cor, tuv, dx / 1.7, dy / 1.7).rgb;
		base = mix(base * (1.0 - borda * 0.35), tijolo * vec3(0.62, 0.6, 0.62), buraco);
		normal = mix(normal, textureGrad(tijolo_relevo, tuv, dx / 1.7, dy / 1.7).rgb * 2.0 - 1.0, buraco);
		dados = mix(dados, vec3(0.85, 0.92, 0.0), buraco);
	}

	base *= mix(1.0, 0.62 + 0.76 * grande, manchas) * mix(1.0, 0.75 + 0.5 * media, manchas);
	float em_pe = 1.0 - smoothstep(0.5, 0.8, lado.y);
	float fio = texture(ruido, vec2(m.x * 0.9, m.y * 0.045)).r;
	base *= 1.0 - escorrido * em_pe * smoothstep(0.5, 0.72, fio);
	base *= 1.0 - 0.6 * sulco;
	float agua = molhado * smoothstep(0.25, 0.7, media * 0.6 + grande * 0.4 + 0.1);
	base *= 1.0 - 0.45 * agua;

	normal.xy *= forca_do_relevo;
	normal.xy += vec2(quina.x, -quina.y) * 0.55;
	vec3 torta = normalize(u * normal.x - v * normal.y + n * max(normal.z, 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(torta, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	ALBEDO = base;
	METALLIC = metal;
	ROUGHNESS = clamp(mix(dados.g * aspereza + 0.25 * sulco, 0.12, agua * 0.85), 0.08, 1.0);
	AO = dados.r;
	AO_LIGHT_AFFECT = 0.25;
	SPECULAR = 0.4;
}
