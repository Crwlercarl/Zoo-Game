class_name Symbole
extends RefCounted
## Kleine gemalte Symbole für die Knöpfe der unteren Leiste (etwa 30 Pixel groß).


static func zeichne(z: CanvasItem, symbol: String, m: Vector2, g: float, farbe: Color) -> void:
	var dunkel := Color(0, 0, 0, 0.25)
	match symbol:
		"auge":
			var auge := PackedVector2Array()
			for i in 17:
				var w := TAU * i / 16.0
				auge.append(m + Vector2(cos(w) * 15, sin(w) * 8 * (1.0 if sin(w) > 0 else 1.0)) * g)
			z.draw_colored_polygon(auge, farbe)
			z.draw_circle(m, 6 * g, Color(0.25, 0.55, 0.85))
			z.draw_circle(m, 3 * g, Color(0.08, 0.08, 0.1))
			z.draw_circle(m + Vector2(-2, -2) * g, 1.3 * g, Color.WHITE)
		"hammer":
			z.draw_set_transform(m, -0.6, Vector2(g, g))
			z.draw_rect(Rect2(Vector2(-2.5, -6), Vector2(5, 22)), Color(0.75, 0.5, 0.25))
			z.draw_rect(Rect2(Vector2(-11, -14), Vector2(22, 9)), farbe)
			z.draw_rect(Rect2(Vector2(-11, -8), Vector2(22, 3)), dunkel)
			z.draw_set_transform(Vector2.ZERO)
		"karte":
			var o := m + Vector2(-15, -11) * g
			var teile := [0.0, 10.0, 20.0]
			for i in 3:
				var x: float = teile[i]
				var f := farbe if i != 1 else farbe.darkened(0.15)
				z.draw_colored_polygon(PackedVector2Array([o + Vector2(x, (2 if i == 1 else 0)) * g, o + Vector2(x + 10, (0 if i == 1 else 2)) * g,
					o + Vector2(x + 10, (22 if i == 1 else 24)) * g, o + Vector2(x, (24 if i == 1 else 22)) * g]), f)
			z.draw_line(o + Vector2(4, 16) * g, o + Vector2(14, 8) * g, Color(0.9, 0.3, 0.2), 2)
			z.draw_line(o + Vector2(14, 8) * g, o + Vector2(24, 14) * g, Color(0.9, 0.3, 0.2), 2)
			z.draw_circle(o + Vector2(24, 14) * g, 3 * g, Color(0.9, 0.3, 0.2))
		"zoo":
			# Münzstapel und Namensschild
			for i in 3:
				var c := m + Vector2(-6, 8 - i * 5) * g
				z.draw_rect(Rect2(c - Vector2(9, 2.5) * g, Vector2(18, 5) * g), Color(0.95, 0.75, 0.2))
				z.draw_rect(Rect2(c - Vector2(9, 2.5) * g, Vector2(18, 5) * g), Color(0.7, 0.5, 0.1), false, 1.0)
			z.draw_circle(m + Vector2(8, -2) * g, 9 * g, Color(0.98, 0.82, 0.25))
			z.draw_arc(m + Vector2(8, -2) * g, 9 * g, 0, TAU, 16, Color(0.7, 0.5, 0.1), 1.5)
			z.draw_string(ThemeDB.fallback_font, m + Vector2(2, 3) * g, "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * g), Color(0.55, 0.38, 0.05))
		"kompass":
			z.draw_circle(m, 14 * g, farbe)
			z.draw_arc(m, 14 * g, 0, TAU, 24, dunkel, 2)
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -11) * g, m + Vector2(4, 0) * g, m + Vector2(-4, 0) * g]), Color(0.9, 0.25, 0.2))
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(0, 11) * g, m + Vector2(4, 0) * g, m + Vector2(-4, 0) * g]), Color(0.35, 0.35, 0.4))
			z.draw_circle(m, 2 * g, Color(0.2, 0.2, 0.2))
		"kiste":
			var r := Rect2(m + Vector2(-15, -11) * g, Vector2(30, 23) * g)
			z.draw_rect(r, Color(0.78, 0.52, 0.26))
			z.draw_rect(r, Color(0.45, 0.28, 0.12), false, 2.5)
			z.draw_line(r.position + Vector2(0, r.size.y / 2), r.end - Vector2(0, r.size.y / 2), Color(0.45, 0.28, 0.12), 2)
			z.draw_line(r.position + Vector2(3, 3) * g, r.end - Vector2(3, 3) * g, Color(0.55, 0.36, 0.16), 2.5)
			z.draw_circle(m + Vector2(0, -3) * g, 3 * g, farbe)
			z.draw_circle(m + Vector2(-4, -6) * g, 1.6 * g, farbe)
			z.draw_circle(m + Vector2(4, -6) * g, 1.6 * g, farbe)
		"markt":
			# Einkaufswagen
			z.draw_line(m + Vector2(-16, -10) * g, m + Vector2(-11, -10) * g, farbe, 3)
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(-11, -8) * g, m + Vector2(15, -8) * g, m + Vector2(11, 4) * g, m + Vector2(-7, 4) * g]), farbe)
			z.draw_line(m + Vector2(-7, 4) * g, m + Vector2(-5, 8) * g, farbe, 2.5)
			z.draw_line(m + Vector2(-5, 8) * g, m + Vector2(12, 8) * g, farbe, 2.5)
			z.draw_circle(m + Vector2(-3, 12) * g, 2.8 * g, farbe)
			z.draw_circle(m + Vector2(10, 12) * g, 2.8 * g, farbe)
			z.draw_circle(m + Vector2(2, -12) * g, 4.5 * g, Color(1.0, 0.82, 0.25))
		"auftrag":
			var r := Rect2(m + Vector2(-11, -13) * g, Vector2(22, 27) * g)
			z.draw_rect(r, farbe)
			z.draw_rect(Rect2(m + Vector2(-5, -16) * g, Vector2(10, 6) * g), Color(0.6, 0.6, 0.65))
			for i in 3:
				var y := (-4 + i * 7) * g
				z.draw_line(m + Vector2(-7, y), m + Vector2(-4, y + 3 * g), Color(0.2, 0.65, 0.3), 2)
				z.draw_line(m + Vector2(-4, y + 3 * g), m + Vector2(-1, y - 2 * g), Color(0.2, 0.65, 0.3), 2)
				z.draw_line(m + Vector2(2, y), m + Vector2(8, y), dunkel, 2)
		"album":
			z.draw_rect(Rect2(m + Vector2(-14, -12) * g, Vector2(28, 24) * g), Color(0.75, 0.3, 0.25))
			z.draw_rect(Rect2(m + Vector2(-12, -10) * g, Vector2(11, 20) * g), farbe)
			z.draw_rect(Rect2(m + Vector2(1, -10) * g, Vector2(11, 20) * g), farbe)
			z.draw_circle(m + Vector2(-6.5, -2) * g, 3.5 * g, Color(0.95, 0.65, 0.25))
			z.draw_circle(m + Vector2(6.5, 2) * g, 3.5 * g, Color(0.4, 0.7, 0.95))
			z.draw_line(m + Vector2(0, -12) * g, m + Vector2(0, 12) * g, Color(0.5, 0.2, 0.15), 2)
		"stern":
			var punkte := PackedVector2Array()
			for i in 10:
				var w := -PI / 2 + TAU * i / 10.0
				punkte.append(m + Vector2(cos(w), sin(w)) * (15.0 if i % 2 == 0 else 6.5) * g)
			z.draw_colored_polygon(punkte, Color(1.0, 0.8, 0.2))
			z.draw_polyline(punkte + PackedVector2Array([punkte[0]]), Color(0.7, 0.45, 0.05), 1.5)
		"skill":
			# Ein kleiner Baum aus Kreisen, die mit Linien verbunden sind
			var wurzel := m + Vector2(0, 12) * g
			var mitte := m + Vector2(0, 0) * g
			var links := m + Vector2(-11, -11) * g
			var rechts := m + Vector2(11, -11) * g
			var oben := m + Vector2(0, -14) * g
			for paar in [[wurzel, mitte], [mitte, links], [mitte, rechts], [mitte, oben]]:
				z.draw_line(paar[0], paar[1], farbe, 2.5)
			for p in [wurzel, mitte]:
				z.draw_circle(p, 4.5 * g, farbe)
			z.draw_circle(links, 4.5 * g, Color(0.95, 0.62, 0.2))
			z.draw_circle(oben, 4.5 * g, Color(0.35, 0.65, 0.95))
			z.draw_circle(rechts, 4.5 * g, Color(0.45, 0.8, 0.35))
		"pfote":
			z.draw_circle(m + Vector2(0, 5) * g, 8 * g, farbe)
			for p in [Vector2(-9, -5), Vector2(-3, -11), Vector2(3, -11), Vector2(9, -5)]:
				z.draw_circle(m + p * g, 3.8 * g, farbe)
		"kolben":
			# Forschung: ein Glaskolben mit blauer Flüssigkeit
			z.draw_rect(Rect2(m + Vector2(-3.5, -15) * g, Vector2(7, 10) * g), farbe)
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(-3.5, -6) * g, m + Vector2(3.5, -6) * g,
				m + Vector2(13, 12) * g, m + Vector2(-13, 12) * g]), farbe)
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(-7, 1) * g, m + Vector2(7, 1) * g,
				m + Vector2(11, 10) * g, m + Vector2(-11, 10) * g]), Color(0.3, 0.6, 0.95))
			z.draw_circle(m + Vector2(-2, 5) * g, 1.6 * g, Color(1, 1, 1, 0.8))
		"blume":
			for i in 5:
				var w := TAU * i / 5.0
				z.draw_circle(m + Vector2(cos(w), sin(w)) * 7 * g + Vector2(0, -3) * g, 5 * g, Color(1.0, 0.5, 0.65))
			z.draw_circle(m + Vector2(0, -3) * g, 4 * g, Color(1.0, 0.82, 0.25))
			z.draw_line(m + Vector2(0, 4) * g, m + Vector2(0, 15) * g, Color(0.3, 0.65, 0.3), 2.5)


## Kleine Bilder für Bedürfnisse (Tiere und Gäste), etwa 24 Pixel groß.
static func beduerfnis(z: CanvasItem, was: String, m: Vector2, g: float) -> void:
	match was:
		"krank":
			z.draw_rect(Rect2(m + Vector2(-3, -9) * g, Vector2(6, 18) * g), Color(0.85, 0.15, 0.15))
			z.draw_rect(Rect2(m + Vector2(-9, -3) * g, Vector2(18, 6) * g), Color(0.85, 0.15, 0.15))
		"futter", "hunger":
			# Keule
			z.draw_line(m + Vector2(-7, 7) * g, m + Vector2(2, -2) * g, Color(0.95, 0.9, 0.8), 3.5 * g)
			z.draw_circle(m + Vector2(-8, 8) * g, 2.5 * g, Color(0.95, 0.9, 0.8))
			z.draw_circle(m + Vector2(4, -4) * g, 7 * g, Color(0.75, 0.42, 0.2))
			z.draw_circle(m + Vector2(2, -6) * g, 2.5 * g, Color(0.88, 0.6, 0.35))
		"lebensraum":
			z.draw_line(m + Vector2(0, 9) * g, m + Vector2(0, 0) * g, Color(0.5, 0.32, 0.15), 3 * g)
			z.draw_circle(m + Vector2(0, -4) * g, 8 * g, Color(0.3, 0.62, 0.25))
			z.draw_line(m + Vector2(-10, -10) * g, m + Vector2(10, 10) * g, Color(0.85, 0.2, 0.15), 2.5 * g)
		"platz":
			for r in [Vector2(1, 0), Vector2(-1, 0)]:
				var spitze: Vector2 = m + r * 10.0 * g
				z.draw_line(m + r * 2.0 * g, spitze, Color(0.3, 0.3, 0.35), 2.5 * g)
				z.draw_colored_polygon(PackedVector2Array([spitze + r * 3 * g, spitze + Vector2(0, -4) * g, spitze + Vector2(0, 4) * g]), Color(0.3, 0.3, 0.35))
			z.draw_line(m + Vector2(-1, -9) * g, m + Vector2(-1, 9) * g, Color(0.85, 0.2, 0.15), 2 * g)
		"artgenossen":
			# Halbes Herz
			z.draw_circle(m + Vector2(-4, -3) * g, 5 * g, Color(1.0, 0.35, 0.45))
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(-9, -1) * g, m + Vector2(0, -3) * g, m + Vector2(0, 9) * g]), Color(1.0, 0.35, 0.45))
			z.draw_circle(m + Vector2(5, -3) * g, 5 * g, Color(1.0, 0.35, 0.45, 0.35))
			z.draw_colored_polygon(PackedVector2Array([m + Vector2(9, -1) * g, m + Vector2(1, -3) * g, m + Vector2(1, 9) * g]), Color(1.0, 0.35, 0.45, 0.35))
			z.draw_line(m + Vector2(0, -8) * g, m + Vector2(2, 0) * g, Color(0.4, 0.2, 0.2), 1.5 * g)
			z.draw_line(m + Vector2(2, 0) * g, m + Vector2(-1, 8) * g, Color(0.4, 0.2, 0.2), 1.5 * g)
		"beschaeftigung":
			# Ball
			z.draw_circle(m, 8 * g, Color(0.95, 0.3, 0.25))
			z.draw_arc(m, 8 * g, -0.8, 0.8, 8, Color.WHITE, 2.5 * g)
			z.draw_arc(m, 8 * g, PI - 0.8, PI + 0.8, 8, Color(0.25, 0.45, 0.9), 2.5 * g)
		"sauberkeit", "muell":
			# Häufchen mit Fliege
			z.draw_circle(m + Vector2(0, 4) * g, 7 * g, Color(0.42, 0.28, 0.14))
			z.draw_circle(m + Vector2(0, -1) * g, 5 * g, Color(0.48, 0.32, 0.16))
			z.draw_circle(m + Vector2(6, -8) * g, 2 * g, Color(0.1, 0.1, 0.1))
			z.draw_circle(m + Vector2(5, -10) * g, 1.5 * g, Color(0.85, 0.9, 1.0, 0.8))
		"toilette":
			z.draw_rect(Rect2(m + Vector2(-11, -8) * g, Vector2(22, 16) * g), Color(0.2, 0.45, 0.8))
			z.draw_string(ThemeDB.fallback_font, m + Vector2(-11, 5) * g, "WC", HORIZONTAL_ALIGNMENT_CENTER, 22 * g, int(12 * g), Color.WHITE)
		"muede":
			# Bank
			z.draw_rect(Rect2(m + Vector2(-10, -2) * g, Vector2(20, 4) * g), Color(0.6, 0.4, 0.2))
			z.draw_rect(Rect2(m + Vector2(-10, -9) * g, Vector2(20, 4) * g), Color(0.5, 0.33, 0.16))
			z.draw_line(m + Vector2(-8, 2) * g, m + Vector2(-8, 8) * g, Color(0.3, 0.3, 0.3), 2 * g)
			z.draw_line(m + Vector2(8, 2) * g, m + Vector2(8, 8) * g, Color(0.3, 0.3, 0.3), 2 * g)
		"traurig", "teuer":
			z.draw_circle(m, 9 * g, Color(1.0, 0.85, 0.3))
			z.draw_circle(m + Vector2(-3, -2) * g, 1.3 * g, Color(0.2, 0.15, 0.1))
			z.draw_circle(m + Vector2(3, -2) * g, 1.3 * g, Color(0.2, 0.15, 0.1))
			z.draw_arc(m + Vector2(0, 6) * g, 4 * g, PI * 1.15, PI * 1.85, 8, Color(0.2, 0.15, 0.1), 1.5 * g)
			if was == "teuer":
				z.draw_string(ThemeDB.fallback_font, m + Vector2(4, -4) * g, "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * g), Color(0.2, 0.6, 0.2))
