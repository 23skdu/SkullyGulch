shader_type canvas_item;

// Desert heat-haze distortion shader. Works on Compatibility as a lightweight
// CanvasItem effect and layers cleanly under Forward+/Mobile post-processing.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.25;
uniform float speed : hint_range(0.1, 6.0) = 2.2;
uniform float frequency : hint_range(2.0, 40.0) = 18.0;

void fragment() {
	float wave = sin(SCREEN_UV.y * frequency + TIME * speed) * cos(SCREEN_UV.x * frequency * 0.5 - TIME * speed * 0.7);
	float horizon_mask = smoothstep(0.35, 0.85, SCREEN_UV.y);
	vec2 offset = vec2(wave * 0.0025 * intensity * horizon_mask, 0.0);
	vec4 sampled = texture(screen_texture, clamp(SCREEN_UV + offset, vec2(0.0), vec2(1.0)));
	COLOR = sampled;
}

