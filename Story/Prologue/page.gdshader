shader_type canvas_item;
render_mode unshaded;

uniform vec2 center;
uniform vec2 extent;
uniform float stage = -1.0;
uniform float dissolve = 0.0;

// Средний ряд разделён наклонной полосой от (440, 742) до (343, 1130).
float panel_at(vec2 p) {
	if (p.y < 207.0) { return 0.0; }
	if (p.y < 742.0) { return 1.0; }
	if (p.y < 1130.0) {
		return p.x < 440.0 - (p.y - 742.0) * 0.25 ? 2.0 : 3.0;
	}
	return 4.0;
}

void fragment() {
	vec2 offset = (UV - 0.5) * extent;
	vec2 p = center + offset;
	float panel = panel_at(p);
	float distance_to_stage = abs(stage - panel);
	// Ребёнок остаётся виден, когда справа появляется Минато.
	if (panel == 2.0 && stage > 2.0) {
		distance_to_stage = max(0.0, stage - 3.0);
	}
	float reveal = 1.0 - smoothstep(0.08, 1.0, distance_to_stage);
	if (p.x < 0.0 || p.y < 0.0 || p.x >= 1024.0 || p.y >= 1536.0) {
		reveal = 0.0;
	}

	// Мягкий фон в цвет текущего кадра, без растягивания рисунка и текста.
	vec2 sample_uv = clamp((center + offset * 0.4) * TEXTURE_PIXEL_SIZE, vec2(0.04), vec2(0.96));
	vec3 backdrop = textureLod(TEXTURE, sample_uv, 6.0).rgb;
	backdrop = vec3(0.016, 0.012, 0.03) + backdrop * (0.32 - 0.46 * dot(UV - 0.5, UV - 0.5));
	vec3 ink = texture(TEXTURE, p * TEXTURE_PIXEL_SIZE).rgb;
	// Лес проступает сначала по краям, затем под последним кадром.
	float fade = mix(smoothstep(0.0, 0.76, dissolve), smoothstep(0.12, 1.0, dissolve), reveal);
	COLOR = vec4(mix(backdrop, ink, reveal), 1.0 - fade);
}
