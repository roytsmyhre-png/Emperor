// Byggeklosser for lyd: støy, filtre, romklang, instrumenter og lagring. Alt regnes ut, ingen opptak brukes.
using System;
using System.IO;

/// Annenordens filter
public class Filter {
	double b0, b1, b2, a1, a2, x1, x2, y1, y2;
	public static Filter Lav(double f, double q = 0.707) { return Lag(0, f, q, 0); }
	public static Filter Hoy(double f, double q = 0.707) { return Lag(1, f, q, 0); }
	public static Filter Baand(double f, double q) { return Lag(2, f, q, 0); }
	public static Filter Topp(double f, double q, double db) { return Lag(3, f, q, db); }
	static Filter Lag(int slag, double f, double q, double db) { var r = new Filter(); r.Sett(slag, f, q, db); return r; }
	public void Sett(int slag, double f, double q, double db = 0) {
		double w = 2 * Math.PI * Math.Min(f, Lyd.Rate * 0.47) / Lyd.Rate, c = Math.Cos(w), al = Math.Sin(w) / (2 * q), a0;
		if (slag == 0) { b1 = 1 - c; b0 = b2 = b1 / 2; a0 = 1 + al; a2 = 1 - al; }
		else if (slag == 1) { b1 = -(1 + c); b0 = b2 = (1 + c) / 2; a0 = 1 + al; a2 = 1 - al; }
		else if (slag == 2) { b0 = al; b1 = 0; b2 = -al; a0 = 1 + al; a2 = 1 - al; }
		else { double A = Math.Pow(10, db / 40); b0 = 1 + al * A; b1 = -2 * c; b2 = 1 - al * A; a0 = 1 + al / A; a2 = 1 - al / A; }
		a1 = -2 * c / a0; a2 /= a0; b0 /= a0; b1 /= a0; b2 /= a0;
	}
	public double Kjor(double x) {
		double y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
		x2 = x1; x1 = x; y2 = y1; y1 = y;
		return y;
	}
	public double[] Kjor(double[] x) { var y = new double[x.Length]; for (int i = 0; i < x.Length; i++) y[i] = Kjor(x[i]); return y; }
}

public static class Lyd {
	public const int Rate = 44100;

	public static double[] Tom(double sek) { return new double[(int)(sek * Rate)]; }
	public static double Hvit(Random r) { return r.NextDouble() * 2 - 1; }
	public static double Mellom(Random r, double a, double b) { return a + (b - a) * r.NextDouble(); }

	public static void Legg(double[] ut, double[] inn, double start, double styrke = 1) {
		int s = (int)(start * Rate);
		for (int i = Math.Max(0, -s); i < inn.Length && s + i < ut.Length; i++) ut[s + i] += inn[i] * styrke;
	}

	/// Trykkbølgen fra et smell: et brått hopp som faller under null og tilbake. tau er varigheten i sekunder.
	public static double Bolge(double t, double tau) { return t < 0 ? 0 : (1 - t / tau) * Math.Exp(-t / tau); }

	/// Et smell. tau styrer størrelsen: 0,0008 er et gevær, 0,03 en bombe. avstand demper diskanten som luft gjør.
	public static double[] Smell(Random r, double tau, double avstand, double lengde) {
		var ut = Tom(lengde);
		var kutt = Filter.Lav(Math.Max(500, 15000 / (1 + avstand / 90)));
		var mork = Filter.Lav(Math.Min(9000, 7 / tau));
		var dyp = Filter.Lav(Math.Min(900, 0.9 / tau), 0.9);
		double brun = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / (double)Rate, n = Hvit(r);
			brun = brun * 0.985 + n * 0.12;
			double v = Bolge(t, tau) * 1.5;
			v += mork.Kjor(n) * Math.Exp(-t / (tau * 6)) * 1.5;
			v += dyp.Kjor(n) * Math.Exp(-t / (tau * 11)) * 2;
			v += brun * (Math.Exp(-t / (0.02 + tau * 9)) + 0.16 * Math.Exp(-t / (0.05 + tau * 26))) * Math.Min(1, t / (tau * 2)) * Math.Min(0.8, tau * 32);
			v += Math.Sin(2 * Math.PI * (38 * t + 0.35 * (1 - Math.Exp(-t * 14)))) * Math.Exp(-t / (tau * 10)) * Math.Min(0.9, tau * 45);
			ut[i] = kutt.Kjor(Math.Tanh(v * 1.5));
		}
		return ut;
	}

	/// Jord, stein og splinter som regner ned
	public static double[] Rask(Random r, double lengde, double tetthet) {
		var ut = Tom(lengde);
		for (int k = 0; k < tetthet * lengde; k++) {
			double t0 = lengde * Math.Pow(r.NextDouble(), 1.6), f = Mellom(r, 350, 2600), fall = Mellom(r, 0.003, 0.018), a = Math.Pow(r.NextDouble(), 3) * Math.Exp(-2.2 * t0 / lengde);
			var b = Filter.Baand(f, 2.2);
			int s = (int)(t0 * Rate), n = (int)(fall * 6 * Rate);
			for (int i = 0; i < n && s + i < ut.Length; i++) ut[s + i] += b.Kjor(Hvit(r)) * Math.Exp(-i / (fall * Rate)) * a * 2;
		}
		return ut;
	}

	// ---------- Rom ----------
	static void Fft(double[] re, double[] im, bool bak) {
		int n = re.Length;
		for (int i = 1, j = 0; i < n; i++) {
			int bit = n >> 1;
			for (; (j & bit) != 0; bit >>= 1) j ^= bit;
			j ^= bit;
			if (i < j) { double t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; }
		}
		for (int len = 2; len <= n; len <<= 1) {
			int h = len / 2;
			var c = new double[h]; var s = new double[h];
			double v = (bak ? 2 : -2) * Math.PI / len;
			for (int k = 0; k < h; k++) { c[k] = Math.Cos(v * k); s[k] = Math.Sin(v * k); }
			for (int i = 0; i < n; i += len) for (int k = 0; k < h; k++) {
				int a = i + k, b = a + h;
				double x = re[b] * c[k] - im[b] * s[k], y = re[b] * s[k] + im[b] * c[k];
				re[b] = re[a] - x; im[b] = im[a] - y; re[a] += x; im[a] += y;
			}
		}
		if (bak) for (int i = 0; i < n; i++) { re[i] /= n; im[i] /= n; }
	}

	/// Folder lyden med to romklanger på én gang. Resultatet er venstre og høyre side.
	public static double[][] Rom(double[] x, double[] v, double[] h) {
		int n = 1;
		while (n < x.Length + v.Length) n <<= 1;
		var a = new double[n]; var b = new double[n]; var c = new double[n]; var d = new double[n];
		x.CopyTo(a, 0); v.CopyTo(c, 0); h.CopyTo(d, 0);
		Fft(a, b, false); Fft(c, d, false);
		for (int i = 0; i < n; i++) { double q = a[i] * c[i] - b[i] * d[i]; b[i] = a[i] * d[i] + b[i] * c[i]; a[i] = q; }
		Fft(a, b, true);
		return new[] { a, b };
	}

	/// Etterklangen i et rom. Diskanten dør ut først.
	public static double[] Klang(int fro, double lengde, double forst, double lys, double[] ekko) {
		var r = new Random(fro);
		var ut = Tom(lengde * 1.3);
		double y = 0, e = 0;
		for (int i = 0; i < ut.Length; i++) {
			double t = i / (double)Rate - forst;
			if (t < 0) continue;
			double k = 1 - Math.Exp(-2 * Math.PI * Math.Max(160, lys * Math.Exp(-2.4 * t / lengde)) / Rate);
			y += (Hvit(r) - y) * k;
			ut[i] = y * Math.Exp(-6.9 * t / lengde) * Math.Min(1, t / 0.02) / Math.Sqrt(k);
		}
		for (int k = 0; ekko != null && k + 1 < ekko.Length; k += 2) { // spredte ekko fra skogkanter og åser
			int s = (int)(ekko[k] * Rate);
			for (int i = 0; i < 1800 && s + i < ut.Length; i++) { e += (Hvit(r) - e) * 0.16; ut[s + i] += e * ekko[k + 1] * 5 * Math.Exp(-i / 420.0); }
		}
		foreach (double q in ut) y += q * q;
		y = 1 / Math.Sqrt(y);
		for (int i = 0; i < ut.Length; i++) ut[i] *= y;
		return ut;
	}

	/// Ute i terrenget: ekko og en mørk, lang hale
	public static double[] Ute(double[] x, double mengde, double lengde, double hale) {
		var k = Klang(77, lengde, 0.03, 2600, new[] { 0.11, 0.5, 0.19, 0.38, 0.31, 0.32, 0.47, 0.22, 0.72, 0.13 });
		var vat = Rom(x, k, new double[1])[0];
		var ut = Tom(x.Length / (double)Rate + hale);
		for (int i = 0; i < ut.Length; i++) ut[i] = (i < x.Length ? x[i] : 0) + vat[i] * mengde * 0.3;
		return ut;
	}

	// ---------- Etterarbeid ----------
	/// Demper bunn og diskant, setter toppnivået og toner ut slutten
	public static double[] Ferdig(double[] x, double topp, double lys, double ut) {
		var y = Filter.Lav(lys, 0.6).Kjor(Filter.Hoy(26).Kjor(x));
		double m = 1e-9;
		foreach (double q in y) m = Math.Max(m, Math.Abs(q));
		int n = (int)(ut * Rate);
		for (int i = 0; i < y.Length; i++) {
			double g = Math.Tanh(y[i] / m * 1.5) / Math.Tanh(1.5) * topp;
			if (i > y.Length - n) { double q = (y.Length - i) / (double)n; g *= q * q; }
			y[i] = g;
		}
		return y;
	}

	/// Lagrer som WAV. halv gir halv samplingsrate, som holder for mørke lyder og halverer filen.
	public static void Lagre(string fil, bool halv, double[][] spor) {
		int h = halv ? 2 : 1, rate = Rate / h;
		if (halv) for (int s = 0; s < spor.Length; s++) spor[s] = Filter.Lav(9800, 1.31).Kjor(Filter.Lav(9800, 0.54).Kjor(spor[s]));
		int n = spor[0].Length / h, k = spor.Length;
		var r = new Random(1);
		using (var w = new BinaryWriter(File.Create(fil))) {
			w.Write(new[] { 'R', 'I', 'F', 'F' }); w.Write(36 + n * k * 2); w.Write(new[] { 'W', 'A', 'V', 'E', 'f', 'm', 't', ' ' });
			w.Write(16); w.Write((short)1); w.Write((short)k); w.Write(rate); w.Write(rate * k * 2); w.Write((short)(k * 2)); w.Write((short)16);
			w.Write(new[] { 'd', 'a', 't', 'a' }); w.Write(n * k * 2);
			for (int i = 0; i < n; i++) for (int s = 0; s < k; s++)
				w.Write((short)Math.Max(-32767, Math.Min(32767, Math.Round(spor[s][i * h] * 32767 + (r.NextDouble() - r.NextDouble()) * 0.5))));
		}
	}
}
