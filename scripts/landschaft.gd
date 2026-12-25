class_name Landschaft
extends RefCounted
## Boden, Wege und Bäume der Karte: Gras mit Halmen und Blümchen, gepflasterte Wege,
## verschiedene Baumarten, die sich im Wind wiegen.

const K := 64 # Kachelgröße (wie ZooWelt.KACHEL)


## Eine feste "Zufallszahl" zwischen 0 und 1 für eine Kachel (immer gleich).
static func h(x: int, y: int, k: int = 0) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233 + k * 37.719) * 43758.5453, 1.0)


# ---------------------------------------------------------------- Boden

## Malt den Boden: Rand, Gras und Wege. Wird nur neu gemalt, wenn sich etwas ändert.
## "bereich" = nur diese Kacheln malen (leer = alle).
static func zeichne_boden(z: CanvasItem, welt, bereich := Rect2i()) -> void:
	if bereich.size == Vector2i.ZERO:
		bereich = Rect2i(0, 0, welt.BREITE, welt.HOEHE)
	bereich = bereich.intersection(Rect2i(0, 0, welt.BREITE, welt.HOEHE))
	var x0 := bereich.position.x
	var x1 := bereich.end.x
	var y0 := bereich.position.y
	var y1 := bereich.end.y
	var flaeche := Rect2(Vector2(bereich.position) * K, Vector2(bereich.size) * K).grow(K * 2)
	var biom: int = welt.biom
	var karte: Dictionary = TierDaten.KARTEN[biom]
	var hell: Color = karte["gras"][0]
	var dunkel: Color = karte["gras"][1]
	if welt.safari:
		# Safari: Viel Gras = saftig, abgefressen = braune Erde
		var g: float = roundi(welt.gras * 8.0) / 8.0
		hell = Color(0.66, 0.53, 0.34).lerp(Color(0.74, 0.74, 0.38), g)
		dunkel = hell.darkened(0.05)
	var groesse: Vector2 = Vector2(welt.BREITE, welt.HOEHE) * K
	z.draw_rect(Rect2(Vector2(-4000, -4000), groesse + Vector2(8000, 8000)), karte["aussen"])
	# Gras
	for y in range(y0, y1):
		for x in range(x0, x1):
			var r := Rect2(Vector2(x, y) * K, Vector2(K, K))
			z.draw_rect(r, hell.lerp(dunkel, 0.35 + h(x, y) * 0.3))
	# Große weiche Flecken, damit man keine Kästchen sieht
	for i in 70:
		var m := Vector2(h(i, 1, 3) * groesse.x, h(i, 2, 3) * groesse.y)
		if not flaeche.grow(120).has_point(m):
			continue
		var rad := 40.0 + h(i, 3, 3) * 70.0
		var farbe := dunkel.darkened(0.06) if i % 2 == 0 else hell.lightened(0.05)
		_ellipse(z, m, Vector2(rad * 1.5, rad), Color(farbe, 0.45))
	# Gemalter Boden (Erde, Sand, Stein ...)
	for q in welt.bodenarten:
		if not bereich.grow(1).has_point(q):
			continue
		var art_q: int = welt.kacheln[welt.idx(q)]
		if art_q == welt.GRAS or (art_q == welt.WEG and welt.pfade.has(q)):
			Gestaltung.zeichne_boden(z, welt.bodenarten[q], Rect2(Vector2(q) * K, Vector2(K, K)), q.x, q.y, [], 0.0)
	# Kleinkram auf dem Gras
	for y in range(y0, y1):
		for x in range(x0, x1):
			var art: int = welt.kacheln[welt.idx(Vector2i(x, y))]
			if art != welt.GRAS and not (art == welt.WEG and welt.pfade.has(Vector2i(x, y))):
				continue
			if welt.bodenarten.has(Vector2i(x, y)):
				continue
			_gras_details(z, biom, x, y, hell, dunkel)
	# Wege
	for y in range(y0, y1):
		for x in range(x0, x1):
			var p := Vector2i(x, y)
			if welt.kacheln[welt.idx(p)] == welt.WEG:
				if welt.pfade.has(p):
					_pfad(z, welt, p, biom, hell, dunkel)
				elif welt.safari:
					_spur(z, welt, p, hell)
				else:
					_weg(z, welt, p, biom)
	# (Die Hecke am Rand malt die Welt selbst, weil sie aufrecht steht.)


static func _gras_details(z: CanvasItem, biom: int, x: int, y: int, hell: Color, dunkel: Color) -> void:
	var o := Vector2(x, y) * K
	match biom:
		0, 3:
			var halm := dunkel.darkened(0.25) if biom == 0 else dunkel.darkened(0.3)
			for k in 3:
				var p := o + Vector2(8 + h(x, y, k + 10) * 48, 10 + h(x, y, k + 20) * 46)
				_buschel(z, p, halm, 1.0)
			var wurf := h(x, y, 30)
			if biom == 0 and wurf < 0.22:
				var farben := [Color(1, 1, 1), Color(1, 0.88, 0.25), Color(1, 0.55, 0.7), Color(0.7, 0.6, 1.0)]
				var f: Color = farben[int(h(x, y, 31) * 4) % 4]
				var p := o + Vector2(10 + h(x, y, 32) * 44, 10 + h(x, y, 33) * 44)
				for k in 5:
					var w := TAU * k / 5.0
					z.draw_circle(p + Vector2(cos(w), sin(w)) * 2.6, 2.0, f)
				z.draw_circle(p, 1.6, Color(1, 0.7, 0.2))
			elif biom == 3 and wurf < 0.3:
				var p := o + Vector2(10 + h(x, y, 32) * 44, 10 + h(x, y, 33) * 44)
				_blatt(z, p, -1.2 + h(x, y, 34), 14, dunkel.darkened(0.2))
				_blatt(z, p, -2.2 + h(x, y, 35), 12, dunkel.lightened(0.1))
				if wurf < 0.08:
					z.draw_circle(p + Vector2(0, -6), 3, Color(1, 0.35, 0.3))
			elif wurf > 0.93:
				_steinchen(z, o + Vector2(14 + h(x, y, 36) * 36, 14 + h(x, y, 37) * 36), Color(0.6, 0.6, 0.58))
		1: # Savanne: trockene Halme und Kiesel
			for k in 2:
				var p := o + Vector2(8 + h(x, y, k + 10) * 48, 10 + h(x, y, k + 20) * 46)
				_buschel(z, p, Color(0.68, 0.58, 0.28), 1.2)
			if h(x, y, 30) < 0.2:
				_steinchen(z, o + Vector2(14 + h(x, y, 36) * 36, 14 + h(x, y, 37) * 36), Color(0.7, 0.58, 0.42))
			if h(x, y, 31) < 0.06:
				_trockenbusch(z, o + Vector2(32, 40))
		2: # Eiswelt: Glitzern und kleine Schneewehen
			if h(x, y, 30) < 0.35:
				var p := o + Vector2(10 + h(x, y, 32) * 44, 10 + h(x, y, 33) * 44)
				_ellipse(z, p, Vector2(14, 5), Color(1, 1, 1, 0.75))
				_ellipse(z, p + Vector2(0, 3), Vector2(13, 2.5), Color(0.75, 0.84, 0.95, 0.6))
			for k in 2:
				var p := o + Vector2(6 + h(x, y, k + 10) * 52, 6 + h(x, y, k + 20) * 52)
				z.draw_circle(p, 1.4, Color(0.7, 0.85, 1.0))
			if h(x, y, 31) > 0.95:
				_steinchen(z, o + Vector2(20 + h(x, y, 36) * 24, 20 + h(x, y, 37) * 24), Color(0.55, 0.6, 0.66))


## Ein Weg-Stück. Je nach Karte: Pflaster, roter Sand, Steinplatten oder Holzbohlen.
static func _weg(z: CanvasItem, welt, p: Vector2i, biom: int) -> void:
	var o := Vector2(p) * K
	var r := Rect2(o, Vector2(K, K))
	var fuge: Color
	var stein: Color
	match biom:
		1:
			fuge = Color(0.7, 0.5, 0.36)
			stein = Color(0.86, 0.66, 0.48)
		2:
			fuge = Color(0.55, 0.6, 0.66)
			stein = Color(0.76, 0.8, 0.85)
		3:
			fuge = Color(0.36, 0.24, 0.14)
			stein = Color(0.62, 0.44, 0.26)
		_:
			fuge = Color(0.7, 0.6, 0.44)
			stein = Color(0.87, 0.79, 0.6)
	z.draw_rect(r, fuge)
	if biom == 3:
		# Holzbohlen, quer zur Laufrichtung
		var waagrecht: bool = welt.kachel(p + Vector2i.LEFT) == welt.WEG or welt.kachel(p + Vector2i.RIGHT) == welt.WEG
		if welt.kachel(p + Vector2i.UP) == welt.WEG or welt.kachel(p + Vector2i.DOWN) == welt.WEG:
			waagrecht = false
		for i in 4:
			var f := stein.lerp(stein.darkened(0.15), h(p.x, p.y, i))
			var bohle := Rect2(o + Vector2(1, i * 16 + 1), Vector2(K - 2, 14)) if not waagrecht else Rect2(o + Vector2(i * 16 + 1, 1), Vector2(14, K - 2))
			z.draw_rect(bohle, f)
			var a := bohle.position + Vector2(5, 5) if not waagrecht else bohle.position + Vector2(5, 5)
			z.draw_circle(a, 1.4, fuge)
			z.draw_circle(bohle.end - Vector2(5, 5), 1.4, fuge)
	else:
		# Pflastersteine in versetzten Reihen
		var reihen := 4
		var hoehe := K / float(reihen)
		for i in reihen:
			var versatz := (hoehe * 0.5) if (i + p.y * reihen) % 2 == 1 else 0.0
			var x := -versatz
			var k := 0
			while x < K:
				var breite := hoehe * (1.0 + h(p.x * 7 + k, p.y * 5 + i, 4) * 0.5)
				var links: float = max(x, 0.0)
				var rechts: float = min(x + breite, K)
				if rechts - links > 4:
					var f := stein.lerp(stein.darkened(0.12), h(p.x * 3 + k, p.y * 11 + i, 5))
					z.draw_rect(Rect2(o + Vector2(links + 1.5, i * hoehe + 1.5), Vector2(rechts - links - 3, hoehe - 3)), f)
					z.draw_line(o + Vector2(links + 2.5, i * hoehe + 2.5), o + Vector2(rechts - 3, i * hoehe + 2.5), f.lightened(0.15), 1.5)
				x += breite
				k += 1
	# Bordsteine, wo der Weg aufhört
	var kante := fuge.darkened(0.2) if biom != 3 else Color(0.3, 0.2, 0.1)
	var schnee := biom == 2
	for richtung in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if welt.kachel(p + richtung) == welt.WEG:
			continue
		if welt.ist_tor_oder_eingang(p) and welt.aussen_richtung(p) == richtung:
			continue
		var streifen: Rect2
		match richtung:
			Vector2i.UP:
				streifen = Rect2(o, Vector2(K, 6))
			Vector2i.DOWN:
				streifen = Rect2(o + Vector2(0, K - 6), Vector2(K, 6))
			Vector2i.LEFT:
				streifen = Rect2(o, Vector2(6, K))
			_:
				streifen = Rect2(o + Vector2(K - 6, 0), Vector2(6, K))
		z.draw_rect(streifen, kante)
		if schnee:
			z.draw_rect(streifen.grow(-1), Color(0.95, 0.97, 1.0, 0.85))
	if welt.distanz.size() > welt.idx(p) and welt.distanz[welt.idx(p)] < 0:
		z.draw_rect(r, Color(0.8, 0.1, 0.1, 0.25))


## Jeep-Spur in der Safari: festgefahrene Erde mit zwei Reifenspuren und Gras in der Mitte.
static func _spur(z: CanvasItem, welt, p: Vector2i, hell: Color) -> void:
	var o := Vector2(p) * K
	var m := o + Vector2(K, K) * 0.5
	var erde := Color(0.7, 0.55, 0.36)
	var rille := Color(0.55, 0.41, 0.26)
	var richtungen: Array = []
	for richtung in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if welt.kachel(p + richtung) == welt.WEG or (welt.ist_tor_oder_eingang(p) and welt.aussen_richtung(p) == richtung):
			richtungen.append(richtung)
	if richtungen.is_empty():
		richtungen.append(Vector2i.RIGHT)
	# Breiter Erdstreifen
	z.draw_circle(m, K * 0.4, erde)
	for r in richtungen:
		z.draw_line(m, m + Vector2(r) * K * 0.5, erde, K * 0.8)
	# Grasstreifen in der Mitte und zwei Reifenrillen
	for r in richtungen:
		var quer := Vector2(-r.y, r.x)
		var ende := m + Vector2(r) * K * 0.5
		z.draw_line(m, ende, hell.lerp(erde, 0.35), K * 0.14)
		for seite in [-1.0, 1.0]:
			z.draw_line(m + quer * K * 0.24 * seite, ende + quer * K * 0.24 * seite, rille, K * 0.1)
	z.draw_circle(m, K * 0.08, hell.lerp(erde, 0.35))
	for i in 3:
		var sp := o + Vector2(0.2 + h(p.x, p.y, 50 + i) * 0.6, 0.2 + h(p.x, p.y, 60 + i) * 0.6) * K
		z.draw_circle(sp, 1.6, rille.darkened(0.2))
	if welt.distanz.size() > welt.idx(p) and welt.distanz[welt.idx(p)] < 0:
		z.draw_rect(Rect2(o, Vector2(K, K)), Color(0.8, 0.1, 0.1, 0.25))


## Ein Graspfad: Die Wiese bleibt, nur ein ausgetretener Streifen mit Trittsteinen zeigt, wo Gäste laufen.
static func _pfad(z: CanvasItem, welt, p: Vector2i, biom: int, hell: Color, dunkel: Color) -> void:
	var o := Vector2(p) * K
	var m := o + Vector2(K, K) * 0.5
	var erde: Color = {1: Color(0.8, 0.66, 0.45), 2: Color(0.88, 0.92, 0.96), 3: Color(0.45, 0.33, 0.2)}.get(biom, Color(0.66, 0.56, 0.38))
	var spur := hell.lerp(erde, 0.45)
	spur.a = 0.75
	# Ausgetretener Streifen zur Mitte und zu jedem Nachbarn, auf dem man auch laufen kann
	var nachbarn := 0
	for richtung in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if welt.kachel(p + richtung) == welt.WEG:
			nachbarn += 1
			var ende := m + Vector2(richtung) * K * 0.5
			z.draw_line(m, ende, spur, K * 0.42)
	z.draw_circle(m, K * 0.23, spur)
	if nachbarn == 0:
		z.draw_circle(m, K * 0.3, spur)
	# Flache Trittsteine
	var stein := erde.lightened(0.35) if biom != 2 else Color(0.7, 0.74, 0.8)
	for i in 3:
		var sp := o + Vector2(0.25 + h(p.x, p.y, 20 + i) * 0.5, 0.25 + h(p.x, p.y, 30 + i) * 0.5) * K
		var r := K * (0.07 + h(p.x, p.y, 40 + i) * 0.04)
		z.draw_circle(sp + Vector2(0, 1.5), r, stein.darkened(0.3))
		z.draw_circle(sp, r, stein)
	if welt.distanz.size() > welt.idx(p) and welt.distanz[welt.idx(p)] < 0:
		z.draw_rect(Rect2(o, Vector2(K, K)), Color(0.8, 0.1, 0.1, 0.25))


static func _rand_hecke(z: CanvasItem, welt, karte: Dictionary) -> void:
	var b: int = welt.BREITE
	var hh: int = welt.HOEHE
	var krone: Color = karte["baum"][0]
	var krone2: Color = karte["baum"][1]
	var punkte: Array = []
	for x in range(-1, b + 1):
		punkte.append(Vector2(x * K + 32, -34))
		punkte.append(Vector2(x * K + 32, hh * K + 34))
	for y in range(0, hh):
		punkte.append(Vector2(-34, y * K + 32))
		punkte.append(Vector2(b * K + 34, y * K + 32))
	for i in punkte.size():
		var m: Vector2 = punkte[i]
		# Nicht vor Toren und dem Eingang
		var frei := false
		for t in welt.tore.keys() + [welt.eingang]:
			if (Vector2(t) * K + Vector2(32, 32)).distance_to(m) < 90:
				frei = true
		if frei:
			continue
		var g := 0.8 + h(i, 7, 8) * 0.5
		z.draw_circle(m + Vector2(4, 8), 30 * g, Color(0, 0, 0, 0.15))
		if welt.biom == 2:
			z.draw_circle(m, 28 * g, krone)
			z.draw_circle(m + Vector2(-6, -8) * g, 16 * g, Color(1, 1, 1))
		else:
			z.draw_circle(m, 28 * g, krone)
			z.draw_circle(m + Vector2(-8, -9) * g, 15 * g, krone2)


# ---------------------------------------------------------------- Bäume

## Malt einen Baum. Die Art hängt von der Karte und einer festen Zufallszahl ab.
static func zeichne_baum(z: CanvasItem, biom: int, karte: Dictionary, p: Vector2i, m: Vector2, g: float, zeit: float) -> void:
	var wind := sin(zeit * 1.1 + p.x * 0.7 + p.y * 0.3) * 2.5 * g
	zeichne_baum_art(z, biom, karte, baum_art(biom, p), m, g, wind, zeit + p.x, zeit + p.y)


## Welche Baumsorte an dieser Stelle wächst (0 bis 3, je nach Gebiet).
static func baum_art(biom: int, p: Vector2i) -> int:
	var wahl := h(p.x, p.y, 50)
	match biom:
		1:
			return 0 if wahl < 0.45 else (1 if wahl < 0.7 else 2)
		2:
			return 0 if wahl < 0.65 else (1 if wahl < 0.85 else 2)
		3:
			return 0 if wahl < 0.4 else (1 if wahl < 0.75 else 2)
		_:
			return 0 if wahl < 0.45 else (1 if wahl < 0.6 else (2 if wahl < 0.78 else 3))


## Malt eine Baumsorte. "m" liegt 14 * g über dem Fuß des Baums.
static func zeichne_baum_art(z: CanvasItem, biom: int, karte: Dictionary, art: int, m: Vector2, g: float,
		wind: float, zeit_a: float, zeit_b: float) -> void:
	var krone: Color = karte["baum"][0]
	var krone2: Color = karte["baum"][1]
	_ellipse(z, m + Vector2(6, 14) * g, Vector2(26, 9) * g, Color(0, 0, 0, 0.18))
	match biom:
		1:
			match art:
				0: _akazie(z, m + Vector2(0, 14) * g, g, wind, krone, krone2)
				1: _baobab(z, m + Vector2(0, 14) * g, g, wind, krone)
				_: _busch(z, m + Vector2(0, 8) * g, g * 0.8, krone, krone2, wind, false)
		2:
			match art:
				0: _tanne(z, m + Vector2(0, 14) * g, g, wind)
				1: _busch(z, m + Vector2(0, 8) * g, g * 0.8, Color(0.2, 0.38, 0.32), Color(1, 1, 1), wind, false)
				_: _kahler_baum(z, m + Vector2(0, 14) * g, g, wind)
		3:
			match art:
				0: _palme(z, m + Vector2(0, 14) * g, g, zeit_a)
				1: _urwaldbaum(z, m + Vector2(0, 14) * g, g, wind, krone, krone2)
				_: _farn_busch(z, m + Vector2(0, 10) * g, g, krone2, zeit_b)
		_:
			match art:
				0: _laubbaum(z, m + Vector2(0, 14) * g, g, wind, krone, krone2, false)
				1: _laubbaum(z, m + Vector2(0, 14) * g, g, wind, krone, krone2, true)
				2: _birke(z, m + Vector2(0, 14) * g, g, wind)
				_: _busch(z, m + Vector2(0, 8) * g, g * 0.85, krone, krone2, wind, true)


static func _laubbaum(z: CanvasItem, f: Vector2, g: float, wind: float, krone: Color, krone2: Color, obst: bool) -> void:
	var holz := Color(0.5, 0.33, 0.18)
	z.draw_colored_polygon(PackedVector2Array([f + Vector2(-9, 1) * g, f + Vector2(-4.5, -8) * g, f + Vector2(-4, -30) * g,
		f + Vector2(5, -30) * g, f + Vector2(5.5, -8) * g, f + Vector2(9, 1) * g]), holz)
	z.draw_line(f + Vector2(3, -24) * g, f + Vector2(4, -3) * g, holz.darkened(0.25), 3 * g)
	_krone(z, f + Vector2(wind, -43 * g), g, krone, krone2)
	if obst:
		for i in 6:
			var a := TAU * i / 6.0 + 0.4
			var p := f + Vector2(wind, -42 * g) + Vector2(cos(a) * 17, sin(a) * 13) * g
			z.draw_circle(p, 3.6 * g, Color(0.88, 0.18, 0.14))
			z.draw_circle(p + Vector2(-1, -1.2) * g, 1.1 * g, Color(1, 0.7, 0.6))


## Wolkige Baumkrone: dunkle Blätter unten, helle oben links, dazu kleine Blatt-Tupfer.
static func _krone(z: CanvasItem, k: Vector2, g: float, krone: Color, krone2: Color) -> void:
	var dunkel := krone.darkened(0.18)
	for b in [[-17, 7, 13], [0, 11, 14], [17, 7, 13], [-20, -5, 12], [20, -5, 12], [-10, -16, 13], [10, -16, 13]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, b[2] * g, dunkel)
	z.draw_circle(k, 20 * g, dunkel)
	for b in [[-14, 1, 12], [3, 3, 13], [14, -3, 10], [-6, -13, 13], [9, -13, 10]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, b[2] * g, krone.lerp(krone2, 0.35))
	for b in [[-13, -5, 8], [-3, -16, 9], [8, -13, 6], [-1, -4, 6]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, b[2] * g, krone2.lightened(0.06))
	for b in [[-9, -18], [-17, -7], [2, -20], [12, -8], [-4, -7], [5, 3], [-11, 5]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, 2.2 * g, krone2.lightened(0.25))


static func _birke(z: CanvasItem, f: Vector2, g: float, wind: float) -> void:
	z.draw_rect(Rect2(f + Vector2(-3.5, -40) * g, Vector2(7, 40) * g), Color(0.95, 0.95, 0.92))
	z.draw_rect(Rect2(f + Vector2(1.5, -40) * g, Vector2(2, 40) * g), Color(0.8, 0.8, 0.78))
	for i in 4:
		z.draw_line(f + Vector2(-3.5, -8 - i * 9) * g, f + Vector2(1, -8 - i * 9) * g, Color(0.25, 0.23, 0.22), 2 * g)
	var k := f + Vector2(wind, -50 * g)
	for b in [[0, 10, 12], [-10, 4, 10], [10, 4, 10], [-8, -9, 11], [8, -9, 11], [0, -18, 10]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, b[2] * g, Color(0.42, 0.66, 0.28))
	for b in [[-5, 4, 9], [6, 1, 8], [-5, -11, 9], [3, -18, 7]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, b[2] * g, Color(0.54, 0.77, 0.34))
	for b in [[-8, 1], [2, -5], [-6, -14], [3, -21], [8, 0], [-1, 8]]:
		z.draw_circle(k + Vector2(b[0], b[1]) * g, 2.0 * g, Color(0.72, 0.88, 0.48))


static func _busch(z: CanvasItem, f: Vector2, g: float, krone: Color, krone2: Color, wind: float, beeren: bool) -> void:
	var w := wind * 0.4
	z.draw_circle(f + Vector2(-14 + w, -8) * g, 12 * g, krone.darkened(0.12))
	z.draw_circle(f + Vector2(14 + w, -8) * g, 12 * g, krone.darkened(0.12))
	z.draw_circle(f + Vector2(w, -9) * g, 13 * g, krone.darkened(0.12))
	z.draw_circle(f + Vector2(w, -17) * g, 14 * g, krone)
	z.draw_circle(f + Vector2(-9 + w, -12) * g, 9 * g, krone.lerp(krone2, 0.6))
	z.draw_circle(f + Vector2(-2 + w, -21) * g, 8 * g, krone2)
	z.draw_circle(f + Vector2(10 + w, -13) * g, 6 * g, krone2)
	if beeren:
		for i in 5:
			var p := f + Vector2(-14 + i * 7 + w, -11 - (i % 2) * 8) * g
			z.draw_circle(p, 2.8 * g, Color(0.6, 0.28, 0.8))
			z.draw_circle(p + Vector2(-0.8, -0.9) * g, 0.9 * g, Color(0.9, 0.75, 1.0))


static func _akazie(z: CanvasItem, f: Vector2, g: float, wind: float, krone: Color, krone2: Color) -> void:
	var braun := Color(0.45, 0.3, 0.16)
	z.draw_line(f, f + Vector2(3, -34) * g, braun, 6 * g)
	z.draw_line(f + Vector2(2, -26) * g, f + Vector2(-16, -42) * g, braun, 4 * g)
	z.draw_line(f + Vector2(3, -30) * g, f + Vector2(20, -44) * g, braun, 4 * g)
	_ellipse(z, f + Vector2(wind, -48) * g, Vector2(38, 10) * g, krone)
	_ellipse(z, f + Vector2(-4 + wind, -53) * g, Vector2(26, 6) * g, krone2)


static func _baobab(z: CanvasItem, f: Vector2, g: float, wind: float, krone: Color) -> void:
	var stamm := Color(0.6, 0.48, 0.38)
	z.draw_colored_polygon(PackedVector2Array([f + Vector2(-13, 0) * g, f + Vector2(-9, -34) * g, f + Vector2(9, -34) * g, f + Vector2(13, 0) * g]), stamm)
	for i in 4:
		var a := f + Vector2(-8 + i * 5.5, -34) * g
		z.draw_line(a, a + Vector2(-8 + i * 5 + wind * 0.3, -12) * g, stamm, 3 * g)
		z.draw_circle(a + Vector2(-8 + i * 5 + wind * 0.3, -14) * g, 6 * g, krone)


static func _tanne(z: CanvasItem, f: Vector2, g: float, wind: float) -> void:
	z.draw_rect(Rect2(f + Vector2(-3, -8) * g, Vector2(6, 8) * g), Color(0.45, 0.3, 0.15))
	for i in 3:
		var y := -6.0 - i * 13.0
		var b := 21.0 - i * 5.0
		var spitze := f + Vector2(wind * (i + 1) * 0.3, (y - 22) * g)
		z.draw_colored_polygon(PackedVector2Array([f + Vector2(-b, y) * g, f + Vector2(b, y) * g, spitze]), Color(0.15, 0.36, 0.3))
		z.draw_colored_polygon(PackedVector2Array([f + Vector2(-b * 0.5, y - 11) * g + (spitze - f - Vector2(0, (y - 22) * g)) * 0.5,
			f + Vector2(b * 0.5, y - 11) * g + (spitze - f - Vector2(0, (y - 22) * g)) * 0.5, spitze]), Color(1, 1, 1))


static func _kahler_baum(z: CanvasItem, f: Vector2, g: float, wind: float) -> void:
	var braun := Color(0.4, 0.3, 0.22)
	z.draw_line(f, f + Vector2(0, -36) * g, braun, 5 * g)
	z.draw_line(f + Vector2(0, -20) * g, f + Vector2(-14 + wind, -34) * g, braun, 3 * g)
	z.draw_line(f + Vector2(0, -26) * g, f + Vector2(13 + wind, -40) * g, braun, 3 * g)
	z.draw_line(f + Vector2(-14 + wind, -34) * g, f + Vector2(-12 + wind, -36) * g, Color(1, 1, 1), 4 * g)
	z.draw_line(f + Vector2(13 + wind, -40) * g, f + Vector2(10 + wind, -40) * g, Color(1, 1, 1), 4 * g)


static func _palme(z: CanvasItem, f: Vector2, g: float, zeit: float) -> void:
	var wind := sin(zeit * 1.2) * 3.0
	var spitze := f + Vector2(8 + wind, -48) * g
	for i in 5:
		var a := f.lerp(spitze, i / 5.0)
		z.draw_circle(a, 5 * g, Color(0.55, 0.4, 0.22) if i % 2 == 0 else Color(0.48, 0.34, 0.18))
	for i in 6:
		var w := -PI / 2 + (i - 2.5) * 0.65 + sin(zeit * 1.6 + i) * 0.06
		var ende := spitze + Vector2(cos(w), sin(w) + 0.5) * 30 * g
		_blatt(z, spitze, (ende - spitze).angle(), 32 * g, Color(0.2, 0.55, 0.2) if i % 2 == 0 else Color(0.28, 0.65, 0.25))
	z.draw_circle(spitze + Vector2(-3, 3) * g, 3.5 * g, Color(0.5, 0.35, 0.15))
	z.draw_circle(spitze + Vector2(3, 4) * g, 3.5 * g, Color(0.5, 0.35, 0.15))


static func _urwaldbaum(z: CanvasItem, f: Vector2, g: float, wind: float, krone: Color, krone2: Color) -> void:
	var holz := Color(0.45, 0.31, 0.17)
	z.draw_colored_polygon(PackedVector2Array([f + Vector2(-14, 3) * g, f + Vector2(-5, -9) * g, f + Vector2(-5, -32) * g,
		f + Vector2(6, -32) * g, f + Vector2(6, -9) * g, f + Vector2(14, 3) * g, f + Vector2(0, -2) * g]), holz)
	z.draw_line(f + Vector2(4, -28) * g, f + Vector2(4, -6) * g, holz.darkened(0.25), 3 * g)
	var k := f + Vector2(wind, -48 * g)
	_krone(z, k, g * 1.12, krone, krone2)
	# Lianen
	for l in [[-17, 12, 24], [13, 15, 16], [-5, 18, 12]]:
		z.draw_line(k + Vector2(l[0], l[1]) * g, k + Vector2(l[0], l[1] + l[2]) * g, Color(0.32, 0.6, 0.25), 2.5 * g)
		z.draw_circle(k + Vector2(l[0], l[1] + l[2]) * g, 2.6 * g, Color(0.4, 0.7, 0.3))


static func _farn_busch(z: CanvasItem, f: Vector2, g: float, farbe: Color, zeit: float) -> void:
	var w := sin(zeit * 1.3) * 0.08
	for k in 7:
		var a := -PI / 2 + (k - 3) * 0.45 + w
		_blatt(z, f, a, 30 * g * (1.0 - abs(k - 3) * 0.1), farbe if k % 2 == 0 else farbe.darkened(0.15))


# ---------------------------------------------------------------- Kleinkram

static func _ellipse(z: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 14:
		var w := TAU * i / 14.0
		punkte.append(m + Vector2(cos(w) * r.x, sin(w) * r.y))
	z.draw_colored_polygon(punkte, farbe)


static func _buschel(z: CanvasItem, p: Vector2, farbe: Color, g: float) -> void:
	for k in 3:
		var dx := (k - 1) * 3.0 * g
		z.draw_line(p + Vector2(dx, 0), p + Vector2(dx * 2.0, -7.0 * g), farbe, 1.5)


static func _blatt(z: CanvasItem, p: Vector2, winkel: float, laenge: float, farbe: Color) -> void:
	var r := Vector2(cos(winkel), sin(winkel))
	var q := Vector2(-r.y, r.x)
	z.draw_colored_polygon(PackedVector2Array([p, p + r * laenge * 0.5 + q * laenge * 0.22, p + r * laenge, p + r * laenge * 0.5 - q * laenge * 0.22]), farbe)


static func _steinchen(z: CanvasItem, p: Vector2, farbe: Color) -> void:
	_ellipse(z, p + Vector2(1, 2), Vector2(6, 3), Color(0, 0, 0, 0.15))
	_ellipse(z, p, Vector2(5.5, 3.5), farbe)
	_ellipse(z, p + Vector2(-1.5, -1), Vector2(2.5, 1.5), farbe.lightened(0.25))


static func _trockenbusch(z: CanvasItem, p: Vector2) -> void:
	for k in 6:
		var w := -PI / 2 + (k - 2.5) * 0.4
		z.draw_line(p, p + Vector2(cos(w), sin(w)) * 14, Color(0.55, 0.42, 0.25), 1.5)
	z.draw_circle(p + Vector2(0, -8), 5, Color(0.55, 0.6, 0.3, 0.8))
