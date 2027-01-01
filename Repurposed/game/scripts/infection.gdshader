shader_type spatial;
render_mode cull_disabled;

uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 suit_color : source_color = vec4(1.0);
uniform bool has_fabric = false;
uniform bool has_normal = false;
uniform float infection : hint_range(0.0, 1.0) = 0.0;
uniform float collapse : hint_range(0.0, 1.0) = 0.0;

varying vec3 suit_position;

void vertex() {
	suit_position = VERTEX;
}

void fragment() {
	vec3 position = suit_position;
	float spread = abs(position.y - 1.38) * .63;
	float cells = sin(position.x * 34.0 + sin(position.y * 13.0) * 2.6)
		* sin(position.y * 42.0 + position.z * 31.0 + sin(position.x * 18.0) * 2.1);
	float vessels = 1.0 - smoothstep(.016, .17, abs(cells - .14));
	float grain = sin(dot(position, vec3(29.4, 39.1, 20.5)));
	float front = spread + .08 * grain;
	float affected = smoothstep(front - .065, front + .10, infection * 1.17 - .08);
	vec3 original = suit_color.rgb;
	if (has_fabric) {
		original *= texture(fabric, UV).rgb;
	}
	if (has_normal) {
		NORMAL_MAP = texture(fabric_normal, UV).rgb;
		NORMAL_MAP_DEPTH = .4;
	}
	if (collapse > 0.0 && collapse > .51 + grain * .22 + cells * .23) {
		discard;
	}
	vec3 tissue = mix(vec3(.057, .012, .012), vec3(.31, .039, .013), vessels);
	ALBEDO = mix(original, tissue, affected * .87);
	ROUGHNESS = mix(.7, .32, affected);
	EMISSION = vec3(.26, .044, .012) * vessels * affected * (.75 + .25 * sin(TIME * 6.0));
}
