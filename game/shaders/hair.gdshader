shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_opaque;
// mane, tail, forelock, feathers: cards of drawn hairs that swing with the wind and the horse
#include "res://shaders/common.gdshaderinc"
uniform sampler2D hair : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 root : source_color = vec3(.03, .02, .02);
uniform vec3 tip : source_color = vec3(.06, .04, .03);
uniform vec3 streak : source_color = vec3(.2, .12, .08);
uniform float streaks = .2;
uniform float swing = 1.0;
uniform float len = 1.0;            // how long it has grown
uniform vec3 blow = vec3(0.0);      // against the way it is going, in the horse's own axes
uniform float bounce = 0.0;
uniform float glitter = 0.0;
uniform float solid = 0.0;
varying float k; varying float id;
void vertex() {
	k = UV.y; id = CUSTOM1.x; float s = k * k * swing; float ph = id * 6.283 + VERTEX.y * 2.0;
	vec3 w = blow * (.75 + .5 * sin(TIME * 5.0 + ph)) + vec3(sin(TIME * 2.1 + ph), 0.0, cos(TIME * 1.7 + ph)) * (.010 + g_wind * .05);
	VERTEX += w * s * .22 + vec3(0.0, bounce * .045 * (.6 + .4 * sin(ph)), 0.0) * s;
}
void fragment() {
	float ly = UV.y / (len * mix(.86, 1.0, id)); vec4 h = texture(hair, vec2(UV.x, min(ly, 1.0))); if (solid > .5) h = vec4(.5 + .4 * sin((UV.x * 3.0 + UV.y * 2.0) * 25.0), .8, .5, 1.0);
	float a = h.a * step(ly, 1.0); float lod = textureQueryLod(hair, UV).x; ALPHA = clamp(a * (1.0 + max(lod, 0.0) * .35), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = .42; ALPHA_ANTIALIASING_EDGE = .3; ALPHA_TEXTURE_COORDINATE = UV * vec2(2048.0, 1024.0);
	vec3 c = mix(root, tip, smoothstep(.0, .75, k + (h.b - .5) * .5)); c = mix(c, streak, step(1.0 - streaks, h.b) * .8);
	ALBEDO = c * mix(.42, 1.25, h.r) * mix(.55, 1.0, h.g);
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = n; vec3 t = normalize(BINORMAL + 1e-4); NORMAL = normalize(n + TANGENT * (h.r - .5) * .55);
	ROUGHNESS = .55; SPECULAR = mix(.10, .34, smoothstep(.02, .30, dot(c, vec3(.3, .6, .1)))); ANISOTROPY = .45;      // dark hair must not mirror the blue sky, least of all in a barn
	 ANISOTROPY_FLOW = vec2(0.0, 1.0);
	AO = mix(.35, 1.0, h.g) * mix(.7, 1.0, k); AO_LIGHT_AFFECT = .5; BACKLIGHT = c * .5;
	if (glitter > 0.0) EMISSION = c * .22 * glitter + vec3(1.0, .85, 1.0) * step(.985, fract(h.b * 17.0 + h.r * 5.0 + dot(VIEW, vec3(23.0, 31.0, 11.0)) * .8)) * .6 * glitter;
}
