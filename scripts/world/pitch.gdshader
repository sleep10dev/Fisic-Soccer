shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform vec3 grass_dark : source_color = vec3(0.082, 0.240, 0.118);
uniform vec3 grass_mid : source_color = vec3(0.108, 0.300, 0.148);
uniform vec3 grass_light : source_color = vec3(0.140, 0.352, 0.172);
uniform vec3 line_color : source_color = vec3(0.80, 0.84, 0.78);
uniform float half_w = 32.0;
uniform float half_l = 50.0;
uniform float line_w = 0.13;
uniform float stripe_period = 6.4;
uniform sampler2D grass_micro : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float micro_scale = 2.1;
uniform float micro_strength = 1.2;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += vnoise(p) * amp;
		p = p * 2.03 + vec2(11.7, 27.3);
		amp *= 0.5;
	}
	return v;
}

float sd_box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Constant screen-space line width: the painted stripe never thins out to
// a shimmering hairline in the distance nor explodes up close.
float line_mask(float dist, float width, float aa) {
	float w = max(width * 0.5, aa * 0.65);
	return 1.0 - smoothstep(w - aa, w + aa, abs(dist));
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(half_w * 2.0, half_l * 2.0);
	float px = max(max(fwidth(p.x), fwidth(p.y)), 0.0004);

	// --- Base turf: large scale health/colour variation -------------------
	float broad = fbm(p * 0.055);
	float clump = fbm(p * 0.30 + vec2(17.0, 4.0));
	vec3 col = mix(grass_dark, grass_light, clamp(0.42 + broad * 0.62, 0.0, 1.0));

	// --- Mowing stripes ---------------------------------------------------
	float wobble = (vnoise(p * 0.045) - 0.5) * 0.10;
	float band = smoothstep(0.26, 0.74, fract(p.y / stripe_period + wobble));
	col *= mix(0.885, 1.115, band);
	col = mix(col, grass_mid, (1.0 - band) * 0.10);

	// --- Blades and mow grain, faded by pixel footprint to kill shimmer ---
	float near_fade = 1.0 - smoothstep(0.012, 0.085, px);
	float mid_fade = 1.0 - smoothstep(0.09, 0.55, px);
	float blades = vnoise(vec2(p.x * 16.0, p.y * 22.0)) + vnoise(vec2(p.x * 34.0, p.y * 41.0)) - 1.0;
	float tips = vnoise(vec2(p.x * 62.0, p.y * 88.0)) - 0.5;
	float grain = vnoise(vec2(p.x * 2.1, p.y * 46.0)) - 0.5;
	col *= 1.0 + blades * 0.26 * near_fade + tips * 0.13 * near_fade + grain * 0.035 * near_fade;
	vec3 tint_mix = mix(vec3(0.94, 1.0, 0.96), vec3(1.0, 1.02, 0.92), vnoise(p * 3.7));
	col *= mix(vec3(1.0), tint_mix, near_fade * 0.6);
	col *= 1.0 + (clump - 0.5) * 0.26 * mid_fade;
	col *= 0.965 + 0.07 * smoothstep(0.0, 1.0, broad);

	// --- Wear: goal mouths and touchlines ---------------------------------
	vec2 goal_a = vec2(0.0, half_l - 3.5);
	vec2 goal_b = vec2(0.0, -half_l + 3.5);
	float wear_goal = max(1.0 - length((p - goal_a) / vec2(11.0, 7.5)), 1.0 - length((p - goal_b) / vec2(11.0, 7.5)));
	float edge_wear = 1.0 - smoothstep(0.0, 4.0, abs(abs(p.x) - (half_w - 2.0)));
	float wear = clamp(wear_goal * 0.42 + edge_wear * 0.12, 0.0, 0.55);
	col = mix(col, col * vec3(1.10, 0.99, 0.84), wear);

	// --- Field markings ---------------------------------------------------
	float aa = max(px * 0.55, 0.004);
	float m = 0.0;
	m = max(m, line_mask(abs(abs(p.x) - half_w), line_w, aa));
	m = max(m, line_mask(abs(abs(p.y) - half_l), line_w, aa));
	m = max(m, line_mask(p.y, line_w, aa));

	float center_ring = line_mask(length(p) - 9.15, line_w, aa) * step(length(p), 9.45);
	m = max(m, center_ring);
	m = max(m, 1.0 - smoothstep(0.10 - aa, 0.13 + aa, length(p)));

	vec2 pen_c = vec2(0.0, half_l - 8.25);
	float pen = line_mask(sd_box(p - pen_c, vec2(20.15, 8.25)), line_w, aa) * step(abs(p.y), half_l - 0.3);
	m = max(m, pen);
	pen_c = vec2(0.0, -half_l + 8.25);
	pen = line_mask(sd_box(p - pen_c, vec2(20.15, 8.25)), line_w, aa) * step(abs(p.y), half_l - 0.3);
	m = max(m, pen);

	vec2 ga_c = vec2(0.0, half_l - 2.75);
	float ga = line_mask(sd_box(p - ga_c, vec2(9.16, 2.75)), line_w, aa) * step(abs(p.y), half_l - 0.3);
	m = max(m, ga);
	ga_c = vec2(0.0, -half_l + 2.75);
	ga = line_mask(sd_box(p - ga_c, vec2(9.16, 2.75)), line_w, aa) * step(abs(p.y), half_l - 0.3);
	m = max(m, ga);

	vec2 spot = vec2(0.0, half_l - 11.0);
	m = max(m, 1.0 - smoothstep(0.10 - aa, 0.13 + aa, length(p - spot)));
	spot = vec2(0.0, -half_l + 11.0);
	m = max(m, 1.0 - smoothstep(0.10 - aa, 0.13 + aa, length(p - spot)));

	float arc_top = line_mask(length(p - vec2(0.0, half_l - 11.0)) - 7.32, line_w, aa) * step(p.y, half_l - 16.5) * step(0.0, p.y);
	m = max(m, arc_top);
	float arc_bot = line_mask(length(p - vec2(0.0, -half_l + 11.0)) - 7.32, line_w, aa) * step(-half_l + 16.5, p.y) * step(p.y, 0.0);
	m = max(m, arc_bot);

	float corners = 0.0;
	corners = max(corners, line_mask(length(p - vec2(half_w, half_l)) - 1.0, line_w, aa));
	corners = max(corners, line_mask(length(p - vec2(-half_w, half_l)) - 1.0, line_w, aa));
	corners = max(corners, line_mask(length(p - vec2(half_w, -half_l)) - 1.0, line_w, aa));
	corners = max(corners, line_mask(length(p - vec2(-half_w, -half_l)) - 1.0, line_w, aa));
	corners *= step(abs(p.x), half_w) * step(abs(p.y), half_l);
	m = max(m, corners);

	float paint = clamp(m, 0.0, 1.0);
	// Chalk is never a sterile pure white: dust, wear and tiny gaps.
	float chalk_grain = vnoise(p * 3.1) * 0.06 + vnoise(p * 0.6) * 0.05;
	vec3 chalk = line_color * (0.93 + chalk_grain) * mix(1.0, 0.94, wear);
	col = mix(col, chalk, paint);

	// --- Surface response -------------------------------------------------
	vec3 micro = texture(grass_micro, p / micro_scale).rgb;
	float bump = clamp(micro_strength * mid_fade * 0.85 + 0.18, 0.0, 1.0) * (1.0 - paint);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), micro, bump);
	NORMAL_MAP_DEPTH = mix(0.9, 0.25, paint);

	ALBEDO = col;
	ROUGHNESS = mix(0.90, 0.68, paint) - blades * 0.025 * near_fade;
	SPECULAR = mix(0.22, 0.32, paint);
	AO = mix(0.93 + broad * 0.07, 1.0, paint);
	AO_LIGHT_AFFECT = 0.25;
}
