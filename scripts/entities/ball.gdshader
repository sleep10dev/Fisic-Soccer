shader_type spatial;
render_mode diffuse_burley;

uniform vec3 base_color : source_color = vec3(0.96, 0.96, 0.93);
uniform vec3 patch_color : source_color = vec3(0.055, 0.075, 0.085);
uniform vec3 seam_color : source_color = vec3(0.72, 0.74, 0.72);

varying vec3 obj_normal;

void vertex() {
	obj_normal = NORMAL;
}

void fragment() {
	vec3 n = normalize(obj_normal);
	float lon = atan(n.z, n.x);
	float lat = asin(clamp(n.y, -1.0, 1.0));
	vec2 sph = vec2(lon / 3.14159265 * 2.6, lat / 3.14159265 * 3.0);
	vec2 grid = sph * 1.6;
	vec2 cell = floor(grid);
	vec2 f = fract(grid) - 0.5;
	float h = fract(sin(dot(cell, vec2(41.3, 289.1))) * 43758.5453);
	float radius = 0.30 + h * 0.05;
	float patch = step(length(f), radius);
	patch *= step(0.55, h);

	float seam = smoothstep(0.045, 0.02, abs(length(f) - radius - 0.02));
	vec3 col = mix(base_color, patch_color, patch * 0.94);
	col = mix(col, seam_color, seam * 0.35);

	ALBEDO = col;
	ROUGHNESS = mix(0.42, 0.7, patch);
	METALLIC = 0.02;
}
