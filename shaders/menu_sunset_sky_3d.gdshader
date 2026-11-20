shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.14, 0.08, 0.18);
uniform vec3 mid_sky_color : source_color = vec3(0.56, 0.21, 0.19);
uniform vec3 horizon_color : source_color = vec3(0.95, 0.56, 0.24);
uniform vec3 ground_color : source_color = vec3(0.22, 0.12, 0.09);
uniform vec3 sun_color : source_color = vec3(1.0, 0.86, 0.54);
uniform vec3 sun_direction = vec3(0.26, 0.16, -0.95);

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;
	vec3 col;
	if (y >= 0.0) {
		float low_band = smoothstep(0.0, 0.28, y);
		float high_band = smoothstep(0.22, 0.78, y);
		col = mix(horizon_color, mid_sky_color, low_band);
		col = mix(col, zenith_color, high_band);
	} else {
		col = mix(horizon_color * 0.65, ground_color, smoothstep(0.0, -0.25, y));
	}

	// Soft desert sunset clouds drifting along the horizon
	float cloud_wave = sin(dir.x * 7.0 + TIME * 0.06) * cos(dir.z * 5.0 - TIME * 0.04);
	float cloud_band = smoothstep(0.06, 0.24, y) * (1.0 - smoothstep(0.28, 0.52, y));
	col = mix(col, vec3(0.32, 0.16, 0.24), clamp(cloud_wave * 0.5 + 0.5, 0.0, 1.0) * cloud_band * 0.35);

	// Low blazing desert sun + atmospheric halo
	vec3 sun_dir = normalize(sun_direction);
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float halo = pow(sun_dot, 12.0) * 0.45 + pow(sun_dot, 64.0) * 0.65;
	float disc = smoothstep(0.9965, 0.9985, sun_dot);
	col += sun_color * halo;
	col = mix(col, vec3(1.0, 0.94, 0.78), disc);

	COLOR = col;
}
