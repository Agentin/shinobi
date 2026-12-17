shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (progress < 1.0) {
		// В каждом кадре анимации свет поднимается от ступней к голове.
		float y = mix(0.94, 0.03, smoothstep(0.0, 0.68, progress));
		float wave = 1.0 - smoothstep(0.0, 0.2, abs(UV.y - y));
		float power = smoothstep(0.0, 0.07, progress) * (1.0 - smoothstep(0.35, 0.86, progress));
		vec3 light = mix(vec3(0.76, 0.48, 1.0), vec3(0.93, 1.0, 1.0), wave);
		COLOR.rgb = mix(COLOR.rgb, light, power * (0.18 + 0.55 * wave));

		// Обводка повторяет силуэт текущего кадра, включая бег и прыжок.
		vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
		float rim = max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		rim = max(rim, max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		if (COLOR.a < 0.01) {
			COLOR = vec4(light, rim * power);
		}
	}
}
