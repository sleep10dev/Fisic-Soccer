shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform vec3 grass_light : source_color = vec3(0.145, 0.44, 0.235);
uniform vec3 grass_dark : source_color = vec3(0.105, 0.375, 0.195);
uniform vec3 line_color : source_color = vec3(0.93, 0.96, 0.90);
uniform float half_w = 32.0;
uniform float half_l = 50.0;
uniform float line_w = 0.16;

float sd_box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

float ring(float dist, float w) {
	return 1.0 - smoothstep(w * 0.5, w * 0.5 + 0.07, abs(dist));
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(half_w * 2.0, half_l * 2.0);

	float stripe = step(0.5, fract(p.y / 7.5));
	vec3 col = mix(grass_dark, grass_light, stripe);
	float grain = fract(sin(dot(floor(p * 9.0), vec2(12.9898, 78.233))) * 43758.5453);
	col *= 0.94 + grain * 0.11;
	col *= 0.97 + 0.06 * cos(p.x * 0.55) * cos(p.y * 0.31);

	float m = 0.0;
	m = max(m, ring(abs(abs(p.x) - half_w), line_w));
	m = max(m, ring(abs(abs(p.y) - half_l), line_w));
	m = max(m, ring(p.y, line_w));

	float center_ring = ring(length(p) - 9.15, line_w) * step(length(p), 9.45);
	m = max(m, center_ring);
	m = max(m, 1.0 - smoothstep(0.13, 0.22, length(p)));

	vec2 pen_c = vec2(0.0, half_l - 8.25);
	float pen = ring(sd_box(p - pen_c, vec2(20.15, 8.25)), line_w) * step(abs(p.y), half_l - 0.3);
	m = max(m, pen);
	pen_c = vec2(0.0, -half_l + 8.25);
	pen = ring(sd_box(p - pen_c, vec2(20.15, 8.25)), line_w) * step(abs(p.y), half_l - 0.3);
	m = max(m, pen);

	vec2 ga_c = vec2(0.0, half_l - 2.75);
	float ga = ring(sd_box(p - ga_c, vec2(9.16, 2.75)), line_w) * step(abs(p.y), half_l - 0.3);
	m = max(m, ga);
	ga_c = vec2(0.0, -half_l + 2.75);
	ga = ring(sd_box(p - ga_c, vec2(9.16, 2.75)), line_w) * step(abs(p.y), half_l - 0.3);
	m = max(m, ga);

	vec2 spot = vec2(0.0, half_l - 11.0);
	m = max(m, 1.0 - smoothstep(0.13, 0.22, length(p - spot)));
	spot = vec2(0.0, -half_l + 11.0);
	m = max(m, 1.0 - smoothstep(0.13, 0.22, length(p - spot)));

	float arc_top = ring(length(p - vec2(0.0, half_l - 11.0)) - 7.32, line_w) * step(p.y, half_l - 16.5) * step(0.0, p.y);
	m = max(m, arc_top);
	float arc_bot = ring(length(p - vec2(0.0, -half_l + 11.0)) - 7.32, line_w) * step(-half_l + 16.5, p.y) * step(p.y, 0.0);
	m = max(m, arc_bot);

	float corners = 0.0;
	corners = max(corners, ring(length(p - vec2(half_w, half_l)) - 1.0, line_w));
	corners = max(corners, ring(length(p - vec2(-half_w, half_l)) - 1.0, line_w));
	corners = max(corners, ring(length(p - vec2(half_w, -half_l)) - 1.0, line_w));
	corners = max(corners, ring(length(p - vec2(-half_w, -half_l)) - 1.0, line_w));
	corners *= step(abs(p.x), half_w) * step(abs(p.y), half_l);
	m = max(m, corners);

	col = mix(col, line_color, clamp(m, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = mix(0.94, 0.72, m);
	SPECULAR = 0.22;
}
