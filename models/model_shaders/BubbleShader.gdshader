shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.8, 0.92, 1.0, 1.0);
uniform float base_alpha = 0.04;
uniform float rim_alpha = 0.7;
uniform float iridescence = 0.5;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 film = hue(fract(f * 0.8 + TIME * 0.05));
	ALBEDO = mix(tint.rgb, film, iridescence * f);
	ALPHA = clamp(base_alpha + f * rim_alpha, 0.0, 1.0);
	ROUGHNESS = 0.05;
	SPECULAR = 1.0;
}