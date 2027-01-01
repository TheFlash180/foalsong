shader_type spatial;
// stone seen from close by: the rock of the hills laid on from three sides, so nothing is stretched however the stone was pulled; moss where the rain stays
render_mode world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D own : source_color, filter_linear_mipmap, repeat_enable;
uniform float moss = .6;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	if (!IN_SHADOW_PASS && veil(wp, FRAGCOORD.xy) < .5) discard;
	vec3 N = normalize(wn), w = pow(abs(N), vec3(5.0)); w /= w.x + w.y + w.z; vec2 ux = wp.zy / 2.1, uy = wp.xz / 2.1 + .37, uz = wp.xy / 2.1 + .71;
	vec3 c = texture(tex_a, vec3(ux, 4.0)).rgb * w.x + texture(tex_a, vec3(uy, 4.0)).rgb * w.y + texture(tex_a, vec3(uz, 4.0)).rgb * w.z;
	vec4 nx = texture(tex_n, vec3(ux, 4.0)), ny = texture(tex_n, vec3(uy, 4.0)), nz = texture(tex_n, vec3(uz, 4.0));
	vec2 a = nx.xy * 2.0 - 1.0, b = ny.xy * 2.0 - 1.0, d = nz.xy * 2.0 - 1.0; vec3 bump = vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(d.x, d.y, 0.0) * w.z;
	vec3 n = normalize(N + bump * 1.1); float big = dot(texture(own, UV).rgb, vec3(.33)); c = mix(c, vec3(dot(c, vec3(.33))), .55) * mix(.75, 1.35, smoothstep(.05, .45, big)) * 1.15;
	float m = moss * smoothstep(.35, .85, n.y + (noise2(wp.xz * 2.3) - .5) * .9 + (noise2(wp.xz * 11.0) - .5) * .5); c = mix(c, vec3(.075, .125, .028) * (.6 + .9 * noise2(wp.xz * 31.0)), m);
	ALBEDO = c * mix(1.0, .6, g_wet); ROUGHNESS = mix(mix(nx.z * w.x + ny.z * w.y + nz.z * w.z, .95, m), .45, g_wet * .7); SPECULAR = .35; AO = mix(nx.w * w.x + ny.w * w.y + nz.w * w.z, 1.0, m * .6); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a;
}
