shader_type canvas_item;
render_mode unshaded;

// Draw in the same whole world pixels as the forest tiles.
varying vec2 pool_position;

void vertex() {
	pool_position = VERTEX - vec2(0.0, 24.0);
}

float hash(float n) {
	return fract(sin(n * 17.217 + 1.751) * 7943.21);
}

void fragment() {
	vec2 p = floor(pool_position);
	float t = floor(TIME * 12.0) / 12.0;
	float ripple = sin(p.x * 0.063 + t * 1.9) + 0.7 * sin(p.x * 0.127 - t * 1.3);
	float depth = p.y - floor((ripple + 1.7) * 0.42);
	vec3 gold = vec3(1.0, 0.855, 0.40);
	vec3 orange = vec3(1.0, 0.46, 0.115);
	vec3 red = vec3(0.835, 0.207, 0.121);
	vec3 crust = vec3(0.38, 0.113, 0.153);
	vec4 ink = vec4(0.0);

	if (p.y < 0.0) {
		// Isolated embers brighten at the surface and fade as they rise.
		float cell = floor(p.x / 34.0);
		float phase = fract(t * (0.32 + hash(cell) * 0.23) + hash(cell + 6.0));
		float drift = 5.0 * sin(phase * 3.2 + cell);
		vec2 ember = vec2(7.0 + hash(cell + 2.0) * 19.0 + drift, -2.0 - phase * 19.0);
		vec2 d = abs(vec2(mod(p.x, 34.0), p.y) - floor(ember));
		if (d.x < 0.9 && d.y < 1.5 && phase < 0.85) {
			ink = vec4(mix(gold, orange, phase), 1.0 - phase);
		}
	} else {
		// Long bright channels drift around islands of cooling basalt.
		float stream = sin(p.x * 0.09 + depth * 0.58 - t * 1.4);
		stream += 0.75 * sin(p.x * 0.027 - depth * 0.91 + t * 0.8);
		stream += 0.45 * sin(p.x * 0.17 + depth * 0.33 + t * 0.48);
		vec3 rock = mix(red, crust, clamp(depth * 0.039 + stream * 0.35, 0.0, 1.0));
		vec3 lava = stream < -0.7 ? orange : rock;
		if (stream < -1.35 && depth < 15.0) {
			lava = gold;
		}
		if (depth < 1.0) {
			lava = gold;
		} else if (depth < 2.0 || (depth < 4.0 && stream < 0.35)) {
			lava = orange;
		}
		ink = vec4(lava, 1.0);
	}
	COLOR = ink;
}
