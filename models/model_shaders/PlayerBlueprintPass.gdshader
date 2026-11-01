shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 outline_color : source_color = vec4(0.02, 0.08, 0.22, 1.0);
uniform float grow = 1.07;

void vertex() {
	VERTEX *= grow;   // scaling about the center keeps cube corners closed
}

void fragment() {
	ALBEDO = outline_color.rgb;
}