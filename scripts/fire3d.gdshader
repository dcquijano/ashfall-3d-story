shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 flame_core : source_color = vec4(1.0, 0.88, 0.42, 1.0);
uniform vec4 flame_mid : source_color = vec4(1.0, 0.38, 0.05, 1.0);
uniform vec4 flame_tip : source_color = vec4(0.65, 0.08, 0.01, 1.0);
uniform float speed = 3.2;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float y = 1.0 - UV.y; // 0 at base, 1 at top
	float x = (UV.x - 0.5) * 2.0; // -1..1
	float t = TIME * speed;

	float n1 = fbm(vec2(UV.x * 3.5, y * 3.0 - t * 1.15));
	float n2 = fbm(vec2(UV.x * 6.5 + 2.3, y * 4.8 - t * 1.65));
	float sway = (n1 - 0.5) * 0.45 * y;

	// Strict teardrop envelope that ALWAYS hits 0 well inside the quad edges
	float max_w = mix(0.56, 0.03, pow(y, 0.92));
	float rad = abs(x + sway) / max(max_w, 0.02);
	float horiz_fade = smoothstep(0.92, 0.15, rad) * smoothstep(0.84, 0.48, abs(x));
	float vert_fade = smoothstep(0.02, 0.22, y) * smoothstep(0.84, 0.20, y);

	float fire = horiz_fade * vert_fade * (0.65 + n2 * 0.75);
	float mask = smoothstep(0.18, 0.58, fire);

	vec3 col = mix(flame_tip.rgb, flame_mid.rgb, smoothstep(0.20, 0.55, fire));
	col = mix(col, flame_core.rgb, smoothstep(0.55, 0.92, fire) * (1.0 - y * 0.55));

	ALBEDO = col * 1.3 * mask;
	ALPHA = clamp(mask * 0.88, 0.0, 1.0);
}
