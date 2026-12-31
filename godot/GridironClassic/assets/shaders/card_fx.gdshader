shader_type canvas_item;
// Themed art for special cards. One pass sits behind the portrait, a lighter one in front.
// Moving particles are drawn on a scrolling grid, so the cost per pixel stays small and fixed.
uniform int theme = 0;
uniform bool front = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float seed = 0.0;
uniform float aspect = 1.34; // Height over width.

const float TAU_ = 6.2831853;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1)) + seed) * 45758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15; }
float line(float d, float w, float aa) { return 1.0 - smoothstep(w, w + aa, abs(d)); }

// Six-armed snow crystal of radius one.
float crystal(vec2 p, float aa) {
	float r = length(p);
	if (r > 1.0) return 0.0;
	float a = mod(atan(p.y, p.x) + TAU_ / 12.0, TAU_ / 6.0) - TAU_ / 12.0;
	vec2 q = r * vec2(cos(a), abs(sin(a)));
	float d = line(q.y, 0.035, aa);
	for (int i = 0; i < 3; i++) {
		float at = 0.36 + 0.2 * float(i), len = 0.3 - 0.07 * float(i);
		vec2 b = q - vec2(at, 0.0);
		float along = dot(b, vec2(0.5, 0.866));
		if (along > 0.0 && along < len) d = max(d, line(dot(b, vec2(0.866, -0.5)), 0.03, aa));
	}
	return max(d, line(r - 0.2, 0.03, aa));
}

float spark(vec2 p, float size) { // Four-point glint.
	p = abs(p) / size;
	return max(0.0, 1.0 - sqrt(p.x) - sqrt(p.y)) + 0.6 * exp(-dot(p, p) * 14.0);
}

// kind: 0 snow, 1 soft dot, 2 glint, 3 confetti
vec4 particles(vec2 p, float cells, vec2 drift, float chance, int kind, float size) {
	vec2 g = p * cells - drift * TIME;
	vec2 id = floor(g), f = fract(g) - 0.5;
	float h = hash(id);
	if (h > chance) return vec4(0.0);
	vec2 off = (vec2(hash(id + 3.1), hash(id + 9.7)) - 0.5) * 0.5;
	off.x += 0.12 * sin(TIME * 1.7 + h * 40.0);
	f -= off;
	float turn = TIME * (h - 0.4) * 2.0 + h * 30.0;
	vec2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * f;
	if (kind == 0) return vec4(1.0, 1.0, 1.0, crystal(r / size, 0.09));
	if (kind == 1) return vec4(1.0, 1.0, 1.0, exp(-dot(f, f) / (size * size)) * (0.55 + 0.45 * sin(TIME * 4.0 + h * 60.0)));
	if (kind == 2) return vec4(1.0, 1.0, 1.0, spark(f, size) * max(0.0, sin(TIME * 2.2 + h * 50.0)));
	r.y /= max(0.15, abs(sin(TIME * 3.0 + h * 20.0)));
	vec3 c = h * 7.0 < 3.0 * chance ? vec3(1.0, 0.82, 0.25) : (h * 7.0 < 5.0 * chance ? vec3(0.95) : tint);
	return vec4(c, step(abs(r.x), size) * step(abs(r.y), size * 0.6));
}

void over(inout vec4 base, vec4 top) {
	base.rgb = mix(base.rgb, top.rgb, top.a);
	base.a = max(base.a, top.a);
}
void fly(inout vec4 c, vec4 q, vec3 col, float a) { over(c, vec4(q.rgb * col, clamp(q.a * a, 0.0, 1.0))); }

float rays(vec2 p, float n, float speed) {
	float a = atan(p.y, p.x);
	return smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(a * n + TIME * speed)) * smoothstep(1.3, 0.1, length(p));
}

vec4 backdrop(vec2 p) {
	vec2 c = p - vec2(0.5, 0.48);
	float glow = exp(-dot(c, c) * 3.2);
	vec4 o = vec4(0.0, 0.0, 0.0, 1.0);
	if (theme == 0) { // Ultimate Freeze: ice wall, frost veins, big drifting crystals.
		float ice = fbm(p * 5.0), vein = 1.0 - smoothstep(0.0, 0.05, abs(fbm(p * 3.4 + 4.0) - 0.5));
		o.rgb = mix(vec3(0.02, 0.17, 0.36), vec3(0.42, 0.85, 1.0), glow * 0.8 + ice * 0.35) + vein * vec3(0.25, 0.35, 0.4);
		fly(o, particles(p, 2.3, vec2(0.05, 0.12), 0.75, 0, 0.44), vec3(0.88, 0.98, 1.0), 0.85);
		fly(o, particles(p + 0.37, 4.2, vec2(-0.08, 0.3), 0.6, 0, 0.36), vec3(1.0), 0.7);
	} else if (theme == 1) { // Domination: rolling fire and embers.
		float fire = fbm(vec2(p.x * 4.0, p.y * 3.0 + TIME * 0.7)) + (p.y / aspect - 0.62) * 0.9;
		o.rgb = mix(vec3(0.09, 0.02, 0.03), vec3(0.72, 0.09, 0.03), smoothstep(0.15, 0.6, fire));
		o.rgb = mix(o.rgb, vec3(1.0, 0.58, 0.12), smoothstep(0.5, 0.95, fire));
		o.rgb += glow * vec3(0.28, 0.05, 0.02);
	} else if (theme == 2) { // Ultimate Legend: turning sunburst over parchment gold.
		o.rgb = mix(vec3(0.2, 0.12, 0.03), vec3(0.95, 0.74, 0.32), glow * 0.85 + 0.12 * fbm(p * 9.0));
		o.rgb += rays(c, 14.0, 0.35) * vec3(0.42, 0.32, 0.13);
	} else if (theme == 3) { // Team of the Week: storm with lightning.
		o.rgb = mix(vec3(0.01, 0.05, 0.2), vec3(0.12, 0.42, 0.95), glow * 0.8 + 0.4 * fbm(p * 3.0 + vec2(TIME * 0.25, 0.0)));
		float beat = floor(TIME * 1.6);
		for (int i = 0; i < 2; i++) {
			float k = float(i) * 5.3 + beat * float(i * 2 - 1);
			float x = 0.18 + 0.64 * float(i) + (noise(vec2(p.y * 7.0, k)) - 0.5) * 0.4 + (noise(vec2(p.y * 21.0, k)) - 0.5) * 0.12;
			float d = abs(p.x - x);
			o.rgb += (vec3(0.8, 0.92, 1.0) * (1.0 - smoothstep(0.004, 0.02, d)) + vec3(0.15, 0.4, 0.9) * exp(-d * 16.0)) * (0.45 + 0.55 * fract(-TIME * 1.6));
		}
	} else if (theme == 4) { // Most Feared: moon, fog and a corner web.
		o.rgb = mix(vec3(0.05, 0.01, 0.1), vec3(0.32, 0.1, 0.48), glow);
		float moon = length(p - vec2(0.7, 0.3));
		o.rgb = mix(o.rgb, vec3(0.93, 0.9, 0.7) * (0.8 + 0.25 * noise(p * 12.0)), 1.0 - smoothstep(0.2, 0.215, moon));
		o.rgb += exp(-max(0.0, moon - 0.2) * 9.0) * vec3(0.3, 0.25, 0.14);
		vec2 w = p;
		float r = length(w), a = atan(w.y, w.x);
		float spoke = abs(fract(a / 0.262 + 0.5) - 0.5) * 0.262 * r;
		float ring = abs(fract((r - 0.03 * cos(a * 24.0)) * 9.0) - 0.5) / 9.0;
		o.rgb = mix(o.rgb, vec3(0.86, 0.8, 0.95), 0.7 * (1.0 - smoothstep(0.55, 0.66, r)) * max(1.0 - smoothstep(0.002, 0.009, spoke), smoothstep(0.047, 0.054, ring)));
		o.rgb = mix(o.rgb, vec3(0.42, 0.7, 0.35), 0.5 * smoothstep(0.35, 0.9, fbm(vec2(p.x * 3.0 - TIME * 0.3, p.y * 4.0)) * p.y / aspect * 1.6));
	} else if (theme == 5) { // Flashback: worn sepia film.
		o.rgb = mix(vec3(0.24, 0.13, 0.05), vec3(0.85, 0.64, 0.38), glow * 0.9 + 0.2 * noise(p * 6.0));
		o.rgb *= 0.86 + 0.14 * hash(floor(p * 90.0) + floor(TIME * 12.0));
		o.rgb += 0.25 * line(p.x - hash(vec2(floor(TIME * 6.0), 1.0)), 0.003, 0.004);
	} else if (theme == 6) { // Team of the Year: midnight and gold rays.
		o.rgb = mix(vec3(0.01, 0.02, 0.13), vec3(0.09, 0.17, 0.58), glow);
		o.rgb += rays(c, 10.0, -0.3) * vec3(0.72, 0.52, 0.12);
	} else if (theme == 7) { // Masters: cut-gem facets catching the light.
		vec2 q = vec2(p.x + p.y * 0.55, p.x - p.y * 0.55) * 3.6;
		float f = hash(floor(q) + step(fract(q.x), fract(q.y)) * 17.0);
		o.rgb = mix(vec3(0.07, 0.02, 0.13), vec3(0.5, 0.16, 0.8), f * 0.75 + glow * 0.3);
		o.rgb += pow(max(0.0, sin(TIME * 0.9 + f * TAU_)), 12.0) * vec3(0.9, 0.7, 0.35);
	} else if (theme == 8) { // Road to the Playoffs: highway at dusk.
		float hz = 0.62;
		o.rgb = mix(vec3(0.16, 0.2, 0.5), vec3(1.0, 0.55, 0.2), smoothstep(0.0, hz, p.y));
		if (p.y > hz) {
			float z = 0.16 / (p.y - hz + 0.02);
			float x = (p.x - 0.5) * z;
			o.rgb = mix(vec3(0.3, 0.2, 0.09), vec3(0.13, 0.13, 0.15), step(abs(x), 0.32));
			o.rgb = mix(o.rgb, vec3(1.0, 0.8, 0.12), step(abs(x), 0.022) * step(0.45, fract(z * 1.2 + TIME * 1.3)));
			o.rgb = mix(o.rgb, vec3(0.92), step(abs(abs(x) - 0.29), 0.012));
		}
	} else if (theme == 9) { // Gauntlet: brushed steel plates with molten seams.
		vec2 q = p * vec2(2.5, 2.5) + vec2(0.0, 0.5 * floor(p.x * 2.5));
		vec2 e = abs(fract(q) - 0.5);
		o.rgb = vec3(0.27, 0.29, 0.33) * (0.7 + 0.5 * noise(vec2(p.x * 3.0, p.y * 90.0))) + glow * 0.12;
		o.rgb = mix(o.rgb, vec3(1.0, 0.36, 0.05) * (0.7 + 0.5 * sin(TIME * 2.0 + p.y * 6.0)), smoothstep(0.465, 0.485, max(e.x, e.y)));
	} else if (theme == 10) { // Super Bowl 50: gold shimmer.
		o.rgb = mix(vec3(0.18, 0.12, 0.02), vec3(0.92, 0.7, 0.2), glow * 0.7 + 0.35 * fbm(p * 14.0));
		o.rgb += 0.6 * exp(-pow((fract((p.x + p.y) * 0.4 - TIME * 0.22) - 0.5) * 9.0, 2.0)) * vec3(1.0, 0.9, 0.55);
	} else if (theme == 11) { // Campus Heroes: chalkboard play in varsity trim.
		o.rgb = vec3(0.07, 0.2, 0.14) * (0.8 + 0.5 * fbm(p * 6.0)) + glow * 0.08;
		vec2 q = p * 4.0;
		vec2 id = floor(q), f = fract(q) - 0.5;
		float mark = hash(id) < 0.5 ? line(length(f) - 0.24, 0.025, 0.04) : max(line(f.x - f.y, 0.03, 0.05), line(f.x + f.y, 0.03, 0.05)) * step(max(abs(f.x), abs(f.y)), 0.24);
		o.rgb = mix(o.rgb, vec3(0.92), mark * 0.55 * step(0.35, hash(id + 5.0)) * (0.6 + 0.4 * noise(p * 60.0)));
	} else if (theme == 12) { // Combine Warriors: neon speed lines on a timing grid.
		o.rgb = vec3(0.02, 0.07, 0.03) + glow * vec3(0.12, 0.3, 0.06);
		vec2 g = abs(fract(p * 7.0) - 0.5);
		o.rgb += smoothstep(0.47, 0.5, max(g.x, g.y)) * vec3(0.12, 0.3, 0.08);
		float row = floor(p.y * 16.0), h = hash(vec2(row, 2.0));
		float run = fract(p.x * 0.5 + TIME * (0.4 + h) + h * 9.0);
		o.rgb += step(0.45, h) * smoothstep(0.5, 1.0, run) * step(abs(fract(p.y * 16.0) - 0.5), 0.16) * vec3(0.65, 1.0, 0.2);
	} else if (theme == 13) { // NFL Honors: stage lights.
		o.rgb = mix(vec3(0.04, 0.04, 0.1), vec3(0.22, 0.24, 0.42), glow);
		for (int i = 0; i < 3; i++) {
			vec2 b = p - vec2(0.15 + 0.35 * float(i), -0.08);
			float a = atan(b.x, b.y) - 0.32 * sin(TIME * 0.8 + float(i) * 2.1);
			o.rgb += (1.0 - smoothstep(0.05, 0.13, abs(a))) * vec3(0.55, 0.47, 0.27) * smoothstep(1.5, 0.1, b.y);
		}
	} else { // Team MVP: a burst in the club's colour.
		o.rgb = mix(tint * 0.22, tint * 1.05 + 0.1, glow) + rays(c, 9.0, 0.25) * (tint * 0.5 + 0.18);
	}
	o.rgb *= 1.0 - 0.35 * smoothstep(0.35, 0.85, length(c));
	return o;
}

vec4 foreground(vec2 p) {
	vec4 o = vec4(0.0);
	float edge = min(min(p.x, 1.0 - p.x), min(p.y, aspect * 0.76 - p.y));
	if (theme == 0) {
		float frost = smoothstep(0.2, 0.0, edge + 0.16 * (fbm(p * 11.0) - 0.45));
		o = vec4(0.88, 0.98, 1.0, frost * 0.8);
		fly(o, particles(p, 5.0, vec2(0.12, 0.65), 0.38, 0, 0.36), vec3(1.0), 0.95);
		fly(o, particles(p + 0.21, 9.0, vec2(-0.2, 1.5), 0.4, 1, 0.13), vec3(1.0), 1.2);
	} else if (theme == 1) {
		o = vec4(1.0, 0.28, 0.04, 0.55 * smoothstep(0.55, 1.0, fbm(vec2(p.x * 5.0, p.y * 4.0 + TIME * 1.1)) + (p.y / aspect - 0.62) * 1.7));
		fly(o, particles(p, 7.0, vec2(0.25, -1.5), 0.45, 1, 0.12), vec3(1.0, 0.68, 0.2), 1.5);
		fly(o, particles(p + 0.4, 12.0, vec2(-0.3, -2.6), 0.35, 1, 0.13), vec3(1.0, 0.45, 0.12), 1.4);
	} else if (theme == 2 || theme == 7 || theme == 13) {
		fly(o, particles(p, 4.5, vec2(0.0, -0.12), 0.55, 2, 0.42), theme == 7 ? vec3(0.95, 0.8, 1.0) : vec3(1.0, 0.93, 0.66), 1.2);
	} else if (theme == 3) {
		fly(o, particles(p, 7.0, vec2(0.6, -0.4), 0.3, 2, 0.4), vec3(0.75, 0.92, 1.0), 1.2);
	} else if (theme == 4) {
		o = vec4(0.62, 0.72, 0.6, 0.6 * smoothstep(0.5, 1.1, fbm(vec2(p.x * 3.0 + TIME * 0.35, p.y * 5.0)) + (p.y / aspect - 0.5) * 1.1));
	} else if (theme == 5) { // Sprocket holes down both sides.
		float s = min(p.x, 1.0 - p.x);
		float hole = step(0.018, s) * step(s, 0.058) * step(0.28, fract(p.y * 9.0 + TIME * 0.5)) ;
		o = s < 0.075 ? vec4(mix(vec3(0.06, 0.04, 0.03), vec3(0.95, 0.84, 0.62), hole), 0.95) : o;
	} else if (theme == 6 || theme == 10 || theme == 14) {
		fly(o, particles(p, 6.0, vec2(0.1, 0.9), 0.42, 3, 0.13), vec3(1.0), 1.0);
		fly(o, particles(p + 0.3, 9.0, vec2(-0.2, 1.7), 0.3, 3, 0.13), vec3(1.0), 0.9);
	} else if (theme == 8 || theme == 9) {
		fly(o, particles(p, 9.0, vec2(1.6, -0.9), 0.24, 1, 0.12), vec3(1.0, 0.72, 0.25), 1.4);
	} else if (theme == 12) {
		float scan = fract(p.y / aspect - TIME * 0.35);
		o = vec4(0.72, 1.0, 0.3, 0.55 * smoothstep(0.96, 1.0, scan));
	} else if (theme == 11) {
		fly(o, particles(p, 8.0, vec2(0.1, 0.35), 0.35, 1, 0.09), vec3(1.0), 0.9);
	}
	// Keep the face clear: effects thin out over the middle of the picture.
	vec2 c = (p - vec2(0.5, 0.42)) * vec2(1.5, 1.7);
	o.a *= mix(0.25, 1.0, smoothstep(0.12, 0.5, length(c)));
	return o;
}

void fragment() {
	vec2 p = vec2(UV.x, UV.y * aspect);
	COLOR = front ? foreground(p) : backdrop(p);
}
