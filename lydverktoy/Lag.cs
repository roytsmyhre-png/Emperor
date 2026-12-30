// Lager filene samtidig på alle kjernene. Effektene blir WAV, lengre musikk går til tmp og pakkes av lag.ps1.
using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Threading.Tasks;

public static class Lag {
	public static void Alt(string ut, string tmp, string[] bare) {
		var arbeid = new List<Action>();
		Action<string, bool, Func<double[][]>> ny = (navn, pakk, f) => { if (bare.Length == 0 || bare.Contains(navn)) arbeid.Add(() => Lyd.Lagre(Path.Combine(pakk ? tmp : ut, navn + ".wav"), !pakk, f())); };
		ny("krigsmarsj", true, Musikk.Marsj);
		ny("seier", true, Musikk.Seier);
		ny("nederlag", true, Musikk.Nederlag);
		ny("erobret", false, Musikk.Erobret);
		ny("runde", false, Musikk.Runde);
		foreach (var e in Effekter.Alle()) { var f = e.Value; ny(e.Key, false, () => new[] { f() }); }
		if (arbeid.Count == 0) throw new Exception("Fant ingen lyd med det navnet");
		Parallel.Invoke(arbeid.ToArray());
	}
}
