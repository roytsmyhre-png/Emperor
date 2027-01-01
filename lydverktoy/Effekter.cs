// Lydeffektene. Hver funksjon gir ferdig lyd for én fil i ../lyd.
using System;
using System.Collections.Generic;

public static class Effekter {
	static double[] Tom(double s) { return Lyd.Tom(s); }
	static double M(Random r, double a, double b) { return Lyd.Mellom(r, a, b); }

	public static Dictionary<string, Func<double[]>> Alle() {
		var d = new Dictionary<string, Func<double[]>>();
		d["gevaer1"] = () => Ildkamp(11, false);
		d["gevaer2"] = () => Ildkamp(12, false);
		d["storm"] = () => Ildkamp(13, true);
		d["panser"] = Panser;
		d["kanon"] = Kanon;
		d["nedslag1"] = () => Nedslag(31, 0.026);
		d["nedslag2"] = () => Nedslag(32, 0.034);
		d["skipskanon"] = Skipskanon;
		d["torpedo"] = Torpedo;
		d["bomber"] = Bomber;
		d["luftkamp"] = Luftkamp;
		d["luftvern"] = Luftvern;
		d["missil"] = Missil;
		d["atom"] = Atom;
		d["oppskyting"] = Oppskyting;
		d["styrt"] = Styrt;
		d["jagerfly"] = () => Lyd.Ferdig(Forbi(41, 4.2, 125, 45, 2.0, new[] { 96.0 }, 1.0), 0.8, 8500, 1.2);
		d["bombefly"] = () => Lyd.Ferdig(Forbi(42, 5.6, 82, 90, 2.7, new[] { 71.0, 72.3 }, 0.75), 0.8, 5200, 1.7);
		d["storfly"] = () => Lyd.Ferdig(Forbi(43, 6.4, 75, 130, 3.0, new[] { 60.0, 60.7, 61.8, 62.4 }, 0.6), 0.75, 4200, 2.0);
		d["jetfly"] = Jetfly;
		d["stridsvogn"] = Stridsvogn;
		d["marsj"] = Marsj;
		d["tog"] = Tog;
		d["skip"] = Skip;
		d["graving"] = Graving;
		d["ferdig"] = Verksted;
		d["sirene"] = Sirene;
		d["klikk"] = Klikk;
		return d;
	}

	// ---------- Våpen ----------
	/// Kulesmellet kommer først, så munningssmellet
	static void Skudd(double[] ut, Random r, double t, double avstand, double tau, double styrke) {
		var s = Lyd.Smell(r, tau, avstand, 0.35);
		double g = styrke / (1 + avstand / 45);
		if (avstand > 25 && r.NextDouble() < 0.5) {
			var p = Tom(0.012);
			for (int i = 0; i < p.Length; i++) p[i] = Lyd.Bolge(i / 44100.0, 0.00018) + Lyd.Hvit(r) * Math.Exp(-i / 60.0) * 0.4;
			Lyd.Legg(ut, p, t - Math.Min(0.05, avstand * 0.0004), g * 0.7);
		}
		Lyd.Legg(ut, s, t, g);
	}

	static void Maskingevaer(double[] ut, Random r, double t, int skudd, double takt, double avstand, double tau, double styrke) {
		for (int k = 0; k < skudd; k++) Skudd(ut, r, t + k / takt + M(r, -0.003, 0.003), avstand, tau, styrke * M(r, 0.8, 1.05));
	}

	static double[] Ildkamp(int fro, bool storm) {
		var r = new Random(fro);
		var ut = Tom(storm ? 3.4 : 2.3);
		double slutt = storm ? 2.9 : 1.9;
		Skudd(ut, r, 0.02, 8, 0.0011, 1.2);
		for (int k = 0; k < (storm ? 17 : 9); k++) Skudd(ut, r, M(r, 0.12, slutt), M(r, 12, 260), M(r, 0.0009, 0.0014), 1.1);
		Maskingevaer(ut, r, M(r, 0.3, 0.5), r.Next(6, 9), 11.5, 40, 0.0012, 0.95);
		Maskingevaer(ut, r, M(r, 1.1, 1.3), r.Next(5, 8), 13.5, 150, 0.0012, 1.2);
		if (storm) {
			foreach (double t in new[] { 0.85, 1.75, 2.45 }) { Lyd.Legg(ut, Lyd.Smell(r, 0.009, 60, 0.9), t, 0.95); Lyd.Legg(ut, Lyd.Rask(r, 0.8, 90), t + 0.1, 0.3); }
			Maskingevaer(ut, r, 2.0, 9, 11, 70, 0.0012, 0.9);
		}
		return Lyd.Ferdig(Lyd.Ute(ut, 0.85, 1.7, 1.1), 0.85, 10500, 0.9);
	}

	static double[] Panser() {
		var r = new Random(21);
		var ut = Tom(2.2);
		Lyd.Legg(ut, Lyd.Smell(r, 0.0065, 15, 1.4), 0.01, 1.1);
		Lyd.Legg(ut, Slag(r, new[] { 310.0, 742, 1230, 2110, 3170 }, 0.12, 0.3), 1.0, 0.10); // hylsa treffer gulvet
		Lyd.Legg(ut, Lyd.Smell(r, 0.016, 110, 1.5), 0.4, 1.2);
		Lyd.Legg(ut, Lyd.Rask(r, 1.3, 120), 0.53, 0.35);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.75, 2.0, 1.3), 0.9, 9000, 1.2);
	}

	static double[] Kanon() {
		var r = new Random(22);
		var ut = Tom(2.0);
		Lyd.Legg(ut, Lyd.Smell(r, 0.017, 25, 2.0), 0.01, 1.2);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.9, 2.8, 1.7), 0.9, 7000, 1.7);
	}

	static double[] Nedslag(int fro, double tau) {
		var r = new Random(fro);
		var ut = Tom(2.6);
		Lyd.Legg(ut, Lyd.Smell(r, tau, 40, 2.6), 0.01, 1.2);
		Lyd.Legg(ut, Lyd.Smell(r, tau * 0.4, 60, 1.2), 0.05 + r.NextDouble() * 0.04, 0.5);
		Lyd.Legg(ut, Lyd.Rask(r, 2.2, 190), 0.28, 0.4);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.8, 3.0, 1.6), 0.95, 6500, 1.8);
	}

	static double[] Skipskanon() {
		var r = new Random(23);
		var ut = Tom(3.0);
		foreach (double t in new[] { 0.01, 0.13, 0.31 }) Lyd.Legg(ut, Lyd.Smell(r, M(r, 0.018, 0.024), 50, 2.2), t, 1);
		Lyd.Legg(ut, Lyd.Smell(r, 0.03, 260, 1.6), 0.7, 1.7);
		Lyd.Legg(ut, Sprut(r, 1.3), 0.85, 0.35);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.9, 3.4, 1.8), 0.92, 5200, 2.0);
	}

	/// Vannsøyle som reiser seg og faller tilbake
	static double[] Sprut(Random r, double lengde) {
		var ut = Tom(lengde);
		var a = Filter.Baand(900, 0.5); var b = Filter.Baand(2600, 0.6);
		double flimmer = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / (double)ut.Length, n = Lyd.Hvit(r);
			flimmer += (Lyd.Hvit(r) - flimmer) * 0.004;
			ut[i] = (a.Kjor(n) * 1.3 + b.Kjor(n) * 0.7) * Math.Min(1, t * 9) * Math.Pow(1 - t, 1.8) * (1 + flimmer * 9);
		}
		return ut;
	}

	static double[] Torpedo() {
		var r = new Random(24);
		var ut = Tom(4.2);
		Lyd.Legg(ut, Sprut(r, 0.6), 0.0, 0.55); // torpedoen slår i vannet
		var lp = Filter.Lav(620); // skruene under vann
		for (int i = 0; i < 0.75 * 44100; i++) {
			double t = i / 44100.0, v = Math.Sin(2 * Math.PI * 92 * t) + 0.6 * Math.Sin(2 * Math.PI * 187 * t) + 0.35 * Math.Sin(2 * Math.PI * 371 * t) + Lyd.Hvit(r) * 1.4;
			ut[(int)(0.25 * 44100) + i] += lp.Kjor(v) * 0.11 * (0.6 + 0.4 * Math.Sin(2 * Math.PI * 23 * t)) * Math.Min(1, t * 3) * Math.Min(1, (0.75 - t) * 8);
		}
		Lyd.Legg(ut, Filter.Lav(420).Kjor(Lyd.Smell(r, 0.04, 30, 2.2)), 1.0, 1.9); // dempet av vannet
		Lyd.Legg(ut, Lyd.Smell(r, 0.024, 90, 2.0), 1.06, 0.9);
		Lyd.Legg(ut, Sprut(r, 1.9), 1.12, 0.8);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.7, 2.8, 1.2), 0.93, 5600, 1.8);
	}

	static double[] Bomber() {
		var r = new Random(25);
		var ut = Tom(4.6);
		double fase = 0;
		var b = Filter.Baand(1500, 1.2);
		for (int i = 0; i < 0.8 * 44100; i++) { // fallende bombe
			double t = i / 44100.0, f = 1500 * Math.Exp(-0.75 * t);
			fase += 2 * Math.PI * f * (1 + 0.004 * Math.Sin(2 * Math.PI * 17 * t)) / 44100;
			ut[i] += (Math.Sin(fase) * 0.13 + 0.03 * Math.Sin(2 * fase) + b.Kjor(Lyd.Hvit(r)) * 0.13) * Math.Pow(t / 0.8, 1.1) * Math.Min(1, (0.8 - t) * 30);
		}
		double tid = 0.8;
		foreach (double av in new[] { 70.0, 25, 60, 130 }) {
			Lyd.Legg(ut, Lyd.Smell(r, M(r, 0.026, 0.036), av, 2.2), tid, 1.15 / (1 + av / 160));
			Lyd.Legg(ut, Lyd.Rask(r, 1.4, 140), tid + 0.2, 0.25);
			tid += M(r, 0.24, 0.36);
		}
		return Lyd.Ferdig(Lyd.Ute(ut, 0.8, 3.2, 1.4), 0.95, 6200, 2.0);
	}

	static double[] Luftkamp() {
		var r = new Random(26);
		var ut = Tom(4.0);
		Lyd.Legg(ut, Lyd.Ferdig(Forbi(44, 4.0, 135, 55, 1.5, new[] { 108.0 }, 1.0), 0.24, 8000, 1.2), 0);
		Maskingevaer(ut, r, 0.55, 11, 19, 70, 0.0015, 1.0);
		Maskingevaer(ut, r, 1.45, 8, 17, 170, 0.0015, 1.3);
		Maskingevaer(ut, r, 2.2, 9, 19, 110, 0.0015, 1.0);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.55, 1.8, 0.7), 0.85, 8500, 1.2);
	}

	static double[] Luftvern() {
		var r = new Random(27);
		var ut = Tom(3.0);
		Lyd.Legg(ut, Lyd.Smell(r, 0.004, 20, 0.6), 0.01, 0.7);
		var f = new Filter(); var g = Filter.Lav(240);
		double ujevn = 0;
		for (int i = 0; i < 1.0 * 44100; i++) { // rakettmotoren fjerner seg
			double t = i / 44100.0, n = Lyd.Hvit(r);
			if (i % 32 == 0) f.Sett(2, 380 + 1500 * Math.Exp(-1.7 * t), 0.55);
			ujevn += (Lyd.Hvit(r) - ujevn) * 0.02;
			ut[i + 400] += (f.Kjor(n) * 1.2 + g.Kjor(n) * 1.8) * (1 + ujevn * 3) * Math.Min(1, t * 25) * Math.Exp(-2.4 * t) * Math.Min(1, (1 - t) * 6) * 0.8;
		}
		Lyd.Legg(ut, Lyd.Smell(r, 0.011, 190, 1.4), 0.8, 1.8);
		Lyd.Legg(ut, Lyd.Rask(r, 0.8, 60), 0.95, 0.15);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.7, 2.4, 1.4), 0.88, 8000, 1.6);
	}

	/// Missilet tennes med et brøl på dekk, farer av gårde og slår ned
	static double[] Missil() {
		var r = new Random(29);
		var ut = Tom(4.2);
		Lyd.Legg(ut, Lyd.Smell(r, 0.009, 25, 0.9), 0.01, 0.8);
		var f = new Filter(); var g = Filter.Lav(170); var h = Filter.Hoy(1800);
		double ujevn = 0;
		for (int i = 0; i < 1.25 * 44100; i++) {
			double t = i / 44100.0, n = Lyd.Hvit(r);
			if (i % 32 == 0) f.Sett(2, 260 + 1250 * Math.Exp(-1.3 * t), 0.5);
			ujevn += (Lyd.Hvit(r) - ujevn) * 0.03;
			ut[i + 300] += (f.Kjor(n) * 1.3 + g.Kjor(n) * 2.6 + h.Kjor(n) * 0.12 * Math.Exp(-4 * t)) * (1 + ujevn * 3.5) * Math.Min(1, t * 14) * Math.Exp(-1.7 * t) * Math.Min(1, (1.25 - t) * 6) * 0.9;
		}
		Lyd.Legg(ut, Lyd.Smell(r, 0.026, 70, 2.0), 1.0, 1.9);
		Lyd.Legg(ut, Lyd.Smell(r, 0.012, 110, 1.1), 1.22, 0.8);
		Lyd.Legg(ut, Lyd.Rask(r, 1.6, 130), 1.15, 0.28);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.75, 2.8, 1.3), 0.92, 7000, 1.8);
	}

	static double[] Atom() { // ett hardt smell, så en dyp rullende torden som aldri helt vil gi seg
		var r = new Random(61);
		var ut = Tom(8.0);
		Lyd.Legg(ut, Lyd.Smell(r, 0.06, 45, 3.5), 0.01, 1.6);
		Lyd.Legg(ut, Lyd.Smell(r, 0.14, 300, 4.0), 0.12, 2.6);
		var dyp = Filter.Lav(70, 0.9); var mid = Filter.Lav(240); var vind = Filter.Baand(700, 0.5);
		double rull = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / 44100.0, n = Lyd.Hvit(r);
			rull += (Lyd.Hvit(r) - rull) * 0.0003;
			double form = Math.Min(1, t * 5) * Math.Exp(-t / 2.3), puls = 1 + rull * 45;
			ut[i] += (dyp.Kjor(n) * 7.5 + mid.Kjor(n) * 1.5 * Math.Exp(-t / 1.6)) * form * puls + vind.Kjor(n) * 0.5 * Math.Exp(-Math.Pow((t - 1.5) / 0.8, 2));
		}
		return Lyd.Ferdig(Lyd.Ute(ut, 0.7, 3.5, 1.5), 0.97, 4200, 2.5);
	}

	static double[] Oppskyting() { // rakettmotor som tenner, brøler og forsvinner oppover
		var r = new Random(62);
		var ut = Tom(5.2);
		Lyd.Legg(ut, Lyd.Smell(r, 0.03, 60, 1.6), 0.02, 0.8);
		var dyp = Filter.Lav(120); var bral = Filter.Lav(900); var f = new Filter();
		double knitr = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / 44100.0, n = Lyd.Hvit(r);
			if (i % 64 == 0) f.Sett(0, 250 + 5200 * Math.Exp(-Math.Max(0, t - 0.9) * 0.9), 0.707, 0);
			knitr += (Lyd.Hvit(r) - knitr) * 0.02;
			ut[i] += f.Kjor((dyp.Kjor(n) * 4.5 + bral.Kjor(n) * 1.5 + n * 0.16) * (1 + knitr * 5)) * Math.Min(1, t * 2.5) * Math.Exp(-Math.Max(0, t - 1.1) * 0.75);
		}
		return Lyd.Ferdig(Lyd.Ute(ut, 0.6, 2.6, 0.8), 0.88, 7000, 1.8);
	}

	static double[] Styrt() {
		var r = new Random(28);
		var ut = Tom(4.4);
		Lyd.Legg(ut, Motor(r, 1.1, t => 105 + 75 * t * t / 1.2, 0.9, t => Math.Pow(t / 1.1, 0.8) * 0.55, 3800), 0);
		Lyd.Legg(ut, Lyd.Smell(r, 0.032, 45, 2.4), 1.1, 1.2);
		Lyd.Legg(ut, Lyd.Smell(r, 0.014, 80, 1.4), 1.5, 0.7);
		Lyd.Legg(ut, Lyd.Rask(r, 2.0, 200), 1.35, 0.4);
		return Lyd.Ferdig(Lyd.Ute(ut, 0.75, 3.0, 1.2), 0.92, 6500, 1.8);
	}

	// ---------- Motorer ----------
	/// Stempelmotor: ujevne tenninger, resonans i eksosen og støy som følger slagene
	static double[] Motor(Random r, double lengde, Func<double, double> tenning, double ru, Func<double, double> styrke, double lys) {
		var ut = Tom(lengde);
		double fase = 0, slag = 1, ujevn = 0, eksos = 0;
		var a = Filter.Baand(tenning(0) * 2.1, 1.1); var b = Filter.Baand(520, 0.8); var lp = Filter.Lav(lys);
		int syl = 0;
		var vekt = new double[12];
		for (int k = 0; k < 12; k++) vekt[k] = M(r, 0.75, 1.15);
		for (int i = 0; i < ut.Length; i++) {
			double t = i / 44100.0;
			ujevn += (Lyd.Hvit(r) - ujevn) * 0.0008;
			fase += tenning(t) * (1 + ujevn * 0.35) / 44100;
			if (fase >= 1) { fase -= 1; syl = (syl + 1) % 12; slag = vekt[syl] * M(r, 0.9, 1.1); }
			double puls = Lyd.Bolge(fase, 0.13) * slag;
			eksos = puls + Lyd.Hvit(r) * Math.Exp(-fase * 5) * ru * 0.35 * slag;
			ut[i] = lp.Kjor(Math.Tanh(eksos * 0.6 + a.Kjor(eksos) * 1.6 + b.Kjor(eksos) * 0.9)) * styrke(t);
		}
		return ut;
	}

	/// Propellfly som passerer. Lyden forsinkes av avstanden, så tonehøyden faller når flyet er forbi.
	static double[] Jetfly() { // drønn av turbulent luft som stiger brått, passerer og henger igjen
		var ut = Tom(4.4);
		var r = new Random(45);
		double fart = 230, naermest = 70, nar = 1.35, lav = 0, lav2 = 0, dyp = 0, pipe = 0, y = 0, y2 = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / 44100.0, x = fart * (t - nar), av = Math.Sqrt(x * x + naermest * naermest);
			double bak = 0.5 + 0.5 * Math.Tanh(x / 60); // eksosen høres best bakfra
			double dopp = 1 / (1 + fart * x / av / 340);
			double w = r.NextDouble() * 2 - 1;
			lav += (w - lav) * (1 - Math.Exp(-2 * Math.PI * 420 * dopp / 44100)); lav2 += (lav - lav2) * 0.06;
			dyp += (w - dyp) * (1 - Math.Exp(-2 * Math.PI * 95 * dopp / 44100));
			pipe += 2 * Math.PI * 2300 * dopp / 44100;
			double knitring = 1 + 0.5 * lav2 * 6;
			double v = (2.4 * lav + 5.5 * dyp) * (0.35 + 1.1 * bak) * knitring + 0.35 * w * (0.25 + bak) + 0.05 * (1 - bak) * Math.Sin(pipe);
			double kutt = 1 - Math.Exp(-2 * Math.PI * (600 + 7000 * Math.Pow(naermest / av, 1.3)) / 44100);
			y += (v - y) * kutt; y2 += (y - y2) * kutt;
			ut[i] = y2 * Math.Pow(naermest / av, 0.95) * Math.Min(1, t * 3);
		}
		return Lyd.Ferdig(Filter.Hoy(45).Kjor(Lyd.Ute(ut, 0.2, 1.8, 0)), 0.8, 8000, 1.4);
	}
	static double[] Forbi(int fro, double lengde, double fart, double naermest, double nar, double[] motorer, double ru) {
		var ut = Tom(lengde);
		var r = new Random(fro);
		double start = -Math.Sqrt(fart * fart * nar * nar + naermest * naermest) / 340 - 0.6;
		foreach (double f in motorer) {
			double f0 = f;
			var m = Motor(r, lengde - start + 1.5, t => f0 * 1.0, ru, t => 1, 9000);
			var pf = M(r, 0, 6);
			double y = 0, y2 = 0;
			for (int i = 0; i < ut.Length; i++) {
				double t = i / 44100.0, x = fart * (t - nar), av = Math.Sqrt(x * x + naermest * naermest);
				double ta = (t - av / 340 - start) * 44100; // da lyden forlot flyet
				int k = (int)ta;
				if (k < 0 || k + 1 >= m.Length) continue;
				double v = m[k] + (m[k + 1] - m[k]) * (ta - k);
				double p = 2 * Math.PI * f0 * 0.75 * ta / 44100 + pf; // propellbladene
				v = v * 0.75 + 0.42 * Math.Sin(p) + 0.26 * Math.Sin(2 * p + 1) + 0.16 * Math.Sin(3 * p + 2);
				double kutt = 1 - Math.Exp(-2 * Math.PI * (700 + 7500 * Math.Pow(naermest / av, 1.4)) / 44100);
				y += (v - y) * kutt; y2 += (y - y2) * kutt;
				ut[i] += y2 * Math.Pow(naermest / av, 1.15) * Math.Min(1, t * 3);
			}
		}
		return Filter.Topp(480, 0.45, 9).Kjor(Filter.Hoy(55).Kjor(Lyd.Ute(ut, 0.12, 1.2, 0))); // så motoren også høres i små høyttalere
	}

	/// Metall mot metall
	static double[] Slag(Random r, double[] toner, double fall, double lengde) {
		var ut = Tom(lengde);
		for (int k = 0; k < toner.Length; k++) {
			double f = toner[k] * M(r, 0.985, 1.015), a = M(r, 0.5, 1) / (1 + k * 0.35), d = fall / (1 + k * 0.45), p = M(r, 0, 6);
			for (int i = 0; i < ut.Length; i++) { double t = i / 44100.0; ut[i] += a * Math.Sin(2 * Math.PI * f * t + p) * Math.Exp(-t / d); }
		}
		var b = Filter.Baand(2400, 0.7);
		for (int i = 0; i < 900 && i < ut.Length; i++) ut[i] += b.Kjor(Lyd.Hvit(r)) * Math.Exp(-i / 120.0) * 3;
		return ut;
	}

	static double[] Stridsvogn() {
		var r = new Random(51);
		double L = 2.6;
		Func<double, double> form = t => Math.Min(1, t * 3.2) * Math.Min(1, (L - t) / 1.1);
		var ut = Motor(r, L, t => 34 + 20 * Math.Min(1, t * 1.4) - 9 * Math.Max(0, t - 1.6), 1.2, form, 2600);
		for (double t = 0.12; t < L - 0.3; t += M(r, 0.055, 0.075)) // beltene
			Lyd.Legg(ut, Slag(r, new[] { 260.0, 610, 1040, 1720 }, 0.018, 0.09), t, 0.13 * form(t) * M(r, 0.4, 1));
		var grus = Filter.Baand(700, 0.4);
		for (int i = 0; i < ut.Length; i++) ut[i] += grus.Kjor(Lyd.Hvit(r)) * 0.32 * form(i / 44100.0);
		return Lyd.Ferdig(ut, 0.75, 4200, 0.8);
	}

	static double[] Marsj() {
		var r = new Random(52);
		var ut = Tom(1.9);
		for (int k = 0; k < 4; k++) for (int m = 0; m < 9; m++) { // ni mann i nesten samme takt
			double t = 0.03 + k * 0.42 + M(r, 0, 0.075), av = M(r, 0.35, 1);
			var haal = Filter.Lav(M(r, 170, 260), 1.2); var grus = Filter.Baand(M(r, 900, 2300), 0.7);
			int s = (int)(t * 44100);
			for (int i = 0; i < 6600 && s + i < ut.Length; i++) {
				double q = i / 44100.0, n = Lyd.Hvit(r);
				ut[s + i] += av * (haal.Kjor(n) * 3.2 * Math.Exp(-q / 0.018) + grus.Kjor(n * (r.NextDouble() < 0.3 ? 1 : 0.15)) * (0.5 * Math.Exp(-q / 0.03) + 0.45 * Math.Exp(-Math.Pow((q - 0.07) / 0.025, 2))));
			}
			if (m < 2) Lyd.Legg(ut, Slag(r, new[] { 1900.0, 3100, 4300 }, 0.012, 0.05), t + 0.03, 0.03); // utstyr som skrangler
		}
		return Lyd.Ferdig(ut, 0.6, 5200, 0.3);
	}

	static double[] Tog() { // tungt tog: dampstøt som kommer tettere, hjul over skinneskjøter og rumling i bakken
		var r = new Random(54);
		double L = 3.6;
		var ut = Tom(L);
		Func<double, double> form = t => Math.Min(1, t * 2.2) * Math.Min(1, (L - t) / 1.3);
		var bunn = Filter.Lav(85, 1.1); var damp = Filter.Baand(620, 0.5); var fres = Filter.Baand(2300, 0.5);
		double fase = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / 44100.0, n = Lyd.Hvit(r);
			fase += (3.4 + 1.3 * t) / 44100;
			double q = fase - Math.Floor(fase), stot = Math.Exp(-q * 5.5) * Math.Min(1, q * 25) * ((int)fase % 4 == 0 ? 1.25 : 0.9);
			ut[i] += (bunn.Kjor(n) * 3.4 + (damp.Kjor(n) * 1.5 + fres.Kjor(n) * 0.4) * stot) * form(t);
		}
		for (double t = 0.15; t < L - 0.4; t += 0.52) foreach (double d in new[] { 0.0, 0.11 }) // to aksler over hver skjøt
			Lyd.Legg(ut, Slag(r, new[] { 210.0, 530, 1240 }, 0.03, 0.14), t + d + M(r, 0, 0.01), 0.5 * form(t));
		return Lyd.Ferdig(ut, 0.68, 4200, 1.0);
	}

	static double[] Skip() {
		var r = new Random(53);
		double L = 3.4;
		Func<double, double> form = t => Math.Min(1, t * 1.8) * Math.Min(1, (L - t) / 1.5);
		var ut = Motor(r, L, t => 17.5, 0.5, form, 420);
		for (int i = 0; i < ut.Length; i++) ut[i] *= 1.3;
		var sjo = Filter.Baand(520, 0.35); var skum = Filter.Baand(2100, 0.5);
		double b1 = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / 44100.0, n = Lyd.Hvit(r);
			b1 += (Lyd.Hvit(r) - b1) * 0.0004;
			ut[i] += (sjo.Kjor(n) * 0.75 + skum.Kjor(n) * 0.28) * form(t) * (0.75 + 0.3 * Math.Sin(2 * Math.PI * 0.55 * t - 1) + b1 * 8);
		}
		return Lyd.Ferdig(ut, 0.65, 3600, 1.2);
	}

	// ---------- Arbeid og varsler ----------
	static double[] Graving() {
		var r = new Random(61);
		var ut = Tom(1.9);
		foreach (double t in new[] { 0.02, 0.92 }) {
			var a = Filter.Baand(1500, 0.6); var jord = Filter.Baand(520, 0.5);
			for (int i = 0; i < 0.75 * 44100; i++) {
				double q = i / 44100.0, n = Lyd.Hvit(r), korn = r.NextDouble() < 0.1 ? n * 2.5 : n * 0.2;
				double stikk = q < 0.24 ? Math.Sin(Math.PI * q / 0.24) : 0, kast = q > 0.42 ? Math.Exp(-(q - 0.42) / 0.09) : 0;
				ut[(int)(t * 44100) + i] += a.Kjor(korn) * stikk * 0.9 + jord.Kjor(korn) * (stikk * 0.7 + kast * 2.4);
			}
			Lyd.Legg(ut, Slag(r, new[] { 1150.0, 2380, 3720 }, 0.05, 0.25), t + 0.01, 0.07);
		}
		return Lyd.Ferdig(ut, 0.55, 5000, 0.2);
	}

	static double[] Verksted() {
		var r = new Random(62);
		var ut = Tom(1.5);
		Lyd.Legg(ut, Slag(r, new[] { 212.0, 557, 938, 1490, 2290, 3310 }, 0.42, 1.3), 0.01, 0.6);
		Lyd.Legg(ut, Slag(r, new[] { 212.0, 557, 938, 1490, 2290, 3310 }, 0.42, 1.0), 0.36, 0.9);
		var damp = Filter.Hoy(1800);
		for (int i = 0; i < 0.55 * 44100; i++) { double t = i / 44100.0; ut[(int)(0.6 * 44100) + i] += damp.Kjor(Lyd.Hvit(r)) * 0.14 * Math.Min(1, t * 20) * Math.Exp(-t * 6); }
		var k = Lyd.Klang(5, 1.6, 0.01, 2400, null);
		var v = Lyd.Rom(ut, k, new double[1])[0];
		var full = Tom(2.4);
		for (int i = 0; i < full.Length; i++) full[i] = (i < ut.Length ? ut[i] : 0) + v[i] * 0.3;
		return Lyd.Ferdig(full, 0.6, 4600, 0.8);
	}

	static double[] Sirene() {
		var r = new Random(63);
		double L = 5.2;
		var ut = Tom(L);
		foreach (double ulik in new[] { 1.0, 1.2 }) { // to toner fra samme rotor
			double fase = 0;
			for (int i = 0; i < ut.Length; i++) {
				double t = i / 44100.0, opp = 1 - Math.Exp(-t / 0.75), ned = t > 3.1 ? Math.Exp(-(t - 3.1) / 1.7) : 1;
				fase += 395 * ulik * (0.32 + 0.68 * opp) * (0.35 + 0.65 * ned) / 44100;
				double q = fase - Math.Floor(fase), v = Math.Tanh(3 * Math.Sin(2 * Math.PI * q)) * 0.6 + 0.25 * Math.Sin(4 * Math.PI * q);
				ut[i] += v * Math.Min(1, t * 1.6) * (0.3 + 0.7 * ned) * 0.4;
			}
		}
		ut = Filter.Baand(720, 0.45).Kjor(ut); // langt unna, over hustakene
		return Lyd.Ferdig(Lyd.Ute(ut, 1.1, 3.2, 0.8), 0.6, 2600, 2.4);
	}

	static double[] Klikk() {
		var r = new Random(64);
		var ut = Tom(0.09);
		Lyd.Legg(ut, Slag(r, new[] { 420.0, 980, 1730 }, 0.007, 0.05), 0.001, 0.5);
		Lyd.Legg(ut, Slag(r, new[] { 610.0, 1330 }, 0.005, 0.04), 0.032, 0.25);
		return Lyd.Ferdig(ut, 0.4, 4500, 0.03);
	}
}
