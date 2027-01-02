shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
// twigs of leaves on cards. COLOR: r how much light gets there, g how loose it hangs, b its own shade of green
uniform sampler2D card_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D card_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float height = 12.0;
uniform float flat_card = 0.0;
uniform float baking = 0.0;
uniform vec3 warm : source_color = vec3(1.0, .93, .70);
uniform vec3 cool : source_color = vec3(.80, .95, .82);
uniform vec4 band = vec4(-2.0, -1.0, 1e7, 2e7);
varying flat vec2 there;
varying flat vec3 tint;
varying vec3 wp;
varying flat vec3 lit;
varying flat float turn;
void vertex() {
	turn = (floor(UV.x * 4.0) * 2.0 + 1.0) / 4.0;
	vec3 o = MODEL_MATRIX[3].xyz; float k = clamp((VERTEX.y - o.y) / height, 0.0, 1.2), ph = hash12(o.xz) * 6.28; vec3 w = wind_at(o.xz, TIME);
	VERTEX += (w * k * k * .5 + vec3(sin(TIME * 1.1 + ph), 0.0, cos(TIME * .9 + ph)) * k * k * .08 * g_wind) * (1.0 - baking); VERTEX += vec3(sin(TIME * 2.3 + VERTEX.y * 1.9 + ph), sin(TIME * 3.1 + VERTEX.x * 1.7 + VERTEX.z * 1.3), cos(TIME * 2.7 + VERTEX.x)) * (.02 + .10 * g_wind) * COLOR.g * (1.0 - baking);
	wp = VERTEX; there = handover(o + vec3(0.0, height * .5, 0.0), band); if (there.x <= 0.0 || there.y >= 1.0) VERTEX = o;
	tint = mix(mix(cool, warm, hash12(o.xz * 1.7)) * mix(.86, 1.12, hash12(o.xz * 5.1)), vec3(1.0), baking); lit = vec3(1.0); float away = smoothstep(180.0, 380.0, distance(o, g_cam)); if (away > 0.0 && baking < .5) lit = mix(lit, far_light(height_map, o.xz, o.y + height * .5, 4, TIME), away);
}
void fragment() {
	if (IN_SHADOW_PASS ? there.x < .5 || there.y >= .5 : gone(there, FRAGCOORD.xy)) discard;
	// a far tree is three pictures through each other: each is read from left to right from whichever side it is seen, or two of them mirror each other
	vec2 uv = UV; if (flat_card > .5 && !FRONT_FACING) uv.x = turn - UV.x;
	vec4 a = texture(card_a, uv); float lod = textureQueryLod(card_a, UV).x; ALPHA = a.a * (1.0 + max(lod, 0.0) * .30); ALPHA_SCISSOR_THRESHOLD = .42; if (!IN_SHADOW_PASS && baking < .5) ALPHA *= veil(wp, FRAGCOORD.xy);
	float sh = COLOR.r; ALBEDO = a.rgb * tint * mix(.50, 1.05, sh) * mix(vec3(1.0), vec3(.90, 1.0, .86), COLOR.b); if (baking > .5) ALBEDO = a.rgb * mix(.40, 1.05, sh);
	// the crown is round whichever side of a card is seen: the engine turns the normal of a back round, which split far trees into a light and a dark half
	vec3 n = texture(card_n, UV).xyz * 2.0 - 1.0; NORMAL = normalize(normalize(FRONT_FACING ? NORMAL : -NORMAL) + vec3(n.x, n.y, 0.0) * .5); 
	ALBEDO *= lit; ROUGHNESS = mix(.62, .4, g_wet); SPECULAR = mix(.09, .28, g_wet) * smoothstep(120.0, 25.0, distance(wp, g_cam)); AO = mix(.5, 1.0, sh); AO_LIGHT_AFFECT = .35; BACKLIGHT = ALBEDO * vec3(.95, 1.0, .55) * .55 * sh * smoothstep(420.0, 90.0, distance(wp, g_cam));
	if (baking < .5) { vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; BACKLIGHT *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
