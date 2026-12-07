extends Node2D
## Das Hauptspiel: Geld, Expeditionen, Speichern und die Steuerung per Finger.

const WEG_KOSTEN := 10 # muss zu TierDaten.BAUTEN passen
const GEHEGE_KOSTEN := 300
const KOEDER_PREIS := 150
const NETZ_PREIS := 100
const ALBUM_BELOHNUNG := 1000
var BAU_MODI := ["bauen", "abriss"] # dazu kommen alle Bauten aus TierDaten.BAUTEN
const EINTRITT := 8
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
# Brutstation: jedes Nest hat "offen" (gekauft), "art" (Tierpaar oder "") und "rest" (Sekunden bis zum Baby)
var nester: Array = []
# Expeditionen
var serie := 0 # Fänge in Folge
var koeder := 0
var netze := 0
var koeder_an := true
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

# Finger-Steuerung
var _finger := {}
var _start_pos := Vector2.ZERO
var _bewegt := false
var _zwei_finger := false
var _letzter_abstand := 0.0
var _letzte_weg_kachel := Vector2i(-99, -99)
var _zieht := false # wird gerade ein Objekt gezogen?
var _zieh_griff := Vector2i.ZERO


func _ready() -> void:
	randomize()
	for bau in TierDaten.BAUTEN:
		BAU_MODI.append(bau["id"])
	var welt_skript := preload("res://scripts/zoo_welt.gd")
	for i in TierDaten.KARTEN.size():
		var w = welt_skript.new()
		w.biom = i
		w.freigeschaltet = freigeschaltet
		w.visible = false
		add_child(w)
		welten.append(w)
	welt = welten[0]
	kamera = Camera2D.new()
	add_child(kamera)
	kamera.make_current()
	ui = preload("res://scripts/oberflaeche.gd").new()
	ui.spiel = self
	add_child(ui)
	var erster_start := not laden()
	if erster_start:
		_neu_anlegen()
	kamera.zoom = Vector2(0.8, 0.8)
	karte_wechseln(aktive_karte, false)
	if erster_start:
		ui.zeige_hilfe()
	ui.aktualisieren()


func _neu_anlegen() -> void:
	geld = START_GELD
	kiste = ["kaninchen", "ziege"]
	entdeckt = {"kaninchen": true, "ziege": true}
	gaeste_gesamt = 0
	nester = _neue_nester()
	serie = 0
	koeder = 0
	netze = 0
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


func neues_spiel() -> void:
	_neu_anlegen()
	karte_wechseln(0, false)
	speichern()
	ui.meldung("Neues Spiel gestartet. Viel Spaß!")


func _process(delta: float) -> void:
	# Gäste kommen auf jede verbundene Karte: je beliebter, desto öfter
	for i in welten.size():
		if not karte_verbunden(i):
			continue
		var beliebtheit: int = welten[i].attraktivitaet()
		if beliebtheit <= 0:
			continue
		_gast_timer_je_karte[i] += delta
		var abstand: float = max(0.3, 30.0 / beliebtheit)
		while _gast_timer_je_karte[i] >= abstand:
			_gast_timer_je_karte[i] -= abstand
			if welten[i].gast_spawnen():
				var einnahmen: int = welten[i].stand_einnahmen()
				geld += EINTRITT + einnahmen
				gaeste_gesamt += 1
				xp_bekommen(1)
				if einnahmen > 0:
					auftrag_ereignis("stand", einnahmen)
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
					var kosten: int = g["tiere"].size() * TierDaten.FUTTER_PREIS
					if geld >= kosten:
						geld -= kosten
						w.fuettern(nummer)
		auftrag_zustand("gaeste", gaeste_jetzt)
		auftrag_zustand("beliebt", beliebtheit_gesamt())
	# Brutstation: Babys kommen in die Kiste
	for nest in nester:
		if nest["art"] == "":
			continue
		# Glückliche Tiere im Zoo vermehren sich schneller (bis doppelt so schnell)
		nest["rest"] -= delta * brut_tempo()
		if nest["rest"] <= 0.0:
			nest["rest"] = TierDaten.brutzeit_von(nest["art"])
			kiste.append(TierDaten.basis(nest["art"]))
			auftrag_ereignis("babys", 1)
			ui.meldung("Ein Baby ist geboren: %s! Es wartet in der Kiste." % TierDaten.name_von(nest["art"]), 4.0)
	# Automatisch speichern
	_speicher_timer += delta
	if _speicher_timer > 15.0:
		_speicher_timer = 0.0
		speichern()
	ui.aktualisieren()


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
			summe += welten[i].attraktivitaet()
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
		kamera.position = welt.mitte_von(welt.eingang) + innen * 300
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
	var kosten := anzahl * TierDaten.FUTTER_PREIS
	if anzahl == 0:
		return
	if geld < kosten:
		ui.meldung("Futter kostet %d $." % kosten)
		return
	geld -= kosten
	welt.fuettern(nummer)
	auftrag_ereignis("fuettern", 1)
	ui.meldung("Mmh, lecker! Die Tiere sind satt.")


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


## Brutstation: bei glücklichen Tieren bis doppelt so schnell.
func brut_tempo() -> float:
	return 1.0 + durchschnitt_glueck() / 100.0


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


# ---------------------------------------------------------------- Aufträge

const AUFTRAG_VORLAGEN := ["fangen", "selten", "gaeste", "einsetzen", "babys", "verkaufen", "wege", "fuettern", "beliebt", "stand"]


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
			text = "Bekomme %d Babys in der Brutstation"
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
	return {"typ": typ, "text": text % ziel, "ziel": ziel, "stand": 0, "geld": 150 + l * 75, "xp": 40 + l * 20}


func _auftraege_auffuellen() -> void:
	while auftraege.size() < 3:
		var moeglich: Array = []
		for typ in AUFTRAG_VORLAGEN:
			var schon := false
			for a in auftraege:
				if a["typ"] == typ:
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


# ---------------------------------------------------------------- Brutstation

func _neue_nester() -> Array:
	var liste := []
	for i in TierDaten.NEST_PREISE.size():
		liste.append({"offen": i == 0, "art": "", "rest": 0.0})
	return liste


func nest_freischalten(i: int) -> void:
	if level < TierDaten.NEST_LEVEL[i]:
		ui.meldung("Nest %d gibt es ab Zoo-Level %d." % [i + 1, TierDaten.NEST_LEVEL[i]])
		return
	var preis: int = TierDaten.NEST_PREISE[i]
	if geld < preis:
		ui.meldung("Ein weiteres Nest kostet %d $." % preis)
		return
	geld -= preis
	nester[i]["offen"] = true
	speichern()


## Gibt es irgendwo im Zoo eine Brutstation?
func hat_brutstation() -> bool:
	for w in welten:
		for s in w.staende.values():
			if s["art"] == "brut":
				return true
	return false


func brut_starten(i: int, art: String) -> void:
	if not nester[i]["offen"] or nester[i]["art"] != "" or not hat_brutstation():
		return
	if kiste.count(art) < 2:
		ui.meldung("Du brauchst 2 Tiere derselben Art in der Kiste.")
		return
	kiste.erase(art)
	kiste.erase(art)
	nester[i]["art"] = art
	nester[i]["rest"] = TierDaten.brutzeit_von(art)
	speichern()


func brut_beenden(i: int) -> void:
	var art: String = nester[i]["art"]
	if art == "":
		return
	kiste.append(art)
	kiste.append(art)
	nester[i]["art"] = ""
	speichern()


# ---------------------------------------------------------------- Aktionen

func modus_setzen(neuer_modus: String) -> void:
	modus = neuer_modus
	welt.vorschau_an = false
	welt.zieh_an = false
	_zieht = false
	if modus != "bauen":
		welt.auswahl = {}
	welt.markiere_gehege = modus == "einsetzen"
	ui.modus_anzeigen(modus)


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


## Startet eine Expedition: Sofort geht die Spurensuche los.
func expedition_starten(gebiet: int) -> void:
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
	var art := TierDaten.zufallstier(gebiet, 1.0, 2)
	ui.starte_fangen(art, TierDaten.GEBIETE[gebiet]["name"], {"netz": true, "koeder": false, "taeglich": true})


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
	var gold: String = liste[randi() % liste.size()] + "*g"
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
				if stand["art"] == "brut":
					ui.zeige_brut()
				elif bau.has("einnahme"):
					ui.meldung("%s: +%d $ pro Gast, bisher %d $ verdient." % [bau["name"], bau["einnahme"], stand["verdient"]])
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
	if bau_id == "brut" and hat_brutstation():
		ui.meldung("Du hast schon eine Brutstation. Im Baumenü kannst du sie verschieben.")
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
		elif bau_id == "brut":
			ui.meldung("Brutstation gebaut! Tippe sie an, um Tierpaare ins Nest zu setzen.")
		elif not welt.rect_am_weg(welt.vorschau_rect):
			ui.meldung("%s gebaut! Jetzt fehlt noch ein Weg daneben." % bau["name"])
		elif bau_id == "gehege":
			ui.meldung("Gehege gebaut! Setze jetzt Tiere aus der Kiste ein.")
		else:
			ui.meldung("%s gebaut! Jeder neue Gast kauft hier etwas." % bau["name"])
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
	kiste.remove_at(einsetz_index)
	welt.tier_einsetzen(nummer, art)
	auftrag_ereignis("einsetzen", 1)
	einsetz_index = -1
	if not karte_verbunden(aktive_karte):
		ui.meldung("%s ist eingezogen. Diese Karte ist noch nicht verbunden: Baue einen Weg bis zum Tor!" % TierDaten.name_von(art), 5.0)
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
	var rand := 300.0
	var groesse: Vector2 = welt.groesse_in_pixeln()
	kamera.position = kamera.position.clamp(Vector2(-rand, -rand), groesse + Vector2(rand, rand))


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
			if _bewegt:
				if _zieht:
					var p: Vector2i = welt.kachel_bei(bildschirm_zu_welt(event.position))
					var groesse: Vector2i = welt.objekt_rect(welt.auswahl).size
					welt.zieh_rect = Rect2i(p - _zieh_griff, groesse)
					welt.zieh_ok = welt.kann_platzieren(welt.zieh_rect, welt.auswahl)
					welt.zieh_an = true
				elif modus == "weg":
					_weg_malen(event.position)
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
		"nester": nester,
		"serie": serie,
		"koeder": koeder,
		"netze": netze,
		"koeder_an": koeder_an,
		"netz_an": netz_an,
		"taeglich_datum": taeglich_datum,
		"album_belohnt": album_belohnt,
		"xp": xp,
		"level": level,
		"auftraege": auftraege,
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
	netz_an = bool(daten.get("netz_an", true))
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
	nester = _neue_nester()
	var gespeicherte_nester: Array = daten.get("nester", [])
	for i in min(nester.size(), gespeicherte_nester.size()):
		var n: Dictionary = gespeicherte_nester[i]
		nester[i]["offen"] = i == 0 or bool(n.get("offen", false))
		var art: String = str(n.get("art", ""))
		if TierDaten.gueltig(art):
			nester[i]["art"] = art
			nester[i]["rest"] = float(n.get("rest", TierDaten.brutzeit_von(art)))
	if alter_spielstand:
		# Erfahrung für bisherige Erfolge nachträglich gutschreiben
		var start_xp: int = gaeste_gesamt + entdeckt.size() * 50
		while level < TierDaten.MAX_LEVEL and start_xp >= TierDaten.xp_fuer_level(level):
			start_xp -= TierDaten.xp_fuer_level(level)
			level += 1
		xp = start_xp
	_auftraege_auffuellen()
	aktive_karte = clampi(int(daten.get("aktiv", 0)), 0, welten.size() - 1)
	if not freigeschaltet[aktive_karte]:
		aktive_karte = 0
	return true


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST or was == NOTIFICATION_APPLICATION_PAUSED or was == NOTIFICATION_WM_GO_BACK_REQUEST:
		if welt:
			speichern()
