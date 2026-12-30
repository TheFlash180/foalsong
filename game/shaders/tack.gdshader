shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D pattern : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col : source_color = vec3(.2, .1, .05);
uniform vec3 trim : source_color = vec3(.9, .85, .75);
uniform int kind = 0;       // 0 leather, 1 quilted cloth, 2 woven blanket, 3 metal, 4 fleece and bandage, 5 webbing
uniform float glitter = 0.0;
varying vec3 r;
void vertex() { r = CUSTOM0.xyz; }
void fragment() {
	vec4 p = texture(pattern, r.zy * 5.0 + r.xx * 4.0); vec2 e2 = min(UV, 1.0 - UV); float ed = min(e2.x, e2.y); float near = smoothstep(6.0, .8, length(VERTEX)); vec3 c = col; float ro = .5, me = 0.0; vec3 n = vec3(0.0);
	if (kind == 0) { c *= .82 + p.g * .36; c = mix(c, c * .45, smoothstep(.03, .0, ed)); float st = smoothstep(.006, .003, abs(ed - .055)) * step(.45, fract((UV.x + UV.y) * 60.0)); c = mix(c, trim * .8, st * near * .8); ro = .40 + (p.a - .5) * .22; c = mix(c, c * 1.35, smoothstep(.55, .9, p.r) * .4); }
	else if (kind == 1) { vec2 q = vec2(UV.x * 7.0, UV.y * 15.0); float a = abs(fract(q.x + q.y) - .5), b = abs(fract(q.x - q.y) - .5); float g = min(.5 - a, .5 - b); c *= .72 + .38 * smoothstep(0.0, .22, g); n = (TANGENT * (fract(q.x + q.y) - .5) + BINORMAL * (fract(q.x - q.y) - .5)) * .35 * smoothstep(.25, .0, g); float bd = smoothstep(.045, .040, ed); c = mix(c, trim, bd); c = mix(c, trim * .8, smoothstep(.007, .004, abs(ed - .075))); ro = .9; }
	else if (kind == 2) { float s = UV.x * 1.0; float w = sin(UV.x * 900.0) * .06 + sin(UV.y * 700.0) * .05; float b1 = step(abs(abs(UV.y - .5) - .40), .035) + step(abs(abs(UV.y - .5) - .30), .012); float zz = abs(fract(UV.x * 12.0) - .5) * .06; float b2 = step(abs(abs(UV.y - .5) - .21 - zz), .014); c = mix(c, trim, clamp(b1, 0.0, 1.0)); c = mix(c, mix(trim, col, .4) * 1.1, b2); c *= 1.0 + w * near * 2.0 - .08; ro = 1.0; }
	else if (kind == 3) { ro = .22 + p.a * .12; me = 1.0; c *= .9 + p.g * .15; }
	else if (kind == 4) { float s = abs(fract(UV.y * 9.0 + UV.x * .9) - .5); c *= .74 + .5 * smoothstep(0.0, .16, s) * .55; c = mix(c, trim, step(.93, UV.y) + step(UV.y, .07)); ro = .95; c *= .92 + p.a * .16; }
	else { c *= .85 + .2 * step(.5, fract((UV.x * 3.0 + UV.y * 160.0))); c = mix(c, trim, step(abs(UV.x - .5), .12) * .9); ro = .75; }
	float gl = glitter * step(.965, fract(sin(dot(floor(UV * 420.0), vec2(12.98, 78.23))) * 43758.5)) * near; ro = mix(ro, .15, gl); c += gl * .5 * trim;
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me; SPECULAR = kind == 0 ? .5 : .3; NORMAL = normalize(NORMAL * (FRONT_FACING ? 1.0 : 1.0) + n * near + (TANGENT * (p.a - .5) + BINORMAL * (p.g - .5)) * .12 * near); float v = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); if (kind == 1 || kind == 2 || kind == 4) ALBEDO += c * pow(v, 3.0) * .4;
}
