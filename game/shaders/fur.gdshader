shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_opaque, cull_back;
// The dog's coat: the same skin drawn several times, each a little further out, and only the hairs are left standing.
// UV and UV2.x hold where the point is when the dog stands still, so that the hairs stay with the skin.
instance uniform float layer = 0.0;      // 0 the skin .. 1 the tips
uniform vec3 dark : source_color = vec3(.018, .015, .014);
uniform vec3 pale : source_color = vec3(.86, .83, .78);
uniform vec3 tan_ : source_color = vec3(.018, .015, .014);
uniform vec3 merle : source_color = vec3(.3);
uniform float patches = 0.0;
uniform float wet = 0.0;
uniform float fluff = .034;
varying vec3 rest; varying vec4 c;
float h3(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	rest = vec3(UV.x, UV2.x, UV.y); c = COLOR; float l = layer * c.b * fluff * (1.0 - wet * .55);
	// it lies backwards and hangs down a little
	VERTEX += NORMAL * l + vec3(0.0, -.55, .55) * l * layer;
}
void fragment() {
	vec3 flow = vec3(1.0, .42, .42); vec3 p = rest * flow * 470.0; vec3 cell = floor(p); vec3 q = fract(p) - .5;
	float h = h3(cell), lock_ = n3(rest * vec3(95.0, 42.0, 42.0)); float tall = mix(.35, 1.0, h) * mix(.55, 1.15, lock_);
	if (layer > 0.01) { if (c.b < .03 || layer > tall || length(q) > mix(.62, .20, layer / tall)) discard; }
	float m = smoothstep(.50, .62, n3(rest * 15.0 + 3.0)) * patches; vec3 base = mix(dark, merle, m); base = mix(base, tan_, c.a); vec3 col = mix(base, pale, smoothstep(.35, .65, c.r + (h - .5) * .35));
	col *= mix(.72, 1.12, lock_) * mix(.85, 1.1, h); col = mix(col, vec3(.016, .013, .013), smoothstep(.3, .8, c.g));
	float deep = mix(mix(.42, .74, c.r), 1.0, smoothstep(0.0, .8, layer)); deep = mix(1.0, deep, clamp(c.b * 3.0, 0.0, 1.0));
	ALBEDO = col * deep * mix(1.0, .6, wet); ROUGHNESS = mix(mix(.62, .32, c.g), .3, wet * .7); SPECULAR = mix(.10, .5, c.g); AO = deep; BACKLIGHT = col * .25 * layer;
}
