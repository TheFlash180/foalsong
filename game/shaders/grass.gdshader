shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D cover_map : filter_linear, repeat_disable;
uniform float tile = 40.0;
uniform float near = 0.0;
uniform float reach = 20.0;
uniform float tall = .5;
varying vec3 col;
varying float tip;
float ht(vec2 p) { return textureLod(height_map, map_uv(p), 0.0).r; }
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz, w = g_cam.xz + mod(o - g_cam.xz + tile * .5, tile) - tile * .5; float r = hash12(o * 3.1), r2 = hash12(o * 7.7 + 2.0), d = distance(w, g_cam.xz);
	vec4 c = textureLod(cover_map, map_uv(w), 0.0); float h = ht(w), hx = ht(w + vec2(1.5, 0)), hz = ht(w + vec2(0, 1.5)); vec3 n = normalize(vec3(h - hx, 1.5, h - hz));
	float patchy = smoothstep(.25, .62, fbm2(w * .045 + 2.0)), shortly = smoothstep(.1, .6, c.a);
	float ok = (1.0 - smoothstep(.10, .5, c.r + (r - .5) * .2)) * (1.0 - smoothstep(.08, .4, c.g)) * (1.0 - c.b * .80) * smoothstep(.72, .84, n.y) * smoothstep(4.15, 4.7, h); ok *= mix(.70 + patchy * .5, 1.0, shortly);
	float fade = smoothstep(reach, reach * .8, d) * (near > 0.0 ? smoothstep(near * .78, near, d) : 1.0), size = step(r2, ok * 1.05) * smoothstep(0.0, .3, ok) * fade;
	float hgt = tall * mix((.55 + r * .9) * mix(.65, 1.2, patchy), .20 + r * .08, shortly) * size * mix(1.0, .5, c.b); hgt *= mix(.2, 1.0, smoothstep(.5, 2.4, d));
	float a = r * 6.283; mat2 rot = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); vec2 xz = rot * VERTEX.xz * sqrt(max(size, 0.0)); float k = VERTEX.y;
	vec3 v = vec3(w.x + xz.x, 0.0, w.y + xz.y); v.y = h - (n.x * xz.x + n.z * xz.y) / max(n.y, .3) - .02; vec3 wi = wind_at(w, TIME); float bend = k * k; vec3 push = vec3(0.0);
	vec3 pd = vec3(w.x, h, w.y) - g_player.xyz; float pl = length(pd); push += vec3(pd.x, 0, pd.z) / max(pl, .1) * smoothstep(g_player.w * 1.7, 0.0, pl) * 1.1; pd = vec3(w.x, h, w.y) - g_foot.xyz; pl = length(pd); push += vec3(pd.x, 0, pd.z) / max(pl, .1) * smoothstep(g_foot.w * 1.7, 0.0, pl) * 1.1;
	v += (wi * .75 + push) * bend * hgt * 1.35 + vec3(0, hgt * k * (1.0 - .35 * min(dot(wi, wi) + dot(push, push), 1.4) * k), 0);
	col = turf(w, c.a) * mix(.42, 1.42, k) * (.85 + r2 * .3); col = mix(col, col * vec3(1.35, 1.12, .7), step(.88, r) * k * (1.0 - shortly)); col = mix(col, col * vec3(.8, .95, .8), c.b); tip = k;
	{ float st = sin(w.x * 6.2832 / 6.0); col *= 1.0 + .13 * smoothstep(.45, .7, c.a) * clamp(st * 5.0, -1.0, 1.0); }
	VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz; vec3 bn = normalize(n * 1.4 + vec3(rot[0].x, 0.0, rot[0].y) * .35 * sign(UV.x - .5) + wi * .4); NORMAL = normalize((VIEW_MATRIX * vec4(bn, 0.0)).xyz);
}
void fragment() {
	ALBEDO = col; ROUGHNESS = mix(.8, .5, g_wet); SPECULAR = .18; AO = mix(.45, 1.0, tip); AO_LIGHT_AFFECT = .5; BACKLIGHT = col * 1.3 * tip; NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec4 q9 = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; BACKLIGHT *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a;
}
