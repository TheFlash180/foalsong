shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The horse's coat, painted on the shape of the horse itself: `r` is where a point sits on the standing horse, so every breed and every foal carries the same markings.
#include "res://shaders/common.gdshaderinc"
uniform sampler2D skin_m : filter_linear_mipmap_anisotropic;
uniform sampler2D skin_n : filter_linear_mipmap_anisotropic;
uniform sampler2D pattern : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 body : source_color = vec3(.35, .16, .07);
uniform vec3 light : source_color = vec3(.55, .32, .16);
uniform vec3 dark : source_color = vec3(.12, .06, .03);
uniform vec3 points : source_color = vec3(.03, .02, .02);
uniform vec3 pale : source_color = vec3(.86, .83, .78);
uniform vec3 fur_tip : source_color = vec3(.9, .6, .4);
uniform float point_up = .62;       // how far the dark legs reach up
uniform float point_k = 1.0;
uniform float dapple = 0.0;
uniform float roan = 0.0;
uniform float fleck = 0.0;
uniform float stripe = 0.0;         // the line along the back, and bars on the legs
uniform float mealy = .3;           // pale muzzle and belly
uniform int patch_kind = 0;         // 1 large patches from the back, 2 splashed from below, 3 a blanket with spots, 4 spots all over
uniform float patch_k = .5;
uniform vec3 seed = vec3(0.0);
uniform vec4 socks = vec4(0.0);     // fore left, fore right, hind left, hind right: how high the white goes
uniform vec4 face = vec4(0.0);      // star, stripe, blaze width, snip
uniform float metal = 0.0;
uniform float young = 0.0;          // a foal's fluff
uniform float dirt = 0.0;
uniform float wet = 0.0;
uniform float glitter = 0.0;        // the unicorn
uniform vec3 hoof_dark : source_color = vec3(.09, .075, .065);
varying vec3 r;
varying vec3 rn;
void vertex() { r = CUSTOM0.xyz; rn = NORMAL; }
vec4 pt(vec3 p, float k, vec3 w) { return texture(pattern, p.zy * k) * w.x + texture(pattern, p.xz * k + .37) * w.y + texture(pattern, p.xy * k + .71) * w.z; }
void fragment() {
	vec3 w = pow(abs(rn), vec3(3.0)); w /= w.x + w.y + w.z + 1e-4;
	vec4 m = texture(skin_m, UV);
	vec3 rs = r + seed;
	vec4 a = pt(rs, .85, w), b = pt(rs * vec3(1.0, 1.0, 1.0), .42, w), f = pt(r, 3.1, w);
	float rag = (f.g - .5) * .09 + (a.g - .5) * .05 + (f.a - .5) * .035;
	// --- the head's own measure: along from poll to nose, and out of the face
	vec3 hp = r - vec3(0.0, 1.72, -.76); const vec3 hd = vec3(0.0, -.6868, -.7269); float along = dot(hp, hd) / .495, out_ = dot(hp, vec3(0.0, .7269, -.6868));
	float is_head = smoothstep(-.03, .05, -(r.z + .74) + .35 * (r.y - 1.55)) * step(1.2, r.y);
	float leg = smoothstep(.95, .70, r.y) * (1.0 - is_head);
	// --- ground colour: darker over the back, paler underneath
	float under = smoothstep(.25, -.75, rn.y) * smoothstep(1.35, .85, r.y) * (1.0 - leg * .6), over = smoothstep(.2, .95, rn.y) * smoothstep(1.2, 1.4, r.y);
	vec3 c = mix(body, light, clamp(under * .75 + (a.g - .5) * .5 + (b.g - .45) * .35, 0.0, 1.0)); c = mix(c, dark, clamp(over * .55 + (m.a - .5) * -.9, 0.0, .8));
	float flank = smoothstep(.22, .0, abs(r.z - .5)) * smoothstep(.2, .0, abs(r.y - 1.0)); c = mix(c, light, flank * .35);
	c = mix(c, light * 1.12, mealy * (is_head * smoothstep(.72, .98, along) + smoothstep(.0, -.8, rn.y) * smoothstep(1.0, .75, r.y) * (1.0 - smoothstep(.76, .66, r.y))) * .8);
	// --- dapples on barrel, rump and shoulder
	float dz = smoothstep(.72, .95, r.y) * smoothstep(1.46, 1.28, r.y) * (1.0 - is_head) * smoothstep(-.62, -.3, r.z) * mix(.6, 1.0, a.g);
	c = mix(c, mix(light, pale, .35), dapple * dz * a.r * .85); c = mix(c, dark, dapple * dz * (1.0 - a.r) * .22);
	float ro = roan * (1.0 - is_head * .85) * (1.0 - smoothstep(.6, .42, r.y)); c = mix(c, pale * .92, ro * clamp(.35 + (f.a - .5) * 1.4 + (a.g - .5) * .9, 0.0, .85));
	// --- points: legs, muzzle, ear edges, the stripe on the back
	float pm = point_k * smoothstep(point_up + .07, point_up - .12, r.y + rag * 1.2) * (1.0 - is_head);
	pm = max(pm, point_k * is_head * smoothstep(.80, 1.0, along + rag * .8) * .85); pm = max(pm, point_k * smoothstep(1.835, 1.87, r.y));
	pm = max(pm, stripe * smoothstep(.030, .014, abs(r.x) + rag * .1) * over * (1.0 - is_head)); pm = max(pm, stripe * .75 * smoothstep(.35, .7, sin(r.y * 58.0 + a.g * 6.0)) * smoothstep(.72, .6, r.y) * smoothstep(.36, .5, r.y));
	c = mix(c, points, clamp(pm, 0.0, 1.0));
	// eyelids, nostrils and lips are bare dark skin
	vec3 e = vec3(abs(r.x) - .075, r.y - 1.648, r.z + .92); float lid = smoothstep(.036, .020, length(e)); float mouth = is_head * smoothstep(1.0, 1.08, along);
	// --- white
	float wh = 0.0;
	float th = mix(.66, .40, patch_k);
	if (patch_kind == 1) { float t = b.g + smoothstep(1.0, 1.42, r.y) * .10 - is_head * .5 + smoothstep(.62, .4, r.y) * .6; wh = smoothstep(th - .012, th + .012, t + (f.a - .5) * .02); }
	else if (patch_kind == 2) { float t = b.g * .8 + smoothstep(1.25, .8, r.y) * .32 + is_head * .1; wh = smoothstep(th + .10, th + .125, t + (f.a - .5) * .02) * smoothstep(1.44, 1.38, r.y + a.g * .06); }
	else if (patch_kind == 3) { float t = smoothstep(.12, .52, r.z + (b.g - .5) * .5) * smoothstep(.72, .98, r.y + (a.g - .5) * .3); wh = smoothstep(.45, .55, t * mix(.7, 1.3, patch_k) + rag); wh *= 1.0 - smoothstep(.35, .6, pt(rs, .55, w).b); }
	else if (patch_kind == 4) { wh = 1.0 - smoothstep(.35, .6, pt(rs, .62, w).b * mix(1.3, .8, patch_k)); wh *= 1.0 - .7 * is_head * smoothstep(.75, 1.0, along); }
	bool front = r.z < .2; float so = r.x < 0.0 ? (front ? socks.x : socks.z) : (front ? socks.y : socks.w);
	if (so > .01) wh = max(wh, smoothstep(so + .012, so - .012, r.y + rag * .7) * (1.0 - is_head));
	float fx = abs(r.x + (a.g - .5) * .03 + seed.x * .004), faceup = is_head * smoothstep(-.035, .0, out_ + .02);
	float star = face.x > 0.0 ? smoothstep(1.0, .85, length(vec2(fx / .032, (along - .30) / .085)) / face.x + rag * 2.0) : 0.0;
	float st = face.y > 0.0 ? smoothstep(face.y * .012 + .003, face.y * .012 - .002, fx + rag * .12) * smoothstep(.24, .30, along) * smoothstep(.98, .85, along) : 0.0;
	float bl = face.z > 0.0 ? smoothstep(face.z * .055 + .003, face.z * .055 - .003, fx * (1.0 + .5 * smoothstep(.5, .7, along) * smoothstep(1.0, .8, along)) + rag * .12) * smoothstep(.16, .22, along) : 0.0;
	float sn = face.w > 0.0 ? smoothstep(1.0, .8, length(vec2(fx / .022, (along - .93) / .06)) / face.w + rag * 2.0) : 0.0;
	wh = max(wh, max(max(star, st), max(bl, sn)) * faceup);
	c = mix(c, pale * (.93 + .07 * f.a), wh);
	float fl = fleck * smoothstep(.45, .8, pt(rs, 1.9, w).b) * (1.0 - pm); c = mix(c, body * .55 + vec3(.05, .02, .01), fl * .8);
	vec3 skin = mix(points * .6 + vec3(.012), vec3(.62, .40, .36), wh * .85); c = mix(c, skin, max(lid * .85, mouth * .75));
	c = mix(c, vec3(.42, .16, .15), m.b * .9 * is_head);
	// --- short hair: each lies along the horse, seen only from close by
	float near = smoothstep(9.0, 1.2, length(VERTEX)); float hair = (f.a - .5) + (pt(r, 7.3, w).a - .5) * .8;
	c *= 1.0 + hair * mix(.10, .42, near) * (1.0 + young * .8);
	float is_hoof = smoothstep(.4, .6, m.g) * step(r.y, .14); vec3 hc = mix(hoof_dark, vec3(.46, .37, .28), step(.03, so)) * (.82 + .30 * sin(r.y * 210.0 + f.g * 9.0) * .4 + f.a * .3); c = mix(c, hc, is_hoof);
	float mud = dirt * smoothstep(.35, .75, a.g * .75 + smoothstep(1.3, .2, r.y) * .5 + (f.g - .5) * .3); c = mix(c, vec3(.17, .115, .07) * (.8 + f.a * .5), mud * .85);
	c *= mix(1.0, .55, wet);
	ALBEDO = c;
	vec3 n = texture(skin_n, UV).xyz * 2.0 - 1.0; n.xy *= .9; n.z = max(n.z, .3);
	vec2 fur = vec2(dFdx(hair), dFdy(hair)) * near * .0; vec3 N = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z);
	N = normalize(N + (TANGENT * (f.a - .5) + BINORMAL * (pt(r, 7.3, w).a - .5)) * near * mix(.32, .7, young) * (1.0 - is_hoof)); NORMAL = N;
	float vn = 1.0 - clamp(dot(N, VIEW), 0.0, 1.0);
	ROUGHNESS = mix(mix(.52, .80, young), .30, wet) - metal * .12 + mud * .3; ROUGHNESS = mix(ROUGHNESS, .38, is_hoof); SPECULAR = mix(.42, .2, max(young, mud)) + metal * .25; METALLIC = metal * .35;
	RIM = .0; float sheen = pow(vn, 3.2); ALBEDO = mix(ALBEDO, fur_tip, sheen * (.16 + young * .30) * (1.0 - is_hoof) * (1.0 - wet));
	AO = m.r * mix(.55, 1.0, smoothstep(-.9, .1, rn.y)) * mix(1.0, .82, 1.0 - f.g); AO_LIGHT_AFFECT = .35;
	if (glitter > 0.0) { float g = smoothstep(.93, 1.0, fract(f.b * 7.0 + f.a * 13.0 + dot(VIEW, vec3(31.0, 17.0, 23.0)) * .6)); EMISSION = (vec3(.75, .72, 1.0) * g * .55 * near + mix(vec3(.35, .55, 1.0), vec3(1.0, .5, .85), .5 + .5 * sin(r.z * 5.0 + r.y * 4.0 + TIME * .5)) * sheen * .22) * glitter; }
}
