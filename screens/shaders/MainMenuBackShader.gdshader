shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur : hint_range(0.0, 5.0) = 2.5;
uniform vec4 tint : source_color = vec4(0.62, 0.65, 0.70, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, blur).rgb;
	COLOR = vec4(mix(c, tint.rgb, tint_amount), 1.0);
}