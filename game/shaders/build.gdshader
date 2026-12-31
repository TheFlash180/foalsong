shader_type spatial;
render_mode diffuse_burley, cull_back;
#include "res://shaders/common.gdshaderinc"
// everything people have built. UV in metres, UV2.x the layer: 0 white boards 1 brown boards 2 field stone 3 roof tiles 4 iron 5 plaster 6 cobbles 7 brick, 8 paint 9 lit at night 10 straw 11 metal 12 cloth 13 glass; COLOR its average colour
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D straw_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D straw_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat float layer;
varying flat float own;
varying vec3 wp;
const float SC[8] = {1.7, 1.9, 2.4, 2.0, 1.9, 2.6, 2.2, 1.6};
void vertex() { layer = UV2.x; own = UV2.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	int l = int(layer + .5); vec3 c = pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = .8; SPECULAR = .3; vec3 n = vec3(0.0, 0.0, 1.0); AO = 1.0;
	if (l < 8) {
		vec2 u = UV / SC[l] + own * vec2(.37, .61); vec4 a = texture(tex_a, vec3(u, float(l))), b = texture(tex_n, vec3(u, float(l))); vec3 av = textureLod(tex_a, vec3(.5, .5, float(l)), 11.0).rgb; c *= mix(a.rgb / av, vec3(dot(a.rgb, vec3(.33)) / dot(av, vec3(.33))), .5) * (.93 + .14 * fract(own * 7.31)); n.xy = b.xy * 2.0 - 1.0; ROUGHNESS = mix(b.z, 1.0, .25); AO = b.w; c *= .86 + .28 * noise2(wp.xz * .7 + wp.y * .9); if (l == 4) { METALLIC = .35; ROUGHNESS *= .8; }
	} else if (l == 8) { c *= .95 + .1 * noise2(UV * 9.0); ROUGHNESS = .55; }
	else if (l == 9) { float k = g_night; EMISSION = c * mix(.05, 2.6, k) * (.8 + .4 * noise2(UV * 3.0)); c *= .35; ROUGHNESS = .15; SPECULAR = .6; }
	else if (l == 10) { vec2 u = UV / 1.2 + own * vec2(.37, .61); vec3 a = texture(straw_a, u).rgb, b = texture(straw_n, u).rgb, av = textureLod(straw_a, vec2(.5), 11.0).rgb; c *= mix(a / av, vec3(dot(a, vec3(.33)) / dot(av, vec3(.33))), .35) * (.86 + .28 * noise2(wp.xz * 1.3 + wp.y)); n.xy = b.xy * 2.0 - 1.0; AO = b.z; ROUGHNESS = .8; SPECULAR = .25; }
	else if (l == 11) { METALLIC = .85; ROUGHNESS = .34 + .2 * noise2(UV * 14.0); }
	else if (l == 12) { c *= .93 + .10 * sin(UV.x * 900.0) * smoothstep(8.0, 2.0, length(wp - g_cam)) * .4; ROUGHNESS = .95; SPECULAR = .1; BACKLIGHT = c * .35; }
	else { ROUGHNESS = .06; SPECULAR = .7; METALLIC = .2; }
	float wet = g_wet * smoothstep(-.1, .4, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y); ALBEDO = c * mix(1.0, .68, wet); ROUGHNESS = mix(ROUGHNESS, .3, wet * .7); AO_LIGHT_AFFECT = .3;
	NORMAL = normalize(NORMAL * max(n.z, .3) + (TANGENT * n.x + BINORMAL * n.y) * .9);
	vec4 q = air(wp); ALBEDO *= 1.0 - q.a; SPECULAR *= 1.0 - q.a; EMISSION = EMISSION * (1.0 - q.a) + q.rgb * q.a;
}
