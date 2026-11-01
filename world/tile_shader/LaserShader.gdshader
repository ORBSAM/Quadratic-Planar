shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.15, 0.2, 1.0);
uniform float intensity = 3.0;
uniform float pulse_speed = 12.0;
uniform float flicker = 0.12;

varying float along;

void vertex() {
	along = VERTEX.y;   // distance along the cylinder's axis
}

void fragment() {
	// Facing ratio: 1 at the center of the tube, 0 at the silhouette edge
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float core = pow(facing, 6.0);
	float halo = pow(facing, 1.5);

	float stream = 0.85 + 0.15 * sin(along * 6.0 - TIME * pulse_speed);
	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 60.0));

	vec3 col = glow_color.rgb * halo + core_color.rgb * core;
	ALBEDO = col * intensity * stream * fl;
	ALPHA = clamp(halo, 0.0, 1.0);
}