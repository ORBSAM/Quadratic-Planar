shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.10, 0.12, 0.16, 1.0);
uniform float strength = 0.18;
uniform float radius = 0.75;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float v = smoothstep(radius, 1.5, length(p));
	COLOR = vec4(tint.rgb, v * strength);
}