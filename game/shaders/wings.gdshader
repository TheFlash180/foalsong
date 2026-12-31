shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// butterflies and birds: x is along the wing; the beat comes from who it is
uniform float beat = 14.0;
uniform float lift = 1.15;
uniform float glide = 0.0;
varying vec3 col;
void vertex() {
	float n = INSTANCE_CUSTOM.x * 31.0; float t = TIME * beat * (.85 + .3 * INSTANCE_CUSTOM.x) + n; float g = mix(1.0, smoothstep(-.2, .5, sin(TIME * .7 + n)), glide); float a = (sin(t) * lift * g + .12) * sign(VERTEX.x) * step(.0001, abs(VERTEX.x));
	float x = VERTEX.x, y = VERTEX.y; VERTEX.x = x * cos(a) ; VERTEX.y = y + abs(x) * sin(abs(a)) * sign(a) * sign(x); col = COLOR.rgb; if (COLOR.a < .5) col = INSTANCE_CUSTOM.gba * (.75 + COLOR.r * .5);
}
void fragment() { ALBEDO = col; ROUGHNESS = .8; SPECULAR = .1; BACKLIGHT = col * .5; }
