shader_type spatial;
render_mode diffuse_burley;

uniform vec3 base_color : source_color = vec3(0.95, 0.95, 0.93);
uniform vec3 blue_panel : source_color = vec3(0.035, 0.16, 0.58);
uniform vec3 green_panel : source_color = vec3(0.04, 0.52, 0.22);
uniform vec3 yellow_panel : source_color = vec3(0.98, 0.76, 0.10);

varying vec3 obj_normal;

void vertex() {
	obj_normal = NORMAL;
}

void fragment() {
	vec3 n = normalize(obj_normal);
	float lon = atan(n.z, n.x);
	float lat = asin(clamp(n.y, -1.0, 1.0));

	float blue_wave = sin(lon * 2.0 + lat * 3.4 + 1.1);
	float blue = smoothstep(0.72, 0.88, blue_wave);
	blue *= smoothstep(-0.45, 0.25, sin(lon * 1.4 - lat * 0.8 + 0.4));

	float green_wave = sin(lon * 3.1 - lat * 2.3 + 2.2);
	float green = smoothstep(0.70, 0.87, green_wave);

	float yellow = smoothstep(0.86, 0.965, sin(lon * 4.3 + lat * 5.1 - 0.7));

	// Fine dimples and the thermobonded panel grooves of the Cafusa.
	float grain = sin(lon * 210.0 + lat * 83.0) * sin(lat * 157.0 - lon * 59.0);
	float dimple = 0.5 + 0.5 * grain;
	float seam = smoothstep(0.965, 1.0, abs(sin(lon * 6.0 + lat * 2.0)));

	float patch = clamp(blue + green * 0.9 + yellow * 0.8, 0.0, 1.0);
	vec3 col = mix(base_color, blue_panel, blue * 0.95);
	col = mix(col, green_panel, green * 0.92);
	col = mix(col, yellow_panel, yellow * 0.9);
	col *= 0.972 + dimple * 0.035;
	col *= 1.0 - seam * 0.06;

	ALBEDO = col;
	ROUGHNESS = 0.30 + dimple * 0.045 + patch * 0.06 + seam * 0.08;
	METALLIC = 0.015;
	SPECULAR = 0.45;
	CLEARCOAT = 0.15;
	CLEARCOAT_ROUGHNESS = 0.35;
	RIM = 0.08;
	RIM_TINT = 0.6;
}
