extends CanvasLayer
## Tag, Nacht und Wetter: legt sich über die Karte, aber unter die Knöpfe.
## Malt die Dunkelheit, leuchtende Laternen, Regen, Schnee und Blitze.

var spiel # das Hauptspiel (hauptspiel.gd)

var _himmel: Node2D # Dunkelheit und Wolken-Farbe
var _licht: Node2D # Laternen (werden aufaddiert, damit sie leuchten)
var _regen: Node2D # Tropfen, Flocken und Blitze
var _weich := _verlauf(Color.WHITE, Color(1, 1, 1, 0), 0.1, 0.5) # weicher runder Fleck
var _rand := _verlauf(Color(0.1, 0.07, 0.02, 0.0), Color(0.1, 0.07, 0.02, 0.3), 0.55, 0.72) # dunkler Bildrand
var _tropfen: Array = [] # je [x, y, Tempo, Länge] mit x und y zwischen 0 und 1
var _blitz := 0.0
var _blitz_timer := 6.0
var _blitz_linie := PackedVector2Array()


func _ready() -> void:
	layer = 1 # über der Karte, unter der Oberfläche (Ebene 2)
	_himmel = Node2D.new()
	_himmel.draw.connect(_zeichne_himmel)
	add_child(_himmel)
	_licht = Node2D.new()
	var mischen := CanvasItemMaterial.new()
	mischen.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_licht.material = mischen
	_licht.draw.connect(_zeichne_licht)
	add_child(_licht)
	_regen = Node2D.new()
	_regen.draw.connect(_zeichne_regen)
	add_child(_regen)
	for i in 200:
		_tropfen.append([randf(), randf(), randf_range(0.8, 1.2), randf_range(0.7, 1.3)])


func _process(delta: float) -> void:
	if spiel.wetter == "gewitter":
		_blitz_timer -= delta
		if _blitz_timer <= 0.0:
			_blitz_timer = randf_range(4.0, 10.0)
			_blitz = 1.0
			_neue_blitz_linie()
	_blitz = max(0.0, _blitz - delta * 2.5)
	_himmel.queue_redraw()
	_licht.queue_redraw()
	_regen.queue_redraw()


func _bildschirm() -> Vector2:
	return get_viewport().get_visible_rect().size


## Rechnet eine Position auf der Karte in eine Position auf dem Bildschirm um.
func _auf_bildschirm(welt_pos: Vector2) -> Vector2:
	return (welt_pos - spiel.kamera.position) * spiel.kamera.zoom + _bildschirm() / 2.0


func _zeichne_himmel() -> void:
	var flaeche := Rect2(Vector2.ZERO, _bildschirm())
	var dunkel: float = spiel.dunkelheit()
	_wolkenschatten(1.0 - dunkel)
	_himmel.draw_texture_rect(_rand, flaeche, false)
	# Wolken machen alles etwas grauer
	match spiel.wetter:
		"wolken":
			_himmel.draw_rect(flaeche, Color(0.3, 0.33, 0.42, 0.16))
		"regen":
			_himmel.draw_rect(flaeche, Color(0.2, 0.25, 0.38, 0.28))
		"gewitter":
			_himmel.draw_rect(flaeche, Color(0.1, 0.12, 0.22, 0.4))
		"sonne":
			_himmel.draw_rect(flaeche, Color(1.0, 0.9, 0.5, 0.05 * (1.0 - dunkel)))
	# Abendrot und Morgenrot
	var rot: float = spiel.daemmerung()
	if rot > 0.0:
		_himmel.draw_rect(flaeche, Color(1.0, 0.45, 0.2, 0.18 * rot))
	# Nacht
	if dunkel > 0.0:
		_himmel.draw_rect(flaeche, Color(0.02, 0.04, 0.16, 0.62 * dunkel))


## Weiche Schatten von Wolken ziehen langsam über die Karte.
func _wolkenschatten(staerke: float) -> void:
	if staerke <= 0.05 or not spiel.wetter in ["sonne", "wolken"]:
		return
	var zeit := Time.get_ticks_msec() / 1000.0
	var zoom: float = spiel.kamera.zoom.x
	var sicht := Rect2(Vector2.ZERO, _bildschirm())
	var farbe := Color(0.05, 0.12, 0.2, 0.2 * staerke)
	for i in 6:
		var pos := Vector2(fposmod(i * 911.0 + zeit * 22.0, 4600.0) - 2300.0, fposmod(i * 577.0 + zeit * 7.0, 2300.0))
		for b in [[-150, 20, 300], [90, -20, 380], [260, 50, 260]]:
			var g := Vector2(b[2], b[2] * 0.5) * 1.5 * zoom
			var r := Rect2(_auf_bildschirm(pos + Vector2(b[0], b[1])) - g / 2.0, g)
			if r.intersects(sicht):
				_himmel.draw_texture_rect(_weich, r, false, farbe)


static func _verlauf(innen: Color, aussen: Color, ab: float, radius: float) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5 + radius, 0.5)
	t.gradient = Gradient.new()
	t.gradient.set_color(0, innen)
	t.gradient.set_color(1, aussen)
	t.gradient.set_offset(0, ab)
	return t


func _zeichne_licht() -> void:
	var staerke: float = spiel.dunkelheit()
	if spiel.wetter == "gewitter":
		staerke = max(staerke, 0.45)
	elif spiel.wetter == "regen":
		staerke = max(staerke, 0.25)
	if staerke <= 0.01:
		return
	var zoom: float = spiel.kamera.zoom.x
	var rand := Rect2(Vector2(-300, -300), _bildschirm() + Vector2(600, 600))
	var flackern := 0.95 + 0.05 * sin(Time.get_ticks_msec() / 90.0)
	for l in spiel.welt.lichter():
		var p := _auf_bildschirm(l[0])
		if not rand.has_point(p):
			continue
		var r: float = l[1] * zoom
		var farbe: Color = l[2]
		# Viele Kreise übereinander ergeben einen weichen Lichtschein
		for k in 9:
			var f := 1.0 - k * 0.1
			_licht.draw_circle(p, r * f, Color(farbe.r, farbe.g, farbe.b, 0.03 * staerke * flackern))
		if l.size() > 3 and l[3]:
			_licht.draw_circle(p, 7.0 * zoom, Color(farbe.r, farbe.g, farbe.b, 0.6 * staerke))


func _zeichne_regen() -> void:
	var groesse := _bildschirm()
	var zeit := Time.get_ticks_msec() / 1000.0
	var schnee: bool = spiel.aktive_karte == 2
	if spiel.regnet():
		var anzahl := 200 if spiel.wetter == "gewitter" else 130
		for i in anzahl:
			var t: Array = _tropfen[i]
			if schnee:
				# Schneeflocken schweben langsam und schaukeln
				var tempo: float = 60.0 * t[2]
				var x: float = fposmod(t[0] * groesse.x + sin(zeit * 1.5 + i) * 25.0 + zeit * 15.0, groesse.x)
				var y: float = fposmod(t[1] * groesse.y + zeit * tempo, groesse.y + 20.0) - 10.0
				_regen.draw_circle(Vector2(x, y), 2.0 + 2.0 * t[3], Color(1, 1, 1, 0.85))
			else:
				var tempo: float = 900.0 * t[2]
				var laenge: float = 22.0 * t[3]
				var x: float = fposmod(t[0] * groesse.x - zeit * tempo * 0.15, groesse.x)
				var y: float = fposmod(t[1] * groesse.y + zeit * tempo, groesse.y + 40.0) - 20.0
				_regen.draw_line(Vector2(x, y), Vector2(x - laenge * 0.15, y + laenge), Color(0.75, 0.85, 1.0, 0.55), 2.0)
	if _blitz > 0.0:
		_regen.draw_rect(Rect2(Vector2.ZERO, groesse), Color(1, 1, 1, 0.5 * _blitz * _blitz))
		if _blitz > 0.5 and _blitz_linie.size() > 1:
			_regen.draw_polyline(_blitz_linie, Color(1.0, 1.0, 0.75, _blitz), 6.0)
			_regen.draw_polyline(_blitz_linie, Color.WHITE, 2.5)


func _neue_blitz_linie() -> void:
	var groesse := _bildschirm()
	_blitz_linie = PackedVector2Array()
	var p := Vector2(randf_range(groesse.x * 0.15, groesse.x * 0.85), 0)
	_blitz_linie.append(p)
	while p.y < groesse.y * 0.55:
		p += Vector2(randf_range(-45, 45), randf_range(30, 70))
		_blitz_linie.append(p)
