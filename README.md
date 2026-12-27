# Emperor

Emperor er et turbasert 4X-strategispill for nettleseren, inspirert av det klassiske *Empire* fra 80-tallet. Du starter med én by, to infanterienheter og et mørkt kart. Utforsk, innta byer, bygg opp riket og beseire inntil tre datastyrte motstandere.

Spillet er skrevet i ren HTML og JavaScript, uten rammeverk, byggesteg eller installasjon. All tekst i spillet er på norsk.

Spillet finnes også som [Godot-prosjekt](godot/README.md), med de samme reglene. Resten av denne filen beskriver reglene og nettversjonen.

## Innhold

- [Kom i gang](#kom-i-gang)
- [Mål](#mål)
- [Slik går en runde](#slik-går-en-runde)
- [Styring](#styring)
- [Kart og bevegelse](#kart-og-bevegelse)
- [Byer og produksjon](#byer-og-produksjon)
- [Enheter](#enheter)
- [Kamp](#kamp)
- [Artilleri](#artilleri)
- [Fly og luftvern](#fly-og-luftvern)
- [Sjøen](#sjøen)
- [Forskning](#forskning)
- [Forekomster](#forekomster)
- [Motstanderne](#motstanderne)
- [Tips](#tips)
- [Teknisk](#teknisk)

## Kom i gang

Åpne `index.html` i en moderne nettleser. Et dobbeltklikk holder.

På startskjermen velger du:

| Valg | Alternativer |
|---|---|
| Verden | Liten (40 × 28 ruter), middels (56 × 36) eller stor (72 × 46) |
| Motstandere | 1, 2 eller 3 |
| Motstand | Lett, normal eller hard |

Kartet lages tilfeldig hver gang. En liten verden har rundt 17 byer, en middels rundt 31 og en stor rundt 50.

Spillet lagres automatisk i nettleseren ved starten av hver runde, og ved enkelte valg underveis. Det finnes én lagringsplass, så et nytt spill erstatter det gamle. Lagringen følger nettleseren og adressen du åpnet spillet fra, og forsvinner hvis du sletter nettleserdata.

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
| `S` | Skyt på beste mål (artilleri) |
| `O` | Hopp over denne runden |
| `L` | Last om bord |
| `C` | Sentrer kartet på valgt enhet eller by |
| `F` | Fullskjerm av og på |
| `Esc` | Avbryt valg, eller vis oversikten |
| `Enter` | Avslutt runde |

## Kart og bevegelse

Kartet er mørkt til du har utforsket det. Områder du har sett før, men ikke ser nå, vises uten fiendens enheter.

Enheter kan gå i åtte retninger. Avstander telles likt rett fram og på skrå.

| Terreng | Bevegelse for landenheter | Fordel for forsvareren |
|---|---|---|
| Slette | 1 | Ingen |
| Skog | Hele bevegelsen, halve for panser og generaler | 7 prosentpoeng |
| Fjell | Hele bevegelsen, halve for panser og generaler | 12 prosentpoeng |
| By | 1 | 7 prosentpoeng, 16 med Bunkerteknikk |
| Vei | ½ per steg mellom to ruter med vei | Som terrenget under |

Panser og generaler kommer altså to skog- eller fjellruter per runde, mens infanteri og artilleri kommer én. En enhet kan alltid gå inn i en rute så lenge den har noe bevegelse igjen.

### Flere enheter i samme rute

Utenfor byer er det plass til høyst **to enheter** i hver rute. Last om bord i skip teller ikke. I byer er det ingen grense.

Den sterkeste enheten forsvarer ruten. **Taper den, går alle enhetene i ruten tapt.** Det gjelder også i byer og når artilleri skyter.

### Synsfelt

Byer og de fleste enheter ser to felt. Patruljebåt, jagerfly og SAM-batteri ser tre, og radarstasjon ser fire. Fjernoptikk gir ett felt til, og to for radarstasjonen.

## Byer og produksjon

En by produserer hver runde **3 + størrelsen** i poeng, der størrelsen er 1–3. Hovedstaden starter på 3 og nøytrale byer på 1 eller 2. Byene du eier, vokser ett trinn hver 25. runde til de når 3.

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
| Fjell | 16 |

Veien bygges rute for rute, og byen går deretter tilbake til det den bygde før. Byggingen stopper så lenge en fiende står på neste rute. Fiender kan også bruke veiene dine.

### Radarstasjon, flyplass og SAM-batteri

Disse bygges i byen, men settes ut på en rute du velger, inntil åtte felt unna på samme landmasse. De kan ikke flyttes, forsvarer seg som infanteri og teller som en enhet i ruten.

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
| Radarstasjon | 40 | 2 | 1 | 0 | | Ser fire felt |
| Flyplass | 50 | 2 | 1 | 0 | Flyvning | Plass til fire jagerfly og bombefly |
| SAM-batteri | 60 | 2 | 1 | 0 | Luftvernraketter | Skyter på fly innen tre felt |

### Luft

| Enhet | Pris | Styrke | Skade | Fart | Krever | Merknad |
|---|---|---|---|---|---|---|
| Jagerfly | 40 | 2 | 1 | 10 | Flyvning | Drivstoff til 20 felt |
| Bombefly | 70 | 2 | 1 | 8 | Bombefly | Drivstoff til 20 felt, kan ikke lande på hangarskip |

### Sjø

| Enhet | Pris | Styrke | Skade | Fart | Krever | Merknad |
|---|---|---|---|---|---|---|
| Patruljebåt | 30 | 2 | 1 | 6 | | Rask speider, angriper bare til havs |
| Transport | 50 | 3 | 1 | 4 | | Frakter seks landenheter, kan ikke angripe |
| Destroyer | 60 | 5 | 1 | 5 | Stålskrog | Oppdager ubåter på to felt, kan angripe land |
| Ubåt | 60 | 3 | 3 | 4 | Dykkerteknikk | Skjult til fienden er nær, angriper bare skip til havs |
| Hangarskip | 100 | 8 | 1 | 4 | Hangarskip | Frakter seks jagerfly, angriper bare til havs |
| Slagskip | 140 | 12 | 2 | 4 | Skipskanoner | Kan bombardere enheter på land |

### Reparasjon

En skadd enhet får tilbake to styrke per runde i en by. Andre steder får den tilbake én, hvis den ikke brukte noe av bevegelsen sin runden før.

## Kamp

Kampen går til én av partene er slått ut. I hver omgang treffer enten angriperen eller forsvareren. Spillet viser vinnersjansen før du angriper.

Angriperens treffsjanse starter på **50 %** og justeres slik:

| Forhold | Virkning på angriperens treffsjanse |
|---|---|
| Rang over rekrutt | +6 prosentpoeng per rang for angriperen, −6 per rang for forsvareren |
| Panser | +10 når det angriper, −10 når det forsvarer |
| Støtte fra general | +10 når angriperen har det, −10 når forsvareren har det |
| Forsvareren er befestet | −15 |
| Forsvareren står i skog | −7 |
| Forsvareren står i fjell | −12 |
| Forsvareren er i by | −7, eller −16 med Bunkerteknikk |
| Forsvarsverk i byen | −8 per nivå |
| Infanteri eller panser angriper fra skip | −7 |

Treffsjansen er alltid mellom 10 og 90 %. På slette vinner panser omtrent 82 % av angrepene mot infanteri.

Infanteri og panser bruker opp bevegelsen når de angriper. Andre enheter bruker to felt og kan angripe igjen hvis de har mer bevegelse, bortsett fra bombefly. Vinneren blir stående der den er.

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
- Kan ikke gå til vanlig angrep, innta byer eller treffe fly i lufta.

## Fly og luftvern

Fly må være i en egen by når drivstoffet er slutt, ellers styrter de når runden avsluttes. De kan også lande på flyplass, og jagerfly kan lande på hangarskip. Drivstoffet fylles ved landing.

**Flyplassen** har plass til fire fly. Flyene på den teller ikke mot grensen på to enheter i ruten. Den forsvarer seg som infanteri, og **ødelegges den, går flyene på den tapt**.

**Bombefly** angriper fra naboruten, én gang per runde. De kan ramme:

- enheter, radarstasjoner, flyplasser og SAM-batterier
- industri i en by, ett trinn per treff
- forsvarsverk i en by, ett nivå per treff
- kasernen i en by, som går tapt ved ett treff

Sjansen for å treffe industri, forsvarsverk eller kaserne er 60 %, og øker med rangen. Garnisonen skyter tilbake. Når bombeflyet angriper, har det bare halv risiko for å bli truffet. Mot jagerfly gjelder vanlige regler begge veier.

**SAM-batterier** skyter av seg selv på fiendtlige fly som flyr eller angriper innen tre felt. De har tre skudd per runde og treffer med 50 % sjanse. Rangen til batteriet og flyet justerer sjansen. Hvert treff gir én skade. Kjente fiendtlige batterier får en rød ramme på kartet når du har valgt et fly.

## Sjøen

For å frakte tropper bygger du et transportskip i en havneby og trykker **Last om bord**. Befestede enheter blir igjen som garnison. Landenheter kan også gå rett om bord fra kysten.

Fra skipet går enhetene i land på en naborute. Både ombordstigning fra kysten og landgang bruker opp bevegelsen. Et skip som går inn i en havneby, losser alt. Går et skip tapt, går lasten med.

Ubåter er usynlige til en fiende er på naboruten, eller en destroyer er innen to felt. I byer er de synlige.

## Forskning

Du forsker på én teknologi om gangen. Hver runde får du:

- 1 poeng for hver by
- 2 poeng for hvert observatorium
- halve produksjonen, rundet ned, fra hver by som er satt til forskning

| Teknologi | Poeng | Krever | Gir |
|---|---|---|---|
| Flyvning | 45 | | Jagerfly og flyplasser |
| Stålskrog | 45 | | Destroyere |
| Bunkerteknikk | 60 | | Alle byene dine blir vanskeligere å innta |
| Riflede løp | 80 | | Artilleri skyter tre felt |
| Dykkerteknikk | 95 | Stålskrog | Ubåter |
| Fjernoptikk | 95 | Flyvning | Enheter og byer ser ett felt lenger |
| Luftvernraketter | 100 | Flyvning | SAM-batterier |
| Bombefly | 110 | Flyvning | Bombefly |
| Masseproduksjon | 130 | Stålskrog | 25 % mer produksjon i alle byer |
| Hangarskip | 150 | Flyvning og Stålskrog | Hangarskip |
| Motorisering | 150 | Masseproduksjon | Infanteri går tre felt, panser og generaler seks |
| Haubitser | 160 | Riflede løp | Artilleri skyter fire felt |
| Skipskanoner | 180 | Masseproduksjon | Slagskip |

## Forekomster

Forekomster ligger spredt på land. Du sikrer dem ved å gå over dem med infanteri eller panser, og beholder dem til en annen tar dem.

| Forekomst | Virkning for hver du eier |
|---|---|
| Jern | 6 % mer produksjon i alle byer |
| Olje | 15 % mer produksjon når byen bygger skip eller fly |
| Observatorium | 2 forskningspoeng per runde |

## Motstanderne

Gulriket, Purpurligaen og Den hvite pakt følger de samme reglene som deg og ser ikke gjennom krigståka. De kjemper også mot hverandre.

Vanskelighetsgraden endrer bare hvor mye byene deres produserer: 75 % på lett, 100 % på normal og 130 % på hard.

## Tips

- Bruk de første enhetene på nærliggende nøytrale byer. Tidlig vekst betyr mest.
- Bygg industri i trygge byer og forsvarsverk i dem som ligger ved fronten.
- Ta ned forsvarsverket før du stormer. Artilleri sammen med en enhet som speider, er en trygg start.
- Ikke samle for mye i en utsatt by. Faller den sterkeste forsvareren, går alt tapt.
- Hold en general bak fronten, i en rute med en sterk forsvarer.
- La erfarne enheter reparere seg i en by i stedet for å ofre dem.

## Teknisk

### Filer

| Fil | Innhold |
|---|---|
| `index.html` | Siden, stilene og startskjermen |
| `motor.js` | Regler og spilltilstand, uten kode for skjerm eller mus |
| `ki.js` | Datamotstanderne |
| `skjerm.js` | Tegning av kart, enheter og ikoner som vektorgrafikk, i skjermens egen oppløsning |
| `spill.js` | Styring, paneler, dialoger og lagring |
| `test.html` | Regeltest og prøvepartier der bare datamotstandere spiller |
| `godot/` | Godot-utgaven, med egen README |
| `.claude/` | Liten lokal testserver og oppsettet for den |

Skriptene lastes i rekkefølgen `motor.js`, `ki.js`, `skjerm.js`, `spill.js`. De tre første gir de globale objektene `Motor`, `KI` og `Skjerm`.

Skriftene hentes fra Google Fonts. Uten nett bruker spillet skrifter som finnes på maskinen, og alt annet virker som før.

### Endre balansen

Nesten alle tallene i dette dokumentet står øverst i `motor.js`:

| Konstant | Styrer |
|---|---|
| `TYPES` | Enheter: pris, styrke, skade, fart og synsfelt |
| `TECHS` | Teknologier, priser og krav |
| `RANKS`, `RANK_HIT` | Grenser og bonus for rang |
| `DUG`, `GUN` | Befesting og artilleriets treffsjanse |
| `INDUSTRY`, `IND_GAIN` | Industri |
| `WALL`, `WALL_HIT`, `WALL_STORM` | Forsvarsverk |
| `BARRACKS`, `DRILL` | Kaserne |
| `GENERAL`, `GRADES` | Generaler |
| `ROAD`, `ROAD_MV` | Vei |
| `SAM`, `SITE`, `BOMB_HIT`, `BOMB_RISK` | Luftvern, stasjoner og bombing |
| `SIZES`, `DIFF`, `WIN_SHARE` | Kartstørrelser, vanskelighetsgrad og seierskrav |

Hjelpeteksten i spillet henter de fleste tallene derfra. Denne filen må oppdateres for hånd.

### Test

Åpne `test.html` i nettleseren. Siden kontrollerer først reglene i oppstilte situasjoner. Deretter spiller den seks partier mellom datamotstandere og kontrollerer tilstanden etter hvert trekk. Feil vises med `FEIL`.

Du kan velge andre partier i adressen:

```
test.html?partier=11-15&kart=middels&runder=150
```

### Lokal server

Spillet trenger ingen server. Vil du likevel kjøre det over `http`, starter dette en server på <http://localhost:8137/> i Windows. Den svarer bare på din egen maskin.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/server.ps1
```
