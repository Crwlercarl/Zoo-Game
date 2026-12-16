class_name Haeuser
## Kleintierhaus (Terrarien mit Insekten und kleinen Tieren) und Gewächshaus (Beete mit Blumen und seltenen Pflanzen).
## Beides sind Häuser zum Hineinschauen: drinnen, darum machen Regen und Nacht ihnen nichts aus.

const PLAETZE := 8 # Terrarien bzw. Beete pro Haus
const STUFEN_NAMEN := ["Häufig", "Selten", "Sehr selten", "Legendär"]
const STUFE_LEVEL := [1, 4, 6, 9] # ab diesem Zoo-Level kann man die Stufe kaufen

# ---------------------------------------------------------------- Kleintierhaus
const KLEINTIER_PREIS := [150, 400, 1000, 2500]
const KLEINTIER_WERT := [3, 6, 12, 25]
## "boden": Hintergrund im Terrarium (erde, wiese, wasser, wald, sand)
const KLEINTIERE := {
	"kaninchen": {"name": "Kaninchen", "stufe": 0, "boden": "wiese", "farbe": Color(0.75, 0.62, 0.5)},
	"meerschweinchen": {"name": "Meerschweinchen", "stufe": 0, "boden": "wiese", "farbe": Color(0.9, 0.6, 0.3)},
	"schmetterling": {"name": "Schmetterlinge", "stufe": 0, "boden": "wiese", "farbe": Color(0.95, 0.55, 0.15)},
	"ente": {"name": "Ente", "stufe": 0, "boden": "wasser", "farbe": Color(0.95, 0.95, 0.9)},
	"schildkroete": {"name": "Schildkröte", "stufe": 1, "boden": "sand", "farbe": Color(0.45, 0.55, 0.3)},
	"erdmaennchen": {"name": "Erdmännchen", "stufe": 1, "boden": "sand", "farbe": Color(0.85, 0.7, 0.48)},
	"papagei": {"name": "Papagei", "stufe": 1, "boden": "wald", "farbe": Color(0.2, 0.75, 0.3)},
	"stabheuschrecke": {"name": "Stabheuschrecke", "stufe": 1, "boden": "wald", "farbe": Color(0.5, 0.6, 0.25)},
	"vogelspinne": {"name": "Vogelspinne", "stufe": 2, "boden": "erde", "farbe": Color(0.25, 0.18, 0.15)},
	"chamaeleon": {"name": "Chamäleon", "stufe": 2, "boden": "wald", "farbe": Color(0.35, 0.8, 0.4)},
	"pfeilgiftfrosch": {"name": "Pfeilgiftfrosch", "stufe": 2, "boden": "wald", "farbe": Color(0.2, 0.5, 1.0)},
	"axolotl": {"name": "Axolotl", "stufe": 3, "boden": "wasser", "farbe": Color(1.0, 0.7, 0.78)},
	"goldkaefer": {"name": "Goldkäfer", "stufe": 3, "boden": "erde", "farbe": Color(1.0, 0.8, 0.2)},
}

# ---------------------------------------------------------------- Gewächshaus
const SAMEN_PREIS := [80, 250, 700, 2000]
const BLUETEN_WERT := [2, 5, 10, 25]
const WACHS_DAUER := [120.0, 240.0, 420.0, 700.0] # Sekunden, bis die Pflanze blüht
const PFLANZEN := {
	"sonnenblume": {"name": "Sonnenblume", "stufe": 0, "farbe": Color(1.0, 0.82, 0.1)},
	"tulpe": {"name": "Tulpen", "stufe": 0, "farbe": Color(0.95, 0.25, 0.3)},
	"lavendel": {"name": "Lavendel", "stufe": 0, "farbe": Color(0.6, 0.45, 0.9)},
	"rose": {"name": "Rosen", "stufe": 1, "farbe": Color(0.85, 0.1, 0.25)},
	"kaktus": {"name": "Blühender Kaktus", "stufe": 1, "farbe": Color(1.0, 0.45, 0.7)},
	"seerose": {"name": "Seerose", "stufe": 1, "farbe": Color(1.0, 0.75, 0.85)},
	"orchidee": {"name": "Orchidee", "stufe": 2, "farbe": Color(0.85, 0.4, 0.95)},
	"fliegenfalle": {"name": "Venusfliegenfalle", "stufe": 2, "farbe": Color(0.85, 0.2, 0.2)},
	"bonsai": {"name": "Bonsai", "stufe": 2, "farbe": Color(1.0, 0.75, 0.85)},
	"titanwurz": {"name": "Titanwurz", "stufe": 3, "farbe": Color(0.55, 0.1, 0.25)},
}


static func daten(haus: String) -> Dictionary:
	return KLEINTIERE if haus == "kleintierhaus" else PFLANZEN


static func name_von(haus: String, art: String) -> String:
	return daten(haus).get(art, {}).get("name", art)


static func stufe_von(haus: String, art: String) -> int:
	return int(daten(haus).get(art, {}).get("stufe", 0))


static func preis_von(haus: String, art: String) -> int:
	return (KLEINTIER_PREIS if haus == "kleintierhaus" else SAMEN_PREIS)[stufe_von(haus, art)]


static func wert_von(haus: String, art: String) -> int:
	return (KLEINTIER_WERT if haus == "kleintierhaus" else BLUETEN_WERT)[stufe_von(haus, art)]


## Wie viele Gäste lockt das Haus an? Im Gewächshaus zählen nur blühende Pflanzen.
static func punkte(stand: Dictionary) -> int:
	var summe := 0
	var arten := {}
	for platz in stand.get("plaetze", []):
		var art: String = platz["art"]
		if art == "" or (stand["art"] == "gewaechshaus" and float(platz.get("wachs", 0.0)) < 1.0):
			continue
		summe += wert_von(stand["art"], art)
		arten[art] = true
	return summe + arten.size() * 3


static func leere_plaetze() -> Array:
	var liste: Array = []
	for i in PLAETZE:
		liste.append({"art": "", "wachs": 0.0})
	return liste


# ---------------------------------------------------------------- Zeichnen

## Hintergrund eines Terrariums
static func zeichne_terrarium(c: CanvasItem, r: Rect2, art: String, zeit: float) -> void:
	var boden: String = KLEINTIERE.get(art, {}).get("boden", "erde") if art != "" else "leer"
	var oben := Color(0.75, 0.88, 0.95)
	var unten := Color(0.55, 0.42, 0.28)
	match boden:
		"wiese":
			oben = Color(0.7, 0.88, 0.98)
			unten = Color(0.45, 0.72, 0.35)
		"wasser":
			oben = Color(0.6, 0.82, 0.95)
			unten = Color(0.25, 0.55, 0.8)
		"wald":
			oben = Color(0.35, 0.55, 0.35)
			unten = Color(0.3, 0.22, 0.14)
		"sand":
			oben = Color(0.95, 0.88, 0.7)
			unten = Color(0.88, 0.75, 0.48)
		"leer":
			oben = Color(0.3, 0.33, 0.36)
			unten = Color(0.22, 0.24, 0.26)
	c.draw_rect(r, oben)
	c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.65), Vector2(r.size.x, r.size.y * 0.35)), unten)
	if boden == "wald":
		for i in 4:
			var x := r.position.x + r.size.x * (0.1 + i * 0.27)
			c.draw_line(Vector2(x, r.end.y), Vector2(x + 6, r.position.y + 8), Color(0.25, 0.45, 0.22), 3)
			for k in 3:
				c.draw_circle(Vector2(x + 2 + k * 2, r.position.y + 20 + k * 18), 7, Color(0.2, 0.5 + k * 0.05, 0.22))
	elif boden == "wasser":
		for i in 3:
			var y := r.position.y + r.size.y * 0.66 + i * 9
			c.draw_line(Vector2(r.position.x + 6, y + sin(zeit * 2 + i) * 2), Vector2(r.end.x - 6, y + cos(zeit * 2 + i) * 2), Color(1, 1, 1, 0.25), 1.5)
	elif boden == "wiese":
		for i in 8:
			var x := r.position.x + 6 + i * (r.size.x - 12) / 7.0
			c.draw_line(Vector2(x, r.position.y + r.size.y * 0.66), Vector2(x + 3, r.position.y + r.size.y * 0.56), Color(0.3, 0.6, 0.25), 2)
	elif boden == "sand":
		c.draw_circle(r.position + r.size * Vector2(0.8, 0.62), 12, Color(0.6, 0.55, 0.5))
	# Glasscheibe
	c.draw_line(r.position + Vector2(10, 8), r.position + Vector2(30, r.size.y * 0.5), Color(1, 1, 1, 0.25), 4)
	c.draw_rect(r, Color(0.2, 0.2, 0.22), false, 4.0)


## Ein kleines Tier. "m" = Fußpunkt, "s" = Größe (1 = etwa 40 Pixel hoch)
static func zeichne_kleintier(c: CanvasItem, art: String, m: Vector2, s: float, zeit: float) -> void:
	var d: Dictionary = KLEINTIERE.get(art, {})
	var f: Color = d.get("farbe", Color.WHITE)
	var auge := Color(0.08, 0.06, 0.06)
	var wipp := sin(zeit * 3.0) * 1.5 * s
	match art:
		"kaninchen":
			_oval(c, m + Vector2(0, -12) * s, Vector2(18, 12) * s, f)
			c.draw_circle(m + Vector2(14, -22) * s, 9 * s, f)
			for o in [Vector2(10, -30), Vector2(16, -31)]:
				_oval(c, m + (o + Vector2(0, -6)) * s, Vector2(3.5, 10) * s, f.darkened(0.05))
				_oval(c, m + (o + Vector2(0, -6)) * s, Vector2(1.6, 7) * s, Color(1, 0.75, 0.8))
			c.draw_circle(m + Vector2(-17, -14) * s, 5 * s, Color(1, 1, 1))
			c.draw_circle(m + Vector2(17, -24) * s, 1.8 * s, auge)
			c.draw_circle(m + Vector2(22, -21) * s, 1.6 * s, Color(1, 0.6, 0.7))
		"meerschweinchen":
			_oval(c, m + Vector2(0, -11) * s, Vector2(20, 11) * s, f)
			_oval(c, m + Vector2(-6, -14) * s, Vector2(9, 7) * s, Color(1, 1, 1))
			_oval(c, m + Vector2(8, -12) * s, Vector2(7, 6) * s, Color(0.35, 0.22, 0.12))
			c.draw_circle(m + Vector2(15, -14) * s, 2 * s, auge)
			c.draw_circle(m + Vector2(12, -21) * s, 3.5 * s, Color(1, 0.7, 0.7))
		"schmetterling":
			for k in 3:
				var p := m + Vector2(-18 + k * 18, -24 - k % 2 * 10) * s + Vector2(0, sin(zeit * 2 + k) * 4 * s)
				var schlag: float = absf(sin(zeit * 9.0 + k * 2.0))
				var fl: Color = [Color(0.95, 0.55, 0.15), Color(0.35, 0.6, 1.0), Color(1.0, 0.85, 0.25)][k]
				_oval(c, p + Vector2(-5, -3) * s, Vector2(6 * schlag + 1, 6) * s, fl)
				_oval(c, p + Vector2(5, -3) * s, Vector2(6 * schlag + 1, 6) * s, fl)
				_oval(c, p + Vector2(-4, 3) * s, Vector2(4 * schlag + 1, 4) * s, fl.darkened(0.2))
				_oval(c, p + Vector2(4, 3) * s, Vector2(4 * schlag + 1, 4) * s, fl.darkened(0.2))
				c.draw_line(p + Vector2(0, -6) * s, p + Vector2(0, 6) * s, Color(0.15, 0.12, 0.1), 2 * s)
		"ente":
			_oval(c, m + Vector2(0, -10 + wipp * 0.3) * s, Vector2(17, 9) * s, f)
			c.draw_circle(m + Vector2(12, -22 + wipp * 0.3) * s, 7 * s, Color(0.15, 0.5, 0.3))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(18, -23) * s, m + Vector2(27, -21) * s, m + Vector2(18, -19) * s]), Color(1, 0.65, 0.1))
			c.draw_circle(m + Vector2(14, -24) * s, 1.5 * s, auge)
			_oval(c, m + Vector2(-4, -12) * s, Vector2(9, 5) * s, f.darkened(0.1))
		"schildkroete":
			_oval(c, m + Vector2(-12, -3) * s, Vector2(4, 3) * s, Color(0.55, 0.6, 0.35))
			_oval(c, m + Vector2(12, -3) * s, Vector2(4, 3) * s, Color(0.55, 0.6, 0.35))
			c.draw_circle(m + Vector2(20 + sin(zeit) * 1.5, -8) * s, 5 * s, Color(0.6, 0.65, 0.38))
			c.draw_circle(m + Vector2(22 + sin(zeit) * 1.5, -9) * s, 1.3 * s, auge)
			var panzer := PackedVector2Array()
			for i in 13:
				var w := PI + PI * i / 12.0
				panzer.append(m + Vector2(cos(w) * 17, sin(w) * 14 - 4) * s)
			c.draw_colored_polygon(panzer, f)
			for x in [-8, 0, 8]:
				c.draw_circle(m + Vector2(x, -10) * s, 3.5 * s, f.darkened(0.25))
		"erdmaennchen":
			for k in 2:
				var p := m + Vector2(-10 + k * 20, 0) * s
				_oval(c, p + Vector2(0, -16) * s, Vector2(6, 15) * s, f)
				_oval(c, p + Vector2(0, -12) * s, Vector2(4, 9) * s, f.lightened(0.25))
				c.draw_circle(p + Vector2(0, -33) * s, 6 * s, f)
				_oval(c, p + Vector2(-2, -33) * s, Vector2(2, 2.4) * s, Color(0.25, 0.18, 0.12))
				_oval(c, p + Vector2(3, -33) * s, Vector2(2, 2.4) * s, Color(0.25, 0.18, 0.12))
				c.draw_circle(p + Vector2(1, -29) * s, 1.5 * s, auge)
		"papagei":
			c.draw_line(m + Vector2(-22, -14) * s, m + Vector2(22, -14) * s, Color(0.45, 0.3, 0.15), 4 * s)
			_oval(c, m + Vector2(0, -28) * s, Vector2(9, 14) * s, f)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-4, -16) * s, m + Vector2(4, -16) * s, m + Vector2(0, 4) * s]), Color(0.95, 0.2, 0.15))
			c.draw_circle(m + Vector2(2, -42) * s, 7 * s, Color(0.95, 0.85, 0.2))
			c.draw_circle(m + Vector2(4, -43) * s, 1.6 * s, auge)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(8, -42) * s, m + Vector2(13, -38) * s, m + Vector2(7, -37) * s]), Color(0.2, 0.2, 0.2))
			_oval(c, m + Vector2(-4, -26) * s, Vector2(5, 10) * s, Color(0.2, 0.4, 0.95))
		"stabheuschrecke":
			var a := m + Vector2(-20, -26) * s
			var b := m + Vector2(18, -20) * s
			c.draw_line(a, b, f, 3.5 * s)
			for k in 3:
				var p := a.lerp(b, 0.35 + k * 0.15)
				c.draw_line(p, p + Vector2(-6, 12) * s, f.darkened(0.2), 1.5 * s)
				c.draw_line(p, p + Vector2(6, -10) * s, f.darkened(0.2), 1.5 * s)
			c.draw_line(b, b + Vector2(10, -8) * s, f.darkened(0.3), 1 * s)
		"vogelspinne":
			for k in 4:
				for seite in [-1.0, 1.0]:
					var wurzel := m + Vector2(seite * 4, -10) * s
					var knie := wurzel + Vector2(seite * (10 + k * 2), -10 + k * 4) * s
					c.draw_line(wurzel, knie, f.lightened(0.1), 3 * s)
					c.draw_line(knie, knie + Vector2(seite * 6, 12 - k * 2) * s, f.lightened(0.1), 2.5 * s)
			_oval(c, m + Vector2(-8, -10) * s, Vector2(10, 8) * s, f)
			c.draw_circle(m + Vector2(6, -11) * s, 6 * s, f.lightened(0.15))
			for k in 2:
				c.draw_circle(m + Vector2(9 + k * 2, -13) * s, 1 * s, Color(0.9, 0.9, 0.9))
			_oval(c, m + Vector2(-10, -14) * s, Vector2(4, 2) * s, Color(0.9, 0.5, 0.2, 0.7))
		"chamaeleon":
			var farbe := f.lerp(Color(0.95, 0.6, 0.2), 0.5 + 0.5 * sin(zeit * 0.7))
			c.draw_line(m + Vector2(-24, -6) * s, m + Vector2(24, -6) * s, Color(0.45, 0.3, 0.15), 4 * s)
			_oval(c, m + Vector2(0, -14) * s, Vector2(14, 8) * s, farbe)
			c.draw_arc(m + Vector2(-16, -10) * s, 6 * s, -PI * 0.5, PI, 10, farbe, 3 * s)
			c.draw_circle(m + Vector2(14, -16) * s, 6 * s, farbe)
			c.draw_circle(m + Vector2(15, -17) * s, 3 * s, farbe.lightened(0.3))
			c.draw_circle(m + Vector2(16, -17) * s, 1.4 * s, auge)
			for x in [-6, 6]:
				c.draw_line(m + Vector2(x, -10) * s, m + Vector2(x, -6) * s, farbe.darkened(0.2), 2 * s)
		"pfeilgiftfrosch":
			_oval(c, m + Vector2(0, -8) * s, Vector2(13, 8) * s, f)
			for p in [Vector2(-5, -9), Vector2(4, -6), Vector2(1, -12)]:
				c.draw_circle(m + p * s, 2 * s, Color(0.05, 0.05, 0.1))
			for x in [-5, 5]:
				c.draw_circle(m + Vector2(x, -15) * s, 3.2 * s, f.lightened(0.1))
				c.draw_circle(m + Vector2(x, -15.5) * s, 1.5 * s, auge)
			for x in [-13, 13]:
				c.draw_line(m + Vector2(x * 0.7, -4) * s, m + Vector2(x, 0) * s, f.darkened(0.15), 2.5 * s)
		"axolotl":
			var schwimm := sin(zeit * 1.5) * 3 * s
			var p := m + Vector2(0, -22) * s + Vector2(schwimm, 0)
			_oval(c, p, Vector2(16, 6) * s, f)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -2) * s, p + Vector2(-28, -6) * s, p + Vector2(-28, 4) * s]), f.lightened(0.15))
			c.draw_circle(p + Vector2(14, -1) * s, 7 * s, f)
			for k in 3:
				c.draw_line(p + Vector2(12, -5) * s, p + Vector2(10 - k * 2, -13 + k * 2) * s, Color(0.95, 0.3, 0.45), 2 * s)
				c.draw_line(p + Vector2(12, 3) * s, p + Vector2(10 - k * 2, 11 - k * 2) * s, Color(0.95, 0.3, 0.45), 2 * s)
			c.draw_circle(p + Vector2(17, -2) * s, 1.4 * s, auge)
			c.draw_arc(p + Vector2(18, 1) * s, 2.5 * s, 0.2, PI - 0.2, 6, auge, 1 * s)
		"goldkaefer":
			var glanz := 0.5 + 0.5 * sin(zeit * 2.0)
			for k in 3:
				for seite in [-1.0, 1.0]:
					c.draw_line(m + Vector2(seite * 6, -8 + k * 3) * s, m + Vector2(seite * 15, -4 + k * 4) * s, Color(0.25, 0.2, 0.1), 1.5 * s)
			_oval(c, m + Vector2(0, -10) * s, Vector2(10, 12) * s, f)
			c.draw_line(m + Vector2(0, -20) * s, m + Vector2(0, 1) * s, f.darkened(0.3), 1.5 * s)
			c.draw_circle(m + Vector2(0, -23) * s, 5 * s, Color(0.3, 0.25, 0.1))
			_oval(c, m + Vector2(-4, -14) * s, Vector2(2.5, 5) * s, Color(1, 1, 0.9, 0.5 + 0.4 * glanz))


## Ein Beet mit Pflanze. "wachs" 0 bis 1: erst Keimling, dann Knospe, bei 1 blüht sie.
static func zeichne_pflanze(c: CanvasItem, art: String, m: Vector2, s: float, wachs: float, zeit: float) -> void:
	var d: Dictionary = PFLANZEN.get(art, {})
	var f: Color = d.get("farbe", Color.WHITE)
	var gruen := Color(0.25, 0.58, 0.25)
	var wind := sin(zeit * 1.3 + m.x * 0.05) * 1.5 * s
	if wachs < 1.0:
		# Wächst noch: Stängel wird länger, oben eine Knospe
		var h := (6.0 + 30.0 * wachs) * s
		c.draw_line(m, m + Vector2(wind, -h), gruen, 3 * s)
		c.draw_circle(m + Vector2(wind - 5 * s, -h * 0.5), 4 * s, gruen.lightened(0.1))
		c.draw_circle(m + Vector2(wind + 5 * s, -h * 0.4), 4 * s, gruen.lightened(0.1))
		if wachs > 0.5:
			_oval(c, m + Vector2(wind, -h - 3 * s), Vector2(3.5, 5) * s, f.darkened(0.3).lerp(gruen, 0.4))
		return
	match art:
		"sonnenblume":
			c.draw_line(m, m + Vector2(wind, -44 * s), gruen, 4 * s)
			_oval(c, m + Vector2(-7, -20) * s, Vector2(7, 3.5) * s, gruen)
			var k := m + Vector2(wind, -46 * s)
			for i in 12:
				var w := TAU * i / 12.0
				_oval(c, k + Vector2(cos(w), sin(w)) * 10 * s, Vector2(5, 5) * s, f)
			c.draw_circle(k, 8 * s, Color(0.4, 0.25, 0.1))
		"tulpe":
			for i in 3:
				var p := m + Vector2(-12 + i * 12, 0) * s
				var top := p + Vector2(wind, -(28 + i % 2 * 8) * s)
				c.draw_line(p, top, gruen, 2.5 * s)
				var farbe: Color = [f, Color(1, 0.85, 0.2), Color(1, 0.5, 0.7)][i]
				c.draw_colored_polygon(PackedVector2Array([top + Vector2(-6, 0) * s, top + Vector2(-6, -9) * s, top + Vector2(-2, -6) * s,
					top + Vector2(0, -11) * s, top + Vector2(2, -6) * s, top + Vector2(6, -9) * s, top + Vector2(6, 0) * s, top + Vector2(0, 4) * s]), farbe)
		"lavendel":
			for i in 5:
				var p := m + Vector2(-14 + i * 7, 0) * s
				var top := p + Vector2(wind + (i - 2) * 2 * s, -30 * s)
				c.draw_line(p, top, Color(0.45, 0.6, 0.45), 2 * s)
				for k in 5:
					c.draw_circle(top.lerp(p, k * 0.08), 2.6 * s, f.lightened(k * 0.04))
		"rose":
			c.draw_circle(m + Vector2(0, -14) * s, 14 * s, gruen.darkened(0.15))
			for p in [Vector2(-7, -20), Vector2(6, -24), Vector2(2, -12), Vector2(-9, -9), Vector2(9, -11)]:
				c.draw_circle(m + p * s, 5 * s, f)
				c.draw_arc(m + p * s, 2.5 * s, 0, TAU * 0.8, 8, f.darkened(0.3), 1.2 * s)
		"kaktus":
			c.draw_rect(Rect2(m + Vector2(-12, -6) * s, Vector2(24, 8) * s), Color(0.75, 0.42, 0.25))
			_oval(c, m + Vector2(0, -26) * s, Vector2(8, 20) * s, Color(0.3, 0.6, 0.35))
			_oval(c, m + Vector2(-12, -26) * s, Vector2(4, 9) * s, Color(0.3, 0.6, 0.35))
			_oval(c, m + Vector2(12, -30) * s, Vector2(4, 9) * s, Color(0.3, 0.6, 0.35))
			for i in 6:
				var w := TAU * i / 6.0 + zeit * 0.2
				_oval(c, m + Vector2(0, -47) * s + Vector2(cos(w), sin(w) * 0.6) * 5 * s, Vector2(4, 3) * s, f)
			c.draw_circle(m + Vector2(0, -47) * s, 2.5 * s, Color(1, 0.9, 0.3))
		"seerose":
			_oval(c, m + Vector2(0, -6) * s, Vector2(26, 9) * s, Color(0.25, 0.5, 0.75))
			_oval(c, m + Vector2(-10, -6) * s, Vector2(11, 5) * s, gruen)
			_oval(c, m + Vector2(12, -4) * s, Vector2(9, 4) * s, gruen)
			for i in 8:
				var w := TAU * i / 8.0
				_oval(c, m + Vector2(2, -12) * s + Vector2(cos(w) * 6, sin(w) * 3 - 2) * s, Vector2(4, 6) * s, f if i % 2 == 0 else Color(1, 1, 1))
			c.draw_circle(m + Vector2(2, -14) * s, 3 * s, Color(1, 0.85, 0.3))
		"orchidee":
			c.draw_arc(m + Vector2(10, -20) * s, 20 * s, PI, PI * 1.6, 10, gruen, 2.5 * s)
			_oval(c, m + Vector2(-8, -4) * s, Vector2(10, 4) * s, gruen)
			for k in 3:
				var p := m + Vector2(-4 + k * 9, -34 + k * 6) * s
				for i in 5:
					var w := TAU * i / 5.0
					_oval(c, p + Vector2(cos(w), sin(w)) * 6 * s, Vector2(5, 4) * s, f.lightened(0.1 * (i % 2)))
				c.draw_circle(p, 3 * s, Color(1, 0.9, 0.4))
		"fliegenfalle":
			for k in 3:
				var w := -PI * 0.5 + (k - 1) * 0.6
				var top := m + Vector2(cos(w), sin(w)) * 26 * s
				c.draw_line(m, top, gruen, 2.5 * s)
				var auf := 0.4 + 0.3 * sin(zeit * 1.2 + k)
				c.draw_arc(top, 7 * s, PI + auf, TAU - auf, 8, gruen.lightened(0.1), 4 * s)
				c.draw_arc(top, 7 * s, auf, PI - auf, 8, f, 4 * s)
		"bonsai":
			c.draw_rect(Rect2(m + Vector2(-16, -8) * s, Vector2(32, 8) * s), Color(0.3, 0.32, 0.4))
			c.draw_line(m + Vector2(0, -8) * s, m + Vector2(-6, -22) * s, Color(0.45, 0.3, 0.18), 4 * s)
			c.draw_line(m + Vector2(-6, -22) * s, m + Vector2(6, -32) * s, Color(0.45, 0.3, 0.18), 3 * s)
			for p in [Vector2(-12, -26), Vector2(4, -36), Vector2(12, -28), Vector2(-4, -38)]:
				c.draw_circle(m + p * s, 7 * s, f)
				c.draw_circle(m + (p + Vector2(-2, -2)) * s, 3 * s, f.lightened(0.3))
		"titanwurz":
			# Riesige, seltene Blume mit hohem Kolben
			var ring := PackedVector2Array()
			for i in 17:
				var w := PI * i / 16.0
				ring.append(m + Vector2(-cos(w) * 22, -sin(w) * 8 - 18 - absf(sin(w * 4.0)) * 6) * s)
			ring.append(m + Vector2(12, -4) * s)
			ring.append(m + Vector2(-12, -4) * s)
			c.draw_colored_polygon(ring, f)
			_oval(c, m + Vector2(0, -44) * s, Vector2(5, 28) * s, Color(0.85, 0.7, 0.35))
			for i in 3:
				var t := fmod(zeit * 0.5 + i / 3.0, 1.0)
				c.draw_circle(m + Vector2(sin(i * 2.0 + zeit) * 10, -60 - t * 30) * s, (2 + t * 3) * s, Color(0.6, 0.75, 0.3, 0.35 * (1.0 - t)))


static func _oval(c: CanvasItem, m: Vector2, r: Vector2, farbe: Color) -> void:
	var punkte := PackedVector2Array()
	for i in 16:
		var w := TAU * i / 16.0
		punkte.append(m + Vector2(cos(w) * r.x, sin(w) * r.y))
	c.draw_colored_polygon(punkte, farbe)
