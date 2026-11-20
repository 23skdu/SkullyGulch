shader_type canvas_item;

uniform vec4 vignette_color : source_color = vec4(0.05, 0.02, 0.04, 0.56);
uniform vec4 horizon_glow : source_color = vec4(0.96, 0.52, 0.20, 0.12);
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.62;

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vig = smoothstep(0.32, 0.32 + vignette_softness, dist);

	float shimmer = sin(uv.y * 55.0 - TIME * 2.2 + uv.x * 12.0) * 0.5 + 0.5;
	float horizon_band = exp(-pow((uv.y - 0.52) * 5.0, 2.0));

	vec3 col = mix(horizon_glow.rgb, vignette_color.rgb, vig);
	float alpha = clamp(vig * vignette_color.a + horizon_band * horizon_glow.a * (0.65 + 0.35 * shimmer), 0.0, 0.75);
	COLOR = vec4(col, alpha);
}
