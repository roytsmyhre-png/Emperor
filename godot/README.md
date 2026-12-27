# Emperor for Godot

Godot-utgaven av Emperor. Reglene, datamotstanderne og figurene er de samme som i nettversjonen i mappen over, med [jernbane](#jernbane) i tillegg. De felles reglene er beskrevet i [README.md](../README.md) der, og alle reglene under **Hjelp** i spillet.

## Jernbane

Finnes bare i Godot-utgaven. Velg **Jernbane** i en by og klikk på ruten eller byen den skal gå til, på samme måte som for vei. Jernbane er dobbelt så rask som vei og koster tre ganger så mye:

| | Vei | Jernbane |
|---|---|---|
| Pris på slette | 4 | 12 |
| Pris i skog | 8 | 24 |
| Pris i fjell | 16 | 48 |
| Bevegelse per steg | ½ | ¼ |
| Ruter per runde, infanteri og artilleri | 2 | 4 |
| Ruter per runde, panser og generaler | 4 | 8 |

- Jernbane kan legges der det alt går vei. Prisen er den samme, og ruten virker etterpå som begge deler.
- Farten gjelder mellom to ruter med jernbane. Går den ene ruten bare på vei, gjelder farten for vei. Byer knytter sammen både veier og jernbaner.
- Fiender kan bruke jernbanen din, og byggingen stopper så lenge en fiende står på neste rute.
- Datamotstanderne bygger jernbane mellom byer som ligger nær hverandre, når veiene er på plass og byen har minst to industritrinn.

Tallene står i `RAIL` og `RAIL_MV` øverst i `motor.gd`. Spill som er lagret før jernbanen kom, kan åpnes og spilles videre.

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

Testen slår av jernbane for datamotstanderne, siden nettversjonen ikke har det. Endrer du andre regler her, vil den vise avvik. Det er som forventet.
