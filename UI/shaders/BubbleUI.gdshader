shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.75, 0.88, 1.0, 1.0);
uniform vec4 ink : source_color = vec4(0.1, 0.15, 0.3, 1.0);
uniform float refract_strength = 0.03;
uniform float rim_power = 3.0;
uniform float iridescence = 0.4;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float z = sqrt(max(1.0 - r * r, 0.0));
	float edge = 1.0 - smoothstep(0.97, 1.0, r);

	vec2 suv = SCREEN_UV + p * refract_strength * (1.0 - z);
	vec3 col = mix(texture(screen_tex, suv).rgb, tint.rgb, 0.2);

	float fres = pow(1.0 - z, rim_power);
	col += hue(fract(atan(p.y, p.x) / TAU + r * 0.5 + TIME * 0.05)) * fres * iridescence;

	float spec = smoothstep(0.3, 0.0, length((p - vec2(-0.4, -0.45)) * vec2(1.0, 1.6)));
	col += spec * 0.9;

	float ring = smoothstep(0.90, 0.93, r) * (1.0 - smoothstep(0.96, 0.99, r));
	col = mix(col, ink.rgb, ring * 0.8);

	COLOR = vec4(col, edge);
}