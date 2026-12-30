shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D cover_map : filter_linear, repeat_disable;
uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float tile = 90.0;
uniform float near = 0.0;
uniform float reach = 44.0;
varying vec2 at;
varying float tip;
float ht(vec2 p) { return textureLod(height_map, map_uv(p), 0.0).r; }
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz, w = g_cam.xz + mod(o - g_cam.xz + tile * .5, tile) - tile * .5; float r = hash12(o * 3.7 + 1.0), r2 = hash12(o * 5.3 + 2.0), d = distance(w, g_cam.xz); vec4 c = textureLod(cover_map, map_uv(w), 0.0); float h = ht(w);
	float drift = fbm2(w * .042 + 17.0), many = smoothstep(.50, .66, drift) * 1.0 + .035, ok = (1.0 - smoothstep(.04, .2, c.r + c.g + c.a * 1.4 + c.b * .5)) * smoothstep(4.4, 4.9, h);
	float size = step(r2, many * ok) * smoothstep(reach, reach * .8, d) * (.7 + r * .5); float kind = floor(fract(noise2(w * .021 + 40.0) * 3.7 + step(.8, r) * r2 * 3.0) * 8.0);
	at = (vec2(mod(kind, 4.0), floor(kind / 4.0)) + clamp(UV, .004, .996)) / vec2(4.0, 2.0); tip = 1.0 - UV.y; vec3 wi = wind_at(w, TIME); vec3 pd = vec3(w.x, h, w.y) - g_player.xyz; float pl = length(pd); wi += vec3(pd.x, 0, pd.z) / max(pl, .1) * smoothstep(g_player.w * 1.7, 0.0, pl);
	float a = r * 6.283; vec2 xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz; vec3 v = vec3(w.x + xz.x * size, h + VERTEX.y * size - .03, w.y + xz.y * size) + wi * tip * tip * .32 * size;
	VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, .4));
}
void fragment() {
	vec4 a = texture(card, at); float lod = textureQueryLod(card, at).x; ALPHA = a.a * (1.0 + max(lod, 0.0) * .35); ALPHA_SCISSOR_THRESHOLD = .4; ALBEDO = a.rgb * mix(.7, 1.1, tip); ROUGHNESS = .8; SPECULAR = .1; BACKLIGHT = a.rgb * .6 * tip;
	vec4 q9 = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; BACKLIGHT *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a;
}
