shader_type canvas_item;
// Bakken: hav, strand, slette, skogbunn og fjellgrunn med myke overganger. Regnes ut for hver piksel, så den er skarp i alle størrelser.
uniform sampler2D terreng : filter_nearest, repeat_disable; // R = terreng, G = andel land i nærheten
uniform sampler2D stoy : filter_linear_mipmap, repeat_enable;
uniform sampler2D rampe : filter_linear, repeat_disable;    // fra dypt hav via skum og strand til gress
uniform vec2 felt;                                          // kartets størrelse i ruter

float n(vec2 p) { return texture(stoy, (p + 0.5) / 256.0).r - 0.5; }
// Støy i flere størrelser, brukt som høyde for å gi bakken og bølgene form
float bakke(vec2 w) { return n(w * 4.3) + n(w * 9.7 + 31.0) * 0.5 + n(w * 23.0 + 7.0) * 0.28 + n(w * 58.0) * 0.13; }
float bolge(vec2 w) {
	vec2 q = w + vec2(n(w * 3.1), n(w * 2.7 + 50.0)) * 0.9;
	return n(q * vec2(9.0, 21.0)) * 0.6 + n(q * vec2(24.0, 47.0) + 17.0) * 0.35 + n(q * vec2(61.0, 97.0) + 80.0) * 0.16;
}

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
	float n4 = n(w * 1.7 + vec2(12.0, 5.0));
	float v = clamp(dot(vec4(greaterThan(t, vec4(0.5))), k) + n1 * 0.3 + n(w * 43.0) * 0.1 + n3 * 0.04, 0.0, 1.0);
	vec3 c = texture(rampe, vec2(v, 0.5)).rgb;
	const float d = 0.022;
	if (v < 0.47) {
		float hav = 1.0 - smoothstep(0.4, 0.47, v);
		float sokkel = min(1.0, dot(s, k) * 2.6);
		float e = (1.0 - sokkel) * (1.0 - v / 0.47);
		c = mix(c, vec3(0.042, 0.092, 0.128), e * 0.85) * (1.0 + (n2 * 0.35 + n4 * 0.3) * hav);
		float h = bolge(w);
		float lys = (bolge(w + vec2(d, d)) - h) * 2.6;
		c += (vec3(0.34, 0.42, 0.46) * max(lys, 0.0) * 0.42 - max(-lys, 0.0) * vec3(0.05, 0.075, 0.085)) * hav;
	} else {
		float skog = dot(vec4(equal(t, vec4(2.0))), k);
		float fjell = dot(vec4(equal(t, vec4(3.0))), k);
		float myr = dot(vec4(equal(t, vec4(4.0))), k);
		float e = smoothstep(0.54, 0.66, v);
		vec3 gress = mix(vec3(0.215, 0.235, 0.125), vec3(0.335, 0.31, 0.175), smoothstep(-0.16, 0.2, n4 + n2 * 0.5 + n1 * 0.2)); // friskt og tørt gress
		gress = mix(gress, vec3(0.27, 0.215, 0.145), smoothstep(0.13, 0.26, n2 + n1 * 0.5) * 0.7); // bar jord
		c = mix(c, gress, e);
		c = mix(c, vec3(0.105, 0.122, 0.07), clamp(skog * 1.6 - 0.3 + n1, 0.0, 1.0) * e * 0.85);
		c = mix(c, vec3(0.245, 0.225, 0.165), clamp(fjell * 1.6 - 0.4 + n1 * 1.4, 0.0, 1.0) * e * 0.85);
		float lys = (bakke(w + vec2(d, d)) - bakke(w - vec2(d, d))) * 1.9;
		c *= 1.0 + clamp(lys, -0.45, 0.5) * mix(0.35, 1.0, e);
		c *= 1.0 + n3 * 0.3 + n(w * 131.0) * 0.22;
		float m = clamp(myr * 1.7 - 0.35 + n1 * 1.2, 0.0, 1.0) * e; // våt torv med tuer av mose og mørke pytter
		vec3 torv = mix(vec3(0.115, 0.098, 0.062), vec3(0.205, 0.195, 0.085), smoothstep(-0.12, 0.16, n(w * 13.0 + 60.0) + n3 * 0.5));
		c = mix(c, torv * (1.0 + clamp(lys, -0.45, 0.5) * 0.7 + n(w * 131.0) * 0.25), m * 0.9);
		float bredt = n(w * vec2(17.0, 27.0) + vec2(17.0, 71.0)) - n(w * vec2(4.0, 6.0) + vec2(17.0, 71.0)) * 0.6; // uten de store formene, så pyttene ikke flyter sammen til tjern
		float pytt = smoothstep(0.07, 0.13, bredt + n3 * 0.15) * smoothstep(0.4, 0.75, m);
		c = mix(c, vec3(0.062, 0.084, 0.088) + vec3(0.3, 0.36, 0.38) * max(n(w * vec2(9.0, 31.0)), 0.0) * 0.4, pytt * 0.85);
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
