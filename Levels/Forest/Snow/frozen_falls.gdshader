shader_type canvas_item;
render_mode unshaded;

// The distant rock and the solid ice share the same moonlight as the snowy ridge.
void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	vec3 rock = mix(vec3(0.15, 0.205, 0.31), vec3(0.285, 0.38, 0.55), smoothstep(0.70, 0.88, source.r));
	float crest = texture(TEXTURE, UV - vec2(0.0, 5.0) * TEXTURE_PIXEL_SIZE).a;
	rock += (1.0 - crest) * vec3(0.16, 0.19, 0.21);
	float cascade = step(39.0, p.y) * (1.0 - smoothstep(15.0, 26.0, abs(p.x - 253.0)));
	float rib = fract(sin(floor(p.x * 0.45) * 31.7) * 321.5);
	float facet = smoothstep(0.03, 0.48, fract(p.y * 0.012 - p.x * 0.01 + rib));
	vec3 ice = mix(vec3(0.23, 0.41, 0.56), vec3(0.63, 0.83, 0.94), rib * 0.47 + facet * 0.38);
	ice += vec3(0.12) * step(0.92, source.r);
	vec3 color = mix(rock, ice, cascade * smoothstep(0.80, 0.87, source.r));
	float shade = smoothstep(0.25, 1.0, UV.y);
	COLOR = vec4(mix(color, vec3(0.09, 0.15, 0.24), shade * 0.86), source.a);
}
