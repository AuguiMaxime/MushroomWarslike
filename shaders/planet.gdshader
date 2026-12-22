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

// Sine-free hash (stable on mobile GPUs, no grid artefacts).
float hash(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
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

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.07 + vec3(4.1, 1.3, 7.7);
		a *= 0.5;
	}
	return v / 0.875;
}

// Rotation of a surface point around the planet's axis (y).
vec3 spin_y(vec3 q, float a) {
	float ca = cos(a), sa = sin(a);
	return vec3(ca * q.x + sa * q.z, q.y, -sa * q.x + ca * q.z);
}

vec3 atmo_color(int k) {
	if (k == 0) return vec3(0.35, 0.65, 1.0);
	if (k == 1) return vec3(1.0, 0.78, 0.5);
	if (k == 3) return vec3(1.0, 0.15, 0.25);
	return vec3(1.0, 0.5, 0.3);
}

// Returns albedo; emission (night lights, lava) goes to `glow`, surface gloss to `wet`.
// `px` is the size of a pixel on the unit sphere, used to fade sub-pixel detail.
vec3 surface(int k, vec3 q, float shade, float px, vec3 L, out vec3 glow, out float wet) {
	glow = vec3(0.0);
	wet = 0.0;
	vec3 s = vec3(seed * 3.1, seed * 1.7, seed * 2.3);
	if (k == 0) {
		// Domain-warped continents.
		vec3 w = vec3(fbm3(q * 1.3 + s.zxy), fbm3(q * 1.3 + s.yzx + 3.0), 0.0) - 0.5;
		float h = fbm(q * 1.8 + w * 0.9 + s);
		float land = smoothstep(0.505, 0.52, h);
		// Relief: compare with the height a little toward the sun.
		float h_l = fbm3((q + L * 0.025) * 1.8 + w * 0.9 + s);
		float relief = clamp((h_l - fbm3(q * 1.8 + w * 0.9 + s)) * 9.0, -1.0, 1.0) * land * (1.0 - smoothstep(0.015, 0.04, px));
		float depth = smoothstep(0.28, 0.505, h);
		vec3 ocean = mix(vec3(0.01, 0.05, 0.20), vec3(0.03, 0.30, 0.55), depth);
		ocean = mix(ocean, vec3(0.10, 0.62, 0.70), smoothstep(0.47, 0.505, h) * 0.75);
		float lat = abs(q.y);
		float dry = smoothstep(0.35, 0.05, abs(lat - 0.28)) * smoothstep(0.45, 0.65, fbm3(q * 3.0 + s.yxz));
		vec3 ground = mix(vec3(0.10, 0.36, 0.12), vec3(0.20, 0.42, 0.14), smoothstep(0.52, 0.60, h));
		ground = mix(ground, vec3(0.62, 0.50, 0.28), dry);
		ground = mix(ground, vec3(0.38, 0.32, 0.25), smoothstep(0.66, 0.76, h));
		ground = mix(ground, vec3(0.92, 0.93, 0.95), smoothstep(0.78, 0.84, h));
		vec3 col = mix(ocean, ground, land);
		col *= 1.0 + relief * 0.35;
		float ice = smoothstep(0.76, 0.82, lat + (h - 0.5) * 0.5);
		col = mix(col, vec3(0.92, 0.96, 1.0), ice);
		wet = (1.0 - land) * (1.0 - ice);
		// Clouds drift and cast a soft shadow (sampled toward the light).
		vec3 drift = vec3(TIME * 0.012, 0.0, 0.0);
		float c = fbm(q * 2.4 + drift + s.zxy + w * 0.6);
		float cloud = smoothstep(0.52, 0.72, c);
		float cs = fbm3((q + L * 0.04) * 2.4 + drift + s.zxy + w * 0.6);
		float shadow = smoothstep(0.52, 0.72, cs) * 0.45;
		col *= 1.0 - shadow * (1.0 - cloud);
		col = mix(col, vec3(1.0), cloud * 0.9);
		wet *= 1.0 - cloud;
		// City lights on the night side, faded out when smaller than a pixel.
		float detail = 1.0 - smoothstep(0.012, 0.035, px);
		// Two noises on rotated lattices multiply into small irregular clusters.
		vec3 qr = vec3(0.8 * q.x + 0.6 * q.z, 0.8 * q.y - 0.6 * q.x, 0.6 * q.y + 0.8 * q.z);
		float dots = noise(q * 34.0 + s) * noise(qr * 47.0 + s.yzx);
		float city = smoothstep(0.30, 0.55, dots) * detail + 0.06 * (1.0 - detail);
		float lights = land * (1.0 - ice) * (1.0 - cloud) * city * smoothstep(0.45, 0.6, noise(q * 7.0 + s.yxz));
		glow = mix(vec3(1.0, 0.78, 0.42), team_color.rgb, 0.2) * lights * (1.0 - smoothstep(0.0, 0.25, shade)) * 1.1 * owned;
		return col;
	}
	if (k == 1) {
		// Bands flow at different speeds by latitude.
		float flow = TIME * 0.02 * sin(q.y * 9.0 + seed);
		vec3 qq = spin_y(q, flow);
		float t = fbm(qq * vec3(1.4, 6.0, 1.4) + s);
		float warp = (fbm3(qq * vec3(3.0, 9.0, 3.0) + s.yzx) - 0.5) * 0.9;
		float y = q.y + warp * 0.12;
		float b = sin(y * 13.0 + t * 3.5 + seed);
		vec3 col = mix(vec3(0.90, 0.78, 0.60), vec3(0.64, 0.36, 0.20), smoothstep(-0.45, 0.45, b));
		col = mix(col, vec3(0.98, 0.94, 0.86), smoothstep(0.55, 1.0, sin(y * 6.5 + t * 2.5 + 1.3)) * 0.8);
		col = mix(col, vec3(0.42, 0.26, 0.18), smoothstep(0.6, 1.0, sin(y * 23.0 + t * 6.0)) * 0.35);
		col *= 0.94 + 0.12 * fbm3(qq * vec3(8.0, 20.0, 8.0) + s);
		vec3 spot_dir = normalize(vec3(0.55, -0.30, 0.77));
		vec3 sq = spin_y(q, -TIME * 0.01);
		float d = length((sq - spot_dir) * vec3(1.0, 1.9, 1.0));
		float spot = 1.0 - smoothstep(0.14, 0.26, d);
		float swirl = sin(d * 40.0 - TIME * 1.2 + atan(sq.y - spot_dir.y, sq.x - spot_dir.x) * 2.0) * 0.5 + 0.5;
		col = mix(col, mix(vec3(0.74, 0.28, 0.14), vec3(0.90, 0.50, 0.32), swirl), spot * 0.85);
		col = mix(col, vec3(0.98, 0.90, 0.80), (1.0 - smoothstep(0.24, 0.30, d)) * smoothstep(0.20, 0.26, d) * 0.5);
		return col;
	}
	if (k == 3) {
		// Sentinel: dead obsidian world split by pulsing red fissures.
		float h = fbm(q * 2.6 + s);
		vec3 col = mix(vec3(0.05, 0.04, 0.06), vec3(0.20, 0.17, 0.20), h);
		float cr = 1.0 - abs(fbm3(q * 3.2 + s.zxy) * 2.0 - 1.0);
		float crack = smoothstep(0.88, 0.97, cr) * (1.0 - smoothstep(0.02, 0.05, px) * 0.5);
		float beat = 0.65 + 0.35 * sin(TIME * 3.0 + seed);
		glow = vec3(1.0, 0.12, 0.18) * crack * 1.6 * beat;
		col = mix(col, vec3(0.5, 0.05, 0.08), crack * 0.5);
		wet = 0.3;
		return col;
	}
	// Mars: dusty plains, dark basalt, craters, polar cap, glowing rifts when owned.
	float h = fbm(q * 2.1 + s);
	float relief = clamp((fbm3((q + L * 0.03) * 2.1 + s) - fbm3(q * 2.1 + s)) * 8.0, -1.0, 1.0) * (1.0 - smoothstep(0.015, 0.04, px));
	vec3 col = mix(vec3(0.50, 0.17, 0.07), vec3(0.88, 0.48, 0.22), h);
	col *= 1.0 + relief * 0.3;
	float dark = smoothstep(0.52, 0.66, fbm3(q * 1.2 + s.yzx + 7.0));
	col = mix(col, vec3(0.26, 0.10, 0.06), dark * 0.7);
	// Craters: rims and floors from a cellular pattern.
	// Only some cells hold a crater, each with its own size.
	vec3 cp = q * 4.0 + s;
	vec3 ci = floor(cp);
	float crater = 0.0;
	float rim = 0.0;
	for (int z = -1; z <= 1; z++)
	for (int yy = -1; yy <= 1; yy++)
	for (int x = -1; x <= 1; x++) {
		vec3 cell = ci + vec3(float(x), float(yy), float(z));
		float hc = hash(cell + 11.7);
		if (hc < 0.62) continue;
		vec3 o = vec3(hash(cell), hash(cell + 7.1), hash(cell + 3.3));
		float rad = 0.16 + 0.22 * hash(cell + 5.9);
		float dc = length(cell + o - cp) / rad;
		crater = max(crater, 1.0 - smoothstep(0.75, 0.95, dc));
		rim = max(rim, smoothstep(0.75, 0.95, dc) * (1.0 - smoothstep(0.95, 1.25, dc)));
	}
	float fine = 1.0 - smoothstep(0.02, 0.06, px);
	col *= 1.0 - crater * 0.22 * fine;
	col += vec3(0.16, 0.08, 0.04) * rim * fine;
	float ridge = 1.0 - abs(noise(q * 7.0 + s) * 2.0 - 1.0);
	col *= 0.82 + 0.30 * pow(ridge, 4.0);
	float cap = smoothstep(0.86, 0.90, abs(q.y) + (h - 0.5) * 0.2);
	col = mix(col, vec3(0.96, 0.92, 0.90), cap);
	float lava = smoothstep(0.90, 0.99, ridge) * dark * (1.0 - smoothstep(0.015, 0.04, px));
	glow = mix(vec3(1.0, 0.35, 0.1), team_color.rgb, 0.3) * lava * (1.0 - smoothstep(0.0, 0.5, shade)) * owned * 0.9;
	return col;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * EXT;
	float r = length(p);
	float aa = max(fwidth(r), 1e-4);
	float px = aa;
	vec3 tc = team_color.rgb;
	int k_main = morph >= 0.5 ? kind_b : kind_a;
	vec3 atmo = mix(atmo_color(k_main), tc, 0.5 * owned);
	vec3 L = normalize(vec3(-0.55, -0.45, 0.70));

	// Surface point (computed for every pixel so screen derivatives stay valid).
	float rr = min(r, 0.9999);
	vec3 n = vec3(p / max(r, 1e-4) * rr, sqrt(1.0 - rr * rr));
	float ct = cos(tilt), st = sin(tilt);
	vec3 m = vec3(ct * n.x - st * n.y, st * n.x + ct * n.y, n.z);
	vec3 q = spin_y(m, spin + seed * 6.0);
	vec3 Lq = spin_y(vec3(ct * L.x - st * L.y, st * L.x + ct * L.y, L.z), spin + seed * 6.0);
	// Size of one pixel on the sphere: grows near the limb, where detail must fade.
	px = max(aa, length(fwidth(q)));

	vec4 outc = vec4(0.0);
	if (r < 1.0 + aa) {
		float d = dot(n, L);
		float shade = smoothstep(-0.12, 0.65, d);

		vec3 glow_b;
		float wet_b;
		vec3 col = surface(kind_b, q, shade, px, Lq, glow_b, wet_b);
		vec3 glow = glow_b;
		float wet = wet_b;
		if (morph < 1.0) {
			vec3 glow_a;
			float wet_a;
			vec3 col_a = surface(kind_a, q, shade, px, Lq, glow_a, wet_a);
			float dn = noise(q * 4.5 + 5.0) * 0.7 + noise(q * 11.0) * 0.3;
			float edge = morph * 1.25 - 0.12;
			float kk = 1.0 - smoothstep(edge - 0.025, edge + 0.025, dn);
			col = mix(col_a, col, kk);
			glow = mix(glow_a, glow_b, kk);
			wet = mix(wet_a, wet_b, kk);
			float band = 1.0 - smoothstep(0.0, 0.06, abs(dn - edge));
			glow += (tc * 1.6 + vec3(0.5)) * band;
		}
		// Neutral planets are washed out so owned ones pop.
		float lum = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(lum) * vec3(0.78, 0.82, 0.92), col, mix(0.5, 1.0, owned)) * mix(0.82, 1.0, owned);
		// Warm band along the terminator, then light and a faint night-side ambient.
		float term = smoothstep(-0.15, 0.1, d) * (1.0 - smoothstep(0.1, 0.4, d));
		vec3 lit = col * (0.05 + 1.05 * shade) + col * vec3(0.35, 0.12, 0.02) * term * (k_main == 0 ? 1.0 : 0.5);
		lit += col * tc * 0.06 * owned * (1.0 - shade);
		vec3 h = normalize(L + vec3(0.0, 0.0, 1.0));
		float spec = pow(max(dot(n, h), 0.0), 90.0);
		lit += vec3(1.0, 0.95, 0.85) * spec * (k_main == 0 ? 0.1 + 0.5 * wet : 0.1);
		// Atmosphere: rim scattering on the lit side, team-coloured back-light on the dark side.
		float fres = pow(1.0 - n.z, 2.5);
		lit += atmo * fres * (0.2 + 1.0 * shade);
		float limb = smoothstep(0.86, 0.995, r) * (1.0 - smoothstep(0.995, 1.0, r));
		lit += mix(atmo, vec3(1.0), 0.35) * limb * (0.15 + 0.85 * shade) * (k_main == 0 ? 0.9 : 0.45);
		lit += tc * pow(1.0 - n.z, 4.0) * (1.0 - shade) * 0.55 * owned;
		lit += glow;
		lit += tc * flash * 0.6;
		float disk = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
		outc = vec4(lit, disk);
	}
	// Halo outside the disk, brighter on the lit side, tinted by the owner. Additive:
	// it only adds light, so it never darkens what lies behind (no dark ring).
	float dh = max(r - 1.0, 0.0);
	float side = 0.55 + 0.45 * dot(normalize(p + 1e-4), normalize(vec2(-0.55, -0.45)));
	float halo = exp(-dh * 10.0) * (0.35 + 0.65 * owned) * side + exp(-dh * 3.5) * 0.16 * owned;
	halo *= 1.0 - smoothstep(EXT - 0.25, EXT, r);
	halo *= 1.0 + flash * 1.5;
	vec3 hc = atmo * halo;
	vec3 rgb = outc.rgb * outc.a + hc * (1.0 - outc.a);
	COLOR = vec4(rgb, outc.a);
}
