shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Triplanar fabric shader: the characters ship without UVs, so the weave and its
// relief are sampled in object space on the three axes and blended by the normal.
// The relief uses a generated normal map instead of a flat bump, which is what
// stops the cloth from reading as painted plastic under the stadium lights.

uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.72;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float weave_scale = 120.0;
uniform float weave_strength : hint_range(0.0, 0.2) = 0.10;
uniform float sheen : hint_range(0.0, 1.0) = 0.3;
uniform float relief : hint_range(0.0, 1.0) = 0.35;
uniform float warp_strength : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D weave_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief_tex : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 object_pos;
varying vec3 object_normal;

void vertex() {
	object_pos = VERTEX;
	object_normal = NORMAL;
}

void fragment() {
	vec3 n = abs(object_normal);
	vec3 blend = n / max(n.x + n.y + n.z, 0.0001);
	vec3 scaled = object_pos * weave_scale;
	float tx = texture(weave_tex, scaled.zy).r;
	float ty = texture(weave_tex, scaled.xz).r;
	float tz = texture(weave_tex, scaled.xy).r;
	float weave = tx * blend.x + ty * blend.y + tz * blend.z;

	// Two-tone weave: darker in the pits, brighter on the ridges of the cloth.
	float shade = mix(1.0 - weave_strength, 1.0 + weave_strength, weave);
	ALBEDO = albedo.rgb * shade;
	ROUGHNESS = clamp(roughness + (0.5 - weave) * 0.10 * warp_strength, 0.04, 1.0);
	METALLIC = metallic;

	// Relief: the normal map is authored in object space, so blending it by the
	// same triplanar weights works without tangents or UVs.
	vec3 rel = texture(relief_tex, scaled.zy).rgb * blend.x
		+ texture(relief_tex, scaled.xz).rgb * blend.y
		+ texture(relief_tex, scaled.xy).rgb * blend.z;
	vec3 bump = (rel * 2.0 - 1.0) * relief;
	NORMAL = normalize(NORMAL + bump * vec3(1.0, 1.0, 1.0));

	// Cloth sheen at grazing angles, kept well under 1.0 so highlights never
	// blow out to white under the floodlights.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	SPECULAR = 0.20 + sheen * 0.35 * (1.0 - facing);
}
