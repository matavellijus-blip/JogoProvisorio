shader_type spatial;
// Fumaça de partículas: fiapos macios, que somem antes de cortar o chão ou as paredes.
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never, unshaded;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform float maciez = 0.35;

varying float semente;

void vertex() {
	mat4 giro = mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	mat4 frente = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	frente = frente * giro * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * frente;
	semente = fract(INSTANCE_CUSTOM.x * 1.37 + float(INSTANCE_ID) * 0.173);
}

void fragment() {
	float meio = smoothstep(0.5, 0.08, length(UV - 0.5));
	float fiapo = texture(ruido, UV * 0.55 + semente).r;
	float z = texture(fundo, SCREEN_UV).r;
	vec4 atras = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float perto = clamp((VERTEX.z - atras.z / atras.w) / maciez, 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * meio * smoothstep(0.3, 0.75, fiapo) * perto;
}
