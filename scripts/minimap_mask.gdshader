shader_type canvas_item;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	if (r > 1.0) {
		discard;
	}
	vec4 tex = texture(TEXTURE, UV);
	float fade = smoothstep(1.0, 0.82, r);
	vec3 bg = vec3(0.045, 0.038, 0.035);
	vec3 c = mix(bg, tex.rgb, tex.a);
	c *= mix(1.0, 0.55, smoothstep(0.62, 0.98, r));
	COLOR = vec4(c, fade * 0.92);
}
