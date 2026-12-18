shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Procedural lit planet drawn on a quad. kind: 0 Earth-like, 1 Jupiter-like, 2 Mars-like.
// The quad spans EXT planet radii from the centre so the halo fits.

const float EXT = 1.5;

uniform int kind_a = 0;
uniform int kind_b = 0;
uniform float morph : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
uniform vec4 team_color : source_color = vec4(0.6, 0.65, 0.72, 1.0);
uniform float owned = 1.0;
uniform float flash = 0.0;
uniform float spin = 0.0;
uniform float tilt = 0.35;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
}

vec3 atmo_color(int k) {
	if (k == 0) return vec3(0.35, 0.65, 1.0);
	if (k == 1) return vec3(1.0, 0.78, 0.5);
	return vec3(1.0, 0.45, 0.25);
}

// Returns albedo; emission (night lights, storms) goes to `glow`.
vec3 surface(int k, vec3 q, float shade, out vec3 glow) {
	glow = vec3(0.0);
	vec3 s = vec3(seed * 3.1, seed * 1.7, seed * 2.3);
	if (k == 0) {
		float h = fbm(q * 1.9 + s);
		float land = smoothstep(0.50, 0.525, h);
		vec3 ocean = mix(vec3(0.01, 0.06, 0.22), vec3(0.04, 0.32, 0.55), smoothstep(0.30, 0.50, h));
		vec3 ground = mix(vec3(0.13, 0.40, 0.13), vec3(0.52, 0.44, 0.24), smoothstep(0.56, 0.70, h));
		ground = mix(ground, vec3(0.35, 0.30, 0.22), smoothstep(0.70, 0.80, h));
		vec3 col = mix(ocean, ground, land);
		float ice = smoothstep(0.74, 0.80, abs(q.y) + (h - 0.5) * 0.5);
		col = mix(col, vec3(0.92, 0.96, 1.0), ice);
		float c = fbm(q * 2.7 + vec3(TIME * 0.015, 0.0, 0.0) + s.zxy);
		float cloud = smoothstep(0.50, 0.70, c);
		col = mix(col, vec3(1.0), cloud * 0.85);
		float lights = land * (1.0 - ice) * (1.0 - cloud) * smoothstep(0.68, 0.82, noise(q * 48.0 + s)) * smoothstep(0.45, 0.6, noise(q * 9.0 + s.yxz));
		glow = mix(vec3(1.0, 0.82, 0.45), team_color.rgb, 0.35) * lights * (1.0 - smoothstep(0.0, 0.3, shade)) * 1.4 * owned;
		return col;
	}
	if (k == 1) {
		float t = fbm(q * vec3(1.6, 5.5, 1.6) + s);
		float b = sin(q.y * 13.0 + t * 4.0 + seed);
		vec3 col = mix(vec3(0.88, 0.74, 0.56), vec3(0.62, 0.36, 0.20), smoothstep(-0.4, 0.4, b));
		col = mix(col, vec3(0.97, 0.92, 0.82), smoothstep(0.55, 1.0, sin(q.y * 6.5 + t * 2.5 + 1.3)) * 0.8);
		col = mix(col, vec3(0.45, 0.28, 0.20), smoothstep(0.6, 1.0, sin(q.y * 21.0 + t * 6.0)) * 0.35);
		vec3 spot_dir = normalize(vec3(0.55, 0.32, 0.77));
		float d = length((q - spot_dir) * vec3(1.0, 1.9, 1.0));
		float spot = 1.0 - smoothstep(0.16, 0.30, d);
		float swirl = sin(d * 60.0 - TIME * 2.0) * 0.5 + 0.5;
		col = mix(col, mix(vec3(0.72, 0.25, 0.12), vec3(0.95, 0.55, 0.35), swirl), spot * 0.9);
		return col;
	}
	float h = fbm(q * 2.1 + s);
	vec3 col = mix(vec3(0.48, 0.16, 0.07), vec3(0.85, 0.45, 0.20), h);
	float dark = smoothstep(0.52, 0.66, fbm(q * 1.2 + s.yzx + 7.0));
	col = mix(col, vec3(0.28, 0.10, 0.06), dark * 0.75);
	float ridge = 1.0 - abs(noise(q * 7.0 + s) * 2.0 - 1.0);
	col *= 0.80 + 0.35 * pow(ridge, 4.0);
	float cap = smoothstep(0.86, 0.90, abs(q.y) + (h - 0.5) * 0.2);
	col = mix(col, vec3(0.95, 0.9, 0.88), cap);
	float lava = smoothstep(0.93, 0.98, ridge) * dark;
	glow = vec3(1.0, 0.35, 0.1) * lava * (1.0 - smoothstep(0.0, 0.5, shade)) * owned * 0.6;
	return col;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * EXT;
	float r = length(p);
	float aa = fwidth(r) * 1.2;
	vec3 tc = team_color.rgb;
	int k_main = morph >= 0.5 ? kind_b : kind_a;
	vec3 atmo = mix(atmo_color(k_main), tc, 0.55 * owned);

	vec4 outc = vec4(0.0);
	if (r < 1.0 + aa) {
		float rr = min(r, 0.9999);
		vec3 n = vec3(p / max(r, 1e-4) * rr, sqrt(1.0 - rr * rr));
		vec3 L = normalize(vec3(-0.55, -0.45, 0.70));
		float d = dot(n, L);
		float shade = smoothstep(-0.12, 0.65, d);
		// Rotate around a tilted axis.
		float ct = cos(tilt), st = sin(tilt);
		vec3 m = vec3(ct * n.x - st * n.y, st * n.x + ct * n.y, n.z);
		float a = spin + seed * 6.0;
		float ca = cos(a), sa = sin(a);
		vec3 q = vec3(ca * m.x + sa * m.z, m.y, -sa * m.x + ca * m.z);

		vec3 glow_b;
		vec3 col = surface(kind_b, q, shade, glow_b);
		vec3 glow = glow_b;
		if (morph < 1.0) {
			vec3 glow_a;
			vec3 col_a = surface(kind_a, q, shade, glow_a);
			float dn = noise(q * 4.5 + 5.0) * 0.7 + noise(q * 11.0) * 0.3;
			float edge = morph * 1.25 - 0.12;
			float kk = 1.0 - smoothstep(edge - 0.025, edge + 0.025, dn);
			col = mix(col_a, col, kk);
			glow = mix(glow_a, glow_b, kk);
			float band = 1.0 - smoothstep(0.0, 0.06, abs(dn - edge));
			glow += (tc * 1.6 + vec3(0.5)) * band;
		}
		// Neutral planets are washed out so owned ones pop.
		float lum = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(lum) * 0.8, col, mix(0.18, 1.0, owned));
		vec3 lit = col * (0.06 + 1.05 * shade);
		float spec = pow(max(dot(reflect(-L, n), vec3(0.0, 0.0, 1.0)), 0.0), 24.0);
		lit += vec3(0.25) * spec * (k_main == 0 ? 1.0 : 0.25);
		float fres = pow(1.0 - n.z, 2.2);
		lit += atmo * fres * (0.25 + 0.9 * shade);
		lit += glow;
		lit += tc * flash * 0.6;
		float disk = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
		outc = vec4(lit, disk);
	}
	// Halo outside the disk, brighter on the lit side, tinted by the owner.
	float dh = max(r - 1.0, 0.0);
	float side = 0.55 + 0.45 * dot(normalize(p + 1e-4), normalize(vec2(-0.55, -0.45)));
	float halo = exp(-dh * 9.0) * (0.35 + 0.65 * owned) * side + exp(-dh * 3.0) * 0.18 * owned;
	halo *= (1.0 - smoothstep(EXT - 0.1, EXT, r));
	halo *= 1.0 + flash * 1.5;
	vec3 hc = atmo * halo;
	// Premultiplied: the halo adds light (its alpha is lower than its colour).
	vec3 rgb = outc.rgb * outc.a + hc * (1.0 - outc.a);
	float alpha = outc.a + clamp(halo, 0.0, 1.0) * mix(0.05, 0.3, owned) * (1.0 - outc.a);
	COLOR = vec4(rgb, alpha);
}
