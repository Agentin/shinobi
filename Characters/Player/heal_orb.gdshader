shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = (UV - 0.5) * 2.2;
	float r = length(p);
	float aa = max(fwidth(r) * 0.55, 0.001);
	float z = sqrt(max(0.0, 1.0 - dot(p, p)));
	float light = clamp(0.24 + 0.64 * z + 0.33 * (p.x - p.y), 0.0, 1.0);
	vec3 lavender = mix(vec3(0.40, 0.18, 0.70), vec3(0.86, 0.73, 1.0), light);

	// Отражённый свет по краю и мягкий овальный блик справа сверху.
	float rim = smoothstep(0.72, 0.94, r);
	lavender = mix(lavender, vec3(0.93, 0.83, 1.0), 0.65 * rim);
	vec2 h = p - vec2(0.44, -0.52);
	vec2 spot = vec2(dot(h, vec2(0.8, 0.6)) / 0.34, dot(h, vec2(-0.6, 0.8)) / 0.16);
	lavender = mix(lavender, vec3(1.0), exp(-dot(spot, spot)));

	vec3 ink = vec3(0.17, 0.07, 0.26);
	vec3 orb = mix(lavender, ink, smoothstep(0.92 - aa, 0.92 + aa, r));
	float coverage = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
	COLOR *= vec4(orb, coverage);
}
