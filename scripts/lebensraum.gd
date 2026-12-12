class_name Lebensraum
extends RefCounted
## Lebensräume: So sieht ein Gehege aus, sobald das erste Tier eingezogen ist.
## Jede Tierart hat ihren eigenen Lebensraum (Weide, Teich, Eisscholle, Dschungel ...).

# Welche Tierart wohnt in welchem Lebensraum?
const VON_TIER := {
	"schaf": "weide", "esel": "weide", "pfau": "weide", "kuh": "weide", "pferd": "weide",
	"ziege": "fels", "alpaka": "fels",
	"flamingo": "teich",
	"weisser_hirsch": "wald",
	"zebra": "steppe", "giraffe": "steppe", "strauss": "steppe", "bueffel": "steppe",
	"loewe": "loewenfels",
	"elefant": "wasserloch", "nashorn": "wasserloch", "nilpferd": "wasserloch",
	"rentier": "schnee", "elch": "schnee", "moschusochse": "schnee",
	"robbe": "eis", "eisbaer": "eis", "walross": "eis",
	"schneeleopard": "schneefels",
	"faultier": "dschungel", "gorilla": "dschungel", "tiger": "dschungel", "tapir": "dschungel", "krokodil": "dschungel",
	"affe": "kletter", "orangutan": "kletter",
	"panda": "bambus",
}

# Name, Bodenfarbe und Farbe der Flecken im Boden
const ARTEN := {
	"weide": {"name": "Weide", "boden": Color(0.5, 0.75, 0.35), "flecken": Color(0.58, 0.82, 0.4)},
	"fels": {"name": "Felsen", "boden": Color(0.58, 0.7, 0.4), "flecken": Color(0.62, 0.6, 0.5)},
	"teich": {"name": "Teich", "boden": Color(0.47, 0.72, 0.38), "flecken": Color(0.55, 0.8, 0.42)},
	"wald": {"name": "Wald", "boden": Color(0.34, 0.55, 0.27), "flecken": Color(0.55, 0.4, 0.2)},
	"sand": {"name": "Sandbau", "boden": Color(0.92, 0.8, 0.54), "flecken": Color(0.82, 0.68, 0.42)},
	"steppe": {"name": "Steppe", "boden": Color(0.87, 0.77, 0.46), "flecken": Color(0.74, 0.67, 0.32)},
	"loewenfels": {"name": "Löwenfelsen", "boden": Color(0.85, 0.73, 0.45), "flecken": Color(0.74, 0.62, 0.36)},
	"wasserloch": {"name": "Wasserloch", "boden": Color(0.72, 0.6, 0.42), "flecken": Color(0.6, 0.48, 0.32)},
	"schnee": {"name": "Schneewald", "boden": Color(0.93, 0.96, 1.0), "flecken": Color(0.82, 0.89, 0.97)},
	"eis": {"name": "Eisscholle", "boden": Color(0.88, 0.94, 1.0), "flecken": Color(0.72, 0.85, 0.97)},
	"schneefels": {"name": "Bergfelsen", "boden": Color(0.85, 0.89, 0.94), "flecken": Color(0.68, 0.72, 0.78)},
	"dschungel": {"name": "Dschungel", "boden": Color(0.26, 0.5, 0.24), "flecken": Color(0.18, 0.4, 0.18)},
	"kletter": {"name": "Klettergarten", "boden": Color(0.3, 0.54, 0.26), "flecken": Color(0.5, 0.38, 0.22)},
	"bambus": {"name": "Bambuswald", "boden": Color(0.42, 0.62, 0.3), "flecken": Color(0.55, 0.72, 0.35)},
}


static func von_tier(art: String) -> String:
	return VON_TIER.get(TierDaten.basis(art), "weide")


static func name_von(lr: String) -> String:
	return ARTEN[lr]["name"] if ARTEN.has(lr) else "Leer"


## In dieser Ecke (oben rechts) steht die große Deko. Die Tiere laufen nicht hinein.
static func deko_rect(pr: Rect2) -> Rect2:
	return Rect2(pr.position + Vector2(pr.size.x - 122, 10), Vector2(112, 100))


## Boden und Deko eines Geheges. lr = "" heißt: noch leer.
static func zeichne(z: CanvasItem, lr: String, pr: Rect2, leer_farbe: Color, nummer: int, zeit: float) -> void:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = nummer * 7919 + int(pr.position.x) * 31 + int(pr.position.y)
	if lr == "" or not ARTEN.has(lr):
		# Noch leer: frische Erde mit ein paar Grasbüscheln
		z.draw_rect(pr, leer_farbe.darkened(0.08))
		for i in 18:
			var p := pr.position + Vector2(zufall.randf_range(14, pr.size.x - 14), zufall.randf_range(14, pr.size.y - 14))
			_buschel(z, p, leer_farbe.darkened(0.25), 0.8)
		return
	var daten: Dictionary = ARTEN[lr]
	var boden: Color = daten["boden"]
	var flecken: Color = daten["flecken"]
	z.draw_rect(pr, boden)
	# Weiche Flecken, damit der Boden nicht so glatt aussieht
	for i in 10:
		var r := zufall.randf_range(12, 24)
		var p := pr.position + Vector2(zufall.randf_range(r * 1.4 + 8, pr.size.x - r * 1.4 - 8), zufall.randf_range(r + 8, pr.size.y - r - 8))
		_ellipse(z, p, Vector2(r * 1.4, r * 0.8), Color(flecken, 0.35))
	var d := deko_rect(pr)
	match lr:
		"weide":
			_blumen_wiese(z, zufall, pr, 14)
			_tranke(z, d.position + Vector2(20, 72))
			_heuballen(z, d.position + Vector2(74, 52), 1.0)
		"fels":
			for i in 10:
				_buschel(z, _zufall_punkt(zufall, pr), boden.darkened(0.2), 1.0)
			_felsen(z, d.position + Vector2(56, 70), 1.25, Color(0.62, 0.6, 0.56), false)
			_felsen(z, d.position + Vector2(22, 86), 0.6, Color(0.56, 0.54, 0.5), false)
		"teich":
			_blumen_wiese(z, zufall, pr, 6)
			_teich(z, d.get_center() + Vector2(0, 4), Vector2(58, 44), Color(0.3, 0.6, 0.92), zeit, true)
		"wald":
			for i in 14:
				var p := _zufall_punkt(zufall, pr)
				var farbe: Color = [Color(0.85, 0.5, 0.15), Color(0.75, 0.3, 0.12), Color(0.9, 0.75, 0.2)][i % 3]
				_ellipse(z, p, Vector2(4, 2.5), farbe)
			_baumstumpf(z, d.position + Vector2(20, 84))
			_laubbaum(z, d.position + Vector2(48, 70), 0.9, zeit)
			_laubbaum(z, d.position + Vector2(90, 84), 0.75, zeit + 1.3)
		"sand":
			for i in 5:
				var p := _zufall_punkt(zufall, pr)
				_ellipse(z, p + Vector2(0, 2), Vector2(14, 7), flecken.darkened(0.1))
				_ellipse(z, p, Vector2(9, 5), Color(0.3, 0.2, 0.12))
			_felsen(z, d.position + Vector2(66, 72), 0.95, Color(0.78, 0.62, 0.45), false)
			_ast(z, d.position + Vector2(12, 92), d.position + Vector2(52, 80))
		"steppe":
			for i in 16:
				_buschel(z, _zufall_punkt(zufall, pr), Color(0.7, 0.62, 0.25), 1.1)
			_akazie(z, d.position + Vector2(60, 86), 1.0, zeit)
		"loewenfels":
			for i in 12:
				_buschel(z, _zufall_punkt(zufall, pr), Color(0.7, 0.6, 0.28), 1.1)
			_grosser_fels(z, d.position + Vector2(58, 78), Color(0.72, 0.58, 0.42))
		"wasserloch":
			for i in 5:
				_ellipse(z, _zufall_punkt(zufall, pr), Vector2(16, 8), Color(0.5, 0.38, 0.25, 0.7))
			_teich(z, d.get_center() + Vector2(0, 6), Vector2(56, 40), Color(0.45, 0.55, 0.55), zeit, false)
			_ast(z, d.position + Vector2(6, 98), d.position + Vector2(44, 92))
		"schnee":
			for i in 8:
				_ellipse(z, _zufall_punkt(zufall, pr), Vector2(18, 8), Color(1, 1, 1, 0.8))
			_tanne(z, d.position + Vector2(36, 90), 0.9)
			_tanne(z, d.position + Vector2(80, 80), 1.1)
		"eis":
			for i in 6:
				var p := _zufall_punkt(zufall, pr)
				z.draw_line(p, p + Vector2(12, 6), Color(0.7, 0.85, 1.0), 1.5)
				z.draw_line(p + Vector2(12, 6), p + Vector2(20, 2), Color(0.7, 0.85, 1.0), 1.5)
			_eis_becken(z, d.get_center() + Vector2(0, 4), Vector2(58, 44), zeit)
		"schneefels":
			for i in 8:
				_ellipse(z, _zufall_punkt(zufall, pr), Vector2(16, 7), Color(1, 1, 1, 0.8))
			_felsen(z, d.position + Vector2(56, 74), 1.3, Color(0.55, 0.57, 0.62), true)
			_felsen(z, d.position + Vector2(18, 90), 0.6, Color(0.5, 0.52, 0.58), true)
		"dschungel":
			for i in 8:
				_farn(z, _zufall_punkt(zufall, pr), 0.6, Color(0.2, 0.55, 0.2), zeit + i)
			_bach(z, d, zeit)
			_farn(z, d.position + Vector2(18, 92), 1.1, Color(0.15, 0.48, 0.18), zeit)
			_farn(z, d.position + Vector2(98, 96), 1.0, Color(0.22, 0.6, 0.22), zeit + 2.0)
			_dschungel_blume(z, d.position + Vector2(60, 98))
		"kletter":
			for i in 6:
				_farn(z, _zufall_punkt(zufall, pr), 0.6, Color(0.2, 0.55, 0.2), zeit + i)
			_klettergeruest(z, d, zeit)
		"bambus":
			for i in 12:
				var p := _zufall_punkt(zufall, pr)
				_blatt(z, p, zufall.randf_range(0, TAU), 7.0, Color(0.45, 0.7, 0.3))
			_bambus(z, d, zeit)


# ---------------------------------------------------------------- Bausteine

static func _zufall_punkt(zufall: RandomNumberGenerator, pr: Rect2) -> Vector2:
	return pr.position + Vector2(zufall.randf_range(30, pr.size.x - 34), zufall.randf_range(30, pr.size.y - 26))


static func _ellipse(z: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 16:
		var w := TAU * i / 16.0
		punkte.append(m + Vector2(cos(w) * r.x, sin(w) * r.y))
	z.draw_colored_polygon(punkte, farbe)


static func _buschel(z: CanvasItem, p: Vector2, farbe: Color, g: float) -> void:
	for k in 3:
		var dx := (k - 1) * 3.0 * g
		z.draw_line(p + Vector2(dx, 0), p + Vector2(dx * 2.0, -7.0 * g), farbe, 1.6)


static func _blatt(z: CanvasItem, p: Vector2, winkel: float, laenge: float, farbe: Color) -> void:
	var r := Vector2(cos(winkel), sin(winkel))
	var q := Vector2(-r.y, r.x)
	z.draw_colored_polygon(PackedVector2Array([p, p + r * laenge * 0.5 + q * laenge * 0.25, p + r * laenge, p + r * laenge * 0.5 - q * laenge * 0.25]), farbe)


static func _blumen_wiese(z: CanvasItem, zufall: RandomNumberGenerator, pr: Rect2, anzahl: int) -> void:
	var farben := [Color(1, 1, 1), Color(1, 0.85, 0.2), Color(1, 0.5, 0.65), Color(0.7, 0.55, 1.0)]
	for i in anzahl:
		var p := _zufall_punkt(zufall, pr)
		var f: Color = farben[i % farben.size()]
		for k in 4:
			var w := TAU * k / 4.0
			z.draw_circle(p + Vector2(cos(w), sin(w)) * 2.2, 1.8, f)
		z.draw_circle(p, 1.3, Color(1, 0.7, 0.2))


static func _heuballen(z: CanvasItem, p: Vector2, g: float) -> void:
	_ellipse(z, p + Vector2(3, 18) * g, Vector2(26, 7) * g, Color(0, 0, 0, 0.15))
	z.draw_rect(Rect2(p + Vector2(-24, -10) * g, Vector2(48, 28) * g), Color(0.9, 0.75, 0.3))
	_ellipse(z, p + Vector2(-24, 4) * g, Vector2(8, 14) * g, Color(0.95, 0.82, 0.4))
	z.draw_arc(p + Vector2(-24, 4) * g, 7 * g, 0, TAU * 0.8, 10, Color(0.75, 0.58, 0.2), 1.5)
	z.draw_arc(p + Vector2(-24, 4) * g, 3.5 * g, 0, TAU * 0.8, 8, Color(0.75, 0.58, 0.2), 1.5)
	for i in 4:
		var x := (-12 + i * 9) * g
		z.draw_line(p + Vector2(x, -8 * g), p + Vector2(x + 4 * g, 16 * g), Color(0.8, 0.62, 0.22), 1.2)


static func _tranke(z: CanvasItem, p: Vector2) -> void:
	z.draw_rect(Rect2(p + Vector2(-16, -4), Vector2(32, 14)), Color(0.5, 0.33, 0.18))
	z.draw_rect(Rect2(p + Vector2(-13, -2), Vector2(26, 6)), Color(0.4, 0.7, 0.95))


static func _felsen(z: CanvasItem, p: Vector2, g: float, farbe: Color, schnee: bool) -> void:
	_ellipse(z, p + Vector2(4, 4) * g, Vector2(40, 10) * g, Color(0, 0, 0, 0.15))
	var gross := PackedVector2Array([p + Vector2(-36, 2) * g, p + Vector2(-28, -24) * g, p + Vector2(-6, -40) * g,
		p + Vector2(18, -34) * g, p + Vector2(36, -12) * g, p + Vector2(38, 4) * g])
	z.draw_colored_polygon(gross, farbe)
	z.draw_colored_polygon(PackedVector2Array([p + Vector2(-28, -24) * g, p + Vector2(-6, -40) * g, p + Vector2(18, -34) * g,
		p + Vector2(4, -22) * g, p + Vector2(-16, -16) * g]), farbe.lightened(0.2))
	z.draw_polyline(gross + PackedVector2Array([gross[0]]), farbe.darkened(0.35), 2.0)
	z.draw_line(p + Vector2(4, -22) * g, p + Vector2(10, 0) * g, farbe.darkened(0.25), 1.5)
	if schnee:
		z.draw_colored_polygon(PackedVector2Array([p + Vector2(-24, -27) * g, p + Vector2(-6, -40) * g, p + Vector2(18, -34) * g,
			p + Vector2(10, -28) * g, p + Vector2(0, -32) * g, p + Vector2(-12, -26) * g]), Color(1, 1, 1))


static func _grosser_fels(z: CanvasItem, p: Vector2, farbe: Color) -> void:
	_ellipse(z, p + Vector2(4, 6), Vector2(54, 12), Color(0, 0, 0, 0.18))
	var fels := PackedVector2Array([p + Vector2(-50, 4), p + Vector2(-44, -18), p + Vector2(-20, -30), p + Vector2(40, -36),
		p + Vector2(52, -30), p + Vector2(46, -10), p + Vector2(50, 4)])
	z.draw_colored_polygon(fels, farbe)
	# Flache Liegefläche oben
	z.draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -30), p + Vector2(40, -36), p + Vector2(52, -30), p + Vector2(-14, -24)]), farbe.lightened(0.25))
	z.draw_polyline(fels + PackedVector2Array([fels[0]]), farbe.darkened(0.35), 2.0)
	z.draw_line(p + Vector2(-10, -20), p + Vector2(-4, 2), farbe.darkened(0.25), 1.5)
	z.draw_line(p + Vector2(22, -26), p + Vector2(28, 0), farbe.darkened(0.25), 1.5)


static func _teich(z: CanvasItem, m: Vector2, r: Vector2, farbe: Color, zeit: float, schilf: bool) -> void:
	_ellipse(z, m, r + Vector2(5, 4), farbe.darkened(0.3).lerp(Color(0.5, 0.4, 0.3), 0.5))
	_ellipse(z, m, r, farbe)
	_ellipse(z, m + Vector2(-r.x * 0.15, -r.y * 0.2), r * 0.6, farbe.lightened(0.12))
	# Kleine Wellen
	for i in 3:
		var t := fmod(zeit * 0.5 + i / 3.0, 1.0)
		var wr := r * (0.2 + 0.6 * t)
		z.draw_arc(m + Vector2(r.x * 0.2, r.y * 0.1), wr.x * 0.5, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.5 * (1.0 - t)), 1.5)
	if schilf:
		# Seerosen und Schilf
		_ellipse(z, m + Vector2(-r.x * 0.45, r.y * 0.3), Vector2(7, 5), Color(0.25, 0.6, 0.25))
		z.draw_circle(m + Vector2(-r.x * 0.45, r.y * 0.25), 2.5, Color(1, 0.6, 0.75))
		_ellipse(z, m + Vector2(r.x * 0.35, -r.y * 0.4), Vector2(6, 4), Color(0.25, 0.6, 0.25))
		for k in 5:
			var b := m + Vector2(r.x * 0.75 + (k % 3) * 4.0, r.y * 0.3 - k * 3.0)
			var wind := sin(zeit * 1.5 + k) * 2.0
			z.draw_line(b, b + Vector2(wind, -20), Color(0.3, 0.55, 0.2), 2)
			if k % 2 == 0:
				z.draw_line(b + Vector2(wind, -20), b + Vector2(wind * 1.1, -27), Color(0.45, 0.3, 0.15), 4)


static func _eis_becken(z: CanvasItem, m: Vector2, r: Vector2, zeit: float) -> void:
	_ellipse(z, m, r + Vector2(5, 4), Color(0.75, 0.88, 1.0))
	_ellipse(z, m, r, Color(0.2, 0.45, 0.8))
	_ellipse(z, m + Vector2(0, -r.y * 0.15), r * 0.7, Color(0.28, 0.55, 0.88))
	# Treibende Eisschollen
	for i in 3:
		var p := m + Vector2(sin(zeit * 0.4 + i * 2.1) * r.x * 0.45, (i - 1) * r.y * 0.45)
		var s := 10.0 - i * 2.0
		var scholle := PackedVector2Array([p + Vector2(-s, -s * 0.4), p + Vector2(-s * 0.3, -s * 0.7), p + Vector2(s, -s * 0.5),
			p + Vector2(s * 0.8, s * 0.4), p + Vector2(-s * 0.6, s * 0.5)])
		z.draw_colored_polygon(scholle, Color(0.95, 0.98, 1.0))
		z.draw_polyline(scholle + PackedVector2Array([scholle[0]]), Color(0.65, 0.8, 0.95), 1.2)
	for i in 2:
		var t := fmod(zeit * 0.6 + i * 0.5, 1.0)
		z.draw_arc(m + Vector2(r.x * 0.2, r.y * 0.1), 4 + 10 * t, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.5 * (1.0 - t)), 1.5)


static func _baumstumpf(z: CanvasItem, p: Vector2) -> void:
	_ellipse(z, p + Vector2(2, 8), Vector2(14, 5), Color(0, 0, 0, 0.15))
	z.draw_rect(Rect2(p + Vector2(-11, -8), Vector2(22, 14)), Color(0.5, 0.32, 0.16))
	_ellipse(z, p + Vector2(0, -8), Vector2(11, 5), Color(0.85, 0.68, 0.42))
	z.draw_arc(p + Vector2(0, -8), 5, 0, TAU, 10, Color(0.6, 0.42, 0.22), 1.2)


static func _laubbaum(z: CanvasItem, p: Vector2, g: float, zeit: float) -> void:
	var wind := sin(zeit * 1.2) * 2.0
	_ellipse(z, p + Vector2(6, 4) * g, Vector2(26, 8) * g, Color(0, 0, 0, 0.18))
	z.draw_rect(Rect2(p + Vector2(-4, -26) * g, Vector2(8, 28) * g), Color(0.45, 0.3, 0.15))
	z.draw_circle(p + Vector2(wind, -44) * g, 24 * g, Color(0.18, 0.45, 0.18))
	z.draw_circle(p + Vector2(-10 + wind, -52) * g, 14 * g, Color(0.26, 0.56, 0.24))
	z.draw_circle(p + Vector2(10 + wind, -38) * g, 12 * g, Color(0.22, 0.5, 0.2))


static func _ast(z: CanvasItem, a: Vector2, b: Vector2) -> void:
	z.draw_line(a + Vector2(2, 3), b + Vector2(2, 3), Color(0, 0, 0, 0.15), 7)
	z.draw_line(a, b, Color(0.5, 0.34, 0.18), 6)
	z.draw_line(a.lerp(b, 0.5), a.lerp(b, 0.5) + Vector2(4, -10), Color(0.5, 0.34, 0.18), 3)
	z.draw_circle(a, 3, Color(0.75, 0.6, 0.4))


static func _akazie(z: CanvasItem, p: Vector2, g: float, zeit: float) -> void:
	var wind := sin(zeit) * 1.5
	_ellipse(z, p + Vector2(10, 2), Vector2(40, 9) * g, Color(0, 0, 0, 0.18))
	z.draw_line(p, p + Vector2(4, -40) * g, Color(0.45, 0.3, 0.16), 6 * g)
	z.draw_line(p + Vector2(3, -30) * g, p + Vector2(-16, -48) * g, Color(0.45, 0.3, 0.16), 4 * g)
	z.draw_line(p + Vector2(4, -36) * g, p + Vector2(22, -50) * g, Color(0.45, 0.3, 0.16), 4 * g)
	_ellipse(z, p + Vector2(wind, -56) * g, Vector2(46, 11) * g, Color(0.36, 0.5, 0.18))
	_ellipse(z, p + Vector2(-6 + wind, -62) * g, Vector2(30, 7) * g, Color(0.45, 0.6, 0.22))


static func _tanne(z: CanvasItem, p: Vector2, g: float) -> void:
	_ellipse(z, p + Vector2(4, 2), Vector2(20, 6) * g, Color(0, 0, 0, 0.15))
	z.draw_rect(Rect2(p + Vector2(-3, -8) * g, Vector2(6, 10) * g), Color(0.45, 0.3, 0.15))
	for i in 3:
		var y := -8.0 - i * 14.0
		var b := 22.0 - i * 5.0
		z.draw_colored_polygon(PackedVector2Array([p + Vector2(-b, y) * g, p + Vector2(b, y) * g, p + Vector2(0, y - 22) * g]), Color(0.16, 0.38, 0.3))
		z.draw_colored_polygon(PackedVector2Array([p + Vector2(-b * 0.5, y - 11) * g, p + Vector2(b * 0.5, y - 11) * g, p + Vector2(0, y - 22) * g]), Color(1, 1, 1))


static func _farn(z: CanvasItem, p: Vector2, g: float, farbe: Color, zeit: float) -> void:
	var wind := sin(zeit * 1.3) * 0.08
	for k in 5:
		var w := -PI / 2 + (k - 2) * 0.55 + wind
		_blatt(z, p, w, 22.0 * g * (1.0 - abs(k - 2) * 0.12), farbe if k % 2 == 0 else farbe.lightened(0.15))


static func _bach(z: CanvasItem, d: Rect2, zeit: float) -> void:
	var punkte := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		punkte.append(d.position + Vector2(d.size.x * t + 6, 18 + sin(t * 5.0) * 10 + t * 50))
	z.draw_polyline(punkte, Color(0.25, 0.35, 0.2), 20)
	z.draw_polyline(punkte, Color(0.3, 0.6, 0.85), 14)
	for i in 4:
		var t := fmod(zeit * 0.3 + i / 4.0, 1.0)
		var k := int(t * 8)
		var p := punkte[k].lerp(punkte[min(k + 1, 8)], t * 8 - k)
		z.draw_line(p + Vector2(-4, 0), p + Vector2(4, 0), Color(1, 1, 1, 0.6), 2)


static func _dschungel_blume(z: CanvasItem, p: Vector2) -> void:
	for k in 5:
		var w := TAU * k / 5.0
		_ellipse(z, p + Vector2(cos(w), sin(w)) * 6, Vector2(5, 3.5), Color(1.0, 0.35, 0.3))
	z.draw_circle(p, 3, Color(1, 0.85, 0.2))


static func _klettergeruest(z: CanvasItem, d: Rect2, zeit: float) -> void:
	var holz := Color(0.55, 0.36, 0.18)
	var links := d.position + Vector2(18, 96)
	var rechts := d.position + Vector2(96, 96)
	_ellipse(z, d.position + Vector2(58, 98), Vector2(46, 8), Color(0, 0, 0, 0.15))
	z.draw_line(links, links + Vector2(0, -78), holz, 6)
	z.draw_line(rechts, rechts + Vector2(0, -78), holz, 6)
	z.draw_line(links + Vector2(-4, -76), rechts + Vector2(4, -76), holz.darkened(0.15), 6)
	# Plattform
	z.draw_rect(Rect2(links + Vector2(-6, -44), Vector2(34, 7)), holz.lightened(0.15))
	# Schwingende Seile und ein Reifen
	var schwung := sin(zeit * 1.6) * 6.0
	z.draw_line(d.position + Vector2(50, 20), d.position + Vector2(50 + schwung, 74), Color(0.85, 0.75, 0.5), 2.5)
	z.draw_line(d.position + Vector2(74, 20), d.position + Vector2(74 - schwung * 0.7, 56), Color(0.85, 0.75, 0.5), 2.5)
	z.draw_arc(d.position + Vector2(74 - schwung * 0.7, 64), 8, 0, TAU, 14, Color(0.9, 0.3, 0.2), 3)
	_blatt(z, d.position + Vector2(20, 20), -0.4, 16, Color(0.2, 0.55, 0.2))
	_blatt(z, d.position + Vector2(96, 20), -2.6, 16, Color(0.25, 0.6, 0.22))


static func _bambus(z: CanvasItem, d: Rect2, zeit: float) -> void:
	_ellipse(z, d.position + Vector2(56, 98), Vector2(48, 9), Color(0, 0, 0, 0.15))
	for i in 7:
		var x := 12.0 + i * 15.0
		var hoehe := 70.0 + (i * 37 % 25)
		var wind := sin(zeit * 1.2 + i * 0.7) * 3.0
		var unten := d.position + Vector2(x, 98 - (i % 2) * 6)
		var oben := unten + Vector2(wind, -hoehe)
		var farbe := Color(0.45, 0.7, 0.28) if i % 2 == 0 else Color(0.38, 0.62, 0.24)
		z.draw_line(unten, oben, farbe, 5)
		for k in 4:
			var p := unten.lerp(oben, (k + 1) / 5.0)
			z.draw_line(p + Vector2(-3, 0), p + Vector2(3, 0), farbe.darkened(0.3), 2)
		_blatt(z, oben, -2.2, 14, Color(0.3, 0.6, 0.22))
		_blatt(z, oben + (unten - oben) * 0.3, -0.5, 12, Color(0.35, 0.65, 0.25))
