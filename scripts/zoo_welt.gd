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
const GEHEGE_GROESSE := 4 # Startgröße beim einfachen Antippen
const GEHEGE_MIN := 9 # Felder, die ein Gehege mindestens hat
const GEHEGE_MAX := 36 # Felder, die ein Gehege höchstens hat
const GEHEGE_MAX_GROSS := 64 # mit dem Skill "Große Gehege"
const GEHEGE_PREIS_KACHEL := 24
const GEHEGE_PREIS_GRUND := 40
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
var entwurf := {} # Felder (Vector2i -> true), die gerade für ein neues Gehege gemalt werden
var entwurf_fehler := "" # warum der Entwurf noch nicht gebaut werden kann ("" = geht)
# Gehege, das gerade gestaltet wird (-1 = keins)
var gestalten_gehege := -1

# Besucher und Personal
var spiel # das Hauptspiel (für Geld und Preise)
var muell := {} # Vector2i -> Anzahl Müllstücke auf dem Weg
var bodenarten := {} # Vector2i -> "sand", "fels" ...: gemalter Boden auf der Wiese (sonst Gras)
var safari := false # Savanne: Safari ohne Gehege, Tiere laufen frei
var wildtiere: Array = [] # frei laufende Tiere (Safari)
var gras := 0.8 # wie viel Gras in der Safari steht (0 bis 1)
var _wild_nr := 0
var _wiese := 1.0
var _wiese_timer := 0.0
var _oeko_wert := 50
var _oeko_timer := 0.0
var _abwander_pause := 0.0
var safari_statistik := {} # wie oft etwas passiert ist: "gejagt", "baby", "abgewandert"
var pfade := {} # Vector2i -> true: Diese Wege sind nur Graspfade (Wiese, auf der Gäste laufen dürfen)
var zufriedenheit := 70.0 # wie zufrieden die Gäste beim Gehen waren (0 bis 100)
var beschwerden := {} # Grund -> wie oft sich Gäste zuletzt beschwert haben
var personal: Array = [] # Tierpfleger, Wartungsarbeiter und Zooführer auf dieser Karte
var _felder := {} # Art -> Schritte bis zum nächsten Stand dieser Art (über Wege)
var _felder_alt := true

var _schrift: Font
var _schild_stil: StyleBoxFlat
var _schilder := {} # [Farbe, Rand] -> StyleBoxFlat
var _boden: Node2D # eigene Ebene für Gras und Wege, wird nur bei Änderungen neu gemalt
var _boden_stand := -1
const BODEN_TEILE := Vector2i(2, 2)
const BODEN_SKALA := 1.5 # so fein wird der Boden ins Bild gemalt
var _boden_teile: Array = [] # [SubViewport, Maler, Fläche in der Welt]
var _boden_bilder: Array = [] # das Bild je Teil (erst direkt aus dem Viewport, später mit Mipmaps)
var _boden_ruhe := -1.0 # Sekunden seit der letzten Änderung (-1 = Bild ist fertig)
var _boden_neu := false # muss neu gemalt werden, sobald die Karte sichtbar ist


func _ready() -> void:
	_schrift = ThemeDB.fallback_font
	_schild_stil = Stil.flaeche(Color.BLACK, 10, Color(0.86, 0.66, 0.42, 0.9), 2)
	_boden = Node2D.new()
	_boden.show_behind_parent = true
	_boden.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Der Boden wird in 2 x 2 große Bilder gemalt. Danach zeigt das Spiel nur noch diese 4 Bilder.
	var teil := Vector2(BREITE, HOEHE) * KACHEL / Vector2(BODEN_TEILE)
	var kacheln_teil := Vector2i(BREITE / BODEN_TEILE.x, HOEHE / BODEN_TEILE.y)
	for j in BODEN_TEILE.y:
		for i in BODEN_TEILE.x:
			var vp := SubViewport.new()
			vp.size = Vector2i(teil * BODEN_SKALA)
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var maler := Node2D.new()
			maler.scale = Vector2.ONE * BODEN_SKALA
			maler.position = -Vector2(i, j) * teil * BODEN_SKALA
			var bereich := Rect2i(Vector2i(i, j) * kacheln_teil, kacheln_teil).grow(1)
			maler.draw.connect(func(): Landschaft.zeichne_boden(maler, self, bereich))
			vp.add_child(maler)
			add_child(vp)
			_boden_teile.append([vp, maler, Rect2(Vector2(i, j) * teil, teil)])
			_boden_bilder.append(null)
	_boden.draw.connect(func():
		_boden.draw_set_transform_matrix(Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), Vector2.ZERO))
		var groesse := Vector2(BREITE, HOEHE) * KACHEL
		_boden.draw_rect(Rect2(Vector2(-4000, -4000), groesse + Vector2(8000, 8000)), TierDaten.KARTEN[biom]["aussen"])
		for n in _boden_teile.size():
			if _boden_bilder[n] != null:
				_boden.draw_texture_rect(_boden_bilder[n], _boden_teile[n][2], false))
	add_child(_boden)


# ---------------------------------------------------------------- Karte

func neue_karte(neues_biom: int = biom) -> void:
	biom = neues_biom
	safari = biom == Safari.KARTE
	wildtiere.clear()
	gras = 0.8
	var karte: Dictionary = TierDaten.KARTEN[biom]
	eingang = karte["eingang"]
	muell.clear()
	pfade.clear()
	bodenarten.clear()
	personal.clear()
	ausbrecher.clear()
	zufriedenheit = 70.0
	beschwerden.clear()
	_felder_alt = true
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
	_felder_alt = true
	if art != WEG:
		muell.erase(p)
		pfade.erase(p)
	if art != GRAS and art != WEG:
		bodenarten.erase(p)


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

## Malt den Boden einer Wiesen- oder Graspfad-Kachel ("gras" = wieder normales Gras).
## Gibt true zurück, wenn sich etwas geändert hat.
func boden_malen(p: Vector2i, typ: String) -> bool:
	if not (kachel(p) == GRAS or pfade.has(p)):
		return false
	if typ == "gras":
		return bodenarten.erase(p)
	if bodenarten.get(p, "") == typ:
		return false
	bodenarten[p] = typ
	return true


## Auf Wiese geht beides. Einen Graspfad kann man außerdem zu einem richtigen Weg pflastern.
func kann_weg_bauen(p: Vector2i, pfad := false) -> bool:
	return kachel(p) == GRAS or (not pfad and pfade.has(p))


## Baut einen Weg. "pfad" = nur ein Graspfad: Die Wiese bleibt, aber Gäste dürfen darauf laufen.
func weg_bauen(p: Vector2i, pfad := false) -> bool:
	if not kann_weg_bauen(p, pfad):
		return false
	_setze(p, WEG)
	if pfad:
		pfade[p] = true
	else:
		pfade.erase(p)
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


## Sind alle diese Felder freie Wiese? "ausser" = Felder dieses Geheges zählen als frei.
func felder_frei(felder: Array, ausser := -1) -> bool:
	for q in felder:
		if not in_karte(q):
			return false
		if kachel(q) == GRAS:
			continue
		if ausser >= 0 and gehege_karte[idx(q)] == ausser:
			continue
		return false
	return true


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
	if art in ["kleintierhaus", "gewaechshaus"]:
		staende[nummer]["plaetze"] = Haeuser.leere_plaetze()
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


# ---------------------------------------------------------------- Wege zu Ständen

## Wie viele Schritte über Wege sind es bis zum nächsten Stand der Art? (-1 = keiner erreichbar)
## Arten: "essen", "merch", "toilette", "bank", "muelleimer", "deko".
func feld(art: String) -> PackedInt32Array:
	if _felder_alt:
		_felder_berechnen()
	return _felder.get(art, PackedInt32Array())


func feld_wert(art: String, p: Vector2i) -> int:
	var f := feld(art)
	if f.is_empty() or not in_karte(p):
		return -1
	return f[idx(p)]


func _felder_berechnen() -> void:
	_felder_alt = false
	_felder.clear()
	var quellen := {}
	for nummer in staende:
		if staende[nummer].get("kaputt", false):
			continue # kaputte Stände kann niemand benutzen
		var art: String = staende[nummer]["art"]
		var arten: Array = [art]
		var bd := TierDaten.bau_daten(art)
		if bd.has("deko"):
			arten.append("deko")
		if art == "restaurant":
			arten.append("essen") # hungrige Gäste gehen auch ins Restaurant
		if bd.get("ruhe", false):
			arten.append("bank") # im Pavillon kann man sich ausruhen
		var r: Rect2i = staende[nummer]["rect"]
		for x in range(r.position.x - 1, r.end.x + 1):
			for y in range(r.position.y - 1, r.end.y + 1):
				var q := Vector2i(x, y)
				var ecke := (x < r.position.x or x >= r.end.x) and (y < r.position.y or y >= r.end.y)
				if ecke or r.has_point(q) or kachel(q) != WEG:
					continue
				for a in arten:
					if not quellen.has(a):
						quellen[a] = []
					quellen[a].append(q)
	for art in quellen:
		var f := PackedInt32Array()
		f.resize(BREITE * HOEHE)
		f.fill(-1)
		var schlange: Array = quellen[art].duplicate()
		for q in schlange:
			f[idx(q)] = 0
		var kopf := 0
		while kopf < schlange.size():
			var q: Vector2i = schlange[kopf]
			kopf += 1
			for n in _nachbarn(q):
				if kachel(n) == WEG and f[idx(n)] == -1:
					f[idx(n)] = f[idx(q)] + 1
					schlange.append(n)
		_felder[art] = f


## Kürzester Weg über Wegkacheln von "start" zu einer der Zielkacheln (ohne Start).
func pfad_zu(start: Vector2i, ziele: Array) -> Array:
	if ziele.is_empty() or kachel(start) != WEG:
		return []
	var ziel_menge := {}
	for z in ziele:
		ziel_menge[z] = true
	if ziel_menge.has(start):
		return []
	var vorher := {start: start}
	var schlange: Array = [start]
	var kopf := 0
	while kopf < schlange.size():
		var q: Vector2i = schlange[kopf]
		kopf += 1
		for n in _nachbarn(q):
			if kachel(n) == WEG and not vorher.has(n):
				vorher[n] = q
				if ziel_menge.has(n):
					var pfad: Array = [n]
					var z: Vector2i = q
					while z != start:
						pfad.push_front(z)
						z = vorher[z]
					return pfad
				schlange.append(n)
	return []


## Wegkacheln direkt am Zaun eines Geheges.
func wege_am_gehege(nummer: int) -> Array:
	var liste: Array = []
	for q in gehege_felder(nummer):
		for n in [q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN]:
			if kachel(n) == WEG and not liste.has(n):
				liste.append(n)
	return liste


## Wegkacheln direkt neben einem Rechteck (Gehege oder Stand).
func wege_am_rect(r: Rect2i) -> Array:
	var liste: Array = []
	for x in range(r.position.x, r.end.x):
		for q in [Vector2i(x, r.position.y - 1), Vector2i(x, r.end.y)]:
			if kachel(q) == WEG:
				liste.append(q)
	for y in range(r.position.y, r.end.y):
		for q in [Vector2i(r.position.x - 1, y), Vector2i(r.end.x, y)]:
			if kachel(q) == WEG:
				liste.append(q)
	return liste


func _stand_an(art: String, p: Vector2i) -> int:
	for nummer in staende:
		if staende[nummer]["art"] == art and staende[nummer]["rect"].grow(1).has_point(p):
			return nummer
	return -1


func _flaeche_setzen(r: Rect2i, art: int, nummer: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := Vector2i(x, y)
			_setze(p, art)
			gehege_karte[idx(p)] = nummer if art == GEHEGE else -1
			stand_karte[idx(p)] = nummer if art == STAND else -1
			baeume.erase(p)
	_felder_alt = true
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


## Passt das Objekt (mit seiner Form) an diese Stelle?
func platz_fuer(obj: Dictionary, neu: Rect2i) -> bool:
	if obj.get("typ", "") != "gehege":
		return kann_platzieren(neu, obj)
	var versatz: Vector2i = neu.position - gehege[obj["id"]]["rect"].position
	var felder: Array = []
	for q in gehege_felder(obj["id"]):
		felder.append(q + versatz)
	return felder_frei(felder, obj["id"])


## Verschiebt ein Objekt so, dass seine linke obere Ecke bei "ziel" liegt.
func verschieben(obj: Dictionary, ziel: Vector2i) -> bool:
	var alt := objekt_rect(obj)
	var neu := Rect2i(ziel, alt.size)
	if neu.position == alt.position or not platz_fuer(obj, neu):
		return false
	match obj["typ"]:
		"gehege":
			for q in gehege_felder(obj["id"]):
				_setze(q, GRAS)
				gehege_karte[idx(q)] = -1
			gehege[obj["id"]]["rect"] = neu
			for q in gehege_felder(obj["id"]):
				_setze(q, GEHEGE)
				gehege_karte[idx(q)] = obj["id"]
			var versatz := Vector2(neu.position - alt.position) * KACHEL
			for tier in gehege[obj["id"]]["tiere"]:
				tier["pos"] += versatz
				tier["ziel"] += versatz
		"stand":
			_flaeche_setzen(alt, GRAS, -1)
			_flaeche_setzen(neu, STAND, obj["id"])
			staende[obj["id"]]["rect"] = neu
		"weg":
			var war_pfad := pfade.has(alt.position)
			_setze(alt.position, GRAS)
			_setze(neu.position, WEG)
			if war_pfad:
				pfade[neu.position] = true
			baeume.erase(neu.position)
			obj["id"] = neu.position
	berechne_distanz()
	queue_redraw()
	return true


func gehege_bauen(r: Rect2i) -> int:
	var felder: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			felder.append(Vector2i(x, y))
	return gehege_bauen_felder(felder)


## Baut ein Gehege in freier Form aus diesen Feldern (Vector2i).
func gehege_bauen_felder(felder: Array) -> int:
	if felder.is_empty() or not felder_frei(felder):
		return -1
	var r := _umriss_rect(felder)
	var form: Array = []
	form.resize(r.size.x * r.size.y)
	form.fill(0)
	for q in felder:
		form[(q.y - r.position.y) * r.size.x + (q.x - r.position.x)] = 1
	var nummer := naechste_gehege_nummer
	naechste_gehege_nummer += 1
	var boden: Array = []
	boden.resize(r.size.x * r.size.y)
	boden.fill(Gestaltung.standard_boden(biom))
	gehege[nummer] = {"rect": r, "form": form, "tiere": [], "futter": 1.0, "spielzeug": false, "automat": false, "brut": false, "paarung": 0.0,
		"boden": boden, "objekte": {}, "mist": 0.0, "neu": 1.0}
	_form_merken(nummer)
	for q in felder:
		_setze(q, GEHEGE)
		gehege_karte[idx(q)] = nummer
	if not _laedt:
		effekt_staub(r)
	queue_redraw()
	return nummer


static func _umriss_rect(felder: Array) -> Rect2i:
	var a: Vector2i = felder[0]
	var b: Vector2i = felder[0]
	for q in felder:
		a = Vector2i(mini(a.x, q.x), mini(a.y, q.y))
		b = Vector2i(maxi(b.x, q.x), maxi(b.y, q.y))
	return Rect2i(a, b - a + Vector2i.ONE)


## Rechnet Napf, Brut-Ecke, Ball und Zaunkanten einmal aus, wenn sich die Form ändert.
func _form_merken(nummer: int) -> void:
	var g: Dictionary = gehege[nummer]
	var r: Rect2i = g["rect"]
	var w := r.size.x
	var teile: Array = []
	for i in r.size.x * r.size.y:
		if g["form"][i] == 1:
			teile.append(i)
	g["teile"] = teile
	# Brut-Anbau: das erste 2x2-Stück, das ganz im Gehege liegt (von hinten links)
	var ecke := -1
	for i in teile:
		if i % w < w - 1 and i + w + 1 < g["form"].size() and g["form"][i + 1] == 1 and g["form"][i + w] == 1 and g["form"][i + w + 1] == 1:
			ecke = i
			break
	g["brut_ecke"] = ecke
	# Napf: das Feld ganz vorne (größte Summe x + y), nicht im Brut-Anbau
	var napf: int = teile[0]
	var bester := -1
	for i in teile:
		if ecke >= 0 and i in [ecke, ecke + 1, ecke + w, ecke + w + 1] and teile.size() > 4:
			continue
		var s: int = i % w + i / w
		if s > bester or (s == bester and i % w > napf % w):
			bester = s
			napf = i
	g["napf"] = napf
	# Ball: das Feld, das der Mitte am nächsten ist
	var mitte := Vector2.ZERO
	for i in teile:
		mitte += Vector2(i % w, i / w)
	mitte /= float(teile.size())
	var ball: int = teile[0]
	for i in teile:
		if Vector2(i % w, i / w).distance_to(mitte) < Vector2(ball % w, ball / w).distance_to(mitte):
			ball = i
	g["ball"] = ball
	# Zaunkanten: jede Seite eines Feldes, neben der kein Gehegefeld liegt. [von, nach] in Kacheln
	var kanten: Array = []
	for i in teile:
		var x: int = i % w
		var y: int = i / w
		var p := r.position + Vector2i(x, y)
		if y == 0 or g["form"][i - w] == 0:
			kanten.append([Vector2(p), Vector2(p + Vector2i(1, 0))])
		if y == r.size.y - 1 or g["form"][i + w] == 0:
			kanten.append([Vector2(p + Vector2i(0, 1)), Vector2(p + Vector2i(1, 1))])
		if x == 0 or g["form"][i - 1] == 0:
			kanten.append([Vector2(p), Vector2(p + Vector2i(0, 1))])
		if x == w - 1 or g["form"][i + 1] == 0:
			kanten.append([Vector2(p + Vector2i(1, 0)), Vector2(p + Vector2i(1, 1))])
	g["kanten"] = kanten


## Gehört das Feld i (Index im umgebenden Rechteck) zum Gehege?
func ist_teil(nummer: int, i: int) -> bool:
	var form: Array = gehege[nummer]["form"]
	return i >= 0 and i < form.size() and form[i] == 1


## Alle Felder des Geheges (Indizes)
func teil_kacheln(nummer: int) -> Array:
	return gehege[nummer]["teile"]


## Wie viele Felder hat das Gehege?
func gehege_flaeche(nummer: int) -> int:
	return gehege[nummer]["teile"].size()


## Alle Felder des Geheges als Kacheln der Karte
func gehege_felder(nummer: int) -> Array:
	var liste: Array = []
	for i in teil_kacheln(nummer):
		liste.append(kachel_im_gehege(nummer, i))
	return liste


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
		var war_pfad := pfade.has(p)
		_setze(p, GRAS)
		berechne_distanz()
		queue_redraw()
		return {"was": "weg", "pfad": war_pfad}
	if art == GEHEGE:
		var nummer := gehege_bei(p)
		var daten: Dictionary = gehege[nummer]
		var r: Rect2i = daten["rect"]
		var flaeche := gehege_flaeche(nummer)
		for q in gehege_felder(nummer):
			_setze(q, GRAS)
			gehege_karte[idx(q)] = -1
		var arten: Array = []
		for tier in daten["tiere"]:
			arten.append(tier["art"])
			arten.append_array(tier["babys"]) # Babys aus dem Brut-Anbau kommen mit in die Kiste
		gehege.erase(nummer)
		queue_redraw()
		return {"was": "gehege", "tiere": arten, "groesse": r.size, "flaeche": flaeche}
	if art == STAND:
		var nummer := stand_bei(p)
		var stand_art: String = staende[nummer]["art"]
		var fische: Array = []
		for becken in staende[nummer].get("becken", []):
			fische.append_array(becken)
		var tiere: Array = []
		if stand_art == "unterschlupf":
			# Die Bewohner kommen zurück in die Kiste
			var bleiben: Array = []
			for t in wildtiere:
				if t["heim"] == nummer:
					tiere.append(t["art"])
				else:
					bleiben.append(t)
			wildtiere = bleiben
		_flaeche_setzen(staende[nummer]["rect"], GRAS, -1)
		staende.erase(nummer)
		queue_redraw()
		return {"was": "stand", "art": stand_art, "fische": fische, "tiere": tiere}
	if baeume.has(p):
		baeume.erase(p)
		queue_redraw()
		return {"was": "baum"}
	return {}


func freie_plaetze(nummer: int) -> int:
	return gehege_plaetze(nummer) - gehege[nummer]["tiere"].size()


## Wie viele Tiere passen ins Gehege? Je größer, desto mehr (etwa 1 Tier pro 4 Felder).
static func plaetze_fuer(flaeche: int) -> int:
	return clampi(flaeche / 4, 2, 12)


func gehege_plaetze(nummer: int) -> int:
	return plaetze_fuer(gehege_flaeche(nummer))


## Was kostet ein Gehege mit so vielen Feldern?
static func gehege_preis(flaeche: int) -> int:
	return GEHEGE_PREIS_GRUND + flaeche * GEHEGE_PREIS_KACHEL


## So viele Felder darf ein Gehege höchstens haben (mit dem Skill "Große Gehege" mehr).
static func gehege_max() -> int:
	return GEHEGE_MAX_GROSS if Skills.hat("grosse_gehege") else GEHEGE_MAX


## Prüft einen gemalten Entwurf. "" = alles gut, sonst der Grund.
func entwurf_pruefen(felder: Array) -> String:
	if felder.size() < GEHEGE_MIN:
		return "Ein Gehege braucht mindestens %d Felder (jetzt %d)." % [GEHEGE_MIN, felder.size()]
	if felder.size() > gehege_max():
		return "Höchstens %d Felder (jetzt %d).%s" % [gehege_max(), felder.size(), "" if Skills.hat("grosse_gehege") else " Mit dem Skill \"Große Gehege\" mehr."]
	if not felder_frei(felder):
		return "Da steht schon etwas. Male nur auf freier Wiese."
	# Alles muss zusammenhängen
	var menge := {}
	for q in felder:
		menge[q] = true
	var gesehen := {felder[0]: true}
	var schlange: Array = [felder[0]]
	while not schlange.is_empty():
		var q: Vector2i = schlange.pop_back()
		for n in [q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN]:
			if menge.has(n) and not gesehen.has(n):
				gesehen[n] = true
				schlange.append(n)
	if gesehen.size() != felder.size():
		return "Die Felder müssen zusammenhängen (ein Stück, keine Inseln)."
	# Ein Feld breit ist zu eng: jedes Feld braucht ein 2x2-Stück, in dem es liegt
	for q in felder:
		var ok := false
		for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
			var a: Vector2i = q + d
			if menge.has(a) and menge.has(a + Vector2i(1, 0)) and menge.has(a + Vector2i(0, 1)) and menge.has(a + Vector2i(1, 1)):
				ok = true
				break
		if not ok:
			return "Zu schmal! Ein Gehege muss überall mindestens 2 Felder breit sein."
	return ""


## Anzahl Felder im umgebenden Rechteck (für Schleifen über alle Indizes)
func gehege_kacheln(nummer: int) -> int:
	var r: Rect2i = gehege[nummer]["rect"]
	return r.size.x * r.size.y


## Index einer Kachel im Gehege (oder -1, wenn sie nicht dazugehört)
func gehege_index(nummer: int, k: Vector2i) -> int:
	var r: Rect2i = gehege[nummer]["rect"]
	if not r.has_point(k):
		return -1
	var i := (k.y - r.position.y) * r.size.x + (k.x - r.position.x)
	return i if ist_teil(nummer, i) else -1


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
	var war_leer: bool = gehege[nummer]["tiere"].is_empty()
	gehege[nummer]["tiere"].append({"art": art, "pos": pos, "ziel": pos, "warte": randf() * 2.0, "links": false,
		"phase": "", "rest": 0.0, "babys": []})
	if not _laedt:
		if war_leer:
			gehege[nummer]["neu"] = NEUHEIT_MAX
		else:
			neuheit_auffrischen(nummer, 0.3 if TierDaten.variante(art) != "" else 0.15)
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
func brut_kacheln(nummer: int) -> Array:
	var e: int = gehege[nummer].get("brut_ecke", -1)
	if e < 0:
		return []
	var w: int = gehege[nummer]["rect"].size.x
	return [e, e + 1, e + w, e + w + 1]


## Passt ein Brut-Anbau (2x2) ins Gehege?
func brut_moeglich(nummer: int) -> bool:
	return int(gehege[nummer].get("brut_ecke", -1)) >= 0


## Auf dieser Kachel (ganz vorne) steht der Futternapf.
func napf_kachel(nummer: int) -> int:
	return gehege[nummer]["napf"]


## Kann ein Tier auf dieser Kachel (0 bis 15) stehen?
func begehbar(nummer: int, i: int, art := "") -> bool:
	var g: Dictionary = gehege[nummer]
	if g["form"][i] == 0:
		return false
	if g["objekte"].has(i):
		return false
	if g["boden"][i] == "wasser" and not Gestaltung.kann_schwimmen(art):
		return false
	if g["brut"] and brut_kacheln(nummer).has(i):
		return false
	return true


## Kacheln, die man gestalten darf (nicht unter dem Brut-Anbau).
func gestaltbare_kacheln(nummer: int) -> Array:
	var liste: Array = []
	var brut := brut_kacheln(nummer)
	for i in teil_kacheln(nummer):
		if not (gehege[nummer]["brut"] and brut.has(i)):
			liste.append(i)
	return liste


func kachel_im_gehege(nummer: int, i: int) -> Vector2i:
	var r: Rect2i = gehege[nummer]["rect"]
	return r.position + Vector2i(i % r.size.x, i / r.size.x)


## Ein freier Platz im Gehege: nicht auf Bäumen, Felsen oder im Wasser (außer für Schwimmer).
## "von": Wenn angegeben, nur Ziele, die man auf gerader Linie erreicht, ohne aus dem Gehege zu laufen.
func _zufallspunkt_fuer(nummer: int, art := "", von := Vector2.INF) -> Vector2:
	var frei: Array = []
	for i in teil_kacheln(nummer):
		if begehbar(nummer, i, art):
			frei.append(i)
	if frei.is_empty():
		return mitte_von(kachel_im_gehege(nummer, gehege[nummer]["ball"]))
	var ziel := Vector2.ZERO
	for versuch in 6:
		var k := kachel_im_gehege(nummer, frei[randi() % frei.size()])
		ziel = Vector2(k) * KACHEL + Vector2(randf_range(14, KACHEL - 14), randf_range(14, KACHEL - 14))
		if von == Vector2.INF or _linie_im_gehege(nummer, von, ziel):
			return ziel
	return von if von != Vector2.INF else ziel


## Bleibt die gerade Strecke ganz im Gehege? (wichtig bei L-Formen)
func _linie_im_gehege(nummer: int, a: Vector2, b: Vector2) -> bool:
	var schritte := maxi(1, ceili(a.distance_to(b) / (KACHEL * 0.4)))
	for s in schritte + 1:
		var q := a.lerp(b, float(s) / schritte)
		if gehege_bei(Vector2i(floori(q.x / KACHEL), floori(q.y / KACHEL))) != nummer:
			return false
	return true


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
	var v := Gestaltung.vorlage(art, g["rect"].size.x, frei, g["boden"], napf_kachel(nummer))
	return v


func einrichtung_setzen(nummer: int, boden: Array, objekte: Dictionary) -> void:
	if not _laedt and (boden != gehege[nummer]["boden"] or objekte != gehege[nummer]["objekte"]):
		neuheit_auffrischen(nummer, 0.35)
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
	for q in gehege_felder(nummer):
		for n in [q + Vector2i.LEFT, q + Vector2i.RIGHT, q + Vector2i.UP, q + Vector2i.DOWN]:
			if erreichbar(n):
				return true
	return false


## Wie spannend ist der Zoo? Mehr und seltenere Tiere = mehr Gäste.
func attraktivitaet() -> int:
	if safari:
		return safari_attraktivitaet()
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


## Alles, was drinnen ist (Aquariat, Kleintierhaus, Gewächshaus): Regen und Nacht machen ihm nichts aus.
func drinnen_punkte() -> int:
	var punkte := aquariat_punkte()
	for nummer in staende:
		var stand: Dictionary = staende[nummer]
		if stand.has("plaetze") and rect_am_weg(stand["rect"]) and not stand.get("kaputt", false):
			punkte += Haeuser.punkte(stand)
	return punkte


## Pflanzen im Gewächshaus wachsen, bis sie blühen.
func _haeuser_schritt(delta: float) -> void:
	for nummer in staende:
		var stand: Dictionary = staende[nummer]
		if stand["art"] != "gewaechshaus":
			continue
		for platz in stand["plaetze"]:
			if platz["art"] != "" and platz["wachs"] < 1.0:
				var dauer: float = Haeuser.WACHS_DAUER[Haeuser.stufe_von("gewaechshaus", platz["art"])]
				platz["wachs"] = minf(1.0, platz["wachs"] + delta / dauer)
				if platz["wachs"] >= 1.0 and not _laedt:
					var r: Rect2i = stand["rect"]
					effekt_muenze((Vector2(r.position) + Vector2(r.size.x / 2.0, 0.2)) * KACHEL, "Blüht!")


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
	var e: int = maxi(0, int(gehege[nummer].get("brut_ecke", 0)))
	return Rect2(Vector2(kachel_im_gehege(nummer, e)) * KACHEL + Vector2(8, 8), Vector2(118, 110))


func napf_pos(nummer: int) -> Vector2:
	return Vector2(kachel_im_gehege(nummer, napf_kachel(nummer)) + Vector2i.ONE) * KACHEL - Vector2(46, 30)


## Der Ball liegt in der Mitte und rollt, wenn ein Tier damit spielt.
## Kletter-Tiere klettern gern auf Kletterbäume und Baumstämme. Gibt Vector2.INF zurück, wenn keiner da ist.
const KLETTERER := ["affe", "gorilla", "faultier", "panda", "schneeleopard", "orangutan", "ziege"]
func _kletterplatz(nummer: int, art: String) -> Vector2:
	if not KLETTERER.has(TierDaten.basis(art)):
		return Vector2.INF
	var plaetze: Array = []
	for i in gehege[nummer]["objekte"]:
		if gehege[nummer]["objekte"][i] in ["kletterbaum", "baumstamm"]:
			plaetze.append(mitte_von(kachel_im_gehege(nummer, i)) + Vector2(0.22, 0.22) * KACHEL)
	if plaetze.is_empty():
		return Vector2.INF
	return plaetze[randi() % plaetze.size()]


func ball_pos(nummer: int) -> Vector2:
	return (Vector2(kachel_im_gehege(nummer, gehege[nummer]["ball"])) + Vector2(0.52, 0.6)) * KACHEL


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
				neuheit_auffrischen(nummer, 0.4) # Tierbabys will jeder sehen!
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
	var b := beduerfnisse(nummer)
	var punkte := 0.0
	for k in BEDUERFNIS_GEWICHT:
		punkte += float(b[k]) * BEDUERFNIS_GEWICHT[k]
	punkte += deko_bei(nummer) / 3.0
	if Skills.hat("pflege"):
		punkte += 8.0
	if Skills.hat("tierfreund"):
		punkte += 12.0
	if kranke_im_gehege(nummer) > 0:
		punkte -= 25.0 # kranke Tiere sind unglücklich
	return clampi(roundi(punkte), 0, 100)


## Was Tiere brauchen und wie viele Glückspunkte es höchstens gibt (zusammen 100, dazu Deko bis +10).
const BEDUERFNIS_GEWICHT := {"futter": 30.0, "lebensraum": 20.0, "platz": 15.0, "artgenossen": 15.0, "beschaeftigung": 10.0, "sauberkeit": 10.0}
const BEDUERFNIS_NAMEN := {"futter": "Futter", "lebensraum": "Lebensraum", "platz": "Platz", "artgenossen": "Artgenossen", "beschaeftigung": "Beschäftigung", "sauberkeit": "Sauberkeit"}
const BEDUERFNIS_PROBLEM := {"futter": "Hunger!", "lebensraum": "Falscher Lebensraum", "platz": "Zu eng!", "artgenossen": "Einsam!", "beschaeftigung": "Langeweile!", "sauberkeit": "Schmutzig!", "krank": "Krank!"}
## Diese Tiere leben lieber allein, alle anderen gern in der Gruppe
const EINZELGAENGER := ["tiger", "schneeleopard", "eisbaer", "faultier", "nashorn"]
## Freie Kacheln, die ein Tier zum Laufen braucht: große Tiere brauchen mehr
static func platz_pro_tier(art: String) -> float:
	return 1.2 + 1.4 * TierDaten.groesse_von(art) if art != "" else 2.5
const MIST_DAUER := 1800.0 # so lange braucht ein Tier, bis das Gehege allein durch seinen Mist ganz schmutzig ist
## Dinge, mit denen sich Tiere beschäftigen
const BESCHAEFTIGUNG_DINGE := ["kletterbaum", "baumstamm", "hoehle", "felsen", "bambus"]


static func einzelgaenger(art: String) -> bool:
	return EINZELGAENGER.has(TierDaten.basis(art))


## Wie gut ist jedes Bedürfnis erfüllt? Werte von 0 bis 1.
func beduerfnisse(nummer: int) -> Dictionary:
	var g: Dictionary = gehege[nummer]
	var tiere: Array = g["tiere"]
	var n := tiere.size()
	var art := gehege_art(nummer)
	var frei := 0
	for i in gehege_kacheln(nummer):
		if begehbar(nummer, i, art):
			frei += 1
	var platz := 1.0 if n == 0 else clampf(frei / (n * platz_pro_tier(art)), 0.0, 1.0)
	var gruppe := 1.0
	if einzelgaenger(art):
		gruppe = [1.0, 1.0, 0.8, 0.5, 0.4][min(n, 4)]
	elif n > 0:
		gruppe = [0.0, 0.25, 0.75, 1.0, 1.0][min(n, 4)]
	var spass := 0.2
	if g["spielzeug"]:
		spass += 0.5
	var arten := {}
	for i in g["objekte"]:
		if BESCHAEFTIGUNG_DINGE.has(g["objekte"][i]):
			arten[g["objekte"][i]] = true
	spass += arten.size() * 0.15
	if Gestaltung.kann_schwimmen(art) and g["boden"].has("wasser"):
		spass += 0.15
	return {"futter": float(g["futter"]), "lebensraum": lebensraum_wert(nummer) / 100.0, "platz": platz,
		"artgenossen": gruppe, "beschaeftigung": clampf(spass, 0.0, 1.0), "sauberkeit": 1.0 - float(g["mist"])}


## Das Bedürfnis, das am wenigsten erfüllt ist (gewichtet nach verlorenen Punkten).
func groesstes_problem(nummer: int) -> String:
	if kranke_im_gehege(nummer) > 0:
		return "krank"
	var b := beduerfnisse(nummer)
	var schlimmstes := ""
	var verlust := 0.0
	for k in BEDUERFNIS_GEWICHT:
		var v: float = (1.0 - float(b[k])) * BEDUERFNIS_GEWICHT[k]
		if v > verlust:
			verlust = v
			schlimmstes = k
	return schlimmstes if verlust >= 5.0 else ""


func ausmisten(nummer: int) -> void:
	gehege[nummer]["mist"] = 0.0


## Deko-Punkte rund um ein Gehege (bis zu 2 Kacheln Abstand).
func deko_bei(nummer: int) -> int:
	var umkreis: Rect2i = gehege[nummer]["rect"].grow(2)
	var punkte := 0
	for s in staende:
		var daten := TierDaten.bau_daten(staende[s]["art"])
		if daten.has("deko") and umkreis.intersects(staende[s]["rect"]) and not staende[s].get("kaputt", false):
			punkte += int(daten["deko"])
	return min(punkte, TierDaten.DEKO_MAX)


## Glückliche Tiere locken mehr Gäste an, vernachlässigte kaum noch (0,25x bis 1,5x).
func gaeste_faktor(nummer: int) -> float:
	return (0.25 + glueck(nummer) / 100.0 * 1.25) * neuheit(nummer)


# ---------------------------------------------------------------- Neuheit
## Wie spannend ist das Gehege für Gäste? 1 = normal, bis 1,3 = ganz neu, sinkt bis 0,45.
const NEUHEIT_MIN := 0.45
const NEUHEIT_MAX := 1.3
const NEUHEIT_DAUER := 1500.0 # so viele Sekunden (2,5 Tage), bis die Neuheit um 1 gesunken ist


func neuheit(nummer: int) -> float:
	return float(gehege[nummer].get("neu", 1.0))


func neuheit_auffrischen(nummer: int, betrag: float) -> void:
	if gehege.has(nummer):
		gehege[nummer]["neu"] = minf(NEUHEIT_MAX, neuheit(nummer) + betrag)


## Text für das Info-Fenster
func neuheit_text(nummer: int) -> String:
	var n := neuheit(nummer)
	if n > 1.05:
		return "Neu! Gäste strömen herbei"
	if n > 0.85:
		return "Interessant"
	if n > 0.65:
		return "Wird langsam langweilig"
	return "Langweilig! Gestalte um oder bringe neue Tiere"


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


func hat_tiere() -> bool:
	if not wildtiere.is_empty():
		return true
	for nummer in gehege:
		if not gehege[nummer]["tiere"].is_empty():
			return true
	return false


## Wie viele Gäste passen gleichzeitig auf die Karte? Toiletten, Imbisse und Bänke am Weg schaffen Platz.
const GAESTE_GRUND := 8


func gaeste_kapazitaet() -> int:
	if safari:
		return 12
	var summe := GAESTE_GRUND
	for nummer in staende:
		var plus := int(TierDaten.bau_daten(staende[nummer]["art"]).get("gaeste", 0))
		if plus > 0 and not staende[nummer].get("kaputt", false) and rect_am_weg(staende[nummer]["rect"]):
			summe += plus
	return mini(MAX_GAESTE, summe)


var voll := false # Gäste mussten draußen bleiben, weil kein Platz war


func gast_spawnen() -> bool:
	if kachel(eingang) != WEG:
		return false
	if gaeste.size() >= gaeste_kapazitaet():
		voll = true
		return false
	var farbe := Color.from_hsv(randf(), 0.65, 0.95)
	var haut := [Color(1.0, 0.86, 0.72), Color(0.93, 0.74, 0.58), Color(0.76, 0.55, 0.38), Color(0.5, 0.34, 0.22)]
	var haare := [Color(0.2, 0.13, 0.08), Color(0.45, 0.28, 0.12), Color(0.95, 0.8, 0.4), Color(0.75, 0.3, 0.12), Color(0.15, 0.15, 0.18), Color(0.8, 0.8, 0.82)]
	var hosen := [Color(0.2, 0.3, 0.6), Color(0.25, 0.25, 0.3), Color(0.5, 0.38, 0.25), Color(0.85, 0.85, 0.8)]
	var wurf := randf()
	gaeste.append({
		"von": eingang, "nach": eingang, "t": 1.0, "vorher": eingang + aussen_richtung(eingang),
		"rest": randf_range(40.0, 70.0), "geht": false, "farbe": farbe,
		"hunger": randf_range(0.0, 0.5), "klo": randf_range(0.0, 0.4), "muede": randf_range(0.0, 0.3),
		"laune": spiel.gast_start_laune(self) if spiel else 0.75, "will": "", "will_pause": 0.0, "nutzt": 0.0, "nutzt_art": "",
		"zeigt": "", "merch": false, "muell": false, "beklagt": {}, "gekauft": {},
		"versatz": Vector2(randf_range(-14, 14), randf_range(-14, 14)),
		"haut": haut[randi() % haut.size()], "haare": haare[randi() % haare.size()], "hose": hosen[randi() % hosen.size()],
		"kind": randf() < 0.3, "extra": "eis" if wurf < 0.2 else ("ballon" if wurf < 0.35 else ("hut" if wurf < 0.5 else "")),
		"ballon": Color.from_hsv(randf(), 0.7, 1.0), "staunen": 0.0, "blase": "", "schritt": randf() * 10.0,
	})
	if safari:
		# In der Safari fahren die Gäste im Jeep
		var jeep: Dictionary = gaeste.back()
		var insassen: Array = []
		for i in randi_range(2, 4):
			insassen.append([Color.from_hsv(randf(), 0.6, 0.9), haut[randi() % haut.size()]])
		jeep["jeep"] = true
		jeep["passagiere"] = insassen.size()
		jeep["insassen"] = insassen
		jeep["versatz"] = Vector2.ZERO
		jeep["rest"] = randf_range(45.0, 75.0)
		jeep["farbe"] = [Color(0.45, 0.5, 0.28), Color(0.8, 0.68, 0.42), Color(0.9, 0.9, 0.86), Color(0.35, 0.42, 0.5)][randi() % 4]
		jeep["gesehen"] = {}
		jeep["langweile"] = 0.0
		jeep["blase_zeit"] = 0.0
		jeep["links"] = false
		return true
	if spiel:
		# Erfüllt der Zoo die Ansprüche der Gäste? Sonst beschweren sie sich.
		var malus: Dictionary = spiel.anspruch_malus(self)
		for k in malus:
			if malus[k] > 0.04 and randf() < 0.5:
				_beschweren(gaeste.back(), k)
	return true


func _gehege_mit_tieren_neben(p: Vector2i) -> int:
	for n in _nachbarn(p):
		var g := gehege_bei(n)
		if g >= 0 and not gehege[g]["tiere"].is_empty():
			return g
	return -1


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
	if gast["will"] != "":
		# Zum nächsten Imbiss, Klo oder zur Bank: immer dorthin, wo es näher wird
		var f := feld(gast["will"])
		if not f.is_empty() and f[idx(hier)] > 0:
			for n in _nachbarn(hier):
				if in_karte(n) and kachel(n) == WEG and f[idx(n)] >= 0 and f[idx(n)] < f[idx(hier)]:
					return n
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
	_haeuser_schritt(delta)
	_gaeste_bewegen(delta)
	_personal_bewegen(delta)
	_ausbrecher_bewegen(delta)
	# Ab und zu weht der Wind ein Stück Müll weg
	if not muell.is_empty() and randf() < delta * 0.4:
		var q: Vector2i = muell.keys()[randi() % muell.size()]
		muell[q] -= 1
		if muell[q] <= 0:
			muell.erase(q)
	_effekte_bewegen(delta)
	# Boden nur neu malen, wenn sich Wege oder die Karte geändert haben
	var stand := hash([kacheln, distanz, biom, tore.keys(), pfade.keys(), bodenarten, roundi(gras * 8.0) if safari else 0])
	if stand != _boden_stand:
		_boden_stand = stand
		_boden_neu = true
	if _boden_neu and is_visible_in_tree():
		_boden_neu = false
		for n in _boden_teile.size():
			var vp: SubViewport = _boden_teile[n][0]
			_boden_teile[n][1].queue_redraw()
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			_boden_bilder[n] = vp.get_texture()
		_boden.queue_redraw()
		_boden_ruhe = 0.0
	elif _boden_ruhe >= 0.0:
		# Wenn eine Weile nichts mehr gebaut wurde: Bild mit Mipmaps (sieht beim Rauszoomen ruhiger aus)
		_boden_ruhe += delta
		if _boden_ruhe > 1.5 and is_visible_in_tree():
			_boden_ruhe = -1.0
			for n in _boden_teile.size():
				var bild: Image = _boden_teile[n][0].get_texture().get_image()
				if bild != null and not bild.is_empty():
					bild.generate_mipmaps()
					_boden_bilder[n] = ImageTexture.create_from_image(bild)
			_boden.queue_redraw()
	queue_redraw()


func _tiere_bewegen(delta: float) -> void:
	for nummer in gehege:
		# Futter wird langsam aufgegessen
		if not gehege[nummer]["tiere"].is_empty():
			var tempo: float = spiel.tempo_faktor() if spiel else 1.0
			var satt := TierDaten.FUTTER_DAUER * (1.3 if Skills.hat("futter") else 1.0)
			gehege[nummer]["futter"] = max(0.0, gehege[nummer]["futter"] - delta * tempo / satt)
			gehege[nummer]["mist"] = min(1.0, gehege[nummer]["mist"] + gehege[nummer]["tiere"].size() * delta * tempo / MIST_DAUER)
			# Mit der Zeit wird jedes Gehege langweilig: Gäste wollen Neues sehen
			gehege[nummer]["neu"] = maxf(NEUHEIT_MIN, float(gehege[nummer].get("neu", 1.0)) - delta / NEUHEIT_DAUER)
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
					tier["warte"] = randf_range(5.0, 7.0) if aktion == "klettern" else randf_range(3.0, 5.5)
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
					elif wurf < 0.5 and _kletterplatz(nummer, tier["art"]) != Vector2.INF:
						tier["aktion"] = "klettern"
						tier["ziel"] = _kletterplatz(nummer, tier["art"])
					elif wurf < 0.6:
						# Hinlegen und ausruhen
						tier["aktion"] = "ruhen"
						tier["dort"] = true
						tier["warte"] = randf_range(6.0, 10.0)
					else:
						tier["ziel"] = _zufallspunkt_fuer(nummer, tier["art"], tier["pos"])
						tier["warte"] = randf_range(1.0, 4.0)
				tier["dauer"] = tier["warte"]
				continue
			tier["links"] = bild(ziel).x < bild(pos).x
			tier["pos"] = pos.move_toward(ziel, (12.0 if tier.get("krank", false) else 28.0) * delta)


const BEDARF_TEMPO := {"hunger": 1.0 / 60.0, "klo": 1.0 / 60.0, "muede": 1.0 / 55.0}
const BEDARF_ZIEL := {"hunger": "essen", "klo": "toilette", "muede": "bank"}
const BEDARF_BILD := {"hunger": "hunger", "klo": "toilette", "muede": "muede"}
const BESCHWERDE_TEXT := {"hunger": "Ich habe so einen Hunger!",
	"klo": "Ich muss ganz dringend! Wo ist ein Klo?", "muede": "Meine Füße tun weh, wo kann ich mich setzen?",
	"muell": "Hier liegt so viel Müll herum.", "teuer": "Das ist mir zu teuer!",
	"traurig": "Die Tiere sehen unglücklich aus.", "eintritt": "Der Eintritt ist viel zu teuer!",
	"langweilig": "Hier gibt es ja kaum verschiedene Tiere.", "kahl": "Der Zoo sieht so kahl aus. Wo sind Blumen und Brunnen?",
	"krank": "Das arme Tier dort ist krank!", "ausbruch": "Hilfe, da läuft ein Tier frei herum!",
	"kaputt": "Der Stand dort ist ja kaputt.", "keine_tiere": "Auf der Safari sehen wir ja gar keine Tiere!"}


func _beschweren(gast: Dictionary, grund: String) -> void:
	if gast["beklagt"].has(grund):
		return
	gast["beklagt"][grund] = true
	beschwerden[grund] = beschwerden.get(grund, 0.0) + 1.0


const BLASEN_MAX := 3 # so viele Gäste zeigen höchstens gleichzeitig, was ihnen fehlt


func _gaeste_bewegen(delta: float) -> void:
	var bleiben: Array = []
	var tempo: float = spiel.tempo_faktor() if spiel else 1.0
	var blasen := 0
	for gast in gaeste:
		if gast.get("zeig_an", 0.0) > 0.0:
			blasen += 1
	for gast in gaeste:
		if gast.get("jeep", false):
			if _jeep_bewegen(gast, delta):
				bleiben.append(gast)
			else:
				zufriedenheit = lerpf(zufriedenheit, gast["laune"] * 100.0, 0.1)
				for k in beschwerden:
					beschwerden[k] *= 0.97
			continue
		gast["rest"] -= delta
		if gast["rest"] <= 0.0 and not gast["geht"]:
			gast["geht"] = true
		# Bedürfnisse wachsen (nicht beim Zoo-Prüfer, der ist beschäftigt)
		var zeigt := ""
		var service := 0.75 if Skills.hat("service") else 1.0
		for k in ([] if gast.get("pruefer", false) else BEDARF_TEMPO.keys()):
			gast[k] = min(1.0, gast[k] + BEDARF_TEMPO[k] * delta * tempo * service)
			if gast[k] > 0.85:
				zeigt = BEDARF_BILD[k]
				if gast[k] >= 1.0:
					gast["laune"] -= 0.025 * delta
					_beschweren(gast, k)
		gast["will_pause"] = max(0.0, gast["will_pause"] - delta)
		if gast["laune"] < 0.2:
			zeigt = "traurig"
			if not gast["geht"]:
				gast["geht"] = true # verlässt den Zoo verärgert
		gast["laune"] = clampf(gast["laune"], 0.0, 1.0)
		if gast["nutzt"] > 0.0:
			# Isst, sitzt auf der Bank oder ist auf dem Klo
			gast["nutzt"] -= delta
			gast["zeigt"] = ""
			bleiben.append(gast)
			continue
		gast["zeigt"] = zeigt
		# Nur ab und zu ploppt bei einzelnen Gästen eine Blase auf
		gast["zeig_an"] = maxf(0.0, gast.get("zeig_an", 0.0) - delta)
		gast["zeig_pause"] = maxf(0.0, gast.get("zeig_pause", randf_range(5.0, 20.0)) - delta)
		if zeigt != "" and gast["zeig_an"] <= 0.0 and gast["zeig_pause"] <= 0.0 and blasen < BLASEN_MAX and randf() < delta * 0.2:
			gast["zeig_an"] = 2.5
			gast["zeig_pause"] = randf_range(20.0, 40.0)
			blasen += 1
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
				_gast_auf_kachel(gast)
				var ziel = _naechstes_ziel(gast)
				if ziel == null:
					weg_ok = false
				else:
					gast["nach"] = ziel
					var g := _gehege_mit_tieren_neben(gast["von"])
					if not gast["geht"] and gast["nutzt"] <= 0.0 and randf() < 0.12 and g >= 0:
						gast["staunen"] = randf_range(1.5, 3.0)
						var gl := glueck(g)
						if kranke_im_gehege(g) > 0:
							gast["blase"] = "traurig"
							gast["laune"] -= 0.05
							_beschweren(gast, "krank")
						elif gl < 40:
							gast["blase"] = "traurig"
							gast["laune"] -= 0.06
							_beschweren(gast, "traurig")
						else:
							gast["blase"] = ["!", "herz", "herz", "stern"][randi() % 4]
							gast["laune"] += 0.04 + 0.06 * gl / 100.0
		if weg_ok:
			bleiben.append(gast)
		else:
			# Gast geht: Wie zufrieden war er?
			if gast.get("pruefer", false):
				continue
			zufriedenheit = lerpf(zufriedenheit, gast["laune"] * 100.0, 0.06)
			for k in beschwerden:
				beschwerden[k] *= 0.97
	gaeste = bleiben


## Ein Gast ist auf einer neuen Wegkachel angekommen: Müll, Deko, Stände, Personal.
func _gast_auf_kachel(gast: Dictionary) -> void:
	var p: Vector2i = gast["von"]
	# Müll auf dem Weg ärgert, Deko freut
	var m: int = muell.get(p, 0)
	if m > 0:
		gast["laune"] -= 0.004 * m
		if m >= 3:
			_beschweren(gast, "muell")
	var d := feld_wert("deko", p)
	if d >= 0 and d <= 1:
		gast["laune"] += 0.01
	# Kinder toben auf dem Spielplatz
	if gast["kind"]:
		var sp := feld_wert("spielplatz", p)
		if sp >= 0 and sp <= 1:
			gast["laune"] += 0.05
			if randf() < 0.3:
				gast["staunen"] = 1.2
				gast["blase"] = "herz"
	for f in personal:
		if f["typ"] == "fuehrer" and absi(f["von"].x - p.x) + absi(f["von"].y - p.y) <= 2:
			gast["laune"] += 0.03
			if randf() < 0.15:
				gast["staunen"] = 1.2
				gast["blase"] = "stern"
	# Müll wegwerfen: in den Mülleimer oder (wenn keiner da ist) auf den Weg
	var eimer := feld_wert("muelleimer", p)
	if gast["muell"]:
		if eimer >= 0 and eimer <= 2:
			gast["muell"] = false
		elif randf() < 0.3:
			muell[p] = min(3, muell.get(p, 0) + 1)
			gast["muell"] = false
	elif randf() < 0.003 and (eimer < 0 or eimer > 3):
		muell[p] = min(3, muell.get(p, 0) + 1)
	gast["laune"] = clampf(gast["laune"], 0.0, 1.0)
	if gast["geht"]:
		return
	# Souvenirs: Gute Laune macht Lust auf ein Andenken
	if not gast["merch"] and feld_wert("merch", p) == 0 and gast["laune"] > 0.55:
		gast["merch"] = true
		if spiel and randf() < spiel.kauf_chance("merch"):
			_kaufen(gast, "merch", p)
			gast["nutzt"] = 1.2
			gast["nutzt_art"] = "merch"
			return
	# Kleine Stände: im Vorbeigehen ein Eis, ein Getränk, Popcorn oder einen Ballon kaufen
	if spiel and gast["will"] == "":
		var gekauft: Dictionary = gast.get("gekauft", {})
		for art in IMPULS_STAENDE:
			if gekauft.has(art) or feld_wert(art, p) != 0:
				continue
			gekauft[art] = true
			gast["gekauft"] = gekauft
			var chance := clampf(0.2 + 0.5 * gast["laune"], 0.0, 0.7) * clampf(1.4 - 0.45 * spiel.preis_verhaeltnis("essen"), 0.05, 1.0)
			if art == "eiswagen":
				chance *= {"sonne": 1.4, "regen": 0.3, "gewitter": 0.2}.get(spiel.wetter, 0.8)
			elif art == "ballon":
				chance *= 1.6 if gast["kind"] else 0.5
			if randf() < chance:
				_impuls_kaufen(gast, art, p)
				return
	# Ist ein Wunsch erfüllbar? Dann dorthin gehen
	if gast["will"] == "" and gast["will_pause"] <= 0.0:
		var bester := ""
		for k in BEDARF_TEMPO:
			if gast[k] > 0.6 and feld_wert(BEDARF_ZIEL[k], p) >= 0 and (bester == "" or gast[k] > gast[bester]):
				bester = k
		if bester != "":
			gast["will"] = BEDARF_ZIEL[bester]
	if gast["will"] != "" and feld_wert(gast["will"], p) == 0:
		var art: String = gast["will"]
		gast["will"] = ""
		gast["nutzt_art"] = art
		match art:
			"essen":
				if spiel and _stand_an("restaurant", p) >= 0 and _stand_an("essen", p) < 0 and randf() < spiel.kauf_chance("essen"):
					_restaurant_kaufen(gast, p)
				elif spiel and randf() < spiel.kauf_chance("essen"):
					_kaufen(gast, "essen", p)
					gast["hunger"] = 0.0
					gast["nutzt"] = 2.0
					gast["muell"] = randf() < 0.6
					if gast["extra"] == "" and randf() < 0.5:
						gast["extra"] = "eis"
				else:
					gast["will_pause"] = 12.0
					if spiel.preis_verhaeltnis("essen") > 1.1:
						gast["laune"] -= 0.06
						gast["staunen"] = 1.2
						gast["blase"] = "teuer"
						_beschweren(gast, "teuer")
			"toilette":
				gast["klo"] = 0.0
				gast["nutzt"] = 2.5
				gast["nutzt_art"] = "toilette"
				gast["laune"] += 0.03
			"bank":
				gast["muede"] = 0.0
				gast["nutzt"] = 4.0
				gast["nutzt_art"] = "bank"
				gast["laune"] += 0.03


func _impuls_kaufen(gast: Dictionary, art: String, p: Vector2i) -> void:
	var preis: int = spiel.impuls_preis(art)
	if Skills.hat("marktforschung"):
		preis = roundi(preis * 1.25)
	spiel.gast_zahlt(preis, TierDaten.bau_daten(art).get("konto", "imbiss"))
	gast["laune"] += 0.04
	gast["nutzt"] = 1.0
	gast["nutzt_art"] = art
	if art == "eiswagen" and gast["extra"] == "":
		gast["extra"] = "eis"
	elif art == "ballon":
		gast["extra"] = "ballon"
	elif art in ["popcorn", "getraenke"]:
		gast["hunger"] = maxf(0.0, gast["hunger"] - 0.25)
		gast["muell"] = gast["muell"] or randf() < 0.5
	_stand_verdient(_stand_an(art, p), preis)


func _restaurant_kaufen(gast: Dictionary, p: Vector2i) -> void:
	var preis: int = spiel.preis("essen") * 2
	if Skills.hat("marktforschung"):
		preis = roundi(preis * 1.25)
	spiel.gast_zahlt(preis, "imbiss")
	gast["hunger"] = 0.0
	gast["nutzt"] = 4.0
	gast["laune"] += 0.15
	gast["staunen"] = 1.2
	gast["blase"] = "herz"
	_stand_verdient(_stand_an("restaurant", p), preis)


func _stand_verdient(nummer: int, preis: int) -> void:
	if nummer < 0:
		return
	staende[nummer]["verdient"] += preis
	if _muenz_pause.get(nummer, 0.0) <= 0.0:
		_muenz_pause[nummer] = 1.0
		var r: Rect2i = staende[nummer]["rect"]
		effekt_muenze((Vector2(r.position) + Vector2(r.size.x / 2.0, 0.2)) * KACHEL, "+%d $" % preis)


func _kaufen(gast: Dictionary, art: String, p: Vector2i) -> void:
	var preis: int = spiel.preis(art)
	if Skills.hat("marktforschung"):
		preis = roundi(preis * 1.25) # Marktforschung: die Stände verkaufen geschickter
	spiel.gast_zahlt(preis, "imbiss" if art == "essen" else "souvenir")
	gast["laune"] += 0.05
	var nummer := _stand_an(art, p)
	if nummer >= 0:
		staende[nummer]["verdient"] += preis
		if _muenz_pause.get(nummer, 0.0) <= 0.0:
			_muenz_pause[nummer] = 1.0
			var r: Rect2i = staende[nummer]["rect"]
			effekt_muenze((Vector2(r.position) + Vector2(r.size.x / 2.0, 0.2)) * KACHEL, "+%d $" % preis)


# ---------------------------------------------------------------- Personal

const PERSONAL := {
	"pfleger": {"name": "Tierpfleger", "lohn": 350, "hemd": Color(0.25, 0.5, 0.25), "hose": Color(0.6, 0.5, 0.32),
		"text": "Füttert hungrige Tiere und mistet die Gehege aus. Das Futter bezahlst du weiter selbst."},
	"wartung": {"name": "Wartungsarbeiter", "lohn": 220, "hemd": Color(0.95, 0.55, 0.15), "hose": Color(0.25, 0.3, 0.45),
		"text": "Sammelt den Müll auf den Wegen ein."},
	"fuehrer": {"name": "Zooführer", "lohn": 420, "hemd": Color(0.2, 0.4, 0.8), "hose": Color(0.22, 0.22, 0.28),
		"text": "Erzählt Gästen spannende Dinge über die Tiere. Gäste in der Nähe bekommen gute Laune."},
	"tierarzt": {"name": "Tierarzt", "lohn": 500, "hemd": Color(0.95, 0.95, 0.97), "hose": Color(0.35, 0.55, 0.75),
		"text": "Heilt kranke Tiere ganz von allein. Gibt es ab Zoo-Level 3."},
}
const PERSONAL_TEMPO := 1.6


func anzahl_personal(typ: String) -> int:
	var n := 0
	for f in personal:
		if f["typ"] == typ:
			n += 1
	return n


func personal_einstellen(typ: String) -> bool:
	if kachel(eingang) != WEG:
		return false
	var d: Dictionary = PERSONAL[typ]
	var haut := [Color(1.0, 0.86, 0.72), Color(0.93, 0.74, 0.58), Color(0.76, 0.55, 0.38), Color(0.5, 0.34, 0.22)]
	var haare := [Color(0.2, 0.13, 0.08), Color(0.45, 0.28, 0.12), Color(0.95, 0.8, 0.4), Color(0.75, 0.3, 0.12)]
	personal.append({"typ": typ, "von": eingang, "nach": eingang, "t": 1.0, "vorher": eingang + aussen_richtung(eingang),
		"pfad": [], "auftrag": -1, "muell_ziel": Vector2i(-1, -1), "arbeit": 0.0, "reparatur": -1,
		"farbe": d["hemd"], "hose": d["hose"], "haut": haut[randi() % haut.size()], "haare": haare[randi() % haare.size()],
		"kind": false, "extra": "hut" if typ == "pfleger" else "", "ballon": Color.WHITE, "staunen": 0.0, "blase": "",
		"zeigt": "", "schritt": randf() * 10.0, "versatz": Vector2(randf_range(-10, 10), randf_range(-10, 10)), "nutzt": 0.0})
	return true


func personal_entlassen(typ: String) -> bool:
	for i in range(personal.size() - 1, -1, -1):
		if personal[i]["typ"] == typ:
			personal.remove_at(i)
			return true
	return false


func _personal_bewegen(delta: float) -> void:
	for f in personal:
		if kachel(f["von"]) != WEG:
			# Der Weg wurde abgerissen: zurück zum Eingang
			f["von"] = eingang
			f["nach"] = eingang
			f["t"] = 1.0
			f["pfad"] = []
		if f["arbeit"] > 0.0:
			f["arbeit"] -= delta
			if f["arbeit"] <= 0.0:
				_arbeit_fertig(f)
			continue
		f["t"] += delta * (PERSONAL_TEMPO if f["typ"] != "fuehrer" else 1.0)
		f["schritt"] += delta * 6.5
		if f["t"] < 1.0:
			continue
		f["t"] = 0.0
		if f["nach"] != f["von"]:
			f["vorher"] = f["von"]
		f["von"] = f["nach"]
		var pfad: Array = f["pfad"]
		if not pfad.is_empty():
			var n: Vector2i = pfad.pop_front()
			if kachel(n) == WEG:
				f["nach"] = n
				continue
			pfad.clear()
		# Am Ziel angekommen?
		if f["auftrag"] >= 0 and gehege.has(f["auftrag"]):
			f["arbeit"] = 3.0
			continue
		if f.get("reparatur", -1) >= 0:
			if staende.has(f["reparatur"]) and staende[f["reparatur"]].get("kaputt", false):
				f["arbeit"] = 4.0
				continue
			f["reparatur"] = -1
		if f["muell_ziel"] != Vector2i(-1, -1):
			if muell.has(f["muell_ziel"]) and f["von"] == f["muell_ziel"]:
				f["arbeit"] = 1.2
				continue
			f["muell_ziel"] = Vector2i(-1, -1)
		_neue_arbeit(f)
		if f["pfad"].is_empty():
			# Nichts zu tun: ein Stück spazieren gehen
			var moeglich: Array = []
			for n in _nachbarn(f["von"]):
				if kachel(n) == WEG and n != f["vorher"]:
					moeglich.append(n)
			if moeglich.is_empty() and kachel(f["vorher"]) == WEG:
				moeglich.append(f["vorher"])
			if not moeglich.is_empty():
				f["nach"] = moeglich[randi() % moeglich.size()]
		else:
			f["nach"] = f["pfad"].pop_front()


func _neue_arbeit(f: Dictionary) -> void:
	f["auftrag"] = -1
	match f["typ"]:
		"pfleger":
			var vergeben := {}
			for anderer in personal:
				if anderer != f and anderer["typ"] == "pfleger" and anderer["auftrag"] >= 0:
					vergeben[anderer["auftrag"]] = true
			var bester := -1
			var not_wert := 0.0
			for nummer in gehege:
				var g: Dictionary = gehege[nummer]
				if g["tiere"].is_empty() or vergeben.has(nummer):
					continue
				var not_jetzt: float = max(0.55 - float(g["futter"]), 0.0) * 2.0 + max(float(g["mist"]) - 0.25, 0.0)
				if not_jetzt > not_wert:
					var ziele := wege_am_gehege(nummer)
					if ziele.has(f["von"]) or not pfad_zu(f["von"], ziele).is_empty():
						not_wert = not_jetzt
						bester = nummer
			if bester >= 0:
				f["auftrag"] = bester
				f["pfad"] = pfad_zu(f["von"], wege_am_gehege(bester))
		"tierarzt":
			var vergeben := {}
			for anderer in personal:
				if anderer != f and anderer["typ"] == "tierarzt" and anderer["auftrag"] >= 0:
					vergeben[anderer["auftrag"]] = true
			for nummer in gehege:
				if kranke_im_gehege(nummer) > 0 and not vergeben.has(nummer):
					var ziele := wege_am_gehege(nummer)
					if ziele.has(f["von"]):
						f["auftrag"] = nummer
						f["arbeit"] = 3.0
						return
					var pfad := pfad_zu(f["von"], ziele)
					if not pfad.is_empty():
						f["auftrag"] = nummer
						f["pfad"] = pfad
						return
		"wartung":
			f["reparatur"] = -1
			var vergeben := {}
			var repariert := {}
			for anderer in personal:
				if anderer != f and anderer["typ"] == "wartung":
					vergeben[anderer["muell_ziel"]] = true
					repariert[anderer.get("reparatur", -1)] = true
			# Kaputte Stände zuerst reparieren
			for nummer in staende:
				if staende[nummer].get("kaputt", false) and not repariert.has(nummer):
					var ziele := wege_am_rect(staende[nummer]["rect"])
					if ziele.has(f["von"]):
						f["reparatur"] = nummer
						f["arbeit"] = 4.0
						return
					var pfad := pfad_zu(f["von"], ziele)
					if not pfad.is_empty():
						f["reparatur"] = nummer
						f["pfad"] = pfad
						return
			var ziele: Array = []
			for q in muell:
				if not vergeben.has(q) and kachel(q) == WEG:
					ziele.append(q)
			if ziele.has(f["von"]):
				f["muell_ziel"] = f["von"]
				f["arbeit"] = 1.2
				return
			var pfad := pfad_zu(f["von"], ziele)
			if not pfad.is_empty():
				f["muell_ziel"] = pfad.back()
				f["pfad"] = pfad


func _arbeit_fertig(f: Dictionary) -> void:
	match f["typ"]:
		"pfleger":
			var nummer: int = f["auftrag"]
			f["auftrag"] = -1
			if not gehege.has(nummer):
				return
			var g: Dictionary = gehege[nummer]
			if float(g["futter"]) < 0.9 and spiel:
				if spiel.pfleger_fuettert(self, nummer):
					fuettern(nummer)
			g["mist"] = 0.0
			if not g["tiere"].is_empty():
				effekt_herz(g["tiere"][0]["pos"] + Vector2(0, -30))
		"tierarzt":
			var nummer: int = f["auftrag"]
			f["auftrag"] = -1
			if gehege.has(nummer) and kranke_im_gehege(nummer) > 0:
				heilen(nummer)
				if spiel:
					spiel.ui.meldung("Dein Tierarzt hat die kranken Tiere geheilt.", 3.0)
		"wartung":
			if f.get("reparatur", -1) >= 0:
				if staende.has(f["reparatur"]):
					stand_reparieren(f["reparatur"])
				f["reparatur"] = -1
				return
			muell.erase(f["muell_ziel"])
			f["muell_ziel"] = Vector2i(-1, -1)


# ---------------------------------------------------------------- Überraschungen

var ausbrecher: Array = [] # ausgebüxte Tiere: das Tier selbst, dazu "aus_gehege", "aus_zeit" und "aus_kachel"
const STURM_ZIELE := ["essen", "merch", "toilette", "bank", "muelleimer", "blumen", "brunnen", "statue",
	"eiswagen", "getraenke", "popcorn", "ballon", "spielplatz", "blumenbogen", "pavillon"]
## Kleine Stände, an denen Gäste im Vorbeigehen kaufen
const IMPULS_STAENDE := ["eiswagen", "getraenke", "popcorn", "ballon"]


func kranke_im_gehege(nummer: int) -> int:
	var n := 0
	for t in gehege[nummer]["tiere"]:
		if t.get("krank", false):
			n += 1
	return n


## Ein Tier im Gehege wird krank. Gibt die Tierart zurück (oder "", wenn keins krank werden kann).
func krank_machen(nummer: int) -> String:
	var moeglich: Array = []
	for t in gehege[nummer]["tiere"]:
		if t["phase"] == "" and not t.get("krank", false):
			moeglich.append(t)
	if moeglich.is_empty():
		return ""
	var t: Dictionary = moeglich[randi() % moeglich.size()]
	t["krank"] = true
	return t["art"]


func heilen(nummer: int) -> void:
	for t in gehege[nummer]["tiere"]:
		if t.get("krank", false):
			t.erase("krank")
			effekt_herz(t["pos"] + Vector2(0, -30))


## Ein Tier büxt aus dem Gehege aus und läuft auf den Wegen herum.
func ausbrechen(nummer: int) -> String:
	var wege := wege_am_gehege(nummer)
	if wege.is_empty():
		return ""
	var moeglich: Array = []
	for t in gehege[nummer]["tiere"]:
		if t["phase"] == "":
			moeglich.append(t)
	if moeglich.is_empty():
		return ""
	var t: Dictionary = moeglich[randi() % moeglich.size()]
	gehege[nummer]["tiere"].erase(t)
	var start: Vector2i = wege[randi() % wege.size()]
	t["pos"] = mitte_von(start)
	t["ziel"] = t["pos"]
	t["warte"] = 0.0
	t["aktion"] = ""
	t["dort"] = false
	t["aus_gehege"] = nummer
	t["aus_zeit"] = 0.0
	t["aus_kachel"] = start
	ausbrecher.append(t)
	return t["art"]


func _ausbrecher_bewegen(delta: float) -> void:
	for i in range(ausbrecher.size() - 1, -1, -1):
		var t: Dictionary = ausbrecher[i]
		t["aus_zeit"] += delta
		var pos: Vector2 = t["pos"]
		if pos.distance_to(t["ziel"]) < 2.0:
			var moeglich: Array = []
			for n in _nachbarn(t["aus_kachel"]):
				if kachel(n) == WEG:
					moeglich.append(n)
			if not moeglich.is_empty():
				var n: Vector2i = moeglich[randi() % moeglich.size()]
				t["aus_kachel"] = n
				t["ziel"] = mitte_von(n) + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		t["links"] = bild(t["ziel"]).x < bild(pos).x
		t["pos"] = pos.move_toward(t["ziel"], 45.0 * delta)
		# Gäste in der Nähe erschrecken sich
		var hier: Vector2i = t["aus_kachel"]
		for gast in gaeste:
			var g: Vector2i = gast["von"]
			if absi(g.x - hier.x) + absi(g.y - hier.y) <= 1 and not gast.get("pruefer", false):
				if not gast["beklagt"].has("ausbruch"):
					gast["laune"] = maxf(0.0, gast["laune"] - 0.12)
					_beschweren(gast, "ausbruch")
					gast["blase"] = "!"
					gast["staunen"] = 0.8
		# Tierpfleger fangen es nach einer Weile ein, sonst geht es irgendwann von allein zurück
		var pfleger := anzahl_personal("pfleger") > 0
		if (pfleger and t["aus_zeit"] > 40.0) or t["aus_zeit"] > 120.0:
			var name: String = TierDaten.TIERE[TierDaten.basis(t["art"])]["name"]
			einfangen(i)
			if spiel:
				if pfleger:
					spiel.ui.meldung("Dein Tierpfleger hat %s wieder eingefangen." % name, 3.5)
				else:
					zufriedenheit = maxf(0.0, zufriedenheit - 8.0)
					spiel.ui.meldung("%s ist von allein zurück ins Gehege gelaufen.\nDie Gäste haben sich aber sehr erschreckt." % name, 4.5)


## Welches ausgebüxte Tier liegt an diesem Punkt (Bild-Koordinaten)? -1 = keins.
func ausbrecher_bei(p: Vector2) -> int:
	for i in ausbrecher.size():
		var mitte := bild(ausbrecher[i]["pos"]) + Vector2(0, -12)
		if mitte.distance_to(p) < 48.0:
			return i
	return -1


## Bringt ein ausgebüxtes Tier zurück. Gibt false zurück, wenn es in die Kiste musste.
func einfangen(i: int) -> bool:
	var t: Dictionary = ausbrecher[i]
	ausbrecher.remove_at(i)
	var nummer: int = t["aus_gehege"]
	for k in ["aus_gehege", "aus_zeit", "aus_kachel"]:
		t.erase(k)
	if gehege.has(nummer):
		var liste: Array = gehege[nummer]["tiere"]
		if liste.is_empty() or TierDaten.basis(liste[0]["art"]) == TierDaten.basis(t["art"]):
			t["pos"] = _zufallspunkt_fuer(nummer, t["art"])
			t["ziel"] = t["pos"]
			liste.append(t)
			effekt_herz(t["pos"] + Vector2(0, -30))
			return true
	if spiel:
		spiel.kiste.append(t["art"])
	return false


## Ein Sturm macht einen Stand oder eine Deko kaputt und weht Müll auf die Wege.
func sturm_schaden() -> String:
	var moeglich: Array = []
	for nummer in staende:
		if staende[nummer]["art"] in STURM_ZIELE and not staende[nummer].get("kaputt", false):
			moeglich.append(nummer)
	var wege: Array = []
	for i in kacheln.size():
		if kacheln[i] == WEG:
			wege.append(i)
	for k in mini(6, wege.size()):
		var w: int = wege[randi() % wege.size()]
		var q := Vector2i(w % BREITE, w / BREITE)
		muell[q] = mini(3, muell.get(q, 0) + 1)
	if moeglich.is_empty():
		return ""
	var nummer: int = moeglich[randi() % moeglich.size()]
	staende[nummer]["kaputt"] = true
	_felder_alt = true
	return TierDaten.bau_daten(staende[nummer]["art"])["name"]


func stand_reparieren(nummer: int) -> void:
	staende[nummer].erase("kaputt")
	_felder_alt = true
	effekt_staub(staende[nummer]["rect"])


func kaputte_staende() -> int:
	var n := 0
	for nummer in staende:
		if staende[nummer].get("kaputt", false):
			n += 1
	return n


# ---------------------------------------------------------------- Zoo-Prüfer

## Der Zoo-Prüfer läuft wie ein Gast durch den Zoo, mit Klemmbrett und Hut.
func pruefer_kommt(dauer: float) -> bool:
	if kachel(eingang) != WEG:
		return false
	pruefer_geht()
	gaeste.append({
		"von": eingang, "nach": eingang, "t": 1.0, "vorher": eingang + aussen_richtung(eingang),
		"rest": dauer, "geht": false, "farbe": Color(0.25, 0.27, 0.35),
		"hunger": 0.0, "klo": 0.0, "muede": 0.0,
		"laune": 0.7, "will": "", "will_pause": 9999.0, "nutzt": 0.0, "nutzt_art": "",
		"zeigt": "", "merch": true, "muell": false, "beklagt": {},
		"versatz": Vector2.ZERO, "haut": Color(0.93, 0.74, 0.58), "haare": Color(0.35, 0.3, 0.28), "hose": Color(0.18, 0.18, 0.22),
		"kind": false, "extra": "hut", "ballon": Color.WHITE, "staunen": 0.0, "blase": "", "schritt": 0.0, "pruefer": true,
	})
	return true


func pruefer_geht() -> void:
	for i in range(gaeste.size() - 1, -1, -1):
		if gaeste[i].get("pruefer", false):
			gaeste.remove_at(i)


# ---------------------------------------------------------------- Laternen & Licht

## Laternen stehen an erreichbaren Wegen, an der Seite zur Wiese hin.
func _laternen_setzen() -> void:
	_laternen.clear()
	if distanz.size() != BREITE * HOEHE or safari:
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
			"kleintierhaus", "gewaechshaus":
				liste.append([m, 200.0, Color(1.0, 0.85, 0.5)])
			"essen", "merch", "restaurant", "eiswagen", "getraenke", "popcorn", "ballon", "pavillon":
				liste.append([m, 120.0, Color(1.0, 0.7, 0.35)])
			"brunnen":
				liste.append([m, 90.0, Color(0.5, 0.8, 1.0)])
	return liste



# ---------------------------------------------------------------- Zeichnen

const TIER_GROESSE := 1.55 # Tiere und Gäste sind in der schrägen Ansicht etwas größer
const ZAUN_HOEHE := 26.0


var _sicht := Rect2() # der Teil der Welt, der gerade auf dem Bildschirm ist (in Bild-Koordinaten)


## Ist der Punkt (Welt-Koordinaten) auf dem Bildschirm? "rand" = so viel darf er drüber hinausragen.
func _sichtbar(g: Vector2, rand := 140.0) -> bool:
	return _sicht.grow(rand).has_point(bild(g))


## Ist ein Kachel-Rechteck (Gehege, Stand) ganz oder teilweise auf dem Bildschirm?
func _rect_sichtbar(r: Rect2i, rand := 80.0) -> bool:
	var a := Vector2(r.position) * KACHEL
	var e := Vector2(r.end) * KACHEL
	var oben := bild(a)
	var unten := bild(e)
	var links := bild(Vector2(a.x, e.y))
	var rechts := bild(Vector2(e.x, a.y))
	var umriss := Rect2(Vector2(links.x, oben.y), Vector2(rechts.x - links.x, unten.y - oben.y))
	return _sicht.grow(rand).intersects(umriss)


func _draw() -> void:
	var karte: Dictionary = TierDaten.KARTEN[biom]
	var zeit := Time.get_ticks_msec() / 1000.0
	# Nur malen, was man auch sieht
	var zu_bild := get_canvas_transform() * get_global_transform()
	_sicht = zu_bild.affine_inverse() * get_viewport_rect()
	if _sicht.size.x <= 0.0 or not is_visible_in_tree():
		_sicht = Rect2(-100000, -100000, 200000, 200000)
	# 1. Alles, was flach auf dem Boden liegt (wird schräg gedreht)
	draw_set_transform_matrix(Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), Vector2.ZERO))
	for nummer in gehege:
		if _rect_sichtbar(gehege[nummer]["rect"]):
			_zeichne_gehege_boden(nummer, zeit)
	for nummer in staende:
		if _rect_sichtbar(staende[nummer]["rect"]):
			_zeichne_stand_boden(nummer)
	_zeichne_muell()
	_zeichne_flache_markierungen()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# 2. Alles Aufrechte, von hinten nach vorne
	var liste: Array = []
	for nummer in gehege:
		if _rect_sichtbar(gehege[nummer]["rect"], 160.0):
			_gehege_teile(nummer, liste, zeit)
	for nummer in staende:
		var r: Rect2i = staende[nummer]["rect"]
		if not _rect_sichtbar(r, 200.0):
			continue
		var n: int = nummer
		liste.append([tiefe((Vector2(r.position) + Vector2(r.size) * 0.5) * KACHEL), func(): _zeichne_stand(n, zeit)])
	for l in _laternen:
		var lp: Vector2 = l[0]
		if not _sichtbar(lp):
			continue
		liste.append([tiefe(lp), func(): _zeichne_laterne(bild(lp))])
	for p in baeume:
		var m := mitte_von(p)
		if not _sichtbar(m, 200.0):
			continue
		var g: float = baeume[p] * 1.35
		var bp: Vector2i = p
		liste.append([tiefe(m), func(): _zeichne_baum(bp, bild(m), g, karte, zeit)])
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
	# Ausgebüxte Tiere auf den Wegen
	for t in ausbrecher:
		var at: Dictionary = t
		liste.append([tiefe(at["pos"]), func():
			var ap := bild(at["pos"])
			_zeichne_tier_bewegt(at, ap, zeit)
			var bp := ap + Vector2(0, -58 + sin(zeit * 6.0) * 3.0)
			draw_circle(bp, 13, Color(0.9, 0.15, 0.1))
			draw_string(_schrift, bp + Vector2(-13, 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 26, 22, Color.WHITE)])
	# Frei laufende Tiere (Safari)
	for t in wildtiere:
		var wt: Dictionary = t
		if not _sichtbar(wt["pos"], 200.0):
			continue
		liste.append([tiefe(wt["pos"]), func(): _zeichne_wildtier(wt, zeit)])
	# Gäste
	for gast in gaeste:
		if gast["nutzt"] > 0.0 and gast["nutzt_art"] == "toilette":
			continue # ist gerade auf dem Klo
		var a := mitte_von(gast["von"])
		var b := mitte_von(gast["nach"])
		var gp: Vector2 = a.lerp(b, gast["t"]) + gast["versatz"]
		if not _sichtbar(gp, 120.0):
			continue
		var gd: Dictionary = gast
		var richtung := bild(b - a)
		if gast.get("jeep", false):
			liste.append([tiefe(gp), func(): _zeichne_jeep(gd, bild(gp), richtung)])
			continue
		liste.append([tiefe(gp), func(): _zeichne_gast(gd, bild(gp), richtung)])
	for f in personal:
		var fa := mitte_von(f["von"])
		var fb := mitte_von(f["nach"])
		var fp: Vector2 = fa.lerp(fb, f["t"]) + f["versatz"]
		if not _sichtbar(fp, 120.0):
			continue
		var fd: Dictionary = f
		var fr := bild(fb - fa) if f["arbeit"] <= 0.0 else Vector2.ZERO
		liste.append([tiefe(fp), func(): _zeichne_personal(fd, bild(fp), fr)])
	liste.sort_custom(func(x, y): return x[0] < y[0])
	for eintrag in liste:
		eintrag[1].call()
	# 3. Schilder, Markierungen und Effekte liegen obenauf
	for nummer in gehege:
		if _rect_sichtbar(gehege[nummer]["rect"], 160.0):
			_zeichne_gehege_schild(nummer)
	for nummer in staende:
		if _rect_sichtbar(staende[nummer]["rect"], 160.0):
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
	if not entwurf.is_empty():
		var farbe := Color(0.2, 1.0, 0.3, 0.38) if entwurf_fehler == "" else Color(1.0, 0.75, 0.2, 0.38)
		for q in entwurf:
			draw_rect(Rect2(Vector2(q) * KACHEL, Vector2(KACHEL, KACHEL)), farbe)
			draw_rect(Rect2(Vector2(q) * KACHEL, Vector2(KACHEL, KACHEL)), Color(1, 1, 1, 0.25), false, 1.5)
		_zeichne_umriss(kanten_von(entwurf), Color(farbe.r, farbe.g, farbe.b, 0.95), 5.0)
	if vorschau_an:
		var farbe := Color(0.2, 1.0, 0.3, 0.35) if vorschau_ok else Color(1.0, 0.2, 0.2, 0.35)
		var vr := Rect2(Vector2(vorschau_rect.position) * KACHEL, Vector2(vorschau_rect.size) * KACHEL)
		draw_rect(vr, farbe)
		draw_rect(vr, farbe * Color(1, 1, 1, 2.5), false, 5.0)
	var ist_gehege: bool = auswahl.get("typ", "") == "gehege" and gehege.has(auswahl.get("id", -1))
	if not auswahl.is_empty():
		var puls := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 150.0)
		if ist_gehege:
			_zeichne_umriss(gehege[auswahl["id"]]["kanten"], Color(1.0, 0.85, 0.2, puls), 7.0)
		else:
			var ar := objekt_rect(auswahl)
			var apr := Rect2(Vector2(ar.position) * KACHEL, Vector2(ar.size) * KACHEL).grow(4)
			draw_rect(apr, Color(1.0, 0.85, 0.2, puls), false, 7.0)
	if zieh_an:
		var farbe := Color(0.2, 1.0, 0.3, 0.4) if zieh_ok else Color(1.0, 0.2, 0.2, 0.4)
		if ist_gehege:
			var versatz := Vector2(zieh_rect.position - gehege[auswahl["id"]]["rect"].position)
			for q in gehege_felder(auswahl["id"]):
				draw_rect(Rect2((Vector2(q) + versatz) * KACHEL, Vector2(KACHEL, KACHEL)), farbe)
		else:
			var zr := Rect2(Vector2(zieh_rect.position) * KACHEL, Vector2(zieh_rect.size) * KACHEL)
			draw_rect(zr, farbe)
			draw_rect(zr, farbe * Color(1, 1, 1, 2.2), false, 5.0)
	if markiere_gehege:
		for nummer in gehege:
			var frei := freie_plaetze(nummer) > 0 and (markiere_art == "" or passt_ins_gehege(nummer, markiere_art))
			var f := Color(0.3, 1.0, 0.3, 0.9) if frei else Color(1, 0.3, 0.3, 0.9)
			_zeichne_umriss(gehege[nummer]["kanten"], f, 6.0)
	if gestalten_gehege >= 0 and gehege.has(gestalten_gehege):
		var puls := 0.5 + 0.3 * sin(Time.get_ticks_msec() / 200.0)
		for i in teil_kacheln(gestalten_gehege):
			var k := kachel_im_gehege(gestalten_gehege, i)
			draw_rect(Rect2(Vector2(k) * KACHEL, Vector2(KACHEL, KACHEL)), Color(1, 1, 1, 0.25 * puls), false, 1.5)
		_zeichne_umriss(gehege[gestalten_gehege]["kanten"], Color(1.0, 0.85, 0.2, puls + 0.2), 6.0)


## Umriss aus Kanten [von, nach] in Kacheln (flach gezeichnet).
func _zeichne_umriss(kanten: Array, farbe: Color, breite: float) -> void:
	for kante in kanten:
		draw_line(kante[0] * KACHEL, kante[1] * KACHEL, farbe, breite)


## Kanten um eine Menge von Feldern (für den Entwurf beim Malen)
static func kanten_von(felder: Dictionary) -> Array:
	var kanten: Array = []
	for q in felder:
		var p := Vector2(q)
		if not felder.has(q + Vector2i.UP):
			kanten.append([p, p + Vector2(1, 0)])
		if not felder.has(q + Vector2i.DOWN):
			kanten.append([p + Vector2(0, 1), p + Vector2(1, 1)])
		if not felder.has(q + Vector2i.LEFT):
			kanten.append([p, p + Vector2(0, 1)])
		if not felder.has(q + Vector2i.RIGHT):
			kanten.append([p + Vector2(1, 0), p + Vector2(1, 1)])
	return kanten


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
		if not _sichtbar(m, 120.0):
			continue
		var g := 0.9 + Landschaft.h(i, 7, 8) * 0.4
		var schnee := biom == 2
		liste.append([tiefe(m), func():
			var t := BildSpeicher.hole("hecke|%d" % biom, Vector2i(220, 180), Vector2(110, 120), 2.0,
				func(z: CanvasItem): _zeichne_hecke(z, Vector2.ZERO, 1.0, krone, krone2, schnee), true, true)
			if t.is_empty():
				_zeichne_hecke(self, bild(m), g, krone, krone2, schnee)
			else:
				BildSpeicher.zeichne(self, t, bild(m), g)])


static func _zeichne_hecke(z: CanvasItem, f: Vector2, g: float, krone: Color, krone2: Color, schnee: bool) -> void:
	Landschaft._ellipse(z, f + Vector2(4, 4) * g, Vector2(40, 16) * g, Color(0, 0, 0, 0.2))
	z.draw_circle(f + Vector2(-16, -14) * g, 22 * g, krone.darkened(0.08))
	z.draw_circle(f + Vector2(16, -14) * g, 22 * g, krone.darkened(0.08))
	z.draw_circle(f + Vector2(0, -26) * g, 24 * g, krone)
	z.draw_circle(f + Vector2(-8, -34) * g, 12 * g, Color(1, 1, 1) if schnee else krone2)
	z.draw_circle(f + Vector2(12, -24) * g, 9 * g, Color(1, 1, 1, 0.9) if schnee else krone2)


## Ein Baum aus dem fertigen Bild; er wiegt sich leicht im Wind.
func _zeichne_baum(p: Vector2i, m: Vector2, g: float, karte: Dictionary, zeit: float) -> void:
	var art := Landschaft.baum_art(biom, p)
	var b := biom
	var t := BildSpeicher.hole("baum|%d|%d" % [biom, art], Vector2i(340, 360), Vector2(170, 310), 2.0,
		func(z: CanvasItem): Landschaft.zeichne_baum_art(z, b, karte, art, Vector2(0, -14), 1.0, 0.0, 0.0, 0.0), true, true)
	if t.is_empty():
		Landschaft.zeichne_baum(self, biom, karte, p, m - Vector2(0, 14 * g), g, zeit)
		return
	var wind := sin(zeit * 1.1 + p.x * 0.7 + p.y * 0.3)
	BildSpeicher.zeichne(self, t, m, g, false, -wind * 2.5 / 45.0)


# ---------------------------------------------------------------- Gehege

## Der Boden im Gehege: jede Kachel so, wie sie gestaltet wurde.
func _zeichne_gehege_boden(nummer: int, zeit: float) -> void:
	var d: Dictionary = gehege[nummer]
	var boden: Array = d["boden"]
	var n: int = d["rect"].size.x
	var hoch: int = d["rect"].size.y
	var form: Array = d["form"]
	for i in d["teile"]:
		var x: int = i % n
		var y: int = i / n
		var k := kachel_im_gehege(nummer, i)
		var typ: String = boden[i]
		var nachbar := [
			y > 0 and form[i - n] == 1 and boden[i - n] == typ, x < n - 1 and form[i + 1] == 1 and boden[i + 1] == typ,
			y < hoch - 1 and form[i + n] == 1 and boden[i + n] == typ, x > 0 and form[i - 1] == 1 and boden[i - 1] == typ]
		Gestaltung.zeichne_boden(self, typ, Rect2(Vector2(k) * KACHEL, Vector2(KACHEL, KACHEL)), k.x, k.y, nachbar, zeit)
	var r: Rect2i = d["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	# Weicher Schatten innen am hinteren Zaun (an jeder Kante oben oder links)
	for i in d["teile"]:
		var k := Vector2(kachel_im_gehege(nummer, i)) * KACHEL
		if i / n == 0 or form[i - n] == 0:
			draw_rect(Rect2(k, Vector2(KACHEL, 10)), Color(0, 0, 0, 0.12))
		if i % n == 0 or form[i - 1] == 0:
			draw_rect(Rect2(k, Vector2(10, KACHEL)), Color(0, 0, 0, 0.12))
		# Verschiedene Böden gehen rund ineinander über (Wasser hat sein eigenes Ufer)
		if boden[i] == "wasser":
			continue
		for schritt in [[1, i % n < n - 1, Vector2.RIGHT], [n, i / n < hoch - 1, Vector2.DOWN]]:
			var j: int = i + schritt[0]
			if schritt[1] and form[j] == 1 and boden[j] != boden[i] and boden[j] != "wasser":
				# Mal quillt der eine, mal der andere Boden über
				if boden[i] > boden[j]:
					Gestaltung.zeichne_uebergang(self, boden[i], k, KACHEL, schritt[2], nummer * 97 + i)
				else:
					Gestaltung.zeichne_uebergang(self, boden[j], k + schritt[2] * KACHEL, KACHEL, -schritt[2], nummer * 97 + i)
	# Mist: je schmutziger, desto mehr Häufchen
	var haufen := floori(float(d["mist"]) * 9.0 * d["teile"].size() / 16.0)
	for h in haufen:
		var teile: Array = d["teile"]
		var i: int = teile[int(Landschaft.h(nummer, h, 5) * teile.size()) % teile.size()]
		if d["objekte"].has(i) or d["boden"][i] == "wasser" or (d["brut"] and brut_kacheln(nummer).has(i)):
			continue
		var k := kachel_im_gehege(nummer, i)
		var m := (Vector2(k) + Vector2(0.25 + Landschaft.h(h, nummer, 6) * 0.5, 0.25 + Landschaft.h(nummer, h, 7) * 0.5)) * KACHEL
		draw_circle(m, 7.0, Color(0.36, 0.24, 0.12))
		draw_circle(m + Vector2(-2, -2), 4.5, Color(0.46, 0.31, 0.16))
		draw_circle(m + Vector2(-3, -3), 1.5, Color(0.6, 0.45, 0.25))
	if d["brut"]:
		# Stroh im Brut-Anbau
		var b := Rect2(Vector2(kachel_im_gehege(nummer, maxi(0, int(d.get("brut_ecke", 0))))) * KACHEL, Vector2(KACHEL * 2, KACHEL * 2))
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
	for kante in d["kanten"]:
		_zaun_stueck(liste, kante[0] * KACHEL, kante[1] * KACHEL, holz)
	# Dinge im Gehege
	for i in d["objekte"]:
		var typ: String = d["objekte"][i]
		var m := mitte_von(kachel_im_gehege(nummer, i))
		var nr: int = nummer * 31 + i
		liste.append([tiefe(m), func(): Gestaltung.zeichne_objekt_bild(self, typ, bild(m), zeit, nr)])
	# Tiere
	for tier in d["tiere"]:
		var t: Dictionary = tier
		liste.append([tiefe(t["pos"]), func(): _zeichne_tier_ganz(t, zeit)])
	# Unglückliche Tiere zeigen in einer Gedankenblase, was ihnen fehlt
	var tiere: Array = d["tiere"]
	if not tiere.is_empty() and not nacht and fmod(zeit, 3.0) < 2.2:
		var problem := groesstes_problem(nummer)
		if problem != "" and glueck(nummer) < 50:
			var t: Dictionary = tiere[int(zeit / 3.0) % tiere.size()]
			liste.append([tiefe(t["pos"]) + 0.5, func(): _gedankenblase(bild(t["pos"]) + Vector2(16, -62), problem, zeit)])
	# Futternapf, Automat und Ball
	var napf := napf_pos(nummer)
	liste.append([tiefe(napf), func(): _zeichne_napf(nummer, bild(napf))])
	if d["spielzeug"]:
		var ball := ball_pos(nummer)
		liste.append([tiefe(ball), func(): _zeichne_ball(nummer, bild(ball), zeit)])
	if d["brut"]:
		var stall := Vector2(kachel_im_gehege(nummer, maxi(0, int(d.get("brut_ecke", 0))))) * KACHEL + Vector2(KACHEL * 0.55, KACHEL * 0.55)
		liste.append([tiefe(stall), func(): _zeichne_brut_stall(bild(stall))])


func _zaun_stueck(liste: Array, p: Vector2, q: Vector2, holz: Color) -> void:
	var m := (p + q) * 0.5
	liste.append([tiefe(m) - 0.5, func():
		# Ein Zaunstück ist immer gleich: einmal als Bild malen, für die andere Richtung spiegeln
		var t := BildSpeicher.hole("zaun|%s" % holz.to_html(), Vector2i(200, 170), Vector2(30, 84), 2.0,
			func(z: CanvasItem): _zeichne_zaun(z, Vector2.ZERO, Vector2(KACHEL, KACHEL * 0.5), holz), true, true)
		if t.is_empty():
			_zeichne_zaun(self, bild(p), bild(q), holz)
		else:
			BildSpeicher.zeichne(self, t, bild(p), 1.0, bild(q).x < bild(p).x)])


static func _zeichne_zaun(z: CanvasItem, p: Vector2, q: Vector2, holz: Color) -> void:
	var h := ZAUN_HOEHE
	for hoehe in [0.36, 0.76]:
		var o := Vector2(0, -h * hoehe)
		z.draw_line(p + o, q + o, holz.darkened(0.05), 5)
		z.draw_line(p + o + Vector2(0, -1.4), q + o + Vector2(0, -1.4), holz.lightened(0.22), 1.8)
	for pfosten in [p, p.lerp(q, 0.5), q]:
		z.draw_line(pfosten + Vector2(2, 1), pfosten + Vector2(8, 4), Color(0, 0, 0, 0.18), 5)
		z.draw_line(pfosten + Vector2(0, 1), pfosten + Vector2(0, -h), holz.darkened(0.08), 6.5)
		z.draw_line(pfosten + Vector2(-1.6, 0), pfosten + Vector2(-1.6, -h), holz.lightened(0.16), 1.8)
		z.draw_circle(pfosten + Vector2(0, -h), 3.6, holz.lightened(0.24))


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
	var schild := "%d/%d  ·  %d %%" % [tiere.size(), gehege_plaetze(nummer), gl] if not tiere.is_empty() else "%d/%d" % [tiere.size(), gehege_plaetze(nummer)]
	if not tiere.is_empty() and neuheit(nummer) > 1.05:
		schild = "NEU!  " + schild
	var schild_farbe := Color(0.24, 0.14, 0.07, 0.88)
	if not tiere.is_empty() and gl < 50:
		var problem := groesstes_problem(nummer)
		if problem != "":
			schild = BEDUERFNIS_PROBLEM[problem]
			schild_farbe = Color(0.85, 0.3, 0.12, 0.92) if gl < 35 else Color(0.85, 0.55, 0.1, 0.92)
	if not gehege_sichtbar(nummer):
		schild = "Kein Weg!"
		schild_farbe = Color(0.8, 0.1, 0.1, 0.92)
	# Vorne links an der Zaunseite
	var ecke := bild(Vector2(r.position.x * KACHEL + KACHEL * 1.0, r.end.y * KACHEL))
	var breite := maxf(96.0, _schrift.get_string_size(schild, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26.0)
	var hoch := 36.0 if not tiere.is_empty() else 27.0
	var box := Rect2(ecke + Vector2(-breite / 2.0, 0), Vector2(breite, hoch))
	_schild_stil.bg_color = schild_farbe
	draw_style_box(_schild_stil, box)
	draw_string(_schrift, box.position + Vector2(0, 19), schild, HORIZONTAL_ALIGNMENT_CENTER, breite, 17, Color.WHITE)
	if not tiere.is_empty():
		# Glücksbalken im Schild
		var bar := Rect2(box.position + Vector2(12, 25), Vector2(breite - 24, 5))
		draw_rect(bar, Color(0, 0, 0, 0.35))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * gl / 100.0, bar.size.y)), Color(0.95, 0.4, 0.25).lerp(Color(0.45, 0.9, 0.3), clampf((gl - 25) / 50.0, 0.0, 1.0)))


## Müll auf den Wegen: Papier, Dosen und Becher (flach, schon schräg gedreht).
func _zeichne_muell() -> void:
	var farben := [Color(0.95, 0.95, 0.9), Color(0.85, 0.25, 0.2), Color(0.3, 0.55, 0.85), Color(0.95, 0.8, 0.25)]
	for q in muell:
		if kachel(q) != WEG:
			continue
		for k in muell[q] * 2:
			var m := (Vector2(q) + Vector2(0.2 + Landschaft.h(q.x, q.y, k) * 0.6, 0.2 + Landschaft.h(q.y, q.x, k + 3) * 0.6)) * KACHEL
			var f: Color = farben[(q.x + q.y + k) % farben.size()]
			if k % 2 == 0:
				draw_rect(Rect2(m - Vector2(5, 4), Vector2(10, 8)), f)
				draw_line(m - Vector2(4, 1), m + Vector2(3, 1), f.darkened(0.3), 1.0)
			else:
				draw_circle(m, 4.0, f)
				draw_circle(m, 2.0, f.darkened(0.35))


## Gedankenblase über einem unglücklichen Tier mit einem Bild, was fehlt.
func _gedankenblase(m: Vector2, problem: String, zeit: float) -> void:
	m.y += sin(zeit * 2.5) * 2.0
	draw_circle(m + Vector2(-14, 26), 3.0, Color(1, 1, 1, 0.92))
	draw_circle(m + Vector2(-8, 18), 4.5, Color(1, 1, 1, 0.92))
	draw_circle(m, 16.0, Color(1, 1, 1, 0.95))
	draw_arc(m, 16.0, 0, TAU, 24, Color(0.85, 0.25, 0.2), 2.0)
	Symbole.beduerfnis(self, problem, m, 1.0)


## Malt ein Tier samt Babys und Herzchen (für die Zeichenliste).
func _zeichne_tier_ganz(tier: Dictionary, zeit: float) -> void:
	var fuss := bild(tier["pos"])
	_zeichne_tier_bewegt(tier, fuss, zeit)
	if tier.get("krank", false):
		# Krank: kleines Schild mit rotem Kreuz
		var kp := fuss + Vector2(0, -60 + sin(zeit * 3.0) * 2.0)
		draw_circle(kp, 12, Color.WHITE)
		draw_arc(kp, 12, 0, TAU, 20, Color(0.8, 0.15, 0.15), 2.0)
		draw_rect(Rect2(kp + Vector2(-2.5, -7), Vector2(5, 14)), Color(0.85, 0.15, 0.15))
		draw_rect(Rect2(kp + Vector2(-7, -2.5), Vector2(14, 5)), Color(0.85, 0.15, 0.15))
	if tier["phase"] == "schwanger":
		var h := fuss + Vector2(0, -50 - sin(zeit * 3.0) * 3)
		_herz(h, 0.6, Color(1.0, 0.35, 0.5))
	elif tier["phase"] == "aufzucht":
		var wachsen: float = 1.0 - tier["rest"] / TierDaten.aufzucht_zeit(tier["art"])
		var plaetze := [Vector2(-26, 6), Vector2(26, 6), Vector2(0, 14)]
		for i in tier["babys"].size():
			var bp: Vector2 = fuss + plaetze[i % 3] + Vector2(0, sin(zeit * 4.0 + i) * 1.5)
			var bs := (0.45 + 0.3 * wachsen) * TIER_GROESSE
			var baby: String = tier["babys"][i]
			var bb := TierDaten.basis(baby)
			var bg := TierDaten.groesse_von(baby) * bs
			draw_set_transform(bp + Vector2(0, 14.0 * bg), 0.0, Vector2(1.0, 0.26))
			draw_circle(Vector2.ZERO, 12.0 * bg, Color(0, 0, 0, 0.18))
			draw_set_transform_matrix(Transform2D.IDENTITY)
			var bpose := "zu" if fmod(zeit * 0.8 + i * 1.3, 3.5) < 0.15 else "stehen"
			if not TierBilder.zeichne(self, bb, bpose, bp, bs, tier["links"]):
				TierDaten.zeichne_tier(self, baby, bp, bs, tier["links"], false)


## Ein kleiner Mensch mit Kleidung, der läuft, staunt und manchmal Eis oder einen Ballon hat.
const MENSCH_GROESSE := 1.7 # Gäste und Personal sind so groß wie echte Menschen neben den Tieren


## Malt etwas um den Fußpunkt "pos" herum größer.
func _gross_um(pos: Vector2, faktor: float) -> void:
	_basis = Transform2D(0.0, Vector2(faktor, faktor), 0.0, pos * (1.0 - faktor))
	draw_set_transform_matrix(_basis)


var _basis := Transform2D.IDENTITY # die Zeichen-Matrix, die beim Malen eines Menschen gerade gilt


func _zeichne_gast(gast: Dictionary, pos: Vector2, richtung: Vector2) -> void:
	_gross_um(pos, MENSCH_GROESSE)
	_zeichne_gast_innen(gast, pos, richtung)
	_basis = Transform2D.IDENTITY
	draw_set_transform_matrix(_basis)


func _zeichne_gast_innen(gast: Dictionary, pos: Vector2, richtung: Vector2) -> void:
	var k := 0.75 if gast["kind"] else 1.0
	var staunt: bool = gast["staunen"] > 0.0
	var steht: bool = staunt or richtung.length() < 1.0
	var schwung := 0.0 if steht else sin(gast["schritt"])
	var hops := 0.0 if steht else absf(cos(gast["schritt"])) * 1.5
	var p := pos + Vector2(0, -hops)
	var hemd: Color = gast["farbe"]
	var seitlich := absf(richtung.x) > absf(richtung.y)
	var links := seitlich and richtung.x < 0.0
	var ansicht := "s" if seitlich else ("h" if richtung.y < 0.0 and not staunt else "v")
	var jubel: bool = staunt and gast["blase"] != "!"
	# Der Körper kommt aus fertigen Bildteilen (schnell). Solange die noch nicht fertig sind: mit Formen malen.
	if not Menschen.zeichne(self, gast, Menschen.pose(steht, schwung, ansicht, jubel), links, p, k, _basis):
		draw_set_transform_matrix(_basis * Transform2D(Vector2(-1.0 if links else 1.0, 0.0), Vector2(0.0, 1.0), p))
		Menschen.male(self, Vector2.ZERO, k, schwung, ansicht, jubel,
			{"hemd": hemd, "hose": gast["hose"], "haut": gast["haut"], "haare": gast["haare"], "extra": gast["extra"]})
		draw_set_transform_matrix(_basis)
	var kopf := p + Vector2(0, -23) * k
	var arm_r := p + Vector2(8, -24) * k if jubel else p + Vector2(6 + schwung * 1.5, -9) * k
	if links:
		arm_r.x = p.x - (arm_r.x - p.x)
	if gast["extra"] == "ballon" and not regen:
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
	# Was der Gast gerade braucht (Hunger, Klo, müde, schlechte Laune)
	if gast["staunen"] <= 0.0 and gast.get("zeigt", "") != "" and gast.get("zeig_an", 0.0) > 0.0:
		var wb := kopf + Vector2(11, -17) * k
		draw_colored_polygon(PackedVector2Array([wb + Vector2(-5, 5), wb + Vector2(-1, 7), wb + Vector2(-9, 12)]), Color(1, 1, 1, 0.95))
		draw_circle(wb, 10, Color(1, 1, 1, 0.95))
		Symbole.beduerfnis(self, gast["zeigt"], wb, 0.6)
	if gast.get("pruefer", false):
		# Klemmbrett und Stift
		var kb := pos + Vector2(9, -20)
		draw_rect(Rect2(kb + Vector2(-5, -7), Vector2(11, 14)), Color(0.55, 0.38, 0.2))
		draw_rect(Rect2(kb + Vector2(-4, -5), Vector2(9, 11)), Color(0.97, 0.97, 0.95))
		for zeile in 3:
			draw_line(kb + Vector2(-3, -3 + zeile * 3), kb + Vector2(3, -3 + zeile * 3), Color(0.4, 0.4, 0.5), 1.0)
		var mp := pos + Vector2(0, -64 + sin(Time.get_ticks_msec() / 300.0) * 2.0)
		_text_mit_rand(mp + Vector2(-60, 0), "Zoo-Prüfer", 15, Color(1.0, 0.9, 0.4), 120)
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
			"traurig", "teuer":
				Symbole.beduerfnis(self, gast["blase"], bl, 0.6)
			_:
				draw_string(_schrift, bl + Vector2(-8, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 16, 16, Color(0.9, 0.3, 0.1))


## Personal sieht aus wie Gäste, aber mit Arbeitskleidung und Werkzeug.
func _zeichne_personal(f: Dictionary, pos: Vector2, richtung: Vector2) -> void:
	_gross_um(pos, MENSCH_GROESSE)
	_zeichne_personal_innen(f, pos, richtung)
	_basis = Transform2D.IDENTITY
	draw_set_transform_matrix(_basis)


func _zeichne_personal_innen(f: Dictionary, pos: Vector2, richtung: Vector2) -> void:
	var war_regen := regen
	regen = false # Personal arbeitet ohne Schirm
	_zeichne_gast_innen(f, pos, richtung)
	regen = war_regen
	var arbeitet: bool = f["arbeit"] > 0.0
	var wackeln := sin(Time.get_ticks_msec() / 90.0) * 4.0 if arbeitet else 0.0
	match f["typ"]:
		"pfleger":
			# Eimer mit Futter
			var e := pos + Vector2(8, -9)
			draw_colored_polygon(PackedVector2Array([e + Vector2(-4, -4), e + Vector2(4, -4), e + Vector2(3, 4), e + Vector2(-3, 4)]), Color(0.6, 0.62, 0.66))
			draw_circle(e + Vector2(0, -4), 3.5, Color(0.85, 0.6, 0.25))
			if arbeitet:
				draw_line(pos + Vector2(-8, -12), pos + Vector2(-14 + wackeln, 0), Color(0.55, 0.4, 0.2), 2.5)
				draw_line(pos + Vector2(-17 + wackeln, 0), pos + Vector2(-11 + wackeln, 0), Color(0.5, 0.5, 0.55), 3)
		"wartung":
			# Besen
			var b := pos + Vector2(-9 + wackeln, 0)
			draw_line(pos + Vector2(-5, -18), b, Color(0.6, 0.42, 0.22), 2.5)
			draw_colored_polygon(PackedVector2Array([b + Vector2(-5, 0), b + Vector2(5, 0), b + Vector2(3, -6), b + Vector2(-3, -6)]), Color(0.9, 0.75, 0.35))
			# Weste mit Streifen
			draw_line(pos + Vector2(-5, -12), pos + Vector2(5, -12), Color(1, 1, 0.6), 1.5)
		"tierarzt":
			# Rotes Kreuz auf dem Kittel und eine Arzttasche
			draw_rect(Rect2(pos + Vector2(-1.5, -19), Vector2(3, 8)), Color(0.85, 0.15, 0.15))
			draw_rect(Rect2(pos + Vector2(-4, -16.5), Vector2(8, 3)), Color(0.85, 0.15, 0.15))
			draw_rect(Rect2(pos + Vector2(6, -10), Vector2(9, 7)), Color(0.4, 0.25, 0.15))
		"fuehrer":
			# Fähnchen, damit die Gruppe ihn findet
			var stab := pos + Vector2(8, -42)
			draw_line(pos + Vector2(6, -12), stab, Color(0.3, 0.3, 0.3), 1.8)
			var flattern := sin(Time.get_ticks_msec() / 200.0) * 2.0
			draw_colored_polygon(PackedVector2Array([stab, stab + Vector2(14, 3 + flattern), stab + Vector2(0, 8)]), Color(1.0, 0.85, 0.15))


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
		_umriss([deckel[3], deckel[0], deckel[1]], false)
	# Licht an der vorderen Ecke und dunkler Umriss wie bei den Tieren
	draw_line(ecken[2], ecken[2] + hoch, links.lightened(0.25), 2.0)
	_umriss([ecken[3] + hoch, ecken[3], ecken[2], ecken[1], ecken[1] + hoch, ecken[2] + hoch])
	return deckel


## Dunkler Rand um eine Fläche, damit Gebäude zu den Tieren und Bäumen passen.
func _umriss(punkte: Array, zu := true, breite := 2.4) -> void:
	var p := PackedVector2Array(punkte)
	if zu:
		p.append(p[0])
	draw_polyline(p, Color(0.2, 0.12, 0.08), breite, true)


## Ein Schild mit runden Ecken und Text, "m" ist die Mitte.
func _schild(m: Vector2, text: String, breite: float, grund: Color, rand: Color, farbe: Color, groesse := 15) -> void:
	var stil := Stil.flaeche(grund, 7, rand, 2) if not _schilder.has([grund, rand]) else _schilder[[grund, rand]] as StyleBoxFlat
	_schilder[[grund, rand]] = stil
	var hoch := groesse + 11.0
	draw_style_box(stil, Rect2(m - Vector2(breite, hoch) / 2.0, Vector2(breite, hoch)))
	draw_string(_schrift, m + Vector2(-breite / 2.0, groesse * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, breite, groesse, farbe)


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
	breite = _schrift.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 34.0
	for x in [-0.3, 0.3]:
		draw_line(mitte + Vector2(breite * x, 8), mitte + Vector2(breite * x, 26), Color(0.2, 0.12, 0.08), 3)
	_schild(mitte, text, breite, farbe.darkened(0.12), Color(1, 0.88, 0.58), Color.WHITE, 17)


## Unter jedem Stand: gepflasterter Platz bzw. Beet (flach, schon schräg gedreht).
func _zeichne_stand_boden(nummer: int) -> void:
	var stand: Dictionary = staende[nummer]
	var r: Rect2i = stand["rect"]
	var pr := Rect2(Vector2(r.position) * KACHEL, Vector2(r.size) * KACHEL)
	match stand["art"]:
		"blumen":
			draw_rect(pr.grow(-6), Color(0.62, 0.5, 0.35))
			draw_rect(pr.grow(-10), Color(0.42, 0.28, 0.16))
		"bank", "muelleimer", "hecke", "blumenbogen", "teich":
			pass
		"spielplatz":
			draw_rect(pr.grow(-4), Color(0.92, 0.82, 0.55))
			draw_rect(pr.grow(-4), Color(0.75, 0.62, 0.38), false, 3.0)
		"unterschlupf":
			draw_circle(pr.get_center(), pr.size.x * 0.48, Color(0.66, 0.52, 0.34, 0.7))
			draw_circle(pr.get_center(), pr.size.x * 0.38, Color(0.6, 0.46, 0.3, 0.8))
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
		"blumen", "bank", "brunnen", "statue", "hecke", "blumenbogen", "teich", "pavillon", "spielplatz":
			_zeichne_deko(stand["art"], pr, zeit)
		"eiswagen", "getraenke", "popcorn", "ballon":
			_zeichne_wagen(pr, daten, zeit)
		"restaurant":
			_zeichne_restaurant(pr, daten)
		"kleintierhaus":
			_zeichne_kleintierhaus(pr, nummer, zeit)
		"gewaechshaus":
			_zeichne_gewaechshaus(pr, nummer, zeit)
		"toilette":
			_zeichne_toilette(pr)
		"muelleimer":
			_zeichne_muelleimer(pr)
		"unterschlupf":
			_zeichne_unterschlupf(pr, nummer, zeit)
		_:
			_zeichne_kiosk(pr, daten)


## Kleines Toilettenhäuschen mit blauer Tür und WC-Schild.
func _zeichne_toilette(pr: Rect2) -> void:
	var innen := pr.grow(-10)
	var wand := Color(0.92, 0.9, 0.84)
	var deckel := _kasten(innen, 46, wand, wand.darkened(0.18), Color(0, 0, 0, 0))
	# Dach
	var dach := PackedVector2Array()
	for p in deckel:
		dach.append(p + (p - (deckel[0] + deckel[2]) * 0.5) * 0.15)
	draw_colored_polygon(dach, Color(0.25, 0.42, 0.7))
	_umriss(dach)
	# Tür auf der linken Wand
	var e := raute(innen)
	var a: Vector2 = e[3].lerp(e[2], 0.3)
	var b: Vector2 = e[3].lerp(e[2], 0.7)
	draw_colored_polygon(PackedVector2Array([a, b, b + Vector2(0, -32), a + Vector2(0, -32)]), Color(0.2, 0.45, 0.8))
	draw_circle(b.lerp(a, 0.2) + Vector2(0, -16), 1.5, Color(0.9, 0.85, 0.3))
	# Schild
	var schild := e[2] + Vector2(0, -40)
	draw_rect(Rect2(schild - Vector2(13, 7), Vector2(26, 14)), Color(1, 1, 1))
	draw_string(_schrift, schild + Vector2(-13, 5), "WC", HORIZONTAL_ALIGNMENT_CENTER, 26, 12, Color(0.2, 0.4, 0.75))


func _zeichne_muelleimer(pr: Rect2) -> void:
	var m := bild(pr.get_center())
	Landschaft._ellipse(self, m + Vector2(3, 2), Vector2(10, 5), Color(0, 0, 0, 0.2))
	var gruen := Color(0.2, 0.5, 0.3)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-8, 0), m + Vector2(8, 0), m + Vector2(9, -22), m + Vector2(-9, -22)]), gruen)
	draw_line(m + Vector2(-3, -3), m + Vector2(-3, -19), gruen.lightened(0.2), 2)
	draw_line(m + Vector2(3, -3), m + Vector2(3, -19), gruen.darkened(0.2), 2)
	Landschaft._ellipse(self, m + Vector2(0, -22), Vector2(10, 4), gruen.darkened(0.3))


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
	_umriss([dach[0] + dh, dach[1] + dh, dach[2] + dh, dach[3] + dh])
	_schild(mitte, daten.get("schild", ""), 104, Color(1.0, 0.97, 0.88), farbe.darkened(0.45), farbe.darkened(0.45), 15)


## Kleiner Verkaufswagen mit Sonnenschirm (Eis, Getränke, Popcorn, Ballons).
func _zeichne_wagen(pr: Rect2, daten: Dictionary, zeit: float) -> void:
	var farbe: Color = daten.get("farbe", Color(0.9, 0.4, 0.4))
	var innen := pr.grow(-16)
	var m := bild(pr.get_center())
	Landschaft._ellipse(self, m + Vector2(6, 4), Vector2(30, 13), Color(0, 0, 0, 0.2))
	var deckel := _kasten(innen, 26, Color(0.96, 0.95, 0.9), Color(0.82, 0.8, 0.76), Color(0.98, 0.97, 0.94))
	var e := raute(innen)
	# Streifen und Räder
	draw_line(e[3] + Vector2(0, -20), e[2] + Vector2(0, -20), farbe, 5)
	draw_line(e[2] + Vector2(0, -20), e[1] + Vector2(0, -20), farbe.darkened(0.15), 5)
	for rp in [e[3].lerp(e[2], 0.25), e[3].lerp(e[2], 0.8)]:
		draw_circle(rp + Vector2(0, -2), 5, Color(0.18, 0.18, 0.2))
		draw_circle(rp + Vector2(0, -2), 2, Color(0.6, 0.6, 0.62))
	var oben := (deckel[0] + deckel[2]) * 0.5
	match daten["id"]:
		"eiswagen":
			for i in 3:
				var k := oben + Vector2(-10 + i * 10, -2)
				draw_circle(k, 5, [Color(1, 0.7, 0.8), Color(0.65, 0.42, 0.25), Color(0.95, 0.95, 0.8)][i])
		"getraenke":
			for i in 3:
				draw_rect(Rect2(oben + Vector2(-12 + i * 9, -12), Vector2(6, 12)), [Color(0.95, 0.4, 0.2), Color(0.3, 0.75, 0.95), Color(0.5, 0.85, 0.3)][i])
		"popcorn":
			draw_rect(Rect2(oben + Vector2(-9, -20), Vector2(18, 20)), Color(0.85, 0.92, 0.98, 0.6))
			for i in 9:
				draw_circle(oben + Vector2(-6 + (i % 3) * 6, -4 - (i / 3) * 5), 3, Color(1, 0.96, 0.78))
			draw_rect(Rect2(oben + Vector2(-9, -20), Vector2(18, 20)), Color(0.9, 0.2, 0.2), false, 2)
	# Sonnenschirm
	var stab := oben + Vector2(14, 0)
	draw_line(stab, stab + Vector2(0, -46), Color(0.45, 0.45, 0.48), 2.5)
	var sp := stab + Vector2(0, -50)
	for i in 8:
		var w0 := TAU * i / 8.0
		var w1 := TAU * (i + 1) / 8.0
		draw_colored_polygon(PackedVector2Array([sp, sp + Vector2(cos(w0) * 34, sin(w0) * 14 + 10), sp + Vector2(cos(w1) * 34, sin(w1) * 14 + 10)]),
			farbe if i % 2 == 0 else Color(0.98, 0.96, 0.92))
	if daten["id"] == "ballon":
		for i in 4:
			var bp := stab + Vector2(-22 + i * 9, -62 - (i % 2) * 10 + sin(zeit * 1.5 + i) * 2)
			draw_line(bp, oben + Vector2(-4, -2), Color(0.3, 0.3, 0.3), 1)
			draw_circle(bp, 7, [Color(1, 0.3, 0.4), Color(0.3, 0.6, 1), Color(1, 0.85, 0.2), Color(0.5, 0.85, 0.4)][i])
			draw_circle(bp + Vector2(-2, -2), 2, Color(1, 1, 1, 0.6))
	# Schild
	var schild := sp + Vector2(0, -18)
	draw_rect(Rect2(schild + Vector2(-36, -10), Vector2(72, 18)), Color(0.98, 0.95, 0.85))
	draw_rect(Rect2(schild + Vector2(-36, -10), Vector2(72, 18)), farbe.darkened(0.3), false, 2.0)
	draw_string(_schrift, schild + Vector2(-36, 4), daten.get("schild", ""), HORIZONTAL_ALIGNMENT_CENTER, 72, 12, farbe.darkened(0.45))


## Restaurant: großes Haus mit Ziegeldach, Fenstern und Tischen mit Sonnenschirmen davor.
func _zeichne_restaurant(pr: Rect2, daten: Dictionary) -> void:
	var farbe: Color = daten.get("farbe", Color(0.6, 0.22, 0.18))
	var haus := Rect2(pr.position + Vector2(14, 14), Vector2(pr.size.x - 28, pr.size.y * 0.55))
	var wand := Color(0.95, 0.89, 0.77)
	var deckel := _kasten(haus, 58, wand, wand.darkened(0.18), Color(0, 0, 0, 0))
	var e := raute(haus)
	# Fenster mit warmem Licht
	for t in [0.2, 0.45, 0.7]:
		var f := e[3].lerp(e[2], t) + Vector2(0, -38)
		draw_rect(Rect2(f + Vector2(-9, 0), Vector2(18, 20)), Color(1, 0.88, 0.5))
		draw_rect(Rect2(f + Vector2(-9, 0), Vector2(18, 20)), Color(0.45, 0.3, 0.2), false, 2)
	var tuer := e[3].lerp(e[2], 0.88)
	draw_rect(Rect2(tuer + Vector2(-8, -30), Vector2(16, 30)), Color(0.45, 0.28, 0.15))
	for t in [0.3, 0.7]:
		var f := e[2].lerp(e[1], t) + Vector2(0, -38)
		draw_rect(Rect2(f + Vector2(-8, 0), Vector2(16, 18)), Color(0.9, 0.78, 0.45))
	# Dach
	var mitte := (deckel[0] + deckel[2]) * 0.5
	var first_l := deckel[0].lerp(deckel[3], 0.5) + Vector2(0, -34)
	var first_r := deckel[1].lerp(deckel[2], 0.5) + Vector2(0, -34)
	draw_colored_polygon(PackedVector2Array([deckel[3], deckel[2], first_r, first_l]), farbe)
	draw_colored_polygon(PackedVector2Array([deckel[0], deckel[1], first_r, first_l]), farbe.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([deckel[2], deckel[1], first_r]), farbe.darkened(0.3))
	for i in 5:
		var t := (i + 1) / 6.0
		draw_line(deckel[3].lerp(deckel[2], t), first_l.lerp(first_r, t), farbe.darkened(0.25), 1.5)
	# Schild über der Tür
	var schild := mitte + Vector2(0, -52)
	_umriss([deckel[3], deckel[2], deckel[1], first_r, first_l])
	_umriss([deckel[2], first_r], false)
	_schild(schild, daten.get("schild", ""), 124, Color(0.24, 0.16, 0.12), Color(1, 0.85, 0.4), Color(1, 0.85, 0.4), 14)
	# Terrasse: Tische mit Schirmen
	for k in 2:
		var g := pr.position + Vector2(pr.size.x * (0.3 + k * 0.4), pr.size.y * 0.83)
		var tp := bild(g)
		Landschaft._ellipse(self, tp + Vector2(0, -12), Vector2(12, 6), Color(0.96, 0.96, 0.94))
		draw_line(tp, tp + Vector2(0, -12), Color(0.4, 0.4, 0.4), 2)
		draw_line(tp + Vector2(0, -12), tp + Vector2(0, -40), Color(0.5, 0.5, 0.5), 1.5)
		var sp := tp + Vector2(0, -42)
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-22, 8), sp + Vector2(0, -6), sp + Vector2(22, 8)]), farbe.lightened(0.2) if k == 0 else Color(0.95, 0.93, 0.85))


## Kleintierhaus: Holzhaus mit Fenstern, in denen man Terrarien sieht, und Schmetterlingen auf dem Dach.
func _zeichne_kleintierhaus(pr: Rect2, nummer: int, zeit: float) -> void:
	var innen := pr.grow(-14)
	var wand := Color(0.78, 0.6, 0.4)
	var deckel := _kasten(innen, 54, wand, wand.darkened(0.2), Color(0, 0, 0, 0))
	var e := raute(innen)
	# Bretter
	for k in 4:
		var y := -10.0 - k * 12.0
		draw_line(e[3] + Vector2(0, y), e[2] + Vector2(0, y), wand.darkened(0.15), 1.5)
		draw_line(e[2] + Vector2(0, y), e[1] + Vector2(0, y), wand.darkened(0.3), 1.5)
	# Fenster mit Tieren dahinter
	var plaetze: Array = staende[nummer].get("plaetze", [])
	for k in 3:
		var f := e[3].lerp(e[2], 0.18 + k * 0.25) + Vector2(-13, -42)
		var r := Rect2(f, Vector2(26, 22))
		var art: String = plaetze[k]["art"] if k < plaetze.size() else ""
		draw_rect(r, Color(0.55, 0.78, 0.5) if art != "" else Color(0.3, 0.35, 0.38))
		if art != "":
			Haeuser.zeichne_kleintier(self, art, r.position + Vector2(13, 20), 0.4, zeit + k)
		draw_rect(r, Color(0.35, 0.22, 0.12), false, 2.5)
	var tuer := e[3].lerp(e[2], 0.92)
	draw_rect(Rect2(tuer + Vector2(-9, -30), Vector2(18, 30)), Color(0.35, 0.5, 0.25))
	# Grünes Dach
	var mitte := (deckel[0] + deckel[2]) * 0.5
	var spitze := mitte + Vector2(0, -40)
	var dach := []
	for i in 4:
		dach.append(deckel[i] + (deckel[i] - mitte) * 0.15)
	for i in 4:
		draw_colored_polygon(PackedVector2Array([dach[i], dach[(i + 1) % 4], spitze]), Color(0.3, 0.55, 0.28).darkened(0.12 * ((i + 1) % 2)))
	# Schild und Schmetterlinge
	var schild := e[3].lerp(e[2], 0.5) + Vector2(0, -66)
	# Ziegelreihen, helle Kante und Umriss
	for t in [0.25, 0.5, 0.75]:
		draw_line(dach[3].lerp(spitze, t), dach[2].lerp(spitze, t), Color(0.22, 0.42, 0.2), 2.0)
		draw_line(dach[2].lerp(spitze, t), dach[1].lerp(spitze, t), Color(0.2, 0.38, 0.18), 2.0)
	draw_line(dach[2], spitze, Color(0.5, 0.76, 0.44), 3.0)
	draw_line(dach[3], spitze, Color(0.42, 0.68, 0.38), 2.0)
	draw_line(dach[1], spitze, Color(0.36, 0.6, 0.33), 2.0)
	_umriss([dach[3], dach[2], dach[1], dach[0] if dach[0].y < spitze.y else spitze])
	_schild(schild, "KLEINTIERE", 118, Color(1.0, 0.97, 0.88), Color(0.25, 0.4, 0.18), Color(0.25, 0.4, 0.18), 14)
	for k in 2:
		var bp := spitze + Vector2(sin(zeit * 0.8 + k * 3.0) * 40, -10 + cos(zeit * 1.1 + k) * 12)
		var schlag: float = absf(sin(zeit * 9.0 + k))
		Haeuser._oval(self, bp + Vector2(-3, 0), Vector2(4 * schlag + 1, 4), [Color(1, 0.6, 0.2), Color(0.4, 0.6, 1.0)][k])
		Haeuser._oval(self, bp + Vector2(3, 0), Vector2(4 * schlag + 1, 4), [Color(1, 0.6, 0.2), Color(0.4, 0.6, 1.0)][k])


## Gewächshaus: Glashaus mit weißem Rahmen, drinnen sieht man Pflanzen und Blüten.
func _zeichne_gewaechshaus(pr: Rect2, nummer: int, zeit: float) -> void:
	var innen := pr.grow(-12)
	var e := raute(innen)
	var hoch := Vector2(0, -50)
	var glas := Color(0.7, 0.9, 0.85, 0.45)
	# Boden mit Beeten
	draw_colored_polygon(e, Color(0.45, 0.32, 0.2))
	var plaetze: Array = staende[nummer].get("plaetze", [])
	var mitte := (e[0] + e[2]) * 0.5
	# Pflanzen innen (hinten zuerst)
	for k in mini(plaetze.size(), 8):
		var pl: Dictionary = plaetze[k]
		if pl["art"] == "":
			continue
		var gx := 0.2 + (k % 4) * 0.2
		var gy := 0.3 + (k / 4) * 0.4
		var g := innen.position + innen.size * Vector2(gx, gy)
		Haeuser.zeichne_pflanze(self, pl["art"], bild(g), 0.55, pl["wachs"], zeit + k)
	# Glaswände und Rahmen
	draw_colored_polygon(PackedVector2Array([e[3], e[2], e[2] + hoch, e[3] + hoch]), glas)
	draw_colored_polygon(PackedVector2Array([e[2], e[1], e[1] + hoch, e[2] + hoch]), Color(glas.r, glas.g, glas.b, 0.55))
	var first_l := e[0].lerp(e[3], 0.5) + hoch + Vector2(0, -36)
	var first_r := e[1].lerp(e[2], 0.5) + hoch + Vector2(0, -36)
	draw_colored_polygon(PackedVector2Array([e[3] + hoch, e[2] + hoch, first_r, first_l]), Color(0.8, 0.95, 0.95, 0.5))
	draw_colored_polygon(PackedVector2Array([e[2] + hoch, e[1] + hoch, first_r]), Color(0.75, 0.9, 0.92, 0.55))
	var weiss := Color(0.97, 0.97, 0.95)
	for i in 4:
		draw_line(e[i], e[i] + hoch, weiss, 3)
	for t in [0.33, 0.66]:
		draw_line(e[3].lerp(e[2], t), e[3].lerp(e[2], t) + hoch, weiss, 2)
		draw_line(e[2].lerp(e[1], t), e[2].lerp(e[1], t) + hoch, weiss, 2)
		draw_line(e[3].lerp(e[2], t) + hoch, first_l.lerp(first_r, t), weiss, 2)
	draw_line(e[3] + hoch, e[2] + hoch, weiss, 3)
	draw_line(e[2] + hoch, e[1] + hoch, weiss, 3)
	draw_line(first_l, first_r, weiss, 3)
	draw_line(e[3] + hoch, first_l, weiss, 3)
	draw_line(e[2] + hoch, first_r, weiss, 3)
	draw_line(e[1] + hoch, first_r, weiss, 3)
	# Glanz
	draw_line(e[3].lerp(e[2], 0.1) + Vector2(0, -12), e[3].lerp(e[2], 0.25) + Vector2(0, -40), Color(1, 1, 1, 0.5), 3)
	var schild := e[3].lerp(e[2], 0.5) + Vector2(0, -8)
	draw_rect(Rect2(schild + Vector2(-60, -10), Vector2(120, 20)), Color(0.25, 0.45, 0.25))
	draw_string(_schrift, schild + Vector2(-60, 5), "GEWÄCHSHAUS", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 0.9))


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
	if stand.get("kaputt", false):
		var kr: Rect2i = stand["rect"]
		var km := bild((Vector2(kr.position) + Vector2(kr.size) * 0.5) * KACHEL)
		var t := Time.get_ticks_msec() / 1000.0
		for i in 4:
			var f := fmod(t * 0.5 + i * 0.25, 1.0)
			draw_circle(km + Vector2(sin(i * 2.0 + t) * 8.0, -30 - f * 50), 8 + f * 10, Color(0.35, 0.35, 0.38, 0.55 * (1.0 - f)))
		var sm := km + Vector2(0, -95)
		_schild(sm, "Kaputt!", 112, Color(0.95, 0.55, 0.1), Color(0.45, 0.22, 0.05), Color.WHITE, 18)
		return
	if daten.has("deko") or daten.get("safari", "") == "nur" or rect_am_weg(stand["rect"]):
		return
	var r: Rect2i = stand["rect"]
	var m := bild((Vector2(r.position) + Vector2(r.size) * 0.5) * KACHEL) + Vector2(0, -90)
	_schild(m, "Kein Weg!", 120, Color(0.82, 0.15, 0.12), Color(1, 0.85, 0.75), Color.WHITE, 16)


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
		"hecke":
			Landschaft._ellipse(self, m + Vector2(6, 4), Vector2(22, 9), Color(0, 0, 0, 0.2))
			draw_rect(Rect2(m + Vector2(-9, -14), Vector2(18, 14)), Color(0.62, 0.4, 0.26))
			draw_rect(Rect2(m + Vector2(-10, -16), Vector2(20, 4)), Color(0.52, 0.32, 0.2))
			draw_circle(m + Vector2(0, -34), 20, Color(0.16, 0.42, 0.18))
			draw_circle(m + Vector2(-4, -38), 15, Color(0.22, 0.52, 0.22))
			draw_circle(m + Vector2(-8, -43), 6, Color(0.35, 0.65, 0.32))
		"blumenbogen":
			var l := bild(pr.position + Vector2(10, 32))
			var r := bild(pr.position + Vector2(54, 32))
			var punkte := PackedVector2Array()
			for i in 15:
				var t := i / 14.0
				punkte.append(l.lerp(r, t) + Vector2(0, -44 - sin(t * PI) * 28))
			for seite in [l, r]:
				draw_line(seite, seite + Vector2(0, -44), Color(0.3, 0.3, 0.32), 3)
			draw_polyline(punkte, Color(0.3, 0.3, 0.32), 3)
			for i in punkte.size():
				draw_circle(punkte[i] + Vector2(0, 2), 6, Color(0.2, 0.5, 0.22))
			for i in 22:
				var t := i / 21.0
				var q: Vector2
				if t < 0.25:
					q = l + Vector2(0, -44 * t / 0.25)
				elif t > 0.75:
					q = r + Vector2(0, -44 * (1.0 - t) / 0.25)
				else:
					var u := (t - 0.25) / 0.5
					q = l.lerp(r, u) + Vector2(0, -44 - sin(u * PI) * 28)
				draw_circle(q + Vector2(sin(i * 2.3) * 4, cos(i * 1.7) * 3), 3.2, Color(1, 0.3, 0.45) if i % 3 != 0 else Color(1, 0.85, 0.9))
		"teich":
			var rad := (e[1].x - e[3].x) * 0.4
			Landschaft._ellipse(self, m, Vector2(rad + 6, (rad + 6) * 0.5), Color(0.55, 0.48, 0.38))
			Landschaft._ellipse(self, m, Vector2(rad, rad * 0.5), Color(0.25, 0.52, 0.72))
			Landschaft._ellipse(self, m + Vector2(-rad * 0.2, -rad * 0.1), Vector2(rad * 0.5, rad * 0.18), Color(0.45, 0.72, 0.9, 0.5))
			for i in 4:
				var bl := m + Vector2(cos(i * 1.9) * rad * 0.55, sin(i * 1.9) * rad * 0.25)
				Landschaft._ellipse(self, bl, Vector2(9, 4.5), Color(0.28, 0.6, 0.28))
				if i % 2 == 0:
					draw_circle(bl + Vector2(0, -3), 3.5, Color(1, 0.75, 0.85))
					draw_circle(bl + Vector2(0, -3), 1.5, Color(1, 0.9, 0.3))
			var t := fmod(zeit * 0.6, 1.0)
			draw_arc(m + Vector2(rad * 0.3, 2), 12 * t + 2, 0, TAU, 16, Color(1, 1, 1, 0.5 * (1.0 - t)), 1.2)
			# Frosch
			var fr := m + Vector2(-rad * 0.55, -rad * 0.05)
			Landschaft._ellipse(self, fr, Vector2(6, 4), Color(0.35, 0.65, 0.25))
			draw_circle(fr + Vector2(-3, -3), 2, Color(0.35, 0.65, 0.25))
			draw_circle(fr + Vector2(3, -3), 2, Color(0.35, 0.65, 0.25))
			draw_circle(fr + Vector2(-3, -3.5), 0.9, Color.BLACK)
			draw_circle(fr + Vector2(3, -3.5), 0.9, Color.BLACK)
		"pavillon":
			var innen := pr.grow(-14)
			var ecken := raute(innen)
			Landschaft._ellipse(self, m + Vector2(6, 6), Vector2(70, 32), Color(0, 0, 0, 0.18))
			draw_colored_polygon(ecken, Color(0.82, 0.8, 0.74))
			for i in 4:
				draw_line(ecken[i], ecken[i] + Vector2(0, -66), Color(0.96, 0.96, 0.93), 5)
			# Bänke innen
			draw_line(ecken[3].lerp(m, 0.4) + Vector2(0, -8), ecken[0].lerp(m, 0.4) + Vector2(0, -8), Color(0.62, 0.4, 0.22), 5)
			var spitze := m + Vector2(0, -112)
			var dach := []
			for i in 4:
				dach.append(ecken[i] + (ecken[i] - m) * 0.18 + Vector2(0, -66))
			for i in 4:
				var a: Vector2 = dach[i]
				var b: Vector2 = dach[(i + 1) % 4]
				draw_colored_polygon(PackedVector2Array([a, b, spitze]), Color(0.28, 0.55, 0.45).darkened(0.12 * (i % 2)))
			draw_line(spitze, spitze + Vector2(0, -10), Color(0.9, 0.75, 0.3), 3)
			draw_circle(spitze + Vector2(0, -12), 3, Color(0.95, 0.8, 0.3))
		"spielplatz":
			var a := bild(pr.position + Vector2(24, 24))
			var b := bild(pr.position + Vector2(24, 100))
			# Rutsche: Turm mit Dach und gelber Rutsche
			_kasten(Rect2(pr.position + Vector2(14, 14), Vector2(24, 24)), 40, Color(0.9, 0.3, 0.25), Color(0.75, 0.22, 0.2), Color(0.95, 0.85, 0.6))
			draw_colored_polygon(PackedVector2Array([a + Vector2(-20, -40), a + Vector2(0, -64), a + Vector2(20, -40)]), Color(0.3, 0.55, 0.9))
			draw_line(a + Vector2(8, -36), b + Vector2(4, -4), Color(1, 0.8, 0.2), 9)
			draw_line(a + Vector2(8, -36), b + Vector2(4, -4), Color(1, 0.9, 0.45), 3)
			# Schaukel
			var s1 := bild(pr.position + Vector2(90, 30))
			var s2 := bild(pr.position + Vector2(90, 100))
			for st in [s1, s2]:
				draw_line(st, st + Vector2(0, -52), Color(0.4, 0.42, 0.48), 4)
			draw_line(s1 + Vector2(0, -52), s2 + Vector2(0, -52), Color(0.4, 0.42, 0.48), 4)
			var sm := s1.lerp(s2, 0.5) + Vector2(sin(zeit * 2.2) * 10, 0)
			draw_line(s1.lerp(s2, 0.42) + Vector2(0, -52), sm + Vector2(-6, -14), Color(0.3, 0.3, 0.3), 1.5)
			draw_line(s1.lerp(s2, 0.58) + Vector2(0, -52), sm + Vector2(6, -14), Color(0.3, 0.3, 0.3), 1.5)
			draw_rect(Rect2(sm + Vector2(-9, -16), Vector2(18, 4)), Color(0.62, 0.4, 0.22))


func _zeichne_laterne(pos: Vector2) -> void:
	Landschaft._ellipse(self, pos + Vector2(4, 2), Vector2(9, 4), Color(0, 0, 0, 0.2))
	draw_line(pos, pos + Vector2(0, -50), Color(0.2, 0.2, 0.25), 4)
	draw_rect(Rect2(pos + Vector2(-7, -64), Vector2(14, 14)), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(pos + Vector2(-5, -62), Vector2(10, 10)), Color(1.0, 0.9, 0.55))
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-9, -64), pos + Vector2(0, -72), pos + Vector2(9, -64)]), Color(0.2, 0.2, 0.25))


## Malt ein Tier mit kleinen Bewegungen: laufen (Beine schwingen), hoppeln, watscheln, robben,
## fressen, klettern, ausruhen, blinzeln, umschauen oder schlafen. Läuft es vom Betrachter weg,
## sieht man es von hinten. "fuss" ist der Punkt auf dem Bild, an dem das Tier gemalt wird.
func _zeichne_tier_bewegt(tier: Dictionary, fuss: Vector2, zeit: float) -> void:
	var art: String = tier["art"]
	var ts := TIER_GROESSE
	if tier.get("jung", 0.0) > 0.0:
		ts *= 0.55 + 0.45 * (1.0 - tier["jung"] / Safari.JUNG_DAUER) # Jungtiere sind kleiner
	var b := TierDaten.basis(art)
	var gpos: Vector2 = tier["pos"]
	var takt := zeit + fmod(gpos.x * 0.13 + gpos.y * 0.07, TAU)
	var eigen := fmod(float(tier.get("nr", 0)) * 1.7 + float(b.length()), 7.0) # jedes Tier etwas anders
	var laeuft: bool = tier["warte"] <= 0.0 and gpos.distance_to(tier["ziel"]) >= 2.0
	var schlaeft: bool = nacht and tier["phase"] == ""
	var aktion: String = tier.get("aktion", "")
	var dort: bool = tier.get("dort", false)
	var im_wasser := _im_wasser(gpos)
	var links: bool = tier["links"]
	var hoch := 0.0
	var drehen := 0.0
	var skala := Vector2.ONE
	var breite := 1.0
	var pose := "stehen"
	if schlaeft:
		skala = Vector2(1.1, 0.82 + 0.02 * sin(takt * 1.5))
		pose = "zu"
	elif laeuft:
		pose = "lauf_a" if fmod(takt * 6.0, 2.0) < 1.0 else "lauf_b"
		match b:
			"strauss":
				hoch = abs(sin(takt * 8.0)) * 3.0
			"robbe":
				pose = "stehen"
				if not im_wasser:
					# Robben schieben sich mit dem ganzen Körper vorwärts
					var r := sin(takt * 7.0)
					skala = Vector2(1.0 + 0.12 * r, 1.0 - 0.1 * r)
					hoch = max(0.0, r) * 3.0
			"krokodil", "walross":
				drehen = sin(takt * 10.0) * 0.12
			_:
				hoch = abs(sin(takt * 6.0 * PI)) * 1.5
				drehen = sin(takt * 6.0 * PI) * 0.02
		# Ansicht je nach Laufrichtung: von der Seite, von vorne oder von hinten
		var weg := bild(tier["ziel"]) - fuss
		var steil := clampf((atan2(abs(weg.y), abs(weg.x)) - 0.55) / 0.6, 0.0, 1.0)
		breite = 1.0 - 0.3 * steil
		if weg.y < 0.0 and steil > 0.4:
			pose = "hinten"
	elif dort and aktion == "fressen":
		drehen = (0.1 + 0.06 * sin(takt * 7.0)) * (-1.0 if links else 1.0)
		skala = Vector2(1.0, 0.96)
		pose = "zu" if fmod(takt, 2.0) < 0.6 else "stehen"
	elif dort and aktion == "spielen":
		hoch = abs(sin(takt * 5.0)) * 6.0
	elif dort and aktion == "klettern":
		# Hoch auf den Kletterbaum, oben ein bisschen schaukeln, wieder runter
		var dauer: float = max(0.5, float(tier.get("dauer", 6.0)))
		var t := clampf(1.0 - tier["warte"] / dauer, 0.0, 1.0)
		var oben := clampf(minf(t, 1.0 - t) * 4.0, 0.0, 1.0)
		hoch = oben * 40.0 + sin(takt * 3.0) * 2.0 * oben
		drehen = sin(takt * 2.5) * 0.1 * oben
		if oben < 1.0:
			pose = "hinten"
	elif dort and aktion == "ruhen":
		# Hinlegen und dösen
		skala = Vector2(1.1, 0.8 + 0.015 * sin(takt * 1.8))
		pose = "zu" if fmod(takt + eigen, 7.0) < 5.0 else "stehen"
	else:
		skala = Vector2(1.0, 1.0 + 0.025 * sin(takt * 2.2))
		if b == "pfau" and fmod(takt + eigen, 14.0) < 6.0:
			pose = "rad"
		elif sin(takt * 0.45 + eigen) > 0.7:
			links = not links # schaut sich um
	# Blinzeln
	if (pose == "stehen" or pose.begins_with("lauf")) and fmod(takt * 0.9 + eigen, 4.0) < 0.13:
		pose = "zu"
	var g := TierDaten.groesse_von(art) * ts
	var boden := fuss + Vector2(0, 14.0 * g)
	if im_wasser:
		draw_arc(fuss, 20, 0, TAU, 20, Color(1, 1, 1, 0.5), 2)
	else:
		# Schatten bleibt am Boden, auch wenn das Tier springt oder klettert
		var sw := 13.0 * g * maxf(breite, 0.8) * (1.0 + 0.4 * float(pose == "rad")) / (1.0 + hoch * 0.02)
		draw_set_transform(boden, 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, sw, Color(0, 0, 0, 0.2))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	var m := Transform2D(drehen, skala, 0.0, Vector2.ZERO)
	m.origin = boden + Vector2(0, -hoch + (6.0 if im_wasser else 0.0)) - m.basis_xform(boden)
	draw_set_transform_matrix(m)
	TierDaten.zeichne_glanz(self, art, fuss, ts)
	if not TierBilder.zeichne(self, b, pose, fuss, ts, links, breite, m):
		# Bild ist noch nicht fertig: einfach direkt malen
		TierDaten.im_bild = true
		TierDaten.zeichne_koerper(self, b, fuss, g, links)
		TierDaten.im_bild = false
	TierDaten.zeichne_schmuck(self, art, fuss, ts, links)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if schlaeft:
		for i in 3:
			var t := fmod(takt * 0.35 + i / 3.0, 1.0)
			var p := fuss + Vector2(18 + t * 16, -34 - t * 30)
			draw_string_outline(_schrift, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 + t * 9), 3, Color(0.1, 0.15, 0.35, 1.0 - t))
			draw_string(_schrift, p, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 + t * 9), Color(1, 1, 1, 1.0 - t))


## Ein frei laufendes Tier, dazu Hunger-Blase oder Jagd-Zeichen.
func _zeichne_wildtier(t: Dictionary, zeit: float) -> void:
	var fuss := bild(t["pos"])
	_zeichne_tier_bewegt(t, fuss, zeit)
	if nacht:
		return
	var g := TierDaten.groesse_von(t["art"])
	if t["beute"] != 0:
		var bp := fuss + Vector2(0, -50 * g - 20 + sin(zeit * 8.0) * 3.0)
		draw_circle(bp, 11, Color(0.9, 0.15, 0.1))
		draw_string(_schrift, bp + Vector2(-11, 7), "!", HORIZONTAL_ALIGNMENT_CENTER, 22, 18, Color.WHITE)
	elif t["hunger"] > 0.7:
		_gedankenblase(fuss + Vector2(18, -50 * g - 30), "hunger", zeit)


func _im_wasser(g: Vector2) -> bool:
	var k := Vector2i(floori(g.x / KACHEL), floori(g.y / KACHEL))
	var nummer := gehege_bei(k)
	if nummer < 0:
		return false
	var i := gehege_index(nummer, k)
	return i >= 0 and gehege[nummer]["boden"][i] == "wasser"


# ---------------------------------------------------------------- Safari (nur Savanne)
# Keine Gehege: Tiere wohnen in Unterschlüpfen und laufen frei herum.
# Pflanzenfresser fressen das Gras, Löwen jagen. Gäste fahren im Jeep über die Spur.

func unterschluepfe(art := "") -> Array:
	var liste: Array = []
	var b := TierDaten.basis(art) if art != "" else ""
	for n in staende:
		if staende[n]["art"] == "unterschlupf" and (b == "" or staende[n].get("tierart", "") == b):
			liste.append(n)
	return liste


func bewohner(nummer: int) -> int:
	var n := 0
	for t in wildtiere:
		if t["heim"] == nummer:
			n += 1
	return n


func anzahl_wild(art: String) -> int:
	var b := TierDaten.basis(art)
	var n := 0
	for t in wildtiere:
		if TierDaten.basis(t["art"]) == b:
			n += 1
	return n


## Ein Unterschlupf dieser Art mit freiem Platz (-1 = keiner).
func freier_unterschlupf(art: String) -> int:
	for n in unterschluepfe(art):
		if bewohner(n) < Safari.PLATZ_JE_UNTERSCHLUPF:
			return n
	return -1


## Warum kann das Tier hier nicht einziehen? ("" = es geht)
func unterschlupf_problem(nummer: int, art: String) -> String:
	if not staende.has(nummer) or staende[nummer]["art"] != "unterschlupf":
		return "Tippe auf einen Unterschlupf."
	var tierart: String = staende[nummer].get("tierart", "")
	if tierart != "" and tierart != TierDaten.basis(art):
		return "Hier wohnen schon: %s. Jeder Unterschlupf ist nur für eine Tierart." % TierDaten.TIERE[tierart]["name"]
	if bewohner(nummer) >= Safari.PLATZ_JE_UNTERSCHLUPF:
		return "Dieser Unterschlupf ist voll (höchstens %d Tiere)." % Safari.PLATZ_JE_UNTERSCHLUPF
	return ""


func _unterschlupf_mitte(nummer: int) -> Vector2:
	var r: Rect2i = staende[nummer]["rect"]
	return (Vector2(r.position) + Vector2(r.size) * 0.5) * KACHEL


func wildtier_einsetzen(nummer: int, art: String, jung := false) -> bool:
	if unterschlupf_problem(nummer, art) != "":
		return false
	staende[nummer]["tierart"] = TierDaten.basis(art)
	var r: Rect2i = staende[nummer]["rect"]
	var start := Vector2(r.position.x + randf() * r.size.x, r.end.y + 0.4) * KACHEL
	start = _in_savanne(start)
	_wild_nr += 1
	wildtiere.append({"art": art, "pos": start, "ziel": start, "warte": randf_range(0.5, 2.0), "links": randf() < 0.5,
		"phase": "", "rest": 0.0, "babys": [], "aktion": "", "dort": false, "dauer": 0.0, "nr": _wild_nr,
		"heim": nummer, "hunger": 0.15, "jung": Safari.JUNG_DAUER if jung else 0.0,
		"baby_uhr": Safari.baby_zeit(art) * randf_range(0.5, 1.0), "beute": 0, "jagd": 0.0, "flieht": 0.0})
	queue_redraw()
	return true


## Holt alle Tiere einer Art zurück (für die Kiste).
func wildtiere_holen(art: String) -> Array:
	var b := TierDaten.basis(art)
	var arten: Array = []
	var bleiben: Array = []
	for t in wildtiere:
		if TierDaten.basis(t["art"]) == b:
			arten.append(t["art"])
		else:
			bleiben.append(t)
	wildtiere = bleiben
	return arten


## Welches frei laufende Tier ist an dieser Stelle (in Bild-Koordinaten)? -1 = keins
func wildtier_bei(bild_pos: Vector2) -> int:
	var beste := -1
	var abstand := 50.0
	for i in wildtiere.size():
		var d := bild(wildtiere[i]["pos"]).distance_to(bild_pos + Vector2(0, 15))
		if d < abstand:
			abstand = d
			beste = i
	return beste


## Hält einen Punkt in der Savanne (nicht am Rand, nicht in einem Gebäude).
func _in_savanne(p: Vector2) -> Vector2:
	p.x = clampf(p.x, KACHEL * 1.2, (BREITE - 1.2) * KACHEL)
	p.y = clampf(p.y, KACHEL * 1.2, (HOEHE - 1.2) * KACHEL)
	return p


func _frei_fuer_tiere(p: Vector2) -> bool:
	var k := Vector2i(floori(p.x / KACHEL), floori(p.y / KACHEL))
	return in_karte(k) and kachel(k) != STAND and kachel(k) != GEHEGE


## Ein neues Ziel in der Nähe des Unterschlupfs.
func _wild_ziel(tier: Dictionary) -> Vector2:
	var heim: Vector2 = _unterschlupf_mitte(tier["heim"]) if staende.has(tier["heim"]) else tier["pos"]
	for i in 8:
		var p: Vector2 = tier["pos"] + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * KACHEL * 3.0
		if p.distance_to(heim) > Safari.REVIER * KACHEL:
			p = heim + (p - heim).normalized() * Safari.REVIER * KACHEL * randf()
		p = _in_savanne(p)
		if _frei_fuer_tiere(p):
			return p
	return tier["pos"]


## Wie viel Wiese gibt es, auf der Gras wachsen kann? (1.0 = etwa die halbe Karte)
func wiese_faktor() -> float:
	var n := 0
	for i in kacheln.size():
		if kacheln[i] == GRAS:
			var q := Vector2i(i % BREITE, i / BREITE)
			if bodenarten.get(q, "gras") == "gras":
				n += 1
	return clampf(n / 330.0, 0.2, 1.6)


## Läuft jedes Bild: Gras, Hunger, Jagd, Babys, Abwandern und Bewegung.
## Gibt zurück, was passiert ist: [{"typ": "gejagt"/"baby"/"abgewandert"/"voll", ...}].
func safari_schritt(delta: float) -> Array:
	var ereignisse: Array = []
	if not safari:
		return ereignisse
	_wiese_timer -= delta
	if _wiese_timer <= 0.0:
		_wiese_timer = 3.0
		_wiese = wiese_faktor()
	# Gras wächst nach und wird gefressen
	var bedarf := 0.0
	for t in wildtiere:
		bedarf += Safari.gras_bedarf(t["art"]) * (0.5 if t["jung"] > 0.0 else 1.0)
	# Wenig Gras: Die Tiere finden weniger und werden nicht mehr ganz satt
	var satt := clampf(gras / 0.25, 0.0, 1.0)
	gras += (Safari.GRAS_WACHSEN * _wiese * (gras * (1.0 - gras) + 0.08) - Safari.GRAS_FRESSEN * bedarf * clampf(gras / 0.1, 0.0, 1.0)) * delta
	gras = clampf(gras, 0.0, 1.0)
	_abwander_pause = maxf(0.0, _abwander_pause - delta)
	# Wer jagt wen?
	var nach_nr := {}
	for t in wildtiere:
		nach_nr[t["nr"]] = t
	var gejagt_von := {} # Nummer der Beute -> Jäger
	for t in wildtiere:
		if t["beute"] != 0 and nach_nr.has(t["beute"]):
			gejagt_von[t["beute"]] = t
	var weg := {}
	var maennchen := {}
	for t in wildtiere:
		if t["jung"] <= 0.0 and TierDaten.geschlecht(t["art"]) == "m":
			maennchen[TierDaten.basis(t["art"])] = true
	# Wie viele Tiere gibt es je Art und wie viel Beute pro Löwe?
	var zaehler := {}
	var beute_zahl := 0
	var jaeger_zahl := 0
	for t in wildtiere:
		var tb := TierDaten.basis(t["art"])
		zaehler[tb] = int(zaehler.get(tb, 0)) + 1
		var tg: String = tb + TierDaten.geschlecht(t["art"])
		zaehler[tg] = int(zaehler.get(tg, 0)) + 1
		if Safari.fleischfresser(tb):
			jaeger_zahl += 1
		elif Safari.ist_beute(tb):
			beute_zahl += 1
	var neue: Array = []
	for t in wildtiere:
		if weg.has(t["nr"]):
			continue
		var b := TierDaten.basis(t["art"])
		var fleisch := Safari.fleischfresser(b)
		# Jungtiere wachsen
		if t["jung"] > 0.0:
			t["jung"] = maxf(0.0, t["jung"] - delta)
		# Hunger
		var langsam := 0.5 if nacht else 1.0
		var gier := 0.8 + fmod(t["nr"] * 0.37, 0.4) # jedes Tier hat etwas anders Hunger
		if fleisch:
			t["hunger"] = minf(1.0, t["hunger"] + Safari.LOEWE_HUNGER * delta * langsam * gier)
		else:
			t["hunger"] = clampf(t["hunger"] - delta / 40.0 * satt + Safari.PFLANZEN_HUNGER * delta * (1.0 - satt) * langsam * gier, 0.0, 1.0)
		if t["hunger"] >= 1.0 and t["beute"] == 0 and _abwander_pause <= 0.0 and int(zaehler.get(b, 0)) > 2:
			zaehler[b] = int(zaehler.get(b, 0)) - 1
			_abwander_pause = Safari.ABWANDER_PAUSE
			weg[t["nr"]] = true
			ereignisse.append({"typ": "abgewandert", "art": t["art"], "grund": "beute" if fleisch else "gras"})
			continue
		# Babys: ein sattes Weibchen mit einem Männchen in der Nähe
		# Pflanzenfresser nur, wenn genug Gras da ist, Löwen nur, wenn genug Beute da ist
		var genug := beute_zahl >= (jaeger_zahl + 1) * 4 if fleisch else gras > 0.4
		if t["jung"] <= 0.0 and t["hunger"] < 0.3 and genug and TierDaten.geschlecht(t["art"]) == "w" and maennchen.has(b):
			t["baby_uhr"] -= delta
			if t["baby_uhr"] <= 0.0:
				var heim := freier_unterschlupf(b)
				if heim < 0:
					t["baby_uhr"] = 30.0
					ereignisse.append({"typ": "voll", "art": b})
				else:
					t["baby_uhr"] = Safari.baby_zeit(b) * randf_range(0.85, 1.25)
					neue.append([heim, _baby_von(t["art"]), t["pos"]])
		# Jagd beginnen
		if fleisch and t["beute"] == 0 and t["hunger"] > Safari.JAGD_HUNGER and not nacht and t["jung"] <= 0.0 and t["warte"] <= 0.0:
			var beste: Dictionary = {}
			var abstand := INF
			for o in wildtiere:
				if weg.has(o["nr"]) or not (TierDaten.basis(o["art"]) in Safari.BEUTE[b]) or gejagt_von.has(o["nr"]):
					continue
				var ob := TierDaten.basis(o["art"])
				if int(zaehler.get(ob, 0)) <= 2 or int(zaehler.get(ob + TierDaten.geschlecht(o["art"]), 0)) <= 1:
					continue # das letzte Männchen und Weibchen einer Art verstecken sich gut
				var d: float = t["pos"].distance_to(o["pos"])
				if d < abstand:
					abstand = d
					beste = o
			if not beste.is_empty():
				t["beute"] = beste["nr"]
				t["jagd"] = 15.0
				t["aktion"] = ""
				t["dort"] = false
				gejagt_von[beste["nr"]] = t
		# Bewegung
		if t["beute"] != 0:
			var beute: Dictionary = nach_nr.get(t["beute"], {})
			t["jagd"] -= delta
			if beute.is_empty() or weg.has(beute["nr"]) or t["jagd"] <= 0.0:
				t["beute"] = 0
				t["warte"] = randf_range(5.0, 8.0)
				t["aktion"] = "ruhen"
				t["dort"] = true
				t["dauer"] = t["warte"]
				continue
			t["ziel"] = beute["pos"]
			t["links"] = bild(t["ziel"]).x < bild(t["pos"]).x
			t["pos"] = t["pos"].move_toward(t["ziel"], 72.0 * delta)
			if t["pos"].distance_to(beute["pos"]) < 20.0:
				weg[beute["nr"]] = true
				zaehler[TierDaten.basis(beute["art"])] = int(zaehler.get(TierDaten.basis(beute["art"]), 0)) - 1
				var bg: String = TierDaten.basis(beute["art"]) + TierDaten.geschlecht(beute["art"])
				zaehler[bg] = int(zaehler.get(bg, 0)) - 1
				beute_zahl -= 1
				effekt_staub(Rect2i(Vector2i(floori(beute["pos"].x / KACHEL), floori(beute["pos"].y / KACHEL)), Vector2i.ONE))
				ereignisse.append({"typ": "gejagt", "jaeger": t["art"], "beute": beute["art"]})
				t["hunger"] = 0.0
				t["beute"] = 0
				t["aktion"] = "fressen"
				t["dort"] = true
				t["warte"] = 8.0
				t["dauer"] = 8.0
			continue
		if gejagt_von.has(t["nr"]) and not nacht:
			var jaeger: Dictionary = gejagt_von[t["nr"]]
			if jaeger["pos"].distance_to(t["pos"]) < KACHEL * 3.5:
				# Weglaufen!
				t["warte"] = 0.0
				t["aktion"] = ""
				t["dort"] = false
				var fort: Vector2 = (t["pos"] - jaeger["pos"]).normalized()
				t["ziel"] = _in_savanne(t["pos"] + fort * 120.0)
				t["links"] = bild(t["ziel"]).x < bild(t["pos"]).x
				t["pos"] = t["pos"].move_toward(t["ziel"], 60.0 * delta)
				t["flieht"] = 0.5
				continue
		t["flieht"] = maxf(0.0, t["flieht"] - delta)
		if nacht:
			continue # nachts wird geschlafen
		if t["warte"] > 0.0:
			t["warte"] -= delta
			continue
		if t["pos"].distance_to(t["ziel"]) < 2.0:
			var wurf := randf()
			t["aktion"] = ""
			t["dort"] = false
			if not fleisch and wurf < 0.35 and gras > 0.1:
				t["aktion"] = "fressen" # grasen
				t["dort"] = true
				t["links"] = randf() < 0.5
				t["warte"] = randf_range(3.0, 6.0)
			elif wurf < (0.6 if fleisch else 0.47):
				t["aktion"] = "ruhen"
				t["dort"] = true
				t["warte"] = randf_range(5.0, 10.0)
			else:
				t["ziel"] = _wild_ziel(t)
				t["warte"] = randf_range(0.5, 2.5)
			t["dauer"] = t["warte"]
			continue
		t["links"] = bild(t["ziel"]).x < bild(t["pos"]).x
		var tempo := 22.0 if b in ["elefant", "nashorn", "nilpferd"] else (36.0 if b == "strauss" else 28.0)
		t["pos"] = t["pos"].move_toward(t["ziel"], tempo * delta)
	if not weg.is_empty():
		var bleiben: Array = []
		for t in wildtiere:
			if not weg.has(t["nr"]):
				bleiben.append(t)
		wildtiere = bleiben
	for n in neue:
		if wildtier_einsetzen(n[0], n[1], true):
			wildtiere.back()["pos"] = _in_savanne(n[2] + Vector2(randf_range(-10, 10), randf_range(-10, 10)))
			wildtiere.back()["ziel"] = wildtiere.back()["pos"]
			ereignisse.append({"typ": "baby", "art": n[1]})
	for e in ereignisse:
		safari_statistik[e["typ"]] = int(safari_statistik.get(e["typ"], 0)) + 1
	_oeko_timer -= delta
	if _oeko_timer <= 0.0:
		_oeko_timer = 1.0
		_oeko_wert = int(oeko_bericht()["wert"])
	return ereignisse


## Wie glücklich ist ein frei laufendes Tier? Satt sein und ein gutes Ökosystem zählen.
func wild_glueck(t: Dictionary) -> int:
	return clampi(roundi(0.6 * (100.0 - t["hunger"] * 100.0) + 0.4 * _oeko_wert), 0, 100)


func safari_glueck() -> float:
	if wildtiere.is_empty():
		return 0.0
	var summe := 0.0
	for t in wildtiere:
		summe += wild_glueck(t)
	return summe / wildtiere.size()


## Alles über das Ökosystem: Gras, Tiere je Art, Gleichgewicht und Tipps.
func oeko_bericht() -> Dictionary:
	var arten := {}
	var pflanzen := 0
	var fleisch := 0
	var beute := 0
	var hunger_p := 0.0
	var hunger_f := 0.0
	for t in wildtiere:
		var b := TierDaten.basis(t["art"])
		if not arten.has(b):
			arten[b] = {"anzahl": 0, "jung": 0, "hunger": 0.0, "plaetze": unterschluepfe(b).size() * Safari.PLATZ_JE_UNTERSCHLUPF}
		arten[b]["anzahl"] += 1
		arten[b]["hunger"] += t["hunger"]
		if t["jung"] > 0.0:
			arten[b]["jung"] += 1
		if Safari.fleischfresser(b):
			fleisch += 1
			hunger_f += t["hunger"]
		else:
			pflanzen += 1
			hunger_p += t["hunger"]
			if Safari.ist_beute(b):
				beute += 1
	for b in arten:
		arten[b]["hunger"] /= arten[b]["anzahl"]
	# Leere Unterschlüpfe zeigen wir auch
	for n in unterschluepfe():
		var ta: String = staende[n].get("tierart", "")
		if ta != "" and not arten.has(ta):
			arten[ta] = {"anzahl": 0, "jung": 0, "hunger": 0.0, "plaetze": unterschluepfe(ta).size() * Safari.PLATZ_JE_UNTERSCHLUPF}
	var tipps: Array = []
	var wert := 0.0
	if wildtiere.is_empty():
		tipps.append("Baue einen Unterschlupf und setze Tiere aus der Kiste ein.")
	else:
		var gras_punkte := clampf(gras / 0.4, 0.0, 1.0)
		var satt := 1.0 - (hunger_p + hunger_f) / wildtiere.size()
		var gleich := 0.7
		if fleisch > 0:
			gleich = clampf(float(beute) / (fleisch * 4.0), 0.0, 1.0)
		elif pflanzen >= 4:
			gleich = 0.6
		var vielfalt := clampf(arten.size() / 4.0, 0.0, 1.0)
		wert = 100.0 * (0.3 * gras_punkte + 0.3 * satt + 0.25 * gleich + 0.15 * vielfalt)
		if gras < 0.3 and pflanzen > 0:
			tipps.append("Das Gras wird knapp! Es gibt zu viele Pflanzenfresser. Ein Löwe hilft, oder hole Tiere in die Kiste.")
		elif gras > 0.85 and pflanzen > 0:
			tipps.append("Es gibt viel Gras: Hier ist noch Platz für mehr Pflanzenfresser.")
		if fleisch > 0 and hunger_f / fleisch > 0.6:
			tipps.append("Die Löwen haben Hunger! Es gibt zu wenig Beute (Zebras, Strauße, Büffel, Giraffen, Flamingos).")
		elif fleisch > 0 and beute < fleisch * 3:
			tipps.append("Zu viele Löwen für so wenig Beute. Mehr Beutetiere oder weniger Löwen!")
		if fleisch == 0 and pflanzen >= 6:
			tipps.append("Ohne Fleischfresser vermehren sich die Pflanzenfresser immer weiter und fressen das Gras weg.")
		for b in arten:
			if arten[b]["anzahl"] >= arten[b]["plaetze"] and arten[b]["plaetze"] > 0 and arten[b]["anzahl"] >= 2:
				tipps.append("Der Unterschlupf für %s ist voll. Ohne Platz gibt es keine Babys." % TierDaten.TIERE[b]["name"])
				break
		if tipps.is_empty():
			tipps.append("Dein Ökosystem ist im Gleichgewicht. Toll!")
	return {"gras": gras, "arten": arten, "pflanzen": pflanzen, "fleisch": fleisch, "beute": beute, "wert": roundi(wert), "tipps": tipps}


## Gäste kommen nur, wenn es eine Spur gibt, auf der man die Tiere sehen kann.
func safari_attraktivitaet() -> int:
	var spur := 0
	for i in distanz.size():
		if distanz[i] > 0:
			spur += 1
	if spur < 6:
		return 0
	var punkte := 0.0
	var arten := {}
	for t in wildtiere:
		var w := float(TierDaten.wert_von(t["art"])) * (0.5 if t["jung"] > 0.0 else 1.0)
		var b := TierDaten.basis(t["art"])
		if not arten.has(b):
			arten[b] = true
			w += 3.0
		punkte += w * (0.4 + 0.6 * wild_glueck(t) / 100.0)
	return roundi(punkte)


## Alte Savanne mit Gehegen und Ständen wird zur Safari. Gibt zurück, was erstattet wurde.
func safari_umbau() -> Dictionary:
	var tiere: Array = []
	var fische: Array = []
	var geld := 0
	for nummer in gehege.keys():
		var e := abreissen(gehege_felder(nummer)[0])
		tiere.append_array(e.get("tiere", []))
		geld += 300
	for t in ausbrecher:
		tiere.append(t["art"])
	ausbrecher.clear()
	for nummer in staende.keys():
		var art: String = staende[nummer]["art"]
		if TierDaten.bau_daten(art).get("safari", "") != "nein":
			continue
		var e := abreissen(staende[nummer]["rect"].position)
		fische.append_array(e.get("fische", []))
		geld += int(TierDaten.bau_daten(art)["preis"])
	# Wege werden zur Jeep-Spur, Graspfade verschwinden
	for q in pfade.keys():
		_setze(q, GRAS)
	pfade.clear()
	muell.clear()
	personal.clear()
	gaeste.clear()
	berechne_distanz()
	queue_redraw()
	return {"tiere": tiere, "fische": fische, "geld": geld}


## Ein Jeep fährt ein Stück. false = er hat die Safari verlassen.
func _jeep_bewegen(gast: Dictionary, delta: float) -> bool:
	gast["rest"] -= delta
	if gast["rest"] <= 0.0:
		gast["geht"] = true
	gast["blase_zeit"] = maxf(0.0, gast.get("blase_zeit", 0.0) - delta)
	if gast["blase_zeit"] <= 0.0:
		gast["blase"] = ""
	if gast["staunen"] > 0.0:
		gast["staunen"] -= delta
		return true
	gast["langweile"] += delta
	if gast["langweile"] > 20.0:
		gast["laune"] -= 0.01 * delta
		_beschweren(gast, "keine_tiere")
	gast["laune"] = clampf(gast["laune"], 0.0, 1.0)
	gast["t"] += delta * GAST_TEMPO * Safari.JEEP_TEMPO
	gast["schritt"] += delta * 8.0
	if gast["t"] < 1.0:
		return true
	gast["t"] = 0.0
	if gast["nach"] != gast["von"]:
		gast["vorher"] = gast["von"]
	gast["von"] = gast["nach"]
	if kachel(gast["von"]) != WEG or (gast["geht"] and not erreichbar(gast["von"])):
		return false
	_jeep_schaut(gast)
	var ziel = _naechstes_ziel(gast)
	if ziel == null:
		return false
	gast["nach"] = ziel
	return true


## Die Fahrgäste schauen sich um: Neue Tierarten machen gute Laune, eine Jagd ist aufregend.
func _jeep_schaut(gast: Dictionary) -> void:
	var hier := mitte_von(gast["von"])
	var gesehen: Dictionary = gast["gesehen"]
	for t in wildtiere:
		if t["pos"].distance_to(hier) > KACHEL * 3.5:
			continue
		gast["langweile"] = 0.0
		var b := TierDaten.basis(t["art"])
		if t["beute"] != 0 and not gesehen.has("jagd"):
			gesehen["jagd"] = true
			gast["laune"] += 0.12
			gast["blase"] = "!"
			gast["blase_zeit"] = 2.5
			gast["staunen"] = 2.0
			return
		if not gesehen.has(b):
			gesehen[b] = true
			var gl := wild_glueck(t)
			if gl < 35:
				gast["laune"] -= 0.04
				gast["blase"] = "traurig"
			else:
				gast["laune"] += 0.05 + 0.07 * gl / 100.0 + (0.04 if t["jung"] > 0.0 else 0.0)
				gast["blase"] = ["herz", "stern", "!", "herz"][randi() % 4]
			gast["blase_zeit"] = 2.0
			if randf() < 0.6:
				gast["staunen"] = randf_range(1.2, 2.2)
			return


## Ein Safari-Jeep: kantiger Geländewagen mit Überrollbügel und Fahrgästen.
func _zeichne_jeep(gast: Dictionary, pos: Vector2, richtung: Vector2) -> void:
	var links: bool = richtung.x < -0.1 if absf(richtung.x) > 0.1 else bool(gast.get("links", false))
	gast["links"] = links
	var s := -1.0 if links else 1.0
	var faehrt: bool = gast["staunen"] <= 0.0
	var wackeln := sin(gast["schritt"] * 3.0) * 1.2 if faehrt else 0.0
	var o := pos + Vector2(0, 6)
	# Schatten
	draw_set_transform(o + Vector2(0, 14), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 46, Color(0, 0, 0, 0.22))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x * s, y + wackeln)
	var lack: Color = gast["farbe"]
	var dunkel := lack.darkened(0.3)
	# Fahrgäste (sitzen hinter der Bordwand)
	var insassen: Array = gast["insassen"]
	for i in insassen.size():
		var x := -22.0 + i * 15.0
		var kopf: Vector2 = p.call(x, -36)
		draw_rect(Rect2(kopf + Vector2(-6, 4), Vector2(12, 12)), insassen[i][0])
		draw_circle(kopf, 6.5, insassen[i][1])
		if i == insassen.size() - 1:
			draw_rect(Rect2(kopf + Vector2(-8, -7), Vector2(16, 4)), Color(0.75, 0.62, 0.38)) # Safarihut
			draw_rect(Rect2(kopf + Vector2(-5, -11), Vector2(10, 5)), Color(0.75, 0.62, 0.38))
	# Karosserie
	var koerper := PackedVector2Array([p.call(-40, -6), p.call(-40, -26), p.call(14, -26), p.call(22, -18), p.call(40, -16), p.call(40, -6)])
	draw_colored_polygon(koerper, lack)
	draw_polyline(koerper + PackedVector2Array([koerper[0]]), dunkel, 2.0)
	draw_line(p.call(-40, -16), p.call(40, -12), dunkel, 1.5)
	# Motorhaube und Scheinwerfer
	draw_circle(p.call(37, -12), 3.0, Color(1.0, 0.95, 0.6))
	# Windschutzscheibe und Überrollbügel
	draw_line(p.call(14, -26), p.call(10, -44), Color(0.25, 0.25, 0.28), 3.0)
	draw_line(p.call(10, -44), p.call(-38, -44), Color(0.25, 0.25, 0.28), 3.0)
	draw_line(p.call(-38, -44), p.call(-38, -26), Color(0.25, 0.25, 0.28), 3.0)
	draw_line(p.call(14, -26), p.call(18, -38), Color(0.75, 0.88, 0.95, 0.8), 4.0)
	# Ersatzrad hinten
	draw_circle(p.call(-43, -16), 7.0, Color(0.15, 0.15, 0.15))
	# Räder
	for x in [-25.0, 25.0]:
		var rp: Vector2 = p.call(x, -6) - Vector2(0, wackeln)
		var dreh: float = gast["schritt"] * 2.0 * s
		draw_circle(rp, 9.0, Color(0.13, 0.13, 0.13))
		draw_circle(rp, 4.0, Color(0.7, 0.7, 0.72))
		draw_line(rp, rp + Vector2(cos(dreh), sin(dreh)) * 7.0, Color(0.4, 0.4, 0.4), 2.0)
	# Staub beim Fahren
	if faehrt:
		for i in 3:
			var t := fmod(gast["schritt"] * 0.4 + i / 3.0, 1.0)
			draw_circle(p.call(-48 - t * 26, -4 - t * 10), 4.0 + t * 7.0, Color(0.85, 0.75, 0.55, 0.45 * (1.0 - t)))
	if gast["blase"] != "":
		var bm := pos + Vector2(0, -78)
		draw_circle(bm, 15, Color(1, 1, 1, 0.95))
		if gast["blase"] == "!":
			draw_string(_schrift, bm + Vector2(-15, 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 30, 22, Color(0.9, 0.2, 0.1))
		elif gast["blase"] == "herz":
			_herz(bm, 0.55, Color(1.0, 0.3, 0.45))
		elif gast["blase"] == "stern":
			_stern(bm, 10, Color(1.0, 0.8, 0.1))
		else:
			Symbole.beduerfnis(self, gast["blase"], bm, 0.9)


## Ein Unterschlupf: runde Hütte mit Strohdach, davor ein Schild mit der Tierart.
func _zeichne_unterschlupf(pr: Rect2, nummer: int, zeit: float) -> void:
	var m := bild(pr.get_center()) + Vector2(0, 6)
	draw_set_transform(m + Vector2(0, 10), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 62, Color(0, 0, 0, 0.18))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Lehmwand
	var wand := Color(0.72, 0.5, 0.32)
	draw_set_transform(m, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 50, wand.darkened(0.15))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(m + Vector2(-50, -42), Vector2(100, 42)), wand)
	draw_set_transform(m + Vector2(0, -42), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 50, wand)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Eingang
	draw_set_transform(m + Vector2(0, -12), 0.0, Vector2(1.0, 1.4))
	draw_circle(Vector2.ZERO, 14, Color(0.18, 0.11, 0.06))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_rect(Rect2(m + Vector2(-14, -12), Vector2(28, 18)), Color(0.18, 0.11, 0.06))
	# Strohdach
	var spitze := m + Vector2(0, -112)
	var dach := PackedVector2Array([spitze, m + Vector2(64, -38), m + Vector2(0, -24), m + Vector2(-64, -38)])
	draw_colored_polygon(dach, Color(0.86, 0.72, 0.38))
	for i in 9:
		var u := -60.0 + i * 15.0
		draw_line(spitze, m + Vector2(u, -34 + absf(u) * -0.06), Color(0.68, 0.52, 0.24), 1.5)
	draw_polyline(PackedVector2Array([m + Vector2(64, -38), m + Vector2(0, -24), m + Vector2(-64, -38)]), Color(0.6, 0.45, 0.2), 3.0)
	# Schild mit dem Tier
	var tierart: String = staende[nummer].get("tierart", "")
	var sp := m + Vector2(56, -6)
	draw_line(sp, sp + Vector2(0, -34), Color(0.4, 0.27, 0.15), 3.0)
	draw_circle(sp + Vector2(0, -44), 17, Color(0.95, 0.9, 0.78))
	draw_arc(sp + Vector2(0, -44), 17, 0, TAU, 20, Color(0.4, 0.27, 0.15), 2.0)
	if tierart != "":
		var tg := 0.55 / TierDaten.groesse_von(tierart)
		TierBilder.zeichne(self, tierart, "stehen", sp + Vector2(0, -50), tg, false)
	else:
		draw_string(_schrift, sp + Vector2(-17, -37), "?", HORIZONTAL_ALIGNMENT_CENTER, 34, 20, Color(0.4, 0.27, 0.15))


# ---------------------------------------------------------------- Speichern

func als_daten() -> Dictionary:
	var liste := []
	for nummer in gehege:
		var r: Rect2i = gehege[nummer]["rect"]
		var arten := []
		var zustand := []
		# Ausgebüxte Tiere werden so gespeichert, als wären sie schon wieder im Gehege
		var alle: Array = gehege[nummer]["tiere"].duplicate()
		for t in ausbrecher:
			if t["aus_gehege"] == nummer:
				alle.append(t)
		for tier in alle:
			arten.append(tier["art"])
			var z := {"phase": tier["phase"], "rest": tier["rest"], "babys": tier["babys"]}
			if tier.get("krank", false):
				z["krank"] = true
			zustand.append(z)
		var form_text := ""
		if gehege_flaeche(nummer) != r.size.x * r.size.y:
			for f in gehege[nummer]["form"]:
				form_text += str(f)
		liste.append({"x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y, "form": form_text, "tiere": arten, "futter": gehege[nummer]["futter"],
			"spielzeug": gehege[nummer]["spielzeug"], "automat": gehege[nummer]["automat"],
			"brut": gehege[nummer]["brut"], "paarung": gehege[nummer]["paarung"], "zustand": zustand,
			"boden": gehege[nummer]["boden"], "objekte": _objekte_als_liste(nummer), "mist": gehege[nummer]["mist"], "neu": neuheit(nummer)})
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
		if staende[nummer].get("kaputt", false):
			eintrag["kaputt"] = true
		if staende[nummer].has("tierart"):
			eintrag["tierart"] = staende[nummer]["tierart"]
		if staende[nummer].has("plaetze"):
			eintrag["plaetze"] = staende[nummer]["plaetze"]
		stand_liste.append(eintrag)
	var personal_liste := []
	for f in personal:
		personal_liste.append(f["typ"])
	var muell_liste := []
	for q in muell:
		muell_liste.append([q.x, q.y, muell[q]])
	var pfad_liste := []
	for q in pfade:
		pfad_liste.append(idx(q))
	var boden_liste := []
	for q in bodenarten:
		boden_liste.append([idx(q), bodenarten[q]])
	var wild_liste := []
	for t in wildtiere:
		var r: Rect2i = staende[t["heim"]]["rect"] if staende.has(t["heim"]) else Rect2i()
		wild_liste.append({"art": t["art"], "x": t["pos"].x, "y": t["pos"].y, "heim": [r.position.x, r.position.y],
			"hunger": t["hunger"], "jung": t["jung"], "baby_uhr": t["baby_uhr"]})
	return {"safari": wild_liste, "gras": gras, "wege": wege, "pfade": pfad_liste, "boden": boden_liste, "gehege": liste, "baeume": baum_liste, "staende": stand_liste,
		"personal": personal_liste, "muell": muell_liste, "zufriedenheit": zufriedenheit, "beschwerden": beschwerden}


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
	for b in d.get("boden", []):
		if b is Array and b.size() == 2 and Gestaltung.BODEN.has(str(b[1])) and int(b[0]) >= 0 and int(b[0]) < kacheln.size():
			bodenarten[Vector2i(int(b[0]) % BREITE, int(b[0]) / BREITE)] = str(b[1])
	for i in d.get("pfade", []):
		if int(i) >= 0 and int(i) < kacheln.size() and kacheln[int(i)] == WEG:
			pfade[Vector2i(int(i) % BREITE, int(i) / BREITE)] = true
	for g in d.get("gehege", []):
		var gr := Rect2i(int(g["x"]), int(g["y"]), int(g.get("w", GEHEGE_GROESSE)), int(g.get("h", GEHEGE_GROESSE)))
		var form_text := str(g.get("form", ""))
		var felder: Array = []
		for y in gr.size.y:
			for x in gr.size.x:
				var i := y * gr.size.x + x
				if form_text.length() != gr.size.x * gr.size.y or form_text[i] == "1":
					felder.append(gr.position + Vector2i(x, y))
		var nummer := gehege_bauen_felder(felder)
		if nummer >= 0:
			gehege[nummer]["futter"] = float(g.get("futter", 1.0))
			gehege[nummer]["spielzeug"] = bool(g.get("spielzeug", false))
			gehege[nummer]["automat"] = bool(g.get("automat", false))
			gehege[nummer]["brut"] = bool(g.get("brut", false))
			gehege[nummer]["paarung"] = float(g.get("paarung", 0.0))
			gehege[nummer]["mist"] = clampf(float(g.get("mist", 0.0)), 0.0, 1.0)
			gehege[nummer]["neu"] = clampf(float(g.get("neu", 1.0)), NEUHEIT_MIN, NEUHEIT_MAX)
			var boden: Array = g.get("boden", [])
			if boden.size() == gehege_kacheln(nummer):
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
					continue
				if k < zustand.size() and zustand[k] is Dictionary and bool(zustand[k].get("krank", false)):
					gehege[nummer]["tiere"].back()["krank"] = true
				if k < zustand.size() and zustand[k] is Dictionary and gehege[nummer]["brut"]:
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
			if bool(st.get("kaputt", false)):
				staende[nummer]["kaputt"] = true
			if art == "unterschlupf" and TierDaten.TIERE.has(str(st.get("tierart", ""))):
				staende[nummer]["tierart"] = str(st["tierart"])
			if staende[nummer].has("plaetze") and st.get("plaetze") is Array:
				var liste: Array = st["plaetze"]
				for i in mini(liste.size(), Haeuser.PLAETZE):
					var pl = liste[i]
					if pl is Dictionary and Haeuser.daten(art).has(str(pl.get("art", ""))):
						staende[nummer]["plaetze"][i] = {"art": str(pl["art"]), "wachs": clampf(float(pl.get("wachs", 0.0)), 0.0, 1.0)}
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
	if safari:
		gras = clampf(float(d.get("gras", 0.8)), 0.0, 1.0)
		for w in d.get("safari", []):
			if not (w is Dictionary) or not TierDaten.gueltig(str(w.get("art", ""))):
				continue
			var art := TierDaten.mit_geschlecht(str(w["art"]))
			var heim_xy: Array = w.get("heim", [-1, -1])
			var heim := stand_bei(Vector2i(int(heim_xy[0]), int(heim_xy[1]))) if heim_xy.size() == 2 else -1
			if heim < 0 or staende[heim]["art"] != "unterschlupf" or unterschlupf_problem(heim, art) != "":
				heim = freier_unterschlupf(art)
			if heim < 0 or not wildtier_einsetzen(heim, art):
				abgelehnt.append(art)
				continue
			var t: Dictionary = wildtiere.back()
			t["pos"] = _in_savanne(Vector2(float(w.get("x", t["pos"].x)), float(w.get("y", t["pos"].y))))
			t["ziel"] = t["pos"]
			t["hunger"] = clampf(float(w.get("hunger", 0.2)), 0.0, 0.95)
			t["jung"] = clampf(float(w.get("jung", 0.0)), 0.0, Safari.JUNG_DAUER)
			t["baby_uhr"] = float(w.get("baby_uhr", t["baby_uhr"]))
	for typ in d.get("personal", []):
		if PERSONAL.has(str(typ)):
			personal_einstellen(str(typ))
	for m in d.get("muell", []):
		if m is Array and m.size() == 3:
			var q := Vector2i(int(m[0]), int(m[1]))
			if kachel(q) == WEG:
				muell[q] = clampi(int(m[2]), 1, 3)
	zufriedenheit = clampf(float(d.get("zufriedenheit", 70.0)), 0.0, 100.0)
	var b = d.get("beschwerden", {})
	if b is Dictionary:
		for k in b:
			if BESCHWERDE_TEXT.has(str(k)):
				beschwerden[str(k)] = float(b[k])
	_laedt = false
	queue_redraw()
	return abgelehnt

