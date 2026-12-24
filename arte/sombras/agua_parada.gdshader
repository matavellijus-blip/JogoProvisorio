shader_type spatial;
// Água de tanque: escura e funda, com ondas que saem de onde o jorro cai.
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 funda : source_color = vec3(0.06, 0.1, 0.1);
uniform vec3 rasa : source_color = vec3(0.2, 0.26, 0.23);
/// Onde o jorro cai (x e z do mundo) e a força das ondas. Força zero: água quase parada.
uniform vec3 queda = vec3(47.4, -1.86, 1.0);

varying vec3 lugar;

float marola(vec2 p) {
	return texture(ruido, p * 0.5 + vec2(TIME * 0.05, 0.0)).r + texture(ruido, p * 0.9 - vec2(0.0, TIME * 0.06)).r;
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = lugar.xz;
	float e = 0.06;
	float aqui = marola(p);
	vec2 inclina = vec2(marola(p + vec2(e, 0.0)) - aqui, marola(p + vec2(0.0, e)) - aqui) * (0.1 + 0.25 * queda.z);
	// Anéis em volta de onde o jorro cai.
	vec2 fora = p - queda.xy;
	float d = max(length(fora), 0.001);
	inclina += fora / d * cos(d * 40.0 - TIME * 11.0) * exp(-d * 2.6) * 0.16 * queda.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-inclina.x, 1.0, -inclina.y)), 0.0)).xyz);
	float espuma = smoothstep(0.22, 0.05, distance(p, queda.xy) + (texture(ruido, p * 5.0 + TIME * 0.6).r - 0.5) * 0.22) * queda.z;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(mix(funda, rasa, fresnel), vec3(0.75, 0.8, 0.8), espuma * 0.6);
	ROUGHNESS = mix(0.06, 0.5, espuma);
	SPECULAR = 0.6;
}
