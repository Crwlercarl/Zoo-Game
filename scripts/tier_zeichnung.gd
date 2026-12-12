class_name TierZeichnung
extends RefCounted
## Cartoon-Zeichnungen für die Tiere aus Savanne, Eiswelt und Dschungel.
## Alles wird aus einfachen Formen gemalt: s ist die Grundgröße, d die Blickrichtung (1 = rechts).

const SCHWARZ := Color(0.07, 0.07, 0.09)


## Zeichnet das Tier, wenn es hier eine Zeichnung dafür gibt. Gibt sonst false zurück.
static func zeichne(ziel: CanvasItem, art: String, pos: Vector2, g: float, blick_links: bool) -> bool:
	var s := 14.0 * g
	var d := -1.0 if blick_links else 1.0
	match art:
		"loewe":
			_katze(ziel, pos, s, d, "loewe")
		"tiger":
			_katze(ziel, pos, s, d, "tiger")
		"schneeleopard":
			_katze(ziel, pos, s, d, "leopard")
		"zebra":
			_zebra(ziel, pos, s, d)
		"giraffe":
			_giraffe(ziel, pos, s, d)
		"elefant":
			_elefant(ziel, pos, s, d)
		"nashorn":
			_nashorn(ziel, pos, s, d)
		"flamingo":
			_flamingo(ziel, pos, s, d)
		"rentier":
			_rentier(ziel, pos, s, d)
		"robbe":
			_robbe(ziel, pos, s, d)
		"eisbaer":
			_baer(ziel, pos, s, d, false)
		"panda":
			_baer(ziel, pos, s, d, true)
		"faultier":
			_faultier(ziel, pos, s, d)
		"gorilla":
			_gorilla(ziel, pos, s, d)
		"affe":
			_affe(ziel, pos, s, d)
		"kuh":
			_kuh(ziel, pos, s, d)
		"pferd":
			_pferd(ziel, pos, s, d)
		"nilpferd":
			_nilpferd(ziel, pos, s, d)
		"bueffel":
			_bueffel(ziel, pos, s, d)
		"strauss":
			_strauss(ziel, pos, s, d)
		"elch":
			_elch(ziel, pos, s, d)
		"walross":
			_walross(ziel, pos, s, d)
		"moschusochse":
			_moschusochse(ziel, pos, s, d)
		"orangutan":
			_orangutan(ziel, pos, s, d)
		"tapir":
			_tapir(ziel, pos, s, d)
		"krokodil":
			_krokodil(ziel, pos, s, d)
		_:
			return false
	return true


# ------------------------------------------------------------------ Bausteine

static func _dicke(s: float) -> float:
	return max(1.0, s * 0.07)


static func _ell(ziel: CanvasItem, m: Vector2, rx: float, ry: float, farbe: Color, w := 0.0) -> void:
	TierDaten._ellipse(ziel, m, rx, ry, farbe, w)


static func _ellr(ziel: CanvasItem, m: Vector2, rx: float, ry: float, farbe: Color, rand: Color, dicke: float, w := 0.0) -> void:
	TierDaten._ellipse_rand(ziel, m, rx, ry, farbe, rand, dicke, w)


static func _schatten(ziel: CanvasItem, pos: Vector2, s: float, breite := 1.0, x := 0.0) -> void:
	if TierDaten.im_bild:
		return
	_ell(ziel, pos + Vector2(x, s * 1.0), s * breite, s * 0.24, Color(0, 0, 0, 0.18))


## Vieleck mit dunklem Rand.
static func _poly(ziel: CanvasItem, punkte: PackedVector2Array, farbe: Color, rand: Color, dicke: float) -> void:
	var mitte := Vector2.ZERO
	for p in punkte:
		mitte += p
	mitte /= punkte.size()
	var aussen := PackedVector2Array()
	for p in punkte:
		aussen.append(p + (p - mitte).normalized() * dicke)
	ziel.draw_colored_polygon(aussen, rand)
	ziel.draw_colored_polygon(punkte, farbe)


## Eine dicke, weiche Linie entlang einer Kurve (für Hälse, Schwänze, Rüssel).
static func _kurve(ziel: CanvasItem, a: Vector2, k: Vector2, b: Vector2, r_a: float, r_b: float, farbe: Color, rand: Color, dicke: float, schritte := 12) -> void:
	for lage in 2:
		for i in schritte + 1:
			var t := float(i) / schritte
			var p := a.lerp(k, t).lerp(k.lerp(b, t), t)
			var r := lerpf(r_a, r_b, t)
			ziel.draw_circle(p, r + (dicke if lage == 0 else 0.0), rand if lage == 0 else farbe)


## Vier Beine. Die ersten beiden stehen hinten und sind etwas dunkler.
static func _beine(ziel: CanvasItem, pos: Vector2, s: float, d: float, xs: Array, oben: float, laenge: float, breite: float,
		farbe: Color, unten: Color, huf: Color, rand: Color, dicke: float, pfoten := false) -> void:
	for i in xs.size():
		var x: float = xs[i]
		var sch := 0.82 if i < 2 else 1.0
		var dunkel := Color(sch, sch, sch)
		var o := pos + Vector2(d * s * x, s * oben)
		var b := s * breite
		var l := s * laenge
		ziel.draw_rect(Rect2(o - Vector2(b / 2 + dicke, 0), Vector2(b + dicke * 2, l + dicke)), rand)
		ziel.draw_rect(Rect2(o - Vector2(b / 2, 0), Vector2(b, l)), farbe * dunkel)
		if unten.a > 0.0:
			ziel.draw_rect(Rect2(o + Vector2(-b / 2, l * 0.55), Vector2(b, l * 0.45)), unten * dunkel)
		if huf.a > 0.0:
			ziel.draw_rect(Rect2(o + Vector2(-b / 2, l * 0.84), Vector2(b, l * 0.16)), huf)
		if pfoten:
			_ellr(ziel, o + Vector2(d * b * 0.12, l * 0.92), b * 0.62, b * 0.32, (unten if unten.a > 0.0 else farbe) * dunkel, rand, dicke)


## Große, glänzende Cartoon-Augen.
static func _augen(ziel: CanvasItem, kopf: Vector2, kr: float, d: float, iris: Color, rand: Color, dicke: float,
		abstand := 0.36, gr := 0.24, y := -0.1) -> void:
	if TierDaten.pose == "hinten":
		return
	gr *= 1.12 # etwas größere, niedlichere Augen
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var auge := kopf + Vector2(d * kr * 0.08 + sw * kr * abstand, kr * y)
		if TierDaten.pose == "zu":
			ziel.draw_arc(auge, kr * gr, PI * 0.15, PI * 0.85, 8, rand, max(1.0, dicke * 1.2))
			continue
		ziel.draw_circle(auge, kr * gr + dicke * 0.6, rand)
		ziel.draw_circle(auge, kr * gr, Color.WHITE)
		ziel.draw_circle(auge + Vector2(d * kr * gr * 0.15, kr * gr * 0.1), kr * gr * 0.68, iris)
		ziel.draw_circle(auge + Vector2(d * kr * gr * 0.2, kr * gr * 0.15), kr * gr * 0.36, SCHWARZ)
		ziel.draw_circle(auge + Vector2(-kr * gr * 0.15, -kr * gr * 0.25), kr * gr * 0.22, Color.WHITE)


## Schnauze mit Nase und Lächeln.
static func _schnauze(ziel: CanvasItem, kopf: Vector2, kr: float, d: float, farbe: Color, nase: Color, rand: Color, dicke: float,
		breite := 0.48, hoehe := 0.32, y := 0.45) -> void:
	if TierDaten.pose == "hinten":
		return
	var m := kopf + Vector2(d * kr * 0.08, kr * y)
	_ell(ziel, m, kr * breite, kr * hoehe, farbe)
	var n := m + Vector2(0, -kr * hoehe * 0.35)
	_ellr(ziel, n, kr * 0.15, kr * 0.1, nase, rand, dicke * 0.5)
	var lw: float = max(1.0, dicke * 0.7)
	ziel.draw_line(n, n + Vector2(0, kr * 0.14), rand, lw)
	ziel.draw_arc(n + Vector2(-kr * 0.1, kr * 0.12), kr * 0.1, 0.1, PI * 0.9, 6, rand, lw)
	ziel.draw_arc(n + Vector2(kr * 0.1, kr * 0.12), kr * 0.1, 0.1, PI * 0.9, 6, rand, lw)


static func _ohr_rund(ziel: CanvasItem, m: Vector2, r: float, fell: Color, innen: Color, rand: Color, dicke: float) -> void:
	ziel.draw_circle(m, r + dicke, rand)
	ziel.draw_circle(m, r, fell)
	ziel.draw_circle(m + Vector2(0, r * 0.15), r * 0.55, innen)


static func _ohr_spitz(ziel: CanvasItem, kopf: Vector2, kr: float, seite: float, fell: Color, innen: Color, rand: Color, dicke: float,
		hoehe := 1.0, breite := 0.32, x := 0.55) -> void:
	var fuss := kopf + Vector2(seite * kr * x, -kr * 0.6)
	var spitze := fuss + Vector2(seite * kr * 0.18, -kr * 0.75 * hoehe)
	var a := fuss + Vector2(-kr * breite, kr * 0.15)
	var b := fuss + Vector2(kr * breite, kr * 0.15)
	_poly(ziel, PackedVector2Array([a, spitze, b]), fell, rand, dicke)
	ziel.draw_colored_polygon(PackedVector2Array([a.lerp(spitze, 0.25) + Vector2(kr * breite * 0.35, 0), spitze.lerp(fuss, 0.18),
		b.lerp(spitze, 0.25) - Vector2(kr * breite * 0.35, 0)]), innen)


## Funkelnde Lichtpunkte für besondere Tiere.
static func _funkeln(ziel: CanvasItem, mitte: Vector2, s: float, farbe: Color, anzahl := 6) -> void:
	if TierDaten.im_bild:
		return
	var zeit := Time.get_ticks_msec() / 1000.0
	for i in anzahl:
		var w := zeit * 0.7 + i * TAU / anzahl
		var lp := mitte + Vector2(cos(w) * s * 1.3, sin(w) * s * 0.9)
		var hell := 0.5 + 0.5 * sin(zeit * 4.0 + i * 1.9)
		ziel.draw_circle(lp, s * 0.06 * (0.6 + hell), Color(farbe, 0.5 + 0.5 * hell))


# ------------------------------------------------------------------ Savanne

## Raubkatzen: Löwe mit Mähne, Tiger mit Streifen, Schneeleopard mit Rosetten.
static func _katze(ziel: CanvasItem, pos: Vector2, s: float, d: float, muster: String) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.9, 0.68, 0.32)
	var bauch := Color(0.98, 0.9, 0.7)
	var rand := Color(0.35, 0.2, 0.1)
	var iris := Color(0.85, 0.6, 0.15)
	if muster == "tiger":
		fell = Color(0.98, 0.55, 0.15)
		bauch = Color(1.0, 0.97, 0.92)
		rand = Color(0.25, 0.12, 0.05)
		iris = Color(0.55, 0.75, 0.25)
	elif muster == "leopard":
		fell = Color(0.9, 0.9, 0.86)
		bauch = Color(0.99, 0.99, 0.97)
		rand = Color(0.3, 0.32, 0.36)
		iris = Color(0.45, 0.75, 0.85)
	_schatten(ziel, pos, s, 1.05)
	# Schwanz
	var ansatz := pos + Vector2(-d * s * 0.8, -s * 0.1)
	if muster == "leopard":
		_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.9, s * 0.2), ansatz + Vector2(-d * s * 0.7, -s * 0.75), s * 0.16, s * 0.2, fell, rand, dicke)
		for i in 3:
			var p := ansatz.lerp(ansatz + Vector2(-d * s * 0.75, -s * 0.5), 0.35 + i * 0.25)
			ziel.draw_circle(p + Vector2(-d * s * 0.12, s * 0.05), s * 0.07, Color(0.25, 0.25, 0.28))
	else:
		var spitze := ansatz + Vector2(-d * s * 0.55, -s * 0.6)
		_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.6, s * 0.15), spitze, s * 0.08, s * 0.07, fell, rand, dicke)
		if muster == "loewe":
			_ellr(ziel, spitze, s * 0.14, s * 0.18, Color(0.55, 0.3, 0.12), rand, dicke)
		else:
			for i in 3:
				var t := 0.4 + i * 0.22
				var p := ansatz.lerp(ansatz + Vector2(-d * s * 0.6, s * 0.15), t).lerp((ansatz + Vector2(-d * s * 0.6, s * 0.15)).lerp(spitze, t), t)
				ziel.draw_circle(p, s * 0.085, SCHWARZ)
			ziel.draw_circle(spitze, s * 0.08, SCHWARZ)
	_beine(ziel, pos, s, d, [-0.6, 0.5, -0.38, 0.72], 0.15, 0.8, 0.24, fell, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke, true)
	_ellr(ziel, pos, s * 0.9, s * 0.48, fell, rand, dicke)
	_ell(ziel, pos + Vector2(d * s * 0.05, s * 0.24), s * 0.6, s * 0.18, bauch)
	if muster == "tiger":
		for i in 5:
			var x := -0.6 + i * 0.27
			var oben := pos + Vector2(d * s * x, -s * 0.42)
			ziel.draw_colored_polygon(PackedVector2Array([oben + Vector2(-s * 0.06, 0), oben + Vector2(s * 0.06, 0),
				oben + Vector2(d * s * 0.05, s * 0.42)]), SCHWARZ)
	elif muster == "leopard":
		for p in [[-0.55, -0.1], [-0.2, -0.25], [0.15, -0.15], [0.45, -0.25], [-0.35, 0.12], [0.1, 0.1]]:
			var m := pos + Vector2(d * s * float(p[0]), s * float(p[1]))
			ziel.draw_arc(m, s * 0.1, 0.0, TAU, 10, Color(0.25, 0.25, 0.28), max(1.0, s * 0.05))
	var kopf := pos + Vector2(d * s * 0.85, -s * 0.72)
	var kr := s * 0.5
	if muster == "loewe":
		# Mähne als Kranz aus Büscheln
		var maehne := Color(0.72, 0.38, 0.14)
		for lage in 2:
			for i in 14:
				var w := TAU * i / 14.0
				var p := kopf + Vector2(cos(w), sin(w)) * kr * 1.05
				if lage == 0:
					_ell(ziel, p, kr * 0.42 + dicke, kr * 0.3 + dicke, rand, w)
				else:
					_ell(ziel, p, kr * 0.42, kr * 0.3, maehne if i % 2 == 0 else maehne.lightened(0.12), w)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ohr_rund(ziel, kopf + Vector2(sw * kr * 0.68, -kr * 0.7), kr * 0.28, fell,
			Color.WHITE if muster == "tiger" else Color(0.95, 0.7, 0.65), rand, dicke)
	_ellr(ziel, kopf, kr * 0.95, kr * 0.85, fell, rand, dicke)
	# Helle Wangen
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ell(ziel, kopf + Vector2(sw * kr * 0.42, kr * 0.38), kr * 0.38, kr * 0.28, bauch)
	if muster == "tiger":
		for seite in [-1.0, 1.0]:
			var sw: float = seite
			for k in 2:
				var a := kopf + Vector2(sw * kr * 0.95, kr * (0.0 + k * 0.25))
				ziel.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -kr * 0.07), a + Vector2(0, kr * 0.07), a + Vector2(-sw * kr * 0.35, 0)]), SCHWARZ)
		for k in 3:
			var a := kopf + Vector2(kr * (-0.2 + k * 0.2), -kr * 0.85)
			ziel.draw_colored_polygon(PackedVector2Array([a + Vector2(-kr * 0.06, 0), a + Vector2(kr * 0.06, 0), a + Vector2(0, kr * 0.35)]), SCHWARZ)
	elif muster == "leopard":
		for p in [[-0.5, -0.5], [0.0, -0.65], [0.5, -0.5]]:
			ziel.draw_circle(kopf + Vector2(kr * float(p[0]), kr * float(p[1])), kr * 0.07, Color(0.25, 0.25, 0.28))
	_augen(ziel, kopf, kr, d, iris, rand, dicke, 0.36, 0.25, -0.12)
	_schnauze(ziel, kopf, kr, d, bauch, Color(0.85, 0.45, 0.5), rand, dicke, 0.38, 0.26, 0.42)
	# Schnurrhaare
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		for k in 2:
			var a := kopf + Vector2(sw * kr * 0.35, kr * (0.42 + k * 0.1))
			ziel.draw_line(a, a + Vector2(sw * kr * 0.5, kr * (k * 0.1 - 0.05)), rand, max(1.0, dicke * 0.4))


## Ein fröhliches Zebra mit schwarzen Streifen und Stehmähne.
static func _zebra(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var weiss := Color(0.98, 0.98, 0.97)
	var rand := SCHWARZ
	_schatten(ziel, pos, s, 1.05)
	var ansatz := pos + Vector2(-d * s * 0.85, -s * 0.2)
	_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.2, s * 0.2), ansatz + Vector2(-d * s * 0.25, s * 0.55), s * 0.06, s * 0.05, weiss, rand, dicke, 8)
	_ell(ziel, ansatz + Vector2(-d * s * 0.25, s * 0.62), s * 0.08, s * 0.14, SCHWARZ)
	_beine(ziel, pos, s, d, [-0.6, 0.55, -0.38, 0.78], 0.2, 0.8, 0.2, weiss, Color(0, 0, 0, 0), SCHWARZ, rand, dicke)
	for x in [-0.6, 0.55, -0.38, 0.78]:
		var o := pos + Vector2(d * s * float(x), s * 0.2)
		for k in 3:
			ziel.draw_rect(Rect2(o + Vector2(-s * 0.1, s * (0.12 + k * 0.17)), Vector2(s * 0.2, s * 0.06)), SCHWARZ)
	_ellr(ziel, pos, s * 0.92, s * 0.5, weiss, rand, dicke)
	for i in 6:
		var x := -0.7 + i * 0.27
		var oben := pos + Vector2(d * s * x, -s * 0.47)
		ziel.draw_colored_polygon(PackedVector2Array([oben + Vector2(-s * 0.07, 0), oben + Vector2(s * 0.07, 0),
			oben + Vector2(d * s * 0.06, s * (0.45 if i % 2 == 0 else 0.32))]), SCHWARZ)
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.95)
	_kurve(ziel, pos + Vector2(d * s * 0.5, -s * 0.2), pos + Vector2(d * s * 0.85, -s * 0.5), kopf + Vector2(0, kr_hilf(s) * 0.3), s * 0.3, s * 0.24, weiss, rand, dicke, 8)
	for k in 3:
		var p := (pos + Vector2(d * s * 0.6, -s * 0.3)).lerp(kopf, 0.2 + k * 0.25)
		ziel.draw_line(p + Vector2(-d * s * 0.2, 0), p + Vector2(d * s * 0.2, s * 0.05), SCHWARZ, s * 0.07)
	var kr := kr_hilf(s)
	# Stehmähne
	for i in 6:
		var p := (pos + Vector2(d * s * 0.45, -s * 0.45)).lerp(kopf + Vector2(-d * kr * 0.2, -kr * 0.8), i / 5.0)
		_ell(ziel, p, s * 0.08, s * 0.16, SCHWARZ, -d * 0.5)
	for seite in [-1.0, 1.0]:
		_ohr_spitz(ziel, kopf, kr, seite, weiss, Color(0.3, 0.3, 0.32), rand, dicke, 0.9, 0.2, 0.5)
	_ellr(ziel, kopf, kr * 0.75, kr * 0.9, weiss, rand, dicke)
	for k in 2:
		ziel.draw_arc(kopf + Vector2(0, kr * (0.05 - k * 0.2)), kr * 0.45, PI * 1.3, PI * 1.7, 8, SCHWARZ, kr * 0.08)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		ziel.draw_line(kopf + Vector2(sw * kr * 0.72, kr * 0.1), kopf + Vector2(sw * kr * 0.45, kr * 0.2), SCHWARZ, kr * 0.08)
	_ellr(ziel, kopf + Vector2(d * kr * 0.05, kr * 0.62), kr * 0.5, kr * 0.36, Color(0.25, 0.25, 0.28), rand, dicke)
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(kopf + Vector2(float(seite) * kr * 0.2 + d * kr * 0.05, kr * 0.55), kr * 0.07, SCHWARZ)
	ziel.draw_arc(kopf + Vector2(d * kr * 0.05, kr * 0.62), kr * 0.24, PI * 0.25, PI * 0.75, 8, Color(0.8, 0.8, 0.8), max(1.0, dicke * 0.6))
	_augen(ziel, kopf, kr, d, Color(0.35, 0.2, 0.1), rand, dicke, 0.34, 0.24, -0.15)


static func kr_hilf(s: float) -> float:
	return s * 0.44


## Eine große Giraffe mit langem Hals, Flecken und Hörnchen.
static func _giraffe(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.98, 0.8, 0.4)
	var fleck := Color(0.75, 0.45, 0.2)
	var rand := Color(0.4, 0.22, 0.1)
	var koerper := pos + Vector2(0, -s * 0.25)
	_schatten(ziel, pos, s, 0.95)
	var ansatz := koerper + Vector2(-d * s * 0.7, -s * 0.15)
	ziel.draw_line(ansatz, ansatz + Vector2(-d * s * 0.2, s * 0.6), rand, dicke * 2.2)
	ziel.draw_line(ansatz, ansatz + Vector2(-d * s * 0.2, s * 0.6), fell, dicke)
	_ell(ziel, ansatz + Vector2(-d * s * 0.2, s * 0.65), s * 0.07, s * 0.12, Color(0.3, 0.15, 0.08))
	_beine(ziel, koerper, s, d, [-0.5, 0.45, -0.3, 0.65], 0.15, 1.1, 0.16, fell, Color(0, 0, 0, 0), Color(0.35, 0.2, 0.1), rand, dicke)
	_ellr(ziel, koerper, s * 0.78, s * 0.42, fell, rand, dicke)
	for p in [[-0.45, -0.1], [-0.1, -0.2], [0.25, -0.1], [-0.3, 0.18], [0.1, 0.15], [0.5, 0.1]]:
		_ell(ziel, koerper + Vector2(d * s * float(p[0]), s * float(p[1])), s * 0.13, s * 0.1, fleck, 0.3)
	var kopf := pos + Vector2(d * s * 0.9, -s * 2.05)
	var kr := s * 0.42
	_kurve(ziel, koerper + Vector2(d * s * 0.45, -s * 0.1), koerper + Vector2(d * s * 0.8, -s * 0.9), kopf + Vector2(0, kr * 0.4), s * 0.24, s * 0.16, fell, rand, dicke, 14)
	for k in 4:
		var t := 0.15 + k * 0.2
		var a := koerper + Vector2(d * s * 0.45, -s * 0.1)
		var b := koerper + Vector2(d * s * 0.8, -s * 0.9)
		var c := kopf + Vector2(0, kr * 0.4)
		var p := a.lerp(b, t).lerp(b.lerp(c, t), t)
		_ell(ziel, p + Vector2(d * s * 0.03 * (k % 2), 0), s * 0.1, s * 0.08, fleck)
	# Kleine Mähne
	for k in 6:
		var t := 0.1 + k * 0.15
		var a := koerper + Vector2(d * s * 0.35, -s * 0.2)
		var b := koerper + Vector2(d * s * 0.65, -s * 1.0)
		var c := kopf + Vector2(-d * kr * 0.4, kr * 0.1)
		var p := a.lerp(b, t).lerp(b.lerp(c, t), t)
		_ell(ziel, p + Vector2(-d * s * 0.12, 0), s * 0.06, s * 0.1, fleck, -d * 0.4)
	# Hörnchen
	for seite in [-0.3, 0.25]:
		var fuss := kopf + Vector2(float(seite) * kr, -kr * 0.7)
		var spitze := fuss + Vector2(0, -kr * 0.55)
		ziel.draw_line(fuss, spitze, rand, kr * 0.22)
		ziel.draw_line(fuss, spitze, fell, kr * 0.12)
		ziel.draw_circle(spitze, kr * 0.15, Color(0.4, 0.25, 0.12))
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, kopf + Vector2(sw * kr * 0.85, -kr * 0.3), kr * 0.38, kr * 0.15, fell, rand, dicke, sw * 0.4)
	_ellr(ziel, kopf, kr * 0.7, kr * 0.85, fell, rand, dicke)
	_ell(ziel, kopf + Vector2(0, -kr * 0.35), kr * 0.18, kr * 0.13, fleck)
	_ellr(ziel, kopf + Vector2(d * kr * 0.06, kr * 0.55), kr * 0.5, kr * 0.38, Color(0.98, 0.9, 0.7), rand, dicke)
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(kopf + Vector2(float(seite) * kr * 0.2 + d * kr * 0.06, kr * 0.5), kr * 0.06, rand)
	ziel.draw_arc(kopf + Vector2(d * kr * 0.06, kr * 0.6), kr * 0.25, PI * 0.25, PI * 0.75, 8, rand, max(1.0, dicke * 0.7))
	_augen(ziel, kopf, kr, d, Color(0.35, 0.2, 0.1), rand, dicke, 0.34, 0.25, -0.1)
	# Wimpern
	for seite in [-1.0, 1.0]:
		var auge := kopf + Vector2(d * kr * 0.08 + float(seite) * kr * 0.34, -kr * 0.1)
		ziel.draw_line(auge + Vector2(float(seite) * kr * 0.18, -kr * 0.18), auge + Vector2(float(seite) * kr * 0.3, -kr * 0.3), rand, max(1.0, dicke * 0.6))


## Ein dicker Elefant mit großen Ohren und geschwungenem Rüssel.
static func _elefant(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.66, 0.68, 0.74)
	var dunkel := Color(0.55, 0.57, 0.63)
	var rand := Color(0.25, 0.26, 0.32)
	_schatten(ziel, pos, s, 1.1)
	var ansatz := pos + Vector2(-d * s * 0.88, -s * 0.15)
	ziel.draw_line(ansatz, ansatz + Vector2(-d * s * 0.15, s * 0.5), rand, dicke * 2.4)
	ziel.draw_line(ansatz, ansatz + Vector2(-d * s * 0.15, s * 0.5), fell, dicke * 1.1)
	_ell(ziel, ansatz + Vector2(-d * s * 0.15, s * 0.56), s * 0.06, s * 0.1, rand)
	_beine(ziel, pos, s, d, [-0.55, 0.45, -0.3, 0.68], 0.15, 0.82, 0.3, fell, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke)
	for x in [-0.55, 0.45, -0.3, 0.68]:
		var f := pos + Vector2(d * s * float(x), s * 0.92)
		for k in 3:
			ziel.draw_circle(f + Vector2(s * (k - 1) * 0.08, 0), s * 0.035, Color(0.92, 0.9, 0.85))
	_ellr(ziel, pos, s * 0.95, s * 0.6, fell, rand, dicke)
	_ell(ziel, pos + Vector2(0, s * 0.3), s * 0.65, s * 0.2, fell.lightened(0.08))
	var kopf := pos + Vector2(d * s * 0.75, -s * 0.6)
	var kr := s * 0.55
	# Große Schlappohren
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var ohr := kopf + Vector2(sw * kr * 0.95, kr * 0.05)
		_ellr(ziel, ohr, kr * 0.62, kr * 0.75, dunkel, rand, dicke, sw * 0.2)
		_ell(ziel, ohr + Vector2(sw * kr * 0.08, kr * 0.05), kr * 0.4, kr * 0.52, Color(0.92, 0.7, 0.72), sw * 0.2)
	_ellr(ziel, kopf, kr * 0.75, kr * 0.75, fell, rand, dicke)
	# Rüssel mit Schwung nach oben
	var r0 := kopf + Vector2(d * kr * 0.1, kr * 0.35)
	var r1 := r0 + Vector2(d * kr * 0.15, kr * 0.9)
	var r2 := r0 + Vector2(d * kr * 0.75, kr * 0.65)
	_kurve(ziel, r0, r1, r2, kr * 0.26, kr * 0.13, fell, rand, dicke, 14)
	for k in 3:
		var t := 0.3 + k * 0.18
		var p := r0.lerp(r1, t).lerp(r1.lerp(r2, t), t)
		ziel.draw_arc(p, kr * 0.12, PI * 0.1, PI * 0.9, 5, rand, max(1.0, dicke * 0.5))
	# Kleine Stoßzähne
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var z := kopf + Vector2(sw * kr * 0.35 + d * kr * 0.1, kr * 0.55)
		_poly(ziel, PackedVector2Array([z + Vector2(-kr * 0.07, 0), z + Vector2(kr * 0.07, 0), z + Vector2(sw * kr * 0.12, kr * 0.3)]),
			Color(0.98, 0.96, 0.9), rand, dicke * 0.6)
	_augen(ziel, kopf, kr, d, Color(0.3, 0.25, 0.25), rand, dicke, 0.36, 0.2, -0.05)
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(kopf + Vector2(float(seite) * kr * 0.5 + d * kr * 0.08, kr * 0.25), kr * 0.1, Color(0.95, 0.65, 0.68, 0.7))


## Ein kräftiges Nashorn mit großem Horn und Panzerfalten.
static func _nashorn(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.6, 0.6, 0.64)
	var rand := Color(0.25, 0.25, 0.3)
	var horn := Color(0.93, 0.9, 0.8)
	_schatten(ziel, pos, s, 1.15)
	var ansatz := pos + Vector2(-d * s * 0.95, -s * 0.15)
	ziel.draw_line(ansatz, ansatz + Vector2(-d * s * 0.12, s * 0.35), rand, dicke * 2.2)
	_ell(ziel, ansatz + Vector2(-d * s * 0.12, s * 0.4), s * 0.05, s * 0.09, rand)
	_beine(ziel, pos, s, d, [-0.6, 0.5, -0.35, 0.72], 0.2, 0.75, 0.3, fell, Color(0, 0, 0, 0), Color(0.4, 0.4, 0.44), rand, dicke)
	_ellr(ziel, pos, s * 1.0, s * 0.55, fell, rand, dicke)
	_ell(ziel, pos + Vector2(0, s * 0.28), s * 0.7, s * 0.18, fell.lightened(0.08))
	# Panzerfalten
	for x in [-0.45, 0.35]:
		ziel.draw_arc(pos + Vector2(d * s * float(x), 0), s * 0.5, PI * 1.35, PI * 1.65, 8, rand, max(1.0, dicke * 0.7))
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.35)
	var kr := s * 0.5
	for seite in [-1.0, 1.0]:
		_ohr_spitz(ziel, kopf, kr, seite, fell, Color(0.85, 0.65, 0.68), rand, dicke, 0.7, 0.2, 0.5)
	_ellr(ziel, kopf, kr * 0.8, kr * 0.75, fell, rand, dicke)
	_augen(ziel, kopf + Vector2(-d * kr * 0.35, 0), kr, d, Color(0.35, 0.25, 0.2), rand, dicke, 0.3, 0.2, -0.15)
	var maul := kopf + Vector2(d * kr * 0.6, kr * 0.35)
	_ellr(ziel, maul, kr * 0.6, kr * 0.42, fell.lightened(0.05), rand, dicke)
	# Zwei Hörner auf der Nase
	var h1 := maul + Vector2(d * kr * 0.3, -kr * 0.3)
	_poly(ziel, PackedVector2Array([h1 + Vector2(-kr * 0.22, 0), h1 + Vector2(kr * 0.22, 0), h1 + Vector2(d * kr * 0.25, -kr * 0.9)]), horn, rand, dicke)
	var h2 := maul + Vector2(-d * kr * 0.05, -kr * 0.42)
	_poly(ziel, PackedVector2Array([h2 + Vector2(-kr * 0.13, 0), h2 + Vector2(kr * 0.13, 0), h2 + Vector2(d * kr * 0.1, -kr * 0.4)]), horn, rand, dicke)
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(maul + Vector2(float(seite) * kr * 0.25, kr * 0.05), kr * 0.07, rand)
	ziel.draw_arc(maul + Vector2(0, kr * 0.05), kr * 0.3, PI * 0.25, PI * 0.75, 8, rand, max(1.0, dicke * 0.7))


## Ein rosa Flamingo, der auf einem Bein steht.
static func _flamingo(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var rosa := Color(1.0, 0.55, 0.68)
	var dunkel := Color(0.92, 0.38, 0.52)
	var rand := Color(0.55, 0.15, 0.25)
	var bein := Color(0.95, 0.5, 0.55)
	_schatten(ziel, pos, s, 0.55)
	var koerper := pos + Vector2(0, -s * 0.55)
	# Standbein und angewinkeltes Bein
	var huefte := koerper + Vector2(0, s * 0.3)
	ziel.draw_line(huefte, pos + Vector2(0, s * 0.98), rand, s * 0.1 + dicke)
	ziel.draw_line(huefte, pos + Vector2(0, s * 0.98), bein, s * 0.1)
	ziel.draw_line(pos + Vector2(0, s * 0.98), pos + Vector2(d * s * 0.22, s * 0.98), bein, s * 0.08)
	var knie := huefte + Vector2(d * s * 0.35, s * 0.35)
	for lage in 2:
		var w := s * 0.1 + (dicke if lage == 0 else 0.0)
		var f := rand if lage == 0 else bein
		ziel.draw_line(huefte, knie, f, w)
		ziel.draw_line(knie, knie + Vector2(-d * s * 0.3, s * 0.1), f, w)
	ziel.draw_circle(knie, s * 0.07, bein.darkened(0.15))
	# Schwanzfedern und Körper
	_poly(ziel, PackedVector2Array([koerper + Vector2(-d * s * 0.4, -s * 0.15), koerper + Vector2(-d * s * 0.9, s * 0.05),
		koerper + Vector2(-d * s * 0.4, s * 0.25)]), dunkel, rand, dicke)
	_ellr(ziel, koerper, s * 0.6, s * 0.38, rosa, rand, dicke)
	_ellr(ziel, koerper + Vector2(-d * s * 0.1, -s * 0.03), s * 0.38, s * 0.22, dunkel, dunkel, 0.0, -d * 0.2)
	ziel.draw_colored_polygon(PackedVector2Array([koerper + Vector2(-d * s * 0.45, -s * 0.05), koerper + Vector2(-d * s * 0.2, s * 0.05),
		koerper + Vector2(-d * s * 0.4, s * 0.15)]), SCHWARZ)
	# S-förmiger Hals
	var kopf := koerper + Vector2(d * s * 0.5, -s * 1.15)
	var a := koerper + Vector2(d * s * 0.4, -s * 0.15)
	_kurve(ziel, a, a + Vector2(d * s * 0.5, -s * 0.2), a + Vector2(d * s * 0.1, -s * 0.55), s * 0.12, s * 0.1, rosa, rand, dicke, 10)
	_kurve(ziel, a + Vector2(d * s * 0.1, -s * 0.55), a + Vector2(-d * s * 0.25, -s * 0.85), kopf, s * 0.1, s * 0.1, rosa, rand, dicke, 10)
	var kr := s * 0.3
	_ellr(ziel, kopf, kr, kr * 0.9, rosa, rand, dicke)
	# Geknickter Schnabel mit schwarzer Spitze
	var sb := kopf + Vector2(d * kr * 0.6, kr * 0.1)
	_poly(ziel, PackedVector2Array([sb + Vector2(0, -kr * 0.35), sb + Vector2(d * kr * 0.9, -kr * 0.1), sb + Vector2(d * kr * 0.75, kr * 0.5), sb + Vector2(0, kr * 0.25)]),
		Color(0.98, 0.95, 0.9), rand, dicke * 0.7)
	ziel.draw_colored_polygon(PackedVector2Array([sb + Vector2(d * kr * 0.62, -kr * 0.14), sb + Vector2(d * kr * 0.9, -kr * 0.1),
		sb + Vector2(d * kr * 0.75, kr * 0.5), sb + Vector2(d * kr * 0.55, kr * 0.33)]), SCHWARZ)
	var auge := kopf + Vector2(d * kr * 0.1, -kr * 0.15)
	ziel.draw_circle(auge, kr * 0.3, Color.WHITE)
	ziel.draw_circle(auge + Vector2(d * kr * 0.06, 0), kr * 0.2, SCHWARZ)
	ziel.draw_circle(auge + Vector2(-kr * 0.02, -kr * 0.08), kr * 0.08, Color.WHITE)
	ziel.draw_circle(kopf + Vector2(-d * kr * 0.2, kr * 0.4), kr * 0.15, Color(1.0, 0.4, 0.5, 0.6))


# ------------------------------------------------------------------ Eiswelt


## Ein Rentier mit großem Geweih und hellem Brustfell.
static func _rentier(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.6, 0.45, 0.32)
	var hell := Color(0.95, 0.9, 0.82)
	var rand := Color(0.28, 0.18, 0.1)
	var geweih := Color(0.88, 0.8, 0.62)
	_schatten(ziel, pos, s, 1.05)
	_ellr(ziel, pos + Vector2(-d * s * 0.9, -s * 0.25), s * 0.12, s * 0.15, hell, rand, dicke)
	_beine(ziel, pos, s, d, [-0.58, 0.5, -0.36, 0.72], 0.2, 0.8, 0.18, fell, fell.darkened(0.25), Color(0.25, 0.2, 0.18), rand, dicke)
	_ellr(ziel, pos, s * 0.9, s * 0.48, fell, rand, dicke)
	_ell(ziel, pos + Vector2(0, s * 0.25), s * 0.6, s * 0.15, fell.lightened(0.15))
	var kopf := pos + Vector2(d * s * 0.9, -s * 1.0)
	var kr := s * 0.42
	_kurve(ziel, pos + Vector2(d * s * 0.45, -s * 0.2), pos + Vector2(d * s * 0.85, -s * 0.5), kopf + Vector2(0, kr * 0.3), s * 0.3, s * 0.22, fell, rand, dicke, 8)
	# Helle Halskrause
	for k in 5:
		var p := (pos + Vector2(d * s * 0.8, -s * 0.1)).lerp(kopf + Vector2(d * kr * 0.1, kr * 0.75), k / 4.0)
		_ell(ziel, p, s * 0.2, s * 0.14, hell, d * 0.3)
	# Geweih
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var basis := kopf + Vector2(sw * kr * 0.35, -kr * 0.7)
		var p := basis
		for lage in 2:
			var f := rand if lage == 0 else geweih
			var extra := dicke * 2.0 if lage == 0 else 0.0
			p = basis
			for k in 3:
				var q := p + Vector2(sw * kr * (0.45 - k * 0.1), -kr * 0.6)
				ziel.draw_line(p, q, f, kr * (0.16 - k * 0.03) + extra)
				ziel.draw_line(q, q + Vector2(-sw * kr * 0.3, -kr * 0.35), f, kr * 0.1 + extra)
				p = q
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, kopf + Vector2(sw * kr * 0.9, -kr * 0.3), kr * 0.38, kr * 0.16, fell, rand, dicke, sw * 0.35)
	_ellr(ziel, kopf, kr * 0.72, kr * 0.85, fell, rand, dicke)
	_ellr(ziel, kopf + Vector2(d * kr * 0.06, kr * 0.58), kr * 0.45, kr * 0.33, hell, rand, dicke)
	_ellr(ziel, kopf + Vector2(d * kr * 0.06, kr * 0.42), kr * 0.18, kr * 0.12, Color(0.2, 0.12, 0.1), rand, dicke * 0.4)
	ziel.draw_arc(kopf + Vector2(d * kr * 0.06, kr * 0.55), kr * 0.2, PI * 0.2, PI * 0.8, 6, rand, max(1.0, dicke * 0.6))
	_augen(ziel, kopf, kr, d, Color(0.3, 0.18, 0.1), rand, dicke, 0.34, 0.24, -0.12)


## Eine kugelrunde Robbe, die auf dem Bauch liegt.
static func _robbe(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.62, 0.66, 0.72)
	var hell := Color(0.85, 0.88, 0.92)
	var rand := Color(0.25, 0.28, 0.35)
	_schatten(ziel, pos, s, 1.1)
	var koerper := pos + Vector2(0, s * 0.45)
	# Schwanzflossen
	var hinten := koerper + Vector2(-d * s * 0.9, s * 0.2)
	for k in [-1.0, 1.0]:
		_ellr(ziel, hinten + Vector2(-d * s * 0.15, float(k) * s * 0.12), s * 0.25, s * 0.1, fell.darkened(0.1), rand, dicke, float(k) * 0.5)
	_ellr(ziel, koerper, s * 0.95, s * 0.45, fell, rand, dicke)
	_ell(ziel, koerper + Vector2(d * s * 0.1, s * 0.2), s * 0.7, s * 0.2, hell)
	for p in [[-0.5, -0.2], [-0.2, -0.3], [-0.6, 0.05], [0.0, -0.15]]:
		ziel.draw_circle(koerper + Vector2(d * s * float(p[0]), s * float(p[1])), s * 0.05, fell.darkened(0.2))
	# Vorderflosse
	_ellr(ziel, koerper + Vector2(d * s * 0.35, s * 0.35), s * 0.25, s * 0.1, fell.darkened(0.1), rand, dicke, d * 0.4)
	var kopf := koerper + Vector2(d * s * 0.7, -s * 0.5)
	var kr := s * 0.45
	_ellr(ziel, kopf, kr, kr * 0.9, fell, rand, dicke)
	_augen(ziel, kopf, kr, d, SCHWARZ, rand, dicke, 0.36, 0.28, -0.15)
	var maul := kopf + Vector2(d * kr * 0.08, kr * 0.4)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ell(ziel, maul + Vector2(sw * kr * 0.18, kr * 0.05), kr * 0.22, kr * 0.17, hell)
		for k in 3:
			var a := maul + Vector2(sw * kr * 0.25, kr * (0.0 + k * 0.08))
			ziel.draw_line(a, a + Vector2(sw * kr * 0.45, kr * (k - 1) * 0.1), rand, max(1.0, dicke * 0.4))
	_ellr(ziel, maul + Vector2(0, -kr * 0.08), kr * 0.13, kr * 0.09, SCHWARZ, rand, dicke * 0.4)


## Bären: Eisbär oder Panda.
static func _baer(ziel: CanvasItem, pos: Vector2, s: float, d: float, panda: bool) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.97, 0.96, 0.92)
	var dunkel := Color(0.15, 0.15, 0.18) if panda else fell
	var rand := Color(0.2, 0.2, 0.25) if panda else Color(0.5, 0.5, 0.55)
	_schatten(ziel, pos, s, 1.05)
	_beine(ziel, pos, s, d, [-0.55, 0.45, -0.32, 0.68], 0.1, 0.8, 0.3, dunkel, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke, true)
	_ellr(ziel, pos, s * 0.92, s * 0.58, fell, rand, dicke)
	if panda:
		# Schwarzes Band über die Schultern
		_ell(ziel, pos + Vector2(d * s * 0.45, -s * 0.05), s * 0.32, s * 0.55, dunkel, d * 0.3)
	else:
		_ell(ziel, pos + Vector2(-d * s * 0.1, -s * 0.25), s * 0.55, s * 0.2, Color(0.9, 0.9, 0.86))
	var kopf := pos + Vector2(d * s * 0.75, -s * 0.6)
	var kr := s * 0.52
	for seite in [-1.0, 1.0]:
		_ohr_rund(ziel, kopf + Vector2(float(seite) * kr * 0.72, -kr * 0.68), kr * 0.25, dunkel, Color(0.3, 0.3, 0.33) if panda else Color(0.88, 0.85, 0.8), rand, dicke)
	_ellr(ziel, kopf, kr * 0.95, kr * 0.85, fell, rand, dicke)
	if panda:
		for seite in [-1.0, 1.0]:
			var sw: float = seite
			_ell(ziel, kopf + Vector2(d * kr * 0.08 + sw * kr * 0.38, -kr * 0.05), kr * 0.26, kr * 0.34, dunkel, -sw * 0.5)
		_augen(ziel, kopf, kr, d, Color(0.25, 0.2, 0.2), dunkel, dicke * 0.3, 0.38, 0.16, -0.08)
		_schnauze(ziel, kopf, kr, d, Color(0.99, 0.99, 0.97), SCHWARZ, rand, dicke, 0.4, 0.28, 0.42)
		# Bambusstange
		var b := pos + Vector2(d * s * 1.15, s * 0.1)
		ziel.draw_line(b + Vector2(0, -s * 0.5), b + Vector2(0, s * 0.85), Color(0.25, 0.45, 0.15), s * 0.13 + dicke)
		ziel.draw_line(b + Vector2(0, -s * 0.5), b + Vector2(0, s * 0.85), Color(0.5, 0.78, 0.3), s * 0.13)
		for k in 3:
			ziel.draw_line(b + Vector2(-s * 0.07, s * (-0.2 + k * 0.35)), b + Vector2(s * 0.07, s * (-0.2 + k * 0.35)), Color(0.3, 0.5, 0.18), max(1.0, dicke))
		_ell(ziel, b + Vector2(d * s * 0.15, -s * 0.5), s * 0.2, s * 0.07, Color(0.4, 0.7, 0.25), -d * 0.5)
	else:
		_augen(ziel, kopf, kr, d, SCHWARZ, rand, dicke, 0.34, 0.17, -0.12)
		_schnauze(ziel, kopf, kr, d, Color(0.92, 0.9, 0.85), SCHWARZ, rand, dicke, 0.4, 0.3, 0.4)
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(kopf + Vector2(float(seite) * kr * 0.58 + d * kr * 0.08, kr * 0.28), kr * 0.11, Color(1.0, 0.6, 0.65, 0.6))


## Ein Schneeleopard ist eine Katze, siehe _katze("leopard").


# ------------------------------------------------------------------ Dschungel

## Ein gemütliches Faultier, das an einem Ast hängt.
static func _faultier(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.62, 0.52, 0.4)
	var hell := Color(0.92, 0.85, 0.72)
	var rand := Color(0.3, 0.22, 0.15)
	var holz := Color(0.5, 0.33, 0.18)
	_schatten(ziel, pos, s, 0.8)
	# Ast auf zwei Pfosten
	var ast_y := pos.y - s * 0.7
	for x in [-1.0, 1.0]:
		ziel.draw_line(Vector2(pos.x + float(x) * s * 1.0, ast_y), Vector2(pos.x + float(x) * s * 1.0, pos.y + s * 1.0), rand, s * 0.14 + dicke)
		ziel.draw_line(Vector2(pos.x + float(x) * s * 1.0, ast_y), Vector2(pos.x + float(x) * s * 1.0, pos.y + s * 1.0), holz, s * 0.14)
	ziel.draw_line(Vector2(pos.x - s * 1.15, ast_y), Vector2(pos.x + s * 1.15, ast_y), rand, s * 0.16 + dicke)
	ziel.draw_line(Vector2(pos.x - s * 1.15, ast_y), Vector2(pos.x + s * 1.15, ast_y), holz, s * 0.16)
	_ell(ziel, Vector2(pos.x + s * 0.6, ast_y - s * 0.1), s * 0.15, s * 0.07, Color(0.35, 0.65, 0.25), 0.4)
	var koerper := pos + Vector2(0, -s * 0.05)
	# Arme hoch zum Ast mit Krallen
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var hand := Vector2(pos.x + sw * s * 0.5, ast_y)
		_kurve(ziel, koerper + Vector2(sw * s * 0.35, -s * 0.2), koerper + Vector2(sw * s * 0.6, -s * 0.5), hand, s * 0.15, s * 0.12, fell, rand, dicke, 8)
		for k in 3:
			ziel.draw_line(hand + Vector2(s * (k - 1) * 0.07, -s * 0.05), hand + Vector2(s * (k - 1) * 0.07 + sw * s * 0.04, -s * 0.18), Color(0.25, 0.2, 0.15), max(1.0, dicke * 0.7))
	# Beine baumeln
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, koerper + Vector2(sw * s * 0.3, s * 0.55), s * 0.15, s * 0.25, fell, rand, dicke, -sw * 0.3)
	_ellr(ziel, koerper, s * 0.55, s * 0.62, fell, rand, dicke)
	_ell(ziel, koerper + Vector2(0, s * 0.12), s * 0.35, s * 0.4, fell.lightened(0.12))
	var kopf := pos + Vector2(d * s * 0.05, -s * 0.55)
	var kr := s * 0.45
	_ellr(ziel, kopf, kr, kr * 0.88, fell, rand, dicke)
	_ell(ziel, kopf + Vector2(d * kr * 0.05, kr * 0.1), kr * 0.82, kr * 0.65, hell)
	# Typische dunkle Augenstreifen
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ell(ziel, kopf + Vector2(d * kr * 0.05 + sw * kr * 0.38, kr * 0.02), kr * 0.32, kr * 0.16, Color(0.35, 0.25, 0.18), sw * 0.35)
	for seite in [-1.0, 1.0]:
		var auge := kopf + Vector2(d * kr * 0.05 + float(seite) * kr * 0.34, 0)
		ziel.draw_circle(auge, kr * 0.12, SCHWARZ)
		ziel.draw_circle(auge + Vector2(-kr * 0.03, -kr * 0.04), kr * 0.05, Color.WHITE)
	var nase := kopf + Vector2(d * kr * 0.05, kr * 0.3)
	_ellr(ziel, nase, kr * 0.13, kr * 0.09, Color(0.25, 0.18, 0.12), rand, dicke * 0.4)
	ziel.draw_arc(nase + Vector2(0, kr * 0.02), kr * 0.25, PI * 0.15, PI * 0.85, 8, rand, max(1.0, dicke * 0.7))


## Ein großer, gutmütiger Gorilla auf allen vieren.
static func _gorilla(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.25, 0.25, 0.28)
	var haut := Color(0.42, 0.4, 0.42)
	var silber := Color(0.6, 0.6, 0.64)
	var rand := Color(0.08, 0.08, 0.1)
	_schatten(ziel, pos, s, 1.05)
	# Hinterbeine kurz, Arme lang
	_beine(ziel, pos, s, d, [-0.55, -0.3], 0.2, 0.7, 0.28, fell, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke, true)
	_ellr(ziel, pos + Vector2(-d * s * 0.05, 0), s * 0.75, s * 0.5, fell, rand, dicke, -d * 0.25)
	_ell(ziel, pos + Vector2(-d * s * 0.3, -s * 0.2), s * 0.4, s * 0.2, silber, -d * 0.25)
	for x in [0.35, 0.65]:
		var schulter := pos + Vector2(d * s * float(x), -s * 0.3)
		var hand := pos + Vector2(d * s * (float(x) + 0.12), s * 0.9)
		_kurve(ziel, schulter, schulter + Vector2(d * s * 0.15, s * 0.5), hand, s * 0.2, s * 0.17, fell, rand, dicke, 8)
		_ellr(ziel, hand + Vector2(0, s * 0.05), s * 0.17, s * 0.1, haut, rand, dicke)
	_ellr(ziel, pos + Vector2(d * s * 0.45, -s * 0.35), s * 0.5, s * 0.45, fell, rand, dicke)
	_ell(ziel, pos + Vector2(d * s * 0.55, -s * 0.2), s * 0.28, s * 0.25, haut.darkened(0.1))
	var kopf := pos + Vector2(d * s * 0.7, -s * 0.85)
	var kr := s * 0.45
	for seite in [-1.0, 1.0]:
		_ohr_rund(ziel, kopf + Vector2(float(seite) * kr * 0.85, -kr * 0.05), kr * 0.16, fell, haut, rand, dicke)
	_ellr(ziel, kopf + Vector2(0, -kr * 0.25), kr * 0.8, kr * 0.85, fell, rand, dicke)
	# Gesicht mit kräftiger Stirn
	_ellr(ziel, kopf + Vector2(d * kr * 0.05, kr * 0.15), kr * 0.68, kr * 0.6, haut, rand, dicke * 0.6)
	_ell(ziel, kopf + Vector2(d * kr * 0.05, -kr * 0.22), kr * 0.6, kr * 0.15, fell.lightened(0.05))
	_augen(ziel, kopf, kr, d, Color(0.4, 0.25, 0.12), rand, dicke, 0.28, 0.17, -0.02)
	var nase := kopf + Vector2(d * kr * 0.05, kr * 0.25)
	_ell(ziel, nase, kr * 0.25, kr * 0.13, haut.darkened(0.3))
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(nase + Vector2(float(seite) * kr * 0.1, 0), kr * 0.05, rand)
	ziel.draw_arc(nase + Vector2(0, kr * 0.12), kr * 0.25, PI * 0.2, PI * 0.8, 8, rand, max(1.0, dicke * 0.7))


## Ein frecher kleiner Affe mit Ringelschwanz.
static func _affe(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.58, 0.38, 0.22)
	var haut := Color(0.98, 0.85, 0.7)
	var rand := Color(0.28, 0.16, 0.08)
	_schatten(ziel, pos, s, 0.8)
	# Ringelschwanz
	var ansatz := pos + Vector2(-d * s * 0.4, s * 0.55)
	_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.9, s * 0.3), ansatz + Vector2(-d * s * 0.85, -s * 0.5), s * 0.08, s * 0.07, fell, rand, dicke, 12)
	ziel.draw_arc(ansatz + Vector2(-d * s * 0.7, -s * 0.6), s * 0.17, 0.0, TAU * 0.8, 10, rand, s * 0.14 + dicke)
	ziel.draw_arc(ansatz + Vector2(-d * s * 0.7, -s * 0.6), s * 0.17, 0.0, TAU * 0.8, 10, fell, s * 0.14)
	# Sitzender Körper mit Beinen
	var koerper := pos + Vector2(0, s * 0.35)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, koerper + Vector2(sw * s * 0.35, s * 0.4), s * 0.22, s * 0.18, fell, rand, dicke)
		_ellr(ziel, koerper + Vector2(sw * s * 0.45, s * 0.55), s * 0.15, s * 0.08, haut, rand, dicke * 0.7)
	_ellr(ziel, koerper, s * 0.48, s * 0.55, fell, rand, dicke)
	_ell(ziel, koerper + Vector2(d * s * 0.05, s * 0.1), s * 0.3, s * 0.38, haut.darkened(0.08))
	# Arme, einer winkt
	_kurve(ziel, koerper + Vector2(-d * s * 0.35, -s * 0.2), koerper + Vector2(-d * s * 0.55, s * 0.2), koerper + Vector2(-d * s * 0.3, s * 0.35), s * 0.1, s * 0.09, fell, rand, dicke, 8)
	var hand := koerper + Vector2(d * s * 0.85, -s * 0.85)
	_kurve(ziel, koerper + Vector2(d * s * 0.35, -s * 0.2), koerper + Vector2(d * s * 0.8, -s * 0.25), hand, s * 0.1, s * 0.09, fell, rand, dicke, 8)
	_ellr(ziel, hand, s * 0.12, s * 0.12, haut, rand, dicke * 0.7)
	var kopf := pos + Vector2(d * s * 0.05, -s * 0.55)
	var kr := s * 0.48
	for seite in [-1.0, 1.0]:
		_ohr_rund(ziel, kopf + Vector2(float(seite) * kr * 1.0, 0), kr * 0.3, fell, haut, rand, dicke)
	_ellr(ziel, kopf, kr * 0.9, kr * 0.85, fell, rand, dicke)
	# Herzförmiges Gesicht
	for seite in [-1.0, 1.0]:
		_ell(ziel, kopf + Vector2(float(seite) * kr * 0.28 + d * kr * 0.05, -kr * 0.12), kr * 0.36, kr * 0.36, haut)
	_ell(ziel, kopf + Vector2(d * kr * 0.05, kr * 0.32), kr * 0.55, kr * 0.4, haut)
	_augen(ziel, kopf, kr, d, Color(0.4, 0.22, 0.1), rand, dicke, 0.28, 0.22, -0.12)
	var nase := kopf + Vector2(d * kr * 0.05, kr * 0.2)
	for seite in [-1.0, 1.0]:
		ziel.draw_circle(nase + Vector2(float(seite) * kr * 0.07, 0), kr * 0.04, rand)
	ziel.draw_arc(nase + Vector2(0, kr * 0.08), kr * 0.25, PI * 0.15, PI * 0.85, 8, rand, max(1.0, dicke * 0.7))


# ------------------------------------------------------------------ Große Tiere (neu)

## Kopf eines Huftiers: Kopf, Schnauze mit Nasenlöchern, Augen. Gibt die Kopfmitte zurück.
static func _huftier_kopf(ziel: CanvasItem, kopf: Vector2, kr: float, d: float, fell: Color, maul: Color, rand: Color, dicke: float,
		iris := Color(0.3, 0.18, 0.1), lang := 0.6) -> void:
	_ellr(ziel, kopf, kr * 0.72, kr * 0.82, fell, rand, dicke)
	var m := kopf + Vector2(d * kr * 0.12, kr * lang)
	_ellr(ziel, m, kr * 0.52, kr * 0.38, maul, rand, dicke)
	if TierDaten.pose != "hinten":
		for seite in [-1.0, 1.0]:
			ziel.draw_circle(m + Vector2(float(seite) * kr * 0.2, -kr * 0.05), kr * 0.07, rand)
		ziel.draw_arc(m + Vector2(0, kr * 0.05), kr * 0.22, PI * 0.25, PI * 0.75, 8, rand, max(1.0, dicke * 0.6))
	_augen(ziel, kopf, kr, d, iris, rand, dicke, 0.34, 0.23, -0.12)


## Eine gefleckte Kuh mit Hörnchen, rosa Schnauze und Euter.
static func _kuh(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.98, 0.97, 0.94)
	var fleck := Color(0.15, 0.14, 0.15)
	var rosa := Color(0.98, 0.72, 0.75)
	var rand := Color(0.15, 0.13, 0.14)
	_schatten(ziel, pos, s, 1.1)
	var ansatz := pos + Vector2(-d * s * 0.95, -s * 0.25)
	_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.15, s * 0.3), ansatz + Vector2(-d * s * 0.1, s * 0.7), s * 0.05, s * 0.04, fell, rand, dicke, 8)
	_ell(ziel, ansatz + Vector2(-d * s * 0.1, s * 0.78), s * 0.09, s * 0.13, fleck)
	_beine(ziel, pos, s, d, [-0.62, 0.55, -0.4, 0.78], 0.2, 0.8, 0.22, fell, Color(0, 0, 0, 0), Color(0.3, 0.25, 0.22), rand, dicke)
	_ellr(ziel, pos, s * 1.0, s * 0.55, fell, rand, dicke)
	for p in [[-0.5, -0.15, 0.28, 0.2], [0.15, -0.25, 0.22, 0.16], [-0.1, 0.18, 0.2, 0.14], [0.55, 0.1, 0.16, 0.13]]:
		_ell(ziel, pos + Vector2(d * s * float(p[0]), s * float(p[1])), s * float(p[2]), s * float(p[3]), fleck, 0.3)
	# Euter
	_ellr(ziel, pos + Vector2(-d * s * 0.2, s * 0.5), s * 0.2, s * 0.13, rosa, rand, dicke * 0.7)
	var kopf := pos + Vector2(d * s * 1.0, -s * 0.55)
	var kr := s * 0.48
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		# Hörnchen und Ohren
		var h := kopf + Vector2(sw * kr * 0.42, -kr * 0.7)
		ziel.draw_line(h, h + Vector2(sw * kr * 0.25, -kr * 0.32), rand, kr * 0.22)
		ziel.draw_line(h, h + Vector2(sw * kr * 0.25, -kr * 0.32), Color(0.95, 0.9, 0.75), kr * 0.13)
		_ellr(ziel, kopf + Vector2(sw * kr * 0.92, -kr * 0.3), kr * 0.36, kr * 0.16, fell, rand, dicke, sw * 0.3)
	_huftier_kopf(ziel, kopf, kr, d, fell, rosa, rand, dicke)
	_ell(ziel, kopf + Vector2(-d * kr * 0.3, -kr * 0.4), kr * 0.25, kr * 0.2, fleck)


## Ein Pferd mit Mähne, langem Schweif und schlankem Kopf.
static func _pferd(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.62, 0.38, 0.2)
	var haar := Color(0.22, 0.14, 0.08)
	var rand := Color(0.2, 0.11, 0.05)
	var koerper := pos + Vector2(0, -s * 0.15)
	_schatten(ziel, pos, s, 1.05)
	var ansatz := koerper + Vector2(-d * s * 0.85, -s * 0.2)
	_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.45, s * 0.2), ansatz + Vector2(-d * s * 0.3, s * 0.9), s * 0.14, s * 0.08, haar, rand, dicke, 10)
	_beine(ziel, koerper, s, d, [-0.55, 0.5, -0.35, 0.72], 0.2, 0.95, 0.18, fell, Color(0, 0, 0, 0), Color(0.18, 0.14, 0.12), rand, dicke)
	for x in [-0.55, 0.5, -0.35, 0.72]:
		ziel.draw_rect(Rect2(koerper + Vector2(d * s * float(x) - s * 0.09, s * 0.95), Vector2(s * 0.18, s * 0.06)), Color(0.98, 0.95, 0.9))
	_ellr(ziel, koerper, s * 0.92, s * 0.48, fell, rand, dicke)
	var kopf := koerper + Vector2(d * s * 1.05, -s * 1.05)
	var kr := s * 0.4
	_kurve(ziel, koerper + Vector2(d * s * 0.5, -s * 0.15), koerper + Vector2(d * s * 0.85, -s * 0.55), kopf + Vector2(-d * kr * 0.2, kr * 0.3), s * 0.3, s * 0.2, fell, rand, dicke, 10)
	# Mähne
	for k in 6:
		var p := (koerper + Vector2(d * s * 0.45, -s * 0.4)).lerp(kopf + Vector2(-d * kr * 0.5, -kr * 0.6), k / 5.0)
		_ell(ziel, p + Vector2(-d * s * 0.1, 0), s * 0.12, s * 0.18, haar, -d * 0.5)
	for seite in [-1.0, 1.0]:
		_ohr_spitz(ziel, kopf, kr, seite, fell, fell.darkened(0.3), rand, dicke, 0.8, 0.2, 0.4)
	_ellr(ziel, kopf, kr * 0.7, kr * 0.8, fell, rand, dicke)
	var maul := kopf + Vector2(d * kr * 0.35, kr * 0.75)
	_ellr(ziel, maul, kr * 0.5, kr * 0.45, fell.lightened(0.12), rand, dicke)
	ziel.draw_circle(maul + Vector2(d * kr * 0.2, -kr * 0.05), kr * 0.07, rand)
	ziel.draw_arc(maul + Vector2(0, kr * 0.1), kr * 0.2, PI * 0.25, PI * 0.75, 8, rand, max(1.0, dicke * 0.6))
	# Blesse und Stirnhaar
	_ell(ziel, kopf + Vector2(d * kr * 0.1, kr * 0.15), kr * 0.12, kr * 0.4, Color(0.98, 0.95, 0.9))
	_ell(ziel, kopf + Vector2(0, -kr * 0.7), kr * 0.3, kr * 0.2, haar)
	_augen(ziel, kopf, kr, d, Color(0.3, 0.18, 0.1), rand, dicke, 0.34, 0.23, -0.15)


## Ein dickes Nilpferd mit riesigem Maul und kleinen Öhrchen.
static func _nilpferd(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.6, 0.52, 0.62)
	var bauch := Color(0.85, 0.66, 0.68)
	var rand := Color(0.25, 0.2, 0.27)
	_schatten(ziel, pos, s, 1.2)
	ziel.draw_line(pos + Vector2(-d * s * 1.0, -s * 0.1), pos + Vector2(-d * s * 1.12, s * 0.15), rand, dicke * 2.5)
	_beine(ziel, pos, s, d, [-0.6, 0.5, -0.35, 0.75], 0.35, 0.65, 0.32, fell, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke)
	_ellr(ziel, pos, s * 1.08, s * 0.62, fell, rand, dicke)
	_ell(ziel, pos + Vector2(0, s * 0.35), s * 0.75, s * 0.2, bauch)
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.35)
	var kr := s * 0.55
	for seite in [-1.0, 1.0]:
		_ohr_rund(ziel, kopf + Vector2(float(seite) * kr * 0.5 - d * kr * 0.1, -kr * 0.75), kr * 0.14, fell, bauch, rand, dicke)
	_ellr(ziel, kopf, kr * 0.8, kr * 0.75, fell, rand, dicke)
	# Riesige Schnauze
	var maul := kopf + Vector2(d * kr * 0.35, kr * 0.55)
	_ellr(ziel, maul, kr * 0.85, kr * 0.55, fell.lightened(0.08), rand, dicke)
	_ell(ziel, maul + Vector2(0, kr * 0.25), kr * 0.65, kr * 0.22, bauch)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		ziel.draw_circle(maul + Vector2(sw * kr * 0.35, -kr * 0.3), kr * 0.1, rand)
		# Zähnchen
		_poly(ziel, PackedVector2Array([maul + Vector2(sw * kr * 0.45 - kr * 0.07, kr * 0.2), maul + Vector2(sw * kr * 0.45 + kr * 0.07, kr * 0.2),
			maul + Vector2(sw * kr * 0.45, kr * 0.42)]), Color(0.98, 0.96, 0.9), rand, dicke * 0.5)
	ziel.draw_arc(maul + Vector2(0, kr * 0.05), kr * 0.55, PI * 0.15, PI * 0.85, 10, rand, max(1.0, dicke * 0.7))
	_augen(ziel, kopf + Vector2(-d * kr * 0.15, -kr * 0.15), kr, d, Color(0.35, 0.22, 0.2), rand, dicke, 0.3, 0.2, -0.2)


## Ein schwerer Kaffernbüffel mit großen, geschwungenen Hörnern.
static func _bueffel(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.28, 0.22, 0.2)
	var hell := Color(0.4, 0.33, 0.3)
	var horn := Color(0.6, 0.55, 0.5)
	var rand := Color(0.08, 0.06, 0.06)
	_schatten(ziel, pos, s, 1.1)
	var ansatz := pos + Vector2(-d * s * 0.95, -s * 0.25)
	_kurve(ziel, ansatz, ansatz + Vector2(-d * s * 0.15, s * 0.3), ansatz + Vector2(-d * s * 0.1, s * 0.7), s * 0.05, s * 0.04, fell, rand, dicke, 8)
	_ell(ziel, ansatz + Vector2(-d * s * 0.1, s * 0.78), s * 0.08, s * 0.13, rand)
	_beine(ziel, pos, s, d, [-0.62, 0.55, -0.4, 0.78], 0.2, 0.8, 0.24, fell, Color(0, 0, 0, 0), rand, rand, dicke)
	_ellr(ziel, pos, s * 1.0, s * 0.56, fell, rand, dicke)
	# Kräftiger Buckel
	_ellr(ziel, pos + Vector2(d * s * 0.4, -s * 0.35), s * 0.5, s * 0.35, fell, rand, dicke)
	_ell(ziel, pos + Vector2(d * s * 0.4, -s * 0.2), s * 0.45, s * 0.3, fell)
	_ell(ziel, pos + Vector2(-d * s * 0.2, -s * 0.2), s * 0.4, s * 0.15, hell)
	var kopf := pos + Vector2(d * s * 1.0, -s * 0.2)
	var kr := s * 0.48
	# Hörner: von der Stirn zur Seite, dann nach oben
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var a := kopf + Vector2(sw * kr * 0.2, -kr * 0.6)
		var b := a + Vector2(sw * kr * 1.0, kr * 0.25)
		var c := a + Vector2(sw * kr * 1.15, -kr * 0.55)
		_kurve(ziel, a, b, c, kr * 0.2, kr * 0.07, horn, rand, dicke, 10)
	_ell(ziel, kopf + Vector2(0, -kr * 0.62), kr * 0.4, kr * 0.16, horn)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, kopf + Vector2(sw * kr * 0.85, -kr * 0.1), kr * 0.32, kr * 0.15, fell, rand, dicke, sw * 0.2)
	_huftier_kopf(ziel, kopf, kr, d, fell, hell, rand, dicke, Color(0.45, 0.25, 0.12), 0.55)


## Ein großer Strauß auf langen Beinen mit flauschigem Gefieder.
static func _strauss(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var feder := Color(0.18, 0.16, 0.17)
	var weiss := Color(0.97, 0.96, 0.94)
	var haut := Color(0.92, 0.7, 0.66)
	var rand := Color(0.06, 0.05, 0.06)
	_schatten(ziel, pos, s, 0.75)
	var koerper := pos + Vector2(0, -s * 1.1)
	# Zwei lange Beine mit Knie
	for k in 2:
		var x := (-0.18 if k == 0 else 0.2)
		var oben := koerper + Vector2(d * s * x, s * 0.25)
		var knie := oben + Vector2(d * s * 0.12, s * 0.6)
		var fuss := pos + Vector2(d * s * (x + 0.02), s * 0.95)
		var f := haut.darkened(0.12 if k == 0 else 0.0)
		_kurve(ziel, oben, knie, fuss, s * 0.1, s * 0.06, f, rand, dicke, 8)
		_ellr(ziel, fuss + Vector2(d * s * 0.1, 0), s * 0.15, s * 0.06, f, rand, dicke)
	# Gefieder
	_ellr(ziel, koerper, s * 0.8, s * 0.5, feder, rand, dicke)
	for i in 4:
		_ell(ziel, koerper + Vector2(-d * s * (0.55 + i * 0.08), -s * (0.25 - i * 0.12)), s * 0.22, s * 0.12, weiss, -d * 0.4)
	for i in 3:
		ziel.draw_arc(koerper + Vector2(d * s * (-0.2 + i * 0.25), -s * 0.05), s * 0.22, PI * 0.2, PI * 0.8, 6, feder.lightened(0.2), max(1.0, dicke * 0.6))
	var kopf := koerper + Vector2(d * s * 0.75, -s * 1.3)
	var kr := s * 0.3
	_kurve(ziel, koerper + Vector2(d * s * 0.5, -s * 0.2), koerper + Vector2(d * s * 0.85, -s * 0.6), kopf + Vector2(0, kr * 0.5), s * 0.12, s * 0.09, haut, rand, dicke, 12)
	_ellr(ziel, kopf, kr * 0.85, kr * 0.8, haut.lightened(0.05), rand, dicke)
	ziel.draw_circle(kopf + Vector2(-d * kr * 0.2, -kr * 0.6), kr * 0.3, Color(0.4, 0.35, 0.33))
	# Breiter Schnabel
	var schnabel := kopf + Vector2(d * kr * 0.9, kr * 0.25)
	_poly(ziel, PackedVector2Array([kopf + Vector2(d * kr * 0.4, kr * 0.05), schnabel, kopf + Vector2(d * kr * 0.4, kr * 0.5)]), Color(0.95, 0.75, 0.5), rand, dicke * 0.7)
	_augen(ziel, kopf, kr, d, Color(0.35, 0.2, 0.1), rand, dicke, 0.3, 0.3, -0.1)


## Ein Elch mit großem Schaufelgeweih und hängender Nase.
static func _elch(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.36, 0.25, 0.17)
	var beine := Color(0.6, 0.5, 0.4)
	var geweih := Color(0.85, 0.75, 0.55)
	var rand := Color(0.14, 0.08, 0.04)
	var koerper := pos + Vector2(0, -s * 0.15)
	_schatten(ziel, pos, s, 1.05)
	_beine(ziel, koerper, s, d, [-0.55, 0.5, -0.35, 0.72], 0.2, 0.95, 0.17, beine, Color(0, 0, 0, 0), Color(0.2, 0.16, 0.12), rand, dicke)
	_ellr(ziel, koerper, s * 0.95, s * 0.5, fell, rand, dicke)
	_ellr(ziel, koerper + Vector2(d * s * 0.45, -s * 0.35), s * 0.45, s * 0.3, fell, rand, dicke)
	_ell(ziel, koerper + Vector2(d * s * 0.45, -s * 0.22), s * 0.42, s * 0.28, fell)
	var kopf := koerper + Vector2(d * s * 1.05, -s * 0.75)
	var kr := s * 0.42
	_kurve(ziel, koerper + Vector2(d * s * 0.6, -s * 0.2), koerper + Vector2(d * s * 0.9, -s * 0.5), kopf, s * 0.28, s * 0.22, fell, rand, dicke, 8)
	# Bart unter dem Kinn
	_ell(ziel, kopf + Vector2(0, kr * 1.1), kr * 0.15, kr * 0.35, fell.darkened(0.2))
	# Schaufelgeweih
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var basis := kopf + Vector2(sw * kr * 0.4, -kr * 0.65)
		var schaufel := basis + Vector2(sw * kr * 1.0, -kr * 0.45)
		ziel.draw_line(basis, schaufel, rand, kr * 0.28)
		var punkte := PackedVector2Array([basis + Vector2(sw * kr * 0.4, 0), schaufel + Vector2(sw * kr * 0.55, kr * 0.15),
			schaufel + Vector2(sw * kr * 0.6, -kr * 0.4), schaufel + Vector2(sw * kr * 0.2, -kr * 0.7), schaufel + Vector2(-sw * kr * 0.2, -kr * 0.6),
			schaufel + Vector2(-sw * kr * 0.35, -kr * 0.25)])
		_poly(ziel, punkte, geweih, rand, dicke)
		for k in 3:
			var z := schaufel + Vector2(sw * kr * (0.6 - k * 0.3), -kr * (0.45 + k * 0.08))
			ziel.draw_line(z, z + Vector2(sw * kr * 0.1, -kr * 0.25), rand, kr * 0.16)
			ziel.draw_line(z, z + Vector2(sw * kr * 0.1, -kr * 0.25), geweih, kr * 0.09)
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, kopf + Vector2(sw * kr * 0.85, -kr * 0.2), kr * 0.35, kr * 0.15, fell, rand, dicke, sw * 0.3)
	_ellr(ziel, kopf, kr * 0.7, kr * 0.8, fell, rand, dicke)
	# Große, hängende Nase
	var nase := kopf + Vector2(d * kr * 0.4, kr * 0.7)
	_ellr(ziel, nase, kr * 0.6, kr * 0.48, fell.lightened(0.12), rand, dicke)
	if TierDaten.pose != "hinten":
		ziel.draw_circle(nase + Vector2(d * kr * 0.3, 0), kr * 0.08, rand)
		ziel.draw_arc(nase + Vector2(0, kr * 0.15), kr * 0.25, PI * 0.25, PI * 0.75, 8, rand, max(1.0, dicke * 0.6))
	_augen(ziel, kopf, kr, d, Color(0.3, 0.18, 0.1), rand, dicke, 0.32, 0.22, -0.15)


## Ein großes Walross mit langen Stoßzähnen und Schnurrbart.
static func _walross(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.66, 0.46, 0.36)
	var hell := Color(0.82, 0.62, 0.5)
	var rand := Color(0.3, 0.18, 0.12)
	_schatten(ziel, pos, s, 1.25)
	# Schwanzflossen hinten
	for seite in [-1.0, 1.0]:
		_ellr(ziel, pos + Vector2(-d * s * 1.15, s * 0.7 + float(seite) * s * 0.08), s * 0.3, s * 0.1, fell.darkened(0.15), rand, dicke, float(seite) * 0.4)
	_ellr(ziel, pos + Vector2(0, s * 0.3), s * 1.15, s * 0.6, fell, rand, dicke)
	_ell(ziel, pos + Vector2(d * s * 0.1, s * 0.55), s * 0.8, s * 0.22, hell)
	for i in 3:
		ziel.draw_arc(pos + Vector2(-d * s * (0.2 + i * 0.3), s * 0.25), s * 0.3, PI * 1.3, PI * 1.7, 6, rand, max(1.0, dicke * 0.5))
	# Vorderflosse
	_ellr(ziel, pos + Vector2(d * s * 0.45, s * 0.85), s * 0.3, s * 0.12, fell.darkened(0.15), rand, dicke, d * 0.3)
	var kopf := pos + Vector2(d * s * 0.85, -s * 0.3)
	var kr := s * 0.55
	_ellr(ziel, kopf, kr * 0.85, kr * 0.8, fell, rand, dicke)
	# Lange Stoßzähne
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var z := kopf + Vector2(sw * kr * 0.25 + d * kr * 0.1, kr * 0.55)
		_poly(ziel, PackedVector2Array([z + Vector2(-kr * 0.09, 0), z + Vector2(kr * 0.09, 0), z + Vector2(sw * kr * 0.05, kr * 1.1)]),
			Color(0.98, 0.96, 0.88), rand, dicke * 0.7)
	# Dicker Schnurrbart
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		_ellr(ziel, kopf + Vector2(sw * kr * 0.3 + d * kr * 0.1, kr * 0.4), kr * 0.36, kr * 0.28, hell, rand, dicke * 0.6)
		for k in 3:
			var p := kopf + Vector2(sw * kr * (0.15 + k * 0.15) + d * kr * 0.1, kr * 0.45)
			ziel.draw_circle(p, kr * 0.035, rand)
	ziel.draw_circle(kopf + Vector2(d * kr * 0.1, kr * 0.15), kr * 0.12, rand)
	_augen(ziel, kopf, kr, d, Color(0.3, 0.18, 0.1), rand, dicke, 0.3, 0.18, -0.25)


## Ein zotteliger Moschusochse mit langem Fell und gebogenen Hörnern.
static func _moschusochse(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.32, 0.22, 0.15)
	var hell := Color(0.72, 0.62, 0.48)
	var horn := Color(0.88, 0.84, 0.74)
	var rand := Color(0.12, 0.07, 0.04)
	_schatten(ziel, pos, s, 1.1)
	# Kurze helle Beine unter dem langen Fell
	_beine(ziel, pos, s, d, [-0.55, 0.5, -0.35, 0.7], 0.55, 0.45, 0.2, hell, Color(0, 0, 0, 0), Color(0.2, 0.18, 0.16), rand, dicke)
	_ellr(ziel, pos + Vector2(0, -s * 0.05), s * 1.0, s * 0.58, fell, rand, dicke)
	# Fellrock mit Zotteln
	var rock := PackedVector2Array()
	for i in 11:
		var x := -0.95 + i * 0.19
		rock.append(pos + Vector2(d * s * x, s * (0.62 + (0.08 if i % 2 == 0 else 0.0))))
	rock.append(pos + Vector2(d * s * 0.95, s * 0.1))
	rock.append(pos + Vector2(-d * s * 0.95, s * 0.1))
	ziel.draw_colored_polygon(rock, fell)
	for i in 10:
		var x := -0.85 + i * 0.19
		ziel.draw_line(pos + Vector2(d * s * x, s * 0.25), pos + Vector2(d * s * (x + 0.03), s * 0.65), fell.lightened(0.15), max(1.0, dicke * 0.7))
	# Heller Sattel
	_ell(ziel, pos + Vector2(-d * s * 0.05, -s * 0.45), s * 0.45, s * 0.15, hell)
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.15)
	var kr := s * 0.45
	for seite in [-1.0, 1.0]:
		var sw: float = seite
		var a := kopf + Vector2(sw * kr * 0.15, -kr * 0.7)
		var b := a + Vector2(sw * kr * 0.9, kr * 0.05)
		var c := a + Vector2(sw * kr * 0.75, kr * 0.75)
		_kurve(ziel, a, b, c, kr * 0.22, kr * 0.08, horn, rand, dicke, 10)
	_ell(ziel, kopf + Vector2(0, -kr * 0.7), kr * 0.5, kr * 0.2, horn)
	_ellr(ziel, kopf, kr * 0.72, kr * 0.85, fell, rand, dicke)
	_ell(ziel, kopf + Vector2(0, kr * 0.95), kr * 0.45, kr * 0.4, fell)
	var m := kopf + Vector2(d * kr * 0.1, kr * 0.55)
	_ellr(ziel, m, kr * 0.45, kr * 0.32, hell, rand, dicke)
	if TierDaten.pose != "hinten":
		for seite in [-1.0, 1.0]:
			ziel.draw_circle(m + Vector2(float(seite) * kr * 0.17, -kr * 0.05), kr * 0.06, rand)
	_augen(ziel, kopf, kr, d, Color(0.35, 0.2, 0.1), rand, dicke, 0.33, 0.2, -0.05)


## Ein Orang-Utan mit orangem Zottelfell, langen Armen und Backenwülsten.
static func _orangutan(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var fell := Color(0.82, 0.42, 0.15)
	var dunkel := Color(0.65, 0.3, 0.1)
	var haut := Color(0.45, 0.32, 0.28)
	var rand := Color(0.3, 0.12, 0.04)
	_schatten(ziel, pos, s, 1.0)
	_beine(ziel, pos, s, d, [-0.4, -0.15], 0.3, 0.6, 0.25, fell, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke, true)
	_ellr(ziel, pos + Vector2(-d * s * 0.05, -s * 0.05), s * 0.6, s * 0.6, fell, rand, dicke)
	# Lange, zottelige Arme bis zum Boden
	for x in [0.3, 0.55]:
		var schulter := pos + Vector2(d * s * float(x), -s * 0.45)
		var hand := pos + Vector2(d * s * (float(x) + 0.25), s * 0.9)
		_kurve(ziel, schulter, schulter + Vector2(d * s * 0.4, s * 0.4), hand, s * 0.18, s * 0.14, fell, rand, dicke, 10)
		for k in 3:
			var p := schulter.lerp(hand, 0.25 + k * 0.2) + Vector2(d * s * 0.12, 0)
			_ell(ziel, p + Vector2(-d * s * 0.15, s * 0.05), s * 0.06, s * 0.13, dunkel, d * 0.4)
		_ellr(ziel, hand + Vector2(0, s * 0.05), s * 0.15, s * 0.09, haut, rand, dicke)
	for i in 5:
		_ell(ziel, pos + Vector2(d * s * (-0.45 + i * 0.2), s * 0.45), s * 0.07, s * 0.16, dunkel)
	var kopf := pos + Vector2(d * s * 0.45, -s * 0.85)
	var kr := s * 0.45
	# Breite Backenwülste
	_ellr(ziel, kopf + Vector2(0, kr * 0.1), kr * 1.05, kr * 0.7, haut.lightened(0.15), rand, dicke)
	_ellr(ziel, kopf + Vector2(0, -kr * 0.35), kr * 0.6, kr * 0.5, fell, rand, dicke)
	_ellr(ziel, kopf + Vector2(d * kr * 0.05, kr * 0.15), kr * 0.6, kr * 0.62, haut, rand, dicke * 0.6)
	_augen(ziel, kopf, kr, d, Color(0.4, 0.22, 0.1), rand, dicke, 0.25, 0.17, -0.05)
	var maul := kopf + Vector2(d * kr * 0.05, kr * 0.45)
	_ell(ziel, maul, kr * 0.35, kr * 0.2, haut.lightened(0.25))
	if TierDaten.pose != "hinten":
		for seite in [-1.0, 1.0]:
			ziel.draw_circle(maul + Vector2(float(seite) * kr * 0.08, -kr * 0.1), kr * 0.04, rand)
		ziel.draw_arc(maul + Vector2(0, kr * 0.02), kr * 0.2, PI * 0.2, PI * 0.8, 8, rand, max(1.0, dicke * 0.6))


## Ein Schabrackentapir: schwarz-weiß mit kurzem Rüssel.
static func _tapir(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var schwarz := Color(0.18, 0.17, 0.19)
	var weiss := Color(0.93, 0.92, 0.9)
	var rand := Color(0.05, 0.05, 0.06)
	_schatten(ziel, pos, s, 1.1)
	_beine(ziel, pos, s, d, [-0.6, 0.5, -0.38, 0.72], 0.25, 0.75, 0.22, schwarz, Color(0, 0, 0, 0), Color(0, 0, 0, 0), rand, dicke)
	_ellr(ziel, pos, s * 1.0, s * 0.55, schwarz, rand, dicke)
	# Weißer Sattel in der Mitte
	var sattel := PackedVector2Array()
	for i in 13:
		var w := PI + i * PI / 12.0
		sattel.append(pos + Vector2(-d * s * 0.2 + cos(w) * s * 0.45, sin(w) * s * 0.53))
	sattel.append(pos + Vector2(-d * s * 0.2 + s * 0.45 * d, s * 0.2))
	sattel.append(pos + Vector2(-d * s * 0.2 - s * 0.45 * d, s * 0.2))
	ziel.draw_colored_polygon(sattel, weiss)
	var kopf := pos + Vector2(d * s * 0.95, -s * 0.3)
	var kr := s * 0.45
	for seite in [-1.0, 1.0]:
		var o := kopf + Vector2(float(seite) * kr * 0.5 - d * kr * 0.2, -kr * 0.7)
		_ohr_rund(ziel, o, kr * 0.22, schwarz, weiss, rand, dicke)
	_ellr(ziel, kopf, kr * 0.75, kr * 0.75, schwarz, rand, dicke)
	# Kurzer, beweglicher Rüssel
	var r0 := kopf + Vector2(d * kr * 0.5, kr * 0.2)
	_kurve(ziel, r0, r0 + Vector2(d * kr * 0.6, kr * 0.1), r0 + Vector2(d * kr * 0.75, kr * 0.6), kr * 0.25, kr * 0.15, schwarz, rand, dicke, 10)
	ziel.draw_circle(r0 + Vector2(d * kr * 0.75, kr * 0.65), kr * 0.07, Color(0.4, 0.4, 0.42))
	_augen(ziel, kopf, kr, d, Color(0.3, 0.2, 0.15), rand, dicke, 0.3, 0.2, -0.15)


## Ein langes Krokodil mit Zackenrücken und vielen Zähnen.
static func _krokodil(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var dicke := _dicke(s)
	var gruen := Color(0.35, 0.52, 0.25)
	var bauch := Color(0.8, 0.82, 0.55)
	var rand := Color(0.12, 0.2, 0.08)
	_schatten(ziel, pos + Vector2(0, -s * 0.1), s, 1.6)
	# Kurze, krumme Beine
	for x in [-0.55, 0.45, -0.3, 0.7]:
		var o := pos + Vector2(d * s * float(x), s * 0.5)
		_ellr(ziel, o + Vector2(d * s * 0.08, s * 0.2), s * 0.15, s * 0.22, gruen.darkened(0.1), rand, dicke)
		_ellr(ziel, o + Vector2(d * s * 0.15, s * 0.4), s * 0.16, s * 0.07, gruen.darkened(0.1), rand, dicke)
	# Langer Schwanz
	var s0 := pos + Vector2(-d * s * 0.7, s * 0.3)
	_kurve(ziel, s0, s0 + Vector2(-d * s * 0.6, s * 0.15), s0 + Vector2(-d * s * 1.15, -s * 0.15), s * 0.3, s * 0.06, gruen, rand, dicke, 14)
	_ellr(ziel, pos + Vector2(0, s * 0.3), s * 0.95, s * 0.38, gruen, rand, dicke)
	_ell(ziel, pos + Vector2(0, s * 0.5), s * 0.7, s * 0.14, bauch)
	# Zacken auf dem Rücken
	for i in 9:
		var x := -1.5 + i * 0.3
		var oben := pos + Vector2(d * s * x, s * (0.0 if absf(x) < 0.9 else 0.12 + (absf(x) - 0.9) * 0.3))
		ziel.draw_colored_polygon(PackedVector2Array([oben + Vector2(-s * 0.08, s * 0.05), oben + Vector2(s * 0.08, s * 0.05), oben + Vector2(0, -s * 0.13)]), gruen.darkened(0.3))
	# Lange Schnauze mit Zähnen
	var kopf := pos + Vector2(d * s * 0.95, s * 0.15)
	var kr := s * 0.4
	_ellr(ziel, kopf + Vector2(d * kr * 1.0, kr * 0.3), kr * 1.1, kr * 0.35, gruen, rand, dicke)
	for i in 6:
		var z := kopf + Vector2(d * kr * (0.2 + i * 0.3), kr * 0.6)
		ziel.draw_colored_polygon(PackedVector2Array([z + Vector2(-kr * 0.07, -kr * 0.05), z + Vector2(kr * 0.07, -kr * 0.05), z + Vector2(0, kr * 0.12)]), Color.WHITE)
	ziel.draw_line(kopf + Vector2(d * kr * 0.1, kr * 0.48), kopf + Vector2(d * kr * 2.0, kr * 0.45), rand, max(1.0, dicke * 0.8))
	ziel.draw_circle(kopf + Vector2(d * kr * 1.95, kr * 0.05), kr * 0.07, rand)
	_ellr(ziel, kopf, kr * 0.65, kr * 0.55, gruen, rand, dicke)
	# Augen oben auf dem Kopf
	_augen(ziel, kopf + Vector2(0, -kr * 0.25), kr, d, Color(0.85, 0.7, 0.15), rand, dicke, 0.3, 0.22, 0.0)
