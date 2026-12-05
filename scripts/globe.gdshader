shader_type canvas_item;

uniform float fill_level : hint_range(0.0, 1.0) = 0.85;
uniform vec4 liquid_dark : source_color = vec4(0.28, 0.02, 0.03, 1.0);
uniform vec4 liquid_bright : source_color = vec4(0.88, 0.12, 0.10, 1.0);
uniform vec4 liquid_glow : source_color = vec4(1.0, 0.42, 0.25, 1.0);
uniform float swirl_speed = 1.1;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.05 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	if (r > 1.0) {
		discard;
	}
	float t = TIME * swirl_speed;
	// spherical refraction offset
	float z = sqrt(max(0.0, 1.0 - r * r));
	vec2 sph = uv / (0.55 + z * 0.65);

	// dark obsidian glass interior background
	vec3 col = vec3(0.035, 0.025, 0.035) * (0.4 + 0.6 * z);

	// animated wave meniscus
	float y_height = 1.0 - UV.y;
	float wave = (sin(uv.x * 5.2 + t * 2.4) * 0.018 + sin(uv.x * 11.0 - t * 3.1) * 0.008) * smoothstep(0.0, 0.12, fill_level) * smoothstep(1.0, 0.88, fill_level);
	float level = fill_level + wave;

	if (y_height < level) {
		float depth = clamp((level - y_height) / max(0.05, level), 0.0, 1.0);
		vec2 flow1 = sph * 2.6 + vec2(t * 0.28, -t * 0.55);
		vec2 flow2 = sph * 4.2 + vec2(-t * 0.35, -t * 0.72);
		float n1 = fbm(flow1);
		float n2 = fbm(flow2 + n1 * 1.4);
		float caustic = pow(clamp(n2 * 1.35, 0.0, 1.0), 1.8);

		vec3 liq = mix(liquid_bright.rgb, liquid_dark.rgb, clamp(depth * 0.65 + (1.0 - z) * 0.55, 0.0, 1.0));
		liq = mix(liq, liquid_glow.rgb, caustic * 0.52 * z);

		// glowing liquid surface meniscus
		float surf = smoothstep(0.045, 0.0, level - y_height);
		liq += liquid_glow.rgb * surf * 0.55;
		col = liq;
	}

	// glass inner shadow around edge + subtle bottom bounce light
	float fresnel = pow(clamp(1.0 - z, 0.0, 1.0), 2.2);
	col *= mix(1.0, 0.32, fresnel);
	col += liquid_bright.rgb * smoothstep(0.45, 0.95, uv.y) * (1.0 - fresnel) * 0.12 * step(0.05, fill_level);

	// curved upper-left glass specular highlight
	vec2 hl_uv = uv - vec2(-0.34, -0.36);
	float hl_main = exp(-dot(hl_uv * vec2(1.4, 2.2), hl_uv * vec2(1.4, 2.2)) * 9.0);
	float hl_dot = exp(-dot((uv - vec2(-0.46, -0.48)) * 4.5, (uv - vec2(-0.46, -0.48)) * 4.5));
	float rim_arc = smoothstep(0.82, 0.94, r) * smoothstep(1.0, 0.95, r) * smoothstep(0.2, -0.7, uv.x + uv.y);
	col += vec3(1.0, 0.97, 0.92) * (hl_main * 0.36 + hl_dot * 0.35 + rim_arc * 0.25);

	float aa = smoothstep(1.0, 0.975, r);
	COLOR = vec4(col, aa);
}
