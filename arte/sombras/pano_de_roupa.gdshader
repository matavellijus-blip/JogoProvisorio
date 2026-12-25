shader_type spatial;
// Lã e linho das roupas. UV em metros; UV2 = lugar no corpo (altura 1); COLOR.g = manga, COLOR.b = distância do cinto.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D trama_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trama_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float escala = 5.0;
uniform float forca = 0.9;
/// Barra escura nos punhos e na borda, e as rodelas bordadas dos ombros e da saia.
uniform bool enfeites = false;
uniform vec3 cor_do_enfeite : source_color = vec3(0.24, 0.1, 0.12);
/// Para tingir uma peça de outra cor com a mesma cor da pessoa (a calça, por exemplo).
uniform vec3 banho : source_color = vec3(1.0);
instance uniform vec3 cor_do_pano : source_color, instance_index(3) = vec3(0.8, 0.77, 0.7);
/// As duas faixas verticais das túnicas romanas, na frente e nas costas (0 = sem elas).
instance uniform float listras : hint_range(0.0, 1.0), instance_index(5) = 0.0;
/// Poeira do chão, que sobe da barra.
instance uniform float poeira : hint_range(0.0, 1.0), instance_index(4) = 0.4;
/// Altura do banco, no corpo de altura 1: a parte de trás da saia para em cima dele (0 = de pé).
instance uniform float assento : instance_index(6) = 0.0;
/// Tiras de linho limpo enroladas no peito e num dos braços, por cima da túnica.
instance uniform float enfaixado : hint_range(0.0, 1.0), instance_index(7) = 0.0;
/// Sangue que encharca o tronco, a partir das costas e dos ombros.
instance uniform float ensanguentado : hint_range(0.0, 1.0), instance_index(8) = 0.0;

varying vec3 feitio;

void vertex() {
	feitio = COLOR.rgb;
	if (assento > 0.0 && COLOR.b > 0.0) {
		// O pano do colo passa por cima das coxas, que vão do quadril ao joelho.
		vec3 coxa = vec3(0.058 * sign(VERTEX.x), assento + 0.012, clamp(VERTEX.z, -0.245, 0.0));
		vec3 fora = VERTEX - coxa;
		float grossa = mix(0.07, 0.062, -coxa.z / 0.245);
		float perto = length(fora);
		if (perto < grossa && VERTEX.z < -0.03) {
			VERTEX = coxa + normalize(fora + vec3(0.0, 0.004, 0.0)) * grossa;
		}
		VERTEX.y = mix(VERTEX.y, max(VERTEX.y, assento), smoothstep(-0.19, -0.16, VERTEX.z));
	}
}

float rodela(vec2 p, float raio) {
	// Disco escuro com um anel e um trançado de linha clara.
	float d = length(p) / raio;
	float anel = smoothstep(1.0, 0.95, d);
	anel -= 0.8 * smoothstep(0.045, 0.02, abs(d - 0.8));
	vec2 q = p / raio * 4.6;
	float linha = min(abs(sin(q.x + q.y)), abs(sin(q.x - q.y)));
	anel -= 0.7 * smoothstep(0.2, 0.08, linha) * step(d, 0.68);
	return clamp(anel, 0.0, 1.0);
}

void fragment() {
	vec3 trama = texture(trama_cor, UV * escala).rgb;
	float t = dot(trama, vec3(0.33));
	float grande = texture(ruido, UV * 0.9).r;
	float media = texture(ruido, UV * 3.1 + 0.4).r;
	vec3 cor = cor_do_pano * banho * (0.62 + 0.44 * smoothstep(0.35, 0.85, t));
	if (enfeites) {
		float marca = 0.0;
		if (feitio.g > 0.5) {
			marca = step(0.517, UV2.y) * step(UV2.y, 0.523) + step(0.529, UV2.y) * step(UV2.y, 0.543);
		} else if (UV2.y < 0.53) {
			marca = rodela(vec2(abs(UV2.x) - 0.062, UV2.y - 0.325) * 1.75, 0.058);
			marca = max(marca, step(0.93, feitio.b) * step(feitio.b, 0.97));
		}
		// Pelo lugar no corpo, e não pela manga: assim a rodela passa inteira pela costura do ombro.
		marca = max(marca, rodela(vec2(abs(UV2.x) - 0.115, UV2.y - 0.752) * 1.75, 0.042));
		cor = mix(cor, cor_do_enfeite * (0.7 + 0.6 * t), clamp(marca, 0.0, 1.0) * 0.92);
	}
	if (listras > 0.0 && feitio.g < 0.5) {
		float lado = abs(UV2.x) - 0.052 - 0.012 * smoothstep(0.53, 0.3, UV2.y);
		float faixa = smoothstep(0.0095, 0.008, abs(lado)) * smoothstep(0.835, 0.825, UV2.y);
		cor = mix(cor, cor_do_enfeite * (0.7 + 0.6 * t), faixa * listras * 0.9);
	}
	if (enfaixado > 0.0) {
		// Cada volta sai um pouco torta e cobre a beirada da anterior.
		bool manga = feitio.g > 0.5;
		float torta = UV2.y + (manga ? 0.0 : 0.09 * UV2.x) + 0.006 * (media - 0.5);
		vec2 trecho = manga ? vec2(0.655, 0.715) : vec2(0.625, 0.765);
		float dentro = smoothstep(trecho.x - 0.0015, trecho.x + 0.0015, torta) * smoothstep(trecho.y + 0.0015, trecho.y - 0.0015, torta);
		dentro *= manga ? step(UV2.x, 0.0) : 1.0;
		float volta = fract((torta - trecho.x) / 0.0235);
		vec3 linho = vec3(0.78, 0.735, 0.64) * (0.7 + 0.36 * t) * mix(0.5, 1.0, smoothstep(0.0, 0.16, volta)) * (0.88 + 0.12 * volta);
		cor = mix(cor, linho, dentro * enfaixado);
	}
	cor *= (0.86 + 0.28 * grande) * mix(0.5, 1.06, feitio.r);
	AO = mix(0.35, 1.0, feitio.r);
	AO_LIGHT_AFFECT = 0.45;
	float suja = poeira * (smoothstep(0.35, 1.0, feitio.b) * 0.7 + smoothstep(0.35, 0.95, media) * 0.16);
	// Quem rolou no chão tem terra na roupa inteira, e não só na barra.
	suja += smoothstep(0.75, 1.0, poeira) * smoothstep(0.38, 0.66, 0.55 * media + 0.45 * grande) * 0.55;
	cor = mix(cor, vec3(0.45, 0.35, 0.25) * (0.7 + 0.5 * t), clamp(suja, 0.0, 0.75));
	float molhado = 0.0;
	if (ensanguentado > 0.0) {
		float onde = smoothstep(0.5, 0.7, UV2.y) * (feitio.g > 0.5 ? 0.62 : 1.0);
		float encharca = 0.5 * grande + 0.32 * media + 0.18 * texture(ruido, UV * 9.0).r;
		float limite = 1.0 - ensanguentado * onde * 0.72;
		molhado = smoothstep(limite, limite + 0.05, encharca + 0.12);
		// A orla é mais clara, onde o pano só puxou a umidade.
		float orla = smoothstep(limite - 0.05, limite + 0.01, encharca + 0.12);
		cor = mix(cor, cor * vec3(0.72, 0.36, 0.3), orla);
		cor = mix(cor, vec3(0.2, 0.012, 0.014) * (0.55 + 0.7 * t), molhado * 0.93);
	}
	ALBEDO = cor;
	float h = texture(ruido, UV * vec2(2.4, 1.1)).r;
	float hx = texture(ruido, UV * vec2(2.4, 1.1) + vec2(0.006, 0.0)).r;
	float hy = texture(ruido, UV * vec2(2.4, 1.1) + vec2(0.0, 0.006)).r;
	vec3 n = texture(trama_relevo, UV * escala).rgb * 2.0 - 1.0;
	n.xy += vec2(h - hx, h - hy) * 0.4;
	NORMAL_MAP = n * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = forca;
	ROUGHNESS = mix(0.92, 0.5, molhado);
	SPECULAR = mix(0.22, 0.4, molhado);
	BACKLIGHT = cor * 0.12;
}
