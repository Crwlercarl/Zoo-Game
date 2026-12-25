class_name Symbole
extends RefCounted
## Symbole für Knöpfe und Anzeigen (Bilder im Ordner "symbole") und kleine Bedürfnis-Bilder.


## Bild aus dem Ordner "symbole" (gemerkt, damit es nur einmal geladen wird).
static var _bilder := {}


static func bild(symbol: String) -> Texture2D:
	if not _bilder.has(symbol):
		var pfad := "res://symbole/%s.svg" % symbol
		_bilder[symbol] = load(pfad) if ResourceLoader.exists(pfad) else null
	return _bilder[symbol]


## Malt ein Symbol mittig auf m. Bei g = 1 ist es 36 Pixel groß.
static func zeichne(z: CanvasItem, symbol: String, m: Vector2, g: float) -> void:
	var b := bild(symbol)
	if b:
		z.draw_texture_rect(b, Rect2(m - Vector2(18, 18) * g, Vector2(36, 36) * g), false)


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
