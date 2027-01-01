shader_type spatial;
render_mode skip_vertex_transform, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
uniform int far_shade = 6;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D cover_map : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float net = 96.0;
instance uniform float cell = 1.0;
varying vec3 wp;
float ht(vec2 p) { return textureLod(height_map, map_mir(p), 0.0).r; }
void vertex() {
	vec2 g = VERTEX.xz; vec2 c = floor(g_cam.xz / (cell * 2.0) + .5) * cell * 2.0; vec2 p = c + g * cell;
	vec2 d = abs(p - g_cam.xz) / cell; float m = clamp((max(d.x, d.y) - net * .7) / (net * .235), 0.0, 1.0); p -= mod(g, 2.0) * cell * m;
	wp = vec3(p.x, ht(p), p.y); VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; NORMAL = (VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz;
}
struct S { vec3 c; float h; vec3 n; float r; float ao; };
S rd(vec2 uv, float l, vec2 dx, vec2 dy) { vec4 a = textureGrad(tex_a, vec3(uv, l), dx, dy), b = textureGrad(tex_n, vec3(uv, l), dx, dy); vec2 n = b.xy * 2.0 - 1.0; return S(a.rgb, a.a, vec3(n, sqrt(max(0.0, 1.0 - dot(n, n)))), b.z, b.w); }
void over(inout S s, S t, float w) { float k = smoothstep(0.0, .35, w * 1.35 - (1.0 - t.h) * (1.0 - w) * .9 + (w - 1.0) * .2); s.c = mix(s.c, t.c, k); s.h = mix(s.h, t.h, k); s.n = mix(s.n, t.n, k); s.r = mix(s.r, t.r, k); s.ao = mix(s.ao, t.ao, k); }
S melt(S t, float l, float far, vec2 p) { vec3 av = textureLod(tex_a, vec3(.5, .5, l), 12.0).rgb; float m = .62 + .5 * noise2(p * .045) + .26 * noise2(p * .21 + 8.0); t.c = mix(t.c, av * m, far * .85); t.h = mix(t.h, .25 + .5 * noise2(p * .33), far * .6); t.n = normalize(mix(t.n, vec3(0.0, 0.0, 1.0), far * .8)); return t; }
void fragment() {
	vec2 p = wp.xz; float dist = length(wp - g_cam), e = mix(1.5, 4.0, smoothstep(300.0, 1200.0, dist));
	vec3 N = normalize(vec3(ht(p - vec2(e, 0)) - ht(p + vec2(e, 0)), 2.0 * e, ht(p - vec2(0, e)) - ht(p + vec2(0, e))));
	vec4 ctl = texture(cover_map, map_mir(p)); float bare = ctl.r, sand = ctl.g, wood = ctl.b, kept = ctl.a;
	float far = smoothstep(60.0, 420.0, dist), mid = max(far, smoothstep(14.0, 130.0, dist)), mac = fbm2(p * .035), mac2 = fbm2(p * .008 + 9.0);
	vec2 dx = dFdx(p), dy = dFdy(p), q = p + (vec2(noise2(p * .07), noise2(p * .07 + 31.0)) - .5) * 5.0;
	S s = rd(q / 2.6, 7.0, dx / 2.6, dy / 2.6), s2 = rd(q.yx / 11.0, 7.0, dx.yx / 11.0, dy.yx / 11.0);
	s.c = turf(p, kept) * (dot(mix(s.c, s2.c, .35 + far * .5), vec3(.4, .5, .1)) / .052) * .80; s.r = .95;
	{ float px = max(length(dx), length(dy)), tu = mix(noise2(p * vec2(1.3, 1.5)), .5, smoothstep(.35, 1.1, px)), cl = mix(noise2(p * .31 + 3.0), .5, smoothstep(1.2, 3.5, px)), bd = noise2(p * .09 + 7.0);
	s.c *= mix(1.0, .62 + .36 * tu + .26 * cl + .16 * bd, smoothstep(30.0, 130.0, dist) * (1.0 - kept * .7)); }
	{ float w = 6.0, st = sin(p.x * 6.2832 / w), aa = fwidth(p.x / w); s.c *= 1.0 + .13 * kept * smoothstep(.45, .7, kept) * clamp(st * 5.0, -1.0, 1.0) * smoothstep(.7, .1, aa); }      // mown in stripes
	if (wood > .02) { S t = melt(rd(q / 2.8, 3.0, dx / 2.8, dy / 2.8), 3.0, mid, p); t.c = mix(t.c * vec3(1.0, 1.02, .80), turf(p, 0.0) * .62, .45 + .35 * mac2); over(s, t, wood * (.40 + .6 * mac)); }
	float up = N.y, edge = (mac - .5) * .16, rag = (noise2(p * .8) + noise2(p * 2.3) * .6 - .8) * .15 * (1.0 - far);
	float shore = smoothstep(4.75, 4.1, wp.y + mac * .5) * (1.0 - sand); if (shore > .01) { S t = melt(rd(q / 3.0, 5.0, dx / 3.0, dy / 3.0), 5.0, mid, p); t.c *= vec3(.50, .47, .40); over(s, t, shore); }
	if (bare > .02) { S t = melt(rd(q / 3.4, 1.0, dx / 3.4, dy / 3.4), 1.0, mid * .8, p), t2 = melt(rd(q / 2.7, 5.0, dx / 2.7, dy / 2.7), 5.0, mid * .8, p); float k = smoothstep(.4, .62, mac2 + (mac - .5) * .3); t.c = mix(t.c * 1.12, t2.c * .95, k); t.n = mix(t.n, t2.n, k); t.h = mix(t.h, t2.h, k); over(s, t, bare * (.72 + .5 * mac + rag)); }
	if (sand > .02) { S t = melt(rd(p / 2.2, 2.0, dx / 2.2, dy / 2.2), 2.0, mid * .7, p); float a2 = fwidth(p.y * 4.0), hr = smoothstep(5.6, 6.4, wp.y) * sin(p.y * 25.13 + sin(p.x * .35) * 1.5 + noise2(p * .9) * 5.0) * smoothstep(.9, .2, a2) * smoothstep(.38, .72, noise2(p * .31 + 5.0) * .7 + noise2(p * 1.7) * .3); t.c = t.c * vec3(1.62, 1.55, 1.52) * (1.0 + hr * .05); t.n = normalize(t.n + vec3(0.0, hr * .22, 0.0)); over(s, t, sand); }
	float cliff = smoothstep(.69, .54, up + edge + rag);
	if (cliff > .005) { vec3 w3 = wp; vec3 bw = pow(abs(N), vec3(4.0)); float sx = bw.x / (bw.x + bw.z); vec3 ddx = dFdx(w3), ddy = dFdy(w3); S a = rd(w3.zy / 7.0, 4.0, ddx.zy / 7.0, ddy.zy / 7.0), b = rd(w3.xy / 7.0, 4.0, ddx.xy / 7.0, ddy.xy / 7.0); S t; t.c = mix(b.c, a.c, sx) * .8; t.h = mix(b.h, a.h, sx); t.n = mix(b.n, a.n, sx); t.r = mix(b.r, a.r, sx); t.ao = mix(b.ao, a.ao, sx); over(s, t, cliff); }
	float wet = max(g_wet * (.55 + .45 * smoothstep(.45, .7, mac)), smoothstep(4.25, 4.02, wp.y)); s.c *= mix(1.0, .60, wet);
	ALBEDO = s.c * mix(.84, 1.12, mac2);
	{ float w = smoothstep(480.0, 800.0, dist) * wood; ALBEDO = mix(ALBEDO, vec3(.030, .052, .018) * mix(.6, 1.5, noise2(p * .16)), w * .8); }
	float away = smoothstep(200.0, 420.0, dist); if (away > 0.0) ALBEDO *= mix(vec3(1.0), far_light(height_map, p, ht(p), far_shade, TIME), away);
	vec4 a9 = air(wp); ALBEDO *= 1.0 - a9.a; EMISSION = a9.rgb * a9.a;
	ROUGHNESS = mix(max(s.r, .7), .40 + s.r * .22, wet); SPECULAR = mix(.14, .3, wet) * (1.0 - a9.a); AO = mix(1.0, s.ao, .8); AO_LIGHT_AFFECT = .25;
	vec3 n = normalize(N * s.n.z + ((vec3(1, 0, 0) - N * N.x) * s.n.x - (vec3(0, 0, 1) - N * N.z) * s.n.y) * mix(1.0, .35, far)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
