class_name Enhetstype extends RefCounted
## Faste egenskaper for en enhetstype. Tallene står i Motor.TYPES.

enum { LAND, SEA, AIR }

var n := ""            ## Navn
var d := ""            ## Beskrivelse
var cost := 0          ## Produksjonspoeng
var hp := 1            ## Styrke
var dmg := 1           ## Skade per treff
var mv := 0            ## Felt per runde
var dom := LAND
var sight := 2
var troop := false     ## Kan innta byer, sikre forekomster og befeste seg
var pow := 0.0         ## Tillegg på treffsjansen, og like mye fratrekk for den som angriper enheten
var shots := 0         ## Salver eller missiler per runde
var bar := false       ## Krever kaserne i byen
var cap := 0           ## Plass til last
var carries := -1      ## Hva slags enheter den frakter
var fuel := 0          ## Drivstoff i felt, eller i runder hvis rounds er satt
var rounds := false    ## Drivstoffet teller runder i luften, ikke felt
var once := false      ## Ett angrep per runde, med halv risiko for å bli truffet
var sea_dmg := 0       ## Skade per treff når enheten angriper skip, hvis den er en annen enn dmg
var missile := 0       ## Rekkevidden til missilene, eller 0
var aa := false        ## Skyter på fiendtlige fly i nærheten
var coast := false     ## Skyter på fiendtlige skip i nærheten
var gun := 0           ## Skuddvidden til artilleri og raketter, før forskning. De må stå stille for å skyte.
var siege := false     ## Kan skyte ned forsvarsverk og festninger
var nuke := false      ## Missilsilo: kan skyte opp ett atommissil
var silent := false    ## Ubåt: bare synlig på kort avstand
var track := false     ## Kan bare flytte langs jernbane
var mines := 0         ## Miner den har med seg. Kan legge og rydde miner.
var bomb := false      ## Kan bombe byer og festninger
var jager := false     ## Forsvarer seg som jagerfly
var guard := 0         ## Hvor langt fra basen flyet kan avskjære
var sonar := false     ## Oppdager ubåter på to felts avstand
var land_only := false ## Kan ikke lande på hangarskip
var fixed := false     ## Stasjon som settes ut på kartet
var stealth := false   ## Infiltratør: skjult for fienden, kan sabotere
var tech := ""         ## Teknologi som kreves
var krev := []          ## Forekomster den må ha forsyning fra, se Motor.capacity

func _init(egenskaper: Dictionary) -> void:
	for k: String in egenskaper:
		set(k, egenskaper[k])
