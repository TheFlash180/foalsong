shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pattern : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color = vec3(1.0);
uniform float blush = .25;
uniform float freckles = 0.0;
uniform sampler2D makeup : filter_linear_mipmap, repeat_disable;      // where it goes: tools/make_makeup.py
uniform sampler2D brow : filter_linear_mipmap, repeat_disable;        // one eyebrow: tools/make_brows.py
uniform vec3 brow_col : source_color = vec3(.10, .06, .03);
uniform float lips = 0.0;
uniform float lids = 0.0;
uniform vec3 lid_col : source_color = vec3(.5, .4, .6);
uniform vec3 lip_col : source_color = vec3(.62, .16, .18);
varying vec3 r;
void vertex() { r = CUSTOM0.xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb * tone; float lum = dot(c, vec3(.3, .55, .15)); float near = smoothstep(5.0, .6, length(VERTEX));
	vec4 p = texture(pattern, UV * 9.0);
	// make-up lies in the skin's own picture, so it keeps to the lips whatever shape the face has
	vec2 f = vec2(1.0 - (UV.y * 1024.0 - 430.0) / 200.0, (UV.x * 1024.0 - 840.0) / 150.0); vec3 m = vec3(0.0); float in_ = step(0.0, f.x) * step(f.x, 1.0) * step(0.0, f.y) * step(f.y, 1.0);
	m = textureLod(makeup, clamp(f, 0.0, 1.0), clamp(log2(max(length(dFdx(f)), length(dFdy(f))) * 800.0), 0.0, 5.0)).rgb * in_;
	vec3 flat_ = textureLod(tex, UV, 5.0).rgb * tone; float fine = clamp(lum / max(dot(flat_, vec3(.3, .55, .15)), .03), .55, 1.35);
	c = mix(c, c * vec3(1.16, .74, .74), m.b * blush);
	float fr = smoothstep(.45, .8, p.b) * smoothstep(1.0, .45, length((f - vec2(.5, .36)) * vec2(2.3, 4.6))) * in_; c = mix(c, c * vec3(.72, .52, .42), fr * freckles);
	c = mix(c, lid_col * (.35 + .5 * fine), m.g * lids * .75);
	float lp = m.r * lips; c = mix(c, lip_col * (.25 + .72 * fine), lp * .92);
	vec2 b = vec2((abs(529.5 - UV.y * 1024.0) - 11.0) / 60.0, (UV.x * 1024.0 - 828.0) / 32.0); float bl = clamp(log2(max(length(vec2(dFdx(UV.y), dFdy(UV.y))), length(vec2(dFdx(UV.x), dFdy(UV.x)))) * 16384.0), 0.0, 6.0);
	if (b.x > 0.0 && b.x < 1.0 && b.y > 0.0 && b.y < 1.0) { vec2 h = textureLod(brow, b, bl).rg; c = mix(c, brow_col * (.36 + h.y * .9), h.x * .93); }
	ALBEDO = c; ROUGHNESS = mix(mix(.50, .40, m.r), .27, lp) + (p.a - .5) * .1; SPECULAR = .42; float v = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	NORMAL = normalize(NORMAL + (TANGENT * (p.a - .5) + BINORMAL * (p.g - .5)) * .10 * near);
	SSS_STRENGTH = .0; BACKLIGHT = vec3(.20, .05, .03) * c; ALBEDO += c * vec3(.35, .12, .08) * pow(v, 2.5) * .5;
}
