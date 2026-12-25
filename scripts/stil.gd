class_name Stil
extends RefCounted
## Das Aussehen der Oberfläche an einem Ort: Farben, Knöpfe, Fenster, Karten und Schilder.

const PAPIER := Color(0.992, 0.957, 0.875)
const KARTE := Color(1.0, 0.988, 0.945)
const KARTE_RAND := Color(0.86, 0.76, 0.58)
const HOLZ := Color(0.545, 0.337, 0.192)
const HOLZ_HELL := Color(0.71, 0.475, 0.275)
const HOLZ_DUNKEL := Color(0.33, 0.19, 0.1)
const TINTE := Color(0.27, 0.17, 0.09)
const TINTE_HELL := Color(0.5, 0.39, 0.28)
const GRUEN := Color(0.37, 0.69, 0.25)
const ORANGE := Color(0.96, 0.6, 0.16)
const ROT := Color(0.9, 0.33, 0.26)
const BLAU := Color(0.24, 0.59, 0.87)
const GOLD := Color(1.0, 0.78, 0.2)

## Jeder Menüpunkt hat ein Symbol und eine Farbe. Das Fenster dahinter trägt dieselbe Farbe.
const MENUE := {
	"Ansehen": ["auge", Color(0.25, 0.65, 0.9)],
	"Bauen": ["hammer", Color(0.96, 0.6, 0.18)],
	"Karten": ["karte", Color(0.16, 0.68, 0.62)],
	"Expedition": ["kompass", Color(0.87, 0.34, 0.27)],
	"Kiste": ["kiste", Color(0.63, 0.43, 0.26)],
	"Markt": ["markt", Color(0.56, 0.38, 0.83)],
	"Aufträge": ["auftrag", Color(0.28, 0.5, 0.87)],
	"Album": ["album", Color(0.9, 0.42, 0.63)],
	"Skills": ["skill", Color(0.2, 0.62, 0.45)],
	"Zoo": ["zoo", Color(0.93, 0.68, 0.14)],
	"?": ["frage", Color(0.47, 0.55, 0.64)],
}
const FENSTER := {
	"Expedition: Tiere fangen": "Expedition", "Wähle dein Reittier": "Expedition", "Ein wildes Tier!": "Expedition",
	"Deine Karten": "Karten", "Skillbaum": "Skills", "Markt": "Markt", "Aufträge": "Aufträge",
	"Transportkiste": "Kiste", "Tier-Album": "Album", "Dein Zoo": "Zoo", "So spielst du": "?",
}


## Ein Stil aus mehreren Lagen, z.B. Unterkante + Fläche + Glanz.
class Lagen extends StyleBox:
	var lagen: Array = [] # [StyleBox, links, oben, rechts, unten]; "unten" < 0 = Anteil der Höhe

	func _draw(ci: RID, rect: Rect2) -> void:
		for l in lagen:
			var unten: float = l[4] if l[4] >= 0.0 else -l[4] * rect.size.y
			var r := Rect2(rect.position + Vector2(l[1], l[2]), rect.size - Vector2(l[1] + l[3], l[2] + unten))
			if r.size.x > 0.0 and r.size.y > 0.0:
				l[0].draw(ci, r)


static func flaeche(farbe: Color, radius := 12, rand := Color.TRANSPARENT, breite := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farbe
	s.set_corner_radius_all(radius)
	s.border_color = rand
	s.set_border_width_all(breite)
	return s


## Plastischer Knopf: dunkle Unterkante, Fläche und Glanz oben.
static func knopf(farbe: Color, gedrueckt := false, radius := 15, rand := Color.TRANSPARENT) -> StyleBox:
	var s := Lagen.new()
	var dunkel := Color.from_hsv(farbe.h, minf(1.0, farbe.s * 1.12), farbe.v * 0.66)
	var kante := flaeche(dunkel, radius)
	kante.shadow_color = Color(0.2, 0.1, 0.02, 0.28)
	kante.shadow_size = 3
	kante.shadow_offset = Vector2(0, 2)
	var oben := 3.0 if gedrueckt else 0.0
	var lippe := 2.0 if gedrueckt else 5.0
	s.lagen.append([kante, 0.0, oben, 0.0, 0.0])
	var bild := flaeche(farbe, radius, farbe.lightened(0.28) if rand.a == 0.0 else rand, 2 if rand.a == 0.0 else 4)
	s.lagen.append([bild, 0.0, oben, 0.0, lippe])
	if rand.a == 0.0:
		var glanz := flaeche(Color(1, 1, 1, 0.15), radius - 4)
		glanz.corner_radius_bottom_left = 6
		glanz.corner_radius_bottom_right = 6
		s.lagen.append([glanz, 4.0, oben + 4.0, 4.0, -0.54])
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 7 + oben
	s.content_margin_bottom = 7 + lippe
	return s


## Fenster: helles Papier in einem Holzrahmen.
static func fenster(abstand := 20) -> StyleBox:
	var s := Lagen.new()
	var rahmen := flaeche(HOLZ, 22, HOLZ_DUNKEL, 2)
	rahmen.shadow_color = Color(0.1, 0.05, 0.0, 0.4)
	rahmen.shadow_size = 14
	rahmen.shadow_offset = Vector2(0, 6)
	s.lagen.append([rahmen, 0.0, 0.0, 0.0, 0.0])
	var licht := flaeche(Color.TRANSPARENT, 20, HOLZ_HELL, 2)
	licht.draw_center = false
	s.lagen.append([licht, 2.0, 2.0, 2.0, 2.0])
	s.lagen.append([flaeche(PAPIER, 16, HOLZ_DUNKEL, 2), 7.0, 7.0, 7.0, 7.0])
	s.set_content_margin_all(abstand)
	return s


## Farbige Titelleiste oben im Fenster (reicht bis an den Holzrahmen).
static func titel(farbe: Color) -> StyleBox:
	var s := Lagen.new()
	var a := 11.0 # Fensterabstand (20) minus Rahmen (9)
	for l in [[farbe.darkened(0.3), 0.0], [farbe, 4.0]]:
		var f := flaeche(l[0], 0)
		f.corner_radius_top_left = 14
		f.corner_radius_top_right = 14
		s.lagen.append([f, -a, -a, -a, l[1]])
	var glanz := flaeche(Color(1, 1, 1, 0.13), 10)
	s.lagen.append([glanz, -a + 5.0, -a + 4.0, -a + 5.0, -0.55])
	s.content_margin_left = 2
	s.content_margin_right = 2
	s.content_margin_top = 0
	s.content_margin_bottom = 13
	return s


## Helle Karte für Listen und Abschnitte.
static func karte(farbe := KARTE, rand := KARTE_RAND, abstand := 10) -> StyleBoxFlat:
	var s := flaeche(farbe, 14, rand, 2)
	s.border_width_bottom = 4
	s.set_content_margin_all(abstand)
	return s


## Holzbrett für die untere Leiste.
static func brett() -> StyleBox:
	var s := Lagen.new()
	var b := flaeche(HOLZ, 0, HOLZ_DUNKEL, 0)
	b.shadow_color = Color(0.1, 0.05, 0.0, 0.35)
	b.shadow_size = 8
	s.lagen.append([b, 0.0, 0.0, 0.0, 0.0])
	var oben := StyleBoxFlat.new()
	oben.bg_color = Color.TRANSPARENT
	oben.border_color = HOLZ_DUNKEL
	oben.border_width_top = 3
	s.lagen.append([oben, 0.0, 0.0, 0.0, 0.0])
	var hell := StyleBoxFlat.new()
	hell.bg_color = Color.TRANSPARENT
	hell.border_color = HOLZ_HELL
	hell.border_width_top = 3
	s.lagen.append([hell, 0.0, 3.0, 0.0, 0.0])
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 12
	s.content_margin_bottom = 7
	return s


## Dunkles Schild für die Anzeigen über der Spielwelt.
static func schild(links := 12) -> StyleBoxFlat:
	var s := flaeche(Color(0.24, 0.14, 0.07, 0.84), 19, Color(0.86, 0.66, 0.42, 0.9), 2)
	s.content_margin_left = links
	s.content_margin_right = 14
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


## Fast alle Texte stehen auf hellem Papier. Helle Farben werden hier zu gut lesbarer Tinte.
static func tinte(c: Color) -> Color:
	if c.s < 0.2:
		return TINTE if c.v > 0.88 else TINTE_HELL
	if c.v < 0.6:
		return c
	var h := c.h
	if h > 0.09 and h < 0.19:
		return Color(0.72, 0.42, 0.02) # Gelb wäre auf Papier unlesbar
	return Color.from_hsv(h, clampf(c.s * 0.7 + 0.42, 0.0, 0.92), 0.56 if h > 0.19 and h < 0.45 else 0.74)


static func knopf_farbe(b: Button, farbe: Color) -> void:
	b.add_theme_stylebox_override("normal", knopf(farbe))
	b.add_theme_stylebox_override("hover", knopf(farbe))
	b.add_theme_stylebox_override("pressed", knopf(farbe.darkened(0.12), true))


## Helle Kachel mit Bild (Baumenü, Gestalten, Laden). Ausgewählt: goldener Rahmen.
static func kachel(b: Button) -> void:
	b.add_theme_stylebox_override("normal", knopf(Color(1.0, 0.975, 0.9)))
	b.add_theme_stylebox_override("hover", knopf(Color(1.0, 0.975, 0.9)))
	var an := knopf(Color(1.0, 0.93, 0.68), true, 15, Color(0.96, 0.6, 0.12))
	b.add_theme_stylebox_override("pressed", an)
	b.add_theme_stylebox_override("hover_pressed", an)
	b.add_theme_stylebox_override("disabled", knopf(Color(0.86, 0.81, 0.73)))
	b.add_theme_color_override("font_disabled_color", TINTE_HELL)
	for n in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(n, TINTE)
	b.add_theme_constant_override("outline_size", 0)


## Reiter: hell, der offene ist orange.
static func reiter(b: Button) -> void:
	b.add_theme_stylebox_override("normal", knopf(Color(0.93, 0.85, 0.7)))
	b.add_theme_stylebox_override("hover", knopf(Color(0.93, 0.85, 0.7)))
	b.add_theme_stylebox_override("disabled", knopf(Color(0.88, 0.83, 0.75)))
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.5, 0.39))
	for n in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(n, TINTE)
	b.add_theme_constant_override("outline_size", 0)


static func balken_fuellung(farbe: Color) -> StyleBox:
	var s := Lagen.new()
	s.lagen.append([flaeche(farbe, 8), 2.0, 2.0, 2.0, 2.0])
	s.lagen.append([flaeche(Color(1, 1, 1, 0.3), 5), 5.0, 4.0, 5.0, -0.6])
	return s


## Die runde Schrift für das ganze Spiel (auch für gemalte Texte in der Welt).
## Zeichen, die sie nicht hat (Häkchen, Herz), kommen aus der alten Schrift.
static func schrift_laden() -> void:
	var schrift: FontVariation = load("res://fonts/schrift.tres")
	if schrift and ThemeDB.fallback_font != schrift:
		schrift.fallbacks = [ThemeDB.fallback_font]
		ThemeDB.fallback_font = schrift


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 22
	t.set_color("font_color", "Label", TINTE)
	t.set_stylebox("panel", "PanelContainer", fenster())
	for art in ["Button", "CheckButton"]:
		t.set_stylebox("focus", art, StyleBoxEmpty.new())
	t.set_stylebox("normal", "Button", knopf(GRUEN))
	t.set_stylebox("hover", "Button", knopf(GRUEN))
	t.set_stylebox("pressed", "Button", knopf(ORANGE, true))
	t.set_stylebox("hover_pressed", "Button", knopf(ORANGE, true))
	t.set_stylebox("disabled", "Button", knopf(Color(0.68, 0.61, 0.52)))
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(n, "Button", Color.WHITE)
		t.set_color(n, "CheckButton", TINTE)
	t.set_color("font_disabled_color", "Button", Color(0.95, 0.91, 0.84))
	t.set_color("font_outline_color", "Button", Color(0.2, 0.12, 0.05, 0.55))
	t.set_constant("outline_size", "Button", 5)
	# Schalter
	t.set_constant("outline_size", "CheckButton", 0)
	t.set_constant("h_separation", "CheckButton", 10)
	for z in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(z, "CheckButton", karte(KARTE, KARTE_RAND, 9))
	for z in [["checked", "schalter_an"], ["unchecked", "schalter_aus"], ["checked_disabled", "schalter_an"], ["unchecked_disabled", "schalter_aus"]]:
		t.set_icon(z[0], "CheckButton", load("res://symbole/%s.svg" % z[1]))
	# Balken
	t.set_stylebox("background", "ProgressBar", flaeche(Color(0.84, 0.75, 0.6), 10, Color(0.6, 0.45, 0.3), 2))
	t.set_stylebox("fill", "ProgressBar", balken_fuellung(BLAU))
	# Rollbalken
	for art in ["VScrollBar", "HScrollBar"]:
		var bahn := flaeche(Color(0.86, 0.77, 0.62), 6)
		bahn.set_content_margin_all(5)
		t.set_stylebox("scroll", art, bahn)
		for z in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(z, art, flaeche(HOLZ_HELL, 6))
	return t
