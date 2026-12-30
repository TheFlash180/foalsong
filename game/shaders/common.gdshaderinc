// Shared by everything that stands on the ground, so grass and earth always agree.
global uniform float g_wet;
global uniform float g_wind;
global uniform float g_season;      // 0 spring green .. 1 late summer gold
global uniform vec3 g_cam;
global uniform vec4 g_player;
global uniform vec4 g_foot;
global uniform vec3 g_air_low;
global uniform vec3 g_air_blue;
global uniform vec3 g_air_sun;
global uniform float g_air_k;
global uniform vec3 g_sun;
global uniform float g_night;
const float MAP = 1537.5; // 1025 samples, 1.5 m apart
const float HALF = 768.75;
vec2 map_uv(vec2 p) { return (p + HALF) / MAP; }
vec2 map_mir(vec2 p) { vec2 u = map_uv(p); return 1.0 - abs(1.0 - mod(u, 2.0)); }
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float veil(vec3 p, vec2 px) {
	vec3 a = g_cam, b = g_player.xyz; vec3 ab = b - a; float k = clamp(dot(p - a, ab) / max(dot(ab, ab), .01), 0.0, 1.0);
	float d = distance(p, a + ab * k); float f = min(smoothstep(.9, 1.8, d), smoothstep(1.0, 2.2, distance(p, a)));
	return step(fract(52.9829 * fract(dot(floor(px), vec2(.06711, .00584)))), f * 1.001);
}
vec2 handover(vec3 o, vec4 band) { float d = distance(o, g_cam); return vec2(smoothstep(band.x, band.y, d), smoothstep(band.z, band.w, d)); }
bool gone(vec2 h, vec2 px) { float n = fract(52.9829 * fract(dot(floor(px), vec2(.00584, .06711)))); return n >= h.x * 1.001 || n < h.y; }
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return noise2(p) * .53 + noise2(p * 2.03 + 7.1) * .27 + noise2(p * 4.1 + 3.7) * .2; }
// the colour of living grass: control map a = how short and well kept it is
vec3 turf(vec2 p, float kept) {
	float m = fbm2(p * .019 + 4.0), k = noise2(p * .11), y = smoothstep(.45, .8, fbm2(p * .043 + 11.0) + g_season * .30);
	vec3 a = mix(vec3(.050, .118, .018), vec3(.105, .172, .028), m), b = mix(vec3(.165, .180, .045), vec3(.225, .200, .070), k);
	vec3 c = mix(a, b, y * .55 * (1.0 - kept)); return mix(c, vec3(.058, .138, .022) * mix(.9, 1.12, k), kept * .8) * mix(.88, 1.12, k);
}
vec3 wind_at(vec2 p, float t) {
	vec2 d = vec2(.86, .5); float a = noise2(p * .018 - d * t * .55), b = noise2(p * .11 - d * t * 1.7);
	float s = g_wind * (.25 + a * 1.3) + g_wind * (b - .5) * .7; return vec3(d.x * s, 0.0, d.y * s);
}
vec3 far_light(sampler2D hm, vec2 p, float y, int steps, float t) {
	vec2 cp = p * .00165 - vec2(.86, .5) * t * .0045; float cloud = mix(.62, 1.10, smoothstep(.34, .66, noise2(cp) * .7 + noise2(cp * 2.7 + 4.0) * .3));
	vec2 l = normalize(g_sun.xz + 1e-5); float rise = g_sun.y / max(length(g_sun.xz), .05), dark = 0.0, st = 20.0;
	for (int i = 0; i < steps; i++) { dark = max(dark, smoothstep(0.0, 12.0 + st * .06, textureLod(hm, map_mir(p + l * st), 0.0).r - y - rise * st)); st *= 1.75; }
	return cloud * mix(vec3(1.0), vec3(.40, .46, .60), dark);
}
vec4 air(vec3 p) {
	vec3 v = p - g_cam; float d = length(v), dy = v.y; const float H = 90.0;
	float a = exp(-max(g_cam.y - 20.0, 0.0) / H), x = dy / H; float k = abs(x) > .01 ? (1.0 - exp(-clamp(x, -4.0, 40.0))) / x : 1.0 - x * .5;
	float t = g_air_k * max(d - 30.0, 0.0) * (.20 + .50 * a * min(k, 2.2)); float f = 1.0 - exp(-t);
	float mu = max(dot(v / max(d, .01), g_sun), 0.0); vec3 c = mix(g_air_blue, g_air_low, smoothstep(.45, 1.0, f));
	c += g_air_sun * (pow(mu, 7.0) * .06 + pow(mu, 40.0) * .12) * f; return vec4(c, f);
}
