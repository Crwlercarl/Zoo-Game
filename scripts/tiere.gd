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
const SELTENHEIT_PREIS := [30, 120, 450, 1800]
# Wie viele Sekunden ein Tierpaar in der Brutstation für ein Baby braucht
const BRUT_ZEIT := [30.0, 60.0, 120.0, 240.0]
# Was die Nester der Brutstation kosten (das erste ist gratis)
const NEST_PREISE := [0, 1000, 3000]
# Wie schnell das Tier beim Fangen herumflitzt (Pixel pro Sekunde)
const SELTENHEIT_TEMPO := [170.0, 260.0, 360.0, 470.0]

# "groesse" bestimmt, wie gross das Tier im Gehege gezeichnet wird.
const TIERE := {
	"kaninchen": {"name": "Kaninchen", "seltenheit": 0, "farbe": Color(0.82, 0.72, 0.6), "groesse": 0.55},
	"ziege": {"name": "Ziege", "seltenheit": 0, "farbe": Color(0.95, 0.93, 0.88), "groesse": 0.75},
	"ente": {"name": "Ente", "seltenheit": 0, "farbe": Color(0.95, 0.9, 0.3), "groesse": 0.5},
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
	{"name": "Bauernhof-Land", "kosten": 50,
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
	{"name": "Savanne", "preis": 1500, "eltern": 0,
		"eingang": Vector2i(0, 10), "tore": {Vector2i(15, 0): 3},
		"gras": [Color(0.8, 0.72, 0.42), Color(0.77, 0.69, 0.4)], "aussen": Color(0.55, 0.47, 0.25),
		"gehege": Color(0.88, 0.78, 0.48), "baum": [Color(0.38, 0.5, 0.2), Color(0.45, 0.58, 0.24)], "baum_form": 1},
	{"name": "Eiswelt", "preis": 3000, "eltern": 0,
		"eingang": Vector2i(15, 21), "tore": {},
		"gras": [Color(0.9, 0.94, 0.98), Color(0.86, 0.91, 0.96)], "aussen": Color(0.6, 0.7, 0.8),
		"gehege": Color(0.75, 0.87, 0.95), "baum": [Color(0.2, 0.38, 0.32), Color(0.95, 0.97, 1.0)], "baum_form": 2},
	{"name": "Dschungel", "preis": 5000, "eltern": 1,
		"eingang": Vector2i(15, 21), "tore": {},
		"gras": [Color(0.22, 0.5, 0.25), Color(0.2, 0.46, 0.23)], "aussen": Color(0.1, 0.28, 0.12),
		"gehege": Color(0.3, 0.58, 0.3), "baum": [Color(0.08, 0.32, 0.12), Color(0.15, 0.45, 0.15)], "baum_form": 3},
]


# Alles, was man im Baumenü bauen kann. Neue Bauten einfach hier ergänzen.
# "groesse" = Kacheln pro Seite, "einnahme" = Geld pro neuem Gast (nur Stände).
const BAUTEN := [
	{"id": "weg", "name": "Weg", "preis": 10, "groesse": 1,
		"text": "Gäste laufen auf Wegen. Wische, um viele auf einmal zu bauen."},
	{"id": "gehege", "name": "Gehege", "preis": 300, "groesse": 4,
		"text": "Platz für 4 Tiere. Muss an einem Weg liegen."},
	{"id": "essen", "name": "Essensstand", "preis": 400, "groesse": 2, "einnahme": 3,
		"farbe": Color(0.85, 0.2, 0.15), "schild": "SNACKS",
		"text": "Gäste kaufen Snacks: +3 $ pro Gast. Muss an einem Weg liegen."},
	{"id": "merch", "name": "Merchstand", "preis": 600, "groesse": 2, "einnahme": 5,
		"farbe": Color(0.2, 0.4, 0.85), "schild": "SOUVENIRS",
		"text": "Gäste kaufen Souvenirs: +5 $ pro Gast. Muss an einem Weg liegen."},
]


static func bau_daten(id: String) -> Dictionary:
	for b in BAUTEN:
		if b["id"] == id:
			return b
	return {}


## In welchem Biom (welcher Karte) lebt dieses Tier?
static func biom_von(art: String) -> int:
	for i in GEBIETE.size():
		if art in GEBIETE[i]["tiere"]:
			return i
	return 0


static func biom_name(art: String) -> String:
	return KARTEN[biom_von(art)]["name"]

static func name_von(art: String) -> String:
	return TIERE[art]["name"]


static func seltenheit_von(art: String) -> int:
	return TIERE[art]["seltenheit"]


static func preis_von(art: String) -> int:
	return SELTENHEIT_PREIS[seltenheit_von(art)]


static func brutzeit_von(art: String) -> float:
	return BRUT_ZEIT[seltenheit_von(art)]


static func wert_von(art: String) -> int:
	return SELTENHEIT_WERT[seltenheit_von(art)]


## Wählt per Zufall ein Tier aus einem Gebiet.
## Zuerst wird die Seltenheit ausgelost (60 % Häufig, 28 % Selten,
## 10 % Sehr selten, 2 % Legendär), dann ein Tier dieser Stufe.
static func zufallstier(gebiet_index: int) -> String:
	var liste: Array = GEBIETE[gebiet_index]["tiere"]
	var summe := 0
	for g in SELTENHEIT_GEWICHT:
		summe += g
	var wurf := randi() % summe
	var stufe := 0
	for i in SELTENHEIT_GEWICHT.size():
		wurf -= SELTENHEIT_GEWICHT[i]
		if wurf < 0:
			stufe = i
			break
	var passend: Array = []
	for art in liste:
		if seltenheit_von(art) == stufe:
			passend.append(art)
	if passend.is_empty():
		return liste[randi() % liste.size()]
	return passend[randi() % passend.size()]


## Zeichnet ein einfaches Platzhalter-Tier (Körper, Kopf, Ohren, Augen).
static func zeichne_tier(ziel: CanvasItem, art: String, pos: Vector2, skala: float, blick_links: bool) -> void:
	var daten: Dictionary = TIERE[art]
	var farbe: Color = daten["farbe"]
	var g: float = daten["groesse"] * skala
	var rand := farbe.darkened(0.45)
	var richtung := -1.0 if blick_links else 1.0
	var koerper := 14.0 * g
	var kopf := 9.0 * g
	var kopf_pos := pos + Vector2(richtung * koerper * 0.95, -koerper * 0.55)
	# Schatten
	ziel.draw_circle(pos + Vector2(0, koerper * 0.8), koerper * 0.9, Color(0, 0, 0, 0.18))
	# Körper
	ziel.draw_circle(pos, koerper + 2.0, rand)
	ziel.draw_circle(pos, koerper, farbe)
	# Ohren
	ziel.draw_circle(kopf_pos + Vector2(-kopf * 0.6, -kopf * 0.8), kopf * 0.4, rand)
	ziel.draw_circle(kopf_pos + Vector2(kopf * 0.6, -kopf * 0.8), kopf * 0.4, rand)
	# Kopf
	ziel.draw_circle(kopf_pos, kopf + 2.0, rand)
	ziel.draw_circle(kopf_pos, kopf, farbe.lightened(0.08))
	# Auge
	ziel.draw_circle(kopf_pos + Vector2(richtung * kopf * 0.35, -kopf * 0.15), max(1.5, kopf * 0.18), Color(0.05, 0.05, 0.05))
	# Seltenheits-Punkt über dem Tier
	var s := seltenheit_von(art)
	if s > 0:
		ziel.draw_circle(pos + Vector2(0, -koerper - kopf - 6.0), 4.0, SELTENHEIT_FARBEN[s])
