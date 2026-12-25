class_name Gestaltung
extends RefCounted
## Gehege-Gestaltung: Boden je Kachel und Dinge im Gehege (Bäume, Felsen, Höhlen ...).
## Jede Tierart wünscht sich einen bestimmten Boden und bestimmte Dinge.
## Je besser das Gehege passt, desto glücklicher sind die Tiere.

const BODEN := {
	"gras": {"name": "Gras", "preis": 5, "farbe": Color(0.42, 0.66, 0.3)},
	"erde": {"name": "Erde", "preis": 5, "farbe": Color(0.52, 0.38, 0.25)},
	"sand": {"name": "Sand", "preis": 8, "farbe": Color(0.89, 0.78, 0.52)},
	"fels": {"name": "Steinboden", "preis": 10, "farbe": Color(0.6, 0.59, 0.56)},
	"schnee": {"name": "Schnee", "preis": 8, "farbe": Color(0.93, 0.96, 1.0)},
	"eis": {"name": "Eis", "preis": 10, "farbe": Color(0.72, 0.86, 0.97)},
	"wasser": {"name": "Wasser", "preis": 40, "farbe": Color(0.22, 0.52, 0.82)},
}
const BODEN_REIHE := ["gras", "erde", "sand", "fels", "schnee", "eis", "wasser"]

const OBJEKTE := {
	"laubbaum": {"name": "Laubbaum", "preis": 60},
	"nadelbaum": {"name": "Tanne", "preis": 60},
	"akazie": {"name": "Akazie", "preis": 70},
	"urwaldbaum": {"name": "Urwaldbaum", "preis": 80},
	"bambus": {"name": "Bambus", "preis": 50},
	"busch": {"name": "Busch", "preis": 30},
	"felsen": {"name": "Felsen", "preis": 70},
	"baumstamm": {"name": "Baumstamm", "preis": 40},
	"unterstand": {"name": "Holzhütte", "preis": 150},
	"hoehle": {"name": "Felshöhle", "preis": 180},
	"kletterbaum": {"name": "Klettergerüst", "preis": 120},
}
const OBJEKT_REIHE := ["laubbaum", "nadelbaum", "akazie", "urwaldbaum", "bambus", "busch", "felsen", "baumstamm", "unterstand", "hoehle", "kletterbaum"]

# Diese Tiere gehen auch ins Wasser
const SCHWIMMER := ["flamingo", "robbe", "eisbaer", "elefant", "nashorn", "tiger", "nilpferd", "walross", "krokodil", "tapir", "elch", "bueffel"]

# Wünsche je Lebensraum: Anteil der Bodenarten und Anzahl der Dinge
const WUENSCHE := {
	"weide": {"boden": {"gras": 0.8, "erde": 0.2}, "objekte": {"busch": 1, "laubbaum": 1, "unterstand": 1}},
	"fels": {"boden": {"fels": 0.5, "gras": 0.5}, "objekte": {"felsen": 2, "unterstand": 1}},
	"teich": {"boden": {"wasser": 0.35, "gras": 0.65}, "objekte": {"busch": 2, "laubbaum": 1}},
	"wald": {"boden": {"gras": 0.6, "erde": 0.4}, "objekte": {"laubbaum": 2, "nadelbaum": 1, "baumstamm": 1}},
	"sand": {"boden": {"sand": 0.8, "erde": 0.2}, "objekte": {"felsen": 1, "baumstamm": 1, "hoehle": 1}},
	"steppe": {"boden": {"sand": 0.4, "gras": 0.6}, "objekte": {"akazie": 2, "felsen": 1}},
	"loewenfels": {"boden": {"sand": 0.6, "gras": 0.4}, "objekte": {"felsen": 2, "akazie": 1, "hoehle": 1}},
	"wasserloch": {"boden": {"erde": 0.5, "wasser": 0.25, "sand": 0.25}, "objekte": {"akazie": 1, "baumstamm": 1}},
	"schnee": {"boden": {"schnee": 0.8, "fels": 0.2}, "objekte": {"nadelbaum": 2, "hoehle": 1}},
	"eis": {"boden": {"eis": 0.5, "wasser": 0.4, "schnee": 0.1}, "objekte": {"felsen": 1}},
	"schneefels": {"boden": {"fels": 0.5, "schnee": 0.5}, "objekte": {"felsen": 2, "hoehle": 1, "nadelbaum": 1}},
	"dschungel": {"boden": {"gras": 0.5, "erde": 0.3, "wasser": 0.2}, "objekte": {"urwaldbaum": 2, "busch": 2}},
	"kletter": {"boden": {"gras": 0.6, "erde": 0.4}, "objekte": {"kletterbaum": 1, "urwaldbaum": 1, "baumstamm": 1}},
	"bambus": {"boden": {"gras": 0.7, "erde": 0.3}, "objekte": {"bambus": 3, "felsen": 1}},
}


static func wuensche(art: String) -> Dictionary:
	return WUENSCHE.get(Lebensraum.von_tier(art), WUENSCHE["weide"])


static func standard_boden(biom: int) -> String:
	return ["gras", "sand", "schnee", "gras"][clampi(biom, 0, 3)]


static func kann_schwimmen(art: String) -> bool:
	return SCHWIMMER.has(TierDaten.basis(art))


## Wie gut passt das Gehege zu den Wünschen der Tierart? "frei" = Kacheln, die zählen.
## Gibt {"wert": 0..100, "boden": {typ: [ist, soll]}, "objekte": {typ: [ist, soll]}} zurück.
static func bewertung(boden: Array, objekte: Dictionary, art: String, frei: Array) -> Dictionary:
	var w := wuensche(art)
	var anzahl: float = max(1, frei.size())
	var zaehler := {}
	for i in frei:
		var b: String = boden[i]
		zaehler[b] = zaehler.get(b, 0) + 1
	var boden_info := {}
	var boden_summe := 0.0
	var boden_soll := 0.0
	for typ in w["boden"]:
		var soll: float = w["boden"][typ]
		var ist: float = zaehler.get(typ, 0) / anzahl
		boden_info[typ] = [ist, soll]
		boden_summe += min(ist, soll)
		boden_soll += soll
	var objekt_zaehler := {}
	for i in objekte:
		var o: String = objekte[i]
		objekt_zaehler[o] = objekt_zaehler.get(o, 0) + 1
	var objekt_info := {}
	var objekt_summe := 0.0
	for typ in w["objekte"]:
		var soll: int = w["objekte"][typ]
		var ist: int = objekt_zaehler.get(typ, 0)
		objekt_info[typ] = [ist, soll]
		objekt_summe += min(1.0, float(ist) / soll)
	var b_wert: float = boden_summe / max(0.01, boden_soll)
	var o_wert: float = objekt_summe / max(1, w["objekte"].size())
	return {"wert": roundi((b_wert * 0.5 + o_wert * 0.5) * 100.0), "boden": boden_info, "objekte": objekt_info}


## Ein fertig eingerichtetes Gehege für die Tierart (für "Passend einrichten").
## "groesse" = Kacheln pro Seite, "frei" = Kacheln, die man gestalten darf.
static func vorlage(art: String, groesse: int, frei: Array, alt_boden: Array, napf := -1) -> Dictionary:
	var w := wuensche(art)
	var boden := alt_boden.duplicate()
	# Wasser kommt in eine Ecke (hinten rechts), der Rest wird nach Anteilen verteilt
	var reihe := frei.duplicate()
	reihe.erase(napf)
	reihe.sort_custom(func(a, b):
		var pa := Vector2(a % groesse, a / groesse)
		var pb := Vector2(b % groesse, b / groesse)
		return pa.distance_to(Vector2(groesse - 1, 0)) < pb.distance_to(Vector2(groesse - 1, 0)))
	var typen: Array = w["boden"].keys()
	typen.sort_custom(func(a, b): return (0 if a == "wasser" else 1) < (0 if b == "wasser" else 1))
	var k := 0
	for ti in typen.size():
		var typ: String = typen[ti]
		var n := roundi(w["boden"][typ] * frei.size())
		if ti == typen.size() - 1:
			n = reihe.size() - k
		for j in n:
			if k < reihe.size():
				boden[reihe[k]] = typ
				k += 1
	# Dinge auf Kacheln ohne Wasser, möglichst am Rand, damit die Mitte frei bleibt
	var objekte := {}
	var plaetze: Array = []
	for i in frei:
		if boden[i] != "wasser" and i != napf:
			plaetze.append(i)
	plaetze.sort_custom(func(a, b): return _randwert(a, groesse) > _randwert(b, groesse))
	var p := 0
	for typ in w["objekte"]:
		for j in w["objekte"][typ]:
			if p < plaetze.size():
				objekte[plaetze[p]] = typ
				p += 1
	return {"boden": boden, "objekte": objekte}


static func _randwert(i: int, groesse: int) -> float:
	var x := i % groesse
	var y := i / groesse
	# Hinten (oben) und an den Seiten zuerst, vorne bleibt frei zum Anschauen
	return float(min(x, groesse - 1 - x) == 0) + float(y == 0) * 1.5 - y * 0.2 + Landschaft.h(x, y, 77) * 0.1


## Was kostet die Vorlage im Vergleich zum jetzigen Gehege?
static func vorlage_preis(alt_boden: Array, alt_objekte: Dictionary, neu: Dictionary) -> int:
	var summe := 0
	for i in neu["boden"].size():
		if neu["boden"][i] != alt_boden[i]:
			summe += BODEN[neu["boden"][i]]["preis"]
	for i in neu["objekte"]:
		if alt_objekte.get(i, "") != neu["objekte"][i]:
			summe += OBJEKTE[neu["objekte"][i]]["preis"]
	return summe


# ---------------------------------------------------------------- Zeichnen

## Eine Bodenkachel. Wird flach in Kachel-Koordinaten gemalt (die Welt dreht sie schräg).
## "nachbar" sagt für oben/rechts/unten/links, ob dort derselbe Boden liegt.
static func zeichne_boden(z: CanvasItem, typ: String, r: Rect2, x: int, y: int, nachbar: Array, zeit: float) -> void:
	var farbe: Color = BODEN.get(typ, BODEN["gras"])["farbe"]
	var h1 := Landschaft.h(x, y, 11)
	z.draw_rect(r, farbe.lerp(farbe.darkened(0.12), h1 * 0.6))
	var o := r.position
	var s := r.size.x
	match typ:
		"gras":
			for k in 6:
				var p := o + Vector2(Landschaft.h(x, y, k) * s, Landschaft.h(x, y, k + 9) * s)
				z.draw_line(p, p + Vector2(-2, -5), farbe.darkened(0.25), 1.5)
				z.draw_line(p, p + Vector2(2, -6), farbe.lightened(0.15), 1.5)
		"erde":
			for k in 5:
				var p := o + Vector2(Landschaft.h(x, y, k) * s, Landschaft.h(x, y, k + 9) * s)
				z.draw_circle(p, 2.0 + Landschaft.h(x, y, k + 3) * 2.0, farbe.darkened(0.2))
		"sand":
			for k in 7:
				var p := o + Vector2(Landschaft.h(x, y, k) * s, Landschaft.h(x, y, k + 9) * s)
				z.draw_circle(p, 1.3, farbe.darkened(0.15))
			z.draw_arc(o + Vector2(s * 0.5, s * 0.6), s * 0.35, PI * 1.1, PI * 1.6, 8, farbe.lightened(0.15), 2)
		"fels":
			for k in 4:
				var p := o + Vector2(8 + Landschaft.h(x, y, k) * (s - 16), 8 + Landschaft.h(x, y, k + 9) * (s - 16))
				var g := 5.0 + Landschaft.h(x, y, k + 4) * 7.0
				z.draw_rect(Rect2(p - Vector2(g, g * 0.8), Vector2(g * 2, g * 1.6)), farbe.lightened(0.1))
				z.draw_rect(Rect2(p - Vector2(g, g * 0.8), Vector2(g * 2, g * 1.6)), farbe.darkened(0.25), false, 1.5)
		"schnee":
			for k in 3:
				var p := o + Vector2(Landschaft.h(x, y, k) * s, Landschaft.h(x, y, k + 9) * s)
				z.draw_circle(p, 4.0, Color(1, 1, 1))
				z.draw_circle(p + Vector2(1, 2), 3.0, Color(0.82, 0.88, 0.97))
		"eis":
			z.draw_line(o + Vector2(s * 0.2, s * 0.3), o + Vector2(s * 0.6, s * 0.5), Color(1, 1, 1, 0.7), 2)
			z.draw_line(o + Vector2(s * 0.6, s * 0.5), o + Vector2(s * 0.75, s * 0.85), Color(1, 1, 1, 0.5), 1.5)
			z.draw_line(o + Vector2(s * 0.1, s * 0.8), o + Vector2(s * 0.4, s * 0.65), Color(0.55, 0.72, 0.9), 1.5)
		"wasser":
			# Wellen bewegen sich langsam
			for k in 3:
				var p := o + Vector2(fposmod(Landschaft.h(x, y, k) * s + zeit * 6.0, s), Landschaft.h(x, y, k + 9) * s)
				z.draw_line(p, p + Vector2(10, 0), Color(1, 1, 1, 0.35), 2)
			# Ufer: heller Rand, wo kein Wasser angrenzt
			var ufer := Color(0.93, 0.88, 0.7)
			if not nachbar[0]:
				z.draw_rect(Rect2(o, Vector2(s, 5)), ufer)
			if not nachbar[1]:
				z.draw_rect(Rect2(o + Vector2(s - 5, 0), Vector2(5, s)), ufer)
			if not nachbar[2]:
				z.draw_rect(Rect2(o + Vector2(0, s - 5), Vector2(s, 5)), ufer)
			if not nachbar[3]:
				z.draw_rect(Rect2(o, Vector2(5, s)), ufer)


## Weicher Übergang: Der Boden quillt in runden Tupfern ein Stück auf die Nachbarkachel.
static func zeichne_uebergang(z: CanvasItem, typ: String, o: Vector2, s: float, richtung: Vector2, nr: int) -> void:
	var farbe: Color = BODEN.get(typ, BODEN["gras"])["farbe"]
	var m := o + Vector2(s, s) * 0.5 + richtung * s * 0.5
	var quer := Vector2(-richtung.y, richtung.x)
	for k in 4:
		var r := 7.0 + Landschaft.h(nr, k, 21) * 7.0
		var p := m + quer * s * (-0.38 + k * 0.25) - richtung * 3.0
		z.draw_texture_rect(_tupfer(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, farbe.darkened(0.04))


static var _tupfer_bild: ImageTexture

## Ein weißer Kreis als Bild: viel schneller gemalt als ein echter Kreis.
static func _tupfer() -> ImageTexture:
	if _tupfer_bild == null:
		var b := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				b.set_pixel(x, y, Color(1, 1, 1, clampf(23.5 - Vector2(x - 23.5, y - 23.5).length(), 0.0, 1.0)))
		_tupfer_bild = ImageTexture.create_from_image(b)
	return _tupfer_bild


## Wie zeichne_objekt, aber aus einem fertigen Bild mit Umriss (schneller und schöner).
static func zeichne_objekt_bild(z: CanvasItem, typ: String, f: Vector2, zeit: float, nr: int) -> void:
	var sorte: int = nr % {"laubbaum": 3, "busch": 2, "bambus": 4}.get(typ, 1)
	var t := BildSpeicher.hole("ding|%s|%d" % [typ, sorte], Vector2i(340, 380), Vector2(170, 330), 2.0,
		func(c: CanvasItem): zeichne_objekt(c, typ, Vector2.ZERO, 1.0, -sorte * 0.7 / 1.1, sorte), true, true)
	if t.is_empty():
		zeichne_objekt(z, typ, f, 1.0, zeit, nr)
		return
	var wind := 0.0
	if typ in ["laubbaum", "nadelbaum", "akazie", "urwaldbaum", "bambus", "busch"]:
		wind = -sin(zeit * 1.1 + nr * 0.7) * 2.5 / 60.0
	BildSpeicher.zeichne(z, t, f, 1.0, false, wind)


## Ein Ding im Gehege, aufrecht gemalt. "f" = Fußpunkt auf dem Bildschirm.
static func zeichne_objekt(z: CanvasItem, typ: String, f: Vector2, g: float, zeit: float, nr: int) -> void:
	var wind := sin(zeit * 1.1 + nr * 0.7) * 2.5 * g
	var krone := Color(0.18, 0.45, 0.2)
	var krone2 := Color(0.26, 0.56, 0.24)
	Landschaft._ellipse(z, f + Vector2(4, 2) * g, Vector2(30, 13) * g, Color(0, 0, 0, 0.2))
	match typ:
		"laubbaum":
			Landschaft._laubbaum(z, f, g * 1.35, wind, krone, krone2, nr % 3 == 0)
		"nadelbaum":
			Landschaft._tanne(z, f, g * 1.35, wind)
		"akazie":
			Landschaft._akazie(z, f, g * 1.3, wind, Color(0.38, 0.5, 0.2), Color(0.45, 0.58, 0.24))
		"urwaldbaum":
			Landschaft._urwaldbaum(z, f, g * 1.3, wind, Color(0.08, 0.32, 0.12), Color(0.15, 0.45, 0.15))
		"bambus":
			for i in 5:
				var x := (-16 + i * 8) * g
				var hoehe := (52 + Landschaft.h(nr, i, 5) * 30) * g
				var oben := f + Vector2(x + wind * 0.6, -hoehe)
				z.draw_line(f + Vector2(x, 0), oben, Color(0.45, 0.68, 0.3), 4 * g)
				for k in 4:
					var p := (f + Vector2(x, 0)).lerp(oben, (k + 1) / 5.0)
					z.draw_line(p + Vector2(-2.5, 0) * g, p + Vector2(2.5, 0) * g, Color(0.32, 0.5, 0.22), 2 * g)
				Landschaft._blatt(z, oben, -2.4, 14 * g, Color(0.3, 0.6, 0.25))
				Landschaft._blatt(z, oben + Vector2(0, 10) * g, -0.6, 13 * g, Color(0.38, 0.68, 0.3))
		"busch":
			Landschaft._busch(z, f, g * 1.1, krone, krone2, wind, nr % 2 == 0)
		"felsen":
			var grau := Color(0.56, 0.55, 0.53)
			_stein(z, f + Vector2(-12, 0) * g, Vector2(26, 26) * g, grau)
			_stein(z, f + Vector2(14, 2) * g, Vector2(20, 18) * g, grau.lightened(0.08))
			_stein(z, f + Vector2(0, -16) * g, Vector2(18, 16) * g, grau.darkened(0.05))
		"baumstamm":
			var a := f + Vector2(-24, -4) * g
			var b := f + Vector2(22, 8) * g
			z.draw_line(a, b, Color(0.42, 0.27, 0.14), 16 * g)
			z.draw_line(a + Vector2(0, -4) * g, b + Vector2(0, -4) * g, Color(0.52, 0.34, 0.18), 6 * g)
			Landschaft._ellipse(z, b, Vector2(6, 8) * g, Color(0.78, 0.6, 0.38))
			z.draw_arc(b, 3.5 * g, 0, TAU, 10, Color(0.55, 0.38, 0.2), 1.5)
			Landschaft._blatt(z, a + Vector2(10, -8) * g, -1.0, 10 * g, Color(0.3, 0.55, 0.25))
		"unterstand":
			_haus(z, f, g)
		"hoehle":
			var grau := Color(0.5, 0.48, 0.46)
			var berg := PackedVector2Array([f + Vector2(-38, 4) * g, f + Vector2(-30, -26) * g, f + Vector2(-8, -44) * g,
				f + Vector2(16, -40) * g, f + Vector2(36, -18) * g, f + Vector2(40, 6) * g])
			z.draw_colored_polygon(berg, grau)
			z.draw_colored_polygon(PackedVector2Array([f + Vector2(-8, -44) * g, f + Vector2(16, -40) * g, f + Vector2(36, -18) * g, f + Vector2(4, -22) * g]), grau.lightened(0.12))
			z.draw_polyline(berg, grau.darkened(0.35), 2.0)
			var loch := PackedVector2Array()
			for i in 13:
				var w := PI + PI * i / 12.0
				loch.append(f + Vector2(-2 + cos(w) * 15, 4 + sin(w) * 20) * g)
			z.draw_colored_polygon(loch, Color(0.12, 0.1, 0.09))
		"kletterbaum":
			var holz := Color(0.55, 0.36, 0.18)
			for x in [-22.0, 22.0]:
				z.draw_line(f + Vector2(x, 0) * g, f + Vector2(x * 0.8, -62) * g, holz, 6 * g)
			z.draw_line(f + Vector2(-20, -60) * g, f + Vector2(20, -60) * g, holz, 6 * g)
			z.draw_colored_polygon(PackedVector2Array([f + Vector2(-22, -34) * g, f + Vector2(22, -34) * g, f + Vector2(26, -28) * g, f + Vector2(-18, -28) * g]), holz.lightened(0.15))
			z.draw_line(f + Vector2(6, -60) * g, f + Vector2(10, -14) * g, Color(0.85, 0.75, 0.5), 2.5 * g)
			z.draw_circle(f + Vector2(10, -12) * g, 4 * g, Color(0.85, 0.75, 0.5))
			z.draw_line(f + Vector2(-10, -60) * g, f + Vector2(-16, -38) * g, Color(0.85, 0.75, 0.5), 2.5 * g)


static func _stein(z: CanvasItem, m: Vector2, g: Vector2, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 8:
		var w := PI + PI * i / 7.0
		punkte.append(m + Vector2(cos(w) * g.x, sin(w) * g.y * (0.9 + 0.2 * sin(i * 2.3))))
	z.draw_colored_polygon(punkte, farbe)
	z.draw_colored_polygon(PackedVector2Array([m + Vector2(-g.x * 0.6, -g.y * 0.55), m + Vector2(0, -g.y * 0.95), m + Vector2(g.x * 0.5, -g.y * 0.7), m + Vector2(0, -g.y * 0.35)]), farbe.lightened(0.18))
	z.draw_polyline(punkte, farbe.darkened(0.35), 1.5)


## Kleine Holzhütte mit Dach, schräg von oben.
static func _haus(z: CanvasItem, f: Vector2, g: float) -> void:
	var holz := Color(0.6, 0.4, 0.22)
	var b := 26.0 * g # halbe Breite (schräg)
	var hoehe := 26.0 * g
	var links := f + Vector2(-b, -b * 0.5)
	var rechts := f + Vector2(b, -b * 0.5)
	var vorne := f
	var hinten := f + Vector2(0, -b)
	# Wände (links hell, rechts dunkel)
	z.draw_colored_polygon(PackedVector2Array([links, vorne, vorne + Vector2(0, -hoehe), links + Vector2(0, -hoehe)]), holz)
	z.draw_colored_polygon(PackedVector2Array([vorne, rechts, rechts + Vector2(0, -hoehe), vorne + Vector2(0, -hoehe)]), holz.darkened(0.25))
	for i in 3:
		var y := -hoehe * (i + 1) / 4.0
		z.draw_line(links + Vector2(0, y), vorne + Vector2(0, y), holz.darkened(0.2), 1.5)
	# Eingang
	var tuer_m := links.lerp(vorne, 0.5)
	z.draw_colored_polygon(PackedVector2Array([tuer_m + Vector2(-7, 3.5) * g, tuer_m + Vector2(7, -3.5) * g + Vector2(0, 0),
		tuer_m + Vector2(7, -21) * g, tuer_m + Vector2(-7, -14) * g]), Color(0.18, 0.12, 0.08))
	# Dach
	var first_l := links.lerp(hinten, 0.5) + Vector2(0, -hoehe - 18 * g)
	var first_r := vorne.lerp(rechts, 0.5) + Vector2(0, -hoehe - 18 * g)
	var dach := Color(0.72, 0.28, 0.2)
	z.draw_colored_polygon(PackedVector2Array([links + Vector2(-4, -hoehe + 2) * Vector2(g, 1), vorne + Vector2(0, -hoehe + 4), first_r, first_l]), dach)
	z.draw_colored_polygon(PackedVector2Array([vorne + Vector2(0, -hoehe + 4), rechts + Vector2(4 * g, -hoehe + 2), first_r]), dach.darkened(0.25))
	z.draw_line(first_l, first_r, dach.darkened(0.4), 2.5)
