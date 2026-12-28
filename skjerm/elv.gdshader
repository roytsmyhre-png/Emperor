shader_type canvas_item;
// Elvene. UV.y er avstanden fra midten, COLOR.r er laget fra elv.gd, COLOR.g halve vannbredden og COLOR.a dekningen.
uniform sampler2D stoy : filter_linear_mipmap, repeat_enable;
varying vec2 w;

float n(vec2 p) { return texture(stoy, (p + 0.5) / 256.0).r - 0.5; }

void vertex() { w = VERTEX / 64.0; }

void fragment() {
	float bredde = COLOR.g * 16.0;
	float px = fwidth(UV.y);
	float grov = n(w * 11.0 + 60.0);
	float fin = n(w * 47.0);
	float korn = n(w * 131.0 + 5.0);
	float a = abs(UV.y) + grov * (1.2 + bredde * 0.75) + fin * 0.9; // ujevne bredder
	vec3 c;
	float dekk;
	if (COLOR.r < 0.5) { // fuktig, grønnere jord med litt grus nærmest vannet
		float ut = a - bredde;
		c = mix(vec3(0.115, 0.135, 0.07), vec3(0.17, 0.165, 0.09), smoothstep(-0.15, 0.2, n(w * 29.0 + 14.0)));
		c = mix(c, vec3(0.27, 0.245, 0.18), (1.0 - smoothstep(0.5, 1.9, ut)) * smoothstep(-0.08, 0.16, n(w * 17.0 + 33.0)));
		c *= 1.0 + fin * 0.45 + korn * 0.45;
		dekk = (1.0 - smoothstep(0.3, 5.8, ut + fin * 2.0)) * 0.72;
	} else {
		float dyp = 1.0 - smoothstep(0.15, 1.0, a / bredde);
		c = mix(vec3(0.165, 0.225, 0.215), vec3(0.07, 0.15, 0.18), dyp);
		c *= 1.0 + n(w * 7.0 + 21.0) * 0.4;
		float blink = n(w * vec2(38.0, 71.0) + 12.0) + n(w * vec2(83.0, 127.0)) * 0.5;
		c += vec3(0.27, 0.34, 0.36) * smoothstep(0.13, 0.36, blink) * 0.38 * (0.35 + dyp); // glimt av himmelen
		dekk = 1.0 - smoothstep(bredde - 0.45 - px * 0.5, bredde + 0.45 + px * 0.5, a);
		dekk *= 0.96;
	}
	COLOR = vec4(max(c, 0.0), dekk * COLOR.a);
}
