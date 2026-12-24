shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
/// Tufos de capim que o vento balança. A cor muda de um tufo para outro e a ponta deixa passar a luz.
/// Na malha, UV.y vai de 0 na raiz até 1 na ponta.

uniform vec3 raiz : source_color = vec3(0.2, 0.15, 0.07);
uniform vec3 ponta : source_color = vec3(0.62, 0.5, 0.26);
uniform vec3 outra_ponta : source_color = vec3(0.4, 0.4, 0.2);
uniform float vento = 0.05;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;

varying float mistura;

void vertex() {
	vec3 onde = MODEL_MATRIX[3].xyz;
	float rajada = textureLod(ruido, onde.xz * 0.02 + vec2(TIME * 0.035, TIME * 0.012), 0.0).r;
	float quanto = UV.y * UV.y * vento * (0.4 + 2.2 * rajada);
	vec3 no_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	no_mundo.x += quanto * (1.0 + 0.5 * sin(TIME * 2.6 + onde.x * 1.7 + onde.z * 2.3));
	no_mundo.z += quanto * 0.4 * cos(TIME * 2.1 + onde.x * 2.9);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(no_mundo, 1.0)).xyz;
	mistura = textureLod(ruido, onde.xz * 0.043, 0.0).r;
	// A luz pega o capim como pega o chão, sem lâminas pretas.
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.7));
}

void fragment() {
	vec3 alto = mix(ponta, outra_ponta, smoothstep(0.35, 0.65, mistura));
	ALBEDO = mix(raiz, alto, smoothstep(0.0, 0.8, UV.y));
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = alto * 0.55 * UV.y;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
