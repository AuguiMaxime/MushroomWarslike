shader_type canvas_item;
render_mode unshaded;
// Deep-space backdrop. Layers, back to front: dark gradient, a diagonal galactic band,
// domain-warped multi-colour nebulae with glowing cores, sharp ridged filaments and
// dust lanes, a distant spiral galaxy, four parallax star layers (dense clusters in
// the band, a few bright stars with diffraction spikes), vignette and fine grain.
// `cam` is the map point at the screen centre, `zoom` the map zoom.

uniform sampler2D neb_a : repeat_enable, filter_linear_mipmap;
uniform sampler2D neb_b : repeat_enable, filter_linear_mipmap;
uniform sampler2D neb_c : repeat_enable, filter_linear_mipmap;
uniform vec2 cam = vec2(0.0);
uniform float zoom = 1.0;
uniform vec2 view_size = vec2(1280.0, 720.0);
// Nebula strength: menus 1.0, matches a little lower so the planets stand out.
uniform float intensity = 1.0;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// One star layer: one possible star per cell.
vec3 stars(vec2 w, float cell, float density, float size, float t, float spikes) {
	vec2 id = floor(w / cell);
	vec2 f = fract(w / cell);
	float rnd = h21(id);
	if (rnd > density) return vec3(0.0);
	vec2 pos = vec2(h21(id + 3.1), h21(id + 7.7)) * 0.7 + 0.15;
	vec2 dv = (f - pos) * cell;
	float d2 = dot(dv, dv);
	float tw = 0.75 + 0.25 * sin(t * (0.8 + rnd * 2.5) + rnd * 40.0);
	float mag = pow(h21(id + 9.2), 3.0) * 0.8 + 0.2;
	float core = exp(-d2 / (size * size)) * mag * tw;
	float halo = exp(-sqrt(d2) / (size * 3.0)) * 0.12 * mag;
	float flare = 0.0;
	if (spikes > 0.0 && rnd < density * 0.08) {
		vec2 a = abs(dv);
		flare = (exp(-a.x * 1.2) * exp(-a.y * 0.07) + exp(-a.y * 1.2) * exp(-a.x * 0.07)) * spikes * tw;
		halo *= 3.0;
	}
	float temp = h21(id + 1.3);
	vec3 hue = temp < 0.33 ? vec3(0.65, 0.78, 1.0) : (temp < 0.8 ? vec3(1.0, 0.97, 0.92) : vec3(1.0, 0.78, 0.55));
	return hue * (core + halo + flare);
}

void fragment() {
	vec2 px = UV * view_size - view_size * 0.5;
	float z = clamp(zoom, 0.3, 3.0);
	float t = TIME;
	vec3 col = mix(vec3(0.004, 0.006, 0.020), vec3(0.014, 0.010, 0.040), UV.y);

	// Parallax spaces (far layers move less with the camera).
	vec2 w_far = px / (0.75 + 0.25 * z) + cam * z * 0.08;
	vec2 w_mid = px / (0.65 + 0.35 * z) + cam * z * 0.16;
	vec2 w_near = px / (0.55 + 0.45 * z) + cam * z * 0.26;

	// Galactic band: a soft diagonal stripe that carries most nebulae and stars.
	vec2 bw = w_far / 1800.0;
	float band_y = dot(bw, normalize(vec2(-0.45, 1.0))) + (texture(neb_a, bw * 0.35).r - 0.5) * 0.5;
	float band = exp(-pow(band_y * 3.2, 2.0));

	// Domain-warped nebula.
	vec2 q = w_mid / 2600.0;
	vec2 warp = vec2(texture(neb_a, q * 0.7).r, texture(neb_b, q * 0.7 + 0.31).r) - 0.5;
	float n1 = texture(neb_a, q + warp * 0.45).r;
	float n2 = texture(neb_b, q * 1.3 - warp * 0.35 + 0.17).r;
	float fil = texture(neb_c, q * 2.2 + warp * 0.25).r;
	float dens = smoothstep(0.5, 1.0, n1) * (0.15 + 0.95 * band);
	float dens2 = smoothstep(0.55, 1.0, n2) * (0.12 + 0.85 * band);
	// Colour ramp: deep indigo -> violet -> magenta, teal second cloud, warm hot cores.
	vec3 c_lo = vec3(0.10, 0.05, 0.28);
	vec3 c_mid = vec3(0.42, 0.12, 0.55);
	vec3 c_hi = vec3(0.95, 0.30, 0.55);
	// Broad soft glow under everything, so the gaps are never flat black.
	float broad = texture(neb_b, q * 0.35 + 0.6).r;
	col += mix(vec3(0.05, 0.03, 0.16), vec3(0.02, 0.10, 0.18), broad) * pow(broad, 1.5) * (0.5 + 0.8 * band) * intensity;
	dens *= intensity;
	dens2 *= intensity;
	vec3 neb = mix(c_lo, c_mid, smoothstep(0.0, 0.5, dens));
	neb = mix(neb, c_hi, smoothstep(0.45, 1.0, dens));
	col += neb * dens * 0.6;
	col += vec3(0.04, 0.38, 0.60) * dens2 * 0.45;
	col += vec3(0.20, 0.80, 0.85) * pow(dens2, 3.0) * 0.35;
	float core = pow(dens * dens2, 1.6);
	col += vec3(1.0, 0.62, 0.42) * core * 0.7;
	// Bright ridged filaments where the gas is, and sharp dark dust lanes.
	col += mix(vec3(0.55, 0.30, 0.95), vec3(0.4, 0.9, 1.0), n2) * pow(fil, 8.0) * (dens + dens2) * 0.45;
	float dust = smoothstep(0.6, 0.9, texture(neb_c, w_near / 1700.0 + 0.4).r) * (0.3 + 0.7 * band);
	float dust_fine = smoothstep(0.65, 0.95, texture(neb_c, w_near / 700.0 + 0.7).r);
	col *= 1.0 - (dust * 0.55 + dust_fine * 0.25 * dust);

	// Distant spiral galaxy, fixed far away.
	vec2 g = (w_far - vec2(520.0, -300.0)) / 110.0;
	g = mat2(vec2(0.9, 0.44), vec2(-0.44, 0.9)) * g;
	g.y *= 2.6;
	float gr = length(g);
	float ga = atan(g.y, g.x);
	float arms = 0.5 + 0.5 * sin(ga * 2.0 - log(gr + 0.05) * 5.0 + t * 0.02);
	float galaxy = exp(-gr * 1.4) * (0.35 + 0.65 * arms) + exp(-gr * gr * 18.0) * 1.2;
	col += mix(vec3(0.55, 0.65, 1.0), vec3(1.0, 0.85, 0.7), exp(-gr * 3.0)) * galaxy * 0.35;

	// Stars: far dense dust of stars, clusters in the band, bright foreground stars.
	col += stars(w_far * 1.0 + 300.0, 13.0, 0.18 + 0.5 * band, 0.55, t, 0.0) * (0.12 + 0.5 * band);
	col += stars(w_far + cam * z * 0.02, 26.0, 0.40, 0.75, t, 0.0) * 0.6;
	col += stars(w_mid + 900.0, 64.0, 0.35, 1.05, t, 0.6) * 0.85;
	col += stars(w_near + 1700.0, 170.0, 0.32, 1.6, t, 1.0);

	// Vignette and grain (the grain hides banding in the dark gradients).
	vec2 v = UV - 0.5;
	col *= 1.0 - dot(v, v) * 0.85;
	col += (h21(px + fract(t) * 91.0) - 0.5) * 0.012;
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
