shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;

// Procedural goal netting: the supplied net geometry has no usable UVs, so the
// mesh lattice is generated from world position projected on the local plane.

uniform vec3 net_color : source_color = vec3(0.80, 0.83, 0.82);
uniform float cell = 0.105;
uniform float thread = 0.0045;
uniform float opacity = 0.74;
uniform float backlight = 0.22;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float lattice(vec2 q) {
	vec2 g = abs(fract(q / cell + 0.5) - 0.5) * cell;
	return min(g.x, g.y);
}

void fragment() {
	vec3 n = abs(normalize(wnorm));
	float d = lattice(wpos.yz) * n.x + lattice(wpos.xz) * n.y + lattice(wpos.xy) * n.z;
	float px = max(length(fwidth(wpos)), 0.0005);
	float w = thread + px * 0.85;
	float line = 1.0 - smoothstep(w * 0.45, w, d);
	// Fade into a faint veil at distance instead of shimmering into moire.
	float far = smoothstep(0.025, 0.08, px);
	float a = mix(line, 0.05, far * 0.95) * opacity;

	ALBEDO = net_color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.18;
	BACKLIGHT = net_color * backlight;
	ALPHA = clamp(a, 0.0, 1.0);
}
