extends Node2D
## Die Spielwelt: Karte aus Kacheln, Wege, Gehege, Tiere und Gäste.
## Diese Datei kümmert sich ums Zeichnen und um die Regeln der Karte.

const BREITE := 30
const HOEHE := 22
const KACHEL := 64
const GRAS := 0
const WEG := 1
const GEHEGE := 2
const STAND := 3
const STAND_GROESSE := 2
const GEHEGE_GROESSE := 4
const GEHEGE_PLAETZE := 4
const MAX_GAESTE := 90
const GAST_TEMPO := 1.7 # Kacheln pro Sekunde

var kacheln := PackedInt32Array()
var gehege_karte := PackedInt32Array() # welche Gehege-Nummer liegt auf der Kachel (-1 = keine)
var distanz := PackedInt32Array() # Schritte vom Eingang über Wege (-1 = nicht erreichbar)
var baeume := {} # Vector2i -> Größe
var gehege := {} # Nummer -> {"rect": Rect2i, "tiere": Array}
var naechste_gehege_nummer := 1
var staende := {} # Nummer -> {"art": "essen"/"merch", "rect": Rect2i, "verdient": int}
var stand_karte := PackedInt32Array()
var naechste_stand_nummer := 1
var eingang := Vector2i(BREITE / 2, HOEHE - 1)
var gaeste: Array = []
var biom := 0 # welche Karte (siehe TierDaten.KARTEN)
var tore := {} # Vector2i -> Nummer der Nachbarkarte
var freigeschaltet: Array = [true, false, false, false] # wird vom Hauptspiel gesetzt
var regen := false # regnet (oder schneit) es gerade? Dann haben Gäste Schirme
var nacht := false # nachts schlafen die Tiere
var effekte: Array = [] # kleine Effekte: Münzen, Herzen, Staub (siehe effekt_...)
var _laedt := false # beim Laden keine Staubwolken
var _muenz_pause := {} # Stand-Nummer -> Sekunden bis zur nächsten Münze
var entfernte_brutstationen := 0 # alte Brutstationen, die beim Laden entfernt wurden
var _laternen: Array = [] # [Position, Richtung] der Laternen am Wegrand

# Vorschau beim Gehegebau
var vorschau_an := false
var vorschau_rect := Rect2i()
var vorschau_ok := false
# Hervorgehobenes Gehege (z.B. beim Tier einsetzen)
var markiere_gehege := false
var markiere_art := "" # welches Tier gerade eingesetzt wird (passt es ins Gehege?)
var getrennte_tiere := 0 # Tiere aus gemischten Gehegen, die beim Laden in die Kiste kamen
# Verschieben im Baumenü
var auswahl := {} # {"typ": "gehege"/"stand"/"weg", "id": Nummer oder Vector2i}
var zieh_an := false
var zieh_rect := Rect2i()
var zieh_ok := false
# Gehege, das gerade gestaltet wird (-1 = keins)
var gestalten_gehege := -1

var _schrift: Font
var _boden: Node2D # eigene Ebene für Gras und Wege, wird nur bei Änderungen neu gemalt
var _boden_stand := -1


func _ready() -> void:
	_schrift = ThemeDB.fallback_font
	_boden = Node2D.new()
	_boden.show_behind_parent = true
	_boden.draw.connect(func():
		_boden.draw_set_transform_matrix(Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), Vector2.ZERO))
		Landschaft.zeichne_boden(_boden, self))
	add_child(_boden)


# ---------------------------------------------------------------- Karte

func neue_karte(neues_biom: int = biom) -> void:
	biom = neues_biom
	var karte: Dictionary = TierDaten.KARTEN[biom]
	eingang = karte["eingang"]
	tore = karte["tore"].duplicate()
	var anzahl := BREITE * HOEHE
	kacheln.resize(anzahl)
	kacheln.fill(GRAS)
	gehege_karte.resize(anzahl)
	gehege_karte.fill(-1)
	stand_karte.resize(anzahl)
	stand_karte.fill(-1)
	staende.clear()
	naechste_stand_nummer = 1
	auswahl = {}
	zieh_an = false
	gehege.clear()
	gaeste.clear()
	baeume.clear()
	naechste_gehege_nummer = 1
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 4711 + biom * 97
	var baum_anzahl := 110 if biom == 3 else 70
	for i in baum_anzahl:
		var p := Vector2i(zufall.randi_range(0, BREITE - 1), zufall.randi_range(0, HOEHE - 1))
		baeume[p] = zufall.randf_range(0.7, 1.15)
	# Eingang und ein kurzer Startweg nach innen
	var innen := -aussen_richtung(eingang)
	for i in 5:
		var p := eingang + innen * i
		_setze(p, WEG)
		baeume.erase(p)
	_tore_setzen()
	berechne_distanz()
	_laternen_setzen()
	queue_redraw()


func _tore_setzen() -> void:
	for t in tore:
		_setze(t, WEG)
		baeume.erase(t)
		baeume.erase(t - aussen_richtung(t))
	_setze(eingang, WEG)
	baeume.erase(eingang)


## Zeigt vom Randfeld aus nach draußen (z.B. unten = DOWN).
func aussen_richtung(p: Vector2i) -> Vector2i:
	if p.y == HOEHE - 1:
		return Vector2i.DOWN
	if p.y == 0:
		return Vector2i.UP
	if p.x == 0:
		return Vector2i.LEFT
	return Vector2i.RIGHT


func ist_tor_oder_eingang(p: Vector2i) -> bool:
	return p == eingang or tore.has(p)


func idx(p: Vector2i) -> int:
	return p.y * BREITE + p.x


func in_karte(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < BREITE and p.y < HOEHE


func kachel(p: Vector2i) -> int:
	if not in_karte(p):
		return -1
	return kacheln[idx(p)]


func _setze(p: Vector2i, art: int) -> void:
	kacheln[idx(p)] = art


## Welche Kachel liegt an dieser Stelle auf dem (schrägen) Bild?
func kachel_bei(bild_pos: Vector2) -> Vector2i:
	var g := von_bild(bild_pos)
	return Vector2i(floori(g.x / KACHEL), floori(g.y / KACHEL))


## Schräge Ansicht (isometrisch): Aus Kachel-Koordinaten (gerade von oben) wird das Bild.
## Eine Kachel wird dabei zu einer Raute, doppelt so breit wie hoch.
func bild(g: Vector2) -> Vector2:
	return Vector2(g.x - g.y, (g.x + g.y) * 0.5)


func von_bild(b: Vector2) -> Vector2:
	return Vector2(b.x * 0.5 + b.y, b.y - b.x * 0.5)


## Wie weit hinten etwas steht: kleinere Werte werden zuerst gemalt.
func tiefe(g: Vector2) -> float:
	return g.x + g.y


## Die vier Ecken eines Feldes auf dem Bild (hinten, rechts, vorne, links).
func raute(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([bild(r.position), bild(Vector2(r.end.x, r.position.y)), bild(r.end), bild(Vector2(r.position.x, r.end.y))])


func raute_kacheln(r: Rect2i) -> PackedVector2Array:
	return raute(Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL))


## So groß ist die ganze Karte auf dem Bild.
func bild_grenzen() -> Rect2:
	return Rect2(Vector2(-HOEHE * KACHEL, 0), Vector2((BREITE + HOEHE) * KACHEL, (BREITE + HOEHE) * KACHEL * 0.5))


func mitte_von(p: Vector2i) -> Vector2:
	return Vector2(p) * KACHEL + Vector2(KACHEL, KACHEL) * 0.5


func groesse_in_pixeln() -> Vector2:
	return Vector2(BREITE * KACHEL, HOEHE * KACHEL)


# ---------------------------------------------------------------- Bauen

func kann_weg_bauen(p: Vector2i) -> bool:
	return kachel(p) == GRAS


func weg_bauen(p: Vector2i) -> bool:
	if not kann_weg_bauen(p):
		return false
	_setze(p, WEG)
	baeume.erase(p)
	berechne_distanz()
	queue_redraw()
	return true


func gehege_rect_bei(p: Vector2i) -> Rect2i:
	return rect_bei(p, GEHEGE_GROESSE)


## Ein quadratisches Feld der Größe "groesse" rund um die Kachel p.
func rect_bei(p: Vector2i, groesse: int) -> Rect2i:
	var start := p - Vector2i(groesse / 2, groesse / 2)
	start.x = clampi(start.x, 0, BREITE - groesse)
	start.y = clampi(start.y, 0, HOEHE - groesse)
	return Rect2i(start, Vector2i(groesse, groesse))


func kann_gehege_bauen(r: Rect2i) -> bool:
	return kann_platzieren(r, {})


## Ist das Feld frei? Kacheln, die zum Objekt "ausser" gehören, zählen als frei.
func kann_platzieren(r: Rect2i, ausser: Dictionary) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := Vector2i(x, y)
			if not in_karte(p):
				return false
			if kachel(p) == GRAS:
				continue
			if ausser.get("typ") == "gehege" and gehege_karte[idx(p)] == ausser["id"]:
				continue
			if ausser.get("typ") == "stand" and stand_karte[idx(p)] == ausser["id"]:
				continue
			if ausser.get("typ") == "weg" and p == ausser["id"]:
				continue
			return false
	return true


# ---------------------------------------------------------------- Stände

func stand_bauen(r: Rect2i, art: String) -> int:
	if not kann_platzieren(r, {}):
		return -1
	var nummer := naechste_stand_nummer
	naechste_stand_nummer += 1
	staende[nummer] = {"art": art, "rect": r, "verdient": 0}
	if art == "aquariat":
		var becken: Array = []
		for i in FischDaten.BECKEN_START:
			becken.append([])
		staende[nummer]["becken"] = becken
	_flaeche_setzen(r, STAND, nummer)
	if not _laedt:
		effekt_staub(r)
	queue_redraw()
	return nummer


func stand_bei(p: Vector2i) -> int:
	if not in_karte(p):
		return -1
	return stand_karte[idx(p)]


## Ein Stand verkauft nur etwas, wenn ein erreichbarer Weg daneben liegt.
func rect_am_weg(r: Rect2i) -> bool:
	for x in range(r.position.x, r.end.x):
		if erreichbar(Vector2i(x, r.position.y - 1)) or erreichbar(Vector2i(x, r.end.y)):
			return true
	for y in range(r.position.y, r.end.y):
		if erreichbar(Vector2i(r.position.x - 1, y)) or erreichbar(Vector2i(r.end.x, y)):
			return true
	return false


## Jeder neue Gast kauft an jedem Stand am Weg etwas. Gibt das Geld zurück.
## Jeder Gast kauft an den Ständen ein. Mehrere Stände derselben Art lohnen sich
## immer weniger: der zweite bringt die Hälfte, der dritte ein Viertel und so weiter.
func stand_einnahmen(essen_faktor := 1.0) -> int:
	var summe := 0
	var schon := {} # Art -> wie viele Stände dieser Art schon gezählt wurden
	for nummer in staende:
		var stand: Dictionary = staende[nummer]
		var daten := TierDaten.bau_daten(stand["art"])
		if daten.has("einnahme") and rect_am_weg(stand["rect"]):
			var n: int = schon.get(stand["art"], 0)
			schon[stand["art"]] = n + 1
			var betrag: int = roundi(float(daten["einnahme"]) / pow(2.0, n) * (essen_faktor if stand["art"] == "essen" else 1.0))
			stand["verdient"] += betrag
			summe += betrag
			if betrag > 0 and _muenz_pause.get(nummer, 0.0) <= 0.0:
				_muenz_pause[nummer] = 1.6
				var r: Rect2i = stand["rect"]
				effekt_muenze((Vector2(r.position) + Vector2(r.size.x / 2.0, 0.2)) * KACHEL, "+%d $" % betrag)
	return summe


func _flaeche_setzen(r: Rect2i, art: int, nummer: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := Vector2i(x, y)
			_setze(p, art)
			gehege_karte[idx(p)] = nummer if art == GEHEGE else -1
			stand_karte[idx(p)] = nummer if art == STAND else -1
			baeume.erase(p)
	_laternen_setzen()


# ---------------------------------------------------------------- Verschieben

## Was steht auf dieser Kachel? Leeres Dictionary = nichts Verschiebbares.
func objekt_bei(p: Vector2i) -> Dictionary:
	if gehege_bei(p) >= 0:
		return {"typ": "gehege", "id": gehege_bei(p)}
	if stand_bei(p) >= 0:
		return {"typ": "stand", "id": stand_bei(p)}
	if kachel(p) == WEG and not ist_tor_oder_eingang(p):
		return {"typ": "weg", "id": p}
	return {}


func objekt_rect(obj: Dictionary) -> Rect2i:
	match obj.get("typ", ""):
		"gehege":
			return gehege[obj["id"]]["rect"]
		"stand":
			return staende[obj["id"]]["rect"]
		"weg":
			return Rect2i(obj["id"], Vector2i.ONE)
	return Rect2i()


## Verschiebt ein Objekt so, dass seine linke obere Ecke bei "ziel" liegt.
func verschieben(obj: Dictionary, ziel: Vector2i) -> bool:
	var alt := objekt_rect(obj)
	var neu := Rect2i(ziel, alt.size)
	if neu.position == alt.position or not kann_platzieren(neu, obj):
		return false
	match obj["typ"]:
		"gehege":
			_flaeche_setzen(alt, GRAS, -1)
			_flaeche_setzen(neu, GEHEGE, obj["id"])
			gehege[obj["id"]]["rect"] = neu
			var versatz := Vector2(neu.position - alt.position) * KACHEL
			for tier in gehege[obj["id"]]["tiere"]:
				tier["pos"] += versatz
				tier["ziel"] += versatz
		"stand":
			_flaeche_setzen(alt, GRAS, -1)
			_flaeche_setzen(neu, STAND, obj["id"])
			staende[obj["id"]]["rect"] = neu
		"weg":
			_setze(alt.position, GRAS)
			_setze(neu.position, WEG)
			baeume.erase(neu.position)
			obj["id"] = neu.position
	berechne_distanz()
	queue_redraw()
	return true


func gehege_bauen(r: Rect2i) -> int:
	if not kann_gehege_bauen(r):
		return -1
	var nummer := naechste_gehege_nummer
	naechste_gehege_nummer += 1
	var boden: Array = []
	boden.resize(GEHEGE_GROESSE * GEHEGE_GROESSE)
	boden.fill(Gestaltung.standard_boden(biom))
	gehege[nummer] = {"rect": r, "tiere": [], "futter": 1.0, "spielzeug": false, "automat": false, "brut": false, "paarung": 0.0,
		"boden": boden, "objekte": {}}
	_flaeche_setzen(r, GEHEGE, nummer)
	if not _laedt:
		effekt_staub(r)
	queue_redraw()
	return nummer


func gehege_bei(p: Vector2i) -> int:
	if not in_karte(p):
		return -1
	return gehege_karte[idx(p)]


## Reißt ab, was auf der Kachel steht. Gibt zurück, was abgerissen wurde.
func abreissen(p: Vector2i) -> Dictionary:
	var art := kachel(p)
	if art == WEG:
		if ist_tor_oder_eingang(p):
			return {"fehler": "Eingänge und Tore können nicht abgerissen werden."}
		_setze(p, GRAS)
		berechne_distanz()
		queue_redraw()
		return {"was": "weg"}
	if art == GEHEGE:
		var nummer := gehege_bei(p)
		var daten: Dictionary = gehege[nummer]
		var r: Rect2i = daten["rect"]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var q := Vector2i(x, y)
				_setze(q, GRAS)
				gehege_karte[idx(q)] = -1
		var arten: Array = []
		for tier in daten["tiere"]:
			arten.append(tier["art"])
			arten.append_array(tier["babys"]) # Babys aus dem Brut-Anbau kommen mit in die Kiste
		gehege.erase(nummer)
		queue_redraw()
		return {"was": "gehege", "tiere": arten}
	if art == STAND:
		var nummer := stand_bei(p)
		var stand_art: String = staende[nummer]["art"]
		var fische: Array = []
		for becken in staende[nummer].get("becken", []):
			fische.append_array(becken)
		_flaeche_setzen(staende[nummer]["rect"], GRAS, -1)
		staende.erase(nummer)
		queue_redraw()
		return {"was": "stand", "art": stand_art, "fische": fische}
	if baeume.has(p):
		baeume.erase(p)
		queue_redraw()
		return {"was": "baum"}
	return {}


func freie_plaetze(nummer: int) -> int:
	return GEHEGE_PLAETZE - gehege[nummer]["tiere"].size()


## Welche Tierart lebt im Gehege? "" = noch leer.
func gehege_art(nummer: int) -> String:
	var tiere: Array = gehege[nummer]["tiere"]
	return "" if tiere.is_empty() else TierDaten.basis(tiere[0]["art"])


## In jedem Gehege lebt nur eine Tierart.
func passt_ins_gehege(nummer: int, art: String) -> bool:
	var schon := gehege_art(nummer)
	return schon == "" or schon == TierDaten.basis(art)


## Der Lebensraum (Weide, Teich ...) richtet sich nach dem ersten Tier.
func lebensraum(nummer: int) -> String:
	var schon := gehege_art(nummer)
	return "" if schon == "" else Lebensraum.von_tier(schon)


func tier_einsetzen(nummer: int, art: String) -> bool:
	if not gehege.has(nummer) or freie_plaetze(nummer) <= 0 or TierDaten.biom_von(art) != biom:
		return false
	if not passt_ins_gehege(nummer, art):
		return false
	var pos := _zufallspunkt_fuer(nummer, art)
	gehege[nummer]["tiere"].append({"art": art, "pos": pos, "ziel": pos, "warte": randf() * 2.0, "links": false,
		"phase": "", "rest": 0.0, "babys": []})
	return true


## Ist das Tier gerade schwanger oder zieht es Junge groß? Dann bleibt es im Brut-Anbau.
func tier_beschaeftigt(nummer: int, index: int) -> bool:
	var tiere: Array = gehege[nummer]["tiere"]
	return index >= 0 and index < tiere.size() and tiere[index]["phase"] != ""


## Nimmt ein Tier aus dem Gehege und gibt seine Art zurück.
func tier_entfernen(nummer: int, index: int) -> String:
	var tiere: Array = gehege[nummer]["tiere"]
	if index < 0 or index >= tiere.size() or tiere[index]["phase"] != "":
		return ""
	var art: String = tiere[index]["art"]
	tiere.remove_at(index)
	return art


## Kacheln im Gehege, auf denen der Brut-Anbau steht (hinten links, 2x2).
const BRUT_KACHELN := [0, 1, 4, 5]
## Auf dieser Kachel (vorne) steht der Futternapf.
const NAPF_KACHEL := 15


## Kann ein Tier auf dieser Kachel (0 bis 15) stehen?
func begehbar(nummer: int, i: int, art := "") -> bool:
	var g: Dictionary = gehege[nummer]
	if g["objekte"].has(i):
		return false
	if g["boden"][i] == "wasser" and not Gestaltung.kann_schwimmen(art):
		return false
	if g["brut"] and BRUT_KACHELN.has(i):
		return false
	return true


## Kacheln, die man gestalten darf (nicht unter dem Brut-Anbau).
func gestaltbare_kacheln(nummer: int) -> Array:
	var liste: Array = []
	for i in GEHEGE_GROESSE * GEHEGE_GROESSE:
		if not (gehege[nummer]["brut"] and BRUT_KACHELN.has(i)):
			liste.append(i)
	return liste


func kachel_im_gehege(nummer: int, i: int) -> Vector2i:
	return gehege[nummer]["rect"].position + Vector2i(i % GEHEGE_GROESSE, i / GEHEGE_GROESSE)


## Ein freier Platz im Gehege: nicht auf Bäumen, Felsen oder im Wasser (außer für Schwimmer).
func _zufallspunkt_fuer(nummer: int, art := "") -> Vector2:
	var frei: Array = []
	for i in GEHEGE_GROESSE * GEHEGE_GROESSE:
		if begehbar(nummer, i, art):
			frei.append(i)
	var r: Rect2i = gehege[nummer]["rect"]
	if frei.is_empty():
		return (Vector2(r.position) + Vector2(r.size) * 0.5) * KACHEL
	var k := kachel_im_gehege(nummer, frei[randi() % frei.size()])
	return Vector2(k) * KACHEL + Vector2(randf_range(14, KACHEL - 14), randf_range(14, KACHEL - 14))


## Wie gut passt das Gehege zu den Wünschen der Tiere? (0 bis 100)
func lebensraum_wert(nummer: int) -> int:
	var art := gehege_art(nummer)
	if art == "":
		return 0
	var g: Dictionary = gehege[nummer]
	return Gestaltung.bewertung(g["boden"], g["objekte"], art, gestaltbare_kacheln(nummer))["wert"]


## Richtet das Gehege passend zur Tierart ein. Gibt die neue Einrichtung zurück (ohne zu bauen).
func vorlage_fuer(nummer: int, art: String) -> Dictionary:
	var g: Dictionary = gehege[nummer]
	var frei := gestaltbare_kacheln(nummer)
	var v := Gestaltung.vorlage(art, GEHEGE_GROESSE, frei, g["boden"], NAPF_KACHEL)
	return v


func einrichtung_setzen(nummer: int, boden: Array, objekte: Dictionary) -> void:
	gehege[nummer]["boden"] = boden
	gehege[nummer]["objekte"] = objekte
	for tier in gehege[nummer]["tiere"]:
		if tier["phase"] == "":
			tier["ziel"] = _zufallspunkt_fuer(nummer, tier["art"])
			tier["pos"] = tier["ziel"]


# ---------------------------------------------------------------- Wege & Gäste

## Breitensuche vom Eingang aus: Wie weit ist jede Wegkachel entfernt?
func berechne_distanz() -> void:
	distanz.resize(BREITE * HOEHE)
	distanz.fill(-1)
	if kachel(eingang) != WEG:
		return
	var schlange: Array[Vector2i] = [eingang]
	distanz[idx(eingang)] = 0
	var kopf := 0
	while kopf < schlange.size():
		var p: Vector2i = schlange[kopf]
		kopf += 1
		for n in _nachbarn(p):
			if kachel(n) == WEG and distanz[idx(n)] == -1:
				distanz[idx(n)] = distanz[idx(p)] + 1
				schlange.append(n)
	_laternen_setzen()


func _nachbarn(p: Vector2i) -> Array[Vector2i]:
	return [p + Vector2i.UP, p + Vector2i.DOWN, p + Vector2i.LEFT, p + Vector2i.RIGHT]


func erreichbar(p: Vector2i) -> bool:
	return in_karte(p) and distanz[idx(p)] >= 0


## Ein Gehege zählt nur, wenn Gäste über einen Weg dorthin kommen.
func gehege_sichtbar(nummer: int) -> bool:
	var r: Rect2i = gehege[nummer]["rect"]
	for x in range(r.position.x, r.end.x):
		if erreichbar(Vector2i(x, r.position.y - 1)) or erreichbar(Vector2i(x, r.end.y)):
			return true
	for y in range(r.position.y, r.end.y):
		if erreichbar(Vector2i(r.position.x - 1, y)) or erreichbar(Vector2i(r.end.x, y)):
			return true
	return false


## Wie spannend ist der Zoo? Mehr und seltenere Tiere = mehr Gäste.
func attraktivitaet() -> int:
	var punkte := 0.0
	var arten := {}
	for nummer in gehege:
		if not gehege_sichtbar(nummer):
			continue
		var faktor := gaeste_faktor(nummer)
		var summe := 0.0
		for tier in gehege[nummer]["tiere"]:
			summe += TierDaten.wert_von(tier["art"])
			# Bonus für viele verschiedene Arten, auch der hängt vom Glück ab
			var b := TierDaten.basis(tier["art"])
			if not arten.has(b):
				arten[b] = true
				summe += 3.0
		punkte += summe * faktor
	return roundi(punkte)


## Wie viele Gäste lockt das Aquariat an? Zählt nur, wenn es an einem Weg liegt.
## Das Aquariat ist drinnen: Regen und Nacht machen ihm nichts aus.
func aquariat_punkte() -> int:
	var punkte := 0
	var arten := {}
	for nummer in staende:
		var stand: Dictionary = staende[nummer]
		if stand["art"] != "aquariat" or not rect_am_weg(stand["rect"]):
			continue
		for becken in stand["becken"]:
			for fisch in becken:
				punkte += FischDaten.wert_von(fisch)
				arten[fisch] = true
	return punkte + arten.size() * 3


# ---------------------------------------------------------------- Brut-Anbau

## Die Ecke des Geheges (in Pixeln), in der der Brut-Anbau steht.
func brut_rect(nummer: int) -> Rect2:
	var r: Rect2i = gehege[nummer]["rect"]
	return Rect2(Vector2(r.position) * KACHEL + Vector2(8, 8), Vector2(118, 110))


func napf_pos(nummer: int) -> Vector2:
	var r: Rect2i = gehege[nummer]["rect"]
	return Vector2(r.end) * KACHEL - Vector2(46, 30)


## Der Ball liegt in der Mitte und rollt, wenn ein Tier damit spielt.
func ball_pos(nummer: int) -> Vector2:
	var r: Rect2i = gehege[nummer]["rect"]
	return (Vector2(r.position) + Vector2(r.size) * Vector2(0.52, 0.6)) * KACHEL


## Wo die Mama im Brut-Anbau herumläuft (etwas Platz für die Babys lassen).
func _mama_platz(nummer: int) -> Rect2:
	var b := brut_rect(nummer)
	return Rect2(b.position + Vector2(34, 46), Vector2(b.size.x - 68, b.size.y - 76))


## Welches Tier ist gerade im Brut-Anbau (schwanger oder mit Jungen)? -1 = keins.
func brut_mutter(nummer: int) -> int:
	var tiere: Array = gehege[nummer]["tiere"]
	for i in tiere.size():
		if tiere[i]["phase"] != "":
			return i
	return -1


## Ein Weibchen, das ein Männchen derselben Art im Gehege hat. -1 = kein Paar.
func brut_paar(nummer: int) -> int:
	var tiere: Array = gehege[nummer]["tiere"]
	for i in tiere.size():
		if TierDaten.geschlecht(tiere[i]["art"]) != "w":
			continue
		for k in tiere.size():
			if TierDaten.geschlecht(tiere[k]["art"]) == "m" and TierDaten.gleiche_art(tiere[i]["art"], tiere[k]["art"]):
				return i
	return -1


func _baby_von(mutter: String) -> String:
	var baby := TierDaten.basis(mutter)
	# Schimmernde Mamas bekommen manchmal auch schimmernde Babys
	if TierDaten.variante(mutter) != "" and randi() % 4 == 0:
		baby += "*s"
	return TierDaten.mit_geschlecht(baby)


## Läuft jede Sekunde-Bruchteil: Paarung, Schwangerschaft und Aufzucht.
## Gibt zurück, was passiert ist, z.B. [{"typ": "geboren", "art": ..., "anzahl": 2}].
func brut_schritt(nummer: int, delta: float) -> Array:
	var g: Dictionary = gehege[nummer]
	var ereignisse: Array = []
	if not g["brut"]:
		return ereignisse
	var m := brut_mutter(nummer)
	if m >= 0:
		var mama: Dictionary = g["tiere"][m]
		mama["rest"] -= delta
		if mama["rest"] <= 0.0:
			if mama["phase"] == "schwanger":
				var babys: Array = []
				for i in TierDaten.wurf_groesse():
					babys.append(_baby_von(mama["art"]))
				mama["babys"] = babys
				mama["phase"] = "aufzucht"
				mama["rest"] = TierDaten.aufzucht_zeit(mama["art"])
				ereignisse.append({"typ": "geboren", "art": mama["art"], "anzahl": babys.size()})
			else:
				ereignisse.append({"typ": "gross", "art": mama["art"], "babys": mama["babys"]})
				mama["phase"] = ""
				mama["babys"] = []
				mama["rest"] = 0.0
				mama["ziel"] = _zufallspunkt_fuer(nummer, mama["art"])
		return ereignisse
	var w := brut_paar(nummer)
	if w < 0:
		g["paarung"] = 0.0
		return ereignisse
	var gl := glueck(nummer)
	if gl < TierDaten.BRUT_GLUECK:
		return ereignisse
	# Je glücklicher, desto schneller (1,2- bis 1,5-mal)
	g["paarung"] += delta * (0.5 + gl / 100.0)
	var weibchen: Dictionary = g["tiere"][w]
	if g["paarung"] >= TierDaten.paarung_zeit(weibchen["art"]):
		g["paarung"] = 0.0
		weibchen["phase"] = "schwanger"
		weibchen["rest"] = TierDaten.trag_zeit(weibchen["art"])
		weibchen["warte"] = 0.0
		var innen := _mama_platz(nummer)
		weibchen["ziel"] = innen.get_center()
		ereignisse.append({"typ": "schwanger", "art": weibchen["art"]})
	return ereignisse


## Was gerade im Brut-Anbau passiert, als Text und Fortschritt (0 bis 1).
func brut_status(nummer: int) -> Dictionary:
	var g: Dictionary = gehege[nummer]
	if not g["brut"]:
		return {"text": "", "anteil": 0.0}
	var m := brut_mutter(nummer)
	if m >= 0:
		var mama: Dictionary = g["tiere"][m]
		var name := TierDaten.name_von(mama["art"])
		if mama["phase"] == "schwanger":
			var gesamt := TierDaten.trag_zeit(mama["art"])
			return {"text": "%s ist schwanger! Die Babys kommen in %d Sekunden." % [name, ceili(mama["rest"])],
				"anteil": 1.0 - mama["rest"] / gesamt}
		var gesamt := TierDaten.aufzucht_zeit(mama["art"])
		var wie: String = ["ihr Baby", "ihre Zwillinge", "ihre Drillinge"][clampi(mama["babys"].size() - 1, 0, 2)]
		return {"text": "%s zieht %s groß. Noch %d Sekunden, dann kommen sie in die Kiste." % [name, wie, ceili(mama["rest"])],
			"anteil": 1.0 - mama["rest"] / gesamt}
	var w := brut_paar(nummer)
	if w < 0:
		return {"text": "Wartet auf ein Paar: ein Männchen und ein Weibchen derselben Art.", "anteil": 0.0}
	var gl := glueck(nummer)
	if gl < TierDaten.BRUT_GLUECK:
		return {"text": "Die Tiere sind nicht glücklich genug: %d %% von mindestens %d %%.\nFüttern, Spielzeug und Deko helfen." % [gl, TierDaten.BRUT_GLUECK],
			"anteil": 0.0}
	var gesamt := TierDaten.paarung_zeit(g["tiere"][w]["art"])
	return {"text": "Ein %s-Paar hat sich verliebt. Bald gibt es Nachwuchs!" % TierDaten.TIERE[TierDaten.basis(g["tiere"][w]["art"])]["name"],
		"anteil": g["paarung"] / gesamt}


func anzahl_fische(nummer: int) -> int:
	var n := 0
	for becken in staende[nummer].get("becken", []):
		n += becken.size()
	return n


# ---------------------------------------------------------------- Tierglück

## Wie glücklich sind die Tiere im Gehege? 0 bis 100.
## Futter bringt bis 40, ein passend gestaltetes Gehege bis 40, Spielzeug 10, Deko in der Nähe bis 10.
func glueck(nummer: int) -> int:
	var g: Dictionary = gehege[nummer]
	var punkte := float(g["futter"]) * 40.0
	punkte += lebensraum_wert(nummer) * 0.4
	if g["spielzeug"]:
		punkte += 10.0
	punkte += deko_bei(nummer) / 3.0
	return clampi(roundi(punkte), 0, 100)


## Deko-Punkte rund um ein Gehege (bis zu 2 Kacheln Abstand).
func deko_bei(nummer: int) -> int:
	var umkreis: Rect2i = gehege[nummer]["rect"].grow(2)
	var punkte := 0
	for s in staende:
		var daten := TierDaten.bau_daten(staende[s]["art"])
		if daten.has("deko") and umkreis.intersects(staende[s]["rect"]):
			punkte += int(daten["deko"])
	return min(punkte, TierDaten.DEKO_MAX)


## Glückliche Tiere locken mehr Gäste an, vernachlässigte kaum noch (0,25x bis 1,5x).
func gaeste_faktor(nummer: int) -> float:
	return 0.25 + glueck(nummer) / 100.0 * 1.25


## Was es kostet, den Napf wieder ganz zu füllen. Ein voller Napf reicht einen halben Tag.
func fuetter_kosten(nummer: int) -> int:
	var fehlt: float = 1.0 - float(gehege[nummer]["futter"])
	if fehlt <= 0.01:
		return 0
	return max(1, ceili(futter_pro_tag(nummer) / 2.0 * fehlt))


## Futterkosten aller Tiere im Gehege für einen ganzen Tag.
func futter_pro_tag(nummer: int) -> int:
	var summe := 0
	for t in gehege[nummer]["tiere"]:
		summe += TierDaten.futter_pro_tag(t["art"])
	return summe


func fuettern(nummer: int) -> void:
	gehege[nummer]["futter"] = 1.0


func gast_spawnen() -> bool:
	if gaeste.size() >= MAX_GAESTE or kachel(eingang) != WEG:
		return false
	var farbe := Color.from_hsv(randf(), 0.65, 0.95)
	var haut := [Color(1.0, 0.86, 0.72), Color(0.93, 0.74, 0.58), Color(0.76, 0.55, 0.38), Color(0.5, 0.34, 0.22)]
	var haare := [Color(0.2, 0.13, 0.08), Color(0.45, 0.28, 0.12), Color(0.95, 0.8, 0.4), Color(0.75, 0.3, 0.12), Color(0.15, 0.15, 0.18), Color(0.8, 0.8, 0.82)]
	var hosen := [Color(0.2, 0.3, 0.6), Color(0.25, 0.25, 0.3), Color(0.5, 0.38, 0.25), Color(0.85, 0.85, 0.8)]
	var wurf := randf()
	gaeste.append({
		"von": eingang, "nach": eingang, "t": 1.0, "vorher": eingang + aussen_richtung(eingang),
		"rest": randf_range(25.0, 45.0), "geht": false, "farbe": farbe,
		"versatz": Vector2(randf_range(-14, 14), randf_range(-14, 14)),
		"haut": haut[randi() % haut.size()], "haare": haare[randi() % haare.size()], "hose": hosen[randi() % hosen.size()],
		"kind": randf() < 0.3, "extra": "eis" if wurf < 0.2 else ("ballon" if wurf < 0.35 else ("hut" if wurf < 0.5 else "")),
		"ballon": Color.from_hsv(randf(), 0.7, 1.0), "staunen": 0.0, "blase": "", "schritt": randf() * 10.0,
	})
	return true


func _gehege_mit_tieren_neben(p: Vector2i) -> bool:
	for n in _nachbarn(p):
		var g := gehege_bei(n)
		if g >= 0 and not gehege[g]["tiere"].is_empty():
			return true
	return false


func _naechstes_ziel(gast: Dictionary) -> Variant:
	var hier: Vector2i = gast["von"]
	if gast["geht"]:
		if hier == eingang:
			return null # Gast verlässt den Zoo
		var d := distanz[idx(hier)]
		for n in _nachbarn(hier):
			if erreichbar(n) and distanz[idx(n)] < d:
				return n
		return null
	var moeglich: Array[Vector2i] = []
	for n in _nachbarn(hier):
		if kachel(n) == WEG and n != gast["vorher"]:
			moeglich.append(n)
	if moeglich.is_empty():
		var zurueck: Vector2i = gast["vorher"]
		if kachel(zurueck) == WEG:
			return zurueck
		return hier
	return moeglich[randi() % moeglich.size()]


func _process(delta: float) -> void:
	_tiere_bewegen(delta)
	_gaeste_bewegen(delta)
	_effekte_bewegen(delta)
	# Boden nur neu malen, wenn sich Wege oder die Karte geändert haben
	var stand := hash([kacheln, distanz, biom, tore.keys()])
	if stand != _boden_stand:
		_boden_stand = stand
		_boden.queue_redraw()
	queue_redraw()


func _tiere_bewegen(delta: float) -> void:
	for nummer in gehege:
		# Futter wird langsam aufgegessen
		if not gehege[nummer]["tiere"].is_empty():
			gehege[nummer]["futter"] = max(0.0, gehege[nummer]["futter"] - delta / TierDaten.FUTTER_DAUER)
		# Glückliche Tiere zeigen ab und zu ein Herzchen
		var tiere: Array = gehege[nummer]["tiere"]
		if not tiere.is_empty() and not nacht and randf() < delta * 0.25 and glueck(nummer) >= 75:
			var t: Dictionary = tiere[randi() % tiere.size()]
			effekt_herz(t["pos"] + Vector2(0, -30))
		for tier in tiere:
			if nacht and tier["phase"] == "":
				continue # nachts wird geschlafen
			if tier["warte"] > 0.0:
				tier["warte"] -= delta
				continue
			var pos: Vector2 = tier["pos"]
			var ziel: Vector2 = tier["ziel"]
			if pos.distance_to(ziel) < 2.0:
				var aktion: String = tier.get("aktion", "")
				if tier["phase"] != "":
					# Die Mama bleibt im Brut-Anbau
					var innen := _mama_platz(nummer)
					tier["ziel"] = innen.position + Vector2(randf() * innen.size.x, randf() * innen.size.y)
					tier["warte"] = randf_range(2.0, 5.0)
					tier["aktion"] = ""
				elif aktion != "" and not tier.get("dort", false):
					# Am Futternapf oder beim Ball angekommen
					tier["dort"] = true
					tier["warte"] = randf_range(3.0, 5.5)
					tier["links"] = aktion != "fressen"
				else:
					tier["aktion"] = ""
					tier["dort"] = false
					var wurf := randf()
					var g: Dictionary = gehege[nummer]
					if wurf < 0.22 and g["futter"] > 0.05:
						tier["aktion"] = "fressen"
						tier["ziel"] = napf_pos(nummer) + Vector2(randf_range(-34, -22), randf_range(-4, 6))
					elif wurf < 0.36 and g["spielzeug"]:
						tier["aktion"] = "spielen"
						tier["ziel"] = ball_pos(nummer) + Vector2(randf_range(16, 22) * (1 if randf() < 0.5 else -1), 4)
					else:
						tier["ziel"] = _zufallspunkt_fuer(nummer, tier["art"])
						tier["warte"] = randf_range(1.0, 4.0)
				continue
			tier["links"] = bild(ziel).x < bild(pos).x
			tier["pos"] = pos.move_toward(ziel, 28.0 * delta)


func _gaeste_bewegen(delta: float) -> void:
	var bleiben: Array = []
	for gast in gaeste:
		gast["rest"] -= delta
		if gast["rest"] <= 0.0 and not gast["geht"]:
			gast["geht"] = true
		if gast["staunen"] > 0.0:
			# Bleibt kurz vor einem Gehege stehen und staunt
			gast["staunen"] -= delta
			bleiben.append(gast)
			continue
		gast["t"] += delta * GAST_TEMPO
		gast["schritt"] += delta * (8.0 if gast["kind"] else 6.5)
		var weg_ok := true
		if gast["t"] >= 1.0:
			gast["t"] = 0.0
			if gast["nach"] != gast["von"]:
				gast["vorher"] = gast["von"]
			gast["von"] = gast["nach"]
			if kachel(gast["von"]) != WEG or (gast["geht"] and not erreichbar(gast["von"])):
				weg_ok = false
			else:
				var ziel = _naechstes_ziel(gast)
				if ziel == null:
					weg_ok = false
				else:
					gast["nach"] = ziel
					if not gast["geht"] and randf() < 0.12 and _gehege_mit_tieren_neben(gast["von"]):
						gast["staunen"] = randf_range(1.5, 3.0)
						gast["blase"] = ["!", "herz", "herz", "stern"][randi() % 4]
		if weg_ok:
			bleiben.append(gast)
	gaeste = bleiben


# ---------------------------------------------------------------- Laternen & Licht

## Laternen stehen an erreichbaren Wegen, an der Seite zur Wiese hin.
func _laternen_setzen() -> void:
	_laternen.clear()
	if distanz.size() != BREITE * HOEHE:
		return
	for y in HOEHE:
		for x in BREITE:
			var p := Vector2i(x, y)
			if kacheln[idx(p)] != WEG or ist_tor_oder_eingang(p) or distanz[idx(p)] < 0:
				continue
			if (x + y) % 3 != 0:
				continue
			for r in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if kachel(p + r) == GRAS:
					_laternen.append([mitte_von(p) + Vector2(r) * (KACHEL * 0.42), r])
					break


## Alle Lichter der Karte für die Nacht: [Position, Radius, Farbe, Glühbirne?].
func lichter() -> Array:
	var liste: Array = []
	for l in _laternen:
		liste.append([bild(l[0]) + Vector2(0, -54), 90.0, Color(1.0, 0.8, 0.4), true])
	liste.append([bild(mitte_von(eingang)), 120.0, Color(1.0, 0.75, 0.35)])
	for t in tore:
		liste.append([bild(mitte_von(t)), 100.0, Color(1.0, 0.75, 0.35)])
	for nummer in staende:
		var stand: Dictionary = staende[nummer]
		var r: Rect2i = stand["rect"]
		var m := bild((Vector2(r.position) + Vector2(r.size) / 2.0) * KACHEL) + Vector2(0, -30)
		match stand["art"]:
			"aquariat":
				liste.append([m, 230.0, Color(0.3, 0.7, 1.0)])
			"essen", "merch":
				liste.append([m, 120.0, Color(1.0, 0.7, 0.35)])
			"brunnen":
				liste.append([m, 90.0, Color(0.5, 0.8, 1.0)])
	return liste



# ---------------------------------------------------------------- Zeichnen

const TIER_GROESSE := 1.35 # Tiere und Gäste sind in der schrägen Ansicht etwas größer
const ZAUN_HOEHE := 26.0


func _draw() -> void:
	var karte: Dictionary = TierDaten.KARTEN[biom]
	var zeit := Time.get_ticks_msec() / 1000.0
	# 1. Alles, was flach auf dem Boden liegt (wird schräg gedreht)
	draw_set_transform_matrix(Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), Vector2.ZERO))
	for nummer in gehege:
		_zeichne_gehege_boden(nummer, zeit)
	for nummer in staende:
		_zeichne_stand_boden(nummer)
	_zeichne_flache_markierungen()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# 2. Alles Aufrechte, von hinten nach vorne
	var liste: Array = []
	for nummer in gehege:
		_gehege_teile(nummer, liste, zeit)
	for nummer in staende:
		var r: Rect2i = staende[nummer]["rect"]
		var n: int = nummer
		liste.append([tiefe((Vector2(r.position) + Vector2(r.size) * 0.5) * KACHEL), func(): _zeichne_stand(n, zeit)])
	for l in _laternen:
		var lp: Vector2 = l[0]
		liste.append([tiefe(lp), func(): _zeichne_laterne(bild(lp))])
	for p in baeume:
		var m := mitte_von(p)
		var g: float = baeume[p] * 1.35
		var bp: Vector2i = p
		liste.append([tiefe(m), func(): Landschaft.zeichne_baum(self, biom, karte, bp, bild(m) - Vector2(0, 14 * g), g, zeit)])
	_hecke_teile(liste, karte)
	# Eingang und Tore
	var eltern: int = karte["eltern"]
	var eingang_text: String = "EINGANG" if biom == 0 else "Tor: " + TierDaten.KARTEN[max(eltern, 0)]["name"]
	liste.append([tiefe(mitte_von(eingang)), func(): _zeichne_tor(eingang, eingang_text, true)])
	for t in tore:
		var ziel: int = tore[t]
		var offen: bool = freigeschaltet[ziel]
		var tp: Vector2i = t
		var text: String = ("Tor: " if offen else "Gesperrt: ") + TierDaten.KARTEN[ziel]["name"]
		liste.append([tiefe(mitte_von(tp)), func(): _zeichne_tor(tp, text, offen)])
	# Gäste
	for gast in gaeste:
		var a := mitte_von(gast["von"])
		var b := mitte_von(gast["nach"])
		var gp: Vector2 = a.lerp(b, gast["t"]) + gast["versatz"]
		var gd: Dictionary = gast
		var richtung := bild(b - a)
		liste.append([tiefe(gp), func(): _zeichne_gast(gd, bild(gp), richtung)])
	liste.sort_custom(func(x, y): return x[0] < y[0])
	for eintrag in liste:
		eintrag[1].call()
	# 3. Schilder, Markierungen und Effekte liegen obenauf
	for nummer in gehege:
		_zeichne_gehege_schild(nummer)
	for nummer in staende:
		_zeichne_stand_schild(nummer)
	_effekte_zeichnen()
	if vorschau_an and vorschau_ok:
		var mitte := bild((Vector2(vorschau_rect.position) + Vector2(vorschau_rect.size) * 0.5) * KACHEL)
		_text_mit_rand(mitte + Vector2(-100, 8), "Nochmal tippen", 22, Color.WHITE, 200)


func _text_mit_rand(p: Vector2, text: String, groesse: int, farbe: Color, breite := -1.0) -> void:
	var ausrichtung := HORIZONTAL_ALIGNMENT_CENTER if breite > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(_schrift, p, text, ausrichtung, breite, groesse, 5, Color(0, 0, 0, 0.6))
	draw_string(_schrift, p, text, ausrichtung, breite, groesse, farbe)


## Vorschau beim Bauen, Auswahl zum Verschieben (flach auf dem Boden, schon schräg gedreht).
func _zeichne_flache_markierungen() -> void:
	if vorschau_an:
		var farbe := Color(0.2, 1.0, 0.3, 0.35) if vorschau_ok else Color(1.0, 0.2, 0.2, 0.35)
		var vr := Rect2(Vector2(vorschau_rect.position) * KACHEL, Vector2(vorschau_rect.size) * KACHEL)
		draw_rect(vr, farbe)
		draw_rect(vr, farbe * Color(1, 1, 1, 2.5), false, 5.0)
	if not auswahl.is_empty():
		var ar := objekt_rect(auswahl)
		var apr := Rect2(Vector2(ar.position) * KACHEL, Vector2(ar.size) * KACHEL).grow(4)
		var puls := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 150.0)
		draw_rect(apr, Color(1.0, 0.85, 0.2, puls), false, 7.0)
	if zieh_an:
		var farbe := Color(0.2, 1.0, 0.3, 0.4) if zieh_ok else Color(1.0, 0.2, 0.2, 0.4)
		var zr := Rect2(Vector2(zieh_rect.position) * KACHEL, Vector2(zieh_rect.size) * KACHEL)
		draw_rect(zr, farbe)
		draw_rect(zr, farbe * Color(1, 1, 1, 2.2), false, 5.0)
	if markiere_gehege:
		for nummer in gehege:
			var frei := freie_plaetze(nummer) > 0 and (markiere_art == "" or passt_ins_gehege(nummer, markiere_art))
			var f := Color(0.3, 1.0, 0.3, 0.9) if frei else Color(1, 0.3, 0.3, 0.9)
			var r: Rect2i = gehege[nummer]["rect"]
			draw_rect(Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL).grow(3), f, false, 6.0)
	if gestalten_gehege >= 0 and gehege.has(gestalten_gehege):
		var r: Rect2i = gehege[gestalten_gehege]["rect"]
		var puls := 0.5 + 0.3 * sin(Time.get_ticks_msec() / 200.0)
		for i in GEHEGE_GROESSE * GEHEGE_GROESSE:
			var k := kachel_im_gehege(gestalten_gehege, i)
			draw_rect(Rect2(Vector2(k) * KACHEL, Vector2(KACHEL, KACHEL)), Color(1, 1, 1, 0.25 * puls), false, 1.5)
		draw_rect(Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL).grow(3), Color(1.0, 0.85, 0.2, puls + 0.2), false, 6.0)


# ---------------------------------------------------------------- Hecke am Kartenrand

func _hecke_teile(liste: Array, karte: Dictionary) -> void:
	var krone: Color = karte["baum"][0]
	var krone2: Color = karte["baum"][1]
	var punkte: Array = []
	for x in range(-1, BREITE + 1):
		punkte.append(Vector2(x * KACHEL + 32, -30))
		punkte.append(Vector2(x * KACHEL + 32, HOEHE * KACHEL + 30))
	for y in range(0, HOEHE):
		punkte.append(Vector2(-30, y * KACHEL + 32))
		punkte.append(Vector2(BREITE * KACHEL + 30, y * KACHEL + 32))
	for i in punkte.size():
		var m: Vector2 = punkte[i]
		var frei := false
		for t in tore.keys() + [eingang]:
			if mitte_von(t).distance_to(m) < 90:
				frei = true
		if frei:
			continue
		var g := 0.9 + Landschaft.h(i, 7, 8) * 0.4
		var schnee := biom == 2
		liste.append([tiefe(m), func(): _zeichne_hecke(bild(m), g, krone, krone2, schnee)])


func _zeichne_hecke(f: Vector2, g: float, krone: Color, krone2: Color, schnee: bool) -> void:
	Landschaft._ellipse(self, f + Vector2(4, 4) * g, Vector2(40, 16) * g, Color(0, 0, 0, 0.2))
	draw_circle(f + Vector2(-16, -14) * g, 22 * g, krone.darkened(0.08))
	draw_circle(f + Vector2(16, -14) * g, 22 * g, krone.darkened(0.08))
	draw_circle(f + Vector2(0, -26) * g, 24 * g, krone)
	draw_circle(f + Vector2(-8, -34) * g, 12 * g, Color(1, 1, 1) if schnee else krone2)
	draw_circle(f + Vector2(12, -24) * g, 9 * g, Color(1, 1, 1, 0.9) if schnee else krone2)


# ---------------------------------------------------------------- Gehege

## Der Boden im Gehege: jede Kachel so, wie sie gestaltet wurde.
func _zeichne_gehege_boden(nummer: int, zeit: float) -> void:
	var d: Dictionary = gehege[nummer]
	var boden: Array = d["boden"]
	var n := GEHEGE_GROESSE
	for i in n * n:
		var x := i % n
		var y := i / n
		var k := kachel_im_gehege(nummer, i)
		var typ: String = boden[i]
		var nachbar := [
			y > 0 and boden[i - n] == typ, x < n - 1 and boden[i + 1] == typ,
			y < n - 1 and boden[i + n] == typ, x > 0 and boden[i - 1] == typ]
		Gestaltung.zeichne_boden(self, typ, Rect2(Vector2(k) * KACHEL, Vector2(KACHEL, KACHEL)), k.x, k.y, nachbar, zeit)
	var r: Rect2i = d["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	# Weicher Schatten innen am hinteren Zaun
	draw_rect(Rect2(pr.position, Vector2(pr.size.x, 10)), Color(0, 0, 0, 0.12))
	draw_rect(Rect2(pr.position, Vector2(10, pr.size.y)), Color(0, 0, 0, 0.12))
	if d["brut"]:
		# Stroh im Brut-Anbau
		var b := Rect2(pr.position, Vector2(KACHEL * 2, KACHEL * 2))
		draw_rect(b, Color(0.93, 0.8, 0.45))
		for i in 26:
			var a := b.position + Vector2(fmod(i * 37.0, b.size.x - 16) + 8, fmod(i * 23.0, b.size.y - 16) + 8)
			draw_line(a, a + Vector2(10, (i % 3) - 1.0), Color(0.8, 0.62, 0.28), 2)


## Zaunstücke, Tiere, Dinge, Napf und Brut-Stall eines Geheges kommen in die Zeichenliste.
func _gehege_teile(nummer: int, liste: Array, zeit: float) -> void:
	var d: Dictionary = gehege[nummer]
	var r: Rect2i = d["rect"]
	var a := Vector2(r.position) * KACHEL
	var e := Vector2(r.end) * KACHEL
	var holz := Color(0.5, 0.33, 0.18)
	if biom == 3:
		holz = Color(0.62, 0.55, 0.28) # Bambuszaun
	elif biom == 2:
		holz = Color(0.45, 0.42, 0.4)
	for i in r.size.x:
		var x0 := a.x + i * KACHEL
		_zaun_stueck(liste, Vector2(x0, a.y), Vector2(x0 + KACHEL, a.y), holz)
		_zaun_stueck(liste, Vector2(x0, e.y), Vector2(x0 + KACHEL, e.y), holz)
	for j in r.size.y:
		var y0 := a.y + j * KACHEL
		_zaun_stueck(liste, Vector2(a.x, y0), Vector2(a.x, y0 + KACHEL), holz)
		_zaun_stueck(liste, Vector2(e.x, y0), Vector2(e.x, y0 + KACHEL), holz)
	# Dinge im Gehege
	for i in d["objekte"]:
		var typ: String = d["objekte"][i]
		var m := mitte_von(kachel_im_gehege(nummer, i))
		var nr: int = nummer * 31 + i
		liste.append([tiefe(m), func(): Gestaltung.zeichne_objekt(self, typ, bild(m), 1.0, zeit, nr)])
	# Tiere
	for tier in d["tiere"]:
		var t: Dictionary = tier
		liste.append([tiefe(t["pos"]), func(): _zeichne_tier_ganz(t, zeit)])
	# Futternapf, Automat und Ball
	var napf := napf_pos(nummer)
	liste.append([tiefe(napf), func(): _zeichne_napf(nummer, bild(napf))])
	if d["spielzeug"]:
		var ball := ball_pos(nummer)
		liste.append([tiefe(ball), func(): _zeichne_ball(nummer, bild(ball), zeit)])
	if d["brut"]:
		var stall := a + Vector2(KACHEL * 0.55, KACHEL * 0.55)
		liste.append([tiefe(stall), func(): _zeichne_brut_stall(bild(stall))])


func _zaun_stueck(liste: Array, p: Vector2, q: Vector2, holz: Color) -> void:
	var m := (p + q) * 0.5
	liste.append([tiefe(m) - 0.5, func(): _zeichne_zaun(bild(p), bild(q), holz)])


func _zeichne_zaun(p: Vector2, q: Vector2, holz: Color) -> void:
	var h := ZAUN_HOEHE
	draw_line(p + Vector2(0, -h * 0.35), q + Vector2(0, -h * 0.35), holz.darkened(0.05), 4)
	draw_line(p + Vector2(0, -h * 0.8), q + Vector2(0, -h * 0.8), holz.lightened(0.08), 4)
	draw_line(p + Vector2(0, -h * 0.8 - 1.5), q + Vector2(0, -h * 0.8 - 1.5), holz.lightened(0.3), 1.2)
	for pfosten in [p, q, p.lerp(q, 0.5)]:
		draw_line(pfosten + Vector2(2, 1), pfosten + Vector2(6, 3), Color(0, 0, 0, 0.18), 4)
		draw_line(pfosten, pfosten + Vector2(0, -h), holz.darkened(0.25), 5)
		draw_circle(pfosten + Vector2(0, -h), 2.8, holz.lightened(0.15))


func _zeichne_napf(nummer: int, p: Vector2) -> void:
	var d: Dictionary = gehege[nummer]
	if d["automat"]:
		draw_rect(Rect2(p + Vector2(-9, -44), Vector2(18, 34)), Color(0.55, 0.56, 0.6))
		draw_rect(Rect2(p + Vector2(-9, -44), Vector2(6, 34)), Color(0.68, 0.7, 0.74))
		draw_rect(Rect2(p + Vector2(-5, -38), Vector2(10, 12)), Color(0.85, 0.7, 0.25))
	Landschaft._ellipse(self, p + Vector2(2, 3), Vector2(19, 8), Color(0, 0, 0, 0.2))
	Landschaft._ellipse(self, p, Vector2(17, 8), Color(0.42, 0.28, 0.18))
	Landschaft._ellipse(self, p + Vector2(0, -2), Vector2(14, 6), Color(0.3, 0.2, 0.12))
	if d["futter"] > 0.05:
		Landschaft._ellipse(self, p + Vector2(0, -2 - 3 * d["futter"]), Vector2(12, 5), Color(0.85, 0.68, 0.25))
		draw_circle(p + Vector2(-4, -4 - 3 * d["futter"]), 2.5, Color(0.95, 0.55, 0.2))
		draw_circle(p + Vector2(4, -3 - 3 * d["futter"]), 2.2, Color(0.4, 0.7, 0.25))


func _zeichne_ball(nummer: int, p: Vector2, zeit: float) -> void:
	var dreh := 0.0
	for tier in gehege[nummer]["tiere"]:
		if tier.get("aktion", "") == "spielen" and tier.get("dort", false):
			p.x += sin(zeit * 2.5) * 10.0
			dreh = sin(zeit * 2.5) * 2.0
			break
	Landschaft._ellipse(self, p + Vector2(3, 2), Vector2(12, 5), Color(0, 0, 0, 0.2))
	var m := p + Vector2(0, -11)
	draw_circle(m, 11, Color(0.9, 0.2, 0.2))
	draw_circle(m, 11, Color.WHITE, false, 3.0)
	draw_line(m - Vector2(cos(dreh), sin(dreh)) * 11, m + Vector2(cos(dreh), sin(dreh)) * 11, Color(0.2, 0.4, 0.9), 3)
	draw_circle(m + Vector2(-4, -4), 3, Color(1, 1, 1, 0.5))


## Kleiner Stall im Brut-Anbau mit rotem Dach und Herz.
func _zeichne_brut_stall(f: Vector2) -> void:
	Gestaltung._haus(self, f, 1.05)
	var herz := f + Vector2(-13, -30)
	_herz(herz, 0.45, Color(1.0, 0.85, 0.9))


## Schild mit Belegung und Glück vorne am Gehege.
func _zeichne_gehege_schild(nummer: int) -> void:
	var daten: Dictionary = gehege[nummer]
	var r: Rect2i = daten["rect"]
	var tiere: Array = daten["tiere"]
	var gl := glueck(nummer)
	var schild := "%d/%d  ·  %d %%" % [tiere.size(), GEHEGE_PLAETZE, gl] if not tiere.is_empty() else "%d/%d" % [tiere.size(), GEHEGE_PLAETZE]
	var schild_farbe := Color(0.2, 0.15, 0.1, 0.85)
	if not tiere.is_empty() and daten["futter"] < 0.15:
		schild = "Hunger!"
		schild_farbe = Color(0.9, 0.45, 0.1, 0.92)
	if not gehege_sichtbar(nummer):
		schild = "Kein Weg!"
		schild_farbe = Color(0.8, 0.1, 0.1, 0.92)
	# Vorne links an der Zaunseite
	var ecke := bild(Vector2(r.position.x * KACHEL + KACHEL * 1.0, r.end.y * KACHEL))
	var box := Rect2(ecke + Vector2(-70, 6), Vector2(140, 26))
	draw_rect(box, schild_farbe)
	draw_string(_schrift, box.position + Vector2(0, 20), schild, HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color.WHITE)
	if not tiere.is_empty():
		var bar := Rect2(box.position + Vector2(0, -6), Vector2(140, 5))
		draw_rect(bar, Color(0, 0, 0, 0.4))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * gl / 100.0, bar.size.y)), Color(1.0 - gl / 100.0, 0.85, 0.2))


## Malt ein Tier samt Babys und Herzchen (für die Zeichenliste).
func _zeichne_tier_ganz(tier: Dictionary, zeit: float) -> void:
	var fuss := bild(tier["pos"])
	_zeichne_tier_bewegt(tier, fuss, zeit)
	if tier["phase"] == "schwanger":
		var h := fuss + Vector2(0, -50 - sin(zeit * 3.0) * 3)
		_herz(h, 0.6, Color(1.0, 0.35, 0.5))
	elif tier["phase"] == "aufzucht":
		var wachsen: float = 1.0 - tier["rest"] / TierDaten.aufzucht_zeit(tier["art"])
		var plaetze := [Vector2(-26, 6), Vector2(26, 6), Vector2(0, 14)]
		for i in tier["babys"].size():
			var bp: Vector2 = fuss + plaetze[i % 3] + Vector2(0, sin(zeit * 4.0 + i) * 1.5)
			TierDaten.zeichne_tier(self, tier["babys"][i], bp, (0.45 + 0.3 * wachsen) * TIER_GROESSE, tier["links"], false)


## Ein kleiner Mensch mit Kleidung, der läuft, staunt und manchmal Eis oder einen Ballon hat.
func _zeichne_gast(gast: Dictionary, pos: Vector2, richtung: Vector2) -> void:
	var k := 0.75 if gast["kind"] else 1.0
	var steht: bool = gast["staunen"] > 0.0 or richtung.length() < 1.0
	var schwung := 0.0 if steht else sin(gast["schritt"])
	var hops := 0.0 if steht else absf(cos(gast["schritt"])) * 1.5
	var p := pos + Vector2(0, -hops)
	var haut: Color = gast["haut"]
	var hemd: Color = gast["farbe"]
	var hose: Color = gast["hose"]
	var haare: Color = gast["haare"]
	var seitlich := absf(richtung.x) > absf(richtung.y)
	var nach_links := richtung.x < 0.0
	# Schatten
	draw_circle(pos + Vector2(0, 2) * k, 7 * k, Color(0, 0, 0, 0.2))
	# Beine mit Schuhen
	var huefte := p + Vector2(0, -8) * k
	var fuss_l := p + Vector2(-2 + schwung * 3.0, 0) * k
	var fuss_r := p + Vector2(2 - schwung * 3.0, 0) * k
	draw_line(huefte + Vector2(-2, 0) * k, fuss_l, hose, 3.2 * k)
	draw_line(huefte + Vector2(2, 0) * k, fuss_r, hose, 3.2 * k)
	draw_circle(fuss_l + Vector2(0, 0.5), 1.8 * k, Color(0.2, 0.15, 0.12))
	draw_circle(fuss_r + Vector2(0, 0.5), 1.8 * k, Color(0.2, 0.15, 0.12))
	# Körper
	var koerper := Rect2(p + Vector2(-5, -18) * k, Vector2(10, 11) * k)
	draw_rect(koerper, hemd)
	draw_circle(koerper.position + Vector2(5, 1.5) * k, 5 * k, hemd)
	draw_line(koerper.position + Vector2(0, koerper.size.y), koerper.end, hemd.darkened(0.2), 1.5)
	# Arme (beim Staunen vor Freude hochgerissen)
	var arm_l := p + Vector2(-6 - schwung * 1.5, -9) * k
	var arm_r := p + Vector2(6 + schwung * 1.5, -9) * k
	if gast["staunen"] > 0.0 and gast["blase"] != "!":
		arm_l = p + Vector2(-8, -24) * k
		arm_r = p + Vector2(8, -24) * k
	draw_line(p + Vector2(-5, -16) * k, arm_l, hemd.darkened(0.1), 2.5 * k)
	draw_line(p + Vector2(5, -16) * k, arm_r, hemd.darkened(0.1), 2.5 * k)
	draw_circle(arm_l, 1.8 * k, haut)
	draw_circle(arm_r, 1.8 * k, haut)
	# Kopf und Haare
	var kopf := p + Vector2(0, -23) * k
	draw_circle(kopf, 5.5 * k, haut)
	if richtung.y < 0.0 and not seitlich and gast["staunen"] <= 0.0:
		draw_circle(kopf, 5.5 * k, haare) # von hinten sieht man nur die Haare
	else:
		draw_arc(kopf + Vector2(0, -0.5) * k, 4.8 * k, PI * 1.05, PI * 1.95, 8, haare, 3.5 * k)
		var blick := Vector2((-1.5 if nach_links else 1.5) if seitlich else 0.0, 0)
		draw_circle(kopf + (blick + Vector2(-1.8, 0.5)) * k, 0.9 * k, Color(0.1, 0.1, 0.1))
		draw_circle(kopf + (blick + Vector2(1.8, 0.5)) * k, 0.9 * k, Color(0.1, 0.1, 0.1))
	if gast["extra"] == "hut":
		draw_rect(Rect2(kopf + Vector2(-7, -5) * k, Vector2(14, 2.5) * k), hose.darkened(0.2))
		draw_rect(Rect2(kopf + Vector2(-4.5, -10) * k, Vector2(9, 5.5) * k), hose.darkened(0.2))
	# Eis oder Ballon
	if gast["extra"] == "eis":
		var e := arm_r + Vector2(1, -2) * k
		draw_colored_polygon(PackedVector2Array([e + Vector2(-2.5, 0) * k, e + Vector2(2.5, 0) * k, e + Vector2(0, 6) * k]), Color(0.85, 0.62, 0.3))
		draw_circle(e + Vector2(0, -1.5) * k, 3 * k, Color(1.0, 0.7, 0.8))
	elif gast["extra"] == "ballon" and not regen:
		var wind := sin(Time.get_ticks_msec() / 600.0 + gast["versatz"].x) * 3.0
		var ballon := arm_r + Vector2(4 + wind, -26) * k
		draw_line(arm_r, ballon + Vector2(0, 7) * k, Color(0.9, 0.9, 0.9), 1)
		draw_circle(ballon, 7 * k, gast["ballon"])
		draw_circle(ballon + Vector2(-2.5, -2.5) * k, 2 * k, Color(1, 1, 1, 0.6))
	if regen:
		# Regenschirm in der Farbe des Gastes
		var schirm := PackedVector2Array()
		for i in 9:
			var w := PI + PI * i / 8.0
			schirm.append(kopf + Vector2(0, -6) * k + Vector2(cos(w) * 15, sin(w) * 10) * k)
		draw_line(kopf + Vector2(4, -6) * k, kopf + Vector2(4, 10) * k, Color(0.3, 0.3, 0.3), 2)
		draw_colored_polygon(schirm, hemd.lightened(0.25))
		draw_polyline(schirm, hemd.darkened(0.3), 2)
	# Sprechblase beim Staunen
	if gast["staunen"] > 0.0:
		var bl := kopf + Vector2(10, -16) * k
		draw_colored_polygon(PackedVector2Array([bl + Vector2(-5, 4), bl + Vector2(-1, 6), bl + Vector2(-9, 12)]), Color(1, 1, 1, 0.95))
		draw_circle(bl, 8, Color(1, 1, 1, 0.95))
		match gast["blase"]:
			"herz":
				_herz(bl + Vector2(0, -2), 0.45, Color(1.0, 0.3, 0.45))
			"stern":
				_stern(bl, 5.5, Color(1.0, 0.75, 0.1))
			_:
				draw_string(_schrift, bl + Vector2(-8, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 16, Color(0.9, 0.3, 0.1))


func _herz(m: Vector2, g: float, farbe: Color) -> void:
	var f := g * 1.4
	draw_circle(m + Vector2(-3.5, 0) * f, 4.5 * f, farbe)
	draw_circle(m + Vector2(3.5, 0) * f, 4.5 * f, farbe)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-8, 1.5) * f, m + Vector2(8, 1.5) * f, m + Vector2(0, 10) * f]), farbe)


func _stern(m: Vector2, r: float, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 10:
		var w := -PI / 2 + TAU * i / 10.0
		punkte.append(m + Vector2(cos(w), sin(w)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(punkte, farbe)


# ---------------------------------------------------------------- Effekte

## Eine Münze mit Betrag steigt über einem Stand auf.
func effekt_muenze(pos: Vector2, text: String) -> void:
	effekte.append({"typ": "muenze", "pos": bild(pos) + Vector2(0, -50), "t": 0.0, "dauer": 1.4, "text": text})


func effekt_herz(pos: Vector2) -> void:
	effekte.append({"typ": "herz", "pos": bild(pos) + Vector2(0, -20), "t": 0.0, "dauer": 1.6, "x": randf_range(-6, 6)})


## Eine Staubwolke mit Funken, wenn etwas gebaut wird.
func effekt_staub(r: Rect2i) -> void:
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	var anzahl := clampi(r.size.x * r.size.y * 2, 6, 20)
	for i in anzahl:
		var p := bild(pr.position + Vector2(randf() * pr.size.x, pr.size.y * (0.5 + randf() * 0.5)))
		effekte.append({"typ": "staub", "pos": p, "t": 0.0, "dauer": randf_range(0.6, 1.0),
			"tempo": Vector2(randf_range(-40, 40), randf_range(-50, -15)), "r": randf_range(8, 16)})
	for i in 6:
		effekte.append({"typ": "funke", "pos": bild(pr.get_center()), "t": 0.0, "dauer": 0.7,
			"tempo": Vector2.from_angle(randf() * TAU) * randf_range(80, 160)})


func _effekte_bewegen(delta: float) -> void:
	for nummer in _muenz_pause.keys():
		_muenz_pause[nummer] -= delta
	var bleiben: Array = []
	for e in effekte:
		e["t"] += delta
		if e.has("tempo"):
			e["pos"] += e["tempo"] * delta
			e["tempo"] *= 0.92
		if e["t"] < e["dauer"]:
			bleiben.append(e)
	effekte = bleiben.slice(max(0, bleiben.size() - 120))


func _effekte_zeichnen() -> void:
	for e in effekte:
		var a: float = e["t"] / e["dauer"]
		var aus := 1.0 - a
		match e["typ"]:
			"muenze":
				var p: Vector2 = e["pos"] + Vector2(0, -40 * a)
				var breite := absf(cos(e["t"] * 6.0)) * 0.9 + 0.1 # die Münze dreht sich
				draw_set_transform(p, 0.0, Vector2(breite, 1.0))
				draw_circle(Vector2.ZERO, 10, Color(0.85, 0.6, 0.1, aus))
				draw_circle(Vector2.ZERO, 8, Color(1.0, 0.85, 0.25, aus))
				draw_string(_schrift, Vector2(-10, 5), "$", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color(0.7, 0.45, 0.05, aus))
				draw_set_transform(Vector2.ZERO)
				draw_string_outline(_schrift, p + Vector2(14, 6), e["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.6 * aus))
				draw_string(_schrift, p + Vector2(14, 6), e["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.3, aus))
			"herz":
				var p: Vector2 = e["pos"] + Vector2(e["x"] + sin(e["t"] * 5.0) * 4.0, -30 * a)
				_herz(p, 0.5 + 0.2 * a, Color(1.0, 0.35, 0.5, aus))
			"staub":
				draw_circle(e["pos"], e["r"] * (0.6 + a), Color(0.85, 0.78, 0.65, 0.6 * aus))
			"funke":
				_stern(e["pos"], 6.0 * aus + 1.0, Color(1.0, 0.9, 0.4, aus))


# ---------------------------------------------------------------- Tore, Stände und Deko

## Ein Kasten schräg von oben: linke und rechte Wand, Deckel. Gibt die Deckel-Ecken zurück.
func _kasten(pr: Rect2, hoehe: float, links: Color, rechts: Color, oben: Color) -> PackedVector2Array:
	var ecken := raute(pr)
	var hoch := Vector2(0, -hoehe)
	draw_colored_polygon(PackedVector2Array([ecken[3], ecken[2], ecken[2] + hoch, ecken[3] + hoch]), links)
	draw_colored_polygon(PackedVector2Array([ecken[2], ecken[1], ecken[1] + hoch, ecken[2] + hoch]), rechts)
	var deckel := PackedVector2Array([ecken[0] + hoch, ecken[1] + hoch, ecken[2] + hoch, ecken[3] + hoch])
	if oben.a > 0.0:
		draw_colored_polygon(deckel, oben)
	return deckel


func _zeichne_tor(p: Vector2i, text: String, offen: bool) -> void:
	var m := mitte_von(p)
	var aussen := Vector2(aussen_richtung(p))
	var quer := Vector2(aussen.y, aussen.x).abs()
	var stein := Color(0.6, 0.42, 0.28) if biom != 2 else Color(0.62, 0.66, 0.72)
	var oben: Array = []
	for seite in [-1.0, 1.0]:
		var pm: Vector2 = m + quer * seite * 34.0
		var pr := Rect2(pm - Vector2(9, 9), Vector2(18, 18))
		var deckel := _kasten(pr, 78, stein, stein.darkened(0.25), stein.lightened(0.15))
		oben.append((deckel[0] + deckel[2]) * 0.5)
	# Querbalken mit Schild
	var farbe := Color(0.75, 0.2, 0.15) if offen else Color(0.35, 0.35, 0.38)
	var l: Vector2 = oben[0]
	var r: Vector2 = oben[1]
	draw_line(l + Vector2(0, -2), r + Vector2(0, -2), farbe.darkened(0.3), 12)
	draw_line(l + Vector2(0, -6), r + Vector2(0, -6), farbe, 8)
	if not offen:
		var unten_l := bild(m - quer * 30) + Vector2(0, -20)
		var unten_r := bild(m + quer * 30) + Vector2(0, -20)
		draw_line(unten_l, unten_r, Color(0.85, 0.15, 0.15), 8)
		for i in 3:
			var a := unten_l.lerp(unten_r, 0.15 + i * 0.3)
			draw_line(a, a + (unten_r - unten_l) * 0.12, Color.WHITE, 8)
	var breite := 200.0
	var mitte := (l + r) * 0.5 + Vector2(0, -30)
	draw_rect(Rect2(mitte - Vector2(breite / 2, 14), Vector2(breite, 26)), farbe.darkened(0.15))
	draw_rect(Rect2(mitte - Vector2(breite / 2, 14), Vector2(breite, 26)), Color(1, 0.9, 0.6, 0.6), false, 2.0)
	draw_string(_schrift, mitte + Vector2(-breite / 2, 6), text, HORIZONTAL_ALIGNMENT_CENTER, breite, 16, Color.WHITE)


## Unter jedem Stand: gepflasterter Platz bzw. Beet (flach, schon schräg gedreht).
func _zeichne_stand_boden(nummer: int) -> void:
	var stand: Dictionary = staende[nummer]
	var r: Rect2i = stand["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	match stand["art"]:
		"blumen":
			draw_rect(pr.grow(-6), Color(0.62, 0.5, 0.35))
			draw_rect(pr.grow(-10), Color(0.42, 0.28, 0.16))
		"bank":
			pass
		_:
			draw_rect(pr.grow(-2), Color(0.72, 0.68, 0.6))
			for i in r.size.x * 2:
				draw_line(pr.position + Vector2(i * KACHEL / 2.0, 2), pr.position + Vector2(i * KACHEL / 2.0, pr.size.y - 2), Color(0.6, 0.56, 0.5), 1.5)
			draw_rect(pr.grow(-2), Color(0.55, 0.5, 0.44), false, 2.0)


func _zeichne_stand(nummer: int, zeit: float) -> void:
	var stand: Dictionary = staende[nummer]
	var r: Rect2i = stand["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	var daten := TierDaten.bau_daten(stand["art"])
	match stand["art"]:
		"aquariat":
			_zeichne_aquariat(pr, nummer, zeit)
		"blumen", "bank", "brunnen", "statue":
			_zeichne_deko(stand["art"], pr, zeit)
		_:
			_zeichne_kiosk(pr, daten)


## Ein Verkaufsstand mit gestreiftem Dach und Theke.
func _zeichne_kiosk(pr: Rect2, daten: Dictionary) -> void:
	var farbe: Color = daten.get("farbe", Color(0.8, 0.3, 0.2))
	var innen := pr.grow(-14)
	var schatten := raute(innen.grow(6))
	var verschoben := PackedVector2Array()
	for p in schatten:
		verschoben.append(p + Vector2(10, 6))
	draw_colored_polygon(verschoben, Color(0, 0, 0, 0.18))
	var holz := Color(0.72, 0.5, 0.3)
	_kasten(innen, 40, holz, holz.darkened(0.25), holz.lightened(0.1))
	# Theke vorne links mit Ware
	var e := raute(innen)
	var hoch := Vector2(0, -40)
	var a := e[3].lerp(e[2], 0.12) + Vector2(0, -16)
	var b := e[3].lerp(e[2], 0.88) + Vector2(0, -16)
	draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(0, -18), a + Vector2(0, -18)]), Color(0.2, 0.14, 0.1))
	draw_line(a, b, Color(0.95, 0.9, 0.8), 5)
	for i in 4:
		var w := a.lerp(b, 0.15 + i * 0.23) + Vector2(0, -8)
		draw_circle(w, 4, [Color(1, 0.8, 0.2), Color(0.9, 0.3, 0.3), Color(0.4, 0.75, 0.95), Color(1, 1, 1)][i])
	# Gestreiftes Dach, etwas größer als der Stand
	var dach := raute(innen.grow(8))
	var dh := Vector2(0, -62)
	var streifen := 6
	for i in streifen:
		var t0 := float(i) / streifen
		var t1 := float(i + 1) / streifen
		var quad := PackedVector2Array([dach[0].lerp(dach[3], t0) + dh, dach[1].lerp(dach[2], t0) + dh,
			dach[1].lerp(dach[2], t1) + dh, dach[0].lerp(dach[3], t1) + dh])
		draw_colored_polygon(quad, farbe if i % 2 == 0 else Color(0.97, 0.95, 0.9))
	# Volant vorne
	for i in 8:
		var p0 := dach[3].lerp(dach[2], i / 8.0) + dh
		var p1 := dach[3].lerp(dach[2], (i + 1) / 8.0) + dh
		draw_colored_polygon(PackedVector2Array([p0, p1, (p0 + p1) * 0.5 + Vector2(0, 9)]), farbe if i % 2 == 0 else Color(0.97, 0.95, 0.9))
	for i in 8:
		var p0 := dach[2].lerp(dach[1], i / 8.0) + dh
		var p1 := dach[2].lerp(dach[1], (i + 1) / 8.0) + dh
		draw_colored_polygon(PackedVector2Array([p0, p1, (p0 + p1) * 0.5 + Vector2(0, 9)]), (farbe if i % 2 == 0 else Color(0.97, 0.95, 0.9)).darkened(0.15))
	# Schild auf dem Dach
	var mitte := (dach[0] + dach[2]) * 0.5 + dh + Vector2(0, -12)
	draw_rect(Rect2(mitte + Vector2(-46, -12), Vector2(92, 22)), Color(0.98, 0.95, 0.85))
	draw_rect(Rect2(mitte + Vector2(-46, -12), Vector2(92, 22)), farbe.darkened(0.3), false, 2.0)
	draw_string(_schrift, mitte + Vector2(-46, 5), daten.get("schild", ""), HORIZONTAL_ALIGNMENT_CENTER, 92, 15, farbe.darkened(0.4))


## Das Aquariat: ein großes Haus mit Glaskuppel voller Wasser und Fische.
func _zeichne_aquariat(pr: Rect2, nummer: int, zeit: float) -> void:
	var innen := pr.grow(-14)
	var wand := Color(0.85, 0.92, 0.98)
	var deckel := _kasten(innen, 56, wand, wand.darkened(0.2), Color(0.35, 0.55, 0.8))
	var e := raute(innen)
	# Wellenband an den Wänden
	for seite in [[e[3], e[2]], [e[2], e[1]]]:
		var wellen := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			wellen.append(seite[0].lerp(seite[1], t) + Vector2(0, -40 + sin(i * 1.6 + zeit * 2.0) * 3))
		draw_polyline(wellen, Color(0.2, 0.55, 0.9), 5)
	# Tür vorne links
	var tm := e[3].lerp(e[2], 0.5)
	draw_colored_polygon(PackedVector2Array([tm + Vector2(-14, -7), tm + Vector2(14, 7), tm + Vector2(14, -27), tm + Vector2(-14, -41)]), Color(0.3, 0.6, 0.9))
	draw_line(tm + Vector2(0, 0), tm + Vector2(0, -34), Color(0.12, 0.2, 0.35), 2)
	# Glaskuppel
	var km := (deckel[0] + deckel[2]) * 0.5
	var rad := (e[1].x - e[3].x) * 0.27
	var kuppel := PackedVector2Array()
	for i in 21:
		var w := PI + PI * i / 20.0
		kuppel.append(km + Vector2(cos(w) * rad, sin(w) * rad * 0.95))
	Landschaft._ellipse(self, km, Vector2(rad, rad * 0.45), Color(0.12, 0.2, 0.35))
	draw_colored_polygon(kuppel, Color(0.25, 0.6, 0.95, 0.92))
	draw_polyline(kuppel, Color(0.12, 0.2, 0.35), 3)
	draw_arc(km, rad * 0.75, PI * 1.15, PI * 1.45, 8, Color(1, 1, 1, 0.5), 4)
	var fisch := "clownfisch"
	for becken in staende[nummer].get("becken", []):
		if not becken.is_empty():
			fisch = becken[0]
			break
	FischDaten.zeichne(self, fisch, km + Vector2(sin(zeit * 0.8) * rad * 0.45, -rad * 0.45), 1.1, cos(zeit * 0.8) < 0.0)
	for i in 3:
		var by := fmod(zeit * 25.0 + i * 20.0, rad * 0.8)
		draw_circle(km + Vector2(-rad * 0.4 + i * rad * 0.35, -by), 3, Color(0.85, 0.95, 1.0, 0.8))
	# Schild
	var becken_zahl: int = staende[nummer].get("becken", []).size()
	var sm := e[2].lerp(e[1], 0.5) + Vector2(0, -26)
	draw_rect(Rect2(sm + Vector2(-50, -12), Vector2(100, 24)), Color(0.15, 0.4, 0.75))
	draw_string(_schrift, sm + Vector2(-50, 6), "AQUA  %d/%d" % [becken_zahl, FischDaten.BECKEN_MAX], HORIZONTAL_ALIGNMENT_CENTER, 100, 15, Color.WHITE)


func _zeichne_stand_schild(nummer: int) -> void:
	var stand: Dictionary = staende[nummer]
	var daten := TierDaten.bau_daten(stand["art"])
	if daten.has("deko") or rect_am_weg(stand["rect"]):
		return
	var r: Rect2i = stand["rect"]
	var m := bild((Vector2(r.position) + Vector2(r.size) * 0.5) * KACHEL) + Vector2(0, -90)
	draw_rect(Rect2(m + Vector2(-60, -12), Vector2(120, 24)), Color(0.8, 0.1, 0.1, 0.92))
	draw_string(_schrift, m + Vector2(-60, 6), "Kein Weg!", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color.WHITE)


func _zeichne_deko(art: String, pr: Rect2, zeit: float) -> void:
	var m := bild(pr.get_center())
	var e := raute(pr)
	match art:
		"blumen":
			var farben := [Color(1, 0.4, 0.5), Color(1, 0.85, 0.2), Color(0.7, 0.4, 1), Color(1, 1, 1)]
			for i in 9:
				var g := pr.position + Vector2(14 + Landschaft.h(i, 1, int(pr.position.x)) * 36, 14 + Landschaft.h(i, 2, int(pr.position.y)) * 36)
				var p := bild(g)
				draw_line(p, p + Vector2(0, -10), Color(0.25, 0.5, 0.2), 2)
				for k in 5:
					var w := TAU * k / 5.0
					draw_circle(p + Vector2(0, -12) + Vector2(cos(w), sin(w) * 0.7) * 3.0, 2.5, farben[i % farben.size()])
				draw_circle(p + Vector2(0, -12), 1.8, Color(1, 0.7, 0.2))
		"bank":
			var a := bild(pr.position + Vector2(10, 30))
			var b := bild(pr.position + Vector2(54, 30))
			var hinten := bild(pr.position + Vector2(10, 22)) - a
			var holz := Color(0.65, 0.42, 0.22)
			for bein in [a, b]:
				draw_line(bein, bein + Vector2(0, -12), Color(0.25, 0.25, 0.25), 3)
			draw_colored_polygon(PackedVector2Array([a + Vector2(0, -12), b + Vector2(0, -12), b + hinten + Vector2(0, -12), a + hinten + Vector2(0, -12)]), holz)
			draw_colored_polygon(PackedVector2Array([a + hinten + Vector2(0, -12), b + hinten + Vector2(0, -12), b + hinten + Vector2(0, -28), a + hinten + Vector2(0, -28)]), holz.darkened(0.15))
		"brunnen":
			var rad := (e[1].x - e[3].x) * 0.36
			Landschaft._ellipse(self, m + Vector2(0, 4), Vector2(rad + 4, (rad + 4) * 0.5), Color(0, 0, 0, 0.2))
			Landschaft._ellipse(self, m, Vector2(rad, rad * 0.5), Color(0.6, 0.6, 0.64))
			Landschaft._ellipse(self, m + Vector2(0, -8), Vector2(rad, rad * 0.5), Color(0.72, 0.72, 0.76))
			Landschaft._ellipse(self, m + Vector2(0, -8), Vector2(rad * 0.84, rad * 0.42), Color(0.3, 0.58, 0.88))
			for i in 4:
				var t := fmod(zeit * 0.8 + i * 0.25, 1.0)
				draw_arc(m + Vector2(0, -8), rad * 0.84 * t, 0, TAU, 24, Color(1, 1, 1, 0.4 * (1.0 - t)), 1.5)
			draw_rect(Rect2(m + Vector2(-6, -40), Vector2(12, 32)), Color(0.72, 0.72, 0.76))
			Landschaft._ellipse(self, m + Vector2(0, -40), Vector2(14, 6), Color(0.65, 0.65, 0.7))
			for i in 8:
				var w := TAU * i / 8.0 + zeit * 0.5
				var ziel := m + Vector2(cos(w) * rad * 0.55, -8 + sin(w) * rad * 0.27)
				var start := m + Vector2(0, -44)
				var punkte := PackedVector2Array()
				for k in 7:
					var t := k / 6.0
					punkte.append(start.lerp(ziel, t) + Vector2(0, -sin(t * PI) * 18))
				draw_polyline(punkte, Color(0.8, 0.92, 1.0, 0.8), 2)
		"statue":
			var sockel := Rect2(pr.get_center() - Vector2(30, 30), Vector2(60, 60))
			_kasten(sockel, 24, Color(0.6, 0.6, 0.64), Color(0.48, 0.48, 0.52), Color(0.7, 0.7, 0.74))
			TierDaten.zeichne_tier(self, "loewe*g", m + Vector2(0, -26), 1.8, false)


func _zeichne_laterne(pos: Vector2) -> void:
	Landschaft._ellipse(self, pos + Vector2(4, 2), Vector2(9, 4), Color(0, 0, 0, 0.2))
	draw_line(pos, pos + Vector2(0, -50), Color(0.2, 0.2, 0.25), 4)
	draw_rect(Rect2(pos + Vector2(-7, -64), Vector2(14, 14)), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(pos + Vector2(-5, -62), Vector2(10, 10)), Color(1.0, 0.9, 0.55))
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-9, -64), pos + Vector2(0, -72), pos + Vector2(9, -64)]), Color(0.2, 0.2, 0.25))


## Malt ein Tier mit kleinen Bewegungen: hoppeln, watscheln, fressen, atmen oder schlafen.
## "fuss" ist der Punkt auf dem Bild, an dem das Tier steht.
func _zeichne_tier_bewegt(tier: Dictionary, fuss: Vector2, zeit: float) -> void:
	var art: String = tier["art"]
	var b := TierDaten.basis(art)
	var gpos: Vector2 = tier["pos"]
	var takt := zeit + fmod(gpos.x * 0.13 + gpos.y * 0.07, TAU)
	var laeuft: bool = tier["warte"] <= 0.0 and gpos.distance_to(tier["ziel"]) >= 2.0
	var schlaeft: bool = nacht and tier["phase"] == ""
	var hoch := 0.0
	var drehen := 0.0
	var skala := Vector2.ONE
	if schlaeft:
		skala = Vector2(1.08, 0.86 + 0.02 * sin(takt * 1.5))
	elif laeuft:
		match b:
			"kaninchen", "erdmaennchen":
				hoch = abs(sin(takt * 9.0)) * 8.0
			"ente", "pinguin", "robbe":
				drehen = sin(takt * 10.0) * 0.12
			_:
				hoch = abs(sin(takt * 8.0)) * 2.5
				drehen = sin(takt * 8.0) * 0.03
	elif tier.get("dort", false) and tier.get("aktion", "") == "fressen":
		drehen = (0.1 + 0.06 * sin(takt * 7.0)) * (-1.0 if tier["links"] else 1.0)
		skala = Vector2(1.0, 0.96)
	elif tier.get("dort", false) and tier.get("aktion", "") == "spielen":
		hoch = abs(sin(takt * 5.0)) * 6.0
	else:
		skala = Vector2(1.0, 1.0 + 0.025 * sin(takt * 2.2))
	# Im Wasser: Wellenring um das Tier
	var im_wasser := _im_wasser(gpos)
	if im_wasser:
		draw_arc(fuss, 20, 0, TAU, 20, Color(1, 1, 1, 0.5), 2)
	var m := Transform2D(drehen, skala * TIER_GROESSE, 0.0, Vector2.ZERO)
	m.origin = fuss + Vector2(0, -hoch + (6.0 if im_wasser else 0.0)) - m.basis_xform(fuss)
	draw_set_transform_matrix(m)
	TierDaten.zeichne_tier(self, art, fuss, 1.0, tier["links"])
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if schlaeft:
		for i in 3:
			var t := fmod(takt * 0.35 + i / 3.0, 1.0)
			var p := fuss + Vector2(18 + t * 16, -34 - t * 30)
			draw_string_outline(_schrift, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 + t * 9), 3, Color(0.1, 0.15, 0.35, 1.0 - t))
			draw_string(_schrift, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 + t * 9), Color(1, 1, 1, 1.0 - t))


func _im_wasser(g: Vector2) -> bool:
	var k := Vector2i(floori(g.x / KACHEL), floori(g.y / KACHEL))
	var nummer := gehege_bei(k)
	if nummer < 0:
		return false
	var r: Rect2i = gehege[nummer]["rect"]
	var i := (k.y - r.position.y) * GEHEGE_GROESSE + (k.x - r.position.x)
	return gehege[nummer]["boden"][i] == "wasser"


# ---------------------------------------------------------------- Speichern

func als_daten() -> Dictionary:
	var liste := []
	for nummer in gehege:
		var r: Rect2i = gehege[nummer]["rect"]
		var arten := []
		for tier in gehege[nummer]["tiere"]:
			arten.append(tier["art"])
		var zustand := []
		for tier in gehege[nummer]["tiere"]:
			zustand.append({"phase": tier["phase"], "rest": tier["rest"], "babys": tier["babys"]})
		liste.append({"x": r.position.x, "y": r.position.y, "tiere": arten, "futter": gehege[nummer]["futter"],
			"spielzeug": gehege[nummer]["spielzeug"], "automat": gehege[nummer]["automat"],
			"brut": gehege[nummer]["brut"], "paarung": gehege[nummer]["paarung"], "zustand": zustand,
			"boden": gehege[nummer]["boden"], "objekte": _objekte_als_liste(nummer)})
	var wege := []
	for i in kacheln.size():
		if kacheln[i] == WEG:
			wege.append(i)
	var baum_liste := []
	for p in baeume:
		baum_liste.append([p.x, p.y, baeume[p]])
	var stand_liste := []
	for nummer in staende:
		var sr: Rect2i = staende[nummer]["rect"]
		var eintrag := {"x": sr.position.x, "y": sr.position.y, "art": staende[nummer]["art"], "verdient": staende[nummer]["verdient"]}
		if staende[nummer].has("becken"):
			eintrag["becken"] = staende[nummer]["becken"]
		stand_liste.append(eintrag)
	return {"wege": wege, "gehege": liste, "baeume": baum_liste, "staende": stand_liste}


func _objekte_als_liste(nummer: int) -> Array:
	var liste: Array = []
	for i in gehege[nummer]["objekte"]:
		liste.append([i, gehege[nummer]["objekte"][i]])
	return liste


## Lädt die Karte. Gibt Tiere zurück, die hier nicht leben können.
func aus_daten(d: Dictionary, neues_biom: int) -> Array:
	var abgelehnt: Array = []
	getrennte_tiere = 0
	_laedt = true
	neue_karte(neues_biom)
	kacheln.fill(GRAS)
	baeume.clear()
	for b in d.get("baeume", []):
		baeume[Vector2i(int(b[0]), int(b[1]))] = float(b[2])
	for i in d.get("wege", []):
		kacheln[int(i)] = WEG
	for g in d.get("gehege", []):
		var nummer := gehege_bauen(Rect2i(int(g["x"]), int(g["y"]), GEHEGE_GROESSE, GEHEGE_GROESSE))
		if nummer >= 0:
			gehege[nummer]["futter"] = float(g.get("futter", 1.0))
			gehege[nummer]["spielzeug"] = bool(g.get("spielzeug", false))
			gehege[nummer]["automat"] = bool(g.get("automat", false))
			gehege[nummer]["brut"] = bool(g.get("brut", false))
			gehege[nummer]["paarung"] = float(g.get("paarung", 0.0))
			var boden: Array = g.get("boden", [])
			if boden.size() == GEHEGE_GROESSE * GEHEGE_GROESSE:
				for k in boden.size():
					if Gestaltung.BODEN.has(str(boden[k])):
						gehege[nummer]["boden"][k] = str(boden[k])
			for eintrag in g.get("objekte", []):
				if eintrag is Array and eintrag.size() == 2 and Gestaltung.OBJEKTE.has(str(eintrag[1])):
					gehege[nummer]["objekte"][int(eintrag[0])] = str(eintrag[1])
			var zustand: Array = g.get("zustand", [])
			# Früher durften Tiere gemischt wohnen. Jetzt bleibt nur eine Art im Gehege:
			# die der Mama im Brut-Anbau, sonst die häufigste. Die anderen kommen in die Kiste.
			var bleibt := ""
			var zaehler := {}
			for k in g["tiere"].size():
				var b := TierDaten.basis(str(g["tiere"][k]))
				zaehler[b] = zaehler.get(b, 0) + 1
				if k < zustand.size() and zustand[k] is Dictionary and str(zustand[k].get("phase", "")) != "":
					bleibt = b
			if bleibt == "":
				for b in zaehler:
					if bleibt == "" or zaehler[b] > zaehler[bleibt]:
						bleibt = b
			var reihenfolge: Array = []
			for k in g["tiere"].size():
				if TierDaten.basis(str(g["tiere"][k])) == bleibt:
					reihenfolge.append(k)
			for k in g["tiere"].size():
				if TierDaten.basis(str(g["tiere"][k])) != bleibt:
					reihenfolge.append(k)
					getrennte_tiere += 1
			for k in reihenfolge:
				var art: String = TierDaten.mit_geschlecht(str(g["tiere"][k]))
				if not TierDaten.gueltig(art):
					continue
				if not tier_einsetzen(nummer, art):
					abgelehnt.append(art)
				elif k < zustand.size() and zustand[k] is Dictionary and gehege[nummer]["brut"]:
					var tier: Dictionary = gehege[nummer]["tiere"].back()
					var phase := str(zustand[k].get("phase", ""))
					if phase in ["schwanger", "aufzucht"] and brut_mutter(nummer) < 0:
						tier["phase"] = phase
						tier["rest"] = float(zustand[k].get("rest", 10.0))
						for baby in zustand[k].get("babys", []):
							if TierDaten.gueltig(str(baby)):
								tier["babys"].append(TierDaten.mit_geschlecht(str(baby)))
						tier["pos"] = brut_rect(nummer).get_center()
						tier["ziel"] = tier["pos"]
			if not g.has("boden") and not gehege[nummer]["tiere"].is_empty():
				var v := vorlage_fuer(nummer, gehege[nummer]["tiere"][0]["art"])
				gehege[nummer]["boden"] = v["boden"]
				gehege[nummer]["objekte"] = v["objekte"]
				for tier in gehege[nummer]["tiere"]:
					if tier["phase"] == "":
						tier["pos"] = _zufallspunkt_fuer(nummer, tier["art"])
						tier["ziel"] = tier["pos"]
	entfernte_brutstationen = 0
	for st in d.get("staende", []):
		var art: String = str(st.get("art", ""))
		if art == "brut":
			entfernte_brutstationen += 1 # die alte Brutstation gibt es nicht mehr
			continue
		if TierDaten.bau_daten(art).is_empty():
			continue
		var groesse: int = TierDaten.bau_daten(art)["groesse"]
		var nummer := stand_bauen(Rect2i(int(st["x"]), int(st["y"]), groesse, groesse), art)
		if nummer >= 0:
			staende[nummer]["verdient"] = int(st.get("verdient", 0))
			if art == "aquariat" and st.has("becken"):
				var becken: Array = []
				for b in st["becken"]:
					var fische: Array = []
					for f in b:
						if FischDaten.gueltig(str(f)) and fische.size() < FischDaten.BECKEN_PLAETZE:
							fische.append(str(f))
					becken.append(fische)
				while becken.size() < FischDaten.BECKEN_START:
					becken.append([])
				staende[nummer]["becken"] = becken.slice(0, FischDaten.BECKEN_MAX)
	_tore_setzen()
	berechne_distanz()
	_laedt = false
	queue_redraw()
	return abgelehnt

