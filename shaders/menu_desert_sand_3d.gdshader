shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 sand_warm : source_color = vec3(0.76, 0.44, 0.24);
uniform vec3 sand_shadow : source_color = vec3(0.36, 0.19, 0.13);
uniform vec3 rim_sunset : source_color = vec3(1.0, 0.66, 0.32);
uniform float dune_height = 1.35;
uniform float ripple_scale = 3.2;

varying float v_height;
varying vec3 v_world_pos;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d1 = sin(wpos.x * 0.14 + 0.6) * cos(wpos.z * 0.11) * dune_height;
	float d2 = sin(wpos.x * 0.31 - wpos.z * 0.22) * (dune_height * 0.32);
	float h = d1 + d2;
	VERTEX.y += h;
	v_height = h;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ripple = sin(v_world_pos.x * ripple_scale + sin(v_world_pos.z * 1.4) * 1.2) * 0.5 + 0.5;
	float slope = clamp((v_height + dune_height) / (2.0 * dune_height), 0.0, 1.0);
	vec3 base = mix(sand_shadow, sand_warm, slope * 0.75 + ripple * 0.25);

	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	ALBEDO = base;
	ROUGHNESS = mix(0.92, 0.72, ripple);
	SPECULAR = 0.22;
	EMISSION = rim_sunset * fresnel * 0.22;
}
