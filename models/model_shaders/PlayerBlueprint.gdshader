shader_type spatial;
render_mode cull_back;

uniform vec4 fill_color : source_color = vec4(0.05, 0.22, 0.55, 1.0);
uniform vec4 line_color : source_color = vec4(0.85, 0.93, 1.0, 1.0);
uniform float half_size = 0.5;       // half the mesh size
uniform float edge_width = 0.045;
uniform float grid_div = 4.0;        // grid cells per face
uniform float grid_width = 0.02;
uniform float grid_strength = 0.35;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec3 d = vec3(half_size) - abs(lpos);

	// Edge: close to the boundary on at least two axes
	float e = step(d.x, edge_width) + step(d.y, edge_width) + step(d.z, edge_width);
	float edge = step(2.0, e);

	// Face grid: use the two axes that lie across the face
	vec2 uv;
	if (d.x <= d.y && d.x <= d.z) uv = lpos.yz;
	else if (d.y <= d.z)          uv = lpos.xz;
	else                          uv = lpos.xy;
	vec2 g = abs(fract(uv / (half_size * 2.0) * grid_div + 0.5) - 0.5);
	float grid = 1.0 - step(grid_width * grid_div, min(g.x, g.y));

	vec3 col = fill_color.rgb;
	col = mix(col, line_color.rgb, grid * grid_strength);
	col = mix(col, line_color.rgb, edge);

	ALBEDO = col;
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}