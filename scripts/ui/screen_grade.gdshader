shader_type canvas_item;

uniform float vignette : hint_range(0.0, 1.0) = 0.38;
uniform float warmth : hint_range(0.0, 0.2) = 0.035;
uniform float grain : hint_range(0.0, 0.1) = 0.012;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = distance(uv, vec2(0.5));
	float v = smoothstep(0.34, 0.82, d) * vignette;
	vec3 tint = vec3(warmth, warmth * 0.75, 0.0);
	float n = (hash(floor(uv * 900.0) + floor(TIME * 18.0)) - 0.5) * grain;
	COLOR = vec4(tint + vec3(n), v + abs(n) * 0.4);
}
