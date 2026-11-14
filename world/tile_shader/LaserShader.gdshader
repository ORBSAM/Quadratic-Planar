shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(1.0, 0.92, 0.92, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.1, 0.15, 1.0);
uniform float core_boost = 1.6;     // >1.0 makes the core bloom
uniform float pulse_speed = 12.0;
uniform float flicker = 0.12;

varying float along;

void vertex() {
	along = VERTEX.y;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float core = pow(facing, 5.0);
	float halo = pow(facing, 1.2);

	float stream = 0.9 + 0.1 * sin(along * 6.0 - TIME * pulse_speed);
	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 60.0));

	vec3 col = mix(glow_color.rgb, core_color.rgb * core_boost, core);
	ALBEDO = col * stream * fl;
	ALPHA = clamp(0.35 + halo * 0.65, 0.0, 1.0);   // stays visible even at the silhouette edge
}