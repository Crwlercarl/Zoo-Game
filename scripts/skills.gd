class_name Skills
## Der Skillbaum: drei Zweige (Expedition, Forschung, Tiere).
## Skillpunkte gibt es vom Zoo-Prüfer: Für je 5 Bewertungen mit 5 Sternen gibt es 1 Punkt.

const FUENF_STERNE_PRO_PUNKT := 5
const START_PUNKTE := 1 # ein Punkt zum Ausprobieren gleich zu Beginn

const ZWEIGE := [
	{"id": "expedition", "name": "Expedition", "farbe": Color(0.95, 0.62, 0.2),
		"text": "Neue Karten und immer seltenere Tiere"},
	{"id": "forschung", "name": "Forschung", "farbe": Color(0.35, 0.65, 0.95),
		"text": "Mehr Geld, zufriedenere Gäste, neue Häuser"},
	{"id": "tiere", "name": "Tiere", "farbe": Color(0.45, 0.8, 0.35),
		"text": "Glücklichere Tiere, besseres Futter, Zucht"},
]

## "braucht" = diese Skills müssen schon gelernt sein. "reihe" = Stufe im Zweig (für die Anzeige).
const LISTE := [
	# Expedition
	{"id": "savanne", "zweig": "expedition", "reihe": 0, "kosten": 1, "braucht": [], "symbol": "karte",
		"name": "Reise in die Savanne", "text": "Du darfst die Karte Savanne freischalten (dazu Aufgaben und Geld, siehe Karten)."},
	{"id": "fallen", "zweig": "expedition", "reihe": 1, "kosten": 1, "braucht": ["savanne"], "symbol": "kompass",
		"name": "Bessere Fallen", "text": "Seltene Tiere kommen bei Expeditionen doppelt so oft vor."},
	{"id": "eiswelt", "zweig": "expedition", "reihe": 1, "kosten": 1, "braucht": ["savanne"], "symbol": "karte",
		"name": "Reise in die Eiswelt", "text": "Du darfst die Karte Eiswelt freischalten."},
	{"id": "spurenleser", "zweig": "expedition", "reihe": 2, "kosten": 2, "braucht": ["fallen"], "symbol": "kompass",
		"name": "Spurenleser", "text": "Sehr seltene Tiere tauchen bei Expeditionen auf."},
	{"id": "dschungel", "zweig": "expedition", "reihe": 2, "kosten": 2, "braucht": ["eiswelt"], "symbol": "karte",
		"name": "Reise in den Dschungel", "text": "Du darfst die Karte Dschungel freischalten."},
	{"id": "schimmer", "zweig": "expedition", "reihe": 3, "kosten": 2, "braucht": ["spurenleser"], "symbol": "stern",
		"name": "Glitzer-Glück", "text": "Schimmernde Tiere kommen doppelt so oft vor."},
	{"id": "legenden", "zweig": "expedition", "reihe": 4, "kosten": 3, "braucht": ["spurenleser", "dschungel"], "symbol": "stern",
		"name": "Legenden-Jäger", "text": "Legendäre Tiere können bei Expeditionen auftauchen."},
	# Forschung
	{"id": "marktforschung", "zweig": "forschung", "reihe": 0, "kosten": 1, "braucht": [], "symbol": "markt",
		"name": "Marktforschung", "text": "Imbisse, Eiswagen und andere Stände verdienen 25 % mehr."},
	{"id": "service", "zweig": "forschung", "reihe": 1, "kosten": 1, "braucht": ["marktforschung"], "symbol": "kolben",
		"name": "Gäste-Service", "text": "Gäste werden langsamer hungrig und müde und sind schneller zufrieden."},
	{"id": "kleintierhaus", "zweig": "forschung", "reihe": 1, "kosten": 1, "braucht": ["marktforschung"], "symbol": "pfote",
		"name": "Kleintierhaus", "text": "Du kannst ein Kleintierhaus bauen: Terrarien mit Insekten und kleinen Tieren."},
	{"id": "gastronomie", "zweig": "forschung", "reihe": 2, "kosten": 2, "braucht": ["service"], "symbol": "markt",
		"name": "Gastronomie", "text": "Du kannst ein Restaurant bauen. Hungrige Gäste essen dort und ruhen sich aus."},
	{"id": "gewaechshaus", "zweig": "forschung", "reihe": 2, "kosten": 2, "braucht": ["kleintierhaus"], "symbol": "blume",
		"name": "Gewächshaus", "text": "Du kannst ein Gewächshaus bauen und Blumen und seltene Pflanzen züchten."},
	{"id": "werbung", "zweig": "forschung", "reihe": 3, "kosten": 2, "braucht": ["service"], "symbol": "auftrag",
		"name": "Werbung", "text": "20 % mehr Gäste kommen in deinen Zoo."},
	{"id": "vip", "zweig": "forschung", "reihe": 4, "kosten": 3, "braucht": ["werbung", "gastronomie"], "symbol": "stern",
		"name": "VIP-Zoo", "text": "Gäste finden einen 30 % höheren Eintritt noch fair."},
	# Tiere
	{"id": "pflege", "zweig": "tiere", "reihe": 0, "kosten": 1, "braucht": [], "symbol": "pfote",
		"name": "Tierpflege", "text": "Alle Tiere sind etwas glücklicher (+8 Glück)."},
	{"id": "futter", "zweig": "tiere", "reihe": 1, "kosten": 1, "braucht": ["pflege"], "symbol": "kiste",
		"name": "Gutes Futter", "text": "Futter kostet 25 % weniger und macht länger satt."},
	{"id": "grosse_gehege", "zweig": "tiere", "reihe": 1, "kosten": 1, "braucht": ["pflege"], "symbol": "hammer",
		"name": "Große Gehege", "text": "Gehege dürfen bis zu 8 x 8 Kacheln groß sein (sonst 6 x 6)."},
	{"id": "zucht", "zweig": "tiere", "reihe": 2, "kosten": 2, "braucht": ["futter"], "symbol": "pfote",
		"name": "Zucht-Profi", "text": "Babys kommen schneller zur Welt, Zwillinge sind häufiger."},
	{"id": "tierarzt", "zweig": "tiere", "reihe": 2, "kosten": 2, "braucht": ["grosse_gehege"], "symbol": "kolben",
		"name": "Tierarzt-Wissen", "text": "Tiere werden nur halb so oft krank und büxen seltener aus."},
	{"id": "tierfreund", "zweig": "tiere", "reihe": 3, "kosten": 3, "braucht": ["zucht", "tierarzt"], "symbol": "stern",
		"name": "Tierfreund", "text": "Alle Tiere sind viel schneller zufrieden (+12 Glück)."},
]

## Welche Skills gelernt sind (wird vom Hauptspiel gesetzt und gespeichert).
static var gelernt := {}


static func hat(id: String) -> bool:
	return gelernt.has(id)


static func daten(id: String) -> Dictionary:
	for s in LISTE:
		if s["id"] == id:
			return s
	return {}


## Kann der Skill gelernt werden? "" = ja, sonst der Grund.
static func grund(id: String, punkte: int) -> String:
	var s := daten(id)
	if s.is_empty():
		return "Unbekannt"
	if hat(id):
		return "Schon gelernt"
	for b in s["braucht"]:
		if not hat(b):
			return "Erst \"%s\" lernen" % daten(b)["name"]
	if punkte < int(s["kosten"]):
		return "Du brauchst %d Skillpunkt%s" % [s["kosten"], "" if s["kosten"] == 1 else "e"]
	return ""


## Welcher Skill schaltet diese Karte frei? "" = keiner nötig.
static func fuer_karte(karte: int) -> String:
	return ["", "savanne", "eiswelt", "dschungel"][karte] if karte < 4 else ""
