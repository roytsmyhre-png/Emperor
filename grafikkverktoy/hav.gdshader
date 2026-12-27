shader_type spatial;
uniform sampler2D stoy : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float b(vec2 q) { return texture(stoy, q * vec2(0.0042, 0.011)).r + texture(stoy, q * vec2(0.017, 0.043) + 0.3).r * 0.42 + texture(stoy, q * vec2(0.06, 0.13)).r * 0.14; }
void fragment() {
	float d = 0.35;
	float h = b(p.xz);
	vec3 n = normalize(vec3(-(b(p.xz + vec2(d, 0.0)) - h) * 3.4, d, -(b(p.xz + vec2(0.0, d)) - h) * 3.4));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.026, 0.034);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
}
