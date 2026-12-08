extends Node2D
## Das Hauptspiel: Geld, Expeditionen, Speichern und die Steuerung per Finger.

const WEG_KOSTEN := 10 # muss zu TierDaten.BAUTEN passen
const GEHEGE_KOSTEN := 300
const KOEDER_PREIS := 120 # Angelköder
const NETZ_PREIS := 800 # das Netz rettet einmal pro Lasso-Ritt
const TIER_KOEDER_PREIS := [40, 120, 350, 900] # Tier-Köder je Seltenheit
const ALBUM_BELOHNUNG := 1000
var BAU_MODI := ["bauen", "abriss"] # dazu kommen alle Bauten aus TierDaten.BAUTEN
const STANDARD_PREISE := {"eintritt": 8, "essen": 4, "merch": 8}
const PREIS_GRENZEN := {"eintritt": [0, 60], "essen": [1, 15], "merch": [2, 30]}
const KONTEN := ["eintritt", "imbiss", "souvenir", "futter", "loehne", "unterhalt"]
const KONTO_NAMEN := {"eintritt": "Eintritt", "imbiss": "Imbiss", "souvenir": "Souvenirs", "futter": "Futter", "loehne": "Löhne", "unterhalt": "Unterhalt"}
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
var _zieh_griff := Vector2i.ZERO
var gestalten_werkzeug := "boden:gras" # z.B. "boden:sand", "objekt:felsen", "entfernen"


func _ready() -> void:
	randomize()
	add_child(TierBilder.new())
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
	kiste = ["kaninchen|m", "kaninchen|w"]
	entdeckt = {"kaninchen": true}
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
	for i in welten.size():
		freigeschaltet[i] = i == 0
		welten[i].neue_karte(i)
	aktive_karte = 0
	xp = 0
	level = 1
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
		var beliebtheit: float = welten[i].attraktivitaet() * draussen + welten[i].aquariat_punkte() * drinnen
		if beliebtheit <= 0.0:
			continue
		_gast_timer_je_karte[i] += delta
		# Zufriedene Gäste erzählen es weiter, ein teurer Eintritt schreckt ab
		beliebtheit *= (0.5 + welten[i].zufriedenheit / 100.0) * eintritt_faktor()
		var abstand: float = max(0.3, 40.0 / max(beliebtheit, 0.01))
		while _gast_timer_je_karte[i] >= abstand:
			_gast_timer_je_karte[i] -= abstand
			if welten[i].gast_spawnen():
				buchen("eintritt", preise["eintritt"])
				gaeste_gesamt += 1
				xp_bekommen(1)
				if preis_verhaeltnis("eintritt") > 1.4 and randf() < 0.5:
					welten[i].beschwerden["eintritt"] = welten[i].beschwerden.get("eintritt", 0.0) + 1.0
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
			summe += welten[i].attraktivitaet() + welten[i].aquariat_punkte()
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


func karte_freischalten(i: int) -> void:
	if freigeschaltet[i]:
		karte_wechseln(i)
		return
	var eltern: int = TierDaten.KARTEN[i]["eltern"]
	if not freigeschaltet[eltern]:
		ui.meldung("Schalte zuerst %s frei." % TierDaten.KARTEN[eltern]["name"])
		return
	if level < int(TierDaten.KARTEN[i].get("level", 1)):
		ui.meldung("%s gibt es ab Zoo-Level %d." % [TierDaten.KARTEN[i]["name"], TierDaten.KARTEN[i]["level"]])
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
	return 5.0 + sterne() * 2.0 + min(15.0, arten.size() * 1.0) + (5.0 if hat_aquariat() else 0.0)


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


func gast_start_laune() -> float:
	var r := preis_verhaeltnis("eintritt")
	return clampf(0.8 - max(0.0, r - 1.0) * 0.4 + (0.08 if r < 0.7 else 0.0), 0.3, 0.9)


## Wie wahrscheinlich kauft ein Gast etwas? Hängt vom Preis ab.
func kauf_chance(art: String) -> float:
	var r := preis_verhaeltnis(art)
	if art == "essen":
		return clampf(1.4 - 0.45 * r, 0.03, 1.0)
	return clampf(0.9 - 0.4 * r, 0.02, 0.8)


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


func unterhalt_pro_tag() -> int:
	var summe := 0
	for w in welten:
		for nummer in w.staende:
			summe += int(TierDaten.bau_daten(w.staende[nummer]["art"]).get("unterhalt", 0))
	return summe


func personal_einstellen(typ: String) -> void:
	if welt.anzahl_personal(typ) >= 6:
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
	return summe / anzahl if anzahl > 0 else 0.0


## Zoo-Sterne (0 bis 5) nach dem Glück der Tiere.
func sterne() -> int:
	return clampi(roundi(durchschnitt_glueck() / 20.0), 0, 5)




# ---------------------------------------------------------------- Zoo-Level

func xp_bekommen(menge: int) -> void:
	if level >= TierDaten.MAX_LEVEL:
		return
	xp += menge
	while level < TierDaten.MAX_LEVEL and xp >= TierDaten.xp_fuer_level(level):
		xp -= TierDaten.xp_fuer_level(level)
		level += 1
		var bonus := level * 100
		geld += bonus
		var neu: Array = TierDaten.freischaltungen(level)
		var text := "Zoo-Level %d erreicht! +%d $" % [level, bonus]
		if not neu.is_empty():
			text += "\nNeu: " + ", ".join(neu)
		ui.meldung(text, 6.0)
		ui.konfetti()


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
	var i: int = (p.y - r.position.y) * welt.GEHEGE_GROESSE + (p.x - r.position.x)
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
		if typ == "wasser" and i == welt.NAPF_KACHEL:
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
		if i == welt.NAPF_KACHEL:
			ui.meldung("Hier steht der Futternapf.")
			return
		if g["objekte"].size() >= 9:
			ui.meldung("Das Gehege ist voll genug. Die Tiere brauchen auch Platz zum Laufen!")
			return
		var preis: int = Gestaltung.OBJEKTE[typ]["preis"]
		if geld < preis:
			ui.meldung("Nicht genug Geld!")
			return
		geld -= preis
		g["objekte"][i] = typ
		welt.effekt_staub(Rect2i(p, Vector2i.ONE))
	_tiere_umsetzen(nummer)
	ui.gestalten_aktualisieren()


## Tiere, die jetzt auf einem Baum oder im Wasser stehen würden, suchen sich einen neuen Platz.
func _tiere_umsetzen(nummer: int) -> void:
	var g: Dictionary = welt.gehege[nummer]
	var r: Rect2i = g["rect"]
	for tier in g["tiere"]:
		for schluessel in ["pos", "ziel"]:
			var k := Vector2i((tier[schluessel] / welt.KACHEL).floor()) - r.position
			var i: int = clampi(k.y, 0, welt.GEHEGE_GROESSE - 1) * welt.GEHEGE_GROESSE + clampi(k.x, 0, welt.GEHEGE_GROESSE - 1)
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
	var schimmer := TierDaten.SCHIMMER_CHANCE
	var mit_koeder := koeder_an and koeder > 0
	if mit_koeder:
		koeder -= 1
		bonus *= 2.0
		schimmer = TierDaten.SCHIMMER_CHANCE / 2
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
	if welt.gehege.is_empty():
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
			var nummer: int = welt.gehege_bei(p)
			if nummer >= 0:
				ui.zeige_gehege_info(nummer)
			elif welt.stand_bei(p) >= 0:
				var stand: Dictionary = welt.staende[welt.stand_bei(p)]
				var bau := TierDaten.bau_daten(stand["art"])
				if stand["art"] == "aquariat":
					ui.zeige_aquariat(welt.stand_bei(p))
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
		"bauen":
			_verschieben_tippen(p)
		"abriss":
			_abreissen(p)
		"einsetzen":
			_einsetzen(p)
		"gestalten":
			_gestalten_tippen(p)
		_:
			if modus in BAU_MODI:
				_platzieren(modus, p)


func _weg_bauen(p: Vector2i) -> void:
	if not welt.kann_weg_bauen(p):
		return
	if geld < WEG_KOSTEN:
		ui.meldung("Nicht genug Geld für einen Weg!")
		return
	if welt.weg_bauen(p):
		geld -= WEG_KOSTEN
		auftrag_ereignis("wege", 1)


## Gehege und Stände: erst tippen = Vorschau, nochmal tippen = bauen.
func _platzieren(bau_id: String, p: Vector2i) -> void:
	var bau := TierDaten.bau_daten(bau_id)
	var preis: int = bau["preis"]
	if level < int(bau["level"]):
		ui.meldung("%s gibt es ab Zoo-Level %d." % [bau["name"], bau["level"]])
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
		var nummer: int
		if bau_id == "gehege":
			nummer = welt.gehege_bauen(welt.vorschau_rect)
		else:
			nummer = welt.stand_bauen(welt.vorschau_rect, bau_id)
		welt.vorschau_an = false
		if nummer < 0:
			return
		geld -= preis
		if bau.has("deko"):
			ui.meldung("%s gebaut! Tiere in Gehegen daneben werden glücklicher." % bau["name"])
		elif bau_id == "aquariat" and welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("Aquariat gebaut! Tippe es an, um hineinzugehen. Fische fängst du beim Angeln (Expedition).", 5.0)
		elif not welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("%s gebaut! Jetzt fehlt noch ein Weg daneben." % bau["name"])
		elif bau_id == "gehege":
			ui.meldung("Gehege gebaut! Setze jetzt Tiere aus der Kiste ein.")
		else:
			ui.meldung("%s gebaut! %s" % [bau["name"], bau["text"].get_slice(".", 0) + "."])
		return
	welt.vorschau_rect = welt.rect_bei(p, bau["groesse"])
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
			var ziel: Rect2i = welt.rect_bei(p, rect.size.x)
			if welt.verschieben(welt.auswahl, ziel.position):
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
		geld += WEG_KOSTEN / 2
	elif ergebnis.get("was") == "gehege":
		geld += GEHEGE_KOSTEN / 2
		kiste.append_array(ergebnis["tiere"])
		if not ergebnis["tiere"].is_empty():
			ui.meldung("Die Tiere sind zurück in der Kiste.")
	elif ergebnis.get("was") == "stand":
		geld += int(TierDaten.bau_daten(ergebnis["art"])["preis"]) / 2
		if not ergebnis.get("fische", []).is_empty():
			fisch_eimer.append_array(ergebnis["fische"])
			ui.meldung("Die Fische sind zurück im Eimer.")


func _einsetzen(p: Vector2i) -> void:
	var nummer: int = welt.gehege_bei(p)
	if nummer < 0:
		ui.meldung("Tippe auf ein Gehege.")
		return
	if welt.freie_plaetze(nummer) <= 0:
		ui.meldung("Dieses Gehege ist voll (maximal %d Tiere)." % welt.GEHEGE_PLAETZE)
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


func _weg_malen(bildschirm_pos: Vector2) -> void:
	var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(bildschirm_pos))
	if p != _letzte_weg_kachel:
		_letzte_weg_kachel = p
		_weg_bauen(p)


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
				if modus == "weg":
					_weg_malen(_start_pos)
				elif _gestalten_malt():
					_gestalten_malen(_start_pos)
			if _bewegt:
				if _zieht:
					var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(event.position))
					var groesse: Vector2i = welt.objekt_rect(welt.auswahl).size
					welt.zieh_rect = Rect2i(p - _zieh_griff, groesse)
					welt.zieh_ok = welt.kann_platzieren(welt.zieh_rect, welt.auswahl)
					welt.zieh_an = true
				elif modus == "weg":
					_weg_malen(event.position)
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
	xp = int(daten.get("xp", 0))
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
	return true


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST or was == NOTIFICATION_APPLICATION_PAUSED or was == NOTIFICATION_WM_GO_BACK_REQUEST:
		if welt:
			speichern()
