shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D pattern : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dye : source_color = vec3(.7, .2, .3);
uniform vec3 dye2 : source_color = vec3(.95, .92, .86);
uniform float dyed = 1.0;
uniform int kind = 0;          // 0 plain, 1 checks, 2 stripes, 3 dots, 4 hoops, 5 stars-and-spots, 6 a sash of the second colour
uniform float leather = 0.0;
uniform float has_n = 0.0;
uniform float dirt = 0.0;
uniform float cut = -9.0;
varying vec3 r;
void vertex() { r = CUSTOM0.xyz; }
void fragment() {
	if (r.y < cut) discard;
	vec3 t = texture(tex, UV).rgb; vec3 a = dye; vec2 g = vec2(r.x * 1.0 + r.z * .7, r.y);
	if (kind == 1) { vec2 q = abs(fract(g * 11.0) - .5); float s = smoothstep(.26, .24, q.x) * .5 + smoothstep(.26, .24, q.y) * .5; float ln = max(smoothstep(.03, .015, abs(fract(g.x * 11.0) - .1)), smoothstep(.03, .015, abs(fract(g.y * 11.0) - .1))); a = mix(dye, dye * .32, s); a = mix(a, dye2, ln * .55); }
	else if (kind == 2) a = mix(dye, dye2, smoothstep(.24, .26, abs(fract(g.x * 16.0) - .5)));
	else if (kind == 3) a = mix(dye, dye2, smoothstep(.20, .18, length(fract(g * 20.0 + vec2(0.0, .5 * step(.5, fract(g.x * 10.0)))) - .5)));
	else if (kind == 4) a = mix(dye, dye2, smoothstep(.24, .26, abs(fract(g.y * 7.0) - .5)));
	else if (kind == 5) { vec2 q = g * 9.0; vec2 f = fract(q) - .5; float an = atan(f.x, f.y), rr = length(f); a = mix(dye, dye2, smoothstep(.02, -.02, rr - .23 - .10 * cos(an * 5.0))); }
	else if (kind == 6) a = mix(dye, dye2, smoothstep(.055, .045, abs(r.x + (r.y - .32) * .7)));
	vec3 c = mix(t, t * a * 1.55, dyed); vec4 p = texture(pattern, r.xy * 6.0 + r.zz * 5.0); float near = smoothstep(4.0, .7, length(VERTEX));
	c *= 1.0 + (p.a - .5) * .22 * near * (1.0 - leather); c = mix(c, vec3(.20, .14, .09) * (.7 + p.g), dirt * smoothstep(.45, .8, p.g + smoothstep(.2, -.8, r.y) * .35)); ALBEDO = c;
	// a fine knit is not seen from over there, and would flicker
	if (has_n > .5) { NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = mix(.9, .2, smoothstep(1.6, 4.5, length(VERTEX))); }
	float v = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); ROUGHNESS = mix(.86, .34 + (p.g - .5) * .2, leather); SPECULAR = mix(.2, .5, leather); ALBEDO += c * pow(v, 3.0) * .35 * (1.0 - leather);
}
