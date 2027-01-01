# Emperor

Emperor er et turbasert 4X-strategispill, inspirert av det klassiske *Empire* fra 80-tallet. Du starter med én by, to infanterienheter og et mørkt kart. Utforsk, innta byer, bygg opp riket og beseire inntil tre datastyrte motstandere.

Spillet er laget i Godot 4.8. All tekst i spillet er på norsk.

## Innhold

- [Kom i gang](#kom-i-gang)
- [Mål](#mål)
- [Slik går en runde](#slik-går-en-runde)
- [Styring](#styring)
- [Lyd](#lyd)
- [Kart og bevegelse](#kart-og-bevegelse)
- [Myr](#myr)
- [Fjell](#fjell)
- [Elver](#elver)
- [Jernbane](#jernbane)
- [Byer og produksjon](#byer-og-produksjon)
- [Enheter](#enheter)
- [Festninger](#festninger)
- [Kamp](#kamp)
- [Artilleri](#artilleri)
- [Fly og luftvern](#fly-og-luftvern)
- [Sjøen](#sjøen)
- [Miner](#miner)
- [Atomvåpen og satellitter](#atomvåpen-og-satellitter)
- [Infiltratører](#infiltratører)
- [Forskning](#forskning)
- [Forekomster](#forekomster)
- [Motstanderne](#motstanderne)
- [Tips](#tips)
- [Teknisk](#teknisk)

## Kom i gang

Du trenger Godot 4.8 (standardutgaven, ikke .NET). Mangler den, kan du installere den slik:

```powershell
winget install GodotEngine.GodotEngine
```

- **Enklest:** Dobbeltklikk `start.cmd`. Den finner Godot som er installert med winget, og importerer prosjektet første gang.
- **Fra PowerShell** i denne mappen:

```powershell
.\start.cmd
```

- **Fra Godot:** Velg **Importer**, pek på `project.godot` og trykk `F5`.

På startskjermen velger du:

| Valg | Alternativer |
|---|---|
| Verden | Liten (40 × 28 ruter), middels (56 × 36) eller stor (72 × 46) |
| Motstandere | 1, 2 eller 3 |
| Motstand | Lett, normal, hard eller brutal. Se [Motstanderne](#motstanderne) |
| Faser | Hvilke av de fire fasene spillet skal inneholde. Alle er på fra starten. Se [Velge faser](#velge-faser) |

Kartet lages tilfeldig hver gang. En liten verden har rundt 17 byer, en middels rundt 31 og en stor rundt 50.

Spillet lagres i `%APPDATA%\Godot\app_userdata\Emperor\lagring.json` ved starten av hver runde, ved enkelte valg underveis og når du lukker vinduet. Det finnes én lagringsplass, så et nytt spill erstatter det gamle.

Eldre lagrede spill kan åpnes og spilles videre. Er spillet lagret før elver og fjellhøyder kom, får det ikke elver, og alle fjellene har høyde 1. Myr finnes bare i spill som er startet etter at den kom. Teknologi du alt har, beholder du, og spillet regner deg som kommet til den fasen. Forekomstene i eldre spill er ikke jevnet ut, så noen enheter kan mangle forsyning. Uran blir lagt ut når du åpner et spill som er lagret før det kom, og eldre spill inneholder alle fasene.

## Mål

Du vinner på én av to måter:

- **Herredømme:** Du kontrollerer minst 70 % av alle byene på kartet, også medregnet de nøytrale. Antallet du trenger, står under **Rikene**.
- **Erobring:** Alle rivaler er knust.

Et rike er knust når det verken har byer, infanteri eller panser igjen. Resten av enhetene forsvinner da. Motstanderne kan vinne på de samme måtene.

## Slik går en runde

1. **Kamprapporten** vises først hvis motstanderne har kjempet siden sist.
2. **Ferdige byer** får fokus deretter, én om gangen. Velg ny produksjon eller fortsett med den samme.
3. **Enhetene** får så fokus etter tur. Når en enhet er ferdig, går fokus videre til neste med bevegelse igjen.
4. **Avslutt runde.** Har du enheter som venter på ordre, må du trykke to ganger.
5. **Motstanderne** trekker, og en ny runde begynner.

### Kamprapport

Rapporten viser hvem som angrep hvem, og resultatet. Dine egne kamper står først, med grønn kant når det gikk bra for deg og rød når det gikk dårlig. Deretter følger kamper mellom andre som enhetene eller byene dine så. En angriper du ikke kunne se i en slik kamp, står som «Ukjent enhet». SAM-skudd som bommer, tas ikke med.

Klikk en kamp for å se stedet på kartet. Du finner rapporten igjen under **Kamper siden sist** i oversikten (`Esc`) til du avslutter runden.

Ordrene **Gå til** og **Utforsk** varer over flere runder. De stanser når en ny fiende kommer i sikte. **Vakt** gjør at enheten blir stående uten å be om ordre.

## Styring

Klikk en enhet for å velge den, og klikk et felt for å sende den dit. Du angriper ved å gå inn i fienden. Høyreklikk eller bruk **Gå til** når målet er en egen by eller enhet.

Dra for å flytte kartet, og rull for å zoome. Klikk i minikartet for å hoppe dit.

| Tast | Handling |
|---|---|
| Piltaster | Flytt valgt enhet, eller kartet når ingen enhet er valgt |
| Numerisk 1–9 | Det samme, også på skrå |
| `N` | Neste by eller enhet som venter |
| `G` | Gå til |
| `U` | Utforsk automatisk |
| `V` | Vakt |
| `B` | Befest |
| `S` | Skyt på beste mål (artilleri og missilkrysser), eller saboter (infiltratør) |
| `O` | Hopp over denne runden |
| `J` | Sett et jagerfly til å avskjære |
| `K` | Legg en mine (pionerer og minefartøy) |
| `R` | Rydd en kjent mine på naboruten |
| `H` | Send til nærmeste egne by. Fly kan også velge flyplass eller hangarskip, og skip velger en havneby |
| `L` | Last om bord |
| `C` | Sentrer kartet på valgt enhet eller by |
| `F` | Fullskjerm av og på |
| `M` | Lyd av og på |
| `Esc` | Avbryt valg, eller vis oversikten |
| `Enter` | Avslutt runde |

## Lyd

Kamper høres etter hva som slåss: geværild, panserkanoner, artilleri, skipsartilleri, torpedoer, missiler, bomber, luftkamp og luftvern. Lyden kommer fra den siden av skjermen der kampen er, og er svakere når den er utenfor kartutsnittet. Enheter som flytter seg, høres også. Flyalarmen går når en av byene dine blir angrepet.

Krigsmarsjen spilles med en pause på 25 sekunder mellom hver gang, og dempes litt når det er kamp. Styrken på musikk og lydeffekter velges under **Lyd** øverst i vinduet eller på startskjermen, og huskes til neste gang.

## Kart og bevegelse

Kartet er mørkt til du har utforsket det. Områder du har sett før, men ikke ser nå, vises uten fiendens enheter.

Enheter kan gå i åtte retninger. Avstander telles likt rett fram og på skrå.

| Terreng | Bevegelse for landenheter | Fordel for forsvareren |
|---|---|---|
| Slette | 1 | Ingen |
| Skog | Hele bevegelsen, halve for panser og generaler | 7 prosentpoeng |
| Fjell | Hele bevegelsen, halve for panser og generaler. Se [Fjell](#fjell) for høyde 2 og 3 | 12 eller 20 prosentpoeng |
| Myr | Hele bevegelsen, også for panser og generaler | Ulempe: angriperen treffer 10 prosentpoeng bedre |
| By | 1 | 7 prosentpoeng, 16 med Bunkerteknikk |
| Vei | ½ per steg mellom to ruter med vei | Som terrenget under |
| Jernbane | ¼ per steg mellom to ruter med jernbane | Som terrenget under |

Panser og generaler kommer altså to skog- eller fjellruter per runde, mens infanteri og artilleri kommer én. En enhet kan alltid gå inn i en rute så lenge den har noe bevegelse igjen.

### Flere enheter i samme rute

Utenfor byer er det plass til høyst **to enheter** i hver rute. Last om bord i skip teller ikke. I byer er det ingen grense.

Den sterkeste enheten forsvarer ruten. Når landenheter angriper en by med skip i havn, regnes skipene som svake, så en garnison forsvarer som regel foran dem. **Taper den, går alle enhetene i ruten tapt.** Det gjelder også i byer og når artilleri skyter.

### Synsfelt

Byer og de fleste enheter ser to felt. Patruljebåt, jagerfly, SAM-batteri, missilforsvar, missilkrysser, atomubåt og infiltratør ser tre, radarstasjon fire og overvåkingsfly seks. Fjernoptikk gir ett felt til, og to for radarstasjonen.

## Myr

- Myr stanser alle landenheter. Den som går inn i en myr, har brukt opp bevegelsen for runden, uansett hvor mye den hadde igjen.
- Den som står i myr, er lettere å treffe: Angriperen får 10 prosentpoeng bedre treffsjanse. Det gjelder også artilleri, missiler og bombefly.
- Med vei eller jernbane gjennom myra går enhetene med vanlig fart. Ulempen i forsvar er den samme.
- Fly påvirkes ikke når de flyr over.
- Myr ligger aldri inntil byer eller på forekomster.

## Fjell

Naboruter med like høyt fjell tegnes sammen som ett massiv.

| Høyde | Utseende | Bevegelse for landenheter | Fordel for forsvareren |
|---|---|---|---|
| 1 | Lavt og grønt | Som skog | 12 prosentpoeng |
| 2 | Brunt | 1 poeng mer enn høyde 1 | 20 prosentpoeng |
| 3 | Høyt med snø | Kan ikke passeres | Ingen kan stå der |

- Har enheten for lite bevegelse igjen til høyde 2, trekkes resten fra neste runde.
- Vei og jernbane kan bygges over høyde 1 og 2 og gir vanlig fart. Prisen er den samme.
- Høyde 3 stenger for alle landenheter, også artilleri og generaler. Fly passerer fritt.
- Høye topper står aldri ved kysten, og de stenger aldri av en del av landet. Hold musen over en rute for å se høyden.

## Elver

Elvene går mellom rutene, fra innlandet og ned til kysten.

- Å krysse en elv koster landenheter 1 ekstra bevegelsespoeng. Har enheten for lite igjen, trekkes resten fra neste runde.
- Landenheter som angriper over en elv, treffer 10 prosentpoeng dårligere. Det gjelder også når de stormer byer. Artilleri, fly og skip påvirkes ikke.
- Går det vei eller jernbane på begge sider, er det bro der. Kryssingen koster da ikke noe ekstra, men forsvareren beholder fordelen. Broen koster ikke noe i tillegg til veien.
- Et skrått steg krysser elva bare når den stenger begge veiene rundt hjørnet.

## Jernbane

Velg **Jernbane** i en by og klikk på ruten eller byen den skal gå til, på samme måte som for vei. Jernbane er dobbelt så rask som vei og koster tre ganger så mye:

| | Vei | Jernbane |
|---|---|---|
| Pris på slette | 4 | 12 |
| Pris i skog | 8 | 24 |
| Pris i myr | 12 | 36 |
| Pris i fjell | 16 | 48 |
| Bevegelse per steg | ½ | ¼ |
| Ruter per runde, artilleri | 2 | 4 |
| Ruter per runde, infanteri | 4 | 8 |
| Ruter per runde, panser og generaler | 8 | 16 |

- Jernbane kan legges der det alt går vei. Prisen er den samme, og ruten virker etterpå som begge deler.
- Farten gjelder mellom to ruter med jernbane. Går den ene ruten bare på vei, gjelder farten for vei. Byer knytter sammen både veier og jernbaner.
- Fiender kan bruke jernbanen din, og byggingen stopper så lenge en fiende står på neste rute.
- Datamotstanderne bygger jernbane mellom byer som ligger nær hverandre, når veiene er på plass og byen har minst to industritrinn.

## Byer og produksjon

En by produserer hver runde **3 + størrelsen** i poeng, der størrelsen er 1–5. Hovedstaden starter på 3 og nøytrale byer på 1 eller 2. Byene du eier, vokser ett trinn hver 25. runde, til 3 i fase 1, 4 i fase 2 og 5 fra fase 3.

Industri, forekomster og Masseproduksjon øker produksjonen. Prosentene legges sammen.

Byen fortsetter å bygge det samme til du velger noe annet. **Bytter du underveis, mister du halve framdriften.** Bare havnebyer kan bygge skip.

I tillegg til enheter kan en by bygge eller gjøre dette:

### Industri

Hvert trinn gir byen 20 % mer produksjon, inntil 100 % på trinn 5. Trinnene koster 25, 35, 45, 55 og 65 poeng. Byen fortsetter selv til neste trinn.

### Forsvarsverk

De tre nivåene koster 30, 45 og 60 poeng. Hvert nivå gir angripere 8 prosentpoeng lavere treffsjanse mot garnisonen og kutter en firedel av sjansen for å storme byen. Byen fortsetter selv til neste nivå.

Tabellen viser hvor ofte ferskt infanteri lykkes mot en fiendtlig by uten Bunkerteknikk:

| Forsvarsverk | Slår ut infanteri i garnison | Stormer tom by |
|---|---|---|
| Ingen | 40 % | 70 % |
| Nivå 1 | 28 % | 53 % |
| Nivå 2 | 18 % | 35 % |
| Nivå 3 | 9 % | 18 % |

Artilleri og bombefly kan ødelegge forsvarsverk, ett nivå om gangen.

### Kaserne

Kasernen koster 60 poeng og bygges én gang per by. Infanteri, panser og artilleri som byen bygger etterpå, får **1 høyere styrke**: infanteri 3, panser 4 og artilleri 2. Enheter du alt har, stasjoner, fly og skip endres ikke. Faller byen, går kasernen tapt. Bombefly kan også ødelegge den, og da må den bygges på nytt. Enheter som alt er trent der, beholder styrken.

Bare byer med kaserne kan rekruttere [generaler](#generaler). Byen går tilbake til infanteri når generalen er klar. Går kasernen tapt underveis, stanser rekrutteringen.

### Vei

Velg **Vei** i byen og klikk på ruten eller byen den skal gå til. Spillet finner den billigste traseen og viser prisen før du bekrefter.

| Terreng | Pris per rute |
|---|---|
| Slette | 4 |
| Skog | 8 |
| Myr | 12 |
| Fjell | 16 |

Veien bygges rute for rute, og byen går deretter tilbake til det den bygde før. Byggingen stopper så lenge en fiende står på neste rute. Fiender kan også bruke veiene dine.

### Jernbane

Jernbane bestilles som vei, men er dobbelt så rask og koster tre ganger så mye. Se [Jernbane](#jernbane).

### Radarstasjon, flyplass og SAM-batteri

Disse bygges i byen, men settes ut på en rute du velger, inntil åtte felt unna på samme landmasse. De kan ikke flyttes, forsvarer seg som infanteri og teller som en enhet i ruten.

### Festning

Festninger settes også ut på en rute, og kan utvides til nivå 3. Se [Festninger](#festninger).

### Forskning

Byen bruker produksjonen på forskning i stedet for å bygge. Se [Forskning](#forskning).

## Enheter

*Styrke* er hvor mye skade enheten tåler. *Skade* er hva den gjør per treff. *Fart* er felt per runde.

### Land

| Enhet | Pris | Styrke | Skade | Fart | Krever | Merknad |
|---|---|---|---|---|---|---|
| Infanteri | 20 | 2 | 1 | 2 | | Kan innta byer, sikre forekomster og befeste seg |
| Panser | 45 | 3 | 1 | 4 | | Som infanteri, med 10 prosentpoeng bedre kampkraft |
| Artilleri | 40 | 1 | 1 | 1 | | Skyter på avstand uten å bli truffet tilbake |
| General | 60 | 2 | 1 | 4 | Kaserne i byen | Støtter enheter i nærheten, kan ikke angripe |
| Infiltratør | 45 | 1 | 1 | 3 | | Skjult for fienden, speider og saboterer. Se [Infiltratører](#infiltratører) |
| Radarstasjon | 40 | 2 | 1 | 0 | | Ser fire felt |
| Flyplass | 50 | 2 | 1 | 0 | Flyvning | Plass til fire fly |
| Rakettbatteri | 90 | 2 | 1 | 2 | Rakettartilleri, jern | Sender fire raketter inntil fem felt |
| Jernbaneartilleri | 130 | 3 | 2 | 3 | Jernbaneartilleri, jern, jernbane ved byen | Skyter seks felt, kan bare flytte langs jernbane |
| Pionerer | 35 | 1 | 1 | 2 | Minekrig | Legger og rydder miner på land, kan ikke angripe. Se [Miner](#miner) |
| Kystbatteri | 70 | 2 | 3 | 0 | Kystmissiler, jern | Skyter på skip innen fire felt |
| SAM-batteri | 60 | 2 | 1 | 0 | Luftvernraketter, jern og olje | Skyter på fly innen tre felt |
| Missilforsvar | 120 | 2 | 1 | 0 | Missilforsvar, jern | Stanser atommissiler mot mål innen fem felt |
| Missilsilo | 260 | 3 | 1 | 0 | Atommissiler, uran | Rommer ett atommissil |
| Festning | 80 | 3 | 1 | 0 | | Verner alle enhetene i ruten, kan utvides til nivå 3 |

### Luft

| Enhet | Pris | Styrke | Skade | Fart | Krever | Merknad |
|---|---|---|---|---|---|---|
| Jagerfly | 40 | 2 | 1 | 10 | Flyvning | Drivstoff til 20 felt |
| Jetjager | 80 | 3 | 1 | 14 | Jetmotorer, olje | Drivstoff til 28 felt, treffer 15 prosentpoeng bedre |
| Jagerbomber | 110 | 3 | 1 | 12 | Jagerbombere, jern og olje | Drivstoff til 24 felt, kan bombe og angripe fly |
| Bombefly | 70 | 2 | 1 | 8 | Bombefly, olje | Drivstoff til 20 felt, kan ikke lande på hangarskip |
| Torpedobomber | 70 | 2 | 6 mot skip | 8 | Flytorpedoer, olje | Drivstoff til 20 felt, angriper bare skip til havs |
| Overvåkingsfly | 60 | 2 | – | 10 | Langdistansefly, olje | Ser seks felt, inntil fem runder i luften, kan ikke lande på hangarskip |

### Sjø

| Enhet | Pris | Styrke | Skade | Fart | Krever | Merknad |
|---|---|---|---|---|---|---|
| Patruljebåt | 30 | 2 | 1 | 6 | | Rask speider, angriper bare til havs |
| Transport | 50 | 3 | 1 | 4 | | Frakter seks landenheter, kan ikke angripe |
| Minefartøy | 50 | 3 | 1 | 4 | Minekrig | Legger og rydder miner til havs, kan ikke angripe. Se [Miner](#miner) |
| Destroyer | 60 | 5 | 1 | 5 | Stålskrog | Oppdager ubåter på to felt, kan angripe land |
| Ubåt | 60 | 3 | 3 | 4 | Dykkerteknikk, jern | Skjult til fienden er nær, angriper bare skip til havs |
| Atomubåt | 190 | 6 | 3 | 7 | Kjernefysikk, uran | Skjult som en ubåt, sender to missiler inntil fem felt |
| Hangarskip | 100 | 8 | 1 | 4 | Hangarskip, jern | Frakter seks fly, men ikke bombefly og overvåkingsfly, angriper bare til havs |
| Slagskip | 140 | 12 | 2 | 4 | Skipskanoner, jern | Kan bombardere enheter på land |
| Missilkrysser | 240 | 14 | 2 | 5 | Styrte missiler, jern og olje | Sender missiler mot land og sjø, skyter på fly og oppdager ubåter. Se [Missilkrysser](#missilkrysser) |

### Reparasjon

En skadd enhet får tilbake to styrke per runde i en by. Andre steder får den tilbake én, hvis den ikke brukte noe av bevegelsen sin runden før.

## Festninger

Velg **Festning** i en by og klikk på en rute, på samme måte som for radarstasjon. Velg Festning på nytt og klikk på en festning du har, for å utvide den.

| Nivå | Pris | Angripere treffer dårligere |
|---|---|---|
| 1 | 80 | 12 prosentpoeng |
| 2 | 110 | 24 prosentpoeng |
| 3 | 140 | 36 prosentpoeng |

- Vernet gjelder alle enhetene i ruten og kommer i tillegg til skog, fjell, elv og befesting. Sjansen for å treffe blir likevel aldri under 10 %.
- Festningen har styrke 3 og teller som en enhet i ruten, så det er plass til én enhet til.
- Artilleri og bombefly kan ta ett nivå per runde. Det siste nivået forsvinner først når festningen slås ut som en enhet.
- Datamotstanderne bygger festninger ved fronten, men få, og de skyter ned nivåene på dine.

## Kamp

Kampen går til én av partene er slått ut. I hver omgang treffer enten angriperen eller forsvareren. Spillet viser vinnersjansen før du angriper.

Angriperens treffsjanse starter på **50 %** og justeres slik:

| Forhold | Virkning på angriperens treffsjanse |
|---|---|
| Rang over rekrutt | +6 prosentpoeng per rang for angriperen, −6 per rang for forsvareren |
| Panser | +10 når det angriper, −10 når det forsvarer |
| Støtte fra general | +10 når angriperen har det, −10 når forsvareren har det |
| Forsvareren er befestet | −15 |
| Missilkrysser | +5 når den angriper, −5 når den forsvarer |
| Forsvareren står i skog | −7 |
| Forsvareren står i myr | +10 |
| Landenhet angriper skip i by | +20. Se [Skip i havn](#skip-i-havn) |
| Forsvareren står i fjell | −12 på høyde 1, −20 på høyde 2 |
| Landenhet angriper over en elv | −10 |
| Festning i ruten | −12 per nivå |
| Forsvareren er i by | −7, eller −16 med Bunkerteknikk |
| Forsvarsverk i byen | −8 per nivå |
| Infanteri eller panser angriper fra skip | −7 |

Treffsjansen er alltid mellom 10 og 90 %. På slette vinner panser omtrent 82 % av angrepene mot infanteri.

Infanteri og panser bruker opp bevegelsen når de angriper. Andre enheter bruker to felt og kan angripe igjen hvis de har mer bevegelse, bortsett fra bombefly og torpedobombere. Vinneren blir stående der den er.

### Innta byer

Bare **infanteri og panser** kan innta byer. Er byen forsvart, må garnisonen slås ut først. Deretter må en enhet med bevegelse igjen storme byen.

| By | Sjanse for å storme med infanteri |
|---|---|
| Nøytral | 60 % |
| Fiendtlig | 70 % |
| Fiendtlig med Bunkerteknikk | 55 % |

Panser har 10 prosentpoeng bedre sjanse, og støtte fra en general gir 10 til. Forsvarsverk kutter deretter en firedel per nivå.

Lykkes stormingen, overlever enheten, får 3 erfaringspoeng og blir garnison. Mislykkes den, går enheten tapt. En by som tas fra et annet rike, mister ett trinn størrelse, ett industritrinn, ett nivå forsvarsverk og kasernen.

### Befeste seg

Infanteri og panser kan grave seg ned med **Befest**. Det tar én hel runde. Har enheten alt gått, begynner arbeidet neste runde. Stillingen varer til enheten flytter eller angriper.

### Erfaring og rang

En seier gir 3 poeng. Å delta uten å vinne gir 1, for eksempel når artilleri skyter uten å slå ut målet, eller når en enhet overlever beskytning.

| Rang | Erfaringspoeng | Bonus i angrep og forsvar |
|---|---|---|
| Rekrutt | 0 | Ingen |
| Veteran | 5 | 6 prosentpoeng |
| Elite | 10 | 12 prosentpoeng |
| Legende | 20 | 18 prosentpoeng |

Gule merker på kartet viser rangen. Generaler har egne grader.

### Generaler

En general gir **10 prosentpoeng økt kampkraft** til alle andre enheter du har innen rekkevidde, på land, til havs og i lufta. Støtten gjelder i angrep og forsvar, ved storming, artilleriild og bombing, og for SAM-batterier. Flere generaler på samme sted gir ikke mer.

| Grad | Erfaringspoeng | Rekkevidde |
|---|---|---|
| Brigader | 0 | 2 felt |
| Generalmajor | 5 | 3 felt |
| Generalløytnant | 10 | 4 felt |
| Feltmarskalk | 20 | 5 felt |

Generalen får poeng når en enhet den støtter, er i kamp: 3 for seier, ellers 1. Er flere generaler i nærheten, får den nærmeste poengene.

Generalen kan ikke angripe eller innta byer, og gir ingen støtte om bord i et skip. I forsvar har den styrke som infanteri, og den går tapt sammen med de andre enhetene hvis ruten faller. Den teller som en av de to enhetene i ruten.

Velger du en general, eller en enhet som får støtte, viser en grønn ramme rekkevidden. Vinnersjansen spillet viser, tar bare med fiendtlige generaler du kan se.

## Artilleri

- Skyter **to salver** per runde, men bare hvis det ikke har flyttet.
- Blir aldri truffet tilbake når det skyter.
- Når **to felt**. Riflede løp gir tre, og Haubitser gir fire.
- Grunnsjansen for treff er 60 % per salve, med de samme justeringene som i vanlig kamp.
- Målet må være synlig for en av byene eller enhetene dine. La andre speide for artilleriet.
- Kan i stedet skyte på forsvarsverket i en by. Sjansen for å ødelegge ett nivå er 60 %, og øker med rangen.
- Kan også skyte ned nivåene på en festning, med samme sjanse.
- Kan ikke gå til vanlig angrep, innta byer eller treffe fly i lufta.

**Rakettbatteriet** følger de samme reglene, med disse forskjellene:

- Det sender **fire raketter** per runde og når **fem felt**, uansett forskning på artilleri.
- Hver rakett har 50 % grunnsjanse for å treffe.
- Det kan ikke skyte på forsvarsverk eller festninger, så artilleri trengs fortsatt ved beleiring.

**Jernbaneartilleriet** følger også reglene for artilleri, med disse forskjellene:

- Det når **seks felt**, uansett forskning på artilleri, og hvert treff gjør **2 i skade**.
- Det kan bare flytte langs jernbane og mellom byer jernbanen går til, og kan ikke lastes på skip.
- Det kan bare bygges i en by der det går jernbane ut fra byen.

## Fly og luftvern

Fly må være i en egen by når drivstoffet er slutt, ellers styrter de når runden avsluttes. De kan også lande på flyplass, og alle utenom bombefly og overvåkingsfly kan lande på hangarskip. Drivstoffet fylles ved landing.

**Flyplassen** har plass til fire fly. Flyene på den teller ikke mot grensen på to enheter i ruten. Den forsvarer seg som infanteri, og **ødelegges den, går flyene på den tapt**.

**Bombefly** angriper fra naboruten, én gang per runde. De kan ramme:

- enheter, radarstasjoner, flyplasser og SAM-batterier
- selve byen, så produksjonen stanser til skaden er reparert
- forsvarsverk i en by, ett nivå per treff
- kasernen i en by, som går tapt ved ett treff
- nivåene på en festning, ett per treff

Sjansen for å treffe by, forsvarsverk, kaserne eller festningsnivå er 60 %, og øker med rangen. Garnisonen skyter tilbake. Når bombeflyet angriper, har det bare halv risiko for å bli truffet. Mot jagerfly gjelder vanlige regler begge veier.

**Byskade:** Hvert treff på en by koster 20 produksjonspoeng å reparere, opp til 60. Byen reparerer seg selv før den gjør noe annet, så produksjon, forskning og vekst står så lenge. En by som produserer 8 poeng, mister altså to og en halv runde per treff. Branner og røyk på kartet viser at en by er skadet. Industrien går ikke lenger tapt av bomber.

**Jetjageren** er raskere og sterkere enn jagerflyet og avskjærer innen ni felt.

**Jagerbomberen** kan bombe det samme som bombeflyet, men også angripe fly i lufta. Den forsvarer seg som et jagerfly, så avskjæring gir ingen fordel mot den. Den har ett angrep per runde.

**Avskjæring:** Jagerfly og jetjagere i en by, på flyplass eller på hangarskip kan settes til å avskjære med `J`. Da rykker de ut av seg selv mot fiendtlige fly, én gang per runde, også når flyene bare passerer. Jagerfly rekker seks felt og jetjagere ni.

- Du må kunne se flyet, så radarstasjoner gjør forsvaret bedre.
- Kampen går til ett av flyene er skutt ned. Flyet på vakt har 20 prosentpoeng bedre treffsjanse mot bombefly, torpedobombere og overvåkingsfly. Uten erfaring og generaler stanser det 78 % av bombeflyene og halvparten av jagerflyene.
- Etterpå er det tilbake på basen. Ordren gjelder til du flytter flyet.
- Flere jagerfly rykker ut etter hverandre hvis det første blir skutt ned.

**Torpedobombere** angriper skip til havs fra naboruten, én gang per runde. Hvert treff gir 6 i skade, så ett treff senker en destroyer og to senker et slagskip. Når flyet angriper, har det halv risiko for å bli truffet. Uten erfaring og generaler er sjansen for å vinne omtrent 89 % mot destroyer og ubåt, 74 % mot hangarskip og 44 % mot slagskip. Flyet kan ikke angripe noe på land, i byer eller i luften, og må finne en ubåt før det kan angripe den.

**Overvåkingsfly** ser seks felt og er ubevæpnet. Drivstoffet regnes i runder: Flyet kan være i luften i inntil fem runder på rad, uansett hvor langt det flyr. Det må ha landet i en egen by eller på en flyplass før den femte runden avsluttes, ellers styrter det. Etter landing er det klart for fem nye runder. Setter du flyet på vakt, får du beskjed når det må snu for å rekke hjem. Synsfeltet vises med gul ramme når flyet er valgt.

**SAM-batterier** skyter av seg selv på fiendtlige fly som flyr eller angriper innen tre felt. De har tre skudd per runde og treffer med 50 % sjanse. Rangen til batteriet og flyet justerer sjansen. Hvert treff gir én skade. Kjente fiendtlige batterier får en rød ramme på kartet når du har valgt et fly.

## Sjøen

For å frakte tropper bygger du et transportskip i en havneby og trykker **Last om bord**. Befestede enheter blir igjen som garnison. Landenheter kan også gå rett om bord fra kysten.

Fra skipet går enhetene i land på en naborute. Både ombordstigning fra kysten og landgang bruker opp bevegelsen. Et skip som går inn i en havneby, losser alt. Går et skip tapt, går lasten med.

Ubåter er usynlige til en fiende er på naboruten, eller en destroyer eller missilkrysser er innen to felt. I byer er de synlige. Det samme gjelder atomubåter, som i tillegg kan sende to missiler per runde mot mål på land og sjø inntil fem felt unna, etter samme regler som [missilkrysseren](#missilkrysser).

### Kystbatteri

Kystbatteriet settes ut på kartet som en radarstasjon, og skyter av seg selv på fiendtlige skip som seiler eller angriper innen fire felt. Det har to skudd per runde. Hvert treffer med 60 % sjanse og gjør 3 i skade, så ett treff senker et transportskip med alt om bord. Batteriet skyter bare på skip du kan se, og ikke på skip i havn. Kjente fiendtlige batterier får en rød ramme på kartet når du har valgt et skip.

### Skip i havn

Skip som ligger i en by, er svært sårbare når **landenheter** angriper byen:

- Angriperen treffer 20 prosentpoeng bedre.
- Hvert treff gir tre ganger så mye skade.
- Skipet gjør bare 1 i skade tilbake.

Panser slår dermed oftest ut selv et slagskip i havn. Hold en garnison i byen, eller legg skipene til havs når fienden nærmer seg over land. Angrep fra skip og fly påvirkes ikke.

### Missilkrysser

Missilkrysseren er sterkere enn slagskipet og koster 240 poeng mot 140. Den har fire oppgaver:

- **Missiler:** Én gang per runde sender den to missiler mot et synlig mål på land eller til havs, inntil fire felt unna. Grunnsjansen for treff er 60 % per missil, og hvert treff gir 2 i skade. Krysseren blir ikke truffet tilbake. Det koster to felt bevegelse, og den kan flytte seg både før og etter. Klikk på målet eller trykk `S`.
- **Vanlig angrep** på naboruten, som slagskipet. Det kan gjøres i samme runde som missilene, hvis den har bevegelse igjen.
- **Luftvern:** Den skyter på fiendtlige fly innen tre felt, med tre skudd per runde, på samme måte som et SAM-batteri.
- **Ubåtjakt:** Den oppdager ubåter på to felt, som en destroyer.

Missilene kan ikke treffe fly i lufta, og ikke ødelegge forsvarsverk eller festningsnivåer.

## Miner

Miner krever Minekrig. **Pionerer** legger dem på land, og **minefartøy** legger dem til havs. Begge har med fire miner og fyller opp ved rundestart i en egen by. Minefartøyet trenger en havneby.

- Velg *Legg mine* (`K`) i ruten enheten står på. Det tar resten av runden. Det er plass til én mine i hver rute, og ingen i byer.
- Fienden ser ikke minen. Går en fiendtlig enhet inn i ruten, går den av med **60 %** sjanse.
- En mine som går av, gjør **1 i skade på land** og **3 til havs**, stanser enheten for runden og er brukt opp. Et transportskip går tapt med lasten.
- En mine som ikke går av, blir liggende, men er oppdaget av dem som passerte.
- Egne enheter og fly går trygt.

Pionerer og minefartøy ser skjulte miner innen **to felt**. Fra naboruten kan de rydde en kjent mine med *Rydd mine* (`R`). Det lykkes alltid, men tar resten av runden. Veivalget går utenom kjente miner der omveien er rimelig, og marsjordrer stanser foran dem.

## Atomvåpen og satellitter

Alt dette hører til fase 4, Atomalder.

**Satellitter** krever Satellitter i forskningen og bygges i en by for 150 poeng. Hver satellitt ser alt i et bånd på 12 felt fra nord til sør. Båndet flytter seg sju felt østover hver runde og begynner på nytt fra vest. Satellitten virker i 30 runder, og du kan ha to om gangen. Ubåter og infiltratører er fortsatt skjult. Stiplede linjer på kartet viser båndet.

**Atommissiler** skytes opp fra en missilsilo, som plasseres på kartet som en radarstasjon.

1. Velg siloen og trykk *Velg mål* (`S`).
2. Klikk på en utforsket rute, minst tre felt fra siloen. Panelet viser hva som blir rammet.
3. Trykk *Skyt opp*, eller klikk på ruten igjen.

Missilet treffer når runden kommer tilbake til den som skjøt. Alle rikene blir varslet, og kartet viser målet, så alle rekker å flytte seg unna i én runde.

- Alle enheter i ruten går tapt. Enheter på naborutene tar **4 i skade**. Det gjelder også dine egne.
- En by i området mister to størrelser, all industri, forsvarsverk og kaserne, og må reparere for 120 poeng. Den bytter ikke eier.
- Siloen er brukt opp etterpå. Den kan ødelegges eller saboteres før den skyter.

**Missilforsvar** prøver å stanse hvert fiendtlige atommissil som skal treffe innen fem felt fra batteriet. Hvert batteri lykkes i 70 % av tilfellene, så to batterier stanser omtrent 91 %.

## Infiltratører

Infiltratøren er usynlig for alle andre enn fiendens egne infiltratører, som ser den når den er innen synsfeltet deres. Den krever verken forskning eller kaserne. Den avdekker kartet på tre felt og kan bruke **Utforsk**.

**Sabotasje:** Fra naboruten kan den angripe én fiendtlig installasjon per runde. Klikk på målet eller trykk `S`. Resten av bevegelsen går med.

- Radarstasjoner, SAM-batterier og flyplasser ødelegges. Fly som står på flyplassen, går tapt.
- Festninger mister ett nivå, og ødelegges på nivå 1.
- Andre enheter i ruten blir ikke rammet.
- Byer kan ikke saboteres.

**Å bli oppdaget:** Infiltratøren kan bli avslørt når den saboterer, og når den står innen to felt fra en fiendtlig enhet eller by ved slutten av runden din. Blir den avslørt, kan fienden se og angripe den til neste runde begynner. Den er trygg i egne byer og om bord i skip.

Begge sjansene øker med erfaringen:

| Rang | Forbli skjult | Lykkes med sabotasje |
|---|---|---|
| Rekrutt | 50 % | 35 % |
| Veteran | 65 % | 50 % |
| Elite | 80 % | 65 % |
| Legende | 95 % | 80 % |

Vellykket sabotasje gir 3 erfaringspoeng, og et mislykket forsøk gir 1. Den får også 1 poeng for hver runde den holder seg skjult nær fienden.

- Går en fiende inn i ruten uten å vite om infiltratøren, prøver den å trekke seg til en ledig naborute. Mislykkes det, blir den avslørt og angrepet. For fly, veibygging og nye stasjoner viker den alltid hvis det er plass.
- Infiltratører kan angripe andre infiltratører, men ingen andre enheter. De kan ikke innta byer eller sikre forekomster.
- Lykkes sabotasjen uten at infiltratøren blir sett, får offeret ikke vite hvem som sto bak.
- Datamotstanderne bruker også infiltratører, bortsett fra på lett.

## Forskning

Du forsker på én teknologi om gangen. Hver runde får du:

- 1 poeng for hver by
- 2 poeng for hvert observatorium
- halve produksjonen, rundet ned, fra hver by som er satt til forskning

### Faser

Teknologiene er delt i fire faser. Den neste åpnes når du kan nok teknologier fra den forrige. Motstanderne følger de samme fasene.

| Fase | Åpnes med |
|---|---|
| 1. Mobilisering | Fra starten |
| 2. Industrikrig | 3 teknologier fra fase 1 |
| 3. Jet og missil | 4 teknologier fra fase 2 |
| 4. Atomalder | 3 teknologier fra fase 3 |

Fase 2 kommer vanligvis rundt runde 20, fase 3 rundt runde 50 og fase 4 mellom runde 60 og 100.

### Velge faser

På startskjermen velger du hvilke av de fire fasene spillet skal inneholde. Minst én må være med.

- Teknologi og enheter fra faser du slår av, finnes ikke i spillet, heller ikke for motstanderne. Uran finnes bare når fase 4 er med.
- Spillet starter i den første fasen du har valgt, og går rett til den neste som er med.
- Krever en teknologi noe fra en fase som er slått av, gjelder kravene til den teknologien i stedet.
- Enheter uten krav til forskning er alltid med. Det samme er jern, olje og observatorier.
- Valget følger spillet og kan ikke endres underveis.

| Fase | Teknologi | Poeng | Krever | Gir |
|---|---|---|---|---|
| 1 | Flyvning | 25 | | Jagerfly og flyplasser |
| 1 | Stålskrog | 25 | | Destroyere |
| 1 | Bunkerteknikk | 30 | | Alle byene dine blir vanskeligere å innta |
| 1 | Riflede løp | 35 | | Artilleri skyter tre felt |
| 1 | Fjernoptikk | 40 | Flyvning | Enheter og byer ser ett felt lenger |
| 2 | Langdistansefly | 55 | Flyvning | Overvåkingsfly |
| 2 | Dykkerteknikk | 60 | Stålskrog | Ubåter |
| 2 | Minekrig | 60 | Bunkerteknikk | Pionerer og minefartøy |
| 2 | Bombefly | 70 | Flyvning | Bombefly |
| 2 | Flytorpedoer | 70 | Flyvning og Stålskrog | Torpedobombere |
| 2 | Masseproduksjon | 80 | Stålskrog | 25 % mer produksjon i alle byer |
| 2 | Motorisering | 90 | Masseproduksjon | Infanteri går tre felt, panser og generaler seks |
| 2 | Hangarskip | 90 | Flyvning og Stålskrog | Hangarskip |
| 2 | Haubitser | 90 | Riflede løp | Artilleri skyter fire felt |
| 2 | Skipskanoner | 110 | Masseproduksjon | Slagskip |
| 2 | Jernbaneartilleri | 110 | Haubitser | Jernbaneartilleri |
| 3 | Luftvernraketter | 90 | Flyvning | SAM-batterier |
| 3 | Kystmissiler | 80 | Luftvernraketter | Kystbatterier |
| 3 | Rakettartilleri | 100 | Haubitser | Rakettbatterier |
| 3 | Jetmotorer | 110 | Flyvning og Masseproduksjon | Jetjagere |
| 3 | Jagerbombere | 120 | Jetmotorer og Bombefly | Jagerbombere |
| 3 | Styrte missiler | 160 | Masseproduksjon og Luftvernraketter | Missilkryssere |
| 4 | Missilforsvar | 100 | Luftvernraketter | Missilforsvar |
| 4 | Satellitter | 100 | Rakettartilleri | Satellitter |
| 4 | Kjernefysikk | 110 | Masseproduksjon og Dykkerteknikk | 10 % mer produksjon for hver uranforekomst, og atomubåter |
| 4 | Atommissiler | 160 | Kjernefysikk og Satellitter | Missilsiloer |

## Forekomster

Forekomster ligger spredt på land. Du sikrer dem ved å gå over dem med infanteri eller panser, og beholder dem til en annen tar dem.

| Forekomst | Virkning for hver du eier |
|---|---|
| Jern | 6 % mer produksjon i alle byer |
| Olje | 15 % mer produksjon når byen bygger skip eller fly |
| Observatorium | 2 forskningspoeng per runde |
| Uran | 10 % mer produksjon i alle byer når du kan Kjernefysikk |

### Forsyning

Jern, olje og uran er også nødvendige for de beste enhetene. **Hver forekomst forsyner tre enheter, men uran bare to.**

| Trenger | Enheter |
|---|---|
| Jern | Ubåt, hangarskip, slagskip, jernbaneartilleri, rakettbatteri, kystbatteri og missilforsvar |
| Olje | Bombefly, torpedobomber, overvåkingsfly og jetjager |
| Jern og olje | SAM-batteri, missilkrysser og jagerbomber |
| Uran | Atomubåt og missilsilo |

- Øverst i vinduet står det hvor mange enheter som bruker forsyningen, og hvor mange den rekker til. Det som er under bygging, regnes med.
- Er forsyningen brukt opp, kan du ikke bygge flere. Byen viser hva som mangler.
- Mister du en forekomst, får de eldste enhetene forsyning først. De som ikke får, kan fortsatt kjempe, men blir ikke reparert.
- En by som er ferdig med en enhet uten forsyning, venter til forekomsten er på plass eller du velger noe annet.
- Hver hovedstad har minst én jernforekomst og én oljeforekomst innen seks felt på samme landmasse.
- Uran er sjeldent: det finnes én forekomst på landmassen til hver hovedstad, vanligvis 4–11 felt unna, og én til et tilfeldig sted.

## Motstanderne

Gulriket, Purpurligaen og Den hvite pakt følger de samme reglene for bevegelse og kamp som deg og ser ikke gjennom krigståka. De kjemper også mot hverandre.

| Motstand | Produksjon i byene deres | Andre fordeler | Spillestil |
|---|---|---|---|
| Lett | 75 % | Ingen | Enkel |
| Normal | 100 % | Ingen | Full |
| Hard | 130 % | Ingen | Full |
| Brutal | 170 % | 50 % raskere forskning. Starter med to infanterienheter og en panser ekstra | Full |

Med full spillestil samler motstanderne tropper før de angriper, henter jern og olje de mangler, bomber byer og setter jagerfly til å avskjære, velger mål etter hva angrepet er verdt og sjansen for å lykkes, trekker skadde enheter tilbake for reparasjon, vokter utsatte byer og seiler skip ut av havner som er truet fra land. I fase 4 setter de ut missilforsvar ved de største byene, skyter atommissiler mot verdifulle byer og trekker enheter unna når et missil er på vei.

## Tips

- Bruk de første enhetene på nærliggende nøytrale byer. Tidlig vekst betyr mest.
- Sikre jern og olje før fase 2. Uten dem får du verken slagskip eller bombefly.
- Sikre uranet på landmassen din før fase 4, og sett missilforsvar ved hovedstaden.
- Bygg industri i trygge byer og forsvarsverk i dem som ligger ved fronten.
- Ta ned forsvarsverket før du stormer. Artilleri sammen med en enhet som speider, er en trygg start.
- Ikke samle for mye i en utsatt by. Faller den sterkeste forsvareren, går alt tapt.
- Hold en general bak fronten, i en rute med en sterk forsvarer.
- La erfarne enheter reparere seg i en by i stedet for å ofre dem.

## Teknisk

### Filer

Prosjektet ligger rett i denne mappen.

| Fil | Innhold |
|---|---|
| `start.cmd` | Starter spillet eller testene |
| `spill.gd`, `spill.tscn` | Styring, rundegang, lagring og oppsett av vinduet |
| `motor.gd` | Regler og spilltilstand, uten kode for skjerm eller mus. Tallene for balanse står øverst |
| `ki.gd` | Datamotstanderne |
| `figurer.gd` | Henter figurene fra bildetavlene |
| `lyd.gd` | Spiller lydeffekter og musikk, og husker lydvalgene |
| `modell/` | Enhetstype, enhet, by og spiller |
| `skjerm/kart.gd`, `*.gdshader` | Kartet, med terreng og tåke som shadere |
| `skjerm/fjell.gd` | Slår sammen fjell og tegner dem som massiver |
| `skjerm/elv.gd` og `skjerm/elv.gdshader` | Legger elvene som buktende bånd og gir dem utseende |
| `skjerm/vei.gd` og `skjerm/vei.gdshader` | Legger vei, jernbane og bruer som myke kurver og gir dem utseende |
| `skjerm/minikart.gd` | Minikartet |
| `skjerm/panel.gd` | Panelet til høyre |
| `skjerm/dialog.gd` | Startskjerm, kamprapport, forskning, rikene, hjelp og slutt |
| `skjerm/stil.gd`, `kantboks.gd` | Farger, skrifter og knapper |
| `grafikk/` | Ferdige bilder av figurer, skog og fjell, samt tittelbilde og ikon |
| `grafikkverktoy/` | Eget lite Godot-prosjekt med 3D-modellene som bildene er laget av |
| `lyd/` | Ferdige lydeffekter og musikk |
| `lydverktoy/` | Koden lydene og musikken er laget med |
| `test/` | Regeltest og fasitpartier |

Skriftene er Barlow Condensed og Atkinson Hyperlegible hvis de er installert, ellers Bahnschrift og Verdana.

### Endre balansen

Nesten alle tallene i dette dokumentet står øverst i `motor.gd`:

| Konstant | Styrer |
|---|---|
| `TYPES` | Enheter: pris, styrke, skade, fart og synsfelt |
| `TECHS` | Teknologier, priser og krav |
| `ERAS`, `SUPPLY`, `NEAR` | Faser, og jern og olje som forsyning |
| `RANKS`, `RANK_HIT` | Grenser og bonus for rang |
| `DUG`, `GUN` | Befesting og artilleriets treffsjanse |
| `HILL_HIT`, `HIGH_MV` | Fjell |
| `RIVER_HIT`, `RIVER_MV` | Elver |
| `BOG_HIT`, `BOG` | Myr: ulempen i forsvar og hvor mye det er av den |
| `PORT` | Skip i havn når landenheter angriper |
| `ROAD`, `ROAD_MV`, `RAIL`, `RAIL_MV` | Vei og jernbane |
| `INDUSTRY`, `IND_GAIN` | Industri |
| `WALL`, `WALL_HIT`, `WALL_STORM` | Forsvarsverk |
| `FORTRESS`, `FORTRESS_HIT` | Festninger. Prisen på nivå 1 står også i `TYPES` |
| `BARRACKS`, `DRILL` | Kaserne |
| `GENERAL`, `GRADES` | Generaler |
| `SPY` | Infiltratører: skjuling, sabotasje og virkningen av rang |
| `SHELL`, `GROW`, `CITY_MAX` | Byskade og byvekst |
| `SCRAMBLE` | Avskjæring med jagerfly |
| `COAST` | Kystbatterier |
| `NUKE`, `ABM`, `SAT`, `URAN`, `SUPPLY_URAN` | Atommissiler, missilforsvar, satellitter og uran |
| `MINE`, `AVOID` | Miner, og hvor lang omvei veivalget tar utenom dem |
| `SAM`, `SITE`, `BOMB_HIT`, `BOMB_RISK` | Luftvern, stasjoner og bombing |
| `SIZES`, `DIFF`, `BRUTAL`, `WIN_SHARE` | Kartstørrelser, vanskelighetsgrad og seierskrav |

Hjelpeteksten i spillet henter de fleste tallene derfra. Denne filen må oppdateres for hånd.

### Endre grafikken

Enheter, byer, skog og fjell er bygget som 3D-modeller i kode og tatt bilde av på forhånd. Spillet selv viser bare de ferdige bildene. Hav, slette, elver og veier tegnes av spillet.

| Fil i `grafikkverktoy/` | Innhold |
|---|---|
| `modeller.gd` | Modellene, én funksjon per figur |
| `bygg.gd` | Byggeklosser og materialer |
| `lag.gd` | Lys, kamera, fjellformer og lagring av bildene |

Lag bildene på nytt etter en endring. Det tar under ett minutt og krever et skjermkort med støtte for Vulkan eller Direct3D 12:

```powershell
godot --path grafikkverktoy --rendering-method forward_plus -- enheter skog fjell plakat
```

Kjør bare de delene du har endret, for eksempel `enheter`. Er ikke `godot` tilgjengelig som kommando, bruker du hele stien til programmet.

### Endre lyden

Alle lyder og all musikk regnes ut av kode. Det er ikke brukt opptak eller lyd fra andre, så det følger ingen lisenser med.

| Fil i `lydverktoy/` | Innhold |
|---|---|
| `Lyd.cs` | Byggeklosser: smell, filtre, romklang og lagring |
| `Effekter.cs` | Lydeffektene, én funksjon per lyd |
| `Musikk.cs` | Instrumentene, og marsjen og fanfarene som noter |
| `Lag.cs`, `lag.ps1` | Lager filene og pakker musikken som MP3 |

Lag lydene på nytt etter en endring. Det tar under et halvt minutt og krever bare Windows. Skriv navnet på en lyd for å lage bare den, for eksempel `kanon`:

```powershell
powershell -ExecutionPolicy Bypass -File lydverktoy\lag.ps1
```

Start så spillet én gang fra Godot, eller kjør `.\start.cmd --headless --import`, så de nye filene tas i bruk.

### Test

Regeltesten kontrollerer reglene i oppstilte situasjoner og spiller så partier der bare datamotstandere deltar. Tallene er første og siste frø, kart og høyeste antall runder:

```powershell
.\start.cmd --headless res://test/regler.tscn -- 1 3 liten 200
```

Fasittesten spiller 16 partier på nytt og sammenligner tilstanden etter hvert trekk med fasiten i `test/spor.txt`. Den viser om en endring påvirker grunnreglene eller motstanderne uten at det var meningen. Tallene er første parti og antall:

```powershell
.\start.cmd --headless res://test/spor.tscn -- res://test/spor.txt 1 6
```

Fasiten er laget med den første utgaven av spillet, før blant annet fjellhøyder, elver, myr, jernbane, festninger, missilkryssere, infiltratører, faser, forsyning, avskjæring, byskade, byer over størrelse 3, jetfly, rakettbatterier, kystbatterier, miner, jernbaneartilleri og atomvåpen. Testen slår derfor av disse og bruker den enkle spillestilen. Endrer du grunnreglene med vilje, vil den vise avvik. Det finnes ikke noe verktøy for å lage en ny fasit.

### Lage en egen .exe

Da må eksportmalene til Godot 4.8 installeres først: **Redigeringsprogram → Håndter eksportmaler**. Velg deretter **Prosjekt → Eksporter → Windows Desktop**. Eksport er ikke prøvd ennå.
