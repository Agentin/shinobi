shader_type canvas_item;
render_mode unshaded;

uniform vec2 size_px;

const vec3 SHADE = vec3(0.114, 0.197, 0.292);
const vec3 DEEP = vec3(0.141, 0.324, 0.449);
const vec3 CURRENT = vec3(0.204, 0.465, 0.576);
const vec3 SHIMMER = vec3(0.357, 0.651, 0.718);
const vec3 MIST = vec3(0.578, 0.813, 0.824);
const vec3 FOAM = vec3(0.831, 0.948, 0.912);

float random_cell(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

// Shifting water runs over slower, broad folds in the curtain.
float folds(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float a = mix(random_cell(cell), random_cell(cell + vec2(1, 0)), f.x);
	float b = mix(random_cell(cell + vec2(0, 1)), random_cell(cell + vec2(1, 1)), f.x);
	return mix(a, b, f.y);
}

// Uneven lengths and staggered starts keep the spray from moving in rows.
float streak(vec2 p, float t, float width, float length_px, float speed) {
	float lane = floor(p.x / width);
	float offset = random_cell(vec2(lane, width));
	float y = (p.y - t * speed * (0.8 + offset * 0.4)) / length_px + offset;
	float seed = random_cell(vec2(lane, floor(y)));
	float x = abs(mod(p.x, width) - floor(1.0 + seed * (width - 2.0)));
	float taper = abs(fract(y) - 0.5) * 2.0;
	return float(x < 1.0 + 0.17 * width * seed * (1.0 - taper) && taper < seed * 0.68);
}

// Bubbles overlap in two rows at the foot of the falls.
float froth(float x, float t, float span) {
	float n = floor(x / span);
	float r = random_cell(vec2(n, span));
	float dx = 2.0 * fract(x / span) - 1.0;
	float dome = sqrt(max(0.0, 1.0 - dx * dx));
	return span * dome * (0.21 + r * 0.22 + 0.07 * sin(t * 5.0 + r * 14.0));
}

void fragment() {
	vec2 p = floor(UV * size_px);
	float t = floor(TIME * 18.0) / 18.0;
	float bottom = size_px.y - p.y;
	float side = min(p.x, size_px.x - p.x);
	float x = p.x + 2.0 * sin(p.y * 0.038 - t * 2.6 + p.x * 0.07);
	float sheet = folds(vec2(x / 63.0, p.y / 280.0));
	float flow = folds(vec2(x / 13.0, (p.y - t * 98.0) / 91.0));
	float current = 0.52 * sheet + 0.48 * flow;
	float shade = smoothstep(0.0, 75.0, side);
	vec3 water = mix(DEEP, CURRENT, floor(current * 5.0) * 0.25);
	if (current > 0.62) {
		water = mix(CURRENT, SHIMMER, current);
	}
	if (current > 0.81) {
		water = mix(SHIMMER, MIST, 0.52);
	}
	float ribbon = streak(vec2(floor(x), p.y), t, 18.0, 132.0, 174.0);
	float glint = streak(p, t, 7.0, 104.0, 224.0);
	water = mix(water, SHIMMER, ribbon * 0.63);
	water = mix(water, MIST, glint * (0.27 + 0.41 * sheet));
	water = mix(SHADE, water, 0.24 + 0.76 * shade);

	// The thin crest curls over the edge and breaks up into streams.
	if (p.y < 44.0) {
		float lip = folds(vec2(p.x / 9.0, t * 1.3));
		float depth = p.y - 4.0 * lip;
		if (depth < 3.0) {
			water = FOAM;
		} else if (depth < 6.0 + 9.0 * lip) {
			water = MIST;
		} else if (depth < 10.0 + 28.0 * lip * lip) {
			water = mix(water, SHIMMER, 0.72);
		}
	}

	if (bottom < 124.0) {
		float haze = folds(vec2((p.x - t * 12.0) / 47.0, (p.y + t * 9.0) / 27.0));
		float cloud = 1.0 - smoothstep(0.0, 110.0, bottom - haze * 26.0);
		water = mix(water, MIST, floor(cloud * 6.0) * 0.115);
		float back = max(froth(p.x, t, 62.0), froth(p.x + 16.0, t, 39.0));
		float front = max(froth(p.x + 4.0, t, 31.0), froth(p.x + 7.0, t, 23.0));
		if (bottom < 19.0 + back) {
			water = MIST;
		}
		if (bottom < 9.0 + front) {
			water = FOAM;
		}
		float spray = streak(vec2(p.x, bottom), t, 11.0, 34.0, 44.0);
		if (bottom < 47.0 + haze * 32.0 && spray > 0.0) {
			water = FOAM;
		}
	}
	COLOR = vec4(water, 1.0);
}
