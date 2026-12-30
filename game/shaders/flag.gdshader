shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "res://shaders/common.gdshaderinc"
instance uniform vec3 one : source_color = vec3(1.0);
instance uniform vec3 two : source_color = vec3(1.0);
instance uniform float size = 1.0;
void vertex() { float k = UV.x; vec3 o = MODEL_MATRIX[3].xyz; float s = .35 + g_wind * 1.6, t = TIME * (3.0 + g_wind * 8.0) + o.x; VERTEX.z += sin(k * 7.0 - t) * k * .14 * size * s; VERTEX.y -= k * k * size * .30 * (1.0 - min(s, 1.0)) - cos(k * 5.0 - t * .9) * k * .04 * size; NORMAL = normalize(vec3(-cos(k * 7.0 - t) * .8 * s, 0.0, 1.0)); }
void fragment() { float r = UV.y; ALBEDO = mix(one, two, step(.36, r) * step(r, .64)); ROUGHNESS = .9; SPECULAR = .1; BACKLIGHT = ALBEDO * .5; NORMAL = FRONT_FACING ? NORMAL : -NORMAL; vec4 q = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q.a; EMISSION = q.rgb * q.a; }
