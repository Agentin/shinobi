shader_type canvas_item;
render_mode unshaded;

uniform sampler2D clouds : filter_nearest, repeat_enable;
uniform sampler2D wisps : filter_nearest, repeat_enable;
uniform sampler2D peak : filter_nearest, repeat_disable;
uniform sampler2D ridge : filter_nearest, repeat_enable;
uniform sampler2D forest : filter_nearest, repeat_enable;
uniform sampler2D pagoda : filter_nearest, repeat_disable;
uniform sampler2D sakura : filter_nearest, repeat_enable;
uniform vec2 pan;

varying vec2 world;
const vec2 JAPAN_SIZE = vec2(353.0, 180.0);

void vertex() {
	world = VERTEX;
}

// Wrap the distant hills horizontally but keep the sky clear above their tops.
vec2 landscape_uv(vec2 p) {
	return vec2(p.x, clamp(p.y, 0.5, 179.5)) / JAPAN_SIZE;
}

void fragment() {
	vec2 p = floor(world);
	vec2 sky = p - round(pan * 0.48);
	float glow = distance(sky, vec2(432.0, 59.0));
	vec3 color = mix(vec3(0.52, 0.25, 0.49), vec3(1.0, 0.48, 0.41), smoothstep(-45.0, 85.0, sky.y));
	color = mix(color, vec3(1.0, 0.76, 0.52), smoothstep(44.0, 128.0, sky.y));
	color += vec3(0.37, 0.17, 0.025) * (1.0 - smoothstep(2.0, 202.0, glow));
	color = mix(color, vec3(1.0, 0.83, 0.49), step(glow, 43.0));

	// Wind moves the flattened cloud banks independently from the thin wisps.
	vec4 cloud = texture(clouds, (sky - vec2(TIME * 2.8, 13.0)) / vec2(732.0, 100.0));
	vec3 cloud_color = mix(vec3(0.73, 0.27, 0.43), vec3(1.0, 0.61, 0.36), smoothstep(0.49, 0.71, cloud.r));
	color = mix(color, cloud_color, cloud.a * 0.56 * smoothstep(12.0, 25.0, sky.y));
	float haze = texture(wisps, (sky - vec2(TIME * 5.2, 32.0)) / vec2(391.0, 108.0)).a;
	color = mix(color, vec3(1.0, 0.72, 0.47), haze * 0.7);

	vec2 far = p - round(pan * 0.37);
	float back = texture(ridge, landscape_uv(vec2(far.x * 0.74 - 14.0, far.y - 7.0))).a;
	color = mix(color, vec3(0.83, 0.39, 0.49), back);
	vec4 mountain = texture(peak, (far - vec2(68.0, -2.0)) / JAPAN_SIZE);
	color = mix(color, vec3(0.61, 0.30, 0.46) + mountain.b * vec3(0.17, 0.078, 0.043), mountain.a);
	color = mix(color, vec3(1.0, 0.60, 0.51), smoothstep(87.0, 151.0, far.y) * 0.85);

	vec2 mid = p - round(pan * 0.26);
	vec4 temple = texture(pagoda, (mid - vec2(576.0, 4.0)) / JAPAN_SIZE);
	float hill = texture(ridge, landscape_uv((mid - vec2(409.0, 30.0)) * vec2(0.85, 1.0))).a;
	vec3 violet = vec3(0.38, 0.21, 0.37);
	color = mix(color, violet + temple.r * vec3(0.27, 0.094, 0.046), temple.a);
	color = mix(color, violet, hill);
	float mist = texture(clouds, (mid + vec2(TIME * 1.2, -95.0)) / vec2(265.0, 119.0)).a;
	color = mix(color, vec3(0.94, 0.49, 0.56), smoothstep(114.0, 173.0, mid.y + mist * 7.0) * 0.85);

	vec2 near = p - round(pan * 0.16);
	float slope = texture(forest, landscape_uv(near - vec2(116.0, 17.0 + 14.0 * sin(near.x * 0.026)))).a;
	color = mix(color, vec3(0.32, 0.19, 0.33), slope);
	color = mix(color, vec3(0.90, 0.47, 0.57), smoothstep(138.0, 202.0, near.y + mist * 5.0) * 0.78);

	vec2 grove = p - round(pan * 0.09);
	float woods = texture(ridge, landscape_uv((grove - vec2(258.0, 88.0)) * vec2(-0.88, 1.0))).a;
	color = mix(color, vec3(0.43, 0.24, 0.40), woods * 0.87);
	vec4 flowers = texture(sakura, landscape_uv((grove - vec2(125.0, 171.0)) * 1.65));
	vec4 blossom = texture(sakura, landscape_uv((grove - vec2(29.0, 183.0)) * vec2(-1.22, 1.68)));
	vec3 pink = mix(vec3(0.39, 0.20, 0.35), vec3(0.85, 0.45, 0.54), flowers.g);
	color = mix(color, pink, flowers.a * 0.64);
	color = mix(color, violet + vec3(0.36, 0.15, 0.19) * blossom.g, blossom.a * 0.74);
	color = mix(color, vec3(0.96, 0.54, 0.59), smoothstep(182.0, 245.0, grove.y) * 0.74);
	COLOR = vec4(color, 1.0);
}
