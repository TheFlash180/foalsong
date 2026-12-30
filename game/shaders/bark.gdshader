shader_type spatial;
render_mode world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform float height = 12.0;
uniform float baking = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 band = vec4(-2.0, -1.0, 1e7, 2e7);
varying flat vec2 there;
varying vec3 wp;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float k = clamp((VERTEX.y - o.y) / height, 0.0, 1.2); VERTEX += wind_at(o.xz, TIME) * k * k * .5 * (1.0 - baking); wp = VERTEX; there = handover(o + vec3(0.0, height * .5, 0.0), band); if (there.x <= 0.0 || there.y >= 1.0) VERTEX = o; }
void fragment() {
	if (IN_SHADOW_PASS ? there.x < .5 || there.y >= .5 : gone(there, FRAGCOORD.xy)) discard;
	if (!IN_SHADOW_PASS && baking < .5 && veil(wp, FRAGCOORD.xy) < .5) discard;
	vec2 u = vec2(UV.x, -UV.y / 1.4); vec3 c = texture(bark_a, u).rgb, n = texture(bark_n, u).xyz * 2.0 - 1.0; float moss = smoothstep(.45, .95, noise2(UV * vec2(5.0, 1.6)) + (1.0 - UV.y) * .3) * .5;
	ALBEDO = mix(c * .85 * tint, c.g * vec3(.55, .78, .22), moss) * mix(1.0, .6, g_wet) * COLOR.r; ROUGHNESS = .92; SPECULAR = .2; NORMAL = normalize(NORMAL * max(n.z, .2) + (TANGENT * n.x + BINORMAL * n.y) * 1.2);
	if (baking < .5) { vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
