shader_type spatial;
// Mármore (ou bronze) talhado. A pedra vem de três lados, sem emenda, e as cores do modelo dizem onde a sujeira
// se junta (vermelho) e onde a pedra está partida (verde).
render_mode diffuse_burley;

uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tinta : source_color = vec4(0.86, 0.82, 0.74, 1.0);
uniform vec4 sujeira : source_color = vec4(0.3, 0.23, 0.16, 1.0);
uniform vec4 partida : source_color = vec4(0.95, 0.94, 0.92, 1.0);
uniform float escala = 0.9;
uniform float lisura : hint_range(0.0, 1.0) = 0.42;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float fundo_do_relevo : hint_range(0.0, 1.0) = 0.25;
uniform float quanto_sujo : hint_range(0.0, 1.5) = 0.9;

varying vec3 lugar;
varying vec3 lado;

void vertex() {
	lugar = VERTEX + (MODEL_MATRIX[3].xyz) * 0.37;
	lado = NORMAL;
	TANGENT = normalize(cross(NORMAL, abs(NORMAL.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	BINORMAL = cross(NORMAL, TANGENT);
}

vec3 dos_tres_lados(sampler2D imagem, vec3 p, vec3 quanto) {
	return texture(imagem, p.zy).rgb * quanto.x + texture(imagem, p.xz).rgb * quanto.y + texture(imagem, p.xy).rgb * quanto.z;
}

float ruido_dos_tres_lados(vec3 p, vec3 quanto) {
	return texture(ruido, p.zy).r * quanto.x + texture(ruido, p.xz).r * quanto.y + texture(ruido, p.xy).r * quanto.z;
}

void fragment() {
	vec3 quanto = pow(abs(normalize(lado)), vec3(5.0));
	quanto /= quanto.x + quanto.y + quanto.z;
	vec3 p = lugar * escala;
	float fundo = COLOR.r;
	float quebra = smoothstep(0.35, 0.65, COLOR.g);
	vec3 veio = dos_tres_lados(cor, p, quanto);
	float mancha = ruido_dos_tres_lados(p * 0.7, quanto);
	// Só um pouco do veio: a imagem tem emendas de placa, que uma estátua não teria.
	vec3 pedra = mix(vec3(0.92), veio * 1.25, 0.22) * mix(0.9, 1.06, mancha) * tinta.rgb;
	float suja = clamp((fundo * 1.1 + (mancha - 0.55) * 0.5) * quanto_sujo, 0.0, 1.0);
	pedra = mix(pedra, pedra * sujeira.rgb * 1.9, suja * 0.75);
	float aspera = ruido_dos_tres_lados(p * 5.0, quanto);
	pedra = mix(pedra, partida.rgb * mix(0.72, 1.0, aspera), quebra);
	ALBEDO = pedra;
	METALLIC = metal * (1.0 - 0.6 * suja);
	ROUGHNESS = mix(clamp(lisura + 0.35 * suja + 0.16 * (mancha - 0.5), 0.05, 1.0), 0.92, quebra);
	SPECULAR = 0.5;
	AO = 1.0 - 0.75 * fundo * (1.0 - quebra);
	AO_LIGHT_AFFECT = 0.35;
	NORMAL_MAP = texture(relevo, quanto.z > 0.5 ? p.xy : (quanto.x > 0.5 ? p.zy : p.xz)).rgb;
	NORMAL_MAP_DEPTH = fundo_do_relevo + quebra;
}
