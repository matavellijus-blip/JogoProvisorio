shader_type spatial;
// Fita de 24 pedaços que passa pelos últimos lugares da lâmina. Os pontos vêm de scripts/rastro_da_arma.gd.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

uniform vec3 cor : source_color = vec3(1.0, 0.95, 0.86);
uniform float forca = 0.4;
/// Ponta e meio da lâmina em cada momento; w é a visibilidade.
uniform vec4 pontas[25];
uniform vec4 meios[25];

varying float visivel;

void vertex() {
	int i = int(round(UV.x * 24.0));
	vec4 p = mix(meios[i], pontas[i], UV.y);
	VERTEX = p.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	visivel = p.w * (1.0 - UV.x);
}

void fragment() {
	ALBEDO = cor;
	ALPHA = forca * visivel * UV.y * UV.y;
}
