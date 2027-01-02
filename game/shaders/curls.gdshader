shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// tight curls: a soft round cloud of small coils, made here; only the loose locks at its edge are cut from a picture.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color = vec3(.1, .06, .04);
uniform vec3 ends : source_color = vec3(.3, .15, .08);
uniform float ends_k = 0.0;
uniform float hat = 0.0;
uniform vec3 hat_at = vec3(0.0, .70, -.02);
uniform vec3 hat_r = vec3(.10, .12, .125);
uniform vec3 blow = vec3(0.0);
uniform float shell = 0.0;          // 0: the body of it, above: the loose outer coils
varying vec3 r;
vec3 h3(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// nearest and second coil
vec2 cell(vec3 p) { vec3 i = floor(p), f = fract(p); vec2 d = vec2(9.0); for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) for (int z = -1; z < 2; z++) { vec3 g = vec3(float(x), float(y), float(z)); vec3 o = g + h3(i + g) - f; float q = dot(o, o); if (q < d.x) { d.y = d.x; d.x = q; } else if (q < d.y) d.y = q; } return sqrt(d); }
void vertex() { r = CUSTOM0.xyz; VERTEX += NORMAL * (.010 + .006 * sin(r.x * 61.0 + r.y * 47.0) * sin(r.z * 53.0) + shell * .006) * (1.0 - hat * .9); }
void fragment() {
	if (hat > .5 && (r.y > hat_at.y + .004 || (r.y > hat_at.y - .02 && length((r - hat_at) / hat_r) < .97))) discard;
	bool lock = UV.y > .68 || (UV.y > .53 && UV.x < .14); float lk = lock ? texture(tex, UV).a : 1.0; if (lock && (shell > 0.0 || r.z < -.04 || lk < .45 || abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)) < .68)) discard;      // seen from its edge a lock is a black bar
	if (!lock && textureLod(tex, UV, 4.0).a < .22) discard;      // the rim of it, empty in the picture too
	vec3 wob = r + .004 * sin(r.yzx * 320.0); vec2 c = cell(wob * 150.0); vec2 b = cell(wob * 62.0 + 7.0); float coil = smoothstep(.1, .75, c.x), clump = smoothstep(.15, .8, b.x); float line = .5 + .5 * sin(c.x * 26.0);
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0); if (shell > 0.0 && (c.x > .30 + .25 * (1.0 - shell) || clump > .75)) discard; if (!lock && shell == 0.0 && edge < .22 * line) discard;
	vec3 d = mix(dye, ends, ends_k * (shell * .6 + .2)); ALBEDO = d * mix(1.5, .42, coil) * mix(1.15, .55, clump) * (.8 + .35 * line); ROUGHNESS = .62; SPECULAR = .35; BACKLIGHT = d * .3;
	NORMAL = normalize(NORMAL + .55 * (vec3(dFdx(c.x), dFdy(c.x), 0.0) * 6.0) * smoothstep(1.6, .5, length(VERTEX)) * .25); AO = mix(1.0, .5, clump); AO_LIGHT_AFFECT = .4;
}
