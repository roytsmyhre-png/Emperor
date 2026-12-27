shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Berg med gress nederst, ur og sprekker, og snø på de høyeste toppene. COLOR.r er hvor fast kanten er.
uniform sampler2D stoy : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int niva = 0;
uniform float topp = 60.0;
uniform bool maske = false;
varying vec3 p;
varying vec3 nn;
void vertex() { p = VERTEX; nn = NORMAL; }
float s(vec2 q) { return texture(stoy, q).r; }
void fragment() {
	vec3 vekt = pow(abs(nn), vec3(3.0));
	vekt /= dot(vekt, vec3(1.0));
	float a = s(p.zy * 0.011) * vekt.x + s(p.xz * 0.011) * vekt.y + s(p.xy * 0.011) * vekt.z;
	float b = s(p.zy * 0.045) * vekt.x + s(p.xz * 0.045) * vekt.y + s(p.xy * 0.045) * vekt.z;
	float lagd = s(vec2(p.y * 0.03 + p.x * 0.004, p.z * 0.004));
	float flat_ = nn.y;
	float h = p.y / topp;
	vec3 berg = niva == 0 ? vec3(0.19, 0.165, 0.115) : niva == 1 ? vec3(0.2, 0.158, 0.12) : vec3(0.15, 0.155, 0.17);
	berg *= mix(0.1, 0.52, smoothstep(0.62, 1.0, a * 0.5 + b * 0.3 + lagd * 0.2));
	vec3 gress = mix(vec3(0.02, 0.026, 0.009), vec3(0.046, 0.044, 0.018), smoothstep(0.72, 0.95, b));
	float g = smoothstep(0.58, 0.84, flat_ + (a - 0.86) * 1.3) * (niva == 0 ? 0.92 : (1.0 - smoothstep(0.1, niva == 1 ? 0.5 : 0.3, h + (a - 0.8) * 0.5)) * 0.85);
	vec3 c = mix(berg, gress, g);
	if (niva == 2) {
		float sno = smoothstep(0.36, 0.52, h + (a - 0.86) * 1.2) * smoothstep(0.5, 0.68, flat_ + (b - 0.86) * 0.9 + h * 0.15);
		c = mix(c, vec3(0.42, 0.46, 0.52) * (0.9 + 0.1 * b), sno);
	}
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	if (maske) {
		ALBEDO = vec3(0.0);
		EMISSION = vec3(COLOR.r);
		SPECULAR = 0.0;
	} else ALBEDO = c;
}
