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
