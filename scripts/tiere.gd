class_name TierDaten
extends RefCounted
## Alle Tierarten und Expeditions-Gebiete des Spiels.
## Hier kannst du ganz einfach neue Tiere oder Gebiete hinzufuegen.

# Seltenheitsstufen: 0 = Häufig, 1 = Selten, 2 = Sehr selten, 3 = Legendär
const SELTENHEIT_NAMEN := ["Häufig", "Selten", "Sehr selten", "Legendär"]
const SELTENHEIT_FARBEN := [
	Color(0.85, 0.85, 0.85),
	Color(0.35, 0.75, 1.0),
	Color(0.8, 0.45, 1.0),
	Color(1.0, 0.78, 0.15),
]
# Wie wahrscheinlich eine Stufe bei einer Expedition auftaucht
const SELTENHEIT_GEWICHT := [60, 28, 10, 2]
# Wie viele Gäste ein Tier dieser Stufe anlockt (Attraktivität)
const SELTENHEIT_WERT := [2, 6, 15, 40]
# Wie viel Geld ein Tier auf dem Markt bringt
const SELTENHEIT_PREIS := [12, 45, 160, 650]
# Brut-Anbau: So viele Sekunden dauert es (je Seltenheit), bis ein glückliches Paar
# ein Baby erwartet, wie lange die Mama schwanger ist und wie lange sie die Jungen großzieht.
const PAARUNG_ZEIT := [20.0, 35.0, 60.0, 100.0]
const TRAG_ZEIT := [20.0, 35.0, 60.0, 100.0]
const AUFZUCHT_ZEIT := [25.0, 45.0, 75.0, 120.0]
const BRUT_GLUECK := 70 # so glücklich müssen die Tiere mindestens sein (in Prozent)
const ZWILLINGE := 15 # Prozent Chance auf Zwillinge
const DRILLINGE := 5 # Prozent Chance auf Drillinge
# Was die alte Brutstation und ihre Nester gekostet haben (für die Erstattung alter Spielstände)
const ALTE_NEST_PREISE := [0, 1000, 3000]
# Wie schnell das Tier beim Fangen herumflitzt (Pixel pro Sekunde)
const SELTENHEIT_TEMPO := [170.0, 260.0, 360.0, 470.0]

# "groesse" bestimmt, wie gross das Tier im Gehege gezeichnet wird.
const TIERE := {
	"kaninchen": {"name": "Kaninchen", "seltenheit": 0, "farbe": Color(0.97, 0.97, 0.97), "groesse": 0.75},
	"ziege": {"name": "Ziege", "seltenheit": 0, "farbe": Color(0.88, 0.78, 0.58), "groesse": 0.85},
	"ente": {"name": "Ente", "seltenheit": 0, "farbe": Color(0.3, 0.6, 0.25), "groesse": 0.7},
	"schaf": {"name": "Schaf", "seltenheit": 0, "farbe": Color(1.0, 1.0, 1.0), "groesse": 0.8},
	"pfau": {"name": "Pfau", "seltenheit": 1, "farbe": Color(0.15, 0.45, 0.85), "groesse": 0.7},
	"esel": {"name": "Esel", "seltenheit": 1, "farbe": Color(0.6, 0.58, 0.55), "groesse": 0.9},
	"alpaka": {"name": "Alpaka", "seltenheit": 2, "farbe": Color(0.93, 0.85, 0.7), "groesse": 0.95},
	"weisser_hirsch": {"name": "Weißer Hirsch", "seltenheit": 3, "farbe": Color(0.98, 0.97, 0.93), "groesse": 1.1},
	"erdmaennchen": {"name": "Erdmännchen", "seltenheit": 0, "farbe": Color(0.8, 0.62, 0.38), "groesse": 0.5},
	"zebra": {"name": "Zebra", "seltenheit": 1, "farbe": Color(0.92, 0.92, 0.92), "groesse": 1.0},
	"flamingo": {"name": "Flamingo", "seltenheit": 1, "farbe": Color(1.0, 0.5, 0.65), "groesse": 0.75},
	"giraffe": {"name": "Giraffe", "seltenheit": 2, "farbe": Color(0.95, 0.75, 0.3), "groesse": 1.25},
	"loewe": {"name": "Löwe", "seltenheit": 2, "farbe": Color(0.85, 0.6, 0.25), "groesse": 1.05},
	"elefant": {"name": "Elefant", "seltenheit": 2, "farbe": Color(0.6, 0.6, 0.65), "groesse": 1.4},
	"nashorn": {"name": "Nashorn", "seltenheit": 3, "farbe": Color(0.5, 0.5, 0.55), "groesse": 1.3},
	"polarfuchs": {"name": "Polarfuchs", "seltenheit": 0, "farbe": Color(0.96, 0.96, 0.98), "groesse": 0.6},
	"rentier": {"name": "Rentier", "seltenheit": 1, "farbe": Color(0.55, 0.42, 0.3), "groesse": 1.0},
	"robbe": {"name": "Robbe", "seltenheit": 0, "farbe": Color(0.45, 0.45, 0.5), "groesse": 0.8},
	"pinguin": {"name": "Pinguin", "seltenheit": 1, "farbe": Color(0.15, 0.15, 0.2), "groesse": 0.6},
	"eisbaer": {"name": "Eisbär", "seltenheit": 2, "farbe": Color(0.97, 0.97, 1.0), "groesse": 1.3},
	"schneeleopard": {"name": "Schneeleopard", "seltenheit": 3, "farbe": Color(0.88, 0.88, 0.85), "groesse": 1.0},
	"faultier": {"name": "Faultier", "seltenheit": 0, "farbe": Color(0.55, 0.47, 0.38), "groesse": 0.7},
	"gorilla": {"name": "Gorilla", "seltenheit": 2, "farbe": Color(0.22, 0.22, 0.24), "groesse": 1.2},
	"papagei": {"name": "Papagei", "seltenheit": 0, "farbe": Color(0.2, 0.8, 0.3), "groesse": 0.5},
	"affe": {"name": "Affe", "seltenheit": 1, "farbe": Color(0.55, 0.38, 0.22), "groesse": 0.8},
	"tiger": {"name": "Tiger", "seltenheit": 2, "farbe": Color(1.0, 0.55, 0.1), "groesse": 1.1},
	"panda": {"name": "Panda", "seltenheit": 3, "farbe": Color(0.98, 0.98, 0.98), "groesse": 1.1},
}

const GEBIETE := [
	{"name": "Bauernhof-Land", "kosten": 60,
		"tiere": ["kaninchen", "ziege", "ente", "schaf", "pfau", "esel", "alpaka", "weisser_hirsch"]},
	{"name": "Savanne", "kosten": 200,
		"tiere": ["erdmaennchen", "zebra", "flamingo", "giraffe", "loewe", "elefant", "nashorn"]},
	{"name": "Eiswelt", "kosten": 350,
		"tiere": ["robbe", "polarfuchs", "pinguin", "rentier", "eisbaer", "schneeleopard"]},
	{"name": "Dschungel", "kosten": 500,
		"tiere": ["papagei", "faultier", "affe", "tiger", "gorilla", "panda"]},
]


# Die Karten (Biome). Karte 0 gehört zum Gebiet 0 usw.
# Jede Karte hat einen Eingang und Tore zu Nachbarkarten.
# "eltern" ist die Karte, über die man hierher kommt.
const KARTEN := [
	{"name": "Bauernhof-Land", "preis": 0, "eltern": -1,
		"eingang": Vector2i(15, 21), "tore": {Vector2i(29, 10): 1, Vector2i(15, 0): 2},
		"gras": [Color(0.42, 0.68, 0.33), Color(0.39, 0.64, 0.31)], "aussen": Color(0.25, 0.45, 0.22),
		"gehege": Color(0.5, 0.72, 0.35), "baum": [Color(0.16, 0.42, 0.18), Color(0.22, 0.52, 0.22)], "baum_form": 0},
	{"name": "Savanne", "preis": 2500, "level": 4, "eltern": 0,
		"eingang": Vector2i(0, 10), "tore": {Vector2i(15, 0): 3},
		"gras": [Color(0.8, 0.72, 0.42), Color(0.77, 0.69, 0.4)], "aussen": Color(0.55, 0.47, 0.25),
		"gehege": Color(0.88, 0.78, 0.48), "baum": [Color(0.38, 0.5, 0.2), Color(0.45, 0.58, 0.24)], "baum_form": 1},
	{"name": "Eiswelt", "preis": 6000, "level": 7, "eltern": 0,
		"eingang": Vector2i(15, 21), "tore": {},
		"gras": [Color(0.9, 0.94, 0.98), Color(0.86, 0.91, 0.96)], "aussen": Color(0.6, 0.7, 0.8),
		"gehege": Color(0.75, 0.87, 0.95), "baum": [Color(0.2, 0.38, 0.32), Color(0.95, 0.97, 1.0)], "baum_form": 2},
	{"name": "Dschungel", "preis": 12000, "level": 10, "eltern": 1,
		"eingang": Vector2i(15, 21), "tore": {},
		"gras": [Color(0.22, 0.5, 0.25), Color(0.2, 0.46, 0.23)], "aussen": Color(0.1, 0.28, 0.12),
		"gehege": Color(0.3, 0.58, 0.3), "baum": [Color(0.08, 0.32, 0.12), Color(0.15, 0.45, 0.15)], "baum_form": 3},
]


# Alles, was man im Baumenü bauen kann. Neue Bauten einfach hier ergänzen.
# "groesse" = Kacheln pro Seite, "einnahme" = fairer Preis (nur Stände), "unterhalt" = Kosten pro Tag,
# "deko" = so viel glücklicher werden Tiere in Gehegen in der Nähe,
# "level" = ab welchem Zoo-Level man es bauen kann.
const BAUTEN := [
	{"id": "weg", "safari": "nein", "kategorie": "wege", "name": "Weg", "preis": 10, "groesse": 1, "level": 1,
		"text": "Gäste laufen auf Wegen. Wische, um viele auf einmal zu bauen."},
	{"id": "pfad", "safari": "nein", "kategorie": "wege", "name": "Graspfad", "preis": 5, "groesse": 1, "level": 1,
		"text": "Ein Pfad über die Wiese: Das Gras bleibt, aber Gäste laufen hier wie auf einem Weg. Zum Beispiel zu Bänken mitten auf der Wiese."},
	{"id": "spur", "safari": "nur", "kategorie": "wege", "name": "Jeep-Spur", "preis": 8, "groesse": 1, "level": 1,
		"text": "Safari: Auf der Spur fahren die Jeeps mit den Gästen durch die Savanne. Wische, um eine lange Spur zu malen."},
	{"id": "boden_gras", "kategorie": "boden", "name": "Gras", "preis": 2, "groesse": 1, "level": 1,
		"text": "Malt wieder normales Gras. Wische über die Wiese, um den Boden zu malen. Auch Graspfade bekommen diesen Boden."},
	{"id": "boden_erde", "kategorie": "boden", "name": "Erde", "preis": 3, "groesse": 1, "level": 1,
		"text": "Brauner Erdboden. Wische über die Wiese, um den Boden zu malen. Auch Graspfade bekommen diesen Boden."},
	{"id": "boden_sand", "kategorie": "boden", "name": "Sand", "preis": 4, "groesse": 1, "level": 1,
		"text": "Heller Sandboden. Wische über die Wiese, um den Boden zu malen. Auch Graspfade bekommen diesen Boden."},
	{"id": "boden_fels", "kategorie": "boden", "name": "Steinboden", "preis": 5, "groesse": 1, "level": 1,
		"text": "Grauer Steinboden. Wische über die Wiese, um den Boden zu malen. Auch Graspfade bekommen diesen Boden."},
	{"id": "boden_schnee", "kategorie": "boden", "name": "Schnee", "preis": 4, "groesse": 1, "level": 1,
		"text": "Weißer Schnee. Wische über die Wiese, um den Boden zu malen. Auch Graspfade bekommen diesen Boden."},
	{"id": "boden_eis", "kategorie": "boden", "name": "Eis", "preis": 5, "groesse": 1, "level": 1,
		"text": "Glattes, hellblaues Eis. Wische über die Wiese, um den Boden zu malen. Auch Graspfade bekommen diesen Boden."},
	{"id": "gehege", "safari": "nein", "kategorie": "gehege", "name": "Gehege", "preis": 300, "groesse": 4, "level": 1,
		"text": "Platz für 4 Tiere. Muss an einem Weg liegen."},
	{"id": "unterschlupf", "safari": "nur", "kategorie": "gehege", "name": "Unterschlupf", "preis": 250, "groesse": 2, "level": 1, "unterhalt": 20,
		"text": "Safari: Ein Zuhause für eine Tierart (bis zu 6 Tiere). Die Tiere laufen frei in der Savanne herum."},
	{"id": "brut", "safari": "nein", "kategorie": "spezial", "name": "Brut-Anbau", "preis": 500, "groesse": 1, "level": 1,
		"text": "Wird an ein Gehege angebaut. Dort bekommen Tierpaare Babys und ziehen sie groß."},
	{"id": "aquariat", "safari": "nein", "kategorie": "spezial", "name": "Aquariat", "preis": 1500, "groesse": 3, "level": 3, "unterhalt": 150,
		"text": "Ein Haus voller Aquarien für deine Fische. Antippen zum Hineingehen. Muss an einem Weg liegen."},
	{"id": "blumen", "kategorie": "deko", "name": "Blumenbeet", "preis": 50, "groesse": 1, "level": 1, "deko": 5,
		"text": "Deko: Tiere in Gehegen daneben werden glücklicher."},
	{"id": "essen", "safari": "nein", "kategorie": "staende", "name": "Imbiss", "preis": 400, "groesse": 2, "level": 1, "einnahme": 4, "unterhalt": 50,
		"farbe": Color(0.85, 0.2, 0.15), "schild": "SNACKS",
		"text": "Hungrige Gäste kaufen hier Snacks. Den Preis stellst du unter Zoo > Finanzen ein. Muss an einem Weg liegen."},
	{"id": "toilette", "safari": "nein", "kategorie": "staende", "name": "Toilette", "preis": 300, "groesse": 1, "level": 1, "unterhalt": 30,
		"text": "Gäste müssen mal! Ohne Toilette werden sie schnell schlecht gelaunt. Muss an einem Weg stehen."},
	{"id": "muelleimer", "safari": "nein", "kategorie": "staende", "name": "Mülleimer", "preis": 40, "groesse": 1, "level": 1,
		"text": "Gäste werfen ihren Müll hier hinein statt auf den Weg. Muss an einem Weg stehen."},
	{"id": "bank", "safari": "nein", "kategorie": "deko", "name": "Parkbank", "preis": 80, "groesse": 1, "level": 2, "deko": 5,
		"text": "Müde Gäste ruhen sich hier aus (muss an einem Weg stehen). Tiere daneben werden glücklicher."},
	{"id": "merch", "safari": "nein", "kategorie": "staende", "name": "Merchstand", "preis": 600, "groesse": 2, "level": 2, "einnahme": 8, "unterhalt": 50,
		"farbe": Color(0.2, 0.4, 0.85), "schild": "SOUVENIRS",
		"text": "Gut gelaunte Gäste kaufen Souvenirs. Den Preis stellst du unter Zoo > Finanzen ein. Muss an einem Weg liegen."},
	{"id": "brunnen", "kategorie": "deko", "name": "Brunnen", "preis": 500, "groesse": 2, "level": 4, "deko": 15,
		"text": "Große Deko: Tiere in Gehegen daneben werden viel glücklicher."},
	{"id": "statue", "kategorie": "deko", "name": "Tier-Statue", "preis": 1000, "groesse": 2, "level": 6, "deko": 25,
		"text": "Prächtige Deko: Tiere in Gehegen daneben werden sehr glücklich."},
]

# ---------------------------------------------------------------- Pflege
const FUTTER_DAUER := 300.0 # Sekunden, bis ein volles Gehege wieder hungrig ist (ein halber Tag)
const FUTTER_TAG := [80, 200, 500, 1300] # Futterkosten pro Tier und Tag, je Seltenheit
const FUTTER_VARIANTE := {"": 1.0, "s": 2.0, "g": 3.0} # schimmernde und goldene Tiere fressen feineres Futter
const SPIELZEUG_PREIS := 200
const SPIELZEUG_LEVEL := 2
const AUTOMAT_PREIS := 800
const AUTOMAT_LEVEL := 4
const DEKO_MAX := 30


# ---------------------------------------------------------------- Zoo-Level
const MAX_LEVEL := 20
const EREIGNIS_LEVEL := 3 # ab hier gibt es Überraschungen (kranke Tiere, Ausbrüche, Sturm) und den Tierarzt
const PRUEFER_LEVEL := 5 # ab hier kommt der Zoo-Prüfer
const FANG_XP := [10, 25, 60, 150]


## Wie viel Erfahrung man von Level l bis zum nächsten Level braucht.
static func xp_fuer_level(l: int) -> int:
	# Jedes Level braucht etwas mehr Erfahrung als das davor
	return int(120.0 * pow(l, 1.5))


## Was mit diesem Level neu dazukommt (für Meldungen und das Auftrags-Fenster).
static func freischaltungen(l: int) -> Array:
	var liste: Array = []
	for b in BAUTEN:
		if b["level"] == l:
			liste.append(b["name"])
	for k in KARTEN:
		if k.get("level", 1) == l:
			liste.append("Karte " + k["name"])
	if l == SPIELZEUG_LEVEL:
		liste.append("Spielzeug")
	if l == AUTOMAT_LEVEL:
		liste.append("Futterautomat")
	if l == FischDaten.ANGEL_LEVEL:
		liste.append("Angeln")
	for i in range(FischDaten.BECKEN_START, FischDaten.BECKEN_MAX):
		if FischDaten.BECKEN_LEVEL[i] == l:
			liste.append("Aquarium-Becken %d" % (i + 1))
	if l == EREIGNIS_LEVEL:
		liste.append("Tierarzt")
		liste.append("Überraschungen im Zoo")
	if l == PRUEFER_LEVEL:
		liste.append("Zoo-Prüfer")
	if l > 1 and LevelZiele.personal_max(l) > LevelZiele.personal_max(l - 1):
		liste.append("bis zu %d Mitarbeiter je Sorte" % LevelZiele.personal_max(l))
	return liste


static func bau_daten(id: String) -> Dictionary:
	for b in BAUTEN:
		if b["id"] == id:
			return b
	return {}


# ---------------------------------------------------------------- Varianten
# Ein Tier wird als Text gespeichert, z.B. "loewe". Besondere Tiere bekommen
# ein Anhängsel: "loewe*s" = schimmernd, "loewe*g" = golden.
# Das Geschlecht steht ganz hinten: "loewe|m" = Männchen, "loewe*s|w" = schimmerndes Weibchen.
const SCHIMMER_CHANCE := 40 # 1 von 40 Tieren schimmert
const VARIANTE_FAKTOR := {"": 1, "s": 4, "g": 6} # so viel mehr Gäste und Geld


static func basis(art: String) -> String:
	return art.get_slice("|", 0).get_slice("*", 0)


static func variante(art: String) -> String:
	var ohne := art.get_slice("|", 0)
	return ohne.get_slice("*", 1) if "*" in ohne else ""


## "m" = Männchen, "w" = Weibchen, "" = unbekannt (z.B. die Tier-Statue).
static func geschlecht(art: String) -> String:
	return art.get_slice("|", 1) if "|" in art else ""


static func geschlecht_name(art: String) -> String:
	match geschlecht(art):
		"m":
			return "Männchen"
		"w":
			return "Weibchen"
	return ""


## Gibt dem Tier ein zufälliges Geschlecht, falls es noch keins hat.
static func mit_geschlecht(art: String) -> String:
	if geschlecht(art) != "":
		return art
	return art.get_slice("|", 0) + ("|m" if randi() % 2 == 0 else "|w")


## Gleiche Art (Löwe und Löwe), egal ob schimmernd oder golden.
static func gleiche_art(a: String, b: String) -> bool:
	return basis(a) == basis(b)


static func gueltig(art: String) -> bool:
	return TIERE.has(basis(art)) and VARIANTE_FAKTOR.has(variante(art)) and geschlecht(art) in ["", "m", "w"]


static func groesse_von(art: String) -> float:
	return TIERE[basis(art)]["groesse"]


## In welchem Biom (welcher Karte) lebt dieses Tier?
static func biom_von(art: String) -> int:
	var b := basis(art)
	for i in GEBIETE.size():
		if b in GEBIETE[i]["tiere"]:
			return i
	return 0


static func biom_name(art: String) -> String:
	return KARTEN[biom_von(art)]["name"]


static func name_von(art: String) -> String:
	var name: String = TIERE[basis(art)]["name"]
	match variante(art):
		"s":
			return name + " (schimmernd)"
		"g":
			return name + " (golden)"
	return name


## Was ein Tier am Tag frisst (in $).
static func futter_pro_tag(art: String) -> int:
	return roundi(FUTTER_TAG[seltenheit_von(art)] * FUTTER_VARIANTE.get(variante(art), 1.0))


static func seltenheit_von(art: String) -> int:
	return TIERE[basis(art)]["seltenheit"]


static func preis_von(art: String) -> int:
	return SELTENHEIT_PREIS[seltenheit_von(art)] * VARIANTE_FAKTOR[variante(art)]


static func paarung_zeit(art: String) -> float:
	return PAARUNG_ZEIT[seltenheit_von(art)]


static func trag_zeit(art: String) -> float:
	return TRAG_ZEIT[seltenheit_von(art)]


static func aufzucht_zeit(art: String) -> float:
	return AUFZUCHT_ZEIT[seltenheit_von(art)]


## Wie viele Babys? Meistens 1, manchmal Zwillinge, selten Drillinge.
static func wurf_groesse() -> int:
	var wurf := randi() % 100
	if wurf < DRILLINGE:
		return 3
	if wurf < DRILLINGE + ZWILLINGE:
		return 2
	return 1


static func wert_von(art: String) -> int:
	return SELTENHEIT_WERT[seltenheit_von(art)] * VARIANTE_FAKTOR[variante(art)]


## Wählt per Zufall ein Tier aus einem Gebiet.
## Zuerst wird die Seltenheit ausgelost (normal: 60 % Häufig, 28 % Selten,
## 10 % Sehr selten, 2 % Legendär), dann ein Tier dieser Stufe.
## "bonus" macht seltene Stufen wahrscheinlicher (Serie, Köder).
## "min_stufe" schließt niedrigere Stufen aus (tägliche Expedition).
## "schimmer_chance": 1 von so vielen Tieren schimmert.
static func zufallstier(gebiet_index: int, bonus := 1.0, min_stufe := 0, schimmer_chance := SCHIMMER_CHANCE) -> String:
	var liste: Array = GEBIETE[gebiet_index]["tiere"]
	var gewichte: Array = []
	var summe := 0.0
	for i in SELTENHEIT_GEWICHT.size():
		var w: float = 0.0 if i < min_stufe else float(SELTENHEIT_GEWICHT[i]) * (bonus if i > 0 else 1.0)
		gewichte.append(w)
		summe += w
	var wurf := randf() * summe
	var stufe := min_stufe
	for i in gewichte.size():
		wurf -= gewichte[i]
		if wurf < 0.0:
			stufe = i
			break
	var passend: Array = []
	for art in liste:
		if seltenheit_von(art) == stufe:
			passend.append(art)
	var ergebnis: String = liste[randi() % liste.size()] if passend.is_empty() else passend[randi() % passend.size()]
	if randi() % schimmer_chance == 0:
		ergebnis += "*s"
	return mit_geschlecht(ergebnis)


## Zeichnet ein Tier. Schimmernde und goldene Tiere bekommen Glanz und Funkeln.
# Posen beim Malen: "" = normal, "zu" = Augen zu (Blinzeln), "hinten" = von hinten (ohne Gesicht)
static var pose := ""
# true, während ein Tier in ein Bild gemalt wird (dann ohne Schatten und ohne Funkeln)
static var im_bild := false


static func zeichne_tier(ziel: CanvasItem, art: String, pos: Vector2, skala: float, blick_links: bool, mit_zeichen := true) -> void:
	zeichne_glanz(ziel, art, pos, skala)
	zeichne_koerper(ziel, basis(art), pos, TIERE[basis(art)]["groesse"] * skala, blick_links)
	zeichne_schmuck(ziel, art, pos, skala, blick_links, mit_zeichen)


## Leuchten hinter schimmernden und goldenen Tieren.
static func zeichne_glanz(ziel: CanvasItem, art: String, pos: Vector2, skala: float) -> void:
	var v := variante(art)
	if v == "":
		return
	var g: float = TIERE[basis(art)]["groesse"] * skala
	var zeit := Time.get_ticks_msec() / 1000.0
	var glanz := Color(1.0, 0.8, 0.2, 0.45) if v == "g" else Color.from_hsv(fmod(zeit * 0.3, 1.0), 0.5, 1.0, 0.45)
	ziel.draw_circle(pos + Vector2(0, -4.0 * g), 22.0 * g, glanz)


## Nur das Tier selbst (ohne Glanz, Sterne, Krone und Zeichen). "g" = fertige Größe.
static func zeichne_koerper(ziel: CanvasItem, b: String, pos: Vector2, g: float, blick_links: bool) -> void:
	match b:
		"kaninchen":
			_zeichne_kaninchen(ziel, pos, g, blick_links)
		"ziege":
			_zeichne_ziege(ziel, pos, g, blick_links)
		"schaf":
			_zeichne_schaf(ziel, pos, g, blick_links)
		"ente":
			_zeichne_ente(ziel, pos, g, blick_links)
		"esel":
			_zeichne_esel(ziel, pos, g, blick_links)
		"pfau":
			_zeichne_pfau(ziel, pos, g, blick_links)
		"alpaka":
			_zeichne_alpaka(ziel, pos, g, blick_links)
		"weisser_hirsch":
			_zeichne_hirsch(ziel, pos, g, blick_links)
		_:
			if not TierZeichnung.zeichne(ziel, b, pos, g, blick_links):
				_zeichne_einfach(ziel, b, TIERE[b]["farbe"], pos, g, blick_links)


## Funkeln, Krone, Lichtpunkte und das Zeichen für Männchen/Weibchen.
static func zeichne_schmuck(ziel: CanvasItem, art: String, pos: Vector2, skala: float, blick_links: bool, mit_zeichen := true) -> void:
	var b := basis(art)
	var v := variante(art)
	var g: float = TIERE[b]["groesse"] * skala
	var zeit := Time.get_ticks_msec() / 1000.0
	if b == "weisser_hirsch":
		# Funkelnde Lichtpunkte, die um den Hirsch schweben
		var s := 14.0 * g
		var d := -1.0 if blick_links else 1.0
		for i in 9:
			var w := zeit * 0.6 + i * TAU / 9.0
			var r := s * (1.3 + 0.35 * sin(zeit * 1.3 + i))
			var lp := pos + Vector2(d * s * 0.4, -s * 1.0) + Vector2(cos(w) * r * 1.1, sin(w) * r * 0.8)
			var hell := 0.5 + 0.5 * sin(zeit * 4.0 + i * 1.7)
			ziel.draw_circle(lp, s * 0.07 * (0.6 + hell), Color(1.0, 1.0, 0.9, 0.5 + 0.5 * hell))
			ziel.draw_circle(lp, s * 0.16 * (0.6 + hell), Color(0.85, 0.95, 1.0, 0.18))
	if v != "":
		# Funkelnde Sterne rund um das Tier
		for i in 4:
			var winkel := zeit * 1.5 + TAU * i / 4.0
			var p := pos + Vector2(cos(winkel) * 20.0 * g, sin(winkel) * 14.0 * g - 6.0 * g)
			var r: float = (2.0 + 1.5 * sin(zeit * 6.0 + i)) * max(1.0, g)
			var farbe_stern := Color(1.0, 0.9, 0.3) if v == "g" else Color.WHITE
			ziel.draw_line(p - Vector2(r * 1.6, 0), p + Vector2(r * 1.6, 0), farbe_stern, max(1.0, r * 0.5))
			ziel.draw_line(p - Vector2(0, r * 1.6), p + Vector2(0, r * 1.6), farbe_stern, max(1.0, r * 0.5))
	if v == "g":
		# Kleine Krone
		var k := pos + Vector2(0, -24.0 * g)
		var w := 6.0 * g
		ziel.draw_colored_polygon(PackedVector2Array([k + Vector2(-w, 0), k + Vector2(-w, -w * 0.9), k + Vector2(-w * 0.4, -w * 0.4),
			k + Vector2(0, -w * 1.1), k + Vector2(w * 0.4, -w * 0.4), k + Vector2(w, -w * 0.9), k + Vector2(w, 0)]), Color(1.0, 0.8, 0.1))
	if mit_zeichen:
		zeichne_geschlecht(ziel, pos + Vector2(15.0, -20.0) * skala, skala, geschlecht(art))



## Kleines Zeichen: blau mit Pfeil = Männchen, rosa mit Kreuz = Weibchen.
static func zeichne_geschlecht(ziel: CanvasItem, m: Vector2, skala: float, gs: String) -> void:
	if gs == "":
		return
	var r: float = max(4.5, 4.5 * skala)
	var farbe := Color(0.25, 0.55, 1.0) if gs == "m" else Color(1.0, 0.4, 0.7)
	var dicke: float = max(1.2, r * 0.22)
	ziel.draw_circle(m, r + dicke, Color.WHITE)
	ziel.draw_circle(m, r, farbe)
	if r < 6.0:
		return
	# Das Zeichen in Weiß: kleiner Kreis mit Pfeil oder Kreuz
	var k := m + (Vector2(-r * 0.12, r * 0.12) if gs == "m" else Vector2(0, -r * 0.15))
	ziel.draw_arc(k, r * 0.32, 0, TAU, 12, Color.WHITE, dicke)
	if gs == "m":
		var a := k + Vector2(r * 0.23, -r * 0.23)
		var b := k + Vector2(r * 0.6, -r * 0.6)
		ziel.draw_line(a, b, Color.WHITE, dicke)
		ziel.draw_line(b, b + Vector2(-r * 0.3, 0), Color.WHITE, dicke)
		ziel.draw_line(b, b + Vector2(0, r * 0.3), Color.WHITE, dicke)
	else:
		ziel.draw_line(k + Vector2(0, r * 0.32), k + Vector2(0, r * 0.8), Color.WHITE, dicke)
		ziel.draw_line(k + Vector2(-r * 0.22, r * 0.58), k + Vector2(r * 0.22, r * 0.58), Color.WHITE, dicke)


## Einfaches Platzhalter-Tier (Körper, Kopf, Ohren, Augen).
static func _zeichne_einfach(ziel: CanvasItem, art: String, farbe: Color, pos: Vector2, g: float, blick_links: bool) -> void:
	var rand := farbe.darkened(0.45)
	var richtung := -1.0 if blick_links else 1.0
	var koerper := 14.0 * g
	var kopf := 9.0 * g
	var kopf_pos := pos + Vector2(richtung * koerper * 0.95, -koerper * 0.55)
	ziel.draw_circle(pos + Vector2(0, koerper * 0.8), koerper * 0.9, Color(0, 0, 0, 0.18))
	ziel.draw_circle(pos, koerper + 2.0, rand)
	ziel.draw_circle(pos, koerper, farbe)
	ziel.draw_circle(kopf_pos + Vector2(-kopf * 0.6, -kopf * 0.8), kopf * 0.4, rand)
	ziel.draw_circle(kopf_pos + Vector2(kopf * 0.6, -kopf * 0.8), kopf * 0.4, rand)
	ziel.draw_circle(kopf_pos, kopf + 2.0, rand)
	ziel.draw_circle(kopf_pos, kopf, farbe.lightened(0.08))
	ziel.draw_circle(kopf_pos + Vector2(richtung * kopf * 0.35, -kopf * 0.15), max(1.5, kopf * 0.18), Color(0.05, 0.05, 0.05))
	var s := seltenheit_von(art)
	if s > 0:
		ziel.draw_circle(pos + Vector2(0, -koerper - kopf - 6.0), 4.0, SELTENHEIT_FARBEN[s])


## Augen zu (Blinzeln)? Dann nur einen Lidstrich malen.
static func _auge_zu(ziel: CanvasItem, auge: Vector2, r: float, rand: Color) -> bool:
	if pose != "zu":
		return false
	ziel.draw_arc(auge + Vector2(0, -r * 0.2), r, PI * 0.15, PI * 0.85, 8, rand, max(1.0, r * 0.35))
	return true


## Füllt eine (gedrehte) Ellipse.
static func _ellipse(ziel: CanvasItem, mitte: Vector2, rx: float, ry: float, farbe: Color, winkel := 0.0) -> void:
	if im_bild and farbe.a < 0.35 and farbe.r < 0.05 and farbe.g < 0.05 and farbe.b < 0.05:
		return # Schatten malt die Welt selbst
	var punkte := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		punkte.append(mitte + Vector2(cos(a) * rx, sin(a) * ry).rotated(winkel))
	ziel.draw_colored_polygon(punkte, farbe)


## Ellipse mit dunklem Rand.
static func _ellipse_rand(ziel: CanvasItem, mitte: Vector2, rx: float, ry: float, farbe: Color, rand: Color, dicke: float, winkel := 0.0) -> void:
	_ellipse(ziel, mitte, rx + dicke, ry + dicke, rand, winkel)
	_ellipse(ziel, mitte, rx, ry, farbe, winkel)


## Ein niedliches, flauschiges Kaninchen (weiß mit graubraunen Flecken).
static func _zeichne_kaninchen(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var weiss := Color(0.98, 0.98, 0.97)
	var fleck := Color(0.62, 0.57, 0.52)
	var rand := Color(0.45, 0.42, 0.4)
	var rosa := Color(1.0, 0.55, 0.7)
	var dicke: float = max(1.0, s * 0.08)
	# Schatten
	_ellipse(ziel, pos + Vector2(0, s * 0.95), s * 1.0, s * 0.3, Color(0, 0, 0, 0.18))
	# Puschelschwanz
	var schwanz := pos + Vector2(-d * s * 0.85, s * 0.25)
	ziel.draw_circle(schwanz, s * 0.36 + dicke, rand)
	ziel.draw_circle(schwanz, s * 0.36, weiss)
	for i in 5:
		var a := TAU * i / 5.0
		ziel.draw_circle(schwanz + Vector2(cos(a), sin(a)) * s * 0.3, s * 0.12, weiss)
	# Körper mit Fleck
	_ellipse_rand(ziel, pos + Vector2(0, s * 0.2), s * 0.8, s * 0.75, weiss, rand, dicke)
	_ellipse(ziel, pos + Vector2(-d * s * 0.32, s * 0.12), s * 0.42, s * 0.38, fleck)
	# Pfoten
	for x in [-0.32, 0.32]:
		_ellipse_rand(ziel, pos + Vector2(s * x + d * s * 0.1, s * 0.88), s * 0.24, s * 0.15, weiss, rand, dicke * 0.8)
	# Kopf-Position
	var kopf := pos + Vector2(d * s * 0.25, -s * 0.7)
	var kr := s * 0.62
	# Lange Ohren mit dunklen Spitzen (hinter dem Kopf)
	for seite in [-1.0, 1.0]:
		var winkel: float = seite * 0.28 + d * 0.12
		var basis: Vector2 = kopf + Vector2(seite * kr * 0.42, -kr * 0.55)
		var richtung := Vector2(0, -1).rotated(winkel)
		var mitte := basis + richtung * s * 0.55
		_ellipse_rand(ziel, mitte, s * 0.17, s * 0.62, weiss, rand, dicke, winkel)
		_ellipse(ziel, mitte + richtung * s * 0.42, s * 0.14, s * 0.22, fleck, winkel)
		_ellipse(ziel, mitte + richtung * s * 0.02, s * 0.07, s * 0.36, Color(1.0, 0.8, 0.85), winkel)
	# Kopf, flauschig
	ziel.draw_circle(kopf, kr + dicke, rand)
	ziel.draw_circle(kopf, kr, weiss)
	for i in 7:
		var a := PI * 0.15 + PI * 0.7 * i / 6.0
		ziel.draw_circle(kopf + Vector2(cos(a), sin(a)) * kr * 0.85, kr * 0.22, weiss)
	# Fleck um ein Auge
	_ellipse(ziel, kopf + Vector2(-d * kr * 0.38, -kr * 0.12), kr * 0.38, kr * 0.32, fleck, -0.3 * d)
	if pose == "hinten":
		return
	# Große Augen mit Glanzpunkt
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.12 + seite * kr * 0.36, -kr * 0.1)
		if _auge_zu(ziel, auge, kr * 0.2, rand):
			continue
		ziel.draw_circle(auge, kr * 0.2, Color(0.08, 0.08, 0.1))
		ziel.draw_circle(auge + Vector2(-kr * 0.06, -kr * 0.07), kr * 0.07, Color.WHITE)
	# Bäckchen
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(kopf + Vector2(d * kr * 0.12 + seite * kr * 0.55, kr * 0.25), kr * 0.13, Color(1.0, 0.6, 0.7, 0.45))
	# Nase, Zähne und Schnurrhaare
	var nase := kopf + Vector2(d * kr * 0.12, kr * 0.22)
	ziel.draw_colored_polygon(PackedVector2Array([nase + Vector2(-kr * 0.12, -kr * 0.06), nase + Vector2(kr * 0.12, -kr * 0.06), nase + Vector2(0, kr * 0.08)]), rosa)
	ziel.draw_rect(Rect2(nase + Vector2(-kr * 0.09, kr * 0.13), Vector2(kr * 0.18, kr * 0.16)), Color.WHITE)
	ziel.draw_line(nase + Vector2(0, kr * 0.13), nase + Vector2(0, kr * 0.29), rand, max(1.0, dicke * 0.5))
	if s > 8.0:
		for seite in [-1.0, 1.0]:
			for k in [-0.08, 0.06]:
				ziel.draw_line(nase + Vector2(seite * kr * 0.2, kr * 0.04), nase + Vector2(seite * kr * 0.75, kr * (0.04 + k * 2.0)), Color(0.5, 0.5, 0.5, 0.8), 1.0)


## Eine fröhliche Stockente mit grünem Kopf, Federschopf und großen Augen.
static func _zeichne_ente(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var rand := Color(0.3, 0.25, 0.2)
	var dicke: float = max(1.0, s * 0.07)
	var gruen := Color(0.27, 0.6, 0.25)
	var beige := Color(0.9, 0.86, 0.78)
	var grau := Color(0.6, 0.55, 0.48)
	var brust := Color(0.78, 0.38, 0.15)
	var schnabel := Color(0.98, 0.72, 0.2)
	# Schatten
	_ellipse(ziel, pos + Vector2(0, s * 0.75), s * 1.1, s * 0.28, Color(0, 0, 0, 0.18))
	# Schwanzfedern hinten, nach oben
	var hinten := pos + Vector2(-d * s * 0.8, -s * 0.35)
	for i in 3:
		var w: float = -d * (0.25 + i * 0.3)
		_ellipse_rand(ziel, hinten + Vector2(-d * s * 0.08 * i, s * 0.05 * i), s * 0.15, s * 0.42, grau if i == 1 else beige, rand, dicke, w)
	# Körper
	_ellipse_rand(ziel, pos + Vector2(0, s * 0.15), s * 1.0, s * 0.62, beige, rand, dicke)
	# Rotbraune Brust vorne
	_ellipse(ziel, pos + Vector2(d * s * 0.55, s * 0.12), s * 0.48, s * 0.58, brust)
	# Flügel mit grauen Federspitzen
	var fluegel := pos + Vector2(-d * s * 0.2, s * 0.02)
	_ellipse_rand(ziel, fluegel, s * 0.68, s * 0.42, beige.lightened(0.05), rand, dicke * 0.8, -d * 0.12)
	for i in 3:
		_ellipse(ziel, fluegel + Vector2(-d * s * (0.4 + i * 0.1), s * (-0.05 + i * 0.13)), s * 0.28, s * 0.09, grau, -d * 0.35)
	# Hals mit weißem Ring
	var hals := pos + Vector2(d * s * 0.55, -s * 0.45)
	_ellipse_rand(ziel, hals, s * 0.26, s * 0.42, gruen, rand, dicke)
	_ellipse(ziel, hals + Vector2(0, s * 0.3), s * 0.27, s * 0.09, Color.WHITE)
	# Kopf
	var kopf := pos + Vector2(d * s * 0.6, -s * 1.05)
	var kr := s * 0.55
	# Federschopf
	for k in [-1.0, 1.0]:
		var spitze: Vector2 = kopf + Vector2(-d * kr * 0.35 + k * kr * 0.2, -kr * 1.55)
		var feder := PackedVector2Array([kopf + Vector2(-kr * 0.3, -kr * 0.7), spitze, kopf + Vector2(kr * 0.3, -kr * 0.7)])
		ziel.draw_colored_polygon(feder, gruen.darkened(0.1))
		ziel.draw_polyline(feder, rand, dicke)
	ziel.draw_circle(kopf, kr + dicke, rand)
	ziel.draw_circle(kopf, kr, gruen)
	ziel.draw_circle(kopf + Vector2(-kr * 0.25, -kr * 0.3), kr * 0.3, gruen.lightened(0.12))
	if pose == "hinten":
		return
	# Große Augen: weiß, blaue Iris, Pupille, Glanz
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.15 + seite * kr * 0.32, -kr * 0.15)
		if _auge_zu(ziel, auge, kr * 0.26, rand):
			continue
		_ellipse(ziel, auge, kr * 0.26, kr * 0.32, Color.WHITE)
		ziel.draw_circle(auge + Vector2(d * kr * 0.06, kr * 0.04), kr * 0.18, Color(0.2, 0.5, 0.95))
		ziel.draw_circle(auge + Vector2(d * kr * 0.08, kr * 0.05), kr * 0.1, Color(0.05, 0.05, 0.1))
		ziel.draw_circle(auge + Vector2(d * kr * 0.02, -kr * 0.04), kr * 0.05, Color.WHITE)
	# Breiter, lachender Schnabel
	var sp := kopf + Vector2(d * kr * 0.55, kr * 0.35)
	_ellipse_rand(ziel, sp + Vector2(0, kr * 0.12), kr * 0.5, kr * 0.2, schnabel.darkened(0.1), rand, dicke * 0.8, d * 0.1)
	_ellipse(ziel, sp + Vector2(0, kr * 0.13), kr * 0.3, kr * 0.09, Color(0.95, 0.5, 0.55), d * 0.1)
	_ellipse_rand(ziel, sp, kr * 0.58, kr * 0.16, schnabel, rand, dicke * 0.8, -d * 0.08)


## Eine freundliche Ziege mit gebogenen Hörnern und orangem Schopf.
static func _zeichne_ziege(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var rand := Color(0.22, 0.18, 0.15)
	var dicke: float = max(1.0, s * 0.07)
	var fell := Color(0.89, 0.8, 0.6)
	var hell := Color(0.97, 0.94, 0.85)
	var orange := Color(0.92, 0.6, 0.3)
	var huf := Color(0.4, 0.38, 0.38)
	# Schatten
	_ellipse(ziel, pos + Vector2(0, s * 0.95), s * 1.1, s * 0.25, Color(0, 0, 0, 0.18))
	# Beine (hintere etwas dunkler)
	for bein in [[-0.6, 0.85], [0.55, 0.85], [-0.4, 1.0], [0.75, 1.0]]:
		var x: float = d * s * bein[0]
		var schatten: float = bein[1]
		var oben := pos + Vector2(x, s * 0.2)
		var breite := s * 0.22
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2 + dicke, 0), Vector2(breite + dicke * 2, s * 0.75)), rand)
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2, 0), Vector2(breite, s * 0.4)), fell * Color(schatten, schatten, schatten))
		ziel.draw_rect(Rect2(oben + Vector2(-breite / 2, s * 0.4), Vector2(breite, s * 0.22)), orange * Color(schatten, schatten, schatten))
		ziel.draw_rect(Rect2(oben + Vector2(-breite / 2, s * 0.62), Vector2(breite, s * 0.12)), huf)
	# Schwanz hinten, nach oben
	var schwanz := pos + Vector2(-d * s * 0.95, -s * 0.35)
	_ellipse_rand(ziel, schwanz, s * 0.13, s * 0.32, orange, rand, dicke, -d * 0.5)
	# Körper mit hellem Bauch
	_ellipse_rand(ziel, pos, s * 0.9, s * 0.52, fell, rand, dicke)
	_ellipse(ziel, pos + Vector2(0, s * 0.26), s * 0.6, s * 0.18, hell)
	# Hals und helle Brust
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.85)
	var hals := PackedVector2Array([pos + Vector2(d * s * 0.45, -s * 0.35), kopf + Vector2(-d * s * 0.25, s * 0.1),
		kopf + Vector2(d * s * 0.2, s * 0.25), pos + Vector2(d * s * 0.95, s * 0.1)])
	ziel.draw_colored_polygon(hals, fell)
	_ellipse(ziel, pos + Vector2(d * s * 0.75, -s * 0.05), s * 0.25, s * 0.38, hell)
	var kr := s * 0.48
	# Gebogene Hörner: erst nach oben, dann nach hinten
	for k in [-0.42, 0.38]:
		var basis: Vector2 = kopf + Vector2(kr * k, -kr * 0.65)
		var spitze := basis + Vector2(-d * kr * 0.85 + kr * k * 0.6, -kr * 0.95)
		var kontrolle := basis + Vector2(d * kr * 0.1 + kr * k * 0.4, -kr * 1.4)
		for lage in [0, 1]:
			for i in 21:
				var t := i / 20.0
				var p := basis.lerp(kontrolle, t).lerp(kontrolle.lerp(spitze, t), t)
				var r := kr * (0.2 - 0.12 * t)
				if lage == 0:
					ziel.draw_circle(p, r + dicke, rand)
				else:
					ziel.draw_circle(p, r, Color(0.62, 0.62, 0.64) if i % 5 != 4 else Color(0.5, 0.5, 0.52))
	# Ohren seitlich, rosa innen
	for seite in [-1.0, 1.0]:
		var ohr: Vector2 = kopf + Vector2(seite * kr * 0.95, -kr * 0.35)
		_ellipse_rand(ziel, ohr, kr * 0.45, kr * 0.2, fell, rand, dicke, seite * 0.35)
		_ellipse(ziel, ohr, kr * 0.3, kr * 0.11, Color(0.95, 0.55, 0.62), seite * 0.35)
	# Kopf mit heller Schnauze
	_ellipse_rand(ziel, kopf, kr * 0.8, kr, fell, rand, dicke)
	_ellipse(ziel, kopf + Vector2(d * kr * 0.05, kr * 0.5), kr * 0.55, kr * 0.4, hell)
	# Oranger Schopf
	for i in 3:
		_ellipse(ziel, kopf + Vector2(kr * (-0.25 + i * 0.2), -kr * 0.8), kr * 0.16, kr * 0.3, orange, (i - 1) * 0.5)
	if pose == "hinten":
		return
	# Große braune Augen
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.1 + seite * kr * 0.36, -kr * 0.1)
		if _auge_zu(ziel, auge, kr * 0.25, rand):
			continue
		ziel.draw_circle(auge, kr * 0.25 + dicke * 0.6, rand)
		ziel.draw_circle(auge, kr * 0.25, Color.WHITE)
		ziel.draw_circle(auge + Vector2(d * kr * 0.04, kr * 0.03), kr * 0.16, Color(0.45, 0.25, 0.12))
		ziel.draw_circle(auge + Vector2(d * kr * 0.05, kr * 0.04), kr * 0.08, Color(0.05, 0.05, 0.05))
		ziel.draw_circle(auge + Vector2(0, -kr * 0.05), kr * 0.05, Color.WHITE)
	# Rosa Nase und Lächeln
	var nase := kopf + Vector2(d * kr * 0.08, kr * 0.42)
	_ellipse_rand(ziel, nase, kr * 0.24, kr * 0.14, Color(0.85, 0.5, 0.55), rand, dicke * 0.7)
	ziel.draw_arc(nase + Vector2(0, kr * 0.05), kr * 0.28, PI * 0.2, PI * 0.8, 8, rand, max(1.0, dicke * 0.8))


## Ein grinsender grauer Esel mit langen Ohren und struppiger Mähne.
static func _zeichne_esel(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var rand := Color(0.2, 0.19, 0.2)
	var dicke: float = max(1.0, s * 0.07)
	var fell := Color(0.6, 0.59, 0.6)
	var dunkel := Color(0.4, 0.38, 0.4)
	var hell := Color(0.93, 0.91, 0.84)
	var maehne := Color(0.28, 0.26, 0.28)
	var huf := Color(0.48, 0.44, 0.4)
	_ellipse(ziel, pos + Vector2(0, s * 1.05), s * 1.1, s * 0.25, Color(0, 0, 0, 0.18))
	# Lange Beine: oben grau, unten dunkler, mit Hufen
	for bein in [[-0.6, 0.82], [0.55, 0.82], [-0.38, 1.0], [0.78, 1.0]]:
		var x: float = d * s * bein[0]
		var sch: float = bein[1]
		var oben := pos + Vector2(x, s * 0.2)
		var breite := s * 0.2
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2 + dicke, 0), Vector2(breite + dicke * 2, s * 0.86)), rand)
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2, 0), Vector2(breite, s * 0.45)), fell * Color(sch, sch, sch))
		ziel.draw_rect(Rect2(oben + Vector2(-breite / 2, s * 0.45), Vector2(breite, s * 0.27)), dunkel * Color(sch, sch, sch))
		_ellipse(ziel, oben + Vector2(d * breite * 0.15, s * 0.78), breite * 0.75, s * 0.08, huf)
	# Buschiger Schwanz
	var schwanz := pos + Vector2(-d * s * 0.9, -s * 0.1)
	ziel.draw_line(pos + Vector2(-d * s * 0.8, -s * 0.25), schwanz, rand, dicke * 2.5)
	ziel.draw_line(pos + Vector2(-d * s * 0.8, -s * 0.25), schwanz, fell, dicke * 1.2)
	for k in 3:
		_ellipse(ziel, schwanz + Vector2(-d * s * 0.08 * (k - 1), s * 0.25), s * 0.1, s * 0.25, maehne, -d * (k - 1) * 0.35)
	# Körper mit heller Brust und Bauch
	_ellipse_rand(ziel, pos, s * 0.92, s * 0.5, fell, rand, dicke)
	_ellipse(ziel, pos + Vector2(d * s * 0.1, s * 0.27), s * 0.62, s * 0.17, hell)
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.95)
	var hals := PackedVector2Array([pos + Vector2(d * s * 0.35, -s * 0.35), kopf + Vector2(-d * s * 0.3, s * 0.05),
		kopf + Vector2(d * s * 0.15, s * 0.3), pos + Vector2(d * s * 0.95, s * 0.1)])
	ziel.draw_colored_polygon(hals, fell)
	_ellipse(ziel, pos + Vector2(d * s * 0.78, -s * 0.05), s * 0.22, s * 0.36, hell)
	var kr := s * 0.46
	# Struppige Mähne am Hals
	for i in 9:
		var t := i / 8.0
		var p := (pos + Vector2(d * s * 0.3, -s * 0.4)).lerp(kopf + Vector2(-d * kr * 0.4, -kr * 0.6), t)
		_ellipse(ziel, p + Vector2(-d * s * 0.05, 0), s * 0.13, s * 0.26, maehne, -d * (0.4 + 0.3 * (i % 2)))
	# Lange Ohren mit hellem Inneren
	for seite in [-1.0, 1.0]:
		var ohr: Vector2 = kopf + Vector2(seite * kr * 0.5, -kr * 1.35)
		var w: float = seite * 0.3
		_ellipse_rand(ziel, ohr, kr * 0.26, kr * 0.7, fell, rand, dicke, w)
		_ellipse(ziel, ohr + Vector2(0, kr * 0.05), kr * 0.13, kr * 0.5, Color(0.9, 0.78, 0.72), w)
	# Kopf mit langer heller Schnauze
	_ellipse_rand(ziel, kopf, kr * 0.78, kr * 0.92, fell, rand, dicke)
	var maul := kopf + Vector2(d * kr * 0.12, kr * 0.62)
	_ellipse_rand(ziel, maul, kr * 0.62, kr * 0.45, hell, rand, dicke)
	# Schopf zwischen den Ohren
	for i in 4:
		_ellipse(ziel, kopf + Vector2(kr * (-0.3 + i * 0.2), -kr * 0.82), kr * 0.13, kr * 0.32, maehne, (i - 1.5) * 0.5)
	if pose == "hinten":
		return
	# Große bernsteinfarbene Augen
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.08 + seite * kr * 0.36, -kr * 0.2)
		if _auge_zu(ziel, auge, kr * 0.26, rand):
			continue
		ziel.draw_circle(auge, kr * 0.26 + dicke * 0.6, rand)
		ziel.draw_circle(auge, kr * 0.26, Color.WHITE)
		ziel.draw_circle(auge + Vector2(d * kr * 0.04, kr * 0.03), kr * 0.18, Color(0.85, 0.55, 0.12))
		ziel.draw_circle(auge + Vector2(d * kr * 0.05, kr * 0.04), kr * 0.09, Color(0.05, 0.05, 0.05))
		ziel.draw_circle(auge + Vector2(-kr * 0.03, -kr * 0.06), kr * 0.05, Color.WHITE)
		# Augenbraue, frech hochgezogen
		ziel.draw_arc(auge + Vector2(0, -kr * 0.12), kr * 0.3, PI * 1.15, PI * 1.85, 8, rand, max(1.0, dicke * 0.7))
	# Nüstern und breites Grinsen mit Zähnen
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(maul + Vector2(seite * kr * 0.25, -kr * 0.08), kr * 0.07, Color(0.45, 0.35, 0.35))
	var grinsen := PackedVector2Array()
	for i in 9:
		var a := PI * (0.1 + 0.8 * i / 8.0)
		grinsen.append(maul + Vector2(cos(a) * kr * 0.42, kr * 0.02 + sin(a) * kr * 0.3))
	ziel.draw_colored_polygon(grinsen, rand)
	ziel.draw_rect(Rect2(maul + Vector2(-kr * 0.24, kr * 0.08), Vector2(kr * 0.48, kr * 0.11)), Color.WHITE)


## Ein prächtiger Pfau mit blauem Hals und langem grünem Schweif voller Augenflecken.
static func _zeichne_pfau(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var rand := Color(0.1, 0.14, 0.25)
	var dicke: float = max(1.0, s * 0.06)
	var blau := Color(0.12, 0.35, 0.85)
	var hellblau := Color(0.25, 0.65, 0.95)
	var lila := Color(0.55, 0.45, 0.7)
	var gruen := Color(0.1, 0.55, 0.45)
	var gruen2 := Color(0.2, 0.7, 0.4)
	_ellipse(ziel, pos + Vector2(-d * s * 0.6, s * 1.0), s * 1.8, s * 0.22, Color(0, 0, 0, 0.18))
	# Dünne braune Beine
	var bein_farbe := Color(0.55, 0.42, 0.3)
	for x in [-0.05, 0.25]:
		var oben := pos + Vector2(d * s * x, s * 0.3)
		var unten := oben + Vector2(0, s * 0.68)
		ziel.draw_line(oben, unten, bein_farbe, max(1.0, s * 0.08))
		ziel.draw_line(unten, unten + Vector2(d * s * 0.2, 0), bein_farbe, max(1.0, s * 0.06))
		ziel.draw_line(unten, unten + Vector2(-d * s * 0.12, 0), bein_farbe, max(1.0, s * 0.06))
	if pose == "rad":
		_pfauenrad(ziel, pos, s, d, rand, dicke)
	else:
		# Langer Schweif, der hinten am Boden schleift
		var start := pos + Vector2(-d * s * 0.4, -s * 0.05)
		var ende := pos + Vector2(-d * s * 2.9, s * 0.8)
		var schweif := PackedVector2Array([start + Vector2(0, -s * 0.4), (start + ende) / 2 + Vector2(0, -s * 0.62), ende + Vector2(0, -s * 0.4),
			ende + Vector2(-d * s * 0.25, s * 0.05), ende + Vector2(d * s * 0.2, s * 0.2), start + Vector2(d * s * 0.2, s * 0.45)])
		var rand_poly := PackedVector2Array()
		var mitte := (start + ende) / 2
		for p in schweif:
			rand_poly.append(p + (p - mitte).normalized() * dicke * 1.5)
		ziel.draw_colored_polygon(rand_poly, rand)
		ziel.draw_colored_polygon(schweif, gruen)
		# Federn und Augenflecken
		for reihe in 4:
			for i in 6:
				var t := (i + 0.5 * (reihe % 2)) / 6.0 + 0.06
				var p := start.lerp(ende, t) + Vector2(0, s * (-0.38 + reihe * 0.22) * (1.0 - t * 0.2) - s * 0.12 * sin(t * PI))
				var r := s * (0.13 + 0.07 * t)
				_ellipse(ziel, p, r * 1.3, r, gruen2, -d * 0.4)
				ziel.draw_circle(p, r * 0.7, Color(0.95, 0.8, 0.15) if (i + reihe) % 3 != 0 else Color(0.95, 0.55, 0.15))
				ziel.draw_circle(p, r * 0.38, Color(0.1, 0.25, 0.55))
	# Körper: blaue Brust, violette geschuppte Flügel
	_ellipse_rand(ziel, pos, s * 0.62, s * 0.45, blau, rand, dicke)
	_ellipse(ziel, pos + Vector2(-d * s * 0.12, -s * 0.05), s * 0.42, s * 0.3, lila)
	for i in 6:
		var p := pos + Vector2(-d * s * (0.3 - (i % 3) * 0.17), -s * 0.15 + (i / 3) * s * 0.18)
		ziel.draw_arc(p, s * 0.09, 0.0, PI, 6, Color(0.4, 0.3, 0.55), max(1.0, dicke * 0.6))
	# Langer Hals und Kopf
	var kopf := pos + Vector2(d * s * 0.42, -s * 1.15)
	for i in 8:
		var t := i / 7.0
		var p := (pos + Vector2(d * s * 0.35, -s * 0.1)).lerp(kopf, t) + Vector2(d * s * 0.12 * sin(t * PI), 0)
		ziel.draw_circle(p, s * (0.22 - 0.06 * t) + dicke, rand)
	for i in 8:
		var t := i / 7.0
		var p := (pos + Vector2(d * s * 0.35, -s * 0.1)).lerp(kopf, t) + Vector2(d * s * 0.12 * sin(t * PI), 0)
		ziel.draw_circle(p, s * (0.22 - 0.06 * t), blau if t < 0.5 else hellblau.lerp(blau, 0.3))
	var kr := s * 0.24
	ziel.draw_circle(kopf, kr + dicke, rand)
	ziel.draw_circle(kopf, kr, hellblau)
	# Federkrone mit blauen Spitzen
	for k in 5:
		var w := -PI / 2 + (k - 2) * 0.22 - d * 0.15
		var spitze := kopf + Vector2(cos(w), sin(w)) * kr * 2.4
		ziel.draw_line(kopf, spitze, Color(0.85, 0.85, 0.9), max(1.0, dicke * 0.5))
		ziel.draw_circle(spitze, kr * 0.22, blau)
	# Gelber Schnabel
	ziel.draw_colored_polygon(PackedVector2Array([kopf + Vector2(d * kr * 0.7, -kr * 0.2), kopf + Vector2(d * kr * 1.7, kr * 0.15),
		kopf + Vector2(d * kr * 0.7, kr * 0.35)]), Color(0.95, 0.75, 0.2))
	# Weiß-schwarze Augenzeichnung
	if pose == "hinten":
		return
	var auge := kopf + Vector2(d * kr * 0.2, -kr * 0.1)
	_ellipse(ziel, auge, kr * 0.62, kr * 0.36, Color.WHITE, d * 0.2)
	if not _auge_zu(ziel, auge, kr * 0.3, rand):
		ziel.draw_circle(auge, kr * 0.3, rand)
		ziel.draw_circle(auge + Vector2(d * kr * 0.05, 0), kr * 0.2, Color(0.05, 0.05, 0.05))
		ziel.draw_circle(auge + Vector2(-kr * 0.05, -kr * 0.08), kr * 0.08, Color.WHITE)


## Ein flauschiges cremeweißes Alpaka mit Stirnfransen und rosa Bäckchen.

## Das aufgestellte Rad des Pfaus: ein großer Fächer aus Federn mit Augenflecken.
static func _pfauenrad(ziel: CanvasItem, pos: Vector2, s: float, d: float, rand: Color, dicke: float) -> void:
	var c := pos + Vector2(-d * s * 0.35, -s * 0.05)
	var r := s * 2.35
	var aussen := PackedVector2Array([c])
	var innen := PackedVector2Array([c])
	for i in 25:
		var w := PI + i * PI / 24.0
		var v := Vector2(cos(w) * 1.05, sin(w))
		aussen.append(c + v * (r + dicke * 1.5))
		innen.append(c + v * r)
	ziel.draw_colored_polygon(aussen, rand)
	ziel.draw_colored_polygon(innen, Color(0.1, 0.5, 0.42))
	# Federkiele vom Körper nach außen
	for i in 17:
		var w := PI + (i + 0.5) * PI / 17.0
		var v := Vector2(cos(w) * 1.05, sin(w))
		ziel.draw_line(c, c + v * r * 0.95, Color(0.15, 0.62, 0.45), max(1.0, s * 0.05))
	# Zwei Ringe Augenflecken
	for ring in 2:
		var anzahl := 13 if ring == 0 else 9
		var abstand := r * (0.8 if ring == 0 else 0.5)
		var fr := s * (0.2 if ring == 0 else 0.15)
		for i in anzahl:
			var w := PI + (i + 0.5) * PI / anzahl
			var p := c + Vector2(cos(w) * 1.05, sin(w)) * abstand
			_ellipse(ziel, p, fr * 1.1, fr * 1.35, Color(0.2, 0.72, 0.4), w + PI / 2)
			ziel.draw_circle(p, fr * 0.78, Color(0.95, 0.78, 0.15))
			ziel.draw_circle(p, fr * 0.5, Color(0.08, 0.3, 0.65))
			ziel.draw_circle(p, fr * 0.22, Color(0.05, 0.1, 0.25))

static func _zeichne_alpaka(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var rand := Color(0.35, 0.2, 0.15)
	var dicke: float = max(1.0, s * 0.07)
	var wolle := Color(0.97, 0.92, 0.84)
	var schatten := Color(0.88, 0.8, 0.7)
	var haut := Color(0.9, 0.8, 0.7)
	_ellipse(ziel, pos + Vector2(0, s * 1.0), s * 1.0, s * 0.22, Color(0, 0, 0, 0.18))
	# Kurze Beine mit dunklen Hufen, oben flauschig
	for bein in [[-0.55, 0.88], [0.45, 0.88], [-0.32, 1.0], [0.68, 1.0]]:
		var x: float = d * s * bein[0]
		var sch: float = bein[1]
		var oben := pos + Vector2(x, s * 0.35)
		var breite := s * 0.2
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2 + dicke, 0), Vector2(breite + dicke * 2, s * 0.6)), rand)
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2, 0), Vector2(breite, s * 0.52)), haut * Color(sch, sch, sch))
		_ellipse(ziel, oben + Vector2(d * breite * 0.1, s * 0.56), breite * 0.65, s * 0.06, Color(0.25, 0.15, 0.12))
		ziel.draw_circle(oben + Vector2(0, s * 0.1), breite * 0.85, wolle * Color(sch, sch, sch))
	# Kringel-Schwanz
	var schwanz := pos + Vector2(-d * s * 0.95, -s * 0.3)
	ziel.draw_circle(schwanz, s * 0.24 + dicke, rand)
	ziel.draw_circle(schwanz, s * 0.24, wolle)
	ziel.draw_circle(schwanz + Vector2(-d * s * 0.12, s * 0.12), s * 0.12, schatten)
	# Flauschiger Wolkenkörper
	var wolken := [[-0.6, 0.05], [-0.25, -0.2], [0.15, -0.22], [0.5, -0.05], [-0.45, 0.3], [0.0, 0.3], [0.45, 0.25]]
	for lage in [0, 1]:
		for w in wolken:
			var p: Vector2 = pos + Vector2(d * s * w[0], s * w[1])
			if lage == 0:
				ziel.draw_circle(p, s * 0.36 + dicke, rand)
			else:
				ziel.draw_circle(p, s * 0.36, wolle)
	# Wollkringel
	for w in [[-0.5, -0.05], [-0.1, 0.05], [0.25, -0.1], [-0.3, 0.3], [0.2, 0.3]]:
		var p: Vector2 = pos + Vector2(d * s * w[0], s * w[1])
		ziel.draw_arc(p, s * 0.08, 0.2, PI + 0.2, 6, schatten, max(1.0, dicke * 0.8))
	# Langer flauschiger Hals
	var kopf := pos + Vector2(d * s * 0.62, -s * 1.3)
	for lage in [0, 1]:
		for i in 6:
			var t := i / 5.0
			var p := (pos + Vector2(d * s * 0.45, -s * 0.15)).lerp(kopf + Vector2(-d * s * 0.05, s * 0.2), t)
			var r := s * (0.32 - 0.05 * t)
			if lage == 0:
				ziel.draw_circle(p, r + dicke, rand)
			else:
				ziel.draw_circle(p, r, wolle if i % 2 == 0 else wolle.lerp(schatten, 0.3))
	var kr := s * 0.42
	# Spitze Ohren mit rosa Innenseite
	for seite in [-1.0, 1.0]:
		var ohr: Vector2 = kopf + Vector2(seite * kr * 0.6, -kr * 1.05)
		var w2: float = seite * 0.25
		_ellipse_rand(ziel, ohr, kr * 0.2, kr * 0.5, wolle, rand, dicke, w2)
		_ellipse(ziel, ohr + Vector2(0, kr * 0.08), kr * 0.1, kr * 0.34, Color(0.92, 0.6, 0.55), w2)
	# Kopf mit flauschigen Wangen
	ziel.draw_circle(kopf, kr * 1.1 + dicke, rand)
	ziel.draw_circle(kopf, kr * 1.1, wolle)
	# Hautfarbenes Gesicht und Schnauze
	_ellipse(ziel, kopf + Vector2(d * kr * 0.1, kr * 0.2), kr * 0.66, kr * 0.6, haut)
	var schnauze := kopf + Vector2(d * kr * 0.25, kr * 0.5)
	_ellipse_rand(ziel, schnauze, kr * 0.35, kr * 0.25, haut.lerp(Color.WHITE, 0.25), rand, dicke * 0.7)
	# Stirnfransen
	for i in 5:
		var franse := kopf + Vector2(kr * (-0.6 + i * 0.3), -kr * 0.62 + abs(i - 2) * kr * 0.06)
		ziel.draw_circle(franse, kr * 0.25, wolle)
		ziel.draw_arc(franse, kr * 0.25, PI * 0.15, PI * 0.85, 6, schatten, max(1.0, dicke * 0.6))
	if pose == "hinten":
		return
	# Große glänzende Augen mit Wimpern
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.05 + seite * kr * 0.36, -kr * 0.05)
		if _auge_zu(ziel, auge, kr * 0.22, rand):
			continue
		ziel.draw_circle(auge, kr * 0.22, Color(0.08, 0.08, 0.1))
		ziel.draw_circle(auge + Vector2(-kr * 0.06, -kr * 0.07), kr * 0.08, Color.WHITE)
		ziel.draw_circle(auge + Vector2(kr * 0.07, kr * 0.07), kr * 0.04, Color.WHITE)
		for k in 2:
			var w: float = -PI / 2 + seite * (0.6 + k * 0.4)
			ziel.draw_line(auge + Vector2(cos(w), sin(w)) * kr * 0.2, auge + Vector2(cos(w), sin(w)) * kr * 0.34, Color(0.08, 0.08, 0.1), max(1.0, dicke * 0.6))
		# Rosa Bäckchen
		ziel.draw_circle(auge + Vector2(seite * kr * 0.12, kr * 0.33), kr * 0.13, Color(0.95, 0.55, 0.55, 0.75))
	# Nase und Lächeln
	ziel.draw_circle(schnauze + Vector2(0, -kr * 0.06), kr * 0.08, Color(0.45, 0.28, 0.25))
	ziel.draw_arc(schnauze + Vector2(0, kr * 0.0), kr * 0.18, PI * 0.2, PI * 0.8, 8, rand, max(1.0, dicke * 0.7))


## Ein leuchtend weißer Hirsch mit riesigem Geweih, sanftem Glühen und Funkeln.
static func _zeichne_hirsch(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var zeit := Time.get_ticks_msec() / 1000.0
	var rand := Color(0.45, 0.55, 0.62)
	var dicke: float = max(1.0, s * 0.06)
	var fell := Color(0.97, 0.98, 1.0)
	var schatten := Color(0.82, 0.88, 0.93)
	var geweih_farbe := Color(0.93, 0.95, 0.9)
	var kopf := pos + Vector2(d * s * 0.85, -s * 1.15)
	# Sanftes Glühen
	var puls := 0.85 + 0.15 * sin(zeit * 2.0)
	for i in 4:
		ziel.draw_circle(pos + Vector2(d * s * 0.3, -s * 0.5), s * (2.1 - i * 0.35) * puls, Color(0.85, 0.95, 1.0, 0.08))
	_ellipse(ziel, pos + Vector2(0, s * 1.05), s * 1.1, s * 0.25, Color(0.85, 0.95, 1.0, 0.35))
	# Schlanke Beine
	for bein in [[-0.6, 0.85], [0.5, 0.85], [-0.4, 1.0], [0.72, 1.0]]:
		var x: float = d * s * bein[0]
		var sch: float = bein[1]
		var oben := pos + Vector2(x, s * 0.2)
		var breite := s * 0.16
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2 + dicke, 0), Vector2(breite + dicke * 2, s * 0.85)), rand)
		ziel.draw_rect(Rect2(oben - Vector2(breite / 2, 0), Vector2(breite, s * 0.82)), fell * Color(sch, sch, sch))
		ziel.draw_rect(Rect2(oben + Vector2(-breite / 2, s * 0.74), Vector2(breite, s * 0.08)), Color(0.55, 0.6, 0.65))
	# Kleiner Schwanz
	_ellipse_rand(ziel, pos + Vector2(-d * s * 0.92, -s * 0.25), s * 0.12, s * 0.22, fell, rand, dicke, -d * 0.6)
	# Körper und Hals
	_ellipse_rand(ziel, pos, s * 0.9, s * 0.48, fell, rand, dicke)
	_ellipse(ziel, pos + Vector2(-d * s * 0.1, s * 0.22), s * 0.6, s * 0.15, schatten)
	var hals := PackedVector2Array([pos + Vector2(d * s * 0.4, -s * 0.35), kopf + Vector2(-d * s * 0.25, s * 0.0),
		kopf + Vector2(d * s * 0.15, s * 0.25), pos + Vector2(d * s * 0.9, s * 0.05)])
	var hals_rand := PackedVector2Array()
	var hm := (pos + kopf) / 2
	for p in hals:
		hals_rand.append(p + (p - hm).normalized() * dicke)
	ziel.draw_colored_polygon(hals_rand, rand)
	ziel.draw_colored_polygon(hals, fell)
	_ellipse_rand(ziel, pos, s * 0.88, s * 0.46, fell, fell, 0.0)
	_ellipse(ziel, pos + Vector2(-d * s * 0.1, s * 0.25), s * 0.55, s * 0.12, fell.lerp(schatten, 0.5))
	var kr := s * 0.42
	# Großes, verzweigtes Geweih
	for seite in [-1.0, 1.0]:
		var basis: Vector2 = kopf + Vector2(seite * kr * 0.35, -kr * 0.75)
		var punkte: Array = [basis]
		var p: Vector2 = basis
		for k in 4:
			p = p + Vector2(seite * kr * (0.55 - k * 0.08), -kr * (0.75 + k * 0.05))
			punkte.append(p)
		for lage in [0, 1]:
			var farbe := rand if lage == 0 else geweih_farbe
			var extra := dicke * 2.0 if lage == 0 else 0.0
			for k in 4:
				var a: Vector2 = punkte[k]
				var b: Vector2 = punkte[k + 1]
				ziel.draw_line(a, b, farbe, kr * (0.2 - k * 0.03) + extra)
				# Seitenzweige nach innen-oben
				var zweig: Vector2 = b + Vector2(-seite * kr * 0.35, -kr * (0.55 - k * 0.05))
				ziel.draw_line(b, zweig, farbe, kr * (0.13 - k * 0.02) + extra)
				if lage == 1:
					ziel.draw_circle(zweig, kr * (0.06 - k * 0.01), farbe)
			ziel.draw_line(punkte[4], punkte[4] + Vector2(seite * kr * 0.15, -kr * 0.5), farbe, kr * 0.08 + extra)
	# Ohren
	for seite in [-1.0, 1.0]:
		var ohr: Vector2 = kopf + Vector2(seite * kr * 1.0, -kr * 0.35)
		_ellipse_rand(ziel, ohr, kr * 0.48, kr * 0.2, fell, rand, dicke, seite * 0.35)
		_ellipse(ziel, ohr, kr * 0.3, kr * 0.1, Color(0.9, 0.85, 0.88), seite * 0.35)
	# Kopf mit schmaler Schnauze
	_ellipse_rand(ziel, kopf, kr * 0.68, kr * 0.85, fell, rand, dicke)
	_ellipse_rand(ziel, kopf + Vector2(d * kr * 0.08, kr * 0.62), kr * 0.38, kr * 0.32, fell, rand, dicke)
	_ellipse(ziel, kopf + Vector2(0, kr * 0.2), kr * 0.6, kr * 0.5, fell)
	ziel.draw_circle(kopf + Vector2(d * kr * 0.08, kr * 0.7), kr * 0.16, Color(0.2, 0.22, 0.26))
	if pose == "hinten":
		return
	# Sanfte Augen
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.05 + seite * kr * 0.33, -kr * 0.05)
		if _auge_zu(ziel, auge, kr * 0.16, rand):
			continue
		ziel.draw_circle(auge, kr * 0.16, Color(0.12, 0.15, 0.2))
		ziel.draw_circle(auge + Vector2(-kr * 0.04, -kr * 0.05), kr * 0.06, Color.WHITE)



## Ein fröhliches, flauschiges Schaf mit dunklem Gesicht und Schlappohren.
static func _zeichne_schaf(ziel: CanvasItem, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	var rand := Color(0.18, 0.2, 0.26)
	var dicke: float = max(1.0, s * 0.07)
	var wolle := Color(0.98, 0.96, 0.9)
	var wolle_schatten := Color(0.78, 0.82, 0.88)
	var gesicht := Color(0.33, 0.4, 0.52)
	var schnauze := Color(0.9, 0.78, 0.55)
	# Schatten (das Schaf hüpft etwas über dem Boden)
	_ellipse(ziel, pos + Vector2(0, s * 1.3), s * 0.9, s * 0.22, Color(0, 0, 0, 0.18))
	# Dunkle Beine mit Hufen, leicht schräg wie beim Hüpfen
	for bein in [[-0.55, -0.25], [-0.2, 0.15], [0.3, -0.2], [0.6, 0.3]]:
		var oben := pos + Vector2(d * s * bein[0], s * 0.35)
		var unten := oben + Vector2(d * s * bein[1], s * 0.8)
		ziel.draw_line(oben, unten, rand, s * 0.22 + dicke * 2)
		ziel.draw_line(oben, unten, gesicht, s * 0.22)
		ziel.draw_circle(unten, s * 0.14, rand)
	# Wollkörper aus vielen Löckchen
	var locken := 14
	for lage in [0, 1, 2]:
		for i in locken:
			var a := TAU * i / locken
			var p := pos + Vector2(cos(a) * s * 0.85, sin(a) * s * 0.55)
			var r := s * 0.32
			if lage == 0:
				ziel.draw_circle(p, r + dicke, rand)
			elif lage == 1:
				ziel.draw_circle(p, r, wolle_schatten if sin(a) > 0.3 else wolle)
	_ellipse(ziel, pos, s * 0.85, s * 0.55, wolle)
	for i in 5:
		var p := pos + Vector2(s * (-0.55 + i * 0.27), s * (0.05 + 0.2 * (i % 2)))
		ziel.draw_circle(p, s * 0.16, wolle_schatten)
		ziel.draw_circle(p + Vector2(-s * 0.03, -s * 0.04), s * 0.13, wolle)
	# Kopf: länglich, dunkel, etwas nach vorne geneigt
	var kopf := pos + Vector2(d * s * 0.75, -s * 0.55)
	var kr := s * 0.5
	var neigung := d * 0.35
	# Schlappohren
	for seite in [-1.0, 1.0]:
		var ohr: Vector2 = kopf + Vector2(seite * kr * 0.95, -kr * 0.35)
		_ellipse_rand(ziel, ohr, kr * 0.5, kr * 0.2, gesicht, rand, dicke, seite * 0.45)
	_ellipse_rand(ziel, kopf, kr * 0.75, kr * 1.0, gesicht, rand, dicke, neigung)
	# Helle Schnauze
	var schnauze_pos := kopf + Vector2(d * kr * 0.3, kr * 0.45)
	_ellipse(ziel, schnauze_pos, kr * 0.5, kr * 0.42, schnauze, neigung)
	# Wolllocke auf dem Kopf
	for i in 4:
		var p := kopf + Vector2(kr * (-0.45 + i * 0.3) - d * kr * 0.2, -kr * 0.95 + (i % 2) * kr * 0.1)
		ziel.draw_circle(p, kr * 0.28 + dicke, rand)
	for i in 4:
		var p := kopf + Vector2(kr * (-0.45 + i * 0.3) - d * kr * 0.2, -kr * 0.95 + (i % 2) * kr * 0.1)
		ziel.draw_circle(p, kr * 0.28, wolle)
	if pose == "hinten":
		return
	# Große Augen
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.05 + seite * kr * 0.33, -kr * 0.3)
		if _auge_zu(ziel, auge, kr * 0.28, rand):
			continue
		_ellipse(ziel, auge, kr * 0.28 + dicke * 0.6, kr * 0.33 + dicke * 0.6, rand)
		_ellipse(ziel, auge, kr * 0.28, kr * 0.33, Color.WHITE)
		ziel.draw_circle(auge + Vector2(d * kr * 0.08, kr * 0.04), kr * 0.11, Color(0.05, 0.05, 0.08))
		ziel.draw_circle(auge + Vector2(d * kr * 0.04, -kr * 0.02), kr * 0.04, Color.WHITE)
	# Offener, lachender Mund mit Zunge
	var mund := schnauze_pos + Vector2(-d * kr * 0.05, kr * 0.12)
	var mund_punkte := PackedVector2Array()
	for i in 9:
		var a := PI * i / 8.0
		mund_punkte.append(mund + Vector2(cos(a) * kr * 0.32, sin(a) * kr * 0.3))
	ziel.draw_colored_polygon(mund_punkte, Color(0.35, 0.1, 0.1))
	_ellipse(ziel, mund + Vector2(0, kr * 0.17), kr * 0.18, kr * 0.09, Color(0.95, 0.45, 0.3))
	ziel.draw_polyline(mund_punkte, rand, max(1.0, dicke * 0.7))
	# Nase
	ziel.draw_arc(schnauze_pos + Vector2(d * kr * 0.12, -kr * 0.15), kr * 0.1, 0.2, PI - 0.2, 6, rand, max(1.0, dicke * 0.7))
