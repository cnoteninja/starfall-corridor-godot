shader_type canvas_item;
// Hex energy bubble: fresnel rim + scrolling hex lattice + pulse.
uniform vec4 tint : source_color = vec4(0.0, 0.9, 1.0, 1.0);
uniform float strength = 1.0;

float hex_dist(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.73))), p.x);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float d = length(c);
	if (d > 1.0) discard;
	vec2 hp = c * 7.0 + vec2(TIME * 0.35, TIME * 0.22);
	vec2 r = vec2(1.0, 1.73);
	vec2 h = r * 0.5;
	vec2 a = mod(hp, r) - h;
	vec2 b = mod(hp - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float hd = hex_dist(gv);
	float lattice = smoothstep(0.46, 0.5, hd) * 0.55;
	float rim = smoothstep(0.72, 1.0, d);
	float pulse = 0.85 + 0.15 * sin(TIME * 5.0 - d * 9.0);
	float alpha = (0.05 + lattice * (0.25 + rim * 0.75) + rim * rim * 0.5) * pulse * strength;
	alpha *= smoothstep(1.0, 0.96, d);
	COLOR = vec4(tint.rgb * (1.0 + rim * 1.6), alpha);
}
