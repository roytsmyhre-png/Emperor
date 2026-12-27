shader_type canvas_item;
// Bakken: hav, strand, slette, skogbunn og fjellgrunn med myke overganger. Regnes ut for hver piksel, så den er skarp i alle størrelser.
uniform sampler2D terreng : filter_nearest, repeat_disable; // R = terreng, G = andel land i nærheten
uniform sampler2D stoy : filter_linear_mipmap, repeat_enable;
uniform sampler2D rampe : filter_linear, repeat_disable;    // fra dypt hav via skum og strand til gress
uniform vec2 felt;                                          // kartets størrelse i ruter

float n(vec2 p) { return texture(stoy, (p + 0.5) / 256.0).r - 0.5; }

void fragment() {
	vec2 w = UV * felt;
	vec2 f = w - 0.5;
	ivec2 q = ivec2(floor(f));
	vec2 a = fract(f);
	ivec2 maks = ivec2(felt) - 1;
	vec4 k = vec4((1.0 - a.x) * (1.0 - a.y), a.x * (1.0 - a.y), (1.0 - a.x) * a.y, a.x * a.y);
	vec4 t;
	vec4 s;
	for (int i = 0; i < 4; i++) {
		vec2 r = texelFetch(terreng, clamp(q + ivec2(i & 1, i >> 1), ivec2(0), maks), 0).rg;
		t[i] = floor(r.r * 255.0 + 0.5);
		s[i] = r.g;
	}
	float n1 = n(w * 21.3);
	float n2 = n(w * 5.1 + vec2(40.0, 90.0));
	float n3 = n(w * 67.0);
	float v = clamp(dot(vec4(greaterThan(t, vec4(0.5))), k) + n1 * 0.3 + n3 * 0.04, 0.0, 1.0);
	vec3 c = texture(rampe, vec2(v, 0.5)).rgb;
	if (v < 0.45) {
		float sokkel = min(1.0, dot(s, k) * 2.6);
		float e = (1.0 - sokkel) * (1.0 - v / 0.45);
		c = mix(c, vec3(24.0, 52.0, 142.0) / 255.0, e * 0.8) * (1.0 + n2 * 0.22 + n1 * 0.07);
	} else if (v > 0.56) {
		float skog = dot(vec4(equal(t, vec4(2.0))), k);
		float fjell = dot(vec4(equal(t, vec4(3.0))), k);
		float e = min(1.0, (v - 0.56) * 12.0);
		c = mix(c, vec3(44.0, 116.0, 56.0) / 255.0, clamp(skog * 1.5 - 0.3 + n1, 0.0, 1.0) * e * 0.75);
		c = mix(c, vec3(139.0, 134.0, 100.0) / 255.0, clamp(fjell * 1.6 - 0.35 + n1, 0.0, 1.0) * e * 0.8);
		c *= 1.0 + (n2 * 0.3 + n1 * 0.1 + n3 * 0.22) * e;
		c.r *= 1.0 + n2 * 0.25 * e;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
