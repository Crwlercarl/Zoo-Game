extends Node2D
## Das Hauptspiel: Geld, Expeditionen, Speichern und die Steuerung per Finger.

const WEG_KOSTEN := 10 # muss zu TierDaten.BAUTEN passen
const PFAD_KOSTEN := 5
const SPUR_KOSTEN := 8
const KOEDER_PREIS := 120 # Angelköder
const NETZ_PREIS := 800 # das Netz rettet einmal pro Lasso-Ritt
const TIER_KOEDER_PREIS := [40, 120, 350, 900] # Tier-Köder je Seltenheit
const ALBUM_BELOHNUNG := 1000
var BAU_MODI := ["bauen", "abriss"] # dazu kommen alle Bauten aus TierDaten.BAUTEN
const STANDARD_PREISE := {"eintritt": 8, "essen": 4, "merch": 8}
const PREIS_GRENZEN := {"eintritt": [0, 60], "essen": [1, 15], "merch": [2, 30]}
const KONTEN := ["eintritt", "safari", "imbiss", "souvenir", "pruefer", "futter", "loehne", "unterhalt"]
const KONTO_NAMEN := {"eintritt": "Eintritt", "safari": "Safari-Fahrten", "imbiss": "Imbiss", "souvenir": "Souvenirs", "pruefer": "Zoo-Prüfer", "futter": "Futter", "loehne": "Löhne", "unterhalt": "Unterhalt"}
const START_GELD := 1000
const SPEICHER_PFAD := "user://spielstand.json"
const ZOOM_MIN := 0.35
const ZOOM_MAX := 2.0

var welten: Array = [] # eine Welt pro Karte (Biom)
var welt # die Karte, die gerade angezeigt wird
var aktive_karte := 0
var freigeschaltet: Array = [true, false, false, false]
var _kamera_merker := {} # Kamera-Position je Karte
var _gast_timer_je_karte := [0.0, 0.0, 0.0, 0.0]
var ui
var kamera: Camera2D

var geld := START_GELD
var kiste: Array = [] # gefangene Tiere, die noch kein Gehege haben
var entdeckt := {} # alle Arten, die man schon einmal gefangen hat
var gaeste_gesamt := 0
var _brut_erstattung := "" # Meldung, wenn eine alte Brutstation umgebaut wurde
var _brut_erstattung_extra := "" # weitere Meldung für alte Spielstände (z.B. Skillbaum)
# Expeditionen
var serie := 0 # Fänge in Folge
var koeder := 0
var netze := 0
var koeder_an := true
var tier_koeder: Array = [0, 0, 0, 0] # Köder für den Lasso-Ritt, je Seltenheit
var koeder_wahl := -1 # welcher Tier-Köder beim nächsten Ritt benutzt wird (-1 = keiner)
var netz_an := true
var taeglich_datum := "" # an welchem Tag die tägliche Expedition geschafft wurde
var album_belohnt: Array = [false, false, false, false]
# Skillbaum: Punkte gibt es für 5-Sterne-Bewertungen vom Prüfer
var skillpunkte := Skills.START_PUNKTE
var fuenf_sterne := 0 # wie oft der Prüfer schon 5 Sterne gegeben hat
# Zoo-Level und Aufträge
var xp := 0 # Erfahrung im aktuellen Level
var level := 1
var auftraege: Array = [] # je {"typ", "text", "ziel", "stand", "geld", "xp"}
var _zustand_timer := 0.0
var modus := "ansehen"
var einsetz_index := -1
var _speicher_timer := 0.0
var preise := STANDARD_PREISE.duplicate()
var buchung_heute := {} # Konto -> Betrag (Einnahmen positiv, Kosten negativ)
var buchung_gestern := {}
var _stunden_timer := 0.0
var _pleite_gemeldet := false
# Fische und Aquariat
var fisch_eimer: Array = [] # gefangene Fische, die noch in kein Becken gesetzt wurden
var fische_entdeckt := {}
var ozean_belohnt := false
# Tag, Nacht und Wetter
const TAG_DAUER := 600.0 # Sekunden für einen ganzen Tag mit Nacht (10 Minuten)
const NACHT_START := 0.7 # ab hier (20 Uhr) ist es Nacht, bei 1.0 ist es wieder 6 Uhr morgens
const WETTER_ARTEN := ["sonne", "wolken", "regen", "gewitter"]
const WETTER_GEWICHT := [40, 30, 22, 8]
const WETTER_GAESTE := {"sonne": 1.25, "wolken": 1.0, "regen": 0.6, "gewitter": 0.35}
var tageszeit := 0.05 # 0 bis 1
var wetter := "sonne"
var wetter_rest := 150.0
var wetter_ebene

# Finger-Steuerung
var _finger := {}
var _start_pos := Vector2.ZERO
var _bewegt := false
var _zwei_finger := false
var _letzter_abstand := 0.0
var _letzte_weg_kachel := Vector2i(-99, -99)
var _zieht := false # wird gerade ein Objekt gezogen?
var _voll_pause := 60.0 # damit die Meldung "Zoo voll" nicht dauernd kommt
var _gehege_zieht := false # Gehege wird gerade mit dem Finger aufgezogen
var _gehege_malt := true # true = Felder dazumalen, false = wegradieren
var _zieh_griff := Vector2i.ZERO
var gestalten_werkzeug := "boden:gras" # z.B. "boden:sand", "objekt:felsen", "entfernen"


func _ready() -> void:
	Stil.schrift_laden()
	randomize()
	add_child(TierBilder.new())
	add_child(BildSpeicher.new())
	for bau in TierDaten.BAUTEN:
		BAU_MODI.append(bau["id"])
	var welt_skript := preload("res://scripts/zoo_welt.gd")
	for i in TierDaten.KARTEN.size():
		var w = welt_skript.new()
		w.biom = i
		w.freigeschaltet = freigeschaltet
		w.visible = false
		w.spiel = self
		add_child(w)
		welten.append(w)
	welt = welten[0]
	kamera = Camera2D.new()
	add_child(kamera)
	kamera.make_current()
	ui = preload("res://scripts/oberflaeche.gd").new()
	ui.spiel = self
	add_child(ui)
	wetter_ebene = preload("res://scripts/wetter.gd").new()
	wetter_ebene.spiel = self
	add_child(wetter_ebene)
	var erster_start := not laden()
	if erster_start:
		_neu_anlegen()
	kamera.zoom = Vector2(0.8, 0.8)
	karte_wechseln(aktive_karte, false)
	if erster_start:
		ui.zeige_hilfe()
	elif _brut_erstattung != "":
		ui.meldung(_brut_erstattung, 8.0)
		speichern()
	ui.aktualisieren()


func _neu_anlegen() -> void:
	geld = START_GELD
	kiste = ["ziege|m", "ziege|w"]
	entdeckt = {"ziege": true}
	gaeste_gesamt = 0
	buchung_heute = {}
	buchung_gestern = {}
	preise = STANDARD_PREISE.duplicate()
	serie = 0
	koeder = 0
	netze = 0
	tier_koeder = [0, 0, 0, 0]
	koeder_wahl = -1
	taeglich_datum = ""
	album_belohnt = [false, false, false, false]
	skillpunkte = Skills.START_PUNKTE
	fuenf_sterne = 0
	Skills.gelernt = {}
	for i in welten.size():
		freigeschaltet[i] = i == 0
		welten[i].neue_karte(i)
	aktive_karte = 0
	xp = 0
	level = 1
	ziel_zaehler = {}
	ziel_erreicht = {}
	pruefer_bestes = 0
	ereignis_neu_anlegen()
	auftraege = []
	_auftraege_auffuellen()
	_kamera_merker.clear()
	fisch_eimer = []
	fische_entdeckt = {}
	ozean_belohnt = false
	tageszeit = 0.05
	wetter = "sonne"
	wetter_rest = 150.0


func neues_spiel() -> void:
	_neu_anlegen()
	karte_wechseln(0, false)
	speichern()
	ui.meldung("Neues Spiel gestartet. Viel Spaß!")


func _process(delta: float) -> void:
	_zeit_und_wetter(delta)
	# Gäste kommen auf jede verbundene Karte: je beliebter, desto öfter.
	# Draußen hängt das vom Wetter und der Tageszeit ab, im Aquariat nicht.
	var draussen := draussen_faktor()
	var drinnen := drinnen_faktor()
	for i in welten.size():
		if not karte_verbunden(i):
			continue
		var beliebtheit: float = welten[i].attraktivitaet() * draussen + welten[i].drinnen_punkte() * drinnen
		if beliebtheit <= 0.0:
			continue
		_gast_timer_je_karte[i] += delta
		# Zufriedene Gäste erzählen es weiter, ein teurer Eintritt schreckt ab
		beliebtheit *= (0.5 + welten[i].zufriedenheit / 100.0) * eintritt_faktor()
		if Skills.hat("werbung"):
			beliebtheit *= 1.2
		var abstand: float = max(0.3, 40.0 / max(beliebtheit, 0.01))
		if welten[i].safari:
			abstand *= 2.5 # in einem Jeep sitzen mehrere Gäste
		while _gast_timer_je_karte[i] >= abstand:
			_gast_timer_je_karte[i] -= abstand
			if welten[i].gast_spawnen():
				var personen: int = welten[i].gaeste.back().get("passagiere", 1)
				buchen("eintritt", preise["eintritt"] * personen)
				if welten[i].safari:
					buchen("safari", Safari.ZUSCHLAG * personen)
				gaeste_gesamt += personen
				xp_bekommen(personen)
				if preis_verhaeltnis("eintritt") > 1.4 and randf() < 0.5:
					welten[i].beschwerden["eintritt"] = welten[i].beschwerden.get("eintritt", 0.0) + 1.0
			elif welten[i].voll and _voll_pause <= 0.0 and level >= 2:
				_voll_pause = TAG_DAUER * 0.75
				ui.meldung("%s ist voll! Gäste müssen draußen warten.\nBaue mehr Toiletten, Imbisse und Bänke am Weg, dann passen mehr hinein." % TierDaten.KARTEN[i]["name"], 6.0)
	_voll_pause -= delta
	# Einmal pro Sekunde: Futterautomaten und Aufträge mit Zielwerten prüfen
	_zustand_timer += delta
	if _zustand_timer >= 1.0:
		_zustand_timer = 0.0
		var gaeste_jetzt := 0
		for w in welten:
			gaeste_jetzt += w.gaeste.size()
			for nummer in w.gehege:
				var g: Dictionary = w.gehege[nummer]
				if g["automat"] and g["futter"] < 0.5 and not g["tiere"].is_empty():
					var kosten: int = w.fuetter_kosten(nummer)
					if geld >= kosten:
						buchen("futter", -kosten)
						w.fuettern(nummer)
		auftrag_zustand("gaeste", gaeste_jetzt)
		auftrag_zustand("beliebt", beliebtheit_gesamt())
		_level_pruefen()
	# Jede Spielstunde: Löhne und Unterhalt bezahlen
	_stunden_timer += delta
	if _stunden_timer >= TAG_DAUER / 24.0:
		_stunden_timer -= TAG_DAUER / 24.0
		var lohn := loehne_pro_tag()
		var unterhalt := unterhalt_pro_tag()
		if lohn > 0:
			buchen("loehne", -roundi(lohn / 24.0))
		if unterhalt > 0:
			buchen("unterhalt", -roundi(unterhalt / 24.0))
		if geld < 0 and not _pleite_gemeldet:
			_pleite_gemeldet = true
			ui.meldung("Dein Zoo hat Schulden! Prüfe unter \"Zoo\" die Finanzen:\nPreise anpassen oder Personal entlassen.", 6.0)
		elif geld >= 0:
			_pleite_gemeldet = false
	_ereignisse(delta)
	# Safari: Gras, Jagd, Babys
	for i in welten.size():
		for e in welten[i].safari_schritt(delta):
			_safari_ereignis(e, i)
	# Brut-Anbau: Paare bekommen Babys, die Mama zieht sie groß
	for i in welten.size():
		for nummer in welten[i].gehege:
			for e in welten[i].brut_schritt(nummer, delta):
				_brut_ereignis(e, i)
	# Automatisch speichern
	_speicher_timer += delta
	if _speicher_timer > 15.0:
		_speicher_timer = 0.0
		speichern()
	ui.aktualisieren()


# ---------------------------------------------------------------- Tag, Nacht und Wetter

func _zeit_und_wetter(delta: float) -> void:
	var vorher := tageszeit
	tageszeit += delta / TAG_DAUER
	if tageszeit >= 1.0:
		tageszeit -= 1.0
		_tages_abrechnung()
	elif vorher < NACHT_START and tageszeit >= NACHT_START:
		ui.meldung("Es wird Nacht. Draußen kommen kaum Gäste,\naber das Aquariat hat noch offen!", 4.5)
	wetter_rest -= delta
	if wetter_rest <= 0.0:
		_neues_wetter()
	var schlafenszeit := dunkelheit() > 0.6
	for w in welten:
		w.regen = regnet()
		w.nacht = schlafenszeit


func _neues_wetter() -> void:
	var summe := 0
	for g in WETTER_GEWICHT:
		summe += g
	var wurf := randi() % summe
	var neu := "sonne"
	for i in WETTER_ARTEN.size():
		wurf -= WETTER_GEWICHT[i]
		if wurf < 0:
			neu = WETTER_ARTEN[i]
			break
	wetter_rest = randf_range(60.0, 110.0) if neu == "gewitter" else randf_range(100.0, 200.0)
	if neu == wetter:
		return
	wetter = neu
	match wetter:
		"sonne":
			ui.meldung("Die Sonne scheint! Jetzt kommen mehr Gäste.", 3.5)
		"wolken":
			ui.meldung("Es zieht sich zu. Wolken am Himmel.", 3.0)
		"regen":
			ui.meldung(("Es schneit!" if aktive_karte == 2 else "Es regnet!") + " Weniger Gäste, aber Snacks verkaufen sich besser.\nDas Aquariat ist jetzt besonders beliebt.", 5.0)
		"gewitter":
			ui.meldung("Ein Gewitter! Viele Gäste bleiben zu Hause.\nIns Aquariat kommen sie trotzdem.", 5.0)
			if level >= TierDaten.EREIGNIS_LEVEL:
				_sturm_in = randf_range(10.0, 40.0)


func regnet() -> bool:
	return wetter == "regen" or wetter == "gewitter"


## Wie dunkel ist es? 0 = heller Tag, 1 = tiefe Nacht. Abends und morgens wird es langsam dunkel bzw. hell.
func dunkelheit() -> float:
	var t := tageszeit
	if t < 0.04:
		return 1.0 - t / 0.04
	if t < NACHT_START - 0.04:
		return 0.0
	if t < NACHT_START + 0.03:
		return (t - (NACHT_START - 0.04)) / 0.07
	return 1.0


## Wie stark leuchtet es rötlich (Sonnenuntergang und -aufgang)? 0 bis 1.
func daemmerung() -> float:
	var abend: float = 1.0 - absf(tageszeit - (NACHT_START - 0.02)) / 0.06
	var morgen: float = 1.0 - min(tageszeit, 1.0 - tageszeit) / 0.05
	return clampf(max(abend, morgen), 0.0, 1.0)


func ist_nacht() -> bool:
	return dunkelheit() > 0.5


## Die Uhrzeit im Spiel als Text, z.B. "14:30".
func uhrzeit() -> String:
	var stunden: float
	if tageszeit < NACHT_START:
		stunden = 6.0 + tageszeit / NACHT_START * 14.0
	else:
		stunden = 20.0 + (tageszeit - NACHT_START) / (1.0 - NACHT_START) * 10.0
	stunden = fmod(stunden, 24.0)
	var minuten := int(fmod(stunden, 1.0) * 60.0) / 10 * 10
	return "%02d:%02d" % [int(stunden), minuten]


func wetter_name() -> String:
	match wetter:
		"sonne":
			return "Klar" if ist_nacht() else "Sonnig"
		"wolken":
			return "Bewölkt"
		"regen":
			return "Schnee" if aktive_karte == 2 else "Regen"
		"gewitter":
			return "Gewitter"
	return ""


## So viele Gäste kommen gerade zu Tieren draußen (1 = normal).
func draussen_faktor() -> float:
	return WETTER_GAESTE[wetter] * lerpf(1.0, 0.2, dunkelheit())


## So viele Gäste kommen gerade ins Aquariat. Bei Regen ist es besonders beliebt.
func drinnen_faktor() -> float:
	return 1.4 if regnet() else 1.0


func wetter_erklaerung() -> String:
	var text := "%s, %s Uhr.\n" % [wetter_name(), uhrzeit()]
	text += "Gäste draußen: %d %%   ·   Gäste im Aquariat: %d %%" % [roundi(draussen_faktor() * 100.0), roundi(drinnen_faktor() * 100.0)]
	if regnet():
		text += "\nBei Regen beißen Fische schneller."
	if ist_nacht():
		text += "\nNachts beißen seltene Fische öfter an."
	return text


# ---------------------------------------------------------------- Karten

## Eine Karte ist verbunden, wenn ein Weg vom Eingang bis zu ihrem Tor führt.
func karte_verbunden(i: int) -> bool:
	if i == 0:
		return true
	if not freigeschaltet[i]:
		return false
	var eltern: int = TierDaten.KARTEN[i]["eltern"]
	if not karte_verbunden(eltern):
		return false
	var eltern_welt = welten[eltern]
	for t in eltern_welt.tore:
		if eltern_welt.tore[t] == i:
			return eltern_welt.erreichbar(t)
	return false


func beliebtheit_gesamt() -> int:
	var summe := 0
	for i in welten.size():
		if karte_verbunden(i):
			summe += welten[i].attraktivitaet() + welten[i].drinnen_punkte()
	return summe


func karte_wechseln(i: int, merken := true) -> void:
	if not freigeschaltet[i]:
		return
	if merken:
		_kamera_merker[aktive_karte] = kamera.position
	welt.vorschau_an = false
	welt.visible = false
	aktive_karte = i
	welt = welten[i]
	welt.visible = true
	if _kamera_merker.has(i):
		kamera.position = _kamera_merker[i]
	else:
		var innen := -Vector2(welt.aussen_richtung(welt.eingang))
		# Im Hochformat sieht man mehr nach oben: Kamera weiter in die Karte setzen
		kamera.position = welt.bild(welt.mitte_von(welt.eingang) + innen * (560 if ui.hochformat else 300))
	_kamera_begrenzen()
	if modus != "einsetzen":
		modus_setzen("ansehen")
	ui.schliesse_fenster()


## Die Aufgaben, die man für eine neue Karte schaffen muss: je {"text", "stand", "ziel"}.
func karten_aufgaben(i: int) -> Array:
	var liste: Array = []
	for a in TierDaten.KARTEN[i].get("aufgaben", []):
		var typ: String = a[0]
		var k: int = a[1]
		var ziel: int = a[2]
		var wo: String = "im ganzen Zoo" if k < 0 else "auf der Karte " + TierDaten.KARTEN[k]["name"]
		var text := ""
		var stand := 0
		match typ:
			"arten":
				text = "%d Tierarten %s" % [ziel, wo]
				var arten := {}
				for n in (range(welten.size()) if k < 0 else [k]):
					if not freigeschaltet[n]:
						continue
					for nummer in welten[n].gehege:
						for t in welten[n].gehege[nummer]["tiere"]:
							arten[TierDaten.basis(t["art"])] = true
					for t in welten[n].wildtiere:
						arten[TierDaten.basis(t["art"])] = true
				stand = arten.size()
			"glueck":
				text = "%d Gehege mit glücklichen Tieren (ab 70 %%) %s" % [ziel, wo]
				if freigeschaltet[k]:
					for nummer in welten[k].gehege:
						if not welten[k].gehege[nummer]["tiere"].is_empty() and welten[k].glueck(nummer) >= 70:
							stand += 1
			"oeko":
				text = "Ökosystem der Safari mindestens %d" % ziel
				if freigeschaltet[k] and welten[k].hat_tiere():
					stand = int(welten[k].oeko_bericht()["wert"])
		liste.append({"text": text, "stand": stand, "ziel": ziel})
	return liste


## Was zum Freischalten einer Karte noch fehlt (leere Liste = alles erfüllt, nur das Geld zählt noch).
func karte_fehlt(i: int) -> Array:
	var fehlt: Array = []
	var karte: Dictionary = TierDaten.KARTEN[i]
	var eltern: int = karte["eltern"]
	if eltern >= 0 and not freigeschaltet[eltern]:
		fehlt.append("Erst %s freischalten" % TierDaten.KARTEN[eltern]["name"])
	if level < int(karte.get("level", 1)):
		fehlt.append("Zoo-Level %d" % karte["level"])
	var skill := Skills.fuer_karte(i)
	if skill != "" and not Skills.hat(skill):
		fehlt.append("Skill \"%s\"" % Skills.daten(skill)["name"])
	for a in karten_aufgaben(i):
		if a["stand"] < a["ziel"]:
			fehlt.append(a["text"])
	return fehlt


func karte_freischalten(i: int) -> void:
	if freigeschaltet[i]:
		karte_wechseln(i)
		return
	var eltern: int = TierDaten.KARTEN[i]["eltern"]
	var fehlt := karte_fehlt(i)
	if not fehlt.is_empty():
		ui.meldung("Für %s fehlt noch:\n%s" % [TierDaten.KARTEN[i]["name"], "\n".join(fehlt)], 5.0)
		return
	var preis: int = TierDaten.KARTEN[i]["preis"]
	if geld < preis:
		ui.meldung("%s kostet %d $." % [TierDaten.KARTEN[i]["name"], preis])
		return
	geld -= preis
	freigeschaltet[i] = true
	speichern()
	karte_wechseln(i)
	ui.meldung("%s freigeschaltet! Baue in %s einen Weg bis zum Tor, damit Gäste herkommen." %
		[TierDaten.KARTEN[i]["name"], TierDaten.KARTEN[eltern]["name"]], 5.0)


# ---------------------------------------------------------------- Markt

func tier_verkaufen(art: String, anzahl := 1) -> void:
	var verkauft := 0
	while verkauft < anzahl and kiste.has(art):
		kiste.erase(art)
		geld += TierDaten.preis_von(art)
		verkauft += 1
	if verkauft > 0:
		ui.meldung("%dx %s verkauft für %d $." % [verkauft, TierDaten.name_von(art), verkauft * TierDaten.preis_von(art)])
		auftrag_ereignis("verkaufen", verkauft)
		speichern()


## Holt ein Tier aus dem Gehege. Verkauft es sofort oder legt es in die Kiste.
func tier_aus_gehege(nummer: int, index: int, verkaufen: bool) -> void:
	if welt.tier_beschaeftigt(nummer, index):
		ui.meldung("Die Mama bleibt im Brut-Anbau, bis ihre Jungen groß sind.")
		return
	var art: String = welt.tier_entfernen(nummer, index)
	if art == "":
		return
	if verkaufen:
		geld += TierDaten.preis_von(art)
		auftrag_ereignis("verkaufen", 1)
		ui.meldung("%s verkauft für %d $." % [TierDaten.name_von(art), TierDaten.preis_von(art)])
	else:
		kiste.append(art)
		ui.meldung("%s ist jetzt in der Kiste." % TierDaten.name_von(art))
	speichern()


# ---------------------------------------------------------------- Tierglück

func gehege_fuettern(nummer: int) -> void:
	var anzahl: int = welt.gehege[nummer]["tiere"].size()
	var kosten: int = welt.fuetter_kosten(nummer)
	if anzahl == 0:
		return
	if kosten <= 0:
		ui.meldung("Die Tiere sind noch satt.")
		return
	if geld < kosten:
		ui.meldung("Futter kostet %d $." % kosten)
		return
	buchen("futter", -kosten)
	welt.fuettern(nummer)
	auftrag_ereignis("fuettern", 1)
	ui.meldung("Mmh, lecker! Die Tiere sind satt.")


func gehege_ausmisten(nummer: int) -> void:
	if welt.gehege[nummer]["mist"] <= 0.05:
		return
	welt.ausmisten(nummer)
	xp_bekommen(2)
	ui.meldung("Schön sauber! Die Tiere freuen sich.", 1.5)


func tierarzt_kosten() -> int:
	return 150 + level * 30


## Den Tierarzt rufen: heilt sofort alle kranken Tiere im Gehege.
func tierarzt_rufen(nummer: int) -> void:
	if welt.kranke_im_gehege(nummer) == 0:
		return
	var kosten := tierarzt_kosten()
	if geld < kosten:
		ui.meldung("Der Tierarzt kostet %d $." % kosten)
		return
	buchen("unterhalt", -kosten)
	welt.heilen(nummer)
	xp_bekommen(5)
	ui.meldung("Der Tierarzt war da. Alle Tiere sind wieder gesund!", 2.5)


func reparatur_kosten(nummer: int) -> int:
	return maxi(30, int(TierDaten.bau_daten(welt.staende[nummer]["art"])["preis"]) / 4)


func stand_reparieren(nummer: int) -> void:
	var kosten := reparatur_kosten(nummer)
	if geld < kosten:
		ui.meldung("Die Reparatur kostet %d $." % kosten)
		return
	buchen("unterhalt", -kosten)
	welt.stand_reparieren(nummer)
	ui.meldung("Repariert! Alles funktioniert wieder.", 2.0)


func gehege_spielzeug(nummer: int) -> void:
	if level < TierDaten.SPIELZEUG_LEVEL:
		ui.meldung("Spielzeug gibt es ab Zoo-Level %d." % TierDaten.SPIELZEUG_LEVEL)
		return
	if geld < TierDaten.SPIELZEUG_PREIS:
		ui.meldung("Spielzeug kostet %d $." % TierDaten.SPIELZEUG_PREIS)
		return
	geld -= TierDaten.SPIELZEUG_PREIS
	welt.gehege[nummer]["spielzeug"] = true


func gehege_automat(nummer: int) -> void:
	if level < TierDaten.AUTOMAT_LEVEL:
		ui.meldung("Den Futterautomaten gibt es ab Zoo-Level %d." % TierDaten.AUTOMAT_LEVEL)
		return
	if geld < TierDaten.AUTOMAT_PREIS:
		ui.meldung("Der Futterautomat kostet %d $." % TierDaten.AUTOMAT_PREIS)
		return
	geld -= TierDaten.AUTOMAT_PREIS
	welt.gehege[nummer]["automat"] = true


## Am Morgen: Wie viel hat der Zoo gestern verdient, und was hat er ausgegeben?
func _tages_abrechnung() -> void:
	var text := "Guten Morgen! Ein neuer Tag beginnt im Zoo."
	if not buchung_heute.is_empty():
		var rein := 0
		var raus := 0
		for k in buchung_heute:
			if buchung_heute[k] >= 0:
				rein += buchung_heute[k]
			else:
				raus -= buchung_heute[k]
		var gewinn := rein - raus
		text += "\nGestern: Einnahmen +%d $, Ausgaben -%d $  =  %s%d $" % [rein, raus, "+" if gewinn >= 0 else "", gewinn]
		var hungrig := 0
		for w in welten:
			for nummer in w.gehege:
				if not w.gehege[nummer]["tiere"].is_empty() and w.gehege[nummer]["futter"] < 0.15:
					hungrig += 1
		if hungrig > 0:
			text += "\n%d Gehege %s Hunger! Hungrige Tiere locken kaum Gäste an." % [hungrig, "hat" if hungrig == 1 else "haben"]
		text += "\nGenaueres siehst du unter \"Zoo\"."
	buchung_gestern = buchung_heute
	buchung_heute = {}
	ui.meldung(text, 6.0)


# ---------------------------------------------------------------- Geld, Preise und Personal

func buchen(konto: String, betrag: int) -> void:
	geld += betrag
	buchung_heute[konto] = buchung_heute.get(konto, 0) + betrag
	if betrag > 0 and konto in ["imbiss", "souvenir"]:
		auftrag_ereignis("stand", betrag)


func preis(art: String) -> int:
	return int(preise.get(art, STANDARD_PREISE.get(art, 0)))


func preis_setzen(art: String, wert: int) -> void:
	var grenzen: Array = PREIS_GRENZEN[art]
	preise[art] = clampi(wert, grenzen[0], grenzen[1])


## Was Gäste für fair halten. Der Eintritt darf mit tollen Tieren und vielen Arten steigen.
func fairer_preis(art: String) -> float:
	if art != "eintritt":
		return float(STANDARD_PREISE[art])
	var arten := {}
	for i in welten.size():
		if not karte_verbunden(i):
			continue
		for nummer in welten[i].gehege:
			var a: String = welten[i].gehege_art(nummer)
			if a != "":
				arten[a] = true
	var fair: float = 5.0 + sterne() * 2.0 + min(15.0, arten.size() * 1.0) + (5.0 if hat_aquariat() else 0.0)
	return fair * (1.3 if Skills.hat("vip") else 1.0)


func preis_verhaeltnis(art: String) -> float:
	return preis(art) / max(1.0, fairer_preis(art))


## Wie viele Gäste trotz des Eintrittspreises kommen (1,5 = gratis, 0,9 = fair, 0,1 = viel zu teuer).
func eintritt_faktor() -> float:
	return clampf(1.5 - 0.6 * preis_verhaeltnis("eintritt"), 0.1, 1.5)


func preis_meinung(art: String) -> String:
	var r := preis_verhaeltnis(art)
	if r < 0.6:
		return "sehr günstig"
	if r < 0.9:
		return "günstig"
	if r <= 1.15:
		return "fair"
	if r <= 1.5:
		return "teuer"
	return "viel zu teuer"


func gast_start_laune(w = null) -> float:
	var r := preis_verhaeltnis("eintritt")
	var laune: float = 0.8 - max(0.0, r - 1.0) * 0.4 + (0.08 if r < 0.7 else 0.0) + (0.05 if Skills.hat("service") else 0.0)
	if w != null:
		var malus := anspruch_malus(w)
		for k in malus:
			laune -= malus[k]
	return clampf(laune, 0.25, 0.9)


# ---------------------------------------------------------------- Ansprüche der Gäste
# Je höher das Zoo-Level, desto mehr erwarten die Gäste.

## So viele verschiedene Tierarten wollen die Gäste im Zoo sehen.
func anspruch_arten() -> int:
	return 1 + level / 2


## So viel Deko (Punkte von Blumen, Bänken, Brunnen, Statuen) wollen die Gäste auf einer Karte sehen.
func anspruch_deko() -> int:
	return (level - 1) * 5


func deko_summe(w) -> int:
	var summe := 0
	for nummer in w.staende:
		summe += int(TierDaten.bau_daten(w.staende[nummer]["art"]).get("deko", 0))
	return summe


## Um wie viel schlechter neue Gäste gelaunt sind, weil der Zoo ihre Ansprüche nicht erfüllt.
func anspruch_malus(w) -> Dictionary:
	var fehlen := maxi(0, anspruch_arten() - ziel_wert("arten"))
	var bedarf := anspruch_deko()
	var anteil := 1.0 if bedarf <= 0 else clampf(float(deko_summe(w)) / bedarf, 0.0, 1.0)
	return {"langweilig": minf(0.3, fehlen * 0.08), "kahl": (1.0 - anteil) * 0.15}


## Wie viel schneller Gäste Hunger bekommen und Tiere fressen und Mist machen (wächst mit dem Level).
func tempo_faktor() -> float:
	return 1.0 + 0.02 * (level - 1)


## Wie wahrscheinlich kauft ein Gast etwas? Hängt vom Preis ab.
func kauf_chance(art: String) -> float:
	var r := preis_verhaeltnis(art)
	if art == "essen":
		return clampf(1.4 - 0.45 * r, 0.03, 1.0)
	return clampf(0.9 - 0.4 * r, 0.02, 0.8)


## Preis an den kleinen Ständen (Eis, Getränke, Popcorn, Ballons): folgt dem Imbiss-Preis.
func impuls_preis(art: String) -> int:
	var basis := float(TierDaten.bau_daten(art).get("impuls", 3))
	return maxi(1, roundi(basis * preis("essen") / float(STANDARD_PREISE["essen"])))


func gast_zahlt(betrag: int, konto: String) -> void:
	buchen(konto, betrag)


## Ein Tierpfleger füttert: Das Futter kostet trotzdem Geld.
func pfleger_fuettert(w, nummer: int) -> bool:
	var kosten: int = w.fuetter_kosten(nummer)
	if kosten <= 0:
		return false
	if geld < kosten:
		return false
	buchen("futter", -kosten)
	return true


func loehne_pro_tag() -> int:
	var summe := 0
	for w in welten:
		for f in w.personal:
			summe += int(w.PERSONAL[f["typ"]]["lohn"])
	return summe


## Unterhalt pro Feld Gehege und Tag (Zaun, Wasser, Reinigung)
const GEHEGE_UNTERHALT_FELD := 4
## Tierpflege pro Tier und Tag: große und seltene Tiere kosten mehr (Tierarzt, Pflege)
static func tierpflege(art: String) -> int:
	return roundi(8.0 * TierDaten.groesse_von(art) * (1 + TierDaten.seltenheit_von(art)))


func unterhalt_pro_tag() -> int:
	var summe := 0
	for w in welten:
		for nummer in w.staende:
			summe += int(TierDaten.bau_daten(w.staende[nummer]["art"]).get("unterhalt", 0))
		for nummer in w.gehege:
			summe += w.gehege_flaeche(nummer) * GEHEGE_UNTERHALT_FELD
			for tier in w.gehege[nummer]["tiere"]:
				summe += tierpflege(tier["art"])
	return summe


func personal_einstellen(typ: String) -> void:
	if welt.safari:
		ui.meldung("In der Safari braucht man kein Personal: Die Tiere versorgen sich selbst.")
		return
	if typ == "tierarzt" and level < TierDaten.EREIGNIS_LEVEL:
		ui.meldung("Den Tierarzt gibt es ab Zoo-Level %d." % TierDaten.EREIGNIS_LEVEL)
		return
	var hoechstens := LevelZiele.personal_max(level)
	if welt.anzahl_personal(typ) >= hoechstens:
		if hoechstens < 6:
			ui.meldung("Auf Zoo-Level %d kannst du %d davon pro Karte haben.\nMit höheren Levels werden es mehr." % [level, hoechstens])
		else:
			ui.meldung("Mehr passen auf dieser Karte nicht.")
		return
	if not welt.personal_einstellen(typ):
		ui.meldung("Baue zuerst einen Weg am Eingang.")
		return
	ui.meldung("%s eingestellt! Lohn: %d $ pro Tag." % [welt.PERSONAL[typ]["name"], welt.PERSONAL[typ]["lohn"]], 2.5)


func personal_entlassen(typ: String) -> void:
	welt.personal_entlassen(typ)


## Futterkosten aller Tiere im Zoo für einen Tag.
func futter_pro_tag_gesamt() -> int:
	var summe := 0
	for w in welten:
		for nummer in w.gehege:
			summe += w.futter_pro_tag(nummer)
	return summe


## Durchschnittliches Glück aller Tiere im Zoo (0 bis 100).
func durchschnitt_glueck() -> float:
	var summe := 0.0
	var anzahl := 0
	for w in welten:
		for nummer in w.gehege:
			var n: int = w.gehege[nummer]["tiere"].size()
			summe += w.glueck(nummer) * n
			anzahl += n
		for t in w.wildtiere:
			summe += w.wild_glueck(t)
			anzahl += 1
	return summe / anzahl if anzahl > 0 else 0.0


## Zoo-Sterne (0 bis 5) nach dem Glück der Tiere.
func sterne() -> int:
	return clampi(roundi(durchschnitt_glueck() / 20.0), 0, 5)




# ---------------------------------------------------------------- Zoo-Level

func xp_bekommen(menge: int) -> void:
	if level >= TierDaten.MAX_LEVEL:
		return
	# Mehr als fürs nächste Level gibt es nicht: Dann fehlen nur noch die Level-Ziele
	xp = mini(xp + menge, TierDaten.xp_fuer_level(level))
	_level_pruefen()


# ---------------------------------------------------------------- Level-Ziele

var ziel_zaehler := {} # mitgezählte Ziele im aktuellen Level, z.B. "babys" -> 2
var ziel_erreicht := {} # Nummer des Ziels -> true (einmal geschafft bleibt geschafft)
var pruefer_bestes := 0 # beste Prüfer-Bewertung im aktuellen Level
var _ziele_gemeldet := false


## Wo man bei einem Level-Ziel gerade steht.
func ziel_wert(typ: String) -> int:
	match typ:
		"tiere", "arten", "glueck":
			var tiere := 0
			var arten := {}
			var froh := 0
			for w in welten:
				for nummer in w.gehege:
					var liste: Array = w.gehege[nummer]["tiere"]
					tiere += liste.size()
					for t in liste:
						arten[TierDaten.basis(t["art"])] = true
					if not liste.is_empty() and w.glueck(nummer) >= 70:
						froh += 1
				for t in w.wildtiere:
					tiere += 1
					arten[TierDaten.basis(t["art"])] = true
				if not w.wildtiere.is_empty() and w.safari_glueck() >= 70:
					froh += 1
			return {"tiere": tiere, "arten": arten.size(), "glueck": froh}[typ]
		"stand":
			var n := 0
			for w in welten:
				for nummer in w.staende:
					if w.staende[nummer]["art"] == "essen":
						n += 1
			return n
		"gaeste":
			var n := 0
			for w in welten:
				n += w.gaeste.size()
			return n
		"personal":
			var n := 0
			for w in welten:
				n += w.personal.size()
			return n
		"sterne":
			return sterne()
		"gewinn":
			var heute := 0
			var gestern := 0
			for k in buchung_heute:
				heute += int(buchung_heute[k])
			for k in buchung_gestern:
				gestern += int(buchung_gestern[k])
			return maxi(heute, gestern)
		"karte":
			return freigeschaltet.count(true)
		"zufrieden":
			return roundi(zufriedenheit_gesamt())
		"pruefer":
			return pruefer_bestes
	return int(ziel_zaehler.get(typ, 0))


## Wie zufrieden die Gäste im ganzen Zoo sind (Durchschnitt der Karten mit Gästen).
func zufriedenheit_gesamt() -> float:
	var summe := 0.0
	var n := 0
	for i in welten.size():
		if freigeschaltet[i] and welten[i].hat_tiere():
			summe += welten[i].zufriedenheit
			n += 1
	return summe / n if n > 0 else 0.0


## Die Ziele fürs nächste Level mit Stand: {"typ", "ziel", "text", "wert", "fertig"}.
func level_ziele() -> Array:
	var liste := LevelZiele.fuer_level(level)
	for i in liste.size():
		var z: Dictionary = liste[i]
		z["wert"] = ziel_wert(z["typ"])
		z["fertig"] = ziel_erreicht.has(str(i)) or z["wert"] >= z["ziel"]
	return liste


## Prüft, ob neue Ziele geschafft sind und ob das nächste Level erreicht ist.
func _level_pruefen() -> void:
	if level >= TierDaten.MAX_LEVEL or ui == null:
		return
	var alle := true
	var ziele := level_ziele()
	for i in ziele.size():
		var z: Dictionary = ziele[i]
		if z["fertig"] and not ziel_erreicht.has(str(i)):
			ziel_erreicht[str(i)] = true
			ui.meldung("Level-Ziel geschafft: %s!" % z["text"], 3.5)
		if not z["fertig"]:
			alle = false
	if xp < TierDaten.xp_fuer_level(level):
		return
	if not alle:
		if not _ziele_gemeldet:
			_ziele_gemeldet = true
			ui.meldung("Deine Erfahrung reicht für Level %d!\nJetzt fehlen nur noch die Level-Ziele (unter \"Aufträge\")." % (level + 1), 6.0)
		return
	xp = 0
	level += 1
	ziel_zaehler = {}
	ziel_erreicht = {}
	pruefer_bestes = 0
	_ziele_gemeldet = false
	var bonus := level * 150
	geld += bonus
	var neu: Array = TierDaten.freischaltungen(level)
	var text := "Zoo-Level %d erreicht! +%d $" % [level, bonus]
	if not neu.is_empty():
		text += "\nNeu: " + ", ".join(neu)
	text += "\nDie Gäste erwarten jetzt etwas mehr von deinem Zoo."
	ui.meldung(text, 7.0)
	ui.konfetti()


# ---------------------------------------------------------------- Überraschungen

var _ereignis_timer := 0.0 # bis zur nächsten Überraschung
var _sturm_in := -1.0 # Sekunden, bis der Sturm etwas kaputt macht (-1 = kein Sturm)
var pruefer := {} # {} = kein Prüfer, sonst {"phase": "angekuendigt"/"da", "rest": Sekunden}
var _pruefer_pause := 0.0 # bis sich der Prüfer von allein wieder anmeldet
var pruefer_letzte := {} # das letzte Prüfer-Ergebnis


func ereignis_neu_anlegen() -> void:
	_ereignis_timer = randf_range(200.0, 320.0)
	_sturm_in = -1.0
	pruefer = {}
	_pruefer_pause = TAG_DAUER * 0.6
	pruefer_letzte = {}


func _ereignisse(delta: float) -> void:
	if level < TierDaten.EREIGNIS_LEVEL:
		return
	_ereignis_timer -= delta
	if _ereignis_timer <= 0.0:
		# Je höher das Level, desto öfter passiert etwas
		_ereignis_timer = randf_range(220.0, 380.0) * (1.0 - minf(0.4, level * 0.02))
		_zufalls_ereignis()
	if _sturm_in >= 0.0:
		_sturm_in -= delta
		if _sturm_in < 0.0:
			_sturm()
	_pruefer_schritt(delta)


func _zufalls_ereignis() -> void:
	# Unglückliche Tiere büxen gern aus, in schmutzigen Gehegen werden Tiere eher krank
	var ungluecklich: Array = []
	var krank_gewicht: Array = []
	for i in welten.size():
		if not freigeschaltet[i]:
			continue
		var w = welten[i]
		for nummer in w.gehege:
			var g: Dictionary = w.gehege[nummer]
			if g["tiere"].is_empty():
				continue
			if w.glueck(nummer) < 60 and not w.wege_am_gehege(nummer).is_empty():
				ungluecklich.append([i, nummer])
			krank_gewicht.append([i, nummer, 0.3 + float(g["mist"]) + (1.0 - float(g["futter"]))])
	if krank_gewicht.is_empty():
		return
	var wurf := randf()
	if wurf < 0.2:
		_sturm()
	elif wurf < 0.55 and not ungluecklich.is_empty() and not (Skills.hat("tierarzt") and randf() < 0.5):
		var wahl: Array = ungluecklich[randi() % ungluecklich.size()]
		var art: String = welten[wahl[0]].ausbrechen(wahl[1])
		if art != "":
			var name: String = TierDaten.TIERE[TierDaten.basis(art)]["name"]
			ui.meldung("Achtung! %s ist ausgebüxt (%s)!\nTippe schnell auf das Tier, um es einzufangen.\nUnglückliche Tiere büxen leichter aus." % [name, TierDaten.KARTEN[wahl[0]]["name"]], 6.0)
	elif Skills.hat("tierarzt") and randf() < 0.5:
		return # Tierarzt-Wissen: Krankheiten kommen nur halb so oft
	else:
		var summe := 0.0
		for e in krank_gewicht:
			summe += e[2]
		var r := randf() * summe
		for e in krank_gewicht:
			r -= e[2]
			if r <= 0.0:
				var w = welten[e[0]]
				var art: String = w.krank_machen(e[1])
				if art != "":
					var name: String = TierDaten.TIERE[TierDaten.basis(art)]["name"]
					var hilfe := "Dein Tierarzt kümmert sich darum." if w.anzahl_personal("tierarzt") > 0 else "Tippe auf das Gehege und rufe den Tierarzt."
					ui.meldung("Oh nein! %s ist krank (%s).\n%s Saubere Gehege und volle Näpfe halten Tiere gesund." % [name, TierDaten.KARTEN[e[0]]["name"], hilfe], 6.0)
				break


func _sturm() -> void:
	var kaputt: Array = []
	for i in welten.size():
		if freigeschaltet[i] and randf() < 0.6:
			var name: String = welten[i].sturm_schaden()
			if name != "":
				kaputt.append("%s (%s)" % [name, TierDaten.KARTEN[i]["name"]])
	var text := "Ein heftiger Sturm fegt über den Zoo und weht Müll auf die Wege!"
	if not kaputt.is_empty():
		text += "\nKaputt: " + ", ".join(kaputt) + ".\nTippe darauf, um zu reparieren, oder lass es die Wartungsarbeiter machen."
	ui.meldung(text, 6.0)


# ---------------------------------------------------------------- Zoo-Prüfer

const PRUEFER_DAUER := 45.0 # so lange schaut sich der Prüfer um


## Der Prüfer meldet sich an und kommt nach "in" Sekunden.
## Einen Skill lernen. Gibt "" zurück oder den Grund, warum es nicht geht.
func skill_lernen(id: String) -> String:
	var grund := Skills.grund(id, skillpunkte)
	if grund != "":
		return grund
	skillpunkte -= int(Skills.daten(id)["kosten"])
	Skills.gelernt[id] = true
	speichern()
	return ""


func pruefer_ankuendigen(in_sek: float) -> void:
	pruefer = {"phase": "angekuendigt", "rest": in_sek}
	ui.meldung("Der Zoo-Prüfer hat sich angemeldet! Er kommt in etwa %d Minuten.\nMach deinen Zoo schön: glückliche, gesunde Tiere, saubere Wege, zufriedene Gäste." % maxi(1, roundi(in_sek / 60.0)), 7.0)


## Kann man den Prüfer gerade einladen? Gibt "" zurück oder den Grund, warum nicht.
func pruefer_einladen_grund() -> String:
	if level < TierDaten.PRUEFER_LEVEL:
		return "Der Zoo-Prüfer kommt ab Zoo-Level %d." % TierDaten.PRUEFER_LEVEL
	if not pruefer.is_empty():
		return "Der Prüfer ist schon angemeldet."
	if _pruefer_pause > TAG_DAUER * 0.6:
		return "Der Prüfer war gerade erst da. In %d Minuten kannst du ihn wieder einladen." % ceili((_pruefer_pause - TAG_DAUER * 0.6) / 60.0)
	return ""


func pruefer_einladen() -> void:
	var grund := pruefer_einladen_grund()
	if grund != "":
		ui.meldung(grund)
		return
	pruefer_ankuendigen(60.0)


## Text für die Anzeige oben links, z.B. "Prüfer in 1:20".
func pruefer_anzeige() -> String:
	if pruefer.is_empty():
		return ""
	if pruefer["phase"] == "da":
		return "Prüfer ist da!"
	var r := maxi(0, ceili(pruefer["rest"]))
	return "Prüfer in %d:%02d" % [r / 60, r % 60]


func _pruefer_schritt(delta: float) -> void:
	if level < TierDaten.PRUEFER_LEVEL:
		return
	if pruefer.is_empty():
		_pruefer_pause -= delta
		if _pruefer_pause <= 0.0:
			pruefer_ankuendigen(TAG_DAUER * 0.25)
		return
	pruefer["rest"] -= delta
	if pruefer["rest"] > 0.0:
		return
	if pruefer["phase"] == "angekuendigt":
		if tageszeit >= NACHT_START:
			pruefer["rest"] = 15.0 # nachts kommt er nicht, er wartet bis morgen früh
			return
		pruefer = {"phase": "da", "rest": PRUEFER_DAUER}
		welt.pruefer_kommt(PRUEFER_DAUER + 20.0)
		ui.meldung("Der Zoo-Prüfer ist da und schaut sich alles genau an!", 4.0)
	else:
		for w in welten:
			w.pruefer_geht()
		pruefer = {}
		_pruefer_pause = TAG_DAUER * randf_range(1.0, 1.4)
		var ergebnis := pruefer_bewerten()
		if int(ergebnis["sterne"]) == 5:
			fuenf_sterne += 1
			if fuenf_sterne % Skills.FUENF_STERNE_PRO_PUNKT == 0:
				skillpunkte += 1
				ergebnis["skillpunkt"] = true
		ergebnis["fuenf_sterne"] = fuenf_sterne % Skills.FUENF_STERNE_PRO_PUNKT
		pruefer_letzte = ergebnis
		pruefer_bestes = maxi(pruefer_bestes, int(ergebnis["sterne"]))
		if ergebnis["geld"] != 0:
			buchen("pruefer", ergebnis["geld"])
		if ergebnis["xp"] > 0:
			xp_bekommen(ergebnis["xp"])
		ui.zeige_pruefer(ergebnis)
		_level_pruefen()


## Wie gut ist der Zoo? Fünf Bereiche, zusammen 1 bis 5 Sterne.
func pruefer_bewerten() -> Dictionary:
	var muell_stuecke := 0
	var mist := 0.0
	var gehege_anzahl := 0
	var kranke := 0
	var ausgebuext := 0
	var kaputt := 0
	var deko_anteil := 0.0
	var karten := 0
	for i in welten.size():
		if not freigeschaltet[i]:
			continue
		var w = welten[i]
		for q in w.muell:
			muell_stuecke += int(w.muell[q])
		for nummer in w.gehege:
			if not w.gehege[nummer]["tiere"].is_empty():
				mist += float(w.gehege[nummer]["mist"])
				gehege_anzahl += 1
				kranke += w.kranke_im_gehege(nummer)
		if not w.wildtiere.is_empty():
			gehege_anzahl += 1
		ausgebuext += w.ausbrecher.size()
		kaputt += w.kaputte_staende()
		if w.hat_tiere():
			karten += 1
			deko_anteil += 1.0 if anspruch_deko() <= 0 else clampf(float(deko_summe(w)) / anspruch_deko(), 0.0, 1.0)
	var mist_schnitt := mist / gehege_anzahl if gehege_anzahl > 0 else 0.0
	var tiere := clampf((durchschnitt_glueck() - 40.0) / 55.0, 0.0, 1.0)
	var sauber := clampf(1.0 - clampf(muell_stuecke / 15.0, 0.0, 1.0) * 0.6 - mist_schnitt * 0.6, 0.0, 1.0)
	var gaeste := clampf(zufriedenheit_gesamt() / 100.0, 0.0, 1.0)
	var sicher := clampf(1.0 - kranke * 0.3 - ausgebuext * 0.5 - kaputt * 0.2, 0.0, 1.0)
	var angebot := clampf(float(ziel_wert("arten")) / anspruch_arten(), 0.0, 1.0) * 0.6 + (deko_anteil / karten if karten > 0 else 0.0) * 0.4
	if gehege_anzahl == 0:
		tiere = 0.0
		angebot = 0.0
	var teile := [
		["Glückliche Tiere", tiere, 30, "Füttern, ausmisten, Gehege passend gestalten. In der Safari: Gras und Beute im Gleichgewicht halten."],
		["Sauberkeit", sauber, 20, "Müll auf den Wegen und Mist in den Gehegen wegmachen."],
		["Zufriedene Gäste", gaeste, 20, "Imbiss, Toiletten, Bänke und faire Preise."],
		["Gesundheit und Sicherheit", sicher, 15, "Kranke Tiere heilen, ausgebüxte einfangen, Kaputtes reparieren."],
		["Tierarten und Deko", angebot, 15, "So viele Arten und so viel Deko, wie die Gäste erwarten."],
	]
	var punkte := 0.0
	for t in teile:
		punkte += t[1] * t[2]
	var anteil := punkte / 100.0
	var sterne := 1
	for grenze in [0.5, 0.65, 0.8, 0.92]:
		if anteil >= grenze:
			sterne += 1
	var geld_neu: int = {5: level * 250, 4: level * 120, 3: level * 40, 2: 0, 1: -level * 60}[sterne]
	var xp_neu: int = {5: 120, 4: 60, 3: 25, 2: 0, 1: 0}[sterne]
	var liste: Array = []
	for t in teile:
		liste.append({"name": t[0], "wert": t[1], "tipp": t[3]})
	return {"sterne": sterne, "punkte": roundi(punkte), "teile": liste, "geld": geld_neu, "xp": xp_neu}


# ---------------------------------------------------------------- Aufträge

const AUFTRAG_VORLAGEN := ["fangen", "selten", "gaeste", "einsetzen", "babys", "verkaufen", "wege", "fuettern", "beliebt", "stand", "angeln"]


func _neuer_auftrag(typ: String) -> Dictionary:
	var l := level
	var ziel := 1
	var text := ""
	match typ:
		"fangen":
			ziel = 3 + l
			text = "Fange %d Tiere"
		"selten":
			ziel = 1 + l / 3
			text = "Fange %d seltene Tiere (oder noch seltenere)"
		"gaeste":
			ziel = 10 + l * 5
			text = "Habe %d Gäste gleichzeitig im Zoo"
		"einsetzen":
			ziel = 2 + l / 2
			text = "Setze %d Tiere in Gehege"
		"babys":
			ziel = 1 + l / 3
			text = "Bekomme %d Babys im Brut-Anbau" if ziel > 1 else "Bekomme %d Baby im Brut-Anbau"
		"verkaufen":
			ziel = 2 + l / 4
			text = "Verkaufe %d Tiere"
		"wege":
			ziel = 8 + l * 2
			text = "Baue %d Wegstücke"
		"fuettern":
			ziel = 3
			text = "Füttere %d-mal deine Tiere"
		"beliebt":
			ziel = max(20, (beliebtheit_gesamt() / 10 + 3) * 10)
			text = "Erreiche eine Beliebtheit von %d"
		"stand":
			ziel = 100 + l * 50
			text = "Verdiene %d $ an Ständen"
		"angeln":
			ziel = 2 + l / 4
			text = "Fange %d Fische beim Angeln"
	return {"typ": typ, "text": text % ziel, "ziel": ziel, "stand": 0, "geld": 150 + l * 75, "xp": 40 + l * 20}


func _auftraege_auffuellen() -> void:
	while auftraege.size() < 3:
		var moeglich: Array = []
		for typ in AUFTRAG_VORLAGEN:
			var schon := false
			for a in auftraege:
				if a["typ"] == typ:
					schon = true
			if typ == "angeln" and level < FischDaten.ANGEL_LEVEL:
				schon = true
			if not schon:
				moeglich.append(typ)
		auftraege.append(_neuer_auftrag(moeglich[randi() % moeglich.size()]))


## Zählt bei Aufträgen hoch (z.B. "fangen", 1).
func auftrag_ereignis(typ: String, menge: int) -> void:
	if typ in LevelZiele.ZAEHLER:
		ziel_zaehler[typ] = int(ziel_zaehler.get(typ, 0)) + menge
	for a in auftraege:
		if a["typ"] == typ and a["stand"] < a["ziel"]:
			a["stand"] = min(a["ziel"], a["stand"] + menge)
			if a["stand"] >= a["ziel"]:
				ui.meldung("Auftrag geschafft: %s! Hol dir die Belohnung unter \"Aufträge\"." % a["text"], 4.0)


## Für Aufträge mit Zielwert (z.B. Gäste gleichzeitig).
func auftrag_zustand(typ: String, wert: int) -> void:
	for a in auftraege:
		if a["typ"] == typ and a["stand"] < a["ziel"] and wert > a["stand"]:
			auftrag_ereignis(typ, wert - a["stand"])


func auftraege_fertig() -> int:
	var n := 0
	for a in auftraege:
		if a["stand"] >= a["ziel"]:
			n += 1
	return n


func auftrag_abholen(i: int) -> void:
	var a: Dictionary = auftraege[i]
	if a["stand"] < a["ziel"]:
		return
	geld += a["geld"]
	auftraege.remove_at(i)
	ui.meldung("Belohnung: +%d $ und +%d Erfahrung!" % [a["geld"], a["xp"]])
	xp_bekommen(a["xp"])
	_auftraege_auffuellen()
	speichern()


# ---------------------------------------------------------------- Brut-Anbau

## Baut einen Brut-Anbau an ein Gehege auf der aktuellen Karte.
func brut_anbau_bauen(nummer: int) -> void:
	var bau := TierDaten.bau_daten("brut")
	if welt.gehege[nummer]["brut"]:
		ui.meldung("Dieses Gehege hat schon einen Brut-Anbau.")
		return
	if level < int(bau["level"]):
		ui.meldung("Den Brut-Anbau gibt es ab Zoo-Level %d." % bau["level"])
		return
	if not welt.brut_moeglich(nummer):
		ui.meldung("Der Brut-Anbau braucht eine Ecke mit 2x2 Feldern im Gehege. Dieses Gehege ist zu schmal.")
		return
	if geld < int(bau["preis"]):
		ui.meldung("Der Brut-Anbau kostet %d $." % bau["preis"])
		return
	geld -= int(bau["preis"])
	welt.gehege[nummer]["brut"] = true
	var br: Rect2 = welt.brut_rect(nummer)
	welt.effekt_staub(Rect2i(Vector2i(br.position / welt.KACHEL), Vector2i(2, 2)))
	# Tiere, die in der Ecke stehen, machen Platz
	for tier in welt.gehege[nummer]["tiere"]:
		if welt.brut_rect(nummer).grow(14).has_point(tier["pos"]):
			tier["ziel"] = welt._zufallspunkt_fuer(nummer)
			tier["warte"] = 0.0
	ui.meldung("Brut-Anbau gebaut! Ein Männchen und ein Weibchen derselben Art bekommen hier Babys,\nwenn sie mindestens %d %% glücklich sind." % TierDaten.BRUT_GLUECK, 6.0)
	speichern()


func _brut_ereignis(e: Dictionary, karte: int) -> void:
	var name := TierDaten.name_von(e["art"])
	var wo := "" if karte == aktive_karte else " (%s)" % TierDaten.KARTEN[karte]["name"]
	match e["typ"]:
		"schwanger":
			ui.meldung("%s ist schwanger%s! Sie geht in den Brut-Anbau." % [name, wo], 4.0)
		"geboren":
			var wie: String = ["ein Baby", "Zwillinge", "Drillinge"][clampi(e["anzahl"] - 1, 0, 2)]
			ui.meldung("%s hat %s bekommen%s!" % [name, wie, wo], 4.5)
			auftrag_ereignis("babys", e["anzahl"])
			xp_bekommen(10 * e["anzahl"])
		"gross":
			kiste.append_array(e["babys"])
			var anzahl: int = e["babys"].size()
			ui.meldung(("Das Junge von %s ist groß und wartet in der Kiste%s." if anzahl == 1 else
				"Die %d Jungen von %s sind groß und warten in der Kiste%s.") % ([name, wo] if anzahl == 1 else [anzahl, name, wo]), 5.0)
			speichern()


var _voll_gemeldet := {} # Art -> true: "Unterschlupf voll" schon gemeldet


func _safari_ereignis(e: Dictionary, karte: int) -> void:
	var hier := karte == aktive_karte
	match e["typ"]:
		"gejagt":
			if hier:
				ui.meldung("Ein %s hat ein %s gefangen!" % [TierDaten.name_von(e["jaeger"]), TierDaten.name_von(e["beute"])], 3.0)
		"baby":
			ui.meldung("Safari-Nachwuchs: Ein kleines %s ist geboren!" % TierDaten.TIERE[TierDaten.basis(e["art"])]["name"], 3.5)
			auftrag_ereignis("babys", 1)
			ziel_zaehler["babys"] = int(ziel_zaehler.get("babys", 0)) + 1
			xp_bekommen(10)
			_voll_gemeldet.erase(TierDaten.basis(e["art"]))
		"abgewandert":
			var grund := "Es gab nicht genug Beute." if e["grund"] == "beute" else "Es gab nicht genug Gras."
			ui.meldung("Ein %s ist aus der Safari abgewandert! %s" % [TierDaten.name_von(e["art"]), grund], 5.0)
		"voll":
			if not _voll_gemeldet.has(e["art"]):
				_voll_gemeldet[e["art"]] = true
				ui.meldung("Die %s möchten Babys, aber ihr Unterschlupf ist voll.\nBaue noch einen Unterschlupf für sie." % TierDaten.TIERE[e["art"]]["name"], 5.0)


# ---------------------------------------------------------------- Aquariat

func hat_aquariat() -> bool:
	return not erstes_aquariat().is_empty()


## Findet ein Aquariat: [Karte, Nummer]. Zuerst auf der aktuellen Karte.
func erstes_aquariat() -> Array:
	var reihenfolge: Array = [aktive_karte]
	for i in welten.size():
		if i != aktive_karte:
			reihenfolge.append(i)
	for i in reihenfolge:
		for nummer in welten[i].staende:
			if welten[i].staende[nummer]["art"] == "aquariat":
				return [i, nummer]
	return []


func aquariat_oeffnen() -> void:
	var gefunden := erstes_aquariat()
	if gefunden.is_empty():
		ui.meldung("Baue zuerst ein Aquariat. Du findest es im Baumenü unter \"Spezial\".")
		return
	if gefunden[0] != aktive_karte:
		karte_wechseln(gefunden[0])
	ui.zeige_aquariat(gefunden[1])


## Baut ein weiteres Becken an (bis zu 6).
func aquariat_ausbauen(nummer: int) -> void:
	var becken: Array = welt.staende[nummer]["becken"]
	var i := becken.size()
	if i >= FischDaten.BECKEN_MAX:
		return
	if level < FischDaten.BECKEN_LEVEL[i]:
		ui.meldung("Becken %d gibt es ab Zoo-Level %d." % [i + 1, FischDaten.BECKEN_LEVEL[i]])
		return
	var preis: int = FischDaten.BECKEN_PREISE[i]
	if geld < preis:
		ui.meldung("Becken %d kostet %d $." % [i + 1, preis])
		return
	geld -= preis
	becken.append([])
	ui.meldung("Becken %d angebaut! Jetzt passen noch mehr Fische hinein." % (i + 1))
	speichern()


func fisch_einsetzen(nummer: int, becken_nr: int, art: String) -> void:
	var becken: Array = welt.staende[nummer]["becken"][becken_nr]
	if becken.size() >= FischDaten.BECKEN_PLAETZE:
		ui.meldung("Dieses Becken ist voll (maximal %d Fische)." % FischDaten.BECKEN_PLAETZE)
		return
	if not fisch_eimer.has(art):
		return
	fisch_eimer.erase(art)
	becken.append(art)
	auftrag_ereignis("einsetzen", 1)
	if not welt.rect_am_weg(welt.staende[nummer]["rect"]):
		ui.meldung("%s schwimmt jetzt im Becken. Baue einen Weg zum Aquariat, damit Gäste kommen!" % FischDaten.name_von(art), 4.5)
	else:
		ui.meldung("%s schwimmt jetzt im Becken!" % FischDaten.name_von(art))
	speichern()


## Holt einen Fisch aus dem Becken. Verkauft ihn oder legt ihn zurück in den Eimer.
func fisch_aus_becken(nummer: int, becken_nr: int, index: int, verkaufen: bool) -> void:
	var becken: Array = welt.staende[nummer]["becken"][becken_nr]
	if index < 0 or index >= becken.size():
		return
	var art: String = becken[index]
	becken.remove_at(index)
	if verkaufen:
		geld += FischDaten.preis_von(art)
		auftrag_ereignis("verkaufen", 1)
		ui.meldung("%s verkauft für %d $." % [FischDaten.name_von(art), FischDaten.preis_von(art)])
	else:
		fisch_eimer.append(art)
		ui.meldung("%s ist jetzt im Eimer." % FischDaten.name_von(art))
	speichern()


func fisch_verkaufen(art: String) -> void:
	if not fisch_eimer.has(art):
		return
	fisch_eimer.erase(art)
	geld += FischDaten.preis_von(art)
	auftrag_ereignis("verkaufen", 1)
	ui.meldung("%s verkauft für %d $." % [FischDaten.name_von(art), FischDaten.preis_von(art)])
	speichern()


# ---------------------------------------------------------------- Angeln

func angeln_starten() -> void:
	if level < FischDaten.ANGEL_LEVEL:
		ui.meldung("Angeln gibt es ab Zoo-Level %d." % FischDaten.ANGEL_LEVEL)
		return
	if geld < FischDaten.ANGEL_PREIS:
		ui.meldung("Angeln kostet %d $." % FischDaten.ANGEL_PREIS)
		return
	geld -= FischDaten.ANGEL_PREIS
	var bonus := serien_bonus()
	if ist_nacht():
		bonus *= 1.5 # nachts beißen seltene Fische öfter
	var mit_koeder := koeder_an and koeder > 0
	if mit_koeder:
		koeder -= 1
		bonus *= 2.0
	var fisch := FischDaten.zufallsfisch(bonus)
	ui.starte_angeln(fisch, {"koeder": mit_koeder, "regen": regnet()})


## Wird aufgerufen, wenn ein Fisch an Land gezogen wurde.
func fisch_gefangen(art: String) -> Dictionary:
	fisch_eimer.append(art)
	serie += 1
	var neu := not fische_entdeckt.has(art)
	fische_entdeckt[art] = true
	xp_bekommen(TierDaten.FANG_XP[FischDaten.seltenheit_von(art)] + (50 if neu else 0))
	auftrag_ereignis("angeln", 1)
	auftrag_ereignis("fangen", 1)
	if FischDaten.seltenheit_von(art) >= 1:
		auftrag_ereignis("selten", 1)
	var belohnung := 0
	if not ozean_belohnt and fische_entdeckt.size() >= FischDaten.FISCHE.size():
		ozean_belohnt = true
		belohnung = FischDaten.OZEAN_BELOHNUNG
		geld += belohnung
	speichern()
	return {"neu": neu, "belohnung": belohnung, "serie": serie}


# ---------------------------------------------------------------- Aktionen

func modus_setzen(neuer_modus: String) -> void:
	modus = neuer_modus
	if modus != "gehege":
		welt.entwurf.clear()
		welt.entwurf_fehler = ""
	welt.vorschau_an = false
	welt.zieh_an = false
	_zieht = false
	if modus != "bauen":
		welt.auswahl = {}
	welt.markiere_gehege = modus == "einsetzen"
	welt.markiere_art = kiste[einsetz_index] if modus == "einsetzen" and einsetz_index >= 0 and einsetz_index < kiste.size() else ""
	ui.modus_anzeigen(modus)



# ---------------------------------------------------------------- Gehege gestalten

func gestalten_starten(nummer: int) -> void:
	if not welt.gehege.has(nummer):
		return
	modus_setzen("ansehen")
	welt.gestalten_gehege = nummer
	modus = "gestalten"
	var r: Rect2i = welt.gehege[nummer]["rect"]
	var mitte: Vector2 = (Vector2(r.position) + Vector2(r.size) * 0.5) * welt.KACHEL
	# Gehege etwas über die Bildschirmmitte, damit die Leiste unten nichts verdeckt
	kamera.zoom = Vector2.ONE * max(kamera.zoom.x, 1.0)
	kamera.position = welt.bild(mitte) + Vector2(0, 110) / kamera.zoom
	_kamera_begrenzen()
	ui.modus_anzeigen("gestalten")
	ui.zeige_gestalten(nummer)


func gestalten_beenden() -> void:
	var nummer: int = welt.gestalten_gehege
	welt.gestalten_gehege = -1
	ui.verstecke_gestalten()
	modus_setzen("ansehen")
	speichern()
	if welt.gehege.has(nummer):
		ui.zeige_gehege_info(nummer)


func gestalten_werkzeug_setzen(w: String) -> void:
	gestalten_werkzeug = w
	ui.gestalten_aktualisieren()


## Boden kann man mit dem Finger malen, Dinge setzt man einzeln.
func _gestalten_malt() -> bool:
	return modus == "gestalten" and gestalten_werkzeug.begins_with("boden:")


func _gestalten_malen(bildschirm_pos: Vector2) -> void:
	var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(bildschirm_pos))
	if p != _letzte_weg_kachel:
		_letzte_weg_kachel = p
		_gestalten_tippen(p, true)


func _gestalten_tippen(p: Vector2i, leise := false) -> void:
	var nummer: int = welt.gestalten_gehege
	if not welt.gehege.has(nummer):
		return
	var g: Dictionary = welt.gehege[nummer]
	var r: Rect2i = g["rect"]
	if not r.has_point(p):
		if not leise:
			ui.meldung("Tippe in das Gehege mit dem goldenen Rahmen. Fertig? Dann tippe auf \"Fertig\".")
		return
	var i: int = welt.gehege_index(nummer, p)
	if not welt.gestaltbare_kacheln(nummer).has(i):
		if not leise:
			ui.meldung("Dort steht der Brut-Anbau.")
		return
	var art_im_gehege: String = welt.gehege_art(nummer)
	if gestalten_werkzeug == "entfernen":
		if g["objekte"].has(i):
			var typ: String = g["objekte"][i]
			var zurueck: int = Gestaltung.OBJEKTE[typ]["preis"] / 2
			g["objekte"].erase(i)
			geld += zurueck
			welt.effekt_muenze(welt.mitte_von(p), "+%d $" % zurueck)
		elif not leise:
			ui.meldung("Hier steht nichts. Tippe auf einen Baum, Felsen oder eine Hütte.")
	elif gestalten_werkzeug.begins_with("boden:"):
		var typ: String = gestalten_werkzeug.get_slice(":", 1)
		if g["boden"][i] == typ:
			return
		if typ == "wasser" and i == welt.napf_kachel(nummer):
			if not leise:
				ui.meldung("Hier steht der Futternapf, da passt kein Wasser hin.")
			return
		if typ == "wasser" and g["objekte"].has(i):
			if not leise:
				ui.meldung("Erst das Ding entfernen, dann kannst du hier Wasser machen.")
			return
		var preis: int = Gestaltung.BODEN[typ]["preis"]
		if geld < preis:
			ui.meldung("Nicht genug Geld!")
			return
		geld -= preis
		g["boden"][i] = typ
	else:
		var typ: String = gestalten_werkzeug.get_slice(":", 1)
		if g["objekte"].get(i, "") == typ:
			return
		if g["objekte"].has(i):
			ui.meldung("Hier steht schon etwas. Nimm \"Entfernen\", um Platz zu machen.")
			return
		if g["boden"][i] == "wasser":
			ui.meldung("Das kann nicht ins Wasser.")
			return
		if i == welt.napf_kachel(nummer):
			ui.meldung("Hier steht der Futternapf.")
			return
		if g["objekte"].size() >= maxi(5, welt.gehege_flaeche(nummer) * 9 / 16):
			ui.meldung("Das Gehege ist voll genug. Die Tiere brauchen auch Platz zum Laufen!")
			return
		var preis: int = Gestaltung.OBJEKTE[typ]["preis"]
		if geld < preis:
			ui.meldung("Nicht genug Geld!")
			return
		geld -= preis
		g["objekte"][i] = typ
		welt.effekt_staub(Rect2i(p, Vector2i.ONE))
	if gestalten_werkzeug != "entfernen":
		welt.neuheit_auffrischen(nummer, 0.04) # Umgestalten macht das Gehege wieder spannend
	_tiere_umsetzen(nummer)
	ui.gestalten_aktualisieren()


## Tiere, die jetzt auf einem Baum oder im Wasser stehen würden, suchen sich einen neuen Platz.
func _tiere_umsetzen(nummer: int) -> void:
	var g: Dictionary = welt.gehege[nummer]
	var r: Rect2i = g["rect"]
	for tier in g["tiere"]:
		for schluessel in ["pos", "ziel"]:
			var k := Vector2i((tier[schluessel] / welt.KACHEL).floor()) - r.position
			var i: int = clampi(k.y, 0, r.size.y - 1) * r.size.x + clampi(k.x, 0, r.size.x - 1)
			if not welt.begehbar(nummer, i, tier["art"]):
				var neu: Vector2 = welt._zufallspunkt_fuer(nummer, tier["art"])
				tier["ziel"] = neu
				if schluessel == "pos":
					tier["pos"] = neu


func gestalten_vorlage() -> void:
	var nummer: int = welt.gestalten_gehege
	var art: String = welt.gehege_art(nummer)
	if art == "":
		return
	var g: Dictionary = welt.gehege[nummer]
	var v: Dictionary = welt.vorlage_fuer(nummer, art)
	var preis := Gestaltung.vorlage_preis(g["boden"], g["objekte"], v)
	if geld < preis:
		ui.meldung("Dafür brauchst du %d $." % preis)
		return
	geld -= preis
	welt.einrichtung_setzen(nummer, v["boden"], v["objekte"])
	ui.meldung("Fertig eingerichtet! Lebensraum passt jetzt zu %d %%." % welt.lebensraum_wert(nummer), 2.5)
	ui.gestalten_aktualisieren()


# ---------------------------------------------------------------- Expeditionen

## Jeder Fang in Folge macht seltene Tiere wahrscheinlicher (bis Serie 10).
func serien_bonus() -> float:
	return 1.0 + 0.15 * min(serie, 10)


func koeder_kaufen() -> void:
	if geld < KOEDER_PREIS:
		ui.meldung("Ein Köder kostet %d $." % KOEDER_PREIS)
		return
	geld -= KOEDER_PREIS
	koeder += 1


func netz_kaufen() -> void:
	if geld < NETZ_PREIS:
		ui.meldung("Ein Netz kostet %d $." % NETZ_PREIS)
		return
	geld -= NETZ_PREIS
	netze += 1


func tier_koeder_kaufen(stufe: int) -> void:
	if stufe > TierDaten.hoechste_stufe():
		ui.meldung("%s Tiere findest du erst mit dem Skill \"%s\"." % [TierDaten.SELTENHEIT_NAMEN[stufe], "Spurenleser" if stufe == 2 else "Legenden-Jäger"])
		return
	var preis: int = TIER_KOEDER_PREIS[stufe]
	if geld < preis:
		ui.meldung("Dieser Köder kostet %d $." % preis)
		return
	geld -= preis
	tier_koeder[stufe] += 1
	speichern()


## Alle Tiere in Gehegen, auf denen man reiten kann (jede Art nur einmal).
## Mamas im Brut-Anbau bleiben zu Hause.
func reittiere() -> Array:
	var liste: Array = []
	for w in welten:
		for nummer in w.gehege:
			for t in w.gehege[nummer]["tiere"]:
				if t["phase"] == "" and not liste.has(t["art"]):
					liste.append(t["art"])
	return liste


## Expedition: Zuerst wählt man ein Reittier aus dem Zoo, dann startet der Lasso-Ritt.
func expedition_starten(gebiet: int) -> void:
	var kosten: int = TierDaten.GEBIETE[gebiet]["kosten"]
	if not freigeschaltet[gebiet]:
		ui.meldung("Schalte zuerst die Karte %s frei." % TierDaten.KARTEN[gebiet]["name"])
		return
	if geld < kosten:
		ui.meldung("Nicht genug Geld!")
		return
	if reittiere().is_empty():
		ui.meldung("Du brauchst ein Tier in einem Gehege, auf dem du reiten kannst.\nTiere in der Kiste können nicht mit.", 4.5)
		return
	ui.zeige_reittier_wahl(gebiet)


func ritt_starten(gebiet: int, reittier: String, taeglich := false) -> void:
	var kosten: int = 0 if taeglich else TierDaten.GEBIETE[gebiet]["kosten"]
	if taeglich and not taegliche_verfuegbar():
		ui.meldung("Die tägliche Expedition gibt es morgen wieder.")
		return
	if geld < kosten:
		ui.meldung("Nicht genug Geld!")
		return
	geld -= kosten
	var stufe := -1
	# Bei der täglichen Expedition sind sowieso nur sehr seltene Tiere unterwegs
	if not taeglich and koeder_wahl >= 0 and tier_koeder[koeder_wahl] > 0:
		stufe = koeder_wahl
		tier_koeder[stufe] -= 1
		if tier_koeder[stufe] <= 0:
			koeder_wahl = -1
	var mit_netz := netz_an and netze > 0
	ui.schliesse_fenster()
	ui.ritt.starten(gebiet, reittier, stufe, mit_netz, taeglich)
	speichern()


## Das Netz hat beim Ritt gerettet und ist jetzt verbraucht.
func netz_verbraucht() -> void:
	netze = max(0, netze - 1)
	speichern()


func ritt_ergebnis(gefangen: Array, strecke: float) -> void:
	xp_bekommen(int(strecke / 40.0))
	if gefangen.is_empty():
		serie = 0
	speichern()


func ritt_beendet() -> void:
	ui.aktualisieren()


## (Alt) Spurensuche-Expedition, wird nicht mehr benutzt.
func _alte_expedition_starten(gebiet: int) -> void:
	var kosten: int = TierDaten.GEBIETE[gebiet]["kosten"]
	if not freigeschaltet[gebiet]:
		ui.meldung("Schalte zuerst die Karte %s frei." % TierDaten.KARTEN[gebiet]["name"])
		return
	if geld < kosten:
		ui.meldung("Nicht genug Geld!")
		return
	geld -= kosten
	var bonus := serien_bonus()
	var schimmer := TierDaten.schimmer_chance()
	var mit_koeder := koeder_an and koeder > 0
	if mit_koeder:
		koeder -= 1
		bonus *= 2.0
		schimmer = TierDaten.schimmer_chance() / 2
	var mit_netz := netz_an and netze > 0
	if mit_netz:
		netze -= 1
	# Drei Fährten, jede führt zu einem anderen Tier
	var kandidaten: Array = []
	for i in 3:
		kandidaten.append(TierDaten.zufallstier(gebiet, bonus, 0, schimmer))
	ui.starte_spurensuche(kandidaten, TierDaten.GEBIETE[gebiet]["name"],
		{"netz": mit_netz, "koeder": mit_koeder, "taeglich": false})


func taegliche_verfuegbar() -> bool:
	return taeglich_datum != Time.get_date_string_from_system()


## Einmal am Tag gratis: garantiert ein sehr seltenes oder legendäres Tier.
func taegliche_starten() -> void:
	if not taegliche_verfuegbar():
		ui.meldung("Die tägliche Expedition gibt es morgen wieder.")
		return
	var offene: Array = []
	for i in freigeschaltet.size():
		if freigeschaltet[i]:
			offene.append(i)
	var gebiet: int = offene[randi() % offene.size()]
	if reittiere().is_empty():
		ui.meldung("Du brauchst ein Tier in einem Gehege, auf dem du reiten kannst.\nTiere in der Kiste können nicht mit.", 4.5)
		return
	ui.zeige_reittier_wahl(gebiet, true)


## Wird aufgerufen, wenn das Tier im Minispiel angetippt wurde.
func tier_gefangen(art: String, kontext := {}) -> Dictionary:
	kiste.append(art)
	serie += 1
	var b := TierDaten.basis(art)
	var neu := not entdeckt.has(b)
	entdeckt[b] = true
	xp_bekommen(TierDaten.FANG_XP[TierDaten.seltenheit_von(art)] * TierDaten.VARIANTE_FAKTOR[TierDaten.variante(art)] + (50 if neu else 0))
	auftrag_ereignis("fangen", 1)
	if TierDaten.seltenheit_von(art) >= 1:
		auftrag_ereignis("selten", 1)
	if kontext.get("taeglich", false):
		taeglich_datum = Time.get_date_string_from_system()
	var belohnung := _album_pruefen(TierDaten.biom_von(art))
	speichern()
	return {"neu": neu, "belohnung": belohnung, "serie": serie}


func fang_verpasst(_kontext := {}) -> void:
	serie = 0
	speichern()


## Ist das Album eines Bioms komplett? Dann gibt es ein goldenes Tier und Geld.
func _album_pruefen(b: int) -> String:
	if album_belohnt[b]:
		return ""
	var liste: Array = TierDaten.GEBIETE[b]["tiere"]
	for art in liste:
		if not entdeckt.has(art):
			return ""
	album_belohnt[b] = true
	var gold: String = TierDaten.mit_geschlecht(liste[randi() % liste.size()] + "*g")
	kiste.append(gold)
	geld += ALBUM_BELOHNUNG
	return gold


func tier_zum_einsetzen(index: int) -> void:
	if index < 0 or index >= kiste.size():
		return
	var art: String = kiste[index]
	var biom := TierDaten.biom_von(art)
	if not freigeschaltet[biom]:
		ui.meldung("%s kann nur in %s leben. Schalte die Karte zuerst frei." % [TierDaten.name_von(art), TierDaten.KARTEN[biom]["name"]], 4.0)
		return
	ui.schliesse_fenster()
	if biom != aktive_karte:
		karte_wechseln(biom)
	if welt.safari and welt.unterschluepfe().is_empty():
		ui.meldung("Baue zuerst einen Unterschlupf in der Safari!")
		modus_setzen("unterschlupf")
		return
	if not welt.safari and welt.gehege.is_empty():
		ui.meldung("Baue zuerst ein Gehege in %s!" % TierDaten.KARTEN[biom]["name"])
		modus_setzen("gehege")
		return
	einsetz_index = index
	modus_setzen("einsetzen")
	ui.meldung("Wohin soll der/die %s?" % TierDaten.name_von(kiste[index]))


func _tippen(bildschirm_pos: Vector2) -> void:
	var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(bildschirm_pos))
	match modus:
		"ansehen":
			var aus: int = welt.ausbrecher_bei(bildschirm_zu_welt(bildschirm_pos))
			if aus >= 0:
				var name: String = TierDaten.TIERE[TierDaten.basis(welt.ausbrecher[aus]["art"])]["name"]
				if welt.einfangen(aus):
					ui.meldung("Eingefangen! %s ist wieder im Gehege." % name, 2.5)
				else:
					ui.meldung("Eingefangen! %s wartet in der Kiste, weil das Gehege weg ist." % name, 3.0)
				xp_bekommen(10)
				return
			var nummer: int = welt.gehege_bei(p)
			if welt.safari and welt.stand_bei(p) < 0 and welt.wildtier_bei(bildschirm_zu_welt(bildschirm_pos)) >= 0:
				ui.zeige_safari(-1)
			elif nummer >= 0:
				ui.zeige_gehege_info(nummer)
			elif welt.stand_bei(p) >= 0:
				var stand: Dictionary = welt.staende[welt.stand_bei(p)]
				var bau := TierDaten.bau_daten(stand["art"])
				if stand.get("kaputt", false):
					ui.zeige_reparatur(welt.stand_bei(p))
				elif stand["art"] == "aquariat":
					ui.zeige_aquariat(welt.stand_bei(p))
				elif stand.has("plaetze"):
					ui.zeige_haus(welt.stand_bei(p))
				elif stand["art"] == "unterschlupf":
					ui.zeige_safari(welt.stand_bei(p))
				elif bau.has("impuls"):
					ui.meldung("%s: Gäste kaufen im Vorbeigehen für %d $. Bisher %d $ verdient.%s" % [bau["name"], impuls_preis(stand["art"]), stand["verdient"],
						"" if welt.rect_am_weg(stand["rect"]) else "\nEs fehlt noch ein Weg daneben!"])
				elif stand["art"] == "restaurant":
					ui.meldung("Restaurant: Ein Essen kostet %d $ (doppelter Imbiss-Preis). Bisher %d $ verdient.%s" % [preis("essen") * 2, stand["verdient"],
						"" if welt.rect_am_weg(stand["rect"]) else "\nEs fehlt noch ein Weg daneben!"])
				elif stand["art"] == "spielplatz":
					ui.meldung("Spielplatz: Kinder, die vorbeikommen, bekommen richtig gute Laune.")
				elif stand["art"] == "pavillon":
					ui.meldung("Pavillon: Müde Gäste ruhen sich hier aus. Tiere daneben sind %d Punkte glücklicher." % bau["deko"])
				elif bau.has("einnahme"):
					var am_weg: bool = welt.rect_am_weg(stand["rect"])
					ui.meldung("%s: Preis %d $ (%s), bisher %d $ verdient.%s" % [bau["name"], preis(stand["art"]), preis_meinung(stand["art"]), stand["verdient"],
						"" if am_weg else "\nEs fehlt noch ein Weg daneben!"])
				elif stand["art"] == "toilette":
					ui.meldung("Toilette: Gäste, die mal müssen, gehen hierhin.%s" % ("" if welt.rect_am_weg(stand["rect"]) else "\nEs fehlt noch ein Weg daneben!"))
				elif stand["art"] == "muelleimer":
					ui.meldung("Mülleimer: Gäste in der Nähe werfen ihren Müll hier hinein.")
				elif stand["art"] == "bank":
					ui.meldung("Parkbank: Müde Gäste ruhen sich hier aus. Tiere daneben sind %d Punkte glücklicher." % bau["deko"])
				else:
					ui.meldung("%s: macht Tiere in Gehegen daneben %d Punkte glücklicher." % [bau["name"], bau["deko"]])
			elif welt.tore.has(p):
				if freigeschaltet[welt.tore[p]]:
					karte_wechseln(welt.tore[p])
				else:
					ui.zeige_karten()
			elif p == welt.eingang and aktive_karte != 0:
				karte_wechseln(TierDaten.KARTEN[aktive_karte]["eltern"])
		"weg":
			_weg_bauen(p)
		"pfad":
			_weg_bauen(p, true)
		"spur":
			_weg_bauen(p)
		"bauen":
			_verschieben_tippen(p)
		"abriss":
			_abreissen(p)
		"einsetzen":
			_einsetzen(p)
		"gestalten":
			_gestalten_tippen(p)
		_:
			if modus.begins_with("boden_"):
				_boden_malen(p)
			elif modus in BAU_MODI:
				_platzieren(modus, p)


## Boden auf der Wiese malen (Modus "boden_sand" usw.).
func _boden_malen(p: Vector2i) -> void:
	var bau := TierDaten.bau_daten(modus)
	var kosten: int = int(bau.get("preis", 0))
	if geld < kosten:
		ui.meldung("Nicht genug Geld!")
		return
	if welt.boden_malen(p, modus.trim_prefix("boden_")):
		geld -= kosten


func _weg_bauen(p: Vector2i, pfad := false) -> void:
	if not welt.kann_weg_bauen(p, pfad):
		return
	var kosten := PFAD_KOSTEN if pfad else (SPUR_KOSTEN if welt.safari else WEG_KOSTEN)
	if geld < kosten:
		ui.meldung("Nicht genug Geld für einen Weg!")
		return
	var war_pfad: bool = welt.pfade.has(p)
	if welt.weg_bauen(p, pfad):
		geld -= kosten
		if not war_pfad:
			auftrag_ereignis("wege", 1)


## Kleintierhaus/Gewächshaus: ein Tier oder Samen kaufen und in den ersten freien Platz setzen.
func haus_kaufen(nummer: int, art: String) -> String:
	if not welt.staende.has(nummer):
		return "Das Haus gibt es nicht mehr."
	var stand: Dictionary = welt.staende[nummer]
	var haus: String = stand["art"]
	var stufe := Haeuser.stufe_von(haus, art)
	if level < Haeuser.STUFE_LEVEL[stufe]:
		return "%s gibt es ab Zoo-Level %d." % [Haeuser.name_von(haus, art), Haeuser.STUFE_LEVEL[stufe]]
	var preis := Haeuser.preis_von(haus, art)
	if geld < preis:
		return "Nicht genug Geld! Das kostet %d $." % preis
	for platz in stand["plaetze"]:
		if platz["art"] == "":
			platz["art"] = art
			platz["wachs"] = 0.0
			buchen("unterhalt", -preis)
			xp_bekommen(5 + stufe * 10)
			return ""
	return "Alle %d Plätze sind belegt. Tippe auf einen Platz, um ihn frei zu machen." % Haeuser.PLAETZE


## Einen Platz frei machen: Tiere werden für die Hälfte verkauft, Pflanzen kommen weg.
func haus_leeren(nummer: int, i: int) -> int:
	if not welt.staende.has(nummer):
		return 0
	var stand: Dictionary = welt.staende[nummer]
	var platz: Dictionary = stand["plaetze"][i]
	if platz["art"] == "":
		return 0
	var zurueck := Haeuser.preis_von(stand["art"], platz["art"]) / 2 if stand["art"] == "kleintierhaus" else 0
	geld += zurueck
	platz["art"] = ""
	platz["wachs"] = 0.0
	return zurueck


## Warum kann man das noch nicht bauen? "" = man kann.
func bau_sperre(bau_id: String) -> String:
	var bau := TierDaten.bau_daten(bau_id)
	if level < int(bau.get("level", 1)):
		return "ab Level %d" % bau["level"]
	var skill: String = bau.get("skill", "")
	if skill != "" and not Skills.hat(skill):
		return "Skill \"%s\" lernen" % Skills.daten(skill)["name"]
	return ""


## Gehege und Stände: erst tippen = Vorschau, nochmal tippen = bauen.
func _platzieren(bau_id: String, p: Vector2i) -> void:
	var bau := TierDaten.bau_daten(bau_id)
	var preis: int = bau["preis"]
	var sperre := bau_sperre(bau_id)
	if sperre != "":
		ui.meldung("%s: %s" % [bau["name"], sperre])
		return
	if bau.get("safari", "") == "nein" and welt.safari:
		ui.meldung("In der Safari gibt es keine Gehege und keine Fußwege.\nBaue Unterschlüpfe und eine Jeep-Spur.")
		return
	if bau.get("safari", "") == "nur" and not welt.safari:
		ui.meldung("%s gibt es nur in der Safari (Savanne)." % bau["name"])
		return
	if bau_id == "gehege":
		_entwurf_feld(p, not welt.entwurf.has(p), true)
		return
	if bau_id == "brut":
		# Der Brut-Anbau wird an ein Gehege angebaut: einfach auf das Gehege tippen
		var g: int = welt.gehege_bei(p)
		if g < 0:
			ui.meldung("Tippe auf ein Gehege, an das der Brut-Anbau soll.")
		else:
			brut_anbau_bauen(g)
		return
	if welt.vorschau_an and welt.vorschau_ok and welt.vorschau_rect.has_point(p):
		if geld < preis:
			ui.meldung("Nicht genug Geld! %s kostet %d $." % [bau["name"], preis])
			return
		var nummer: int = welt.stand_bauen(welt.vorschau_rect, bau_id)
		welt.vorschau_an = false
		if nummer < 0:
			return
		geld -= preis
		if bau.has("deko"):
			ui.meldung("%s gebaut! Tiere in Gehegen daneben werden glücklicher." % bau["name"])
		elif bau_id == "unterschlupf":
			ui.meldung("Unterschlupf gebaut! Setze jetzt ein Tier aus der Kiste ein.\nIn jeden Unterschlupf passt nur eine Tierart.", 4.5)
		elif bau_id == "kleintierhaus" and welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("Kleintierhaus gebaut! Tippe es an, um Tiere für die Terrarien zu kaufen.", 5.0)
		elif bau_id == "gewaechshaus" and welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("Gewächshaus gebaut! Tippe es an, um Samen zu pflanzen. Blühende Pflanzen locken Gäste an.", 5.0)
		elif bau_id == "aquariat" and welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("Aquariat gebaut! Tippe es an, um hineinzugehen. Fische fängst du beim Angeln (Expedition).", 5.0)
		elif not welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("%s gebaut! Jetzt fehlt noch ein Weg daneben." % bau["name"])
		else:
			ui.meldung("%s gebaut! %s" % [bau["name"], bau["text"].get_slice(".", 0) + "."])
		return
	welt.vorschau_rect = welt.rect_bei(p, bau["groesse"])
	_vorschau_pruefen(bau_id)


## Prüft die Vorschau und sagt, was sie kostet.
func _vorschau_pruefen(bau_id: String) -> void:
	var bau := TierDaten.bau_daten(bau_id)
	var preis: int = bau["preis"]
	welt.vorschau_ok = welt.kann_platzieren(welt.vorschau_rect, {})
	welt.vorschau_an = true
	if not welt.vorschau_ok:
		ui.meldung("Hier ist kein Platz. %s braucht %dx%d freie Wiese." % [bau["name"], bau["groesse"], bau["groesse"]])
	elif geld < preis:
		ui.meldung("%s kostet %d $." % [bau["name"], preis])


## Verschiebe-Modus: Tippe etwas an, dann tippe dorthin, wo es hin soll (oder ziehe es).
func _verschieben_tippen(p: Vector2i) -> void:
	var obj: Dictionary = welt.objekt_bei(p)
	if not welt.auswahl.is_empty():
		var rect: Rect2i = welt.objekt_rect(welt.auswahl)
		if rect.has_point(p):
			welt.auswahl = {}
			return
		if obj.is_empty():
			var ziel := Vector2i(clampi(p.x - rect.size.x / 2, 0, welt.BREITE - rect.size.x), clampi(p.y - rect.size.y / 2, 0, welt.HOEHE - rect.size.y))
			if welt.verschieben(welt.auswahl, ziel):
				ui.meldung("Verschoben!", 1.5)
			else:
				ui.meldung("Dort ist kein Platz.")
			return
	if obj.is_empty():
		ui.meldung("Tippe auf ein Gehege, einen Stand oder einen Weg, um es zu verschieben.")
		return
	welt.auswahl = obj
	ui.meldung("Ausgewählt. Tippe auf eine freie Stelle oder ziehe es dorthin.", 3.0)


func _abreissen(p: Vector2i) -> void:
	var ergebnis: Dictionary = welt.abreissen(p)
	if ergebnis.has("fehler"):
		ui.meldung(ergebnis["fehler"])
	elif ergebnis.get("was") == "weg":
		geld += (PFAD_KOSTEN if ergebnis.get("pfad", false) else (SPUR_KOSTEN if welt.safari else WEG_KOSTEN)) / 2
	elif ergebnis.get("was") == "gehege":
		geld += welt.gehege_preis(int(ergebnis.get("flaeche", 16))) / 2
		kiste.append_array(ergebnis["tiere"])
		if not ergebnis["tiere"].is_empty():
			ui.meldung("Die Tiere sind zurück in der Kiste.")
	elif ergebnis.get("was") == "stand":
		geld += int(TierDaten.bau_daten(ergebnis["art"])["preis"]) / 2
		if not ergebnis.get("fische", []).is_empty():
			fisch_eimer.append_array(ergebnis["fische"])
			ui.meldung("Die Fische sind zurück im Eimer.")
		if not ergebnis.get("tiere", []).is_empty():
			kiste.append_array(ergebnis["tiere"])
			ui.meldung("Die Tiere aus dem Unterschlupf sind zurück in der Kiste.")


func _einsetzen(p: Vector2i) -> void:
	if welt.safari:
		_safari_einsetzen(p)
		return
	var nummer: int = welt.gehege_bei(p)
	if nummer < 0:
		ui.meldung("Tippe auf ein Gehege.")
		return
	if welt.freie_plaetze(nummer) <= 0:
		ui.meldung("Dieses Gehege ist voll (maximal %d Tiere). Größere Gehege haben mehr Platz." % welt.gehege_plaetze(nummer))
		return
	if einsetz_index < 0 or einsetz_index >= kiste.size():
		modus_setzen("ansehen")
		return
	var art: String = kiste[einsetz_index]
	if TierDaten.biom_von(art) != welt.biom:
		ui.meldung("%s kann nur in %s leben." % [TierDaten.name_von(art), TierDaten.biom_name(art)])
		return
	if not welt.passt_ins_gehege(nummer, art):
		ui.meldung("In jedem Gehege lebt nur eine Tierart. Hier wohnen schon: %s.\nBaue ein neues Gehege für dein Tier." % TierDaten.TIERE[welt.gehege_art(nummer)]["name"], 4.5)
		return
	var erstes: bool = welt.gehege[nummer]["tiere"].is_empty()
	kiste.remove_at(einsetz_index)
	welt.tier_einsetzen(nummer, art)
	auftrag_ereignis("einsetzen", 1)
	einsetz_index = -1
	if not karte_verbunden(aktive_karte):
		ui.meldung("%s ist eingezogen. Diese Karte ist noch nicht verbunden: Baue einen Weg bis zum Tor!" % TierDaten.name_von(art), 5.0)
	elif erstes:
		ui.meldung("%s ist eingezogen! Tippe auf das Gehege und dann auf \"Gestalten\",\num es so einzurichten, wie es sich die Tiere wünschen." % TierDaten.name_von(art), 5.5)
	elif welt.gehege_sichtbar(nummer):
		ui.meldung("%s ist eingezogen! Gäste kommen jetzt öfter." % TierDaten.name_von(art))
	else:
		ui.meldung("%s ist eingezogen. Baue einen Weg zum Gehege, damit Gäste kommen!" % TierDaten.name_von(art), 4.5)
	modus_setzen("ansehen")
	speichern()


func _safari_einsetzen(p: Vector2i) -> void:
	if einsetz_index < 0 or einsetz_index >= kiste.size():
		modus_setzen("ansehen")
		return
	var art: String = kiste[einsetz_index]
	if TierDaten.biom_von(art) != welt.biom:
		ui.meldung("%s kann nur in %s leben." % [TierDaten.name_von(art), TierDaten.biom_name(art)])
		return
	var nummer: int = welt.stand_bei(p)
	var problem: String = welt.unterschlupf_problem(nummer, art)
	if problem != "":
		ui.meldung(problem, 4.0)
		return
	kiste.remove_at(einsetz_index)
	welt.wildtier_einsetzen(nummer, art)
	auftrag_ereignis("einsetzen", 1)
	einsetz_index = -1
	if Safari.fleischfresser(art):
		ui.meldung("%s läuft jetzt frei herum! Löwen jagen Zebras, Strauße, Büffel, Giraffen und Flamingos.\nAchte darauf, dass genug Beute da ist." % TierDaten.name_von(art), 5.5)
	else:
		ui.meldung("%s läuft jetzt frei herum und frisst Gras.\nTippe auf den Unterschlupf, um das Ökosystem zu sehen." % TierDaten.name_von(art), 5.0)
	modus_setzen("ansehen")
	speichern()


func safari_tiere_holen(art: String) -> void:
	var tiere: Array = welt.wildtiere_holen(art)
	kiste.append_array(tiere)
	ui.meldung("%d %s in der Kiste." % [tiere.size(), "Tier ist" if tiere.size() == 1 else "Tiere sind"], 2.5)
	speichern()


# ---------------------------------------------------------------- Kamera & Finger

func bildschirm_zu_welt(pos: Vector2) -> Vector2:
	var sichtbar := get_viewport().get_visible_rect().size
	return kamera.position + (pos - sichtbar / 2.0) / kamera.zoom


func _kamera_begrenzen() -> void:
	var grenzen: Rect2 = welt.bild_grenzen().grow(200)
	kamera.position = kamera.position.clamp(grenzen.position, grenzen.end)


func _zoomen(faktor: float, um_punkt: Vector2) -> void:
	var vorher := bildschirm_zu_welt(um_punkt)
	var z := clampf(kamera.zoom.x * faktor, ZOOM_MIN, ZOOM_MAX)
	kamera.zoom = Vector2(z, z)
	var nachher := bildschirm_zu_welt(um_punkt)
	kamera.position += vorher - nachher
	_kamera_begrenzen()


## Gehege-Entwurf: Feld dazu (an = true) oder weg. "tippen": einzelnes Antippen mit Meldung.
func _entwurf_feld(p: Vector2i, an: bool, tippen := false) -> void:
	if welt.safari:
		ui.meldung("In der Safari gibt es keine Gehege. Baue Unterschlüpfe.")
		return
	if an:
		if not welt.felder_frei([p]):
			if tippen:
				ui.meldung("Hier ist keine freie Wiese. Male das Gehege auf die Wiese.", 2.5)
			return
		if welt.entwurf.size() >= welt.gehege_max():
			if tippen:
				ui.meldung("Mehr Felder gehen nicht (höchstens %d)." % welt.gehege_max(), 2.5)
			return
		welt.entwurf[p] = true
	else:
		welt.entwurf.erase(p)
	welt.entwurf_fehler = welt.entwurf_pruefen(welt.entwurf.keys()) if not welt.entwurf.is_empty() else ""
	ui.entwurf_anzeigen()
	if tippen:
		_entwurf_meldung()


func _entwurf_malen(bildschirm_pos: Vector2) -> void:
	var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(bildschirm_pos))
	if p != _letzte_weg_kachel:
		_letzte_weg_kachel = p
		_entwurf_feld(p, _gehege_malt)


func _entwurf_meldung() -> void:
	if welt.entwurf.is_empty():
		return
	if welt.entwurf_fehler != "":
		ui.meldung(welt.entwurf_fehler, 3.0)


func entwurf_loeschen() -> void:
	welt.entwurf.clear()
	welt.entwurf_fehler = ""
	ui.entwurf_anzeigen()


func entwurf_bauen() -> void:
	var felder: Array = welt.entwurf.keys()
	var fehler: String = welt.entwurf_pruefen(felder)
	if fehler != "":
		ui.meldung(fehler)
		return
	var preis: int = welt.gehege_preis(felder.size())
	if geld < preis:
		ui.meldung("Nicht genug Geld! Das Gehege kostet %d $." % preis)
		return
	var nummer: int = welt.gehege_bauen_felder(felder)
	if nummer < 0:
		ui.meldung("Hier ist kein Platz.")
		return
	geld -= preis
	entwurf_loeschen()
	if welt.wege_am_gehege(nummer).is_empty():
		ui.meldung("Gehege gebaut! Jetzt fehlt noch ein Weg bis an den Zaun.", 4.0)
	else:
		ui.meldung("Gehege gebaut! Platz für %d Tiere. Setze jetzt Tiere aus der Kiste ein." % welt.gehege_plaetze(nummer), 4.0)


func _weg_malen(bildschirm_pos: Vector2) -> void:
	var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(bildschirm_pos))
	if p != _letzte_weg_kachel:
		_letzte_weg_kachel = p
		if modus.begins_with("boden_"):
			_boden_malen(p)
		else:
			_weg_bauen(p, modus == "pfad")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger.is_empty() and ui.ist_ueber_ui(event.position):
				return
			_finger[event.index] = event.position
			if _finger.size() == 1:
				_start_pos = event.position
				_bewegt = false
				_zwei_finger = false
				_letzte_weg_kachel = Vector2i(-99, -99)
				# Ausgewähltes Objekt anfassen zum Ziehen
				if modus == "bauen" and not welt.auswahl.is_empty():
					var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(event.position))
					var rect: Rect2i = welt.objekt_rect(welt.auswahl)
					if rect.has_point(p):
						_zieht = true
						_zieh_griff = p - rect.position
			elif _finger.size() == 2:
				_zwei_finger = true
				_zieht = false
				_gehege_zieht = false
				welt.zieh_an = false
				_letzter_abstand = _finger_abstand()
		else:
			if not _finger.has(event.index):
				return
			_finger.erase(event.index)
			if _zieht:
				_zieht = false
				if welt.zieh_an:
					welt.zieh_an = false
					if welt.zieh_ok and welt.verschieben(welt.auswahl, welt.zieh_rect.position):
						ui.meldung("Verschoben!", 1.5)
					elif not welt.zieh_ok:
						ui.meldung("Dort ist kein Platz.")
					return
			if _gehege_zieht:
				_gehege_zieht = false
				if _finger.is_empty():
					_entwurf_meldung()
					return
			if _finger.is_empty() and not _bewegt and not _zwei_finger:
				_tippen(event.position)
			if _finger.size() == 1:
				_letzter_abstand = 0.0
	elif event is InputEventScreenDrag:
		if not _finger.has(event.index):
			return
		_finger[event.index] = event.position
		if _finger.size() >= 2:
			var abstand := _finger_abstand()
			if _letzter_abstand > 0.0 and abstand > 0.0:
				var mitte := _finger_mitte()
				_zoomen(abstand / _letzter_abstand, mitte)
			_letzter_abstand = abstand
			_bewegt = true
		elif not _zwei_finger:
			if not _bewegt and event.position.distance_to(_start_pos) > 14.0:
				_bewegt = true
				if modus in ["weg", "pfad", "spur"] or modus.begins_with("boden_"):
					_weg_malen(_start_pos)
				elif modus == "gehege" and not welt.safari:
					# Gehege malen, wenn der Finger auf Wiese oder dem Entwurf anfängt.
					# Fängt er auf dem Entwurf an, wird radiert.
					var k: Vector2i = welt.kachel_bei(bildschirm_zu_welt(_start_pos))
					_gehege_zieht = welt.entwurf.has(k) or welt.felder_frei([k])
					_gehege_malt = not welt.entwurf.has(k)
					_letzte_weg_kachel = Vector2i(-99, -99)
					if _gehege_zieht:
						_entwurf_malen(_start_pos)
				elif _gestalten_malt():
					_gestalten_malen(_start_pos)
			if _bewegt:
				if _zieht:
					var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(event.position))
					var groesse: Vector2i = welt.objekt_rect(welt.auswahl).size
					welt.zieh_rect = Rect2i(p - _zieh_griff, groesse)
					welt.zieh_ok = welt.platz_fuer(welt.auswahl, welt.zieh_rect)
					welt.zieh_an = true
				elif modus in ["weg", "pfad", "spur"] or modus.begins_with("boden_"):
					_weg_malen(event.position)
				elif _gehege_zieht:
					_entwurf_malen(event.position)
				elif _gestalten_malt():
					_gestalten_malen(event.position)
				else:
					kamera.position -= event.relative / kamera.zoom
					_kamera_begrenzen()
	elif event is InputEventMouseButton and event.pressed:
		# Mausrad am Computer
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoomen(1.1, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoomen(1.0 / 1.1, event.position)
	elif event is InputEventMagnifyGesture:
		_zoomen(event.factor, event.position)


func _finger_abstand() -> float:
	var punkte: Array = _finger.values()
	return punkte[0].distance_to(punkte[1])


func _finger_mitte() -> Vector2:
	var punkte: Array = _finger.values()
	return (punkte[0] + punkte[1]) / 2.0


# ---------------------------------------------------------------- Speichern

func speichern() -> void:
	var daten := {
		"version": 2,
		"geld": geld,
		"aktiv": aktive_karte,
		"kiste": kiste,
		"entdeckt": entdeckt.keys(),
		"gaeste_gesamt": gaeste_gesamt,
		"karten": [],
		"serie": serie,
		"koeder": koeder,
		"netze": netze,
		"koeder_an": koeder_an,
		"tier_koeder": tier_koeder,
		"koeder_wahl": koeder_wahl,
		"netz_an": netz_an,
		"preise": preise,
		"buchung_heute": buchung_heute,
		"buchung_gestern": buchung_gestern,
		"taeglich_datum": taeglich_datum,
		"album_belohnt": album_belohnt,
		"xp": xp,
		"level": level,
		"safari_umbau": true,
		"grosse_tiere": true,
		"skills": Skills.gelernt.keys(),
		"skillpunkte": skillpunkte,
		"fuenf_sterne": fuenf_sterne,
		"ziel_zaehler": ziel_zaehler,
		"ziel_erreicht": ziel_erreicht,
		"pruefer_bestes": pruefer_bestes,
		"pruefer": pruefer,
		"pruefer_pause": _pruefer_pause,
		"pruefer_letzte": pruefer_letzte,
		"ereignis_timer": _ereignis_timer,
		"auftraege": auftraege,
		"fisch_eimer": fisch_eimer,
		"fische_entdeckt": fische_entdeckt.keys(),
		"ozean_belohnt": ozean_belohnt,
		"tageszeit": tageszeit,
		"wetter": wetter,
		"wetter_rest": wetter_rest,
	}
	for i in welten.size():
		daten["karten"].append({"offen": freigeschaltet[i], "welt": welten[i].als_daten()})
	var datei := FileAccess.open(SPEICHER_PFAD, FileAccess.WRITE)
	if datei:
		datei.store_string(JSON.stringify(daten))


func laden() -> bool:
	if not FileAccess.file_exists(SPEICHER_PFAD):
		return false
	var daten = JSON.parse_string(FileAccess.get_file_as_string(SPEICHER_PFAD))
	if typeof(daten) != TYPE_DICTIONARY:
		return false
	geld = int(daten.get("geld", START_GELD))
	gaeste_gesamt = int(daten.get("gaeste_gesamt", 0))
	kiste = []
	for art in daten.get("kiste", []):
		art = TierDaten.mit_geschlecht(str(art)) # alte Tiere bekommen ein Geschlecht
		if TierDaten.gueltig(art):
			kiste.append(art)
	entdeckt = {}
	for art in daten.get("entdeckt", []):
		if TierDaten.gueltig(art):
			entdeckt[TierDaten.basis(art)] = true
	var karten: Array = daten.get("karten", [])
	if karten.is_empty() and daten.has("welt"):
		karten = [{"offen": true, "welt": daten["welt"]}] # alter Spielstand mit nur einer Karte
	for i in welten.size():
		var k: Dictionary = karten[i] if i < karten.size() else {}
		freigeschaltet[i] = i == 0 or bool(k.get("offen", false))
		if k.has("welt"):
			kiste.append_array(welten[i].aus_daten(k["welt"], i))
		else:
			welten[i].neue_karte(i)
	serie = int(daten.get("serie", 0))
	koeder = int(daten.get("koeder", 0))
	netze = int(daten.get("netze", 0))
	koeder_an = bool(daten.get("koeder_an", true))
	tier_koeder = [0, 0, 0, 0]
	var gespeicherte_koeder: Array = daten.get("tier_koeder", [])
	for i in min(4, gespeicherte_koeder.size()):
		tier_koeder[i] = max(0, int(gespeicherte_koeder[i]))
	koeder_wahl = clampi(int(daten.get("koeder_wahl", -1)), -1, 3)
	netz_an = bool(daten.get("netz_an", true))
	preise = STANDARD_PREISE.duplicate()
	var p_daten = daten.get("preise", {})
	if p_daten is Dictionary:
		for k in p_daten:
			if STANDARD_PREISE.has(str(k)):
				preis_setzen(str(k), int(p_daten[k]))
	buchung_heute = {}
	buchung_gestern = {}
	for paar in [["buchung_heute", buchung_heute], ["buchung_gestern", buchung_gestern]]:
		var b = daten.get(paar[0], {})
		if b is Dictionary:
			for k in b:
				if str(k) in KONTEN:
					paar[1][str(k)] = int(b[k])
	taeglich_datum = str(daten.get("taeglich_datum", ""))
	album_belohnt = [false, false, false, false]
	var belohnt: Array = daten.get("album_belohnt", [])
	for i in min(4, belohnt.size()):
		album_belohnt[i] = bool(belohnt[i])
	level = clampi(int(daten.get("level", 1)), 1, TierDaten.MAX_LEVEL)
	Skills.gelernt = {}
	if daten.has("skills"):
		for id in daten["skills"]:
			if not Skills.daten(str(id)).is_empty():
				Skills.gelernt[str(id)] = true
		skillpunkte = maxi(0, int(daten.get("skillpunkte", 0)))
		fuenf_sterne = maxi(0, int(daten.get("fuenf_sterne", 0)))
	else:
		# Spielstand von vor dem Skillbaum: freigeschaltete Karten bleiben, dazu ein paar Punkte als Geschenk
		for i in welten.size():
			if freigeschaltet[i] and Skills.fuer_karte(i) != "":
				Skills.gelernt[Skills.fuer_karte(i)] = true
		skillpunkte = Skills.START_PUNKTE + level / 4
		fuenf_sterne = 0
		if level > 1:
			_brut_erstattung_extra = "Neu: Der Skillbaum! Du bekommst %d Skillpunkte geschenkt. Mehr gibt es für 5-Sterne-Bewertungen vom Zoo-Prüfer." % skillpunkte
	ziel_zaehler = daten.get("ziel_zaehler", {}) if daten.get("ziel_zaehler") is Dictionary else {}
	ziel_erreicht = daten.get("ziel_erreicht", {}) if daten.get("ziel_erreicht") is Dictionary else {}
	pruefer_bestes = int(daten.get("pruefer_bestes", 0))
	_ziele_gemeldet = false
	ereignis_neu_anlegen()
	if daten.get("pruefer") is Dictionary and daten["pruefer"].get("phase", "") == "angekuendigt":
		pruefer = {"phase": "angekuendigt", "rest": float(daten["pruefer"].get("rest", 60.0))}
	elif daten.get("pruefer") is Dictionary and daten["pruefer"].get("phase", "") == "da":
		pruefer = {"phase": "angekuendigt", "rest": 20.0} # war gerade da: kommt gleich nochmal
	_pruefer_pause = float(daten.get("pruefer_pause", _pruefer_pause))
	_ereignis_timer = float(daten.get("ereignis_timer", _ereignis_timer))
	pruefer_letzte = daten.get("pruefer_letzte", {}) if daten.get("pruefer_letzte") is Dictionary else {}
	xp = clampi(int(daten.get("xp", 0)), 0, TierDaten.xp_fuer_level(level))
	auftraege = []
	for a in daten.get("auftraege", []):
		if a is Dictionary and a.has("typ") and a["typ"] in AUFTRAG_VORLAGEN:
			auftraege.append({"typ": a["typ"], "text": str(a.get("text", "")), "ziel": int(a.get("ziel", 1)),
				"stand": int(a.get("stand", 0)), "geld": int(a.get("geld", 100)), "xp": int(a.get("xp", 40))})
	var alter_spielstand: bool = not daten.has("level")
	# Die alte Brutstation gibt es nicht mehr: Geld zurück, Tiere aus den Nestern in die Kiste
	var erstattung := 0
	for w in welten:
		erstattung += w.entfernte_brutstationen * int(TierDaten.bau_daten("brut")["preis"])
	var alte_nester: Array = daten.get("nester", [])
	for i in min(alte_nester.size(), TierDaten.ALTE_NEST_PREISE.size()):
		var n = alte_nester[i]
		if not n is Dictionary:
			continue
		if bool(n.get("offen", false)):
			erstattung += TierDaten.ALTE_NEST_PREISE[i]
		var paar := str(n.get("art", "")).get_slice("|", 0) # Variante (schimmernd/golden) bleibt erhalten
		if paar != "" and TierDaten.gueltig(paar):
			kiste.append(paar + "|m")
			kiste.append(paar + "|w")
	geld += erstattung
	_brut_erstattung = ""
	var getrennt := 0
	for w in welten:
		getrennt += w.getrennte_tiere
	var hatte_paare := false
	for n in alte_nester:
		if n is Dictionary and str(n.get("art", "")) != "":
			hatte_paare = true
	if erstattung > 0 or hatte_paare:
		_brut_erstattung = "Neu: Die Brutstation ist jetzt ein Brut-Anbau am Gehege! Du bekommst %d $ zurück.\nTiere aus den Nestern sind in der Kiste." % erstattung
	elif not alte_nester.is_empty():
		_brut_erstattung = "Neu: Männchen und Weibchen! Baue einen Brut-Anbau an ein Gehege,\ndann bekommen Paare dort Babys."
	if getrennt > 0:
		var text := "Neu: In jedem Gehege lebt jetzt nur eine Tierart, und das Gehege sieht aus wie ihr Lebensraum.\n%d %s aus gemischten Gehegen %s jetzt in der Kiste." % [getrennt, "Tier" if getrennt == 1 else "Tiere", "wartet" if getrennt == 1 else "warten"]
		_brut_erstattung = text if _brut_erstattung == "" else _brut_erstattung + "\n" + text
	if alter_spielstand:
		# Erfahrung für bisherige Erfolge nachträglich gutschreiben
		var start_xp: int = gaeste_gesamt + entdeckt.size() * 50
		while level < TierDaten.MAX_LEVEL and start_xp >= TierDaten.xp_fuer_level(level):
			start_xp -= TierDaten.xp_fuer_level(level)
			level += 1
		xp = start_xp
	_auftraege_auffuellen()
	fisch_eimer = []
	for art in daten.get("fisch_eimer", []):
		if FischDaten.gueltig(str(art)):
			fisch_eimer.append(str(art))
	fische_entdeckt = {}
	for art in daten.get("fische_entdeckt", []):
		if FischDaten.gueltig(str(art)):
			fische_entdeckt[str(art)] = true
	ozean_belohnt = bool(daten.get("ozean_belohnt", false))
	tageszeit = fposmod(float(daten.get("tageszeit", 0.05)), 1.0)
	wetter = str(daten.get("wetter", "sonne"))
	if not wetter in WETTER_ARTEN:
		wetter = "sonne"
	wetter_rest = float(daten.get("wetter_rest", 150.0))
	aktive_karte = clampi(int(daten.get("aktiv", 0)), 0, welten.size() - 1)
	if not freigeschaltet[aktive_karte]:
		aktive_karte = 0
	if not daten.has("grosse_tiere"):
		# Die kleinen Tiere gibt es nicht mehr: voller Preis zurück
		var zurueck := _kleine_tiere_erstatten(daten)
		if zurueck[0] > 0:
			geld += zurueck[1]
			var text := "Neu: Größere Tiere! Kuh, Pferd, Strauß, Büffel, Nilpferd, Elch, Walross, Moschusochse, Tapir, Krokodil und Orang-Utan sind neu.\nKaninchen, Enten, Erdmännchen, Papageien, Polarfüchse und Pinguine gibt es nicht mehr: Für deine %d Tiere bekommst du %d $." % zurueck
			_brut_erstattung = text if _brut_erstattung == "" else _brut_erstattung + "\n" + text
	if not daten.has("safari_umbau"):
		# Die Savanne ist jetzt eine Safari: Gehege und Fußwege-Stände verschwinden
		var umbau: Dictionary = welten[Safari.KARTE].safari_umbau()
		kiste.append_array(umbau["tiere"])
		fisch_eimer.append_array(umbau["fische"])
		geld += int(umbau["geld"])
		if freigeschaltet[Safari.KARTE]:
			var text := "Neu: Die Savanne ist jetzt eine Safari! Tiere laufen frei herum und Gäste fahren im Jeep.\nGehege und Stände dort sind weg: Du bekommst %d $ zurück, die Tiere warten in der Kiste.\nBaue Unterschlüpfe und setze die Tiere ein. Deine Wege sind jetzt Jeep-Spuren." % int(umbau["geld"])
			_brut_erstattung = text if _brut_erstattung == "" else _brut_erstattung + "\n" + text
	if _brut_erstattung_extra != "":
		_brut_erstattung = _brut_erstattung_extra if _brut_erstattung == "" else _brut_erstattung + "\n" + _brut_erstattung_extra
		_brut_erstattung_extra = ""
	return true


## Zählt die entfernten kleinen Tiere in einem alten Spielstand: [Anzahl, Geld].
func _kleine_tiere_erstatten(daten: Dictionary) -> Array:
	var arten: Array = []
	arten.append_array(daten.get("kiste", []))
	for k in daten.get("karten", []):
		if not (k is Dictionary) or not (k.get("welt") is Dictionary):
			continue
		for g in k["welt"].get("gehege", []):
			if g is Dictionary:
				arten.append_array(g.get("tiere", []))
				for z in g.get("zustand", []):
					if z is Dictionary:
						arten.append_array(z.get("babys", []))
		for w in k["welt"].get("safari", []):
			if w is Dictionary:
				arten.append(w.get("art", ""))
	var anzahl := 0
	var summe := 0
	for a in arten:
		var art := str(a)
		var b := TierDaten.basis(art)
		if TierDaten.ENTFERNTE_TIERE.has(b):
			anzahl += 1
			summe += TierDaten.SELTENHEIT_PREIS[TierDaten.ENTFERNTE_TIERE[b]] * int(TierDaten.VARIANTE_FAKTOR.get(TierDaten.variante(art), 1))
	return [anzahl, summe]


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST or was == NOTIFICATION_APPLICATION_PAUSED or was == NOTIFICATION_WM_GO_BACK_REQUEST:
		if welt:
			speichern()
