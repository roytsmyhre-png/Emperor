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
var shots := 0         ## Salver per runde (artilleri)
var bar := false       ## Krever kaserne i byen
var cap := 0           ## Plass til last
var carries := -1      ## Hva slags enheter den frakter
var fuel := 0
var land_only := false ## Kan ikke lande på hangarskip
var fixed := false     ## Stasjon som settes ut på kartet
var tech := ""         ## Teknologi som kreves

func _init(egenskaper: Dictionary) -> void:
	for k: String in egenskaper:
		set(k, egenskaper[k])
