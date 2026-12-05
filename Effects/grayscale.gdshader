shader_type canvas_item;

// Чёрно-белый экран: цвет каждой точки заменяем её яркостью.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	vec3 rgb = texture(screen_texture, SCREEN_UV).rgb;
	float gray = dot(rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(gray), 1.0);
}
