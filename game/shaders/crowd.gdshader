shader_type spatial;
render_mode diffuse_burley;
// the people in the stands: who they are comes from their number, how loudly they cheer from the class
#include "res://shaders/common.gdshaderinc"
uniform float cheer = 0.0;
varying vec3 col; varying float cloth;
float h1(float n) { return fract(sin(n * 78.233 + 3.1) * 43758.5453); }
void vertex() {
	float n = INSTANCE_CUSTOM.x * 511.0; float part = floor(COLOR.r * 7.0 + .5); float a = h1(n), b = h1(n + 9.0), c = h1(n + 23.0), d = h1(n + 41.0);
	vec3 shirt = a < .16 ? vec3(.72, .12, .20) : a < .30 ? vec3(.86, .83, .76) : a < .43 ? vec3(.10, .28, .46) : a < .55 ? vec3(.85, .52, .12) : a < .66 ? vec3(.08, .36, .33) : a < .78 ? vec3(.80, .32, .46) : a < .88 ? vec3(.34, .22, .44) : vec3(.42, .55, .24);
	vec3 skin = b < .35 ? vec3(.66, .42, .31) : b < .6 ? vec3(.50, .29, .19) : b < .8 ? vec3(.27, .14, .085) : vec3(.72, .50, .38); vec3 hair = c < .3 ? vec3(.05, .03, .02) : c < .55 ? vec3(.17, .08, .035) : c < .75 ? vec3(.46, .29, .11) : c < .87 ? vec3(.5, .49, .47) : vec3(.30, .09, .03);
	vec3 legs = d < .45 ? vec3(.06, .10, .19) : d < .7 ? vec3(.25, .20, .14) : d < .85 ? vec3(.05, .05, .055) : vec3(.46, .42, .36); vec3 hat = c < .5 ? vec3(.62, .50, .30) : shirt * .6;
	col = part < .5 ? shirt : part < 1.5 ? skin : part < 2.5 ? hair : part < 3.5 ? legs : part < 4.5 ? shirt : hat; cloth = part < .5 || part > 2.5 ? 1.0 : 0.0;
	bool wears = h1(n + 57.0) < .34; if (part > 5.5 && !wears) VERTEX = vec3(0.0, .8, 0.0);
	float s = mix(.90, 1.08, h1(n + 71.0)); float up = smoothstep(.25, .9, cheer * (.55 + .9 * h1(n + 5.0))); float t = TIME * (5.0 + 3.0 * a) + n;
	if (part > 3.5 && part < 4.5) { float side = sign(VERTEX.x); vec3 sh = vec3(side * .19, .80, 0.0); vec3 v = VERTEX - sh; float ang = up * (2.2 + .35 * sin(t * 1.6 + side)); float cs = cos(ang), sn = sin(ang); v.yz = vec2(cs * v.y + sn * v.z, -sn * v.y + cs * v.z); VERTEX = sh + v; }
	VERTEX *= s; VERTEX.y += up * max(0.0, sin(t)) * .10; float lean = sin(TIME * .7 + n) * .03 + (h1(n + 33.0) - .5) * .10; VERTEX.xz += vec2(lean, -abs(lean) * .4) * max(0.0, VERTEX.y - .35);
}
void fragment() { ALBEDO = col * (.86 + .14 * COLOR.g); ROUGHNESS = mix(.6, .92, cloth); SPECULAR = .2; AO = COLOR.g; AO_LIGHT_AFFECT = .3; }
