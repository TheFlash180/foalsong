shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 iris : source_color = vec3(.16, .07, .025);
uniform float shut = 0.0;
uniform vec3 lid : source_color = vec3(.05, .04, .04);
varying vec2 q;
void vertex() { float th = UV.y * PI, ph = UV.x * TAU; q = vec2(cos(ph), sin(ph)) * sin(th); if (UV.y > .5) q = normalize(q + 1e-5) * 1.2; }
void fragment() {
	float l = length(q); vec2 u = q / .86; float t = texture(tex, u * .5 + .5).r; vec3 c = iris * t * 1.6; c = mix(c, vec3(.30, .24, .21), smoothstep(.80, .92, l)); c *= mix(1.0, .35, smoothstep(.55, .84, l) * (1.0 - smoothstep(.84, .95, l)));
	float lidk = step(1.0 - shut * 2.0, q.y) ; ALBEDO = mix(c, lid, lidk); ROUGHNESS = mix(.04, .6, lidk); SPECULAR = .7; CLEARCOAT = 1.0 - lidk; CLEARCOAT_ROUGHNESS = .02;
}
