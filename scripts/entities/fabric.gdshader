shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Triplanar fabric shader: the mannequin ships without UVs, so the weave is
// sampled in object space on the three axes and blended by the normal.

uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.72;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float weave_scale = 120.0;
uniform float weave_strength : hint_range(0.0, 0.2) = 0.10;
uniform float sheen : hint_range(0.0, 1.0) = 0.3;
uniform float warp_strength : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D weave_tex : repeat_enable, filter_linear_mipmap;

varying vec3 object_pos;
varying vec3 object_normal;

void vertex() {
	object_pos = VERTEX;
	object_normal = NORMAL;
}

void fragment() {
	vec3 n = abs(object_normal);
	vec3 blend = n / max(n.x + n.y + n.z, 0.0001);
	float tx = texture(weave_tex, object_pos.zy * weave_scale).r;
	float ty = texture(weave_tex, object_pos.xz * weave_scale).r;
	float tz = texture(weave_tex, object_pos.xy * weave_scale).r;
	float weave = tx * blend.x + ty * blend.y + tz * blend.z;

	// Two-tone weave: darker in the pits, brighter on the ridges of the cloth.
	float shade = mix(1.0 - weave_strength, 1.0 + weave_strength, weave);
	ALBEDO = albedo.rgb * shade;
	ROUGHNESS = clamp(roughness + (0.5 - weave) * 0.10 * warp_strength, 0.04, 1.0);
	METALLIC = metallic;

	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	SPECULAR = 0.30 + sheen * (1.0 - facing);
}
