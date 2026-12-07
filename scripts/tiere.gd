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


# ---------------------------------------------------------------- Varianten
# Ein Tier wird als Text gespeichert, z.B. "loewe". Besondere Tiere bekommen
# ein Anhängsel: "loewe*s" = schimmernd, "loewe*g" = golden.
const SCHIMMER_CHANCE := 40 # 1 von 40 Tieren schimmert
const VARIANTE_FAKTOR := {"": 1, "s": 4, "g": 6} # so viel mehr Gäste und Geld


static func basis(art: String) -> String:
	return art.get_slice("*", 0)


static func variante(art: String) -> String:
	return art.get_slice("*", 1) if "*" in art else ""


static func gueltig(art: String) -> bool:
	return TIERE.has(basis(art)) and VARIANTE_FAKTOR.has(variante(art))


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


static func seltenheit_von(art: String) -> int:
	return TIERE[basis(art)]["seltenheit"]


static func preis_von(art: String) -> int:
	return SELTENHEIT_PREIS[seltenheit_von(art)] * VARIANTE_FAKTOR[variante(art)]


static func brutzeit_von(art: String) -> float:
	return BRUT_ZEIT[seltenheit_von(art)]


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
	return ergebnis


## Zeichnet ein Tier. Schimmernde und goldene Tiere bekommen Glanz und Funkeln.
static func zeichne_tier(ziel: CanvasItem, art: String, pos: Vector2, skala: float, blick_links: bool) -> void:
	var b := basis(art)
	var v := variante(art)
	var g: float = TIERE[b]["groesse"] * skala
	var zeit := Time.get_ticks_msec() / 1000.0
	if v != "":
		var glanz := Color(1.0, 0.8, 0.2, 0.45) if v == "g" else Color.from_hsv(fmod(zeit * 0.3, 1.0), 0.5, 1.0, 0.45)
		ziel.draw_circle(pos + Vector2(0, -4.0 * g), 22.0 * g, glanz)
	match b:
		"kaninchen":
			_zeichne_kaninchen(ziel, pos, g, blick_links)
		"ziege":
			_zeichne_ziege(ziel, pos, g, blick_links)
		"schaf":
			_zeichne_schaf(ziel, pos, g, blick_links)
		"ente":
			_zeichne_ente(ziel, pos, g, blick_links)
		_:
			var farbe: Color = TIERE[b]["farbe"]
			if v == "g":
				farbe = Color(1.0, 0.8, 0.25)
			elif v == "s":
				farbe = Color.from_hsv(fmod(farbe.h + 0.5, 1.0), max(farbe.s, 0.45), min(1.0, farbe.v + 0.15))
			_zeichne_einfach(ziel, b, farbe, pos, g, blick_links)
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


## Füllt eine (gedrehte) Ellipse.
static func _ellipse(ziel: CanvasItem, mitte: Vector2, rx: float, ry: float, farbe: Color, winkel := 0.0) -> void:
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
	# Große Augen mit Glanzpunkt
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.12 + seite * kr * 0.36, -kr * 0.1)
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
	# Große Augen: weiß, blaue Iris, Pupille, Glanz
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.15 + seite * kr * 0.32, -kr * 0.15)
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
	# Große braune Augen
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.1 + seite * kr * 0.36, -kr * 0.1)
		ziel.draw_circle(auge, kr * 0.25 + dicke * 0.6, rand)
		ziel.draw_circle(auge, kr * 0.25, Color.WHITE)
		ziel.draw_circle(auge + Vector2(d * kr * 0.04, kr * 0.03), kr * 0.16, Color(0.45, 0.25, 0.12))
		ziel.draw_circle(auge + Vector2(d * kr * 0.05, kr * 0.04), kr * 0.08, Color(0.05, 0.05, 0.05))
		ziel.draw_circle(auge + Vector2(0, -kr * 0.05), kr * 0.05, Color.WHITE)
	# Rosa Nase und Lächeln
	var nase := kopf + Vector2(d * kr * 0.08, kr * 0.42)
	_ellipse_rand(ziel, nase, kr * 0.24, kr * 0.14, Color(0.85, 0.5, 0.55), rand, dicke * 0.7)
	ziel.draw_arc(nase + Vector2(0, kr * 0.05), kr * 0.28, PI * 0.2, PI * 0.8, 8, rand, max(1.0, dicke * 0.8))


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
	# Große Augen
	for seite in [-1.0, 1.0]:
		var auge: Vector2 = kopf + Vector2(d * kr * 0.05 + seite * kr * 0.33, -kr * 0.3)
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
