shader_type canvas_item;

uniform vec4 line : source_color = vec4(0.35, 0.55, 0.80, 1.0);
uniform float cell = 28.0;
uniform float minor_alpha = 0.14;
uniform float major_alpha = 0.28;   // every 4th line

void fragment() {
	vec2 p = FRAGCOORD.xy / cell;
	vec2 d = abs(fract(p + 0.5) - 0.5) * cell;           // pixel distance to nearest line
	float minor = 1.0 - smoothstep(0.0, 1.0, min(d.x, d.y));

	vec2 pm = FRAGCOORD.xy / (cell * 4.0);
	vec2 dm = abs(fract(pm + 0.5) - 0.5) * cell * 4.0;
	float major = 1.0 - smoothstep(0.0, 1.5, min(dm.x, dm.y));

	float a = max(minor * minor_alpha, major * major_alpha);
	COLOR.rgb = mix(COLOR.rgb, line.rgb, a);
}