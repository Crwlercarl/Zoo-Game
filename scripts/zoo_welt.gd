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
var _laternen: Array = [] # [Position, Richtung] der Laternen am Wegrand

# Vorschau beim Gehegebau
var vorschau_an := false
var vorschau_rect := Rect2i()
var vorschau_ok := false
# Hervorgehobenes Gehege (z.B. beim Tier einsetzen)
var markiere_gehege := false
# Verschieben im Baumenü
var auswahl := {} # {"typ": "gehege"/"stand"/"weg", "id": Nummer oder Vector2i}
var zieh_an := false
var zieh_rect := Rect2i()
var zieh_ok := false

var _schrift: Font


func _ready() -> void:
	_schrift = ThemeDB.fallback_font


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


func kachel_bei(welt_pos: Vector2) -> Vector2i:
	return Vector2i(floori(welt_pos.x / KACHEL), floori(welt_pos.y / KACHEL))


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
	gehege[nummer] = {"rect": r, "tiere": [], "futter": 1.0, "spielzeug": false, "automat": false}
	_flaeche_setzen(r, GEHEGE, nummer)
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


func tier_einsetzen(nummer: int, art: String) -> bool:
	if not gehege.has(nummer) or freie_plaetze(nummer) <= 0 or TierDaten.biom_von(art) != biom:
		return false
	var r: Rect2i = gehege[nummer]["rect"]
	var pos := _zufallspunkt_in(r)
	gehege[nummer]["tiere"].append({"art": art, "pos": pos, "ziel": pos, "warte": randf() * 2.0, "links": false})
	return true


## Nimmt ein Tier aus dem Gehege und gibt seine Art zurück.
func tier_entfernen(nummer: int, index: int) -> String:
	var tiere: Array = gehege[nummer]["tiere"]
	if index < 0 or index >= tiere.size():
		return ""
	var art: String = tiere[index]["art"]
	tiere.remove_at(index)
	return art


func _zufallspunkt_in(r: Rect2i) -> Vector2:
	var oben_links := Vector2(r.position) * KACHEL + Vector2(28, 36)
	var unten_rechts := Vector2(r.end) * KACHEL - Vector2(28, 22)
	return Vector2(randf_range(oben_links.x, unten_rechts.x), randf_range(oben_links.y, unten_rechts.y))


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
	var punkte := 0
	var arten := {}
	for nummer in gehege:
		if not gehege_sichtbar(nummer):
			continue
		# Glückliche Tiere locken mehr Gäste an (0,5x bis 1,5x)
		var faktor := 0.5 + glueck(nummer) / 100.0
		var summe := 0
		for tier in gehege[nummer]["tiere"]:
			summe += TierDaten.wert_von(tier["art"])
			arten[TierDaten.basis(tier["art"])] = true
		punkte += roundi(summe * faktor)
	# Bonus für viele verschiedene Arten
	punkte += arten.size() * 3
	return punkte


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


func anzahl_fische(nummer: int) -> int:
	var n := 0
	for becken in staende[nummer].get("becken", []):
		n += becken.size()
	return n


# ---------------------------------------------------------------- Tierglück

## Wie glücklich sind die Tiere im Gehege? 0 bis 100.
## Futter bringt bis 50, Spielzeug 20, Deko in der Nähe bis 30.
func glueck(nummer: int) -> int:
	var g: Dictionary = gehege[nummer]
	var punkte := float(g["futter"]) * 50.0
	if g["spielzeug"]:
		punkte += 20.0
	punkte += deko_bei(nummer)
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


func fuettern(nummer: int) -> void:
	gehege[nummer]["futter"] = 1.0


func gast_spawnen() -> bool:
	if gaeste.size() >= MAX_GAESTE or kachel(eingang) != WEG:
		return false
	var farbe := Color.from_hsv(randf(), 0.65, 0.95)
	gaeste.append({
		"von": eingang, "nach": eingang, "t": 1.0, "vorher": eingang + aussen_richtung(eingang),
		"rest": randf_range(25.0, 45.0), "geht": false, "farbe": farbe,
		"versatz": Vector2(randf_range(-14, 14), randf_range(-14, 14)),
	})
	return true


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
	queue_redraw()


func _tiere_bewegen(delta: float) -> void:
	for nummer in gehege:
		var r: Rect2i = gehege[nummer]["rect"]
		# Futter wird langsam aufgegessen
		if not gehege[nummer]["tiere"].is_empty():
			gehege[nummer]["futter"] = max(0.0, gehege[nummer]["futter"] - delta / TierDaten.FUTTER_DAUER)
		for tier in gehege[nummer]["tiere"]:
			if tier["warte"] > 0.0:
				tier["warte"] -= delta
				continue
			var pos: Vector2 = tier["pos"]
			var ziel: Vector2 = tier["ziel"]
			if pos.distance_to(ziel) < 2.0:
				tier["ziel"] = _zufallspunkt_in(r)
				tier["warte"] = randf_range(1.0, 4.0)
				continue
			tier["links"] = ziel.x < pos.x
			tier["pos"] = pos.move_toward(ziel, 28.0 * delta)


func _gaeste_bewegen(delta: float) -> void:
	var bleiben: Array = []
	for gast in gaeste:
		gast["rest"] -= delta
		if gast["rest"] <= 0.0 and not gast["geht"]:
			gast["geht"] = true
		gast["t"] += delta * GAST_TEMPO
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
		liste.append([l[0] + Vector2(0, -34), 90.0, Color(1.0, 0.8, 0.4), true])
	liste.append([mitte_von(eingang), 120.0, Color(1.0, 0.75, 0.35)])
	for t in tore:
		liste.append([mitte_von(t), 100.0, Color(1.0, 0.75, 0.35)])
	for nummer in staende:
		var stand: Dictionary = staende[nummer]
		var r: Rect2i = stand["rect"]
		var m := (Vector2(r.position) + Vector2(r.size) / 2.0) * KACHEL
		match stand["art"]:
			"aquariat":
				liste.append([m, 230.0, Color(0.3, 0.7, 1.0)])
			"essen", "merch", "brut":
				liste.append([m, 120.0, Color(1.0, 0.7, 0.35)])
			"brunnen":
				liste.append([m, 90.0, Color(0.5, 0.8, 1.0)])
	return liste


func _zeichne_laterne(pos: Vector2) -> void:
	draw_circle(pos + Vector2(3, 4), 6, Color(0, 0, 0, 0.2))
	draw_rect(Rect2(pos + Vector2(-2, -30), Vector2(4, 30)), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(pos + Vector2(-6, -40), Vector2(12, 12)), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(pos + Vector2(-4, -38), Vector2(8, 8)), Color(1.0, 0.9, 0.55))
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-8, -40), pos + Vector2(0, -47), pos + Vector2(8, -40)]), Color(0.2, 0.2, 0.25))


# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	var karte: Dictionary = TierDaten.KARTEN[biom]
	var gras_hell: Color = karte["gras"][0]
	var gras_dunkel: Color = karte["gras"][1]
	var weg_farbe := Color(0.82, 0.72, 0.52)
	var weg_rand := Color(0.66, 0.56, 0.38)
	# Außenbereich
	draw_rect(Rect2(Vector2(-2000, -2000), groesse_in_pixeln() + Vector2(4000, 4000)), karte["aussen"])
	for y in HOEHE:
		for x in BREITE:
			var p := Vector2i(x, y)
			var r := Rect2(Vector2(p) * KACHEL, Vector2(KACHEL, KACHEL))
			match kacheln[idx(p)]:
				GRAS:
					draw_rect(r, gras_hell if (x + y) % 2 == 0 else gras_dunkel)
				WEG:
					draw_rect(r, weg_farbe)
					# Rand nur dort, wo kein Weg weitergeht
					if kachel(p + Vector2i.UP) != WEG and not (ist_tor_oder_eingang(p) and aussen_richtung(p) == Vector2i.UP):
						draw_rect(Rect2(r.position, Vector2(KACHEL, 5)), weg_rand)
					if kachel(p + Vector2i.DOWN) != WEG and not (ist_tor_oder_eingang(p) and aussen_richtung(p) == Vector2i.DOWN):
						draw_rect(Rect2(r.position + Vector2(0, KACHEL - 5), Vector2(KACHEL, 5)), weg_rand)
					if kachel(p + Vector2i.LEFT) != WEG and not (ist_tor_oder_eingang(p) and aussen_richtung(p) == Vector2i.LEFT):
						draw_rect(Rect2(r.position, Vector2(5, KACHEL)), weg_rand)
					if kachel(p + Vector2i.RIGHT) != WEG and not (ist_tor_oder_eingang(p) and aussen_richtung(p) == Vector2i.RIGHT):
						draw_rect(Rect2(r.position + Vector2(KACHEL - 5, 0), Vector2(5, KACHEL)), weg_rand)
					if distanz[idx(p)] < 0:
						draw_rect(r, Color(0.8, 0.1, 0.1, 0.25))
				GEHEGE, STAND:
					draw_rect(r, gras_hell)
	# Gehege und Stände
	for nummer in gehege:
		_zeichne_gehege(nummer)
	for nummer in staende:
		_zeichne_stand(nummer)
	for l in _laternen:
		_zeichne_laterne(l[0])
	# Bäume
	var krone: Color = karte["baum"][0]
	var krone2: Color = karte["baum"][1]
	var form: int = karte["baum_form"]
	for p in baeume:
		var m := mitte_von(p)
		var g: float = baeume[p]
		draw_circle(m + Vector2(4, 10), 22 * g, Color(0, 0, 0, 0.18))
		draw_rect(Rect2(m + Vector2(-4, 0), Vector2(8, 18 * g)), Color(0.45, 0.3, 0.15))
		match form:
			1: # Schirmbaum (Savanne)
				draw_rect(Rect2(m + Vector2(-28, -18) * g, Vector2(56, 14) * g), krone)
				draw_rect(Rect2(m + Vector2(-20, -24) * g, Vector2(40, 8) * g), krone2)
			2: # Tanne mit Schnee
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, -34) * g, m + Vector2(-20, 4) * g, m + Vector2(20, 4) * g]), krone)
				draw_colored_polygon(PackedVector2Array([m + Vector2(0, -34) * g, m + Vector2(-8, -18) * g, m + Vector2(8, -18) * g]), krone2)
			3: # Palme / Dschungelbaum
				draw_circle(m + Vector2(0, -6), 25 * g, krone)
				draw_circle(m + Vector2(-10, -14), 15 * g, krone2)
				draw_circle(m + Vector2(12, -2), 12 * g, krone2)
			_:
				draw_circle(m + Vector2(0, -6), 22 * g, krone)
				draw_circle(m + Vector2(-6, -12), 13 * g, krone2)
	# Eingang und Tore
	if biom == 0:
		_zeichne_tor(eingang, "EINGANG", true)
	else:
		var eltern: int = TierDaten.KARTEN[biom]["eltern"]
		_zeichne_tor(eingang, "Tor: " + TierDaten.KARTEN[eltern]["name"], true)
	for t in tore:
		var ziel: int = tore[t]
		var offen: bool = freigeschaltet[ziel]
		_zeichne_tor(t, ("Tor: " if offen else "Gesperrt: ") + TierDaten.KARTEN[ziel]["name"], offen)
	# Gäste
	for gast in gaeste:
		var a := mitte_von(gast["von"])
		var b := mitte_von(gast["nach"])
		var pos: Vector2 = a.lerp(b, gast["t"]) + gast["versatz"]
		draw_circle(pos + Vector2(0, 7), 6, Color(0, 0, 0, 0.2))
		draw_circle(pos, 7, gast["farbe"])
		draw_circle(pos + Vector2(0, -9), 5, Color(1.0, 0.85, 0.7))
		if regen:
			# Regenschirm in der Farbe des Gastes
			var schirm := PackedVector2Array()
			for k in 9:
				var w := PI + PI * k / 8.0
				schirm.append(pos + Vector2(0, -14) + Vector2(cos(w) * 15, sin(w) * 10))
			draw_line(pos + Vector2(4, -14), pos + Vector2(4, 0), Color(0.3, 0.3, 0.3), 2)
			draw_colored_polygon(schirm, gast["farbe"].lightened(0.25))
			draw_polyline(schirm, gast["farbe"].darkened(0.3), 2)
	# Vorschau
	if vorschau_an:
		var farbe := Color(0.2, 1.0, 0.3, 0.35) if vorschau_ok else Color(1.0, 0.2, 0.2, 0.35)
		var vr := Rect2(Vector2(vorschau_rect.position) * KACHEL, Vector2(vorschau_rect.size) * KACHEL)
		draw_rect(vr, farbe)
		draw_rect(vr, farbe * Color(1, 1, 1, 2.5), false, 4.0)
		if vorschau_ok:
			draw_string(_schrift, vr.position + Vector2(0, vr.size.y / 2), "Nochmal tippen",
				HORIZONTAL_ALIGNMENT_CENTER, vr.size.x, 20, Color.WHITE)
	# Auswahl zum Verschieben
	if not auswahl.is_empty():
		var ar := objekt_rect(auswahl)
		var apr := Rect2(Vector2(ar.position) * KACHEL, Vector2(ar.size) * KACHEL).grow(4)
		var puls := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 150.0)
		draw_rect(apr, Color(1.0, 0.85, 0.2, puls), false, 6.0)
	if zieh_an:
		var farbe := Color(0.2, 1.0, 0.3, 0.4) if zieh_ok else Color(1.0, 0.2, 0.2, 0.4)
		var zr := Rect2(Vector2(zieh_rect.position) * KACHEL, Vector2(zieh_rect.size) * KACHEL)
		draw_rect(zr, farbe)
		draw_rect(zr, farbe * Color(1, 1, 1, 2.2), false, 4.0)


func _zeichne_tor(p: Vector2i, text: String, offen: bool) -> void:
	var r := Rect2(Vector2(p) * KACHEL, Vector2(KACHEL, KACHEL))
	var aussen := Vector2(aussen_richtung(p))
	var quer := Vector2(aussen.y, aussen.x).abs()
	var m := r.get_center()
	var holz := Color(0.55, 0.3, 0.15)
	# Zwei Pfosten links und rechts vom Weg
	for seite in [-1.0, 1.0]:
		draw_circle(m + quer * seite * 34, 9, holz)
	draw_line(m - quer * 34, m + quer * 34, Color(0.75, 0.2, 0.15) if offen else Color(0.4, 0.4, 0.4), 8)
	if not offen:
		# Schranke rot-weiß
		for i in 4:
			var a := m - quer * 30 + quer * i * 15
			draw_line(a, a + quer * 8, Color.WHITE, 8)
	# Schild nach innen versetzt
	var breite := 190.0
	var schild := m - aussen * (54.0 if aussen.x == 0 else breite / 2 + 40)
	draw_rect(Rect2(schild - Vector2(breite / 2, 14), Vector2(breite, 26)), Color(0.75, 0.2, 0.15, 0.9) if offen else Color(0.3, 0.3, 0.3, 0.9))
	draw_string(_schrift, schild + Vector2(-breite / 2, 6), text, HORIZONTAL_ALIGNMENT_CENTER, breite, 16, Color.WHITE)


func _zeichne_stand(nummer: int) -> void:
	var stand: Dictionary = staende[nummer]
	var r: Rect2i = stand["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL).grow(-6)
	var daten := TierDaten.bau_daten(stand["art"])
	if daten.has("deko"):
		_zeichne_deko(stand["art"], pr)
		return
	if stand["art"] == "brut":
		_zeichne_brutstation(pr)
		return
	if stand["art"] == "aquariat":
		_zeichne_aquariat(pr, nummer)
		return
	var farbe: Color = daten["farbe"]
	# Schatten und Theke
	draw_rect(Rect2(pr.position + Vector2(6, 8), pr.size), Color(0, 0, 0, 0.2))
	draw_rect(Rect2(pr.position + Vector2(0, pr.size.y * 0.4), Vector2(pr.size.x, pr.size.y * 0.6)), Color(0.72, 0.5, 0.3))
	draw_rect(Rect2(pr.position + Vector2(8, pr.size.y * 0.5), Vector2(pr.size.x - 16, pr.size.y * 0.25)), Color(0.95, 0.9, 0.8))
	# Gestreiftes Dach
	var streifen := 6
	var breite := pr.size.x / streifen
	for i in streifen:
		var f := farbe if i % 2 == 0 else Color.WHITE
		draw_rect(Rect2(pr.position + Vector2(i * breite, 0), Vector2(breite, pr.size.y * 0.4)), f)
	draw_string(_schrift, pr.position + Vector2(0, pr.size.y - 10), daten["schild"], HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 16, Color(0.25, 0.12, 0.05))
	if not rect_am_weg(r):
		draw_rect(Rect2(pr.position + Vector2(0, -26), Vector2(pr.size.x, 22)), Color(0.8, 0.1, 0.1, 0.9))
		draw_string(_schrift, pr.position + Vector2(0, -9), "Kein Weg!", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 16, Color.WHITE)


## Ein kleines Stallhaus mit Herz-Schild und einem Nest voller Eier.
func _zeichne_brutstation(pr: Rect2) -> void:
	var w := pr.size.x
	var h := pr.size.y
	var o := pr.position
	draw_rect(Rect2(o + Vector2(8, 10), pr.size), Color(0, 0, 0, 0.2))
	# Wände und Dach
	var wand := Rect2(o + Vector2(w * 0.08, h * 0.38), Vector2(w * 0.84, h * 0.58))
	draw_rect(wand.grow(2), Color(0.35, 0.2, 0.12))
	draw_rect(wand, Color(0.98, 0.9, 0.75))
	for i in 4:
		draw_line(wand.position + Vector2(0, wand.size.y * (0.25 + i * 0.22)), wand.position + Vector2(wand.size.x, wand.size.y * (0.25 + i * 0.22)), Color(0.88, 0.78, 0.62), 2)
	var dach := PackedVector2Array([o + Vector2(0, h * 0.42), o + Vector2(w * 0.5, h * 0.02), o + Vector2(w, h * 0.42)])
	draw_colored_polygon(PackedVector2Array([dach[0] + Vector2(-3, 3), dach[1] + Vector2(0, -4), dach[2] + Vector2(3, 3)]), Color(0.35, 0.12, 0.1))
	draw_colored_polygon(dach, Color(0.85, 0.3, 0.3))
	# Herz im Giebel
	var herz := o + Vector2(w * 0.5, h * 0.24)
	var r := w * 0.06
	draw_circle(herz + Vector2(-r * 0.7, 0), r, Color(1.0, 0.85, 0.9))
	draw_circle(herz + Vector2(r * 0.7, 0), r, Color(1.0, 0.85, 0.9))
	draw_colored_polygon(PackedVector2Array([herz + Vector2(-r * 1.6, r * 0.3), herz + Vector2(r * 1.6, r * 0.3), herz + Vector2(0, r * 2.0)]), Color(1.0, 0.85, 0.9))
	# Tür
	var tuer := Rect2(o + Vector2(w * 0.4, h * 0.62), Vector2(w * 0.2, h * 0.34))
	draw_rect(tuer.grow(2), Color(0.35, 0.2, 0.12))
	draw_rect(tuer, Color(0.6, 0.38, 0.2))
	draw_circle(tuer.position + Vector2(tuer.size.x * 0.8, tuer.size.y * 0.55), 3, Color(1.0, 0.85, 0.3))
	# Nest mit Eiern vor dem Haus
	var nest := o + Vector2(w * 0.22, h * 0.86)
	draw_circle(nest, w * 0.11, Color(0.6, 0.42, 0.2))
	draw_circle(nest + Vector2(0, -2), w * 0.08, Color(0.75, 0.55, 0.3))
	for k in 3:
		draw_circle(nest + Vector2((k - 1) * w * 0.045, -w * 0.04 - (k % 2) * 3), w * 0.035, Color(1.0, 0.97, 0.9))
	draw_string(_schrift, o + Vector2(w * 0.55, h * 0.58), "BRUT", HORIZONTAL_ALIGNMENT_CENTER, w * 0.4, 14, Color(0.45, 0.2, 0.1))


## Ein blaues Haus mit einer großen Glaskuppel voller Wasser und Fische.
func _zeichne_aquariat(pr: Rect2, nummer: int) -> void:
	var w := pr.size.x
	var h := pr.size.y
	var o := pr.position
	var zeit := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(o + Vector2(8, 10), pr.size), Color(0, 0, 0, 0.2))
	# Gebäude
	var haus := Rect2(o + Vector2(w * 0.04, h * 0.42), Vector2(w * 0.92, h * 0.55))
	draw_rect(haus.grow(3), Color(0.12, 0.2, 0.35))
	draw_rect(haus, Color(0.85, 0.92, 0.98))
	# Wellenband
	var wellen := PackedVector2Array()
	for i in 13:
		wellen.append(haus.position + Vector2(haus.size.x * i / 12.0, haus.size.y * 0.18 + sin(i * 1.6 + zeit * 2.0) * 4))
	draw_polyline(wellen, Color(0.2, 0.55, 0.9), 6)
	# Glaskuppel mit Wasser
	var kuppel_mitte := o + Vector2(w * 0.5, h * 0.44)
	var r := w * 0.36
	var kuppel := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		kuppel.append(kuppel_mitte + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(kuppel, Color(0.12, 0.2, 0.35))
	var wasser := PackedVector2Array()
	for p in kuppel:
		wasser.append(kuppel_mitte + (p - kuppel_mitte) * 0.92)
	draw_colored_polygon(wasser, Color(0.25, 0.6, 0.95))
	draw_arc(kuppel_mitte, r * 0.7, PI * 1.15, PI * 1.45, 8, Color(1, 1, 1, 0.5), 4)
	# Ein Fisch schwimmt in der Kuppel hin und her
	var fx := sin(zeit * 0.8) * r * 0.45
	var fisch := "clownfisch"
	for becken in staende[nummer].get("becken", []):
		if not becken.is_empty():
			fisch = becken[0]
			break
	FischDaten.zeichne(self, fisch, kuppel_mitte + Vector2(fx, -r * 0.45), 1.0, cos(zeit * 0.8) < 0.0)
	for i in 3:
		var by := fmod(zeit * 25.0 + i * 20.0, r * 0.8)
		draw_circle(kuppel_mitte + Vector2(-r * 0.4 + i * r * 0.35, -by), 3, Color(0.85, 0.95, 1.0, 0.8))
	# Tür und Schild
	var tuer := Rect2(o + Vector2(w * 0.42, h * 0.7), Vector2(w * 0.16, h * 0.27))
	draw_rect(tuer.grow(2), Color(0.12, 0.2, 0.35))
	draw_rect(tuer, Color(0.4, 0.7, 0.95))
	draw_line(tuer.position + Vector2(tuer.size.x / 2, 0), tuer.position + Vector2(tuer.size.x / 2, tuer.size.y), Color(0.12, 0.2, 0.35), 2)
	draw_rect(Rect2(o + Vector2(w * 0.08, h * 0.74), Vector2(w * 0.3, h * 0.13)), Color(0.15, 0.4, 0.75))
	draw_string(_schrift, o + Vector2(w * 0.08, h * 0.84), "AQUA", HORIZONTAL_ALIGNMENT_CENTER, w * 0.3, 16, Color.WHITE)
	var becken_zahl: int = staende[nummer].get("becken", []).size()
	draw_rect(Rect2(o + Vector2(w * 0.62, h * 0.74), Vector2(w * 0.3, h * 0.13)), Color(0.15, 0.4, 0.75))
	draw_string(_schrift, o + Vector2(w * 0.62, h * 0.84), "%d/%d" % [becken_zahl, FischDaten.BECKEN_MAX], HORIZONTAL_ALIGNMENT_CENTER, w * 0.3, 16, Color.WHITE)
	if not rect_am_weg(staende[nummer]["rect"]):
		draw_rect(Rect2(o + Vector2(0, -26), Vector2(w, 22)), Color(0.8, 0.1, 0.1, 0.9))
		draw_string(_schrift, o + Vector2(0, -9), "Kein Weg!", HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color.WHITE)


func _zeichne_deko(art: String, pr: Rect2) -> void:
	var m := pr.get_center()
	var e := pr.size.x / 2.0
	match art:
		"blumen":
			draw_circle(m + Vector2(2, 4), e * 0.9, Color(0, 0, 0, 0.15))
			draw_circle(m, e * 0.85, Color(0.45, 0.3, 0.18))
			var farben := [Color(1, 0.4, 0.5), Color(1, 0.85, 0.2), Color(0.7, 0.4, 1), Color(1, 1, 1)]
			for i in 7:
				var w := TAU * i / 7.0
				var p := m + Vector2(cos(w), sin(w)) * e * 0.5
				draw_circle(p, e * 0.22, farben[i % farben.size()])
				draw_circle(p, e * 0.08, Color(1, 0.9, 0.3))
			draw_circle(m, e * 0.2, Color(1, 0.5, 0.2))
		"bank":
			draw_rect(Rect2(m + Vector2(-e * 0.9, e * 0.1), Vector2(e * 1.8, e * 0.25)), Color(0, 0, 0, 0.2))
			draw_rect(Rect2(m + Vector2(-e * 0.9, -e * 0.45), Vector2(e * 1.8, e * 0.2)), Color(0.6, 0.38, 0.2))
			draw_rect(Rect2(m + Vector2(-e * 0.9, -e * 0.15), Vector2(e * 1.8, e * 0.25)), Color(0.7, 0.45, 0.25))
			draw_rect(Rect2(m + Vector2(-e * 0.8, e * 0.1), Vector2(e * 0.12, e * 0.35)), Color(0.25, 0.25, 0.25))
			draw_rect(Rect2(m + Vector2(e * 0.68, e * 0.1), Vector2(e * 0.12, e * 0.35)), Color(0.25, 0.25, 0.25))
		"brunnen":
			draw_circle(m + Vector2(4, 6), e * 0.9, Color(0, 0, 0, 0.18))
			draw_circle(m, e * 0.9, Color(0.65, 0.65, 0.7))
			draw_circle(m, e * 0.75, Color(0.35, 0.6, 0.9))
			draw_circle(m, e * 0.2, Color(0.65, 0.65, 0.7))
			var zeit := Time.get_ticks_msec() / 1000.0
			for i in 6:
				var w := TAU * i / 6.0 + zeit
				draw_circle(m + Vector2(cos(w), sin(w)) * e * (0.3 + 0.1 * sin(zeit * 3 + i)), e * 0.06, Color(0.85, 0.95, 1))
		"statue":
			draw_rect(Rect2(m + Vector2(-e * 0.6, e * 0.3), Vector2(e * 1.2, e * 0.5)), Color(0.55, 0.55, 0.6))
			draw_rect(Rect2(m + Vector2(-e * 0.7, e * 0.65), Vector2(e * 1.4, e * 0.2)), Color(0.45, 0.45, 0.5))
			TierDaten.zeichne_tier(self, "loewe*g", m + Vector2(0, -e * 0.1), e / 34.0, false)


func _zeichne_gehege(nummer: int) -> void:
	var daten: Dictionary = gehege[nummer]
	var r: Rect2i = daten["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	var tiere: Array = daten["tiere"]
	var boden: Color = TierDaten.KARTEN[biom]["gehege"]
	draw_rect(pr, boden)
	# kleiner Teich
	draw_circle(pr.position + Vector2(pr.size.x - 46, 44), 22, Color(0.3, 0.6, 0.9))
	# Tiere (nach y sortiert, damit vordere Tiere vorne sind)
	var sortiert := tiere.duplicate()
	sortiert.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for tier in sortiert:
		TierDaten.zeichne_tier(self, tier["art"], tier["pos"], 1.0, tier["links"])
	# Zaun
	var zaun := Color(0.5, 0.33, 0.18)
	draw_rect(pr.grow(-3), zaun, false, 6.0)
	var x := pr.position.x + 3
	while x <= pr.end.x - 3:
		draw_circle(Vector2(x, pr.position.y + 3), 5, zaun.darkened(0.2))
		draw_circle(Vector2(x, pr.end.y - 3), 5, zaun.darkened(0.2))
		x += KACHEL / 2.0
	var y := pr.position.y + 3
	while y <= pr.end.y - 3:
		draw_circle(Vector2(pr.position.x + 3, y), 5, zaun.darkened(0.2))
		draw_circle(Vector2(pr.end.x - 3, y), 5, zaun.darkened(0.2))
		y += KACHEL / 2.0
	# Futternapf und Spielzeug
	var napf := pr.position + Vector2(pr.size.x - 46, pr.size.y - 30)
	draw_rect(Rect2(napf + Vector2(-16, -6), Vector2(32, 12)), Color(0.45, 0.3, 0.2))
	if daten["futter"] > 0.05:
		draw_rect(Rect2(napf + Vector2(-13, -6 - 6 * daten["futter"]), Vector2(26, 6 * daten["futter"])), Color(0.85, 0.7, 0.25))
	if daten["automat"]:
		draw_rect(Rect2(napf + Vector2(-10, -40), Vector2(20, 30)), Color(0.6, 0.6, 0.65))
		draw_rect(Rect2(napf + Vector2(-6, -36), Vector2(12, 12)), Color(0.85, 0.7, 0.25))
	if daten["spielzeug"]:
		var ball := pr.position + Vector2(40, 50)
		draw_circle(ball, 11, Color(0.9, 0.2, 0.2))
		draw_circle(ball, 11, Color.WHITE, false, 3.0)
		draw_line(ball - Vector2(11, 0), ball + Vector2(11, 0), Color(0.2, 0.4, 0.9), 3)
	# Schild mit Belegung und Glück
	var gl := glueck(nummer)
	var schild := "%d/%d  ·  %d %%" % [tiere.size(), GEHEGE_PLAETZE, gl] if not tiere.is_empty() else "%d/%d" % [tiere.size(), GEHEGE_PLAETZE]
	var schild_farbe := Color(0.2, 0.15, 0.1, 0.8)
	if not tiere.is_empty() and daten["futter"] < 0.15:
		schild = "Hunger!"
		schild_farbe = Color(0.9, 0.45, 0.1, 0.9)
	if not gehege_sichtbar(nummer):
		schild = "Kein Weg!"
		schild_farbe = Color(0.8, 0.1, 0.1, 0.9)
	draw_rect(Rect2(pr.position + Vector2(8, pr.size.y - 34), Vector2(140, 26)), schild_farbe)
	draw_string(_schrift, pr.position + Vector2(8, pr.size.y - 14), schild, HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color.WHITE)
	if not tiere.is_empty():
		# Glücksbalken
		var bar := Rect2(pr.position + Vector2(8, pr.size.y - 40), Vector2(140, 5))
		draw_rect(bar, Color(0, 0, 0, 0.4))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * gl / 100.0, bar.size.y)), Color(1.0 - gl / 100.0, 0.85, 0.2))
	if markiere_gehege:
		var frei := freie_plaetze(nummer) > 0
		var f := Color(0.3, 1.0, 0.3, 0.9) if frei else Color(1, 0.3, 0.3, 0.9)
		draw_rect(pr.grow(2), f, false, 5.0)


# ---------------------------------------------------------------- Speichern

func als_daten() -> Dictionary:
	var liste := []
	for nummer in gehege:
		var r: Rect2i = gehege[nummer]["rect"]
		var arten := []
		for tier in gehege[nummer]["tiere"]:
			arten.append(tier["art"])
		liste.append({"x": r.position.x, "y": r.position.y, "tiere": arten, "futter": gehege[nummer]["futter"],
			"spielzeug": gehege[nummer]["spielzeug"], "automat": gehege[nummer]["automat"]})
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


## Lädt die Karte. Gibt Tiere zurück, die hier nicht leben können.
func aus_daten(d: Dictionary, neues_biom: int) -> Array:
	var abgelehnt: Array = []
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
			for art in g["tiere"]:
				if TierDaten.gueltig(art) and not tier_einsetzen(nummer, art):
					abgelehnt.append(art)
	for st in d.get("staende", []):
		var art: String = str(st.get("art", ""))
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
	queue_redraw()
	return abgelehnt
