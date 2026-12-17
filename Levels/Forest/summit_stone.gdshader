shader_type canvas_item;
render_mode unshaded;

uniform float summit_y = -800.0;
varying float depth;

void vertex() {
	depth = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y - summit_y;
}

// Leave the steps and the edges of the ravines bright. Fade out the repeated
// rows of masonry in the depths, even when the camera follows a falling player.
void fragment() {
	float shade = floor(16.0 * smoothstep(8.0, 256.0, depth)) / 16.0;
	COLOR.rgb = mix(COLOR.rgb, vec3(0.085, 0.062, 0.105), shade * 0.97);
}
