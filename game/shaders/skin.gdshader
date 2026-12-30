shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D pattern : filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color = vec3(1.0);
uniform float blush = .25;
uniform float freckles = 0.0;
uniform float lips = 0.0;
uniform vec3 lip_col : source_color = vec3(.62, .16, .18);
varying vec3 r;
void vertex() { r = CUSTOM0.xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb * tone; float lum = dot(c, vec3(.3, .55, .15)); float near = smoothstep(5.0, .6, length(VERTEX));
	vec4 p = texture(pattern, UV * 9.0);
	// cheeks, and the lips by their own colour
	float ch = smoothstep(.030, .006, length(vec3(abs(r.x) - .043, (r.y - .640) * 1.1, 0.0))) * step(r.z, -.055); c = mix(c, c * vec3(1.12, .78, .76), ch * blush);
	float fr = smoothstep(.45, .8, p.b) * smoothstep(.065, .02, length(vec2(abs(r.x) * .7, r.y - .655))) * step(r.z, -.05); c = mix(c, c * vec3(.72, .52, .42), fr * freckles);
	float lp = smoothstep(.10, .2, (c.r - c.g) / max(c.r, .05) - .30) * smoothstep(.034, .022, length(vec2(r.x * .9, (r.y - .5985) * 1.7))) * step(r.z, -.08); c = mix(c, lip_col * (lum + .35), lp * lips);
	ALBEDO = c; ROUGHNESS = mix(.50, .40, lp) + (p.a - .5) * .1; SPECULAR = .42; float v = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	NORMAL = normalize(NORMAL + (TANGENT * (p.a - .5) + BINORMAL * (p.g - .5)) * .10 * near);
	SSS_STRENGTH = .0; BACKLIGHT = vec3(.20, .05, .03) * c; ALBEDO += c * vec3(.35, .12, .08) * pow(v, 2.5) * .5;
}
