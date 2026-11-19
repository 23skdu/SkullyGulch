shader_type canvas_item;

// Conic dune shading and Snek arena halo shader designed to pair with
// Godot 4.7's GradientTexture2D.FILL_CONIC texture resource.

uniform vec4 warm_tint : source_color = vec4(0.96, 0.72, 0.44, 0.35);
uniform vec4 shadow_tint : source_color = vec4(0.22, 0.14, 0.12, 0.45);
uniform float sweep_rotation : hint_range(-6.28318, 6.28318) = 0.0;
uniform float radial_softness : hint_range(0.05, 1.0) = 0.45;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0;
	float angle = atan(centered.y, centered.x) + sweep_rotation;
	float conic = fract((angle + PI) / (2.0 * PI));
	vec4 base = texture(TEXTURE, UV);
	vec4 halo = mix(shadow_tint, warm_tint, conic);
	float mask = smoothstep(1.0, 1.0 - radial_softness, dist);
	COLOR = vec4(mix(base.rgb, halo.rgb, halo.a * mask), max(base.a, halo.a * mask));
}

