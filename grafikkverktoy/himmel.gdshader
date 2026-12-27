shader_type sky;
// Skumring med tunge skyer og en lav, rød sol
uniform sampler2D stoy : repeat_enable, filter_linear_mipmap;
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.42, 0.17, 0.07), vec3(0.12, 0.09, 0.1), smoothstep(0.0, 0.09, y));
	c = mix(c, vec3(0.028, 0.036, 0.052), smoothstep(0.05, 0.3, y));
	vec3 sol = normalize(vec3(0.17, 0.022, -1.0));
	float s = max(dot(EYEDIR, sol), 0.0);
	c += vec3(0.9, 0.34, 0.1) * pow(s, 220.0) * 0.8 + vec3(1.0, 0.6, 0.3) * smoothstep(0.99985, 0.99992, s) * 1.2;
	vec2 q = EYEDIR.xz / (y + 0.09);
	float k = texture(stoy, q * vec2(0.035, 0.05)).r * 0.65 + texture(stoy, q * vec2(0.12, 0.17)).r * 0.35;
	float sky = smoothstep(0.8, 0.93, k) * smoothstep(0.0, 0.05, y);
	c = mix(c, vec3(0.03, 0.032, 0.04) + vec3(0.32, 0.12, 0.05) * pow(s, 14.0) * 0.5, sky * 0.9);
	COLOR = c;
}
