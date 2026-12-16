class_name Menschen
## Gäste und Personal aus fertigen Bildteilen.
## Jede Figur besteht aus Schichten (Hose, Hemd, Haut, Haare ...). Die Schichten werden einmal weiß
## in ein großes Bild gemalt und beim Zeichnen nur noch in den Farben des Gastes eingefärbt.
## So sieht jeder Gast anders aus, kostet aber nur ein paar Bild-Stückchen statt vieler Formen.

const SCHICHTEN := ["schatten", "hose", "hemd", "haut", "haare", "hut", "eis", "fix"]
## Ansicht (v = vorne, s = seitlich nach rechts, h = hinten) + Schritt (0 = stehen, a/b = Beine im Schwung)
const POSEN := ["v0", "va", "vb", "s0", "sa", "sb", "h0", "ha", "hb", "jubel"]
const ZELLE := Vector2(36, 50) # Platz für eine Schicht einer Pose (in normaler Größe)
const FUSS := Vector2(18, 40) # wo in der Zelle die Füße stehen
const SKALA := 2.5 # so viel größer wird ins Bild gemalt


## Die passende Pose für einen Gast.
static func pose(steht: bool, schwung: float, ansicht: String, jubel: bool) -> String:
	if jubel:
		return "jubel"
	var schritt := "0"
	if not steht:
		schritt = "a" if schwung > 0.35 else ("b" if schwung < -0.35 else "0")
	return ansicht + schritt


## Zeichnet die Figur aus dem fertigen Bild. Gibt false zurück, wenn das Bild noch nicht fertig ist.
## "p" = Fußpunkt, "k" = Größe (Kinder sind kleiner), "basis" = die Zeichen-Matrix, die gerade gilt.
static func zeichne(z: CanvasItem, gast: Dictionary, welche: String, links: bool, p: Vector2, k: float,
		basis: Transform2D) -> bool:
	var groesse := Vector2i(ZELLE * SKALA * Vector2(SCHICHTEN.size(), POSEN.size()))
	var t := BildSpeicher.hole("menschen", groesse, Vector2.ZERO, SKALA, _atlas_malen, false)
	if t.is_empty():
		return false
	var zeile := POSEN.find(welche)
	var s := k / SKALA
	z.draw_set_transform_matrix(basis * Transform2D(Vector2(-s if links else s, 0.0), Vector2(0.0, s), p))
	var ziel := Rect2(-FUSS * SKALA, ZELLE * SKALA)
	var extra: String = gast["extra"]
	for i in SCHICHTEN.size():
		var farbe := Color.WHITE
		match SCHICHTEN[i]:
			"hose", "hut":
				farbe = gast["hose"]
			"hemd":
				farbe = gast["farbe"]
			"haut":
				farbe = gast["haut"]
			"haare":
				farbe = gast["haare"]
		if (SCHICHTEN[i] == "hut" or SCHICHTEN[i] == "eis") and extra != SCHICHTEN[i]:
			continue
		var quelle := Rect2(Vector2(i, zeile) * ZELLE * SKALA, ZELLE * SKALA)
		z.draw_texture_rect_region(t[0], ziel, quelle, farbe)
	z.draw_set_transform_matrix(basis)
	return true


## Malt alle Schichten aller Posen nebeneinander (Schichten = Spalten, Posen = Zeilen).
static func _atlas_malen(z: CanvasItem) -> void:
	var farben := {"hemd": Color.WHITE, "hose": Color.WHITE, "haut": Color.WHITE, "haare": Color.WHITE,
		"extra": "alle"}
	for zeile in POSEN.size():
		var welche: String = POSEN[zeile]
		var ansicht := "v" if welche == "jubel" else welche.left(1)
		var schritt := welche.right(1)
		var schwung := 1.0 if schritt == "a" else (-1.0 if schritt == "b" else 0.0)
		for i in SCHICHTEN.size():
			var p := Vector2(i, zeile) * ZELLE + FUSS
			male(z, p, 1.0, schwung, ansicht, welche == "jubel", farben, SCHICHTEN[i])


## Malt einen Menschen mit Formen. "nur" = nur diese Schicht (weiß, zum Einfärben), "" = alles in Farbe.
static func male(z: CanvasItem, p: Vector2, k: float, schwung: float, ansicht: String, jubel: bool,
		f: Dictionary, nur := "") -> void:
	var hemd: Color = f["hemd"]
	var hose: Color = f["hose"]
	var haut: Color = f["haut"]
	var haare: Color = f["haare"]
	var extra: String = f["extra"]
	# Schatten
	if nur == "" or nur == "schatten":
		z.draw_circle(p + Vector2(0, 2) * k, 7 * k, Color(0, 0, 0, 0.2))
	# Beine
	var huefte := p + Vector2(0, -8) * k
	var fuss_l := p + Vector2(-2 + schwung * 3.0, 0) * k
	var fuss_r := p + Vector2(2 - schwung * 3.0, 0) * k
	if nur == "" or nur == "hose":
		z.draw_line(huefte + Vector2(-2, 0) * k, fuss_l, hose, 3.2 * k)
		z.draw_line(huefte + Vector2(2, 0) * k, fuss_r, hose, 3.2 * k)
	# Körper und Arme (beim Jubeln hochgerissen)
	var arm_l := p + Vector2(-6 - schwung * 1.5, -9) * k
	var arm_r := p + Vector2(6 + schwung * 1.5, -9) * k
	if jubel:
		arm_l = p + Vector2(-8, -24) * k
		arm_r = p + Vector2(8, -24) * k
	if nur == "" or nur == "hemd":
		var koerper := Rect2(p + Vector2(-5, -18) * k, Vector2(10, 11) * k)
		z.draw_rect(koerper, hemd)
		z.draw_circle(koerper.position + Vector2(5, 1.5) * k, 5 * k, hemd)
		z.draw_line(koerper.position + Vector2(0, koerper.size.y), koerper.end, hemd.darkened(0.2), 1.5 * k)
		z.draw_line(p + Vector2(-5, -16) * k, arm_l, hemd.darkened(0.1), 2.5 * k)
		z.draw_line(p + Vector2(5, -16) * k, arm_r, hemd.darkened(0.1), 2.5 * k)
	# Hände und Kopf
	var kopf := p + Vector2(0, -23) * k
	if nur == "" or nur == "haut":
		z.draw_circle(arm_l, 1.8 * k, haut)
		z.draw_circle(arm_r, 1.8 * k, haut)
		z.draw_circle(kopf, 5.5 * k, haut)
	if nur == "" or nur == "haare":
		if ansicht == "h":
			z.draw_circle(kopf, 5.5 * k, haare) # von hinten sieht man nur die Haare
		else:
			z.draw_arc(kopf + Vector2(0, -0.5) * k, 4.8 * k, PI * 1.05, PI * 1.95, 8, haare, 3.5 * k)
	if (nur == "" and extra == "hut") or nur == "hut":
		z.draw_rect(Rect2(kopf + Vector2(-7, -5) * k, Vector2(14, 2.5) * k), hose.darkened(0.2))
		z.draw_rect(Rect2(kopf + Vector2(-4.5, -10) * k, Vector2(9, 5.5) * k), hose.darkened(0.2))
	if (nur == "" and extra == "eis") or nur == "eis":
		var e := arm_r + Vector2(1, -2) * k
		z.draw_colored_polygon(PackedVector2Array([e + Vector2(-2.5, 0) * k, e + Vector2(2.5, 0) * k, e + Vector2(0, 6) * k]), Color(0.85, 0.62, 0.3))
		z.draw_circle(e + Vector2(0, -1.5) * k, 3 * k, Color(1.0, 0.7, 0.8))
	# Schuhe und Augen
	if nur == "" or nur == "fix":
		z.draw_circle(fuss_l + Vector2(0, 0.5) * k, 1.8 * k, Color(0.2, 0.15, 0.12))
		z.draw_circle(fuss_r + Vector2(0, 0.5) * k, 1.8 * k, Color(0.2, 0.15, 0.12))
		if ansicht != "h":
			var blick := Vector2(1.5 if ansicht == "s" else 0.0, 0)
			z.draw_circle(kopf + (blick + Vector2(-1.8, 0.5)) * k, 0.9 * k, Color(0.1, 0.1, 0.1))
			z.draw_circle(kopf + (blick + Vector2(1.8, 0.5)) * k, 0.9 * k, Color(0.1, 0.1, 0.1))
