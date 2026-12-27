shader_type canvas_item;
// Grusvei og jernbane. UV.x teller sviller langs båndet, UV.y er avstanden fra midten. COLOR.r er laget, i rekkefølgen fra vei.gd.
uniform sampler2D stoy : filter_linear_mipmap, repeat_enable;
varying vec2 w;
varying flat int lag;

float n(vec2 p) { return texture(stoy, (p + 0.5) / 256.0).r - 0.5; }

void vertex() {
	w = VERTEX / 64.0;
	lag = int(COLOR.r * 8.0 + 0.5);
}

void fragment() {
	float s = UV.y;
	float a = abs(s);
	float px = fwidth(UV.y);
	float grov = n(w * 13.0);
	float fin = n(w * 61.0);
	float korn = n(w * 139.0 + 9.0);
	vec3 c;
	float dekk;
	if (lag == 0) { // nedtråkket jord langs veien
		c = vec3(0.165, 0.14, 0.09) * (1.0 + fin * 0.5);
		dekk = (1.0 - smoothstep(5.5, 12.5, a + grov * 9.0 + fin * 3.0)) * 0.45;
	} else if (lag == 1) { // grus med to hjulspor og litt gress i midten
		c = mix(vec3(0.27, 0.235, 0.155), vec3(0.32, 0.28, 0.19), smoothstep(-0.2, 0.2, grov));
		float spor = 1.0 - smoothstep(0.7, 2.0 + px, abs(a - 3.1 - grov * 0.8));
		c = mix(c, vec3(0.215, 0.182, 0.12), spor * 0.5);
		c = mix(c, vec3(0.235, 0.24, 0.13), (1.0 - smoothstep(0.3, 1.7, a)) * smoothstep(-0.12, 0.16, n(w * 27.0 + 40.0)) * 0.7);
		c *= 1.0 + fin * 0.35 + korn * 0.4;
		dekk = 1.0 - smoothstep(5.6 - px * 0.5, 7.4 + px * 0.5, a + grov * 3.0 + fin * 1.8);
		dekk *= 0.8;
	} else if (lag == 2) { // pukk, med mørk fot mot bakken
		float kant = a + grov * 2.2 + fin * 2.4;
		c = vec3(0.225, 0.208, 0.168) * (1.0 + korn * 0.95 + fin * 0.45);
		c = mix(c, vec3(0.15, 0.135, 0.095), smoothstep(6.2, 9.2, kant) * 0.6);
		dekk = 1.0 - smoothstep(7.6 - px * 0.5, 10.6 + px * 0.5, kant);
		dekk *= 0.78;
	} else if (lag == 3) { // sviller
		float t = abs(fract(UV.x) - 0.5);
		float pu = fwidth(UV.x);
		float ulik = fract(sin(floor(UV.x) * 12.99 + floor(w.x * 2.0) * 3.7) * 437.5);
		c = mix(vec3(0.115, 0.085, 0.062), vec3(0.185, 0.148, 0.112), ulik) * (1.0 + korn * 0.5);
		dekk = (1.0 - smoothstep(0.23 - pu * 0.5, 0.27 + pu * 0.5, t)) * (1.0 - smoothstep(6.1 - px * 0.5, 6.5 + px * 0.5, a + ulik * 0.7));
		dekk *= 0.65;
	} else { // to skinner med skygge
		float r = abs(a - 3.7);
		float bred = max(0.62, px * 0.45);
		float skinne = 1.0 - smoothstep(bred - px * 0.5, bred + px * 0.5, r);
		float skygge = (1.0 - smoothstep(0.7, 1.7 + px * 0.5, r)) * 0.35;
		c = mix(vec3(0.05, 0.045, 0.04), vec3(0.38, 0.37, 0.345) * (1.0 + grov * 0.4), skinne);
		dekk = max(skinne * 0.8, skygge);
	}
	COLOR = vec4(max(c, 0.0), dekk * COLOR.a);
}
