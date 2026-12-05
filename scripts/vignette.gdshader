shader_type canvas_item;

uniform float hurt_amt : hint_range(0.0, 1.0) = 0.0;
uniform float low_hp : hint_range(0.0, 1.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.62;
uniform vec4 fog_tint : source_color = vec4(0.10, 0.09, 0.13, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 c = uv - 0.5;
	float dist = length(c * vec2(1.18, 1.0));
	float vig = smoothstep(0.32, 0.88, dist) * vignette_strength;

	// subtle drifting gothic dungeon mist around edges
	float t = TIME * 0.06;
	float mist = noise(uv * vec2(4.2, 2.8) + vec2(t, -t * 0.6)) * 0.65 + noise(uv * vec2(8.0, 5.0) - vec2(t * 1.4, t * 0.4)) * 0.35;
	float mist_alpha = smoothstep(0.26, 0.78, dist) * mist * 0.22;

	vec3 col = mix(vec3(0.015, 0.012, 0.02), fog_tint.rgb, mist_alpha * 1.6);
	float alpha = clamp(vig + mist_alpha, 0.0, 0.86);

	// hurt / low-hp crimson pulse
	float pulse = low_hp * (0.45 + 0.55 * sin(TIME * 5.0));
	float red = clamp(hurt_amt * 0.7 + pulse * 0.45, 0.0, 0.85);
	if (red > 0.001) {
		float edge = smoothstep(0.22, 0.72, dist);
		col = mix(col, vec3(0.58, 0.02, 0.02), clamp(edge * red * 1.4, 0.0, 0.9));
		alpha = clamp(alpha + edge * red * 0.55, 0.0, 0.92);
	}

	COLOR = vec4(col, alpha);
}
