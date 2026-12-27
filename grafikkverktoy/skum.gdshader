shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Skum langs skroget og i kjølvannet
uniform sampler2D stoy : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float n = texture(stoy, p.xz * vec2(0.012, 0.03)).r;
	float m = texture(stoy, p.xz * 0.05).r;
	float kant = 1.0 - abs(UV.y * 2.0 - 1.0);
	float bak = smoothstep(-0.78, -0.5, UV.x);
	ALBEDO = vec3(0.62, 0.68, 0.7);
	ALPHA = smoothstep(0.0, 0.25, kant) * smoothstep(0.78, 0.98, n * 0.55 + m * 0.5) * bak * 0.75;
}
