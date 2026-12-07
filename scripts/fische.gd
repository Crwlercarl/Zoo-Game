class_name FischDaten
extends RefCounted
## Fische und Meerestiere für das Aquariat. Man fängt sie beim Angeln.
## Neue Fische einfach in FISCHE ergänzen und unten eine Zeichnung dazu malen.

# "seltenheit" wie bei den Tieren: 0 = Häufig, 1 = Selten, 2 = Sehr selten, 3 = Legendär
const FISCHE := {
	"clownfisch": {"name": "Clownfisch", "seltenheit": 0, "groesse": 0.8},
	"doktorfisch": {"name": "Doktorfisch", "seltenheit": 0, "groesse": 0.85},
	"seestern": {"name": "Seestern", "seltenheit": 0, "groesse": 0.75},
	"kugelfisch": {"name": "Kugelfisch", "seltenheit": 1, "groesse": 0.85},
	"seepferdchen": {"name": "Seepferdchen", "seltenheit": 1, "groesse": 0.8},
	"qualle": {"name": "Qualle", "seltenheit": 1, "groesse": 0.9},
	"krake": {"name": "Krake", "seltenheit": 2, "groesse": 1.0},
	"rochen": {"name": "Rochen", "seltenheit": 2, "groesse": 1.1},
	"schildkroete": {"name": "Meeresschildkröte", "seltenheit": 2, "groesse": 1.1},
	"hai": {"name": "Hai", "seltenheit": 3, "groesse": 1.3},
}

# Angeln
const ANGEL_PREIS := 150
const ANGEL_LEVEL := 3
# Wie lange man nach dem Biss Zeit zum Anschlagen hat (Sekunden), je Seltenheit
const BISS_ZEIT := [1.4, 1.2, 1.0, 0.85]
# Wie stark der Fisch an der Schnur zieht, je Seltenheit
const ZUG := [3.0, 4.5, 5.5, 6.5]
# Wie schnell die Schnur beim Einholen gespannt wird, je Seltenheit
const SPANNUNG := [28.0, 32.0, 36.0, 40.0]

# Aquariat
const BECKEN_PLAETZE := 4 # Fische pro Becken
const BECKEN_START := 2
const BECKEN_MAX := 6
# Was das Becken Nummer i+1 kostet und ab welchem Zoo-Level es geht
const BECKEN_PREISE := [0, 0, 1500, 3000, 6000, 10000]
const BECKEN_LEVEL := [1, 1, 4, 6, 8, 10]
const OZEAN_BELOHNUNG := 1000


static func gueltig(art: String) -> bool:
	return FISCHE.has(art)


static func name_von(art: String) -> String:
	return FISCHE[art]["name"]


static func seltenheit_von(art: String) -> int:
	return FISCHE[art]["seltenheit"]


static func preis_von(art: String) -> int:
	return TierDaten.SELTENHEIT_PREIS[seltenheit_von(art)]


static func wert_von(art: String) -> int:
	return TierDaten.SELTENHEIT_WERT[seltenheit_von(art)]


## Wählt per Zufall einen Fisch, genau wie bei den Tieren.
static func zufallsfisch(bonus := 1.0) -> String:
	var gewichte: Array = []
	var summe := 0.0
	for i in TierDaten.SELTENHEIT_GEWICHT.size():
		var w: float = float(TierDaten.SELTENHEIT_GEWICHT[i]) * (bonus if i > 0 else 1.0)
		gewichte.append(w)
		summe += w
	var wurf := randf() * summe
	var stufe := 0
	for i in gewichte.size():
		wurf -= gewichte[i]
		if wurf < 0.0:
			stufe = i
			break
	var passend: Array = []
	for art in FISCHE:
		if seltenheit_von(art) == stufe:
			passend.append(art)
	return passend[randi() % passend.size()]


# ------------------------------------------------------------------ Zeichnen

const RAND := Color(0.1, 0.1, 0.16)


## Zeichnet einen Fisch. pos ist die Mitte, g die Größe, blick_links dreht ihn um.
static func zeichne(ziel: CanvasItem, art: String, pos: Vector2, g: float, blick_links: bool) -> void:
	var s := 14.0 * g * float(FISCHE[art]["groesse"])
	var d := -1.0 if blick_links else 1.0
	var zeit := Time.get_ticks_msec() / 1000.0
	match art:
		"clownfisch":
			_clownfisch(ziel, pos, s, d)
		"doktorfisch":
			_doktorfisch(ziel, pos, s, d)
		"seestern":
			_seestern(ziel, pos, s, zeit)
		"kugelfisch":
			_kugelfisch(ziel, pos, s, d)
		"seepferdchen":
			_seepferdchen(ziel, pos, s, d)
		"qualle":
			_qualle(ziel, pos, s, zeit)
		"krake":
			_krake(ziel, pos, s, zeit)
		"rochen":
			_rochen(ziel, pos, s, d, zeit)
		"schildkroete":
			_schildkroete(ziel, pos, s, d, zeit)
		"hai":
			_hai(ziel, pos, s, d)


static func _dicke(s: float) -> float:
	return max(1.0, s * 0.08)


static func _ell(ziel: CanvasItem, m: Vector2, rx: float, ry: float, farbe: Color, w := 0.0) -> void:
	TierDaten._ellipse(ziel, m, rx, ry, farbe, w)


static func _ellr(ziel: CanvasItem, m: Vector2, rx: float, ry: float, farbe: Color, s: float, w := 0.0) -> void:
	TierDaten._ellipse_rand(ziel, m, rx, ry, farbe, RAND, _dicke(s), w)


## Vieleck mit dunklem Rand.
static func _poly(ziel: CanvasItem, punkte: PackedVector2Array, farbe: Color, s: float) -> void:
	ziel.draw_colored_polygon(punkte, farbe)
	var zu := punkte.duplicate()
	zu.append(punkte[0])
	ziel.draw_polyline(zu, RAND, _dicke(s), true)


## Großes, freundliches Auge.
static func _auge(ziel: CanvasItem, m: Vector2, r: float) -> void:
	ziel.draw_circle(m, r * 1.15, RAND)
	ziel.draw_circle(m, r, Color.WHITE)
	ziel.draw_circle(m + Vector2(r * 0.15, r * 0.1), r * 0.6, RAND)
	ziel.draw_circle(m + Vector2(-r * 0.1, -r * 0.25), r * 0.25, Color.WHITE)


static func _laecheln(ziel: CanvasItem, m: Vector2, r: float, s: float) -> void:
	ziel.draw_arc(m, r, 0.2, PI - 0.2, 8, RAND, _dicke(s))


## Schwanzflosse hinter dem Körper.
static func _schwanz(ziel: CanvasItem, pos: Vector2, s: float, d: float, x: float, farbe: Color, groesse := 1.0) -> void:
	var a := pos + Vector2(x * s * d, 0)
	_poly(ziel, PackedVector2Array([a + Vector2(s * 0.2 * d, 0), a + Vector2(-s * 0.8 * groesse * d, -s * 0.7 * groesse),
		a + Vector2(-s * 0.55 * groesse * d, 0), a + Vector2(-s * 0.8 * groesse * d, s * 0.7 * groesse)]), farbe, s)


static func _clownfisch(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var orange := Color(1.0, 0.5, 0.1)
	_schwanz(ziel, pos, s, d, -1.15, orange)
	_ellr(ziel, pos + Vector2(-0.1 * s * d, -0.75 * s), s * 0.45, s * 0.25, orange, s)
	_ellr(ziel, pos, s * 1.3, s * 0.8, orange, s)
	for x in [0.5, -0.35]:
		_ell(ziel, pos + Vector2(x * s * d, 0), s * 0.22, s * 0.72, RAND)
		_ell(ziel, pos + Vector2(x * s * d, 0), s * 0.15, s * 0.68, Color.WHITE)
	_ellr(ziel, pos + Vector2(0.05 * s * d, s * 0.35), s * 0.3, s * 0.15, orange, s, 0.5 * d)
	_auge(ziel, pos + Vector2(0.88 * s * d, -0.18 * s), s * 0.22)
	_laecheln(ziel, pos + Vector2(1.0 * s * d, 0.12 * s), s * 0.14, s)


static func _doktorfisch(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var blau := Color(0.15, 0.38, 0.92)
	var gelb := Color(1.0, 0.85, 0.15)
	_schwanz(ziel, pos, s, d, -1.15, gelb)
	_ellr(ziel, pos, s * 1.3, s * 0.85, blau, s)
	_ell(ziel, pos + Vector2(-0.15 * s * d, -0.2 * s), s * 0.75, s * 0.24, Color(0.06, 0.1, 0.3), -0.25 * d)
	_ell(ziel, pos + Vector2(-0.35 * s * d, -0.05 * s), s * 0.25, s * 0.15, blau, -0.25 * d)
	_ellr(ziel, pos + Vector2(0.1 * s * d, s * 0.4), s * 0.3, s * 0.14, gelb, s, 0.5 * d)
	_auge(ziel, pos + Vector2(0.85 * s * d, -0.2 * s), s * 0.22)
	_laecheln(ziel, pos + Vector2(1.02 * s * d, 0.15 * s), s * 0.13, s)


static func _seestern(ziel: CanvasItem, pos: Vector2, s: float, zeit: float) -> void:
	var farbe := Color(1.0, 0.45, 0.35)
	var punkte := PackedVector2Array()
	var dreh := sin(zeit * 0.8) * 0.1
	for k in 10:
		var r := s * 1.25 if k % 2 == 0 else s * 0.55
		var w := -PI / 2 + TAU * k / 10.0 + dreh
		punkte.append(pos + Vector2(cos(w), sin(w)) * r)
	_poly(ziel, punkte, farbe, s)
	for k in 5:
		var w := -PI / 2 + TAU * k / 5.0 + dreh
		ziel.draw_circle(pos + Vector2(cos(w), sin(w)) * s * 0.75, s * 0.1, Color(1.0, 0.75, 0.6))
	_auge(ziel, pos + Vector2(-s * 0.22, -s * 0.05), s * 0.17)
	_auge(ziel, pos + Vector2(s * 0.22, -s * 0.05), s * 0.17)
	_laecheln(ziel, pos + Vector2(0, s * 0.12), s * 0.15, s)


static func _kugelfisch(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var farbe := Color(0.95, 0.82, 0.4)
	_schwanz(ziel, pos, s, d, -0.95, farbe, 0.7)
	# Stacheln rundherum
	for k in 12:
		var w := TAU * k / 12.0
		var aussen := pos + Vector2(cos(w), sin(w)) * s * 1.3
		var l := pos + Vector2(cos(w - 0.13), sin(w - 0.13)) * s * 0.95
		var r := pos + Vector2(cos(w + 0.13), sin(w + 0.13)) * s * 0.95
		_poly(ziel, PackedVector2Array([l, aussen, r]), Color(0.85, 0.7, 0.3), s * 0.7)
	_ellr(ziel, pos, s * 1.0, s * 0.98, farbe, s)
	_ell(ziel, pos + Vector2(0, s * 0.4), s * 0.7, s * 0.45, Color(1.0, 0.96, 0.85))
	for p in [Vector2(-0.4, -0.5), Vector2(0.0, -0.65), Vector2(-0.6, 0.0)]:
		ziel.draw_circle(pos + Vector2(p.x * s * d, p.y * s), s * 0.09, Color(0.6, 0.45, 0.2))
	_auge(ziel, pos + Vector2(0.45 * s * d, -0.25 * s), s * 0.25)
	ziel.draw_circle(pos + Vector2(0.88 * s * d, 0.15 * s), s * 0.12, RAND)
	ziel.draw_circle(pos + Vector2(0.88 * s * d, 0.15 * s), s * 0.07, Color(0.9, 0.4, 0.4))


static func _seepferdchen(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var farbe := Color(1.0, 0.72, 0.2)
	var dunkel := Color(0.9, 0.55, 0.1)
	# Eingerollter Schwanz
	var schwanz := [Vector2(-0.05, 0.55), Vector2(-0.15, 0.85), Vector2(-0.1, 1.12), Vector2(0.1, 1.25), Vector2(0.28, 1.12), Vector2(0.22, 0.95)]
	for i in schwanz.size():
		var r := s * (0.3 - i * 0.035)
		ziel.draw_circle(pos + Vector2(schwanz[i].x * s * d, schwanz[i].y * s), r + _dicke(s), RAND)
	for i in schwanz.size():
		var r := s * (0.3 - i * 0.035)
		ziel.draw_circle(pos + Vector2(schwanz[i].x * s * d, schwanz[i].y * s), r, farbe)
	# Rückenflosse
	_ellr(ziel, pos + Vector2(-0.45 * s * d, 0.0), s * 0.22, s * 0.32, Color(1.0, 0.88, 0.5), s, -0.3 * d)
	# Bauch
	_ellr(ziel, pos + Vector2(0, -0.05 * s), s * 0.48, s * 0.62, farbe, s)
	for i in 4:
		ziel.draw_line(pos + Vector2((0.05 - 0.35) * s * d, (-0.35 + i * 0.22) * s), pos + Vector2(0.3 * s * d, (-0.35 + i * 0.22) * s), dunkel, _dicke(s))
	# Kopf mit Rüsselschnauze und Krönchen
	var kopf := pos + Vector2(0.15 * s * d, -0.85 * s)
	_ellr(ziel, kopf + Vector2(0.55 * s * d, 0.12 * s), s * 0.4, s * 0.13, farbe, s, 0.2 * d)
	_ellr(ziel, kopf, s * 0.42, s * 0.36, farbe, s)
	_poly(ziel, PackedVector2Array([kopf + Vector2(-0.25 * s * d, -0.25 * s), kopf + Vector2(-0.15 * s * d, -0.6 * s), kopf + Vector2(0.05 * s * d, -0.3 * s)]), dunkel, s)
	_auge(ziel, kopf + Vector2(0.1 * s * d, -0.05 * s), s * 0.17)


static func _qualle(ziel: CanvasItem, pos: Vector2, s: float, zeit: float) -> void:
	var farbe := Color(0.9, 0.55, 1.0, 0.85)
	var hell := Color(1.0, 0.8, 1.0, 0.9)
	# Wabbelnde Tentakel
	for t in 5:
		var x := (-0.6 + t * 0.3) * s
		var punkte := PackedVector2Array()
		for k in 8:
			var y := s * (0.1 + k * 0.17)
			punkte.append(pos + Vector2(x + sin(zeit * 3.0 + t + k * 0.8) * s * 0.12, y))
		ziel.draw_polyline(punkte, Color(0.8, 0.45, 0.95, 0.9), max(1.5, s * 0.1), true)
	# Schirm: obere Hälfte einer Ellipse mit welligem Rand
	var pumpen := 1.0 + sin(zeit * 2.5) * 0.06
	var schirm := PackedVector2Array()
	for k in 17:
		var w := PI + PI * k / 16.0
		schirm.append(pos + Vector2(cos(w) * s * 1.05 * pumpen, sin(w) * s * 0.9 / pumpen))
	for k in 7:
		var x := 1.05 - k * 0.35
		schirm.append(pos + Vector2(x * s * pumpen, s * (0.12 if k % 2 == 0 else 0.0)))
	_poly(ziel, schirm, farbe, s)
	_ell(ziel, pos + Vector2(-0.4 * s, -0.5 * s), s * 0.22, s * 0.12, hell, -0.5)
	_auge(ziel, pos + Vector2(-0.3 * s, -0.3 * s), s * 0.15)
	_auge(ziel, pos + Vector2(0.3 * s, -0.3 * s), s * 0.15)
	ziel.draw_circle(pos + Vector2(-0.55 * s, -0.1 * s), s * 0.1, Color(1.0, 0.5, 0.7, 0.8))
	ziel.draw_circle(pos + Vector2(0.55 * s, -0.1 * s), s * 0.1, Color(1.0, 0.5, 0.7, 0.8))
	_laecheln(ziel, pos + Vector2(0, -0.18 * s), s * 0.12, s)


static func _krake(ziel: CanvasItem, pos: Vector2, s: float, zeit: float) -> void:
	var farbe := Color(0.9, 0.35, 0.45)
	var hell := Color(1.0, 0.7, 0.72)
	# Sechs Fangarme
	for t in 6:
		var start := pos + Vector2((-0.6 + t * 0.24) * s, s * 0.1)
		var richtung := (-1.0 + t * 0.4)
		var punkte := PackedVector2Array()
		for k in 7:
			var f := k / 6.0
			punkte.append(start + Vector2(richtung * f * s * 0.9 + sin(zeit * 2.5 + t + k) * s * 0.1, f * s * 1.0))
		ziel.draw_polyline(punkte, RAND, s * 0.32 + _dicke(s) * 2.0, true)
		ziel.draw_polyline(punkte, farbe, s * 0.32, true)
		for k in [2, 4]:
			ziel.draw_circle(punkte[k] + Vector2(0, s * 0.05), s * 0.06, hell)
	# Kopf
	_ellr(ziel, pos + Vector2(0, -0.45 * s), s * 0.9, s * 0.95, farbe, s)
	_ell(ziel, pos + Vector2(-0.35 * s, -0.95 * s), s * 0.22, s * 0.14, hell, -0.4)
	for p in [Vector2(0.45, -0.85), Vector2(0.6, -0.5)]:
		ziel.draw_circle(pos + p * s, s * 0.08, Color(0.75, 0.25, 0.35))
	_auge(ziel, pos + Vector2(-0.32 * s, -0.35 * s), s * 0.2)
	_auge(ziel, pos + Vector2(0.32 * s, -0.35 * s), s * 0.2)
	_laecheln(ziel, pos + Vector2(0, -0.12 * s), s * 0.14, s)


static func _rochen(ziel: CanvasItem, pos: Vector2, s: float, d: float, zeit: float) -> void:
	var farbe := Color(0.45, 0.58, 0.75)
	var flattern := sin(zeit * 3.0) * s * 0.3
	# Langer, dünner Schwanz
	ziel.draw_line(pos + Vector2(-0.8 * s * d, 0), pos + Vector2(-2.1 * s * d, s * 0.25), RAND, s * 0.16)
	ziel.draw_line(pos + Vector2(-0.8 * s * d, 0), pos + Vector2(-2.1 * s * d, s * 0.25), farbe.darkened(0.2), s * 0.08)
	# Rautenförmiger Körper mit Flügeln
	_poly(ziel, PackedVector2Array([pos + Vector2(1.0 * s * d, -0.05 * s), pos + Vector2(0.1 * s * d, -0.95 * s - flattern),
		pos + Vector2(-0.95 * s * d, 0), pos + Vector2(0.1 * s * d, 0.95 * s + flattern)]), farbe, s)
	_ell(ziel, pos + Vector2(0.05 * s * d, 0.05 * s), s * 0.55, s * 0.4, Color(0.85, 0.9, 0.95))
	for p in [Vector2(-0.1, -0.55), Vector2(0.2, 0.6), Vector2(-0.4, 0.25)]:
		ziel.draw_circle(pos + Vector2(p.x * s * d, p.y * s), s * 0.07, Color(0.3, 0.42, 0.6))
	_auge(ziel, pos + Vector2(0.45 * s * d, -0.2 * s), s * 0.15)
	_auge(ziel, pos + Vector2(0.45 * s * d, 0.12 * s), s * 0.15)
	_laecheln(ziel, pos + Vector2(0.7 * s * d, -0.05 * s), s * 0.1, s)


static func _schildkroete(ziel: CanvasItem, pos: Vector2, s: float, d: float, zeit: float) -> void:
	var haut := Color(0.6, 0.82, 0.45)
	var panzer := Color(0.3, 0.58, 0.32)
	var paddeln := sin(zeit * 2.5) * 0.35
	# Flossen
	_ellr(ziel, pos + Vector2(0.55 * s * d, -0.6 * s), s * 0.5, s * 0.2, haut, s, (-0.7 + paddeln) * d)
	_ellr(ziel, pos + Vector2(0.55 * s * d, 0.6 * s), s * 0.5, s * 0.2, haut, s, (0.7 - paddeln) * d)
	_ellr(ziel, pos + Vector2(-0.8 * s * d, -0.45 * s), s * 0.3, s * 0.14, haut, s, 0.6 * d)
	_ellr(ziel, pos + Vector2(-0.8 * s * d, 0.45 * s), s * 0.3, s * 0.14, haut, s, -0.6 * d)
	# Kopf
	var kopf := pos + Vector2(1.3 * s * d, -0.05 * s)
	_ellr(ziel, kopf, s * 0.42, s * 0.34, haut, s)
	_auge(ziel, kopf + Vector2(0.12 * s * d, -0.08 * s), s * 0.14)
	_laecheln(ziel, kopf + Vector2(0.15 * s * d, 0.08 * s), s * 0.1, s)
	# Panzer mit Mustern
	_ellr(ziel, pos, s * 1.1, s * 0.78, panzer, s)
	_ell(ziel, pos, s * 0.36, s * 0.3, Color(0.42, 0.7, 0.38))
	for k in 6:
		var w := TAU * k / 6.0
		_ell(ziel, pos + Vector2(cos(w) * s * 0.68, sin(w) * s * 0.48), s * 0.2, s * 0.16, Color(0.42, 0.7, 0.38))


static func _hai(ziel: CanvasItem, pos: Vector2, s: float, d: float) -> void:
	var grau := Color(0.5, 0.6, 0.72)
	# Schwanzflosse (Mondsichel)
	var a := pos + Vector2(-1.65 * s * d, 0)
	_poly(ziel, PackedVector2Array([a + Vector2(0.3 * s * d, 0), a + Vector2(-0.6 * s * d, -0.9 * s),
		a + Vector2(-0.3 * s * d, 0), a + Vector2(-0.5 * s * d, 0.6 * s)]), grau, s)
	# Rückenflosse
	_poly(ziel, PackedVector2Array([pos + Vector2(0.3 * s * d, -0.55 * s), pos + Vector2(-0.35 * s * d, -1.35 * s),
		pos + Vector2(-0.45 * s * d, -0.5 * s)]), grau, s)
	# Körper und weißer Bauch
	_ellr(ziel, pos, s * 1.9, s * 0.72, grau, s)
	_ell(ziel, pos + Vector2(0.15 * s * d, 0.32 * s), s * 1.45, s * 0.32, Color(0.95, 0.96, 0.98))
	# Brustflosse
	_poly(ziel, PackedVector2Array([pos + Vector2(0.3 * s * d, 0.2 * s), pos + Vector2(-0.3 * s * d, 0.95 * s),
		pos + Vector2(-0.25 * s * d, 0.25 * s)]), grau.darkened(0.1), s)
	# Kiemen
	for i in 3:
		var x := (0.75 - i * 0.15) * s * d
		ziel.draw_line(pos + Vector2(x, -0.3 * s), pos + Vector2(x - 0.05 * s * d, 0.05 * s), grau.darkened(0.35), _dicke(s))
	_auge(ziel, pos + Vector2(1.25 * s * d, -0.2 * s), s * 0.18)
	# Freundliches Grinsen mit kleinen Zähnen
	var mund := pos + Vector2(1.35 * s * d, 0.2 * s)
	ziel.draw_arc(mund, s * 0.28, 0.3, PI - 0.3, 10, RAND, _dicke(s))
	for i in 3:
		var z := mund + Vector2((-0.15 + i * 0.15) * s, s * 0.24)
		ziel.draw_colored_polygon(PackedVector2Array([z + Vector2(-s * 0.05, 0), z + Vector2(s * 0.05, 0), z + Vector2(0, s * 0.09)]), Color.WHITE)
