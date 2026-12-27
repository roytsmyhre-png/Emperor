# Emperor for Godot

Godot-utgaven av Emperor. Reglene, datamotstanderne og figurene er de samme som i nettversjonen i mappen over, med [fjell i tre høyder](#fjell), [jernbane](#jernbane), [elver](#elver) og [festninger](#festninger) i tillegg. De felles reglene er beskrevet i [README.md](../README.md) der, og alle reglene under **Hjelp** i spillet.

## Fjell

Finnes bare i Godot-utgaven. Naboruter med like høyt fjell tegnes sammen som ett massiv.

| Høyde | Utseende | Bevegelse for landenheter | Fordel for forsvareren |
|---|---|---|---|
| 1 | Lavt og grønt | Som skog | 12 prosentpoeng |
| 2 | Brunt | 1 poeng mer enn høyde 1 | 20 prosentpoeng |
| 3 | Høyt med snø | Kan ikke passeres | Ingen kan stå der |

- Har enheten for lite bevegelse igjen til høyde 2, trekkes resten fra neste runde.
- Vei og jernbane kan bygges over høyde 1 og 2 og gir vanlig fart. Prisen er den samme.
- Høyde 3 stenger for alle landenheter, også artilleri og generaler. Fly passerer fritt.
- Høye topper står aldri ved kysten, og de stenger aldri av en del av landet. Hold musen over en rute for å se høyden.

## Jernbane

Finnes bare i Godot-utgaven. Velg **Jernbane** i en by og klikk på ruten eller byen den skal gå til, på samme måte som for vei. Jernbane er dobbelt så rask som vei og koster tre ganger så mye:

| | Vei | Jernbane |
|---|---|---|
| Pris på slette | 4 | 12 |
| Pris i skog | 8 | 24 |
| Pris i fjell | 16 | 48 |
| Bevegelse per steg | ½ | ¼ |
| Ruter per runde, artilleri | 2 | 4 |
| Ruter per runde, infanteri | 4 | 8 |
| Ruter per runde, panser og generaler | 8 | 16 |

- Jernbane kan legges der det alt går vei. Prisen er den samme, og ruten virker etterpå som begge deler.
- Farten gjelder mellom to ruter med jernbane. Går den ene ruten bare på vei, gjelder farten for vei. Byer knytter sammen både veier og jernbaner.
- Fiender kan bruke jernbanen din, og byggingen stopper så lenge en fiende står på neste rute.
- Datamotstanderne bygger jernbane mellom byer som ligger nær hverandre, når veiene er på plass og byen har minst to industritrinn.

## Elver

Finnes bare i Godot-utgaven. Elvene går mellom rutene, fra innlandet og ned til kysten.

- Å krysse en elv koster landenheter 1 ekstra bevegelsespoeng. Har enheten for lite igjen, trekkes resten fra neste runde.
- Landenheter som angriper over en elv, treffer 10 prosentpoeng dårligere. Det gjelder også når de stormer byer. Artilleri, fly og skip påvirkes ikke.
- Går det vei eller jernbane på begge sider, er det bro der. Kryssingen koster da ikke noe ekstra, men forsvareren beholder fordelen. Broen koster ikke noe i tillegg til veien.
- Et skrått steg krysser elva bare når den stenger begge veiene rundt hjørnet.

## Festninger

Finnes bare i Godot-utgaven. Velg **Festning** i en by og klikk på en rute, på samme måte som for radarstasjon. Velg Festning på nytt og klikk på en festning du har, for å utvide den.

| Nivå | Pris | Angripere treffer dårligere |
|---|---|---|
| 1 | 80 | 12 prosentpoeng |
| 2 | 110 | 24 prosentpoeng |
| 3 | 140 | 36 prosentpoeng |

- Vernet gjelder alle enhetene i ruten og kommer i tillegg til skog, fjell, elv og befesting. Sjansen for å treffe blir likevel aldri under 10 %.
- Festningen har styrke 3 og teller som en enhet i ruten, så det er plass til én enhet til.
- Artilleri og bombefly kan ta ett nivå per runde. Det siste nivået forsvinner først når festningen slås ut som en enhet.
- Datamotstanderne bygger festninger ved fronten, men få, og de skyter ned nivåene på dine.

## Tall og lagrede spill

Tallene står i `HILL_HIT`, `HIGH_MV`, `RAIL`, `RAIL_MV`, `RIVER_MV`, `RIVER_HIT`, `FORTRESS` og `FORTRESS_HIT` øverst i `motor.gd`. Prisen på nivå 1 av festningen står også i `TYPES`. Eldre lagrede spill kan åpnes og spilles videre, men de får ikke elver, og alle fjellene har høyde 1. Det nye terrenget kommer når du starter et nytt spill.

## Kjør spillet

Du trenger Godot 4.8 (standardutgaven, ikke .NET).

- **Fra Godot:** Åpne Godot, velg **Importer**, pek på `project.godot` og trykk `F5`.
- **Enklest:** Dobbeltklikk `start.cmd`. Den finner Godot som er installert med winget, og importerer prosjektet første gang.
- **Fra PowerShell** i denne mappen:

```powershell
.\start.cmd
```

## Lagring

Spillet lagres i `%APPDATA%\Godot\app_userdata\Emperor\lagring.json` ved starten av hver runde, ved enkelte valg underveis og når du lukker vinduet. Det finnes én lagringsplass. Spill lagret i nettversjonen følger ikke med hit.

## Lage en egen .exe

Da må eksportmalene til Godot 4.8 installeres først: **Redigeringsprogram → Håndter eksportmaler**. Velg deretter **Prosjekt → Eksporter → Windows Desktop**. Ta med `*.svg` i filteret for filer som ikke er ressurser, siden figurene leses rett fra SVG-filene. Eksport er ikke prøvd ennå.

## Filer

| Fil | Innhold |
|---|---|
| `start.cmd` | Starter spillet eller testene |
| `spill.gd`, `spill.tscn` | Styring, rundegang, lagring og oppsett av vinduet |
| `motor.gd` | Regler og spilltilstand, uten kode for skjerm eller mus. Tallene for balanse står øverst |
| `ki.gd` | Datamotstanderne |
| `figurer.gd` | Fargelegger SVG-figurene og gjør dem til teksturer |
| `modell/` | Enhetstype, enhet, by og spiller |
| `skjerm/kart.gd`, `*.gdshader` | Kartet, med terreng og tåke som shadere |
| `skjerm/fjell.gd` | Slår sammen fjell og tegner dem som massiver |
| `skjerm/minikart.gd` | Minikartet |
| `skjerm/panel.gd` | Panelet til høyre |
| `skjerm/dialog.gd` | Startskjerm, kamprapport, forskning, rikene, hjelp og slutt |
| `skjerm/stil.gd`, `kantboks.gd` | Farger, skrifter og knapper |
| `grafikk/` | SVG-figurer, tittelbilde og ikon |
| `test/` | Regeltest og sammenligning med nettversjonen |

Skriftene er Barlow Condensed og Atkinson Hyperlegible hvis de er installert, ellers Bahnschrift og Verdana.

## Test

Regler i oppstilte situasjoner, og partier der bare datamotstandere spiller. Tallene er første og siste frø, kart og høyeste antall runder:

```powershell
.\start.cmd --headless res://test/regler.tscn -- 1 3 liten 200
```

Sammenligning med nettversjonen. `test/spor.txt` er laget av `motor.js` og `ki.js` og inneholder 16 partier. Testen spiller dem på nytt og sammenligner tilstanden etter hvert trekk. Tallene er første parti og antall:

```powershell
.\start.cmd --headless res://test/spor.tscn -- res://test/spor.txt 1 6
```

Testen slår av fjellhøyder, elver, jernbane og festninger, siden nettversjonen ikke har dem. Endrer du andre regler her, vil den vise avvik. Det er som forventet.
