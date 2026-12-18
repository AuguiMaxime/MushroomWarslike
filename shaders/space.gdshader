shader_type canvas_item;
render_mode unshaded;
// Deep-space backdrop: two parallax nebula layers and three parallax star layers.
// `cam` is the map point at the screen centre, `zoom` the map zoom.

uniform sampler2D neb_a : repeat_enable, filter_linear;
uniform sampler2D neb_b : repeat_enable, filter_linear;
uniform vec2 cam = vec2(0.0);
uniform float zoom = 1.0;
uniform vec2 view_size = vec2(1280.0, 720.0);
uniform vec3 tint_a : source_color = vec3(0.42, 0.14, 0.62);
uniform vec3 tint_b : source_color = vec3(0.05, 0.36, 0.62);

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 stars(vec2 w, float cell, float density, float size, float t) {
	vec2 id = floor(w / cell);
	vec2 f = fract(w / cell);
	float rnd = h21(id);
	if (rnd > density) return vec3(0.0);
	vec2 pos = vec2(h21(id + 3.1), h21(id + 7.7)) * 0.6 + 0.2;
	float d = length((f - pos) * cell);
	float tw = 0.6 + 0.4 * sin(t * (1.0 + rnd * 3.0) + rnd * 40.0);
	float core = exp(-d * d / (size * size)) * tw;
	float big = rnd < density * 0.12 ? 1.0 : 0.0;
	// Rare bright stars get a soft cross flare.
	vec2 dv = abs((f - pos) * cell);
	float flare = big * (exp(-dv.x * 0.9) * exp(-dv.y * 0.12) + exp(-dv.y * 0.9) * exp(-dv.x * 0.12)) * 0.5 * tw;
	vec3 hue = mix(vec3(0.7, 0.85, 1.0), vec3(1.0, 0.85, 0.7), h21(id + 1.3));
	return hue * (core + flare);
}

void fragment() {
	vec2 px = UV * view_size - view_size * 0.5;
	float z = clamp(zoom, 0.3, 3.0);
	vec3 col = vec3(0.008, 0.012, 0.035);
	// Vertical gradient for depth.
	col += vec3(0.02, 0.015, 0.05) * (1.0 - UV.y);

	vec2 w1 = px / (0.6 + 0.4 * z) + cam * z * 0.12;
	vec2 w2 = px / (0.7 + 0.3 * z) + cam * z * 0.2;
	float n1 = texture(neb_a, w1 / 1500.0).r;
	float n2 = texture(neb_b, w2 / 1100.0 + 0.37).r;
	float m1 = pow(smoothstep(0.38, 0.95, n1), 2.2);
	float m2 = pow(smoothstep(0.42, 0.95, n2), 2.4);
	col += tint_a * m1 * 0.55;
	col += tint_b * m2 * 0.5;
	col += vec3(0.9, 0.5, 0.7) * pow(m1 * m2, 1.5) * 0.35;
	// Dark dust lanes.
	float dust = smoothstep(0.55, 0.8, texture(neb_b, w1 / 700.0 + 0.11).r);
	col *= 1.0 - dust * 0.45;

	float t = TIME;
	col += stars(px + cam * z * 0.05, 34.0, 0.35, 0.7, t) * 0.55;
	col += stars(px + cam * z * 0.15 + 500.0, 70.0, 0.30, 1.0, t) * 0.8;
	col += stars(px + cam * z * 0.35 + 1300.0, 150.0, 0.35, 1.5, t);

	// Vignette.
	vec2 v = UV - 0.5;
	col *= 1.0 - dot(v, v) * 0.9;
	COLOR = vec4(col, 1.0);
}
