// Krigsmarsjen og de korte fanfarene. Melodi, akkorder og rytmer står som tekst, instrumentene regnes ut.
// Toner skrives som navn, oktav og lengde i taktslag: "D3:1.5". Pause er "-".
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Threading.Tasks;

/// Ett instrument eller en gruppe, med plass til venstre og høyre
public class Stemme {
	public double[] V, H;
	public Random R;
	public double Rom = 0.3, Styrke = 1;
	public Stemme(double sek, int fro, double styrke, double rom) { V = Lyd.Tom(sek); H = Lyd.Tom(sek); R = new Random(fro); Styrke = styrke; Rom = rom; }
	public void Ut(int i, double v, double pan) { if (i < 0 || i >= V.Length) return; V[i] += v * Math.Sqrt(0.5 - pan / 2); H[i] += v * Math.Sqrt(0.5 + pan / 2); }
}

public static class Musikk {
	const double Tempo = 86, Slag = 60 / Tempo, Takt = 4 * Slag;

	static double Tone(string n) {
		int k = "C D EF G A B".IndexOf(n[0]), i = 1;
		if (n[1] == '#') { k++; i++; } else if (n[1] == 'b') { k--; i++; }
		return 440 * Math.Pow(2, (k + 12 * (n[i] - '0' + 1) - 69) / 12.0);
	}

	static double Tall(string s) { return double.Parse(s, CultureInfo.InvariantCulture); }

	/// Spiller en tonerekke fra en gitt takt
	static void Spill(string noter, double takt, Action<double, double, double> spill, double legato = 1.02) {
		double t = takt * Takt;
		foreach (string n in noter.Split(new[] { ' ', '|' }, StringSplitOptions.RemoveEmptyEntries)) {
			var d = n.Split(':');
			double l = Tall(d[1]) * Slag;
			if (d[0] != "-") spill(Tone(d[0]), t, l * legato);
			t += l;
		}
	}

	// ---------- Instrumenter ----------
	static double Sag(ref double f, double d) { // sagtann uten skurring
		f += d; if (f >= 1) f -= 1;
		double v = 2 * f - 1;
		if (f < d) { double q = f / d; v -= 2 * q - q * q - 1; } else if (f > 1 - d) { double q = (f - 1) / d; v -= q * q + 2 * q + 1; }
		return v;
	}

	/// Strykergruppe. kort gir korte, harde strøk.
	static void Stryk(Stemme s, double f, double t0, double l, double st, double pan, bool kort, double lys) {
		int n = kort ? 5 : 7;
		double slipp = kort ? 0.09 : 0.32, opp = kort ? 0.012 : 0.11;
		int len = (int)((l + slipp * 3) * 44100), s0 = (int)(t0 * 44100);
		for (int k = 0; k < n; k++) {
			double fase = s.R.NextDouble(), u = Math.Pow(2, Lyd.Mellom(s.R, -9, 9) / 1200), vf = Lyd.Mellom(s.R, 4.7, 6), vp = Lyd.Mellom(s.R, 0, 6), p = pan + Lyd.Mellom(s.R, -0.28, 0.28), forsink = Lyd.Mellom(s.R, 0, kort ? 0.008 : 0.03);
			var lp = Filter.Lav(lys * (0.6 + 0.4 * st)); var k1 = Filter.Topp(290, 1.4, 4); var k2 = Filter.Topp(560, 1.6, 3); var hp = Filter.Hoy(f * 0.8); var bue = Filter.Baand(Math.Min(5000, f * 7), 0.6);
			int st0 = s0 + (int)(forsink * 44100);
			for (int i = 0; i < len; i++) {
				double t = i / 44100.0, vib = kort ? 0 : 0.0052 * Math.Min(1, t * 1.6) * Math.Sin(2 * Math.PI * vf * t + vp);
				double env = Math.Min(1, t / opp) * (t > l ? Math.Exp(-(t - l) / slipp) : 1) * (kort ? 0.25 + 0.75 * Math.Exp(-t / 0.13) : 1);
				double v = Sag(ref fase, f * u * (1 + vib) / 44100) + bue.Kjor(Lyd.Hvit(s.R)) * (kort ? 0.5 * Math.Exp(-t / 0.03) + 0.05 : 0.06);
				s.Ut(st0 + i, k2.Kjor(k1.Kjor(hp.Kjor(lp.Kjor(v)))) * env * st / n, Math.Max(-1, Math.Min(1, p)));
			}
		}
	}

	/// Messing: jo sterkere tonen er, desto flere overtoner. hard gir trombone, ellers horn.
	static void Messing(Stemme s, double f, double t0, double l, double st, double pan, bool hard) {
		int s0 = (int)(t0 * 44100), len = (int)((l + 0.35) * 44100), nh = (int)Math.Min(hard ? 22 : 14, 7500 / f);
		for (int k = 0; k < 3; k++) {
			double u = Math.Pow(2, Lyd.Mellom(s.R, -6, 6) / 1200), fase = s.R.NextDouble(), p = pan + (k - 1) * 0.16, forsink = Lyd.Mellom(s.R, 0, 0.022), drift = 0, vf = Lyd.Mellom(s.R, 4.6, 5.4);
			var fasene = new double[nh + 1];
			for (int h = 1; h <= nh; h++) fasene[h] = Lyd.Mellom(s.R, 0, 0.5);
			var pust = Filter.Baand(Math.Min(3000, f * 4), 0.8);
			int st0 = s0 + (int)(forsink * 44100);
			for (int i = 0; i < len; i++) {
				double t = i / 44100.0, opp = 1 - Math.Exp(-t / (hard ? 0.022 : 0.04));
				double env = opp * (0.8 + 0.2 * Math.Exp(-t / 0.18) + 0.12 * Math.Min(1, t / Math.Max(0.4, l))) * (t > l ? Math.Exp(-(t - l) / 0.075) : 1);
				drift += (Lyd.Hvit(s.R) - drift) * 0.0006;
				fase += f * u * (1 - 0.02 * Math.Exp(-t / 0.03) + drift * 0.05 + 0.002 * Math.Min(1, t * 0.8) * Math.Sin(2 * Math.PI * vf * t)) / 44100;
				if (fase >= 1) fase -= 1;
				double b = Math.Exp(-(hard ? 0.17 : 0.42) / Math.Max(0.08, env * st) * (f / 200 + 0.45)), a = 1, v = 0;
				double w = 2 * Math.PI * fase, c2 = 2 * Math.Cos(w), s1 = Math.Sin(w), s2 = 0; // sin(hw) uten å regne sinus for hver overtone
				for (int h = 1; h <= nh && a > 0.002; h++) { v += a * s1; a *= b * (h == 1 ? 1.25 : 1); double q = c2 * s1 - s2; s2 = s1; s1 = q; }
				v = v * env + pust.Kjor(Lyd.Hvit(s.R)) * 0.03 * env;
				s.Ut(st0 + i, v * st * 0.3, p);
			}
		}
	}

	/// Mannskor på «å» eller «a»
	static void Kor(Stemme s, double f, double t0, double l, double st, bool apen) {
		double[] fo = apen ? new[] { 620.0, 1060, 2450, 3100 } : new[] { 400.0, 760, 2350, 2900 }, g = { 1, 0.55, 0.16, 0.09 };
		int s0 = (int)(t0 * 44100), len = (int)((l + 1.0) * 44100);
		for (int k = 0; k < 9; k++) {
			double fase = s.R.NextDouble(), u = Math.Pow(2, Lyd.Mellom(s.R, -16, 16) / 1200), vf = Lyd.Mellom(s.R, 4.6, 6.1), vp = Lyd.Mellom(s.R, 0, 6), pan = Lyd.Mellom(s.R, -0.85, 0.85), y = 0, drift = 0, storrelse = Lyd.Mellom(s.R, 0.95, 1.06);
			var b = new Filter[4];
			for (int q = 0; q < 4; q++) b[q] = Filter.Baand(fo[q] * storrelse, 4.5 + q * 2.5);
			int st0 = s0 + (int)(Lyd.Mellom(s.R, 0, 0.06) * 44100);
			for (int i = 0; i < len; i++) {
				double t = i / 44100.0, env = Math.Min(1, t / 0.24) * (t > l ? Math.Exp(-(t - l) / 0.22) : 1);
				drift += (Lyd.Hvit(s.R) - drift) * 0.0005;
				double v = Sag(ref fase, f * u * (1 + drift * 0.12 + 0.0065 * Math.Min(1, t) * Math.Sin(2 * Math.PI * vf * t + vp)) / 44100);
				y += (v - y) * 0.13; // stemmebåndene er mørkere enn en sagtann
				double inn = y + Lyd.Hvit(s.R) * 0.03, o = 0;
				for (int q = 0; q < 4; q++) o += b[q].Kjor(inn) * g[q];
				s.Ut(st0 + i, o * env * st * 0.5, pan);
			}
		}
	}

	/// Tromme med spent skinn. f er grunntonen, slapp styrer hvor mye tonen synker etter slaget.
	static void Tromme(Stemme s, double f, double t0, double st, double pan, double fall, double slapp, double skinn) {
		double[] m = { 1, 1.59, 2.14, 2.3, 2.65, 2.92 }, a = { 1, 0.55, 0.32, 0.24, 0.2, 0.14 };
		int s0 = (int)((t0 + Lyd.Mellom(s.R, 0, 0.007)) * 44100), len = (int)(fall * 5 * 44100);
		st *= Lyd.Mellom(s.R, 0.9, 1.05); f *= Lyd.Mellom(s.R, 0.99, 1.01);
		var kolle = Filter.Lav(500 + skinn * 2600 * st); var rom = Filter.Baand(f * 3.2, 0.7);
		var ut = new double[len];
		for (int k = 0; k < m.Length; k++) {
			double fase = 0, d = fall / (1 + k * 0.75), g = a[k] * (k == 0 ? 1 : 0.4 + 0.6 * st);
			for (int i = 0; i < len; i++) { double t = i / 44100.0; fase += 2 * Math.PI * f * m[k] * (1 + slapp * Math.Exp(-t / 0.035)) / 44100; ut[i] += g * Math.Sin(fase) * Math.Exp(-t / d); }
		}
		for (int i = 0; i < len; i++) {
			double t = i / 44100.0, n = Lyd.Hvit(s.R);
			double v = ut[i] * Math.Min(1, t * 900) + kolle.Kjor(n) * Math.Exp(-t / 0.011) * 1.5 * (0.4 + skinn) + rom.Kjor(n) * Math.Exp(-t / 0.06) * 0.9;
			s.Ut(s0 + i, Math.Tanh(v * 0.9) * st, pan);
		}
	}

	static void Skarp(Stemme s, double t0, double st, double pan) {
		var hoy = Filter.Hoy(1300); var ned = Filter.Lav(6200);
		int s0 = (int)((t0 + Lyd.Mellom(s.R, 0, 0.004)) * 44100);
		st *= Lyd.Mellom(s.R, 0.85, 1.05);
		for (int i = 0; i < 0.3 * 44100; i++) {
			double t = i / 44100.0;
			double v = (Math.Sin(2 * Math.PI * 188 * t) + 0.6 * Math.Sin(2 * Math.PI * 332 * t)) * Math.Exp(-t / 0.035) * 0.7 + ned.Kjor(hoy.Kjor(Lyd.Hvit(s.R))) * (Math.Exp(-t / 0.05) * 0.8 + Math.Exp(-t / 0.012) * 0.5);
			s.Ut(s0 + i, v * st, pan);
		}
	}

	static void Klokke(Stemme s, double f, double t0, double st) {
		double[] m = { 0.5, 1, 1.19, 1.5, 2, 2.52, 2.67, 3.02, 4.1, 5.4 }, a = { 0.8, 1, 0.75, 0.4, 0.7, 0.3, 0.25, 0.22, 0.14, 0.08 }, d = { 5, 3.6, 2.9, 2.2, 1.8, 1.2, 1.1, 0.9, 0.5, 0.3 };
		for (int k = 0; k < m.Length; k++) {
			double p = Lyd.Mellom(s.R, 0, 6), sv = Lyd.Mellom(s.R, 0.3, 1.1);
			for (int i = 0; i < 7 * 44100; i++) { double t = i / 44100.0; s.Ut((int)(t0 * 44100) + i, a[k] * Math.Sin(2 * Math.PI * f * m[k] * t + p) * (1 + 0.25 * Math.Sin(2 * Math.PI * sv * t)) * Math.Exp(-t / d[k]) * Math.Min(1, t * 400) * st * 0.25, 0.2); }
		}
	}

	/// Bekken som vokser fram til t1
	static void Bekken(Stemme s, double t0, double t1, double st) {
		var a = Filter.Hoy(2600); var b = Filter.Lav(6500); var c = Filter.Hoy(2600); var d = Filter.Lav(6500);
		for (int i = 0; i < (t1 - t0 + 3) * 44100; i++) {
			double t = i / 44100.0 + t0, e = t < t1 ? Math.Pow((t - t0) / (t1 - t0), 2.6) : Math.Exp(-(t - t1) / 0.7);
			int k = (int)(t0 * 44100) + i;
			if (k >= s.V.Length) break;
			s.V[k] += b.Kjor(a.Kjor(Lyd.Hvit(s.R))) * e * st; s.H[k] += d.Kjor(c.Kjor(Lyd.Hvit(s.R))) * e * st;
		}
	}

	// ---------- Marsjen ----------
	// Hovedtemaet i d-moll, med Ess-dur mot slutten som gir den mørke dragningen
	const string A1 = "D3:1.5 D3:.5 A3:1.5 G3:.5 | F3:1 E3:1 D3:2 | Bb2:1.5 D3:.5 F3:1.5 E3:.5 | G3:1 F3:1 E3:2 | G3:1.5 A3:.5 Bb3:1.5 A3:.5 | A3:1 F3:1 D3:2 | Eb3:1.5 F3:.5 G3:1 Bb3:1 | A3:3 C#3:1";
	const string A2 = "D3:1.5 D3:.5 A3:1.5 G3:.5 | F3:1 E3:1 D3:2 | Bb2:1.5 D3:.5 F3:1.5 E3:.5 | G3:1 F3:1 E3:2 | G3:1.5 A3:.5 Bb3:1.5 A3:.5 | A3:1 F3:1 D3:2 | Eb3:1 G3:1 F3:1 Eb3:1 | D3:4";
	const string B = "D4:2 C4:1 Bb3:1 | A3:3 F3:1 | G3:1.5 A3:.5 Bb3:1 D4:1 | A3:4 | D4:2 E4:1 F4:1 | E4:2 C4:1 G3:1 | G3:1 Bb3:1 Eb4:2 | D4:2 C#4:2";
	static readonly string[] AkkA = { "D2 A2 D3 F3", "D2 A2 D3 F3", "Bb1 F2 D3 F3", "C2 G2 C3 E3", "G1 G2 Bb2 D3", "D2 A2 D3 F3", "Eb2 Bb2 Eb3 G3", "A1 A2 C#3 E3" };
	static readonly string[] AkkA2 = { "D2 A2 D3 F3", "D2 A2 D3 F3", "Bb1 F2 D3 F3", "C2 G2 C3 E3", "G1 G2 Bb2 D3", "D2 A2 D3 F3", "Eb2 Bb2 Eb3 G3", "D2 A2 D3 F3" };
	static readonly string[] AkkB = { "Bb1 F2 D3 F3", "F2 C3 F3 A3", "G1 G2 Bb2 D3", "D2 A2 D3 F3", "Bb1 F2 D3 F3", "C2 G2 C3 E3", "Eb2 Bb2 Eb3 G3", "A1 A2 C#3 E3" };

	static string Akkord(int takt) {
		if (takt < 4) return "D2 A2 D3 F3";
		if (takt < 12) return AkkA[takt - 4];
		if (takt < 20) return AkkA2[takt - 12];
		if (takt < 28) return AkkB[takt - 20];
		if (takt < 32) return "D2 A2 D3 F3";
		if (takt < 40) return AkkA[takt - 32];
		if (takt < 48) return AkkA2[takt - 40];
		return takt == 48 ? "Bb1 F2 D3 F3" : takt == 49 ? "Eb2 Bb2 Eb3 G3" : "D2 A2 D3 F3";
	}

	/// Hvor sterkt det spilles i hver del
	static double Kraft(int takt) { return takt < 2 ? 0.35 : takt < 4 ? 0.5 : takt < 12 ? 0.62 : takt < 20 ? 0.78 : takt < 28 ? 0.85 : takt < 31 ? 0.45 : takt < 32 ? 0.7 : takt < 50 ? 1 : 0.6; }

	public static double[][] Marsj() {
		const int N = 52;
		double lengde = N * Takt + 5;
		var bass = new Stemme(lengde, 1, 0.62, 0.2); var driv = new Stemme(lengde, 2, 0.8, 0.25); var teppe = new Stemme(lengde, 3, 0.55, 0.5);
		var horn = new Stemme(lengde, 4, 1.2, 0.42); var trombone = new Stemme(lengde, 5, 1.1, 0.36); var kor = new Stemme(lengde, 6, 0.8, 0.6);
		var fele = new Stemme(lengde, 7, 0.5, 0.45); var cello = new Stemme(lengde, 8, 0.62, 0.5);
		var stor = new Stemme(lengde, 9, 1.7, 0.3); var liten = new Stemme(lengde, 10, 0.85, 0.3); var skarp = new Stemme(lengde, 11, 0.55, 0.32); var metall = new Stemme(lengde, 12, 0.4, 0.55);
		var arbeid = new List<Action>();

		arbeid.Add(() => { // kontrabass
			for (int b = 0; b < N; b++) {
				double f = Tone(Akkord(b).Split(' ')[0]);
				Stryk(bass, f, b * Takt, b == N - 1 ? Takt : Takt * 0.97, Kraft(b), 0.1, false, 620);
				Stryk(bass, f * 2, b * Takt, Takt * 0.97, Kraft(b) * 0.4, 0.2, false, 800);
			}
		});
		arbeid.Add(() => { // galopperende strøk i celloer og bratsjer
			for (int b = 2; b < 50; b++) {
				if (b >= 28 && b < 31) continue;
				var a = Akkord(b).Split(' ');
				double g = Tone(a[0]), kv = Tone(a[1]);
				while (g < 72) g *= 2;
				while (kv < g) kv *= 2;
				foreach (int s in new[] { 0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15 }) {
					double st = Kraft(b) * (s % 8 == 0 ? 1 : s % 4 == 0 ? 0.85 : 0.6), t = b * Takt + s * Slag / 4, f = s == 6 || s == 7 ? kv : s == 14 ? g * Math.Pow(2, (a[0][0] == 'D' || a[0][0] == 'G' ? 3 : 4) / 12.0) : s == 15 ? g * Math.Pow(2, (a[0][0] == 'A' ? 1 : 2) / 12.0) : g;
					Stryk(driv, f, t, 0.11, st, 0.35, true, 1500);
					if (b >= 12) Stryk(driv, f * 2, t, 0.1, st * 0.55, -0.3, true, 2100);
				}
			}
		});
		arbeid.Add(() => {
			for (int b = 0; b < N; b++) {
				var a = Akkord(b).Split(' ');
				for (int k = 1; k < 4; k++) if (b >= 4 || k == 1) Stryk(teppe, Tone(a[k]), b * Takt, Takt * 0.98, Kraft(b) * 0.7, k * 0.4 - 0.8, false, 1300);
			}
		});
		arbeid.Add(() => {
			Spill(A1, 4, (f, t, l) => Messing(horn, f, t, l * 0.94, 0.62, -0.35, false));
			Spill(A2, 12, (f, t, l) => Messing(horn, f, t, l * 0.94, 0.75, -0.35, false));
			Spill(B, 20, (f, t, l) => Messing(horn, f, t, l * 0.97, 0.88, -0.35, false));
			Spill(A1, 32, (f, t, l) => Messing(horn, f * 2, t, l * 0.95, 0.85, -0.35, false));
			Spill(A2, 40, (f, t, l) => Messing(horn, f * 2, t, l * 0.95, 0.92, -0.35, false));
			Spill("D4:2 F4:2 | Eb4:2 G4:2 | D4:4 | D4:3.5", 48, (f, t, l) => Messing(horn, f, t, l, 0.85, -0.35, false));
		});
		arbeid.Add(() => {
			Spill(A2, 12, (f, t, l) => Messing(trombone, f, t, l * 0.88, 0.62, 0.3, true));
			for (int b = 20; b < 28; b++) Messing(trombone, Tone(Akkord(b).Split(' ')[1]), b * Takt, Takt * 0.9, 0.6, 0.3, true);
			Spill(A1, 32, (f, t, l) => Messing(trombone, f, t, l * 0.88, 0.85, 0.3, true));
			Spill(A2, 40, (f, t, l) => Messing(trombone, f, t, l * 0.88, 0.95, 0.3, true));
			Spill("Bb2:3 F2:1 | Eb2:3 Bb2:1 | D2:4 | D2:3.5", 48, (f, t, l) => Messing(trombone, f, t, l * 0.95, 0.9, 0.3, true));
			for (int b = 32; b < 48; b++) Messing(trombone, Tone(Akkord(b).Split(' ')[0]), b * Takt, Takt * 0.85, 0.7, 0.5, true); // tuba
		});
		arbeid.Add(() => {
			for (int b = 0; b < N; b++) {
				if (b >= 4 && b < 20 || b >= 28 && b < 30) continue;
				var a = Akkord(b).Split(' ');
				bool sterk = b >= 20 && b < 28 || b >= 32 && b < 50;
				for (int k = 1; k < 4; k++) if (sterk || k == 1) Kor(kor, Tone(a[k]), b * Takt, Takt * 0.96, sterk ? 0.9 : 0.55, sterk);
			}
			Spill(A2, 40, (f, t, l) => Kor(kor, f, t, l * 0.9, 0.9, true));
		});
		arbeid.Add(() => { // fioliner dobler i B-delen og i finalen
			Spill(B, 20, (f, t, l) => Stryk(fele, f * 2, t, l, 0.75, -0.5, false, 2600));
			Spill(A1, 32, (f, t, l) => Stryk(fele, f * 4, t, l, 0.8, -0.5, false, 3000));
			Spill(A2, 40, (f, t, l) => { Stryk(fele, f * 4, t, l, 0.9, -0.5, false, 3200); Stryk(fele, f * 2, t, l, 0.7, -0.2, false, 2400); });
		});
		arbeid.Add(() => Spill("A3:1.5 Bb3:.5 A3:2 | G3:1 F3:1 Eb3:2 | D3:1.5 Eb3:.5 F3:1 E3:1 | D3:4", 28, (f, t, l) => { Stryk(cello, f, t, l, 0.95, 0.15, false, 1900); Stryk(cello, f, t, l, 0.6, 0.2, false, 1500); }));
		arbeid.Add(() => { // store trommer og pauker
			for (int b = 0; b < N; b++) {
				double t = b * Takt, k = Math.Max(0.55, Kraft(b));
				int[] slag = b < 4 ? new[] { 0, 6 } : b < 12 ? new[] { 0, 6, 8 } : b < 28 ? new[] { 0, 3, 6, 8, 14 } : b < 31 ? new[] { 0, 6 } : b < 48 ? new[] { 0, 3, 6, 8, 11, 14 } : b < 50 ? new[] { 0, 8 } : new[] { 0 };
				foreach (int s in slag) Tromme(stor, s % 8 == 0 ? 52 : 61, t + s * Slag / 4, k * (s == 0 ? 1 : s == 8 ? 0.85 : 0.65), s % 8 == 0 ? 0 : 0.25, 0.42, 0.55, 0.5);
				if (b >= 12 && (b < 28 || b >= 32)) { double f = Tone(Akkord(b).Split(' ')[0]); while (f < 70) f *= 2; Tromme(stor, f, t, k * 0.5, -0.3, 0.75, 0.04, 0.35); }
			}
			foreach (int b in new[] { 3, 11, 19, 27, 31, 39, 47 }) // virvel inn mot neste del
				for (int s = 0; s < 16; s++) Tromme(stor, 98, (b + 0.5) * Takt + s * Takt / 32, (0.15 + 0.5 * s / 16.0) * Math.Max(0.6, Kraft(b)), -0.3 + 0.1 * (s % 2), 0.3, 0.1, 0.4);
		});
		arbeid.Add(() => { // mindre trommer rundt i rommet
			for (int b = 2; b < 50; b++) {
				if (b >= 28 && b < 30) continue;
				double t = b * Takt, k = Kraft(b) * 0.8;
				foreach (int s in b < 12 ? new[] { 4, 12, 14 } : new[] { 2, 4, 7, 10, 12, 13, 15 }) Tromme(liten, s % 4 == 0 ? 104 : 132, t + s * Slag / 4, k * (s % 4 == 0 ? 0.95 : 0.6), s % 4 == 0 ? -0.55 : 0.6, 0.17, 0.3, 0.9);
			}
		});
		arbeid.Add(() => { // skarptromme, marsjrytme
			for (int b = 8; b < 50; b++) {
				if (b >= 28 && b < 30) continue;
				double t = b * Takt, k = b < 12 ? 0.35 : b < 20 ? 0.6 : Kraft(b) * 0.85;
				foreach (int s in new[] { 0, 3, 4, 6, 7, 8, 11, 12, 13, 14, 15 }) Skarp(skarp, t + s * Slag / 4, k * (s == 4 || s == 12 ? 1 : s == 0 || s == 8 ? 0.7 : 0.38), 0.1);
				if (b % 4 == 3) for (int s = 0; s < 16; s++) Skarp(skarp, t + (2 + s / 8.0) * Slag, k * (0.15 + 0.6 * s / 16.0), 0.1);
			}
		});
		arbeid.Add(() => {
			foreach (int b in new[] { 0, 2, 28, 30, 50 }) Klokke(metall, Tone("D3"), b * Takt, 0.9);
			foreach (int b in new[] { 12, 20, 32, 40, 48 }) Bekken(metall, (b - 1) * Takt, b * Takt, 0.55);
		});
		Parallel.Invoke(arbeid.ToArray());
		return Miks(lengde + 2.5, 3.1, 0.95, 4.5, bass, driv, teppe, horn, trombone, kor, fele, cello, stor, liten, skarp, metall);
	}

	// ---------- Korte stykker ----------
	public static double[][] Runde() { // to dype trommeslag når runden avsluttes
		var s = new Stemme(1.6, 21, 1, 0.45);
		Tromme(s, 50, 0.01, 1, 0, 0.42, 0.55, 0.35); Tromme(s, 58, 0.30, 0.6, 0.15, 0.36, 0.5, 0.35);
		return Miks(2.8, 2.2, 0.7, 1.0, s);
	}

	public static double[][] Erobret() {
		var m = new Stemme(4, 22, 1, 0.4); var s = new Stemme(4, 23, 1.1, 0.4); var k = new Stemme(4, 24, 0.8, 0.55);
		foreach (bool lav in new[] { true, false }) { double o = lav ? 1 : 2; Spill("D3:.5 A3:.5 D4:2.5", 0, (f, t, l) => Messing(m, f * o / 2, t, l * 0.9, 0.9, lav ? 0.3 : -0.3, lav)); }
		foreach (string n in new[] { "D2", "A2", "F3" }) { Messing(m, Tone(n), Slag, 2.4 * Slag, 0.75, 0, true); Kor(k, Tone(n) * (n == "D2" ? 2 : 1), Slag, 2.3 * Slag, 0.8, true); }
		foreach (double t in new[] { 0, 0.5, 1.0 }) Tromme(s, 52, t * Slag, t == 1 ? 1 : 0.7, 0, 0.45, 0.5, 0.5);
		for (int q = 0; q < 8; q++) Skarp(s, (0.0 + q / 8.0) * Slag, 0.15 + q * 0.04, 0.1);
		return Miks(4.8, 2.8, 0.8, 1.8, m, s, k);
	}

	public static double[][] Seier() {
		double L = 16;
		var m = new Stemme(L, 25, 1, 0.42); var h = new Stemme(L, 26, 1, 0.42); var k = new Stemme(L, 27, 0.85, 0.6); var s = new Stemme(L, 28, 1.1, 0.4); var y = new Stemme(L, 29, 0.6, 0.4);
		Spill("D3:1.5 D3:.5 A3:1.5 G3:.5 | Bb3:1.5 A3:.5 G3:1 C4:1 | D4:5", 0, (f, t, l) => { Messing(m, f, t, l * 0.92, 0.95, 0.3, true); Messing(h, f * 2, t, l * 0.95, 0.9, -0.35, false); Stryk(y, f * 2, t, l, 0.9, -0.4, false, 2800); });
		string[] a = { "D2 A2 F3", "G1 D3 Bb3", "D2 A2 F#3 D3" }; // slutter i dur
		for (int b = 0; b < 3; b++) foreach (string n in a[b].Split(' ')) { double l = b == 2 ? 4.8 * Slag : Takt * 0.95; Messing(m, Tone(n), b * Takt, l, 0.7, 0.4, true); Kor(k, Tone(n) < 70 ? Tone(n) * 2 : Tone(n), b * Takt, l, 0.9, true); Stryk(y, Tone(n), b * Takt, l, 0.7, 0.4, false, 1200); }
		for (int b = 0; b < 2; b++) foreach (int q in new[] { 0, 3, 6, 8, 11, 14 }) Tromme(s, 52, b * Takt + q * Slag / 4, q % 8 == 0 ? 1 : 0.65, 0.1, 0.42, 0.5, 0.5);
		for (int q = 0; q < 24; q++) Tromme(s, 73, 2 * Takt + q * Slag / 8, 0.7 - q * 0.02, -0.2, 0.5, 0.05, 0.4);
		return Miks(L, 3.2, 0.88, 3, m, h, k, s, y);
	}

	public static double[][] Nederlag() {
		double L = 17;
		var c = new Stemme(L, 31, 0.9, 0.5); var k = new Stemme(L, 32, 0.7, 0.6); var s = new Stemme(L, 33, 1, 0.45); var b = new Stemme(L, 34, 0.8, 0.4); var q = new Stemme(L, 35, 0.5, 0.6);
		Spill("A3:1.5 G3:.5 F3:1 E3:1 | Eb3:2 D3:1 C#3:1 | D3:5", 0, (f, t, l) => { Stryk(c, f, t, l, 0.9, -0.1, false, 1700); Stryk(c, f / 2, t, l, 0.6, 0.2, false, 1100); });
		string[] a = { "D2 A2", "G1 Eb3", "D2 A2 F3" };
		for (int i = 0; i < 3; i++) foreach (string n in a[i].Split(' ')) { double l = i == 2 ? 4.8 * Slag : Takt * 0.96; Stryk(b, Tone(n), i * Takt, l, 0.8, 0.2, false, 700); Kor(k, Tone(n) < 70 ? Tone(n) * 2 : Tone(n), i * Takt, l, 0.7, false); }
		foreach (double t in new[] { 0, 0.375, 1, 1.375, 2, 2.75 }) Tromme(s, 50, t * Takt, t % 1 == 0 ? 0.85 : 0.5, 0, 0.5, 0.5, 0.3);
		Klokke(q, Tone("D3"), 0, 0.8); Klokke(q, Tone("D3"), 2 * Takt, 1);
		return Miks(L, 3.4, 0.8, 3.5, c, k, s, b, q);
	}

	// ---------- Miksing ----------
	/// Setter nivåene, legger på klangen fra en stor, mørk sal og holder toppene nede
	static double[][] Miks(double lengde, double klang, double topp, double ut, params Stemme[] stemmer) {
		double[] v = Lyd.Tom(lengde), h = Lyd.Tom(lengde), send = Lyd.Tom(lengde);
		foreach (var s in stemmer) {
			double e = 0; int n = 0; // styrken måles bare der stemmen spiller
			for (int i = 0; i < s.V.Length; i++) { double q = s.V[i] * s.V[i] + s.H[i] * s.H[i]; if (q > 1e-6) { e += q; n++; } }
			double g = 0.1 * s.Styrke / Math.Sqrt(e / Math.Max(1, n) + 1e-12);
			for (int i = 0; i < s.V.Length && i < v.Length; i++) { v[i] += s.V[i] * g; h[i] += s.H[i] * g; send[i] += (s.V[i] + s.H[i]) * g * s.Rom; }
		}
		var rom = Lyd.Rom(Filter.Hoy(110).Kjor(send), Lyd.Klang(91, klang, 0.024, 3600, null), Lyd.Klang(92, klang, 0.027, 3600, null));
		var r = new[] { v, h };
		double demp = 0, m = 1e-9;
		for (int k = 0; k < 2; k++) {
			var hp = Filter.Hoy(28); var morkere = Filter.Lav(9500, 0.6); var bunn = Filter.Topp(85, 0.8, 1.5); var grums = Filter.Topp(300, 0.9, -2);
			for (int i = 0; i < v.Length; i++) r[k][i] = morkere.Kjor(grums.Kjor(bunn.Kjor(hp.Kjor(r[k][i] + rom[k][i] * 0.85))));
		}
		for (int i = 0; i < v.Length; i++) { // kompressor som virker likt på begge sider
			double q = Math.Max(Math.Abs(v[i]), Math.Abs(h[i]));
			demp += (q - demp) * (q > demp ? 0.004 : 0.00012);
			double g = demp > 0.6 ? Math.Pow(demp / 0.6, -0.5) : 1;
			v[i] = Math.Tanh(v[i] * g * 0.8); h[i] = Math.Tanh(h[i] * g * 0.8);
			m = Math.Max(m, Math.Max(Math.Abs(v[i]), Math.Abs(h[i])));
		}
		int nut = (int)(ut * 44100);
		for (int i = 0; i < v.Length; i++) { double q = Math.Min(1, (v.Length - i) / (double)nut), g = topp / m * q * q; v[i] *= g; h[i] *= g; }
		return r;
	}
}
