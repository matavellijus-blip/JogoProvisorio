shader_type spatial;
// Panos da rua, com a luz do sol passando por eles.
// Toldo: a malha já vem com o caimento, e o vento só a empurra. Varal: um plano de 1 m vira lençol ou túnica estendida.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform bool no_varal = false;
uniform float escala = 1.0;
instance uniform vec3 tinta : source_color, instance_index(0) = vec3(0.8, 0.72, 0.58);
/// Listras do toldo: cor e largura em metros (largura zero = liso).
instance uniform vec4 listra : source_color, instance_index(1) = vec4(0.8, 0.72, 0.58, 0.0);
/// Varal: largura e altura do pano, 1 se for uma túnica, e a sorte de cada um.
instance uniform vec4 feitio : instance_index(2) = vec4(1.0, 1.0, 0.0, 0.0);

varying vec2 no_pano;
varying vec2 metros;

float sopro(float x, float t) {
	return 0.55 + 0.3 * sin(t * 0.7 + x * 0.12) + 0.15 * sin(t * 1.9 + x * 0.3);
}

float onda(vec2 p, float queda, float t) {
	float rugas = sin(p.x * 13.0 + feitio.w * 40.0) * 0.016 + sin(p.x * 7.0 + p.y * 2.0 + feitio.w * 17.0) * 0.022;
	float vento = sin(p.x * 3.4 - t * 2.2 + p.y * 2.7 + feitio.w * 9.0) * 0.6 + sin(p.x * 7.7 - t * 3.6 + p.y * 4.0) * 0.22 + 0.5;
	return rugas * min(queda * 3.0, 1.0) + vento * 0.15 * queda * sopro(feitio.w * 30.0, t);
}

void vertex() {
	no_pano = UV;
	if (no_varal) {
		float t = TIME + feitio.w * 20.0;
		vec2 p = vec2(VERTEX.x * feitio.x, -UV.y * feitio.y);
		float aqui = onda(p, UV.y, t);
		float d = 0.02;
		float ao_lado = onda(p + vec2(d, 0.0), UV.y, t);
		float abaixo = onda(p - vec2(0.0, d), min(UV.y + d / feitio.y, 1.0), t);
		NORMAL = normalize(vec3(-(ao_lado - aqui) / d, (abaixo - aqui) / d, 1.0));
		TANGENT = vec3(1.0, 0.0, 0.0);
		BINORMAL = vec3(0.0, 1.0, 0.0);
		VERTEX = vec3(p.x, p.y + aqui * 0.2 * UV.y, aqui);
		metros = p;
	} else {
		vec3 lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		// O meio do toldo sobe e desce; a parede e a vara o seguram.
		float solto = sin(clamp(VERTEX.z / 2.05, 0.0, 1.0) * PI) + smoothstep(2.0, 2.12, VERTEX.z) * 0.5;
		VERTEX.y += solto * 0.022 * sin(lugar.x * 1.6 - TIME * 2.4) * sopro(lugar.x, TIME);
		metros = VERTEX.xz;
	}
}

void fragment() {
	if (no_varal && feitio.z > 0.5) {
		// Túnica estendida: mangas em cima, corpo que abre para baixo e a gola.
		vec2 p = vec2(abs(no_pano.x - 0.5) * 2.0, no_pano.y);
		float corpo = 0.5 + 0.14 * p.y;
		bool manga = p.y < 0.27 + 0.03 * sin(p.x * 9.0);
		if ((!manga && p.x > corpo) || length(vec2(p.x * feitio.x * 0.5, p.y * feitio.y)) < 0.085) {
			discard;
		}
	}
	vec3 trama = texture(cor, UV * escala * (no_varal ? feitio.xy : vec2(1.0))).rgb;
	float t = dot(trama, vec3(0.33));
	vec3 base = tinta;
	if (listra.a > 0.0) {
		base = mix(base, listra.rgb, step(0.5, fract(metros.x / (listra.a * 2.0))));
	}
	float mancha = texture(ruido, metros * 0.31 + feitio.w).r;
	float queimado = texture(ruido, metros * vec2(1.3, 0.2) + 0.4).r;
	base *= (0.6 + 0.6 * t) * (0.8 + 0.4 * mancha);
	base = mix(base, vec3(dot(base, vec3(0.4))) * vec3(1.05, 0.98, 0.85), smoothstep(0.45, 0.8, queimado) * 0.35);
	ALBEDO = base;
	NORMAL_MAP = texture(relevo, UV * escala * (no_varal ? feitio.xy : vec2(1.0))).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
	BACKLIGHT = base * (no_varal ? 0.75 : 0.6);
}
