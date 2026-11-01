shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.8, 0.92, 1.0, 1.0);
uniform float fill_alpha = 0.10;     // how translucent the center is
uniform float rim_alpha = 0.80;      // how visible the edge is
uniform float rim_width = 0.14;      // thickness of the border band
uniform float iridescence = 0.5;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);

	float shape = 1.0 - smoothstep(0.98, 1.0, r);

	// Border band: strongest at the edge, fading inward
	float rim = smoothstep(1.0 - rim_width, 0.97, r) * shape;

	// Thin-film color shifting around the rim
	vec3 film = hue(fract(atan(p.y, p.x) / TAU + r * 0.3 + TIME * 0.04));
	vec3 rim_col = mix(tint.rgb, film, iridescence);

	// Highlights: a bigger soft one and a small sharp one, top-left
	float h1 = smoothstep(0.35, 0.0, length((p - vec2(-0.42, -0.48)) * vec2(1.0, 1.8)));
	float h2 = smoothstep(0.10, 0.0, length(p - vec2(-0.22, -0.68)));

	float a = fill_alpha * shape;                 // faint translucent center
	a += rim * rim_alpha;                         // visible border
	a += (h1 * 0.35 + h2 * 0.6) * shape;          // highlights

	vec3 col = mix(tint.rgb, rim_col, rim);
	col = mix(col, vec3(1.0), clamp(h1 * 0.6 + h2, 0.0, 1.0));

	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}