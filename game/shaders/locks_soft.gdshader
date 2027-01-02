shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;
// the soft edge of the hair, drawn over the cut one of locks.gdshader: loose ends and the hairline fade instead of stopping like paper.
// a person's hair: a drawn picture whose colour is taken out and dyed. A hat presses it flat: what would stick through is left out.
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color = vec3(.2, .1, .05);
uniform vec3 ends : source_color = vec3(.3, .15, .08);
uniform float ends_k = 0.0;
uniform float hat = 0.0;
uniform vec3 hat_at = vec3(0.0, .70, -.02);
uniform vec3 hat_r = vec3(.10, .12, .125);
uniform vec3 blow = vec3(0.0);
varying vec3 r;
void vertex() { r = CUSTOM0.xyz; float s = smoothstep(.62, .30, r.y); s *= s; VERTEX += (blow * (.7 + .5 * sin(TIME * 6.0 + r.y * 14.0)) * .10 + vec3(sin(TIME * 1.7 + r.y * 9.0), 0.0, cos(TIME * 1.3 + r.y * 7.0)) * (.002 + g_wind * .012)) * s; }
void fragment() {
	vec4 t = texture(tex, UV); if (hat > .5 && (r.y > hat_at.y + .004 || (r.y > hat_at.y - .02 && length((r - hat_at) / hat_r) < .97))) discard;
	if (t.a > .6 || t.a < .02) discard; ALPHA = clamp(t.a * 1.7, 0.0, 1.0);
	vec3 d = mix(dye, ends, ends_k * smoothstep(.62, .42, r.y)); float l = t.r; ALBEDO = d * (.35 + l * 1.55); vec3 n = NORMAL; if (!FRONT_FACING) n = -n; NORMAL = normalize(n + TANGENT * (l - .5) * .5);
	ROUGHNESS = .42; SPECULAR = mix(.16, .44, smoothstep(.02, .32, dot(ALBEDO, vec3(.3, .6, .1))));      // dark hair must not mirror the blue sky
	 ANISOTROPY = .6; ANISOTROPY_FLOW = vec2(0.0, 1.0); BACKLIGHT = d * .35; AO = mix(.55, 1.0, l); AO_LIGHT_AFFECT = .3;
}
