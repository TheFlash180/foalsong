shader_type sky;
render_mode use_half_res_pass;
uniform vec3 zenith : source_color = vec3(.16, .3, .52);
uniform vec3 horizon : source_color = vec3(.62, .68, .72);
uniform vec3 ground : source_color = vec3(.2, .2, .19);
uniform vec3 sun_glow : source_color = vec3(1.0, .72, .42);
uniform vec3 cloud_lit : source_color = vec3(1.0, .95, .88);
uniform vec3 cloud_dark : source_color = vec3(.34, .38, .44);
uniform float cover = .5;
uniform float stars = 0.0;
uniform float moon = 0.0;
uniform vec3 moon_dir = vec3(0.0, 1.0, 0.0);
uniform vec2 drift = vec2(0.0);
uniform float t = 0.0;
uniform float bright = 1.0;
uniform float bow = 0.0;          // a rainbow, while the sun comes through the rain
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
float n2(vec2 p) { return texture(noise_tex, p).r; }
float dens(vec2 p) {
	float a = n2(p * .06 + drift * .06) * .62 + n2(p * .21 + drift * .28 + 0.3) * .26 + n2(p * .83 + drift * .9) * .12;
	return smoothstep(1.0 - cover, 1.0 - cover + .34, a);
}
float h13(vec3 p) { p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void sky() {
	vec3 d = EYEDIR; vec3 L = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(.3, .4, .2));
	float y = max(d.y, 0.0), mu = max(dot(d, L), 0.0);
	vec3 c = mix(horizon, zenith, pow(clamp(y * 1.25, 0.0, 1.0), .55));
	c += sun_glow * (pow(mu, 6.0) * .22 + pow(mu, 40.0) * .35) * (1.0 - cover * .55);
	if (stars > .01) {
		vec3 q = d * 190.0; vec3 id = floor(q); float s = h13(id);
		float tw = .6 + .4 * sin(t * (2.0 + s * 5.0) + s * 90.0);
		c += vec3(.85, .92, 1.0) * smoothstep(.9965, 1.0, s) * smoothstep(.55, .0, length(fract(q) - .5)) * stars * 5.0 * tw * smoothstep(.02, .25, d.y);
		float off = dot(d, normalize(vec3(.62, .42, .55))) + (n2(d.xz * .55) - .5) * .16; float dust = n2(d.xz / (d.y + .6) * .8 + .2); float band = exp(-off * off * 26.0) * (.35 + .9 * n2(d.zx / (d.y + .6) * 1.7)) * smoothstep(.75, .35, dust * exp(-off * off * 160.0));
		c += vec3(.20, .24, .38) * band * stars * .22 * smoothstep(.0, .3, d.y);
		vec3 q2 = d * 420.0; float s2 = h13(floor(q2)); c += vec3(.8, .88, 1.0) * smoothstep(.992, 1.0, s2) * smoothstep(.6, .0, length(fract(q2) - .5)) * stars * (.5 + 2.2 * band) * smoothstep(.02, .25, d.y);
	}
	if (moon > .01) { float m = smoothstep(.99962, .99972, dot(d, moon_dir)); vec3 mx = normalize(cross(moon_dir, vec3(0, 1, 0))), my = cross(mx, moon_dir); vec2 u = vec2(dot(d, mx), dot(d, my)) * 42.0; float sea = n2(u * .35 + .4); c += vec3(.95, .96, 1.0) * m * mix(.55, 1.15, smoothstep(.3, .65, sea)) * moon * 1.9 + vec3(.35, .45, .7) * pow(max(dot(d, moon_dir), 0.0), 90.0) * moon * .25; }
	if (LIGHT0_ENABLED && moon < .5) c += LIGHT0_COLOR * smoothstep(.99985, .99996, mu) * 26.0 * (1.0 - cover * .4);
	if (d.y > .0) {
		vec2 p = d.xz / (d.y + .11) * .62;
		float a = dens(p);
		if (a > .001) {
			vec2 o = (L.xz / (L.y + .25)) * .1;
			float sh = dens(p + o * .55) * .55 + dens(p + o * 1.4) * .45;
			float lit = exp(-sh * 1.7);
			vec3 k = mix(cloud_dark, cloud_lit, lit * (.55 + .45 * (1.0 - a)));
			k += sun_glow * pow(mu, 9.0) * (1.0 - a * .75) * 1.1;
			k = mix(k, horizon, smoothstep(.16, .0, d.y) * .85);
			c = mix(c, k, a * smoothstep(.0, .06, d.y));
		}
	} else c = mix(horizon, ground, smoothstep(0.0, -.25, d.y));
	if (bow > .01 && d.y > -.02) {
		float x = (acos(clamp(-dot(d, L), -1.0, 1.0)) - .90) / .055;        // wider than a real one, so it stands above the hills
		vec3 band = vec3(exp(-pow((x - .85) * 3.4, 2.0)) + .25 * exp(-pow((x - .02) * 5.0, 2.0)), exp(-pow((x - .5) * 3.4, 2.0)), exp(-pow((x - .18) * 3.4, 2.0)));
		c += (band * .30 + .035 * smoothstep(1.0, -1.0, x)) * bow * smoothstep(-.02, .10, d.y);
	}
	COLOR = c * bright;
}
