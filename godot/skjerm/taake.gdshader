shader_type canvas_item;
// Krigståke: ukjente ruter er mørke med myk kant, og ruter du ikke ser nå, er dempet.
uniform sampler2D syn : filter_nearest, repeat_disable;     // R = utforsket, G = synlig nå
uniform sampler2D syn_myk : filter_linear, repeat_disable;  // samme bilde
uniform vec2 felt;
uniform bool enkel = false;                                 // minikartet viser bare det ukjente
const vec3 UKJENT = vec3(0.09, 0.082, 0.122);
const vec3 DEMPET = vec3(0.082, 0.075, 0.133);

bool mork(ivec2 q) {
	return q.x >= 0 && q.y >= 0 && q.x < int(felt.x) && q.y < int(felt.y) && texelFetch(syn, q, 0).r < 0.5;
}
float kant(float d) { return d < 11.7 ? mix(1.0, 0.5, d / 11.7) : mix(0.5, 0.0, min(1.0, (d - 11.7) / 14.3)); }

void fragment() {
	vec2 w = UV * felt;
	ivec2 q = min(ivec2(floor(w)), ivec2(felt) - 1);
	if (mork(q)) {
		COLOR = vec4(UKJENT, 1.0);
	} else if (enkel) {
		COLOR = vec4(0.0);
	} else {
		vec2 f = (w - vec2(q)) * 64.0;
		float lys = 1.0;
		bool v = mork(q + ivec2(-1, 0)), h = mork(q + ivec2(1, 0)), o = mork(q + ivec2(0, -1)), n = mork(q + ivec2(0, 1));
		if (v) lys *= 1.0 - kant(f.x);
		if (h) lys *= 1.0 - kant(64.0 - f.x);
		if (o) lys *= 1.0 - kant(f.y);
		if (n) lys *= 1.0 - kant(64.0 - f.y);
		if (!v && !o && mork(q + ivec2(-1, -1))) lys *= 1.0 - kant(length(f));
		if (!h && !o && mork(q + ivec2(1, -1))) lys *= 1.0 - kant(length(vec2(64.0 - f.x, f.y)));
		if (!h && !n && mork(q + ivec2(1, 1))) lys *= 1.0 - kant(length(64.0 - f));
		if (!v && !n && mork(q + ivec2(-1, 1))) lys *= 1.0 - kant(length(vec2(f.x, 64.0 - f.y)));
		float a = (1.0 - texture(syn_myk, UV).g) * 0.44;
		float dekk = 1.0 - (1.0 - a) * lys;
		COLOR = vec4((UKJENT * (1.0 - lys) + DEMPET * a * lys) / max(dekk, 0.0001), dekk);
	}
}
