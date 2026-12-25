shader_type spatial;
// Chama num plano que sempre olha para a câmera.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 miolo : source_color = vec3(1.0, 0.86, 0.5);
uniform vec3 ponta : source_color = vec3(1.0, 0.26, 0.04);
uniform float brilho = 3.2;
/// Para que lado o vento ou o sopro a empurra.
instance uniform float inclinada : instance_index(0) = 0.0;

void vertex() {
	mat4 frente = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	frente = frente * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = frente;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float sobe = texture(ruido, vec2(UV.x * 0.5, UV.y * 0.32 + TIME * 0.62)).r;
	float lambe = texture(ruido, vec2(UV.x * 1.1 + 0.4, UV.y * 0.7 + TIME * 1.15)).r;
	float onda = (sobe - 0.5) * 1.5 + (lambe - 0.5) * 0.7;
	p.x += onda * p.y * 0.9 - inclinada * p.y * 1.4;
	float largura = 0.62 * pow(max(1.0 - p.y, 0.0), 0.75) * smoothstep(-0.08, 0.16, p.y);
	float corpo = smoothstep(largura, largura * 0.25, abs(p.x)) * smoothstep(0.98, 0.35, p.y + (lambe - 0.35) * 0.7);
	ALBEDO = mix(ponta, miolo, smoothstep(0.25, 0.9, corpo * (1.15 - p.y * 0.7))) * brilho;
	ALPHA = clamp(corpo, 0.0, 1.0);
}
