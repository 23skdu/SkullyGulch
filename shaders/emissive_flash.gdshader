shader_type canvas_item;

// HDR-valued muzzle flash shader (emission > 1.0) for Forward+/Mobile HDR
// output with an automatic soft SDR roll-off for Compatibility/Web builds.

uniform vec4 flash_color : source_color = vec4(1.0, 0.82, 0.36, 1.0);
uniform float hdr_intensity : hint_range(1.0, 8.0) = 3.0;
uniform bool sdr_fallback = false;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float radial = clamp(1.0 - length(centered), 0.0, 1.0);
	float core = pow(radial, 1.8);
	float gain = sdr_fallback ? min(hdr_intensity, 1.35) : hdr_intensity;
	vec3 rgb = flash_color.rgb * gain * core;
	if (sdr_fallback) {
		rgb = rgb / (vec3(1.0) + rgb);
	}
	COLOR = vec4(rgb, flash_color.a * core);
}

