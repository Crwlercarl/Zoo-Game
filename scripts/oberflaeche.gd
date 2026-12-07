extends CanvasLayer
## Die Bedienoberfläche: Leisten oben und unten, Fenster für Expedition,
## Kiste, Album, Hilfe und das Fang-Minispiel.

const FANG_ZEIT := 7.0

var spiel # das Hauptspiel (hauptspiel.gd)

var wurzel: Control
var obere_leiste: PanelContainer
var untere_leiste: PanelContainer
var geld_label: Label
var gaeste_label: Label
var tiere_label: Label
var attr_label: Label
var karte_label: Label
var level_label: Label
var sterne_bild: Control
var auftraege_knopf: Button
var auftraege_fenster: Control
var auftraege_liste: VBoxContainer
var _auftraege_stand := ""
var bau_level := {} # Bau-Id -> benötigtes Level
var _bau_gewischt := false
var _wisch_start := 0.0
var _wisch_scroll := 0
var markt_fenster: Control
var markt_liste: VBoxContainer
var brut_fenster: Control
var brut_liste: VBoxContainer
var brut_anzeigen: Array = [] # [Nest-Nummer, ProgressBar, Label] zum Aktualisieren
var _brut_stand := "" # merkt sich, ob sich in der Brutstation etwas geändert hat
var karten_fenster: Control
var karten_raster: GridContainer
var hinweis_label: Label
var meldung_box: PanelContainer
var meldung_label: Label
var meldung_zeit := 0.0

var modus_knoepfe := {}
var bau_leiste: PanelContainer
var bau_knoepfe := {}
var bau_reiter := {}
var bau_scroll: ScrollContainer
var bau_kategorie := "wege"
var werkzeug_leiste: VBoxContainer
var kiste_knopf: Button
var fenster: Array[Control] = []

var expedition_fenster: Control
var expedition_knoepfe: Array[Button] = []
var expedition_tierlisten: Array[Label] = []
var kiste_fenster: Control
var kiste_liste: VBoxContainer
var album_fenster: Control
var album_titel: Label
var album_raster: VBoxContainer
var info_fenster: Control
var info_titel: Label
var info_liste: VBoxContainer
var hilfe_fenster: Control
var neu_knopf: Button

var fang_fenster: Control
var fang_titel: Label
var fang_text: Label
var fang_flaeche: Control
var fang_ziel: Button
var fang_ergebnis: HBoxContainer
var fang_bild: Control
var fang_art := ""
var fang_kontext := {}
var fang_gebiet := ""
var serie_label: Label
var koeder_schalter: CheckButton
var netz_schalter: CheckButton
var taeglich_knopf: Button
var fang_rest := 0.0
var fang_tempo := Vector2.ZERO
var fang_aktiv := false
var fang_richtungswechsel := 0.0


func _ready() -> void:
	wurzel = Control.new()
	wurzel.set_anchors_preset(Control.PRESET_FULL_RECT)
	wurzel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wurzel.theme = _baue_theme()
	add_child(wurzel)
	_baue_obere_leiste()
	_baue_untere_leiste()
	_baue_meldung()
	_baue_expedition()
	_baue_karten()
	_baue_markt()
	_baue_auftraege()
	_baue_brut()
	_baue_kiste()
	_baue_album()
	_baue_info()
	_baue_hilfe()
	_baue_fangen()


# ---------------------------------------------------------------- Aufbau

func _baue_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	var knopf := StyleBoxFlat.new()
	knopf.bg_color = Color(0.25, 0.45, 0.3)
	knopf.set_corner_radius_all(12)
	knopf.set_content_margin_all(10)
	var knopf_hover := knopf.duplicate()
	knopf_hover.bg_color = Color(0.3, 0.55, 0.35)
	var knopf_gedrueckt := knopf.duplicate()
	knopf_gedrueckt.bg_color = Color(0.95, 0.7, 0.2)
	var knopf_aus := knopf.duplicate()
	knopf_aus.bg_color = Color(0.3, 0.3, 0.3)
	t.set_stylebox("normal", "Button", knopf)
	t.set_stylebox("hover", "Button", knopf_hover)
	t.set_stylebox("pressed", "Button", knopf_gedrueckt)
	t.set_stylebox("hover_pressed", "Button", knopf_gedrueckt)
	t.set_stylebox("disabled", "Button", knopf_aus)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_pressed_color", "Button", Color(0.15, 0.1, 0.0))
	t.set_color("font_hover_pressed_color", "Button", Color(0.15, 0.1, 0.0))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.1, 0.16, 0.12, 0.93)
	panel.set_corner_radius_all(16)
	panel.set_content_margin_all(18)
	panel.border_color = Color(0.95, 0.7, 0.2)
	panel.set_border_width_all(3)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t


func _knopf(text: String, aktion: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 70)
	b.pressed.connect(aktion)
	return b


func _label(text: String, groesse := 22) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", groesse)
	return l


## Ein kleines Bild, auf das ein Tier gezeichnet wird.
func _tier_bild(art: String, groesse: Vector2, skala: float, unbekannt := false) -> Control:
	var bild := Control.new()
	bild.custom_minimum_size = groesse
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.draw.connect(func():
		if unbekannt:
			bild.draw_circle(bild.size / 2, min(bild.size.x, bild.size.y) * 0.3, Color(0.2, 0.2, 0.2))
			bild.draw_string(ThemeDB.fallback_font, bild.size / 2 + Vector2(-bild.size.x / 2, 10), "?",
				HORIZONTAL_ALIGNMENT_CENTER, bild.size.x, 30, Color(0.6, 0.6, 0.6))
		else:
			# Alle Tiere gleich groß zeigen, damit sie ins Bild passen
			var g: float = TierDaten.groesse_von(art)
			TierDaten.zeichne_tier(bild, art, bild.size / 2 + Vector2(0, 6), skala * 0.9 / g, false))
	return bild


## Erstellt ein Fenster in der Bildschirmmitte mit Titel und Schließen-Knopf.
func _fenster(titel: String, schliessbar := true) -> Array:
	var mitte := CenterContainer.new()
	mitte.set_anchors_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mitte.visible = false
	wurzel.add_child(mitte)
	var panel := PanelContainer.new()
	mitte.add_child(panel)
	var inhalt := VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 12)
	panel.add_child(inhalt)
	var kopf := HBoxContainer.new()
	inhalt.add_child(kopf)
	var titel_label := _label(titel, 30)
	titel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titel_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	kopf.add_child(titel_label)
	if schliessbar:
		var zu := _knopf("X", func(): mitte.visible = false)
		zu.custom_minimum_size = Vector2(70, 60)
		kopf.add_child(zu)
	fenster.append(mitte)
	return [mitte, inhalt, titel_label]


func _baue_obere_leiste() -> void:
	obere_leiste = PanelContainer.new()
	obere_leiste.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.1, 0.16, 0.12, 0.85)
	stil.set_content_margin_all(8)
	obere_leiste.add_theme_stylebox_override("panel", stil)
	wurzel.add_child(obere_leiste)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 34)
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	obere_leiste.add_child(reihe)
	karte_label = _label("")
	karte_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6))
	geld_label = _label("")
	geld_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	gaeste_label = _label("")
	tiere_label = _label("")
	attr_label = _label("")
	level_label = _label("")
	level_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	reihe.add_theme_constant_override("separation", 20)
	for l in [karte_label, geld_label, gaeste_label, tiere_label, attr_label, level_label]:
		reihe.add_child(l)
	# Fünf Sterne: zeigen, wie glücklich die Tiere im Zoo sind
	sterne_bild = Control.new()
	sterne_bild.custom_minimum_size = Vector2(120, 26)
	sterne_bild.draw.connect(func():
		var voll: int = spiel.sterne()
		for i in 5:
			var m := Vector2(12 + i * 24, 13)
			var punkte := PackedVector2Array()
			for k in 10:
				var r := 11.0 if k % 2 == 0 else 4.5
				var w := -PI / 2 + TAU * k / 10.0
				punkte.append(m + Vector2(cos(w), sin(w)) * r)
			sterne_bild.draw_colored_polygon(punkte, Color(1.0, 0.82, 0.2) if i < voll else Color(0.35, 0.35, 0.35)))
	reihe.add_child(sterne_bild)


func _baue_untere_leiste() -> void:
	untere_leiste = PanelContainer.new()
	untere_leiste.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	untere_leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.1, 0.16, 0.12, 0.85)
	stil.set_content_margin_all(8)
	untere_leiste.add_theme_stylebox_override("panel", stil)
	wurzel.add_child(untere_leiste)
	var reihe := HBoxContainer.new()
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("separation", 6)
	untere_leiste.add_child(reihe)
	var gruppe := ButtonGroup.new()
	var modi := [
		["ansehen", "Ansehen"],
		["bauen", "Bauen"],
	]
	for m in modi:
		var modus: String = m[0]
		var b := _knopf(m[1], func():
			if modus == "bauen" and spiel.modus in spiel.BAU_MODI:
				spiel.modus_setzen("ansehen") # nochmal tippen schließt das Baumenü
			else:
				spiel.modus_setzen(modus))
		b.toggle_mode = true
		b.button_group = gruppe
		b.custom_minimum_size = Vector2(100, 76)
		reihe.add_child(b)
		modus_knoepfe[modus] = b
	modus_knoepfe["ansehen"].button_pressed = true
	var abstand := Control.new()
	abstand.custom_minimum_size = Vector2(8, 0)
	reihe.add_child(abstand)
	reihe.add_child(_knopf("Karten", func(): _oeffne(karten_fenster)))
	reihe.add_child(_knopf("Expedition", func(): _oeffne(expedition_fenster)))
	kiste_knopf = _knopf("Kiste", func(): _oeffne(kiste_fenster))
	kiste_knopf.custom_minimum_size = Vector2(90, 76)
	reihe.add_child(kiste_knopf)
	reihe.add_child(_knopf("Markt", func(): _oeffne(markt_fenster)))
	reihe.add_child(_knopf("Brut-\nstation", zeige_brut))
	auftraege_knopf = _knopf("Aufträge", func(): _oeffne(auftraege_fenster))
	reihe.add_child(auftraege_knopf)
	reihe.add_child(_knopf("Album", func(): _oeffne(album_fenster)))
	var hilfe := _knopf("?", func(): _oeffne(hilfe_fenster))
	hilfe.custom_minimum_size = Vector2(60, 76)
	for kind in reihe.get_children():
		if kind is Button:
			kind.add_theme_font_size_override("font_size", 20)
			if kind.custom_minimum_size.x > 100:
				kind.custom_minimum_size.x = 100
	reihe.add_child(hilfe)
	_baue_bau_leiste()

	hinweis_label = _label("", 20)
	hinweis_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hinweis_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hinweis_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hinweis_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hinweis_label.position.y -= 100
	hinweis_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hinweis_label.add_theme_constant_override("outline_size", 6)
	hinweis_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wurzel.add_child(hinweis_label)


## Das Baumenü: eine Leiste über der unteren Leiste mit allem, was man bauen kann.
const BAU_KATEGORIEN := [["wege", "Wege"], ["gehege", "Gehege"], ["staende", "Stände"], ["deko", "Deko"], ["spezial", "Spezial"]]


func _baue_bau_leiste() -> void:
	bau_leiste = PanelContainer.new()
	bau_leiste.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bau_leiste.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bau_leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bau_leiste.position.y -= 98
	bau_leiste.visible = false
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.1, 0.16, 0.12, 0.93)
	stil.set_corner_radius_all(16)
	stil.set_content_margin_all(8)
	stil.border_color = Color(0.95, 0.7, 0.2)
	stil.set_border_width_all(3)
	bau_leiste.add_theme_stylebox_override("panel", stil)
	wurzel.add_child(bau_leiste)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 6)
	bau_leiste.add_child(spalte)
	# Reiter für die Kategorien
	var reiter := HBoxContainer.new()
	reiter.add_theme_constant_override("separation", 6)
	spalte.add_child(reiter)
	var reiter_gruppe := ButtonGroup.new()
	for k in BAU_KATEGORIEN:
		var id: String = k[0]
		var r := _knopf(k[1], func(): bau_kategorie_zeigen(id))
		r.toggle_mode = true
		r.button_group = reiter_gruppe
		r.custom_minimum_size = Vector2(150, 40)
		r.add_theme_font_size_override("font_size", 19)
		reiter.add_child(r)
		bau_reiter[id] = r
	# Kacheln, die sich seitlich wischen lassen
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1060, 112)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	spalte.add_child(scroll)
	bau_scroll = scroll
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 8)
	scroll.add_child(reihe)
	var gruppe := ButtonGroup.new()
	gruppe.allow_unpress = true
	for bau in TierDaten.BAUTEN:
		var modus: String = bau["id"]
		bau_level[modus] = bau["level"]
		var b := _knopf("", func():
			if _bau_gewischt:
				# Es wurde nur gewischt, nicht getippt: Auswahl bleibt wie sie war
				modus_anzeigen(spiel.modus)
				return
			spiel.modus_setzen(modus))
		b.toggle_mode = true
		b.button_group = gruppe
		b.custom_minimum_size = Vector2(150, 108)
		b.set_meta("kategorie", bau["kategorie"])
		# Ausgewählte Kachel: goldener Rahmen statt gelber Fläche, damit die Schrift lesbar bleibt
		var gewaehlt := StyleBoxFlat.new()
		gewaehlt.bg_color = Color(0.3, 0.55, 0.35)
		gewaehlt.set_corner_radius_all(12)
		gewaehlt.border_color = Color(1.0, 0.8, 0.2)
		gewaehlt.set_border_width_all(4)
		b.add_theme_stylebox_override("pressed", gewaehlt)
		b.add_theme_stylebox_override("hover_pressed", gewaehlt)
		var inhalt := VBoxContainer.new()
		inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inhalt.set_anchors_preset(Control.PRESET_FULL_RECT)
		inhalt.add_theme_constant_override("separation", 0)
		b.add_child(inhalt)
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(150, 56)
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bild.draw.connect(func(): _bau_vorschau(bild, modus))
		inhalt.add_child(bild)
		var name_label := _label(bau["name"], 17)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inhalt.add_child(name_label)
		var info := _label("", 15)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		inhalt.add_child(info)
		b.set_meta("info", info)
		b.set_meta("bild", bild)
		reihe.add_child(b)
		bau_knoepfe[modus] = b
		_wischbar(b, scroll)
	_baue_werkzeuge()
	bau_kategorie_zeigen("wege")


## Runde Knöpfe am rechten Rand: Verschieben, Abreißen, Fertig.
func _baue_werkzeuge() -> void:
	werkzeug_leiste = VBoxContainer.new()
	werkzeug_leiste.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	werkzeug_leiste.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	werkzeug_leiste.grow_vertical = Control.GROW_DIRECTION_BOTH
	werkzeug_leiste.position.x -= 14
	werkzeug_leiste.position.y -= 60
	werkzeug_leiste.add_theme_constant_override("separation", 12)
	werkzeug_leiste.visible = false
	wurzel.add_child(werkzeug_leiste)
	for w in [["bauen", "Ver-\nschieben", Color(0.25, 0.45, 0.6)], ["abriss", "Ab-\nreißen", Color(0.7, 0.25, 0.2)], ["fertig", "Fertig", Color(0.25, 0.55, 0.3)]]:
		var id: String = w[0]
		var b := _knopf(w[1], func():
			if id == "fertig":
				spiel.modus_setzen("ansehen")
			else:
				spiel.modus_setzen(id))
		b.custom_minimum_size = Vector2(92, 92)
		b.add_theme_font_size_override("font_size", 16)
		var farbe: Color = w[2]
		for zustand in ["normal", "hover", "pressed", "hover_pressed"]:
			var st := StyleBoxFlat.new()
			st.bg_color = farbe if zustand in ["normal", "hover"] else Color(0.95, 0.7, 0.2)
			if zustand == "hover":
				st.bg_color = farbe.lightened(0.1)
			st.set_corner_radius_all(46)
			st.border_color = Color(1, 1, 1, 0.85)
			st.set_border_width_all(3)
			b.add_theme_stylebox_override(zustand, st)
		if id != "fertig":
			b.toggle_mode = true
			bau_knoepfe[id] = b
		werkzeug_leiste.add_child(b)


## Zeigt nur die Kacheln einer Kategorie.
func bau_kategorie_zeigen(kategorie: String) -> void:
	bau_kategorie = kategorie
	for k in bau_reiter:
		bau_reiter[k].set_pressed_no_signal(k == kategorie)
	for id in bau_level:
		var b: Button = bau_knoepfe[id]
		b.visible = b.get_meta("kategorie") == kategorie
	bau_scroll.scroll_horizontal = 0


## Kleines Vorschaubild für eine Kachel im Baumenü.
func _bau_vorschau(c: Control, id: String) -> void:
	var m := c.size / 2 + Vector2(0, 2)
	var gesperrt: bool = spiel.level < int(bau_level[id])
	var daten := TierDaten.bau_daten(id)
	match id:
		"weg":
			for i in 3:
				c.draw_rect(Rect2(m + Vector2(-45 + i * 30, -12), Vector2(30, 24)), Color(0.85, 0.72, 0.5))
				c.draw_rect(Rect2(m + Vector2(-45 + i * 30, -12), Vector2(30, 24)), Color(0.7, 0.55, 0.35), false, 2)
		"gehege":
			c.draw_rect(Rect2(m - Vector2(30, 22), Vector2(60, 44)), Color(0.45, 0.72, 0.35))
			c.draw_rect(Rect2(m - Vector2(30, 22), Vector2(60, 44)), Color(0.5, 0.32, 0.18), false, 3)
			for i in 5:
				c.draw_circle(m + Vector2(-30 + i * 15, -22), 3, Color(0.4, 0.25, 0.12))
				c.draw_circle(m + Vector2(-30 + i * 15, 22), 3, Color(0.4, 0.25, 0.12))
			TierDaten.zeichne_tier(c, "schaf", m + Vector2(0, 2), 0.9, false)
		"essen", "merch":
			var farbe: Color = daten["farbe"]
			c.draw_rect(Rect2(m + Vector2(-26, -2), Vector2(52, 24)), Color(0.72, 0.5, 0.3))
			for i in 4:
				c.draw_rect(Rect2(m + Vector2(-28 + i * 14, -22), Vector2(14, 20)), farbe if i % 2 == 0 else Color.WHITE)
			c.draw_string(ThemeDB.fallback_font, m + Vector2(-30, 16), daten["schild"], HORIZONTAL_ALIGNMENT_CENTER, 60, 11, Color(0.25, 0.12, 0.05))
		"blumen":
			c.draw_circle(m, 20, Color(0.45, 0.3, 0.18))
			var farben := [Color(1, 0.4, 0.5), Color(1, 0.85, 0.2), Color(0.7, 0.4, 1), Color(1, 1, 1)]
			for i in 6:
				var w := TAU * i / 6.0
				c.draw_circle(m + Vector2(cos(w), sin(w)) * 11, 6, farben[i % 4])
			c.draw_circle(m, 5, Color(1, 0.5, 0.2))
		"bank":
			c.draw_rect(Rect2(m + Vector2(-30, -14), Vector2(60, 7)), Color(0.6, 0.38, 0.2))
			c.draw_rect(Rect2(m + Vector2(-30, -4), Vector2(60, 9)), Color(0.7, 0.45, 0.25))
			c.draw_rect(Rect2(m + Vector2(-26, 5), Vector2(4, 12)), Color(0.25, 0.25, 0.25))
			c.draw_rect(Rect2(m + Vector2(22, 5), Vector2(4, 12)), Color(0.25, 0.25, 0.25))
		"brunnen":
			c.draw_circle(m, 24, Color(0.65, 0.65, 0.7))
			c.draw_circle(m, 19, Color(0.35, 0.6, 0.9))
			c.draw_circle(m, 5, Color(0.65, 0.65, 0.7))
			for i in 5:
				var w := TAU * i / 5.0
				c.draw_circle(m + Vector2(cos(w), sin(w)) * 11, 2, Color(0.85, 0.95, 1))
		"statue":
			c.draw_rect(Rect2(m + Vector2(-20, 10), Vector2(40, 12)), Color(0.55, 0.55, 0.6))
			TierDaten.zeichne_tier(c, "loewe*g", m + Vector2(0, -4), 0.75, false)
		"brut":
			c.draw_rect(Rect2(m + Vector2(-24, -6), Vector2(48, 28)), Color(0.98, 0.9, 0.75))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-30, -4), m + Vector2(0, -26), m + Vector2(30, -4)]), Color(0.85, 0.3, 0.3))
			c.draw_rect(Rect2(m + Vector2(-6, 6), Vector2(12, 16)), Color(0.6, 0.38, 0.2))
			c.draw_circle(m + Vector2(-5, -12), 4, Color(1, 0.85, 0.9))
			c.draw_circle(m + Vector2(5, -12), 4, Color(1, 0.85, 0.9))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-9, -11), m + Vector2(9, -11), m + Vector2(0, -3)]), Color(1, 0.85, 0.9))
	if gesperrt:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.2, 0.2, 0.2, 0.55))
		# Schloss
		c.draw_arc(m + Vector2(0, -6), 8, PI, TAU, 10, Color(0.9, 0.9, 0.9), 3)
		c.draw_rect(Rect2(m + Vector2(-11, -6), Vector2(22, 18)), Color(0.9, 0.9, 0.9))


## Mit dem Finger über die Knöpfe wischen schiebt die Leiste zur Seite.
func _wischbar(b: Button, scroll: ScrollContainer) -> void:
	b.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			_wisch_start = ev.global_position.x
			_wisch_scroll = scroll.scroll_horizontal
			_bau_gewischt = false
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var dx: float = ev.global_position.x - _wisch_start
			if abs(dx) > 12.0:
				_bau_gewischt = true
			if _bau_gewischt:
				scroll.scroll_horizontal = int(_wisch_scroll - dx))


func _baue_meldung() -> void:
	meldung_box = PanelContainer.new()
	meldung_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	meldung_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	meldung_box.position.y += 64
	meldung_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meldung_box.visible = false
	wurzel.add_child(meldung_box)
	meldung_label = _label("", 24)
	meldung_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meldung_box.add_child(meldung_label)


func _baue_expedition() -> void:
	var teile := _fenster("Expedition: Tiere fangen")
	expedition_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	inhalt.add_theme_constant_override("separation", 8)
	serie_label = _label("", 20)
	serie_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	inhalt.add_child(serie_label)
	# Ausrüstung: Köder und Netze
	var ausruestung := HBoxContainer.new()
	ausruestung.add_theme_constant_override("separation", 10)
	inhalt.add_child(ausruestung)
	var koeder_kauf := _knopf("Köder kaufen\n%d $" % spiel.KOEDER_PREIS, spiel.koeder_kaufen)
	koeder_kauf.custom_minimum_size = Vector2(170, 64)
	koeder_kauf.add_theme_font_size_override("font_size", 19)
	ausruestung.add_child(koeder_kauf)
	koeder_schalter = CheckButton.new()
	koeder_schalter.add_theme_font_size_override("font_size", 19)
	koeder_schalter.toggled.connect(func(an): spiel.koeder_an = an)
	koeder_schalter.tooltip_text = "Köder: seltene Tiere doppelt so oft, Schimmer doppelt so oft"
	ausruestung.add_child(koeder_schalter)
	var netz_kauf := _knopf("Netz kaufen\n%d $" % spiel.NETZ_PREIS, spiel.netz_kaufen)
	netz_kauf.custom_minimum_size = Vector2(170, 64)
	netz_kauf.add_theme_font_size_override("font_size", 19)
	ausruestung.add_child(netz_kauf)
	netz_schalter = CheckButton.new()
	netz_schalter.add_theme_font_size_override("font_size", 19)
	netz_schalter.toggled.connect(func(an): spiel.netz_an = an)
	ausruestung.add_child(netz_schalter)
	# Tägliche Expedition
	var taeglich := HBoxContainer.new()
	taeglich.add_theme_constant_override("separation", 16)
	inhalt.add_child(taeglich)
	var t_text := _label("Tägliche Expedition: gratis, garantiert sehr selten oder legendär!", 20)
	t_text.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0))
	t_text.custom_minimum_size = Vector2(640, 0)
	taeglich.add_child(t_text)
	taeglich_knopf = _knopf("Los!", spiel.taegliche_starten)
	taeglich_knopf.custom_minimum_size = Vector2(150, 56)
	taeglich.add_child(taeglich_knopf)
	# Gebiete
	for i in TierDaten.GEBIETE.size():
		var gebiet: Dictionary = TierDaten.GEBIETE[i]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 16)
		inhalt.add_child(reihe)
		var spalte := VBoxContainer.new()
		spalte.add_theme_constant_override("separation", 0)
		spalte.custom_minimum_size = Vector2(640, 0)
		reihe.add_child(spalte)
		spalte.add_child(_label("%s   –   %d $" % [gebiet["name"], gebiet["kosten"]], 22))
		var tierliste := _label("", 16)
		tierliste.add_theme_color_override("font_color", Color(0.75, 0.85, 0.75))
		spalte.add_child(tierliste)
		expedition_tierlisten.append(tierliste)
		var index: int = i
		var start := _knopf("Starten", func(): spiel.expedition_starten(index))
		start.custom_minimum_size = Vector2(150, 56)
		reihe.add_child(start)
		expedition_knoepfe.append(start)


func _baue_karten() -> void:
	var teile := _fenster("Deine Karten")
	karten_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	inhalt.add_child(_label("Jede Karte ist ein eigenes Biom. Tiere leben nur auf der Karte ihres Gebiets.\nVerbinde Karten, indem du einen Weg bis zum Tor baust.", 20))
	karten_raster = GridContainer.new()
	karten_raster.columns = 2
	karten_raster.add_theme_constant_override("h_separation", 16)
	karten_raster.add_theme_constant_override("v_separation", 16)
	inhalt.add_child(karten_raster)


func karten_neu_fuellen() -> void:
	for kind in karten_raster.get_children():
		kind.queue_free()
	# Anordnung wie auf einer Landkarte: oben Eiswelt und Dschungel, unten Bauernhof und Savanne
	for i in [2, 3, 0, 1]:
		var karte: Dictionary = TierDaten.KARTEN[i]
		var kachel := PanelContainer.new()
		var stil := StyleBoxFlat.new()
		stil.bg_color = karte["gras"][0].darkened(0.35)
		stil.set_corner_radius_all(12)
		stil.set_content_margin_all(12)
		if i == spiel.aktive_karte:
			stil.border_color = Color(1.0, 0.85, 0.3)
			stil.set_border_width_all(4)
		kachel.add_theme_stylebox_override("panel", stil)
		kachel.custom_minimum_size = Vector2(420, 150)
		karten_raster.add_child(kachel)
		var spalte := VBoxContainer.new()
		kachel.add_child(spalte)
		spalte.add_child(_label(karte["name"], 26))
		var status := ""
		var anzahl := 0
		for nummer in spiel.welten[i].gehege:
			anzahl += spiel.welten[i].gehege[nummer]["tiere"].size()
		if not spiel.freigeschaltet[i]:
			status = "Gesperrt"
		elif spiel.karte_verbunden(i):
			status = "Verbunden  ·  %d Tiere" % anzahl
		else:
			status = "Nicht verbunden: Weg zum Tor bauen!  ·  %d Tiere" % anzahl
		var status_label := _label(status, 18)
		spalte.add_child(status_label)
		var index: int = i
		var b: Button
		if spiel.freigeschaltet[i]:
			b = _knopf("Hier bin ich" if i == spiel.aktive_karte else "Hingehen", func(): spiel.karte_wechseln(index))
			b.disabled = i == spiel.aktive_karte
		else:
			b = _knopf("Freischalten: %d $" % karte["preis"], func():
				spiel.karte_freischalten(index)
				if karten_fenster.visible:
					karten_neu_fuellen())
			var eltern: int = karte["eltern"]
			if not spiel.freigeschaltet[eltern]:
				b.text = "Erst %s freischalten" % TierDaten.KARTEN[eltern]["name"]
				b.disabled = true
			elif spiel.level < int(karte.get("level", 1)):
				b.text = "Ab Zoo-Level %d" % karte["level"]
				b.disabled = true
			elif spiel.geld < karte["preis"]:
				b.disabled = true
		b.custom_minimum_size = Vector2(0, 56)
		spalte.add_child(b)


func zeige_karten() -> void:
	_oeffne(karten_fenster)


func _baue_auftraege() -> void:
	var teile := _fenster("Aufträge")
	auftraege_fenster = teile[0]
	auftraege_liste = teile[1]


func _auftraege_zustand() -> String:
	return JSON.stringify([spiel.level, spiel.xp, spiel.auftraege])


func auftraege_neu_fuellen() -> void:
	_auftraege_stand = _auftraege_zustand()
	for kind in auftraege_liste.get_children().slice(1):
		kind.queue_free()
	# Zoo-Level mit Fortschrittsbalken
	var bedarf := TierDaten.xp_fuer_level(spiel.level)
	var lv := _label("Zoo-Level %d   –   %d von %d Erfahrung" % [spiel.level, spiel.xp, bedarf], 24)
	lv.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	auftraege_liste.add_child(lv)
	var balken := ProgressBar.new()
	balken.custom_minimum_size = Vector2(760, 20)
	balken.show_percentage = false
	balken.max_value = bedarf
	balken.value = spiel.xp
	auftraege_liste.add_child(balken)
	var neu: Array = TierDaten.freischaltungen(spiel.level + 1)
	if spiel.level < TierDaten.MAX_LEVEL and not neu.is_empty():
		auftraege_liste.add_child(_label("Nächstes Level bringt: " + ", ".join(neu), 18))
	auftraege_liste.add_child(_label("Erfahrung gibt es für Gäste, gefangene Tiere und erledigte Aufträge.", 18))
	for i in spiel.auftraege.size():
		var a: Dictionary = spiel.auftraege[i]
		var kasten := PanelContainer.new()
		var stil := StyleBoxFlat.new()
		var fertig: bool = a["stand"] >= a["ziel"]
		stil.bg_color = Color(0.25, 0.4, 0.2) if fertig else Color(0.2, 0.28, 0.22)
		stil.set_corner_radius_all(12)
		stil.set_content_margin_all(10)
		kasten.add_theme_stylebox_override("panel", stil)
		auftraege_liste.add_child(kasten)
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 12)
		kasten.add_child(reihe)
		var spalte := VBoxContainer.new()
		spalte.custom_minimum_size = Vector2(560, 0)
		reihe.add_child(spalte)
		spalte.add_child(_label(a["text"], 22))
		var fort := _label("Fortschritt: %d / %d     Belohnung: %d $ und %d Erfahrung" % [a["stand"], a["ziel"], a["geld"], a["xp"]], 18)
		fort.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if fertig else Color(0.8, 0.85, 0.8))
		spalte.add_child(fort)
		var index: int = i
		var b := _knopf("Abholen!" if fertig else "Läuft...", func():
			spiel.auftrag_abholen(index)
			auftraege_neu_fuellen())
		b.custom_minimum_size = Vector2(170, 60)
		b.disabled = not fertig
		reihe.add_child(b)


func _baue_markt() -> void:
	var teile := _fenster("Markt")
	markt_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	inhalt.add_child(_label("Verkaufe Tiere aus deiner Kiste, die du nicht mehr brauchst.\nTiere im Gehege kannst du verkaufen, wenn du auf das Gehege tippst.", 20))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	markt_liste = VBoxContainer.new()
	markt_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(markt_liste)


func markt_neu_fuellen() -> void:
	for kind in markt_liste.get_children():
		kind.queue_free()
	if spiel.kiste.is_empty():
		markt_liste.add_child(_label("Deine Kiste ist leer. Es gibt nichts zu verkaufen."))
		return
	# Gleiche Tiere zusammenfassen
	var anzahl := {}
	for art in spiel.kiste:
		anzahl[art] = anzahl.get(art, 0) + 1
	for art in anzahl:
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 12)
		reihe.add_child(_tier_bild(art, Vector2(80, 64), 1.5))
		var s := TierDaten.seltenheit_von(art)
		var text := _label("%s  x%d\n%s, je %d $" % [TierDaten.name_von(art), anzahl[art], TierDaten.SELTENHEIT_NAMEN[s], TierDaten.preis_von(art)])
		text.add_theme_color_override("font_color", TierDaten.SELTENHEIT_FARBEN[s])
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_child(text)
		var art_kopie: String = art
		var eins := _knopf("1 verkaufen", func():
			spiel.tier_verkaufen(art_kopie, 1)
			markt_neu_fuellen())
		eins.custom_minimum_size = Vector2(170, 60)
		reihe.add_child(eins)
		if anzahl[art] > 1:
			var alle := _knopf("Alle verkaufen", func():
				spiel.tier_verkaufen(art_kopie, 999)
				markt_neu_fuellen())
			alle.custom_minimum_size = Vector2(190, 60)
			reihe.add_child(alle)
		else:
			var platz := Control.new()
			platz.custom_minimum_size = Vector2(190, 60)
			reihe.add_child(platz)
		markt_liste.add_child(reihe)


func _baue_brut() -> void:
	var teile := _fenster("Brutstation")
	brut_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	inhalt.add_child(_label("Setze 2 Tiere derselben Art aus der Kiste in ein Nest.\nSie bekommen immer wieder Babys, die in deine Kiste kommen.", 20))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	brut_liste = VBoxContainer.new()
	brut_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brut_liste.add_theme_constant_override("separation", 14)
	scroll.add_child(brut_liste)


func _brut_zustand() -> String:
	return JSON.stringify([spiel.kiste.size(), spiel.geld >= 1000, spiel.geld >= 3000,
		spiel.nester.map(func(n): return [n["offen"], n["art"]])])


func brut_neu_fuellen() -> void:
	_brut_stand = _brut_zustand()
	brut_anzeigen.clear()
	for kind in brut_liste.get_children():
		kind.queue_free()
	# Welche Paare gibt es in der Kiste?
	var anzahl := {}
	for art in spiel.kiste:
		anzahl[art] = anzahl.get(art, 0) + 1
	var paare: Array = []
	for art in anzahl:
		if anzahl[art] >= 2:
			paare.append(art)
	for i in spiel.nester.size():
		var nest: Dictionary = spiel.nester[i]
		var kasten := PanelContainer.new()
		var stil := StyleBoxFlat.new()
		stil.bg_color = Color(0.2, 0.28, 0.22)
		stil.set_corner_radius_all(12)
		stil.set_content_margin_all(12)
		kasten.add_theme_stylebox_override("panel", stil)
		brut_liste.add_child(kasten)
		var spalte := VBoxContainer.new()
		kasten.add_child(spalte)
		var nr: int = i
		if not nest["offen"]:
			var reihe := HBoxContainer.new()
			spalte.add_child(reihe)
			var l := _label("Nest %d  –  noch gesperrt" % (i + 1))
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reihe.add_child(l)
			var preis: int = TierDaten.NEST_PREISE[i]
			var b := _knopf("Kaufen: %d $" % preis, func():
				spiel.nest_freischalten(nr)
				brut_neu_fuellen())
			b.custom_minimum_size = Vector2(220, 56)
			b.disabled = spiel.geld < preis or (i > 0 and not spiel.nester[i - 1]["offen"]) or spiel.level < TierDaten.NEST_LEVEL[i]
			if spiel.level < TierDaten.NEST_LEVEL[i]:
				b.text = "Ab Zoo-Level %d" % TierDaten.NEST_LEVEL[i]
			reihe.add_child(b)
		elif nest["art"] != "":
			var art: String = nest["art"]
			var reihe := HBoxContainer.new()
			reihe.add_theme_constant_override("separation", 12)
			spalte.add_child(reihe)
			reihe.add_child(_tier_bild(art, Vector2(70, 60), 1.3))
			reihe.add_child(_tier_bild(art, Vector2(70, 60), 1.3))
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reihe.add_child(info)
			info.add_child(_label("Nest %d: %s-Paar" % [i + 1, TierDaten.name_von(art)]))
			var balken := ProgressBar.new()
			balken.custom_minimum_size = Vector2(300, 22)
			balken.show_percentage = false
			balken.max_value = TierDaten.brutzeit_von(art)
			info.add_child(balken)
			var zeit := _label("", 18)
			info.add_child(zeit)
			brut_anzeigen.append([nr, balken, zeit])
			var zurueck := _knopf("Paar zurück\nin die Kiste", func():
				spiel.brut_beenden(nr)
				brut_neu_fuellen())
			zurueck.custom_minimum_size = Vector2(200, 64)
			reihe.add_child(zurueck)
		else:
			spalte.add_child(_label("Nest %d  –  frei" % (i + 1)))
			if paare.is_empty():
				spalte.add_child(_label("Du hast kein Paar in der Kiste. Fange 2 Tiere derselben Art\noder hole sie über das Gehege in die Kiste.", 18))
			else:
				var raster := GridContainer.new()
				raster.columns = 3
				raster.add_theme_constant_override("h_separation", 8)
				raster.add_theme_constant_override("v_separation", 8)
				spalte.add_child(raster)
				for art in paare:
					var art_kopie: String = art
					var b := _knopf("%s (%d)" % [TierDaten.name_von(art), anzahl[art]], func():
						spiel.brut_starten(nr, art_kopie)
						brut_neu_fuellen())
					b.custom_minimum_size = Vector2(250, 56)
					raster.add_child(b)
	_brut_anzeigen_aktualisieren()


func _brut_anzeigen_aktualisieren() -> void:
	for eintrag in brut_anzeigen:
		var nest: Dictionary = spiel.nester[eintrag[0]]
		if nest["art"] == "":
			continue
		var gesamt: float = TierDaten.brutzeit_von(nest["art"])
		eintrag[1].value = gesamt - nest["rest"]
		eintrag[2].text = "Nächstes Baby in %d Sekunden" % ceili(nest["rest"])


func _baue_kiste() -> void:
	var teile := _fenster("Transportkiste")
	kiste_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	inhalt.add_child(_label("Gefangene Tiere warten hier, bis du sie in ein Gehege setzt.", 20))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	kiste_liste = VBoxContainer.new()
	kiste_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(kiste_liste)


func kiste_neu_fuellen() -> void:
	for kind in kiste_liste.get_children():
		kind.queue_free()
	if spiel.kiste.is_empty():
		kiste_liste.add_child(_label("Die Kiste ist leer. Starte eine Expedition!"))
		return
	for i in spiel.kiste.size():
		var art: String = spiel.kiste[i]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 16)
		reihe.add_child(_tier_bild(art, Vector2(90, 70), 1.6))
		var s := TierDaten.seltenheit_von(art)
		var text := _label("%s  (%s)\nLebt in: %s" % [TierDaten.name_von(art), TierDaten.SELTENHEIT_NAMEN[s], TierDaten.biom_name(art)])
		text.add_theme_color_override("font_color", TierDaten.SELTENHEIT_FARBEN[s])
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_child(text)
		var index: int = i
		var b := _knopf("Einsetzen", func(): spiel.tier_zum_einsetzen(index))
		b.custom_minimum_size = Vector2(160, 64)
		if not spiel.freigeschaltet[TierDaten.biom_von(art)]:
			b.text = "Karte\ngesperrt"
			b.disabled = true
		reihe.add_child(b)
		kiste_liste.add_child(reihe)


func _baue_album() -> void:
	var teile := _fenster("Tier-Album")
	album_fenster = teile[0]
	album_titel = teile[2]
	var inhalt: VBoxContainer = teile[1]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(920, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	album_raster = VBoxContainer.new()
	album_raster.add_theme_constant_override("separation", 10)
	scroll.add_child(album_raster)


func album_neu_fuellen() -> void:
	for kind in album_raster.get_children():
		kind.queue_free()
	var zaehler := 0
	for b in TierDaten.GEBIETE.size():
		var liste: Array = TierDaten.GEBIETE[b]["tiere"]
		var bekannt_hier := 0
		for art in liste:
			if spiel.entdeckt.has(art):
				bekannt_hier += 1
		zaehler += bekannt_hier
		var kopf := "%s:  %d von %d" % [TierDaten.KARTEN[b]["name"], bekannt_hier, liste.size()]
		if spiel.album_belohnt[b]:
			kopf += "   –   Komplett! Goldenes Tier erhalten"
		else:
			kopf += "   –   Belohnung: goldenes Tier + %d $" % spiel.ALBUM_BELOHNUNG
		var kopf_label := _label(kopf, 22)
		kopf_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if spiel.album_belohnt[b] else Color(0.8, 0.95, 0.8))
		album_raster.add_child(kopf_label)
		var raster := GridContainer.new()
		raster.columns = 5
		raster.add_theme_constant_override("h_separation", 12)
		album_raster.add_child(raster)
		for art in liste:
			var bekannt: bool = spiel.entdeckt.has(art)
			var zelle := VBoxContainer.new()
			zelle.custom_minimum_size = Vector2(170, 0)
			zelle.add_child(_tier_bild(art, Vector2(170, 76), 1.9, not bekannt))
			var s := TierDaten.seltenheit_von(art)
			var text := _label(TierDaten.name_von(art) if bekannt else "???", 17)
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			text.add_theme_color_override("font_color", TierDaten.SELTENHEIT_FARBEN[s] if bekannt else Color(0.5, 0.5, 0.5))
			zelle.add_child(text)
			raster.add_child(zelle)
	album_titel.text = "Tier-Album: %d von %d Arten entdeckt" % [zaehler, TierDaten.TIERE.size()]


func _baue_info() -> void:
	var teile := _fenster("Gehege")
	info_fenster = teile[0]
	info_titel = teile[2]
	info_liste = teile[1]


func zeige_gehege_info(nummer: int) -> void:
	var welt = spiel.welt
	var tiere: Array = welt.gehege[nummer]["tiere"]
	for kind in info_liste.get_children().slice(1):
		kind.queue_free()
	info_titel.text = "Gehege: %d von %d Plätzen belegt" % [tiere.size(), welt.GEHEGE_PLAETZE]
	if not welt.gehege_sichtbar(nummer):
		var warnung := _label("Kein Weg führt hierher! Baue einen Weg bis an den Zaun,\ndamit Gäste die Tiere sehen können.", 20)
		warnung.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
		info_liste.add_child(warnung)
	if tiere.is_empty():
		info_liste.add_child(_label("Noch leer. Setze Tiere aus der Kiste hier ein."))
	else:
		# Tierglück und Pflege
		var g: Dictionary = welt.gehege[nummer]
		var gl: int = welt.glueck(nummer)
		var gl_reihe := HBoxContainer.new()
		gl_reihe.add_theme_constant_override("separation", 12)
		info_liste.add_child(gl_reihe)
		var gl_text := _label("Glück: %d %%   (Futter %d %%, Spielzeug %s, Deko +%d)" % [gl, roundi(g["futter"] * 100),
			"ja" if g["spielzeug"] else "nein", welt.deko_bei(nummer)], 20)
		gl_text.add_theme_color_override("font_color", Color(1.0 - gl / 100.0, 0.9, 0.3))
		gl_reihe.add_child(gl_text)
		var pflege := HBoxContainer.new()
		pflege.add_theme_constant_override("separation", 10)
		info_liste.add_child(pflege)
		var futter := _knopf("Füttern\n%d $" % (tiere.size() * TierDaten.FUTTER_PREIS), func():
			spiel.gehege_fuettern(nummer)
			zeige_gehege_info(nummer))
		futter.custom_minimum_size = Vector2(150, 60)
		pflege.add_child(futter)
		if not g["spielzeug"]:
			var spiel_knopf := _knopf("Spielzeug\n%d $" % TierDaten.SPIELZEUG_PREIS, func():
				spiel.gehege_spielzeug(nummer)
				zeige_gehege_info(nummer))
			spiel_knopf.custom_minimum_size = Vector2(150, 60)
			if spiel.level < TierDaten.SPIELZEUG_LEVEL:
				spiel_knopf.text = "Spielzeug\nab Level %d" % TierDaten.SPIELZEUG_LEVEL
				spiel_knopf.disabled = true
			pflege.add_child(spiel_knopf)
		if not g["automat"]:
			var automat := _knopf("Futterautomat\n%d $" % TierDaten.AUTOMAT_PREIS, func():
				spiel.gehege_automat(nummer)
				zeige_gehege_info(nummer))
			automat.custom_minimum_size = Vector2(190, 60)
			if spiel.level < TierDaten.AUTOMAT_LEVEL:
				automat.text = "Futterautomat\nab Level %d" % TierDaten.AUTOMAT_LEVEL
				automat.disabled = true
			pflege.add_child(automat)
		pflege.add_child(_label("Glückliche Tiere locken\nmehr Gäste an.", 17))
	for i in tiere.size():
		var tier: Dictionary = tiere[i]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 10)
		reihe.add_child(_tier_bild(tier["art"], Vector2(80, 60), 1.4))
		var s := TierDaten.seltenheit_von(tier["art"])
		var text := _label("%s\n%s, lockt +%d" % [TierDaten.name_von(tier["art"]), TierDaten.SELTENHEIT_NAMEN[s], TierDaten.SELTENHEIT_WERT[s]], 20)
		text.add_theme_color_override("font_color", TierDaten.SELTENHEIT_FARBEN[s])
		text.custom_minimum_size = Vector2(250, 0)
		reihe.add_child(text)
		var index: int = i
		var raus := _knopf("In die Kiste", func():
			spiel.tier_aus_gehege(nummer, index, false)
			zeige_gehege_info(nummer))
		raus.custom_minimum_size = Vector2(170, 56)
		reihe.add_child(raus)
		var weg := _knopf("Verkaufen\n%d $" % TierDaten.preis_von(tier["art"]), func():
			spiel.tier_aus_gehege(nummer, index, true)
			zeige_gehege_info(nummer))
		weg.custom_minimum_size = Vector2(150, 56)
		reihe.add_child(weg)
		info_liste.add_child(reihe)
	_oeffne(info_fenster)


func _baue_hilfe() -> void:
	var teile := _fenster("So spielst du")
	hilfe_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	var text := _label(
		"1.  Tippe auf \"Bauen\" und baue ein Gehege direkt neben einen Weg.\n" +
		"2.  Öffne die \"Kiste\" und setze deine Tiere ins Gehege.\n" +
		"3.  Gäste kommen durch den Eingang und zahlen Eintritt.\n" +
		"4.  Starte Expeditionen und tippe das Tier schnell an, um es zu fangen.\n" +
		"5.  Seltene Tiere locken viel mehr Gäste an!\n" +
		"6.  Unter \"Karten\" schaltest du neue Biome frei. Verbinde sie mit einem Weg bis zum Tor.\n" +
		"7.  Im \"Markt\" verkaufst du Tiere. Baue eine Brutstation, dort bekommen Tierpaare Babys.\n" +
		"8.  Füttere deine Tiere (Gehege antippen). Spielzeug und Deko machen sie glücklicher.\n" +
		"9.  Erledige \"Aufträge\" und sammle Erfahrung: Jedes Zoo-Level schaltet Neues frei.\n\n" +
		"Ziel: Sammle so viele verschiedene Tiere wie möglich.\n" +
		"Bildschirm: Mit einem Finger verschieben, mit zwei Fingern zoomen.", 22)
	inhalt.add_child(text)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 20)
	inhalt.add_child(reihe)
	var los := _knopf("Los geht's!", func(): hilfe_fenster.visible = false)
	los.custom_minimum_size = Vector2(220, 64)
	reihe.add_child(los)
	neu_knopf = _knopf("Neues Spiel", _neu_gedrueckt)
	neu_knopf.custom_minimum_size = Vector2(260, 64)
	reihe.add_child(neu_knopf)


func _neu_gedrueckt() -> void:
	if neu_knopf.text == "Neues Spiel":
		neu_knopf.text = "Wirklich? Nochmal!"
		return
	neu_knopf.text = "Neues Spiel"
	hilfe_fenster.visible = false
	spiel.neues_spiel()


## Die Brutstation öffnet sich nur, wenn sie im Zoo gebaut ist.
func zeige_brut() -> void:
	if not spiel.hat_brutstation():
		meldung("Baue zuerst eine Brutstation. Du findest sie im Baumenü (500 $).")
		return
	_oeffne(brut_fenster)


func zeige_hilfe() -> void:
	_oeffne(hilfe_fenster)


func _baue_fangen() -> void:
	var teile := _fenster("Ein wildes Tier!", false)
	fang_fenster = teile[0]
	fang_titel = teile[2]
	var inhalt: VBoxContainer = teile[1]
	fang_text = _label("", 22)
	inhalt.add_child(fang_text)
	fang_flaeche = Control.new()
	fang_flaeche.custom_minimum_size = Vector2(820, 340)
	fang_flaeche.clip_contents = true
	inhalt.add_child(fang_flaeche)
	var boden := ColorRect.new()
	boden.color = Color(0.3, 0.5, 0.25)
	boden.set_anchors_preset(Control.PRESET_FULL_RECT)
	boden.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fang_flaeche.add_child(boden)
	# Ein paar Büsche als Deko
	for i in 9:
		var busch := ColorRect.new()
		busch.color = Color(0.2, 0.4, 0.18)
		busch.size = Vector2(60 + (i * 37) % 50, 30 + (i * 23) % 30)
		busch.position = Vector2((i * 97) % 760, (i * 61) % 300)
		busch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fang_flaeche.add_child(busch)
	fang_ziel = Button.new()
	fang_ziel.flat = true
	fang_ziel.size = Vector2(130, 130)
	fang_ziel.focus_mode = Control.FOCUS_NONE
	fang_ziel.button_down.connect(_ziel_getroffen)
	fang_ziel.draw.connect(func():
		if fang_art == "":
			return
		var s := TierDaten.seltenheit_von(fang_art)
		var leuchten: Color = TierDaten.SELTENHEIT_FARBEN[s]
		leuchten.a = 0.35
		fang_ziel.draw_circle(fang_ziel.size / 2, fang_ziel.size.x * 0.46, leuchten)
		if fang_kontext.get("netz", false):
			# Netz-Kreis zeigt, dass das Fangen leichter ist
			fang_ziel.draw_arc(fang_ziel.size / 2, fang_ziel.size.x * 0.46, 0, TAU, 32, Color(1, 1, 1, 0.7), 3.0)
		var skala: float = 2.4 * fang_ziel.size.x / 130.0 / max(0.8, TierDaten.groesse_von(fang_art))
		TierDaten.zeichne_tier(fang_ziel, fang_art, fang_ziel.size / 2 + Vector2(0, 8), skala, fang_tempo.x < 0))
	fang_flaeche.add_child(fang_ziel)
	fang_ergebnis = HBoxContainer.new()
	fang_ergebnis.add_theme_constant_override("separation", 20)
	fang_ergebnis.alignment = BoxContainer.ALIGNMENT_CENTER
	inhalt.add_child(fang_ergebnis)
	fang_bild = Control.new()


const SPUREN_NAMEN := ["Kleine Spuren", "Mittlere Spuren", "Große Spuren", "Riesige Spuren"]


## Spuren lesen: Drei Fährten, große Spuren führen zu seltenen (aber schnellen) Tieren.
func starte_spurensuche(kandidaten: Array, gebiet_name: String, kontext: Dictionary) -> void:
	for f in fenster:
		f.visible = false
	fang_aktiv = false
	fang_kontext = kontext
	fang_gebiet = gebiet_name
	fang_titel.text = "Spuren lesen in: %s" % gebiet_name
	fang_text.text = "Welcher Fährte folgst du? Große Spuren führen zu seltenen Tieren, aber die sind schneller!"
	fang_flaeche.visible = false
	for kind in fang_ergebnis.get_children():
		kind.queue_free()
	for k in kandidaten:
		var art: String = k
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 230)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): starte_fangen(art, fang_gebiet, fang_kontext))
		b.draw.connect(_zeichne_spur.bind(b, art))
		fang_ergebnis.add_child(b)
	fang_fenster.visible = true


func _zeichne_spur(b: Button, art: String) -> void:
	var stufe := TierDaten.seltenheit_von(art)
	var zeit := Time.get_ticks_msec() / 1000.0
	var mitte := Vector2(b.size.x / 2, 0)
	# Raschelnder Busch oben
	var wackeln := sin(zeit * (6.0 + stufe * 3.0)) * (2.0 + stufe * 1.5)
	for i in 3:
		b.draw_circle(mitte + Vector2(-28 + i * 28 + wackeln, 52 - (i % 2) * 10), 26, Color(0.2, 0.45, 0.2))
	b.draw_circle(mitte + Vector2(wackeln * 0.5, 40), 18, Color(0.28, 0.55, 0.26))
	# Fußspuren: Größe und Anzahl zeigen die Seltenheit
	var groesse := 6.0 + stufe * 4.0
	for i in 4:
		var p := Vector2(b.size.x / 2 + (14 if i % 2 == 0 else -14), 175 - i * 26)
		b.draw_circle(p, groesse * 0.6, Color(0.25, 0.17, 0.1))
		for z in 3:
			b.draw_circle(p + Vector2(-groesse * 0.5 + z * groesse * 0.5, -groesse * 0.8), groesse * 0.22, Color(0.25, 0.17, 0.1))
	b.draw_string(ThemeDB.fallback_font, Vector2(0, b.size.y - 14), SPUREN_NAMEN[stufe],
		HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 20, TierDaten.SELTENHEIT_FARBEN[stufe])
	if TierDaten.variante(art) == "s":
		for i in 5:
			var w := zeit * 2.0 + TAU * i / 5.0
			var p := mitte + Vector2(cos(w) * 50, 45 + sin(w) * 22)
			b.draw_line(p - Vector2(5, 0), p + Vector2(5, 0), Color.WHITE, 2)
			b.draw_line(p - Vector2(0, 5), p + Vector2(0, 5), Color.WHITE, 2)
		b.draw_string(ThemeDB.fallback_font, Vector2(0, 96), "Es glitzert!", HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 18, Color(1, 1, 0.7))
	b.queue_redraw()


func starte_fangen(art: String, gebiet_name: String, kontext := {}) -> void:
	for f in fenster:
		f.visible = false
	fang_kontext = kontext
	fang_art = art
	var netz: bool = kontext.get("netz", false)
	fang_rest = FANG_ZEIT + (3.0 if netz else 0.0)
	fang_aktiv = true
	fang_titel.text = ("Tägliche Expedition: %s!" if kontext.get("taeglich", false) else "Ein wildes Tier in: %s!") % gebiet_name
	fang_ziel.visible = true
	fang_flaeche.visible = true
	fang_ziel.size = Vector2(180, 180) if netz else Vector2(130, 130)
	fang_ziel.position = (fang_flaeche.custom_minimum_size - fang_ziel.size) / 2
	var tempo: float = TierDaten.SELTENHEIT_TEMPO[TierDaten.seltenheit_von(art)]
	if netz:
		tempo *= 0.65
	fang_tempo = Vector2.RIGHT.rotated(randf() * TAU) * tempo
	fang_richtungswechsel = 1.0
	for kind in fang_ergebnis.get_children():
		kind.queue_free()
	fang_fenster.visible = true
	_fang_text_aktualisieren()


func _fang_text_aktualisieren() -> void:
	var extras := ""
	if fang_kontext.get("netz", false):
		extras += "   Netz!"
	if spiel.serie > 0:
		extras += "   Serie x%d" % spiel.serie
	fang_text.text = "Tippe das Tier schnell an!   Noch %.1f Sekunden%s" % [max(fang_rest, 0.0), extras]


func _ziel_getroffen() -> void:
	if not fang_aktiv:
		return
	fang_aktiv = false
	fang_ziel.visible = false
	fang_flaeche.visible = false
	var ergebnis: Dictionary = spiel.tier_gefangen(fang_art, fang_kontext)
	var s := TierDaten.seltenheit_von(fang_art)
	fang_titel.text = "Gefangen!"
	var text := "Du hast gefangen: %s  –  %s" % [TierDaten.name_von(fang_art), TierDaten.SELTENHEIT_NAMEN[s]]
	if TierDaten.variante(fang_art) == "s":
		text += "\nEs schimmert! Lockt 4x so viele Gäste an."
	if ergebnis["neu"]:
		text += "\nNeu im Album!"
	text += "\nSerie: x%d  (seltene Tiere werden wahrscheinlicher)" % ergebnis["serie"]
	if ergebnis["belohnung"] != "":
		text += "\nAlbum %s komplett! Belohnung: %s und %d $!" % [TierDaten.biom_name(fang_art),
			TierDaten.name_von(ergebnis["belohnung"]), spiel.ALBUM_BELOHNUNG]
	fang_text.text = text
	var bild := _tier_bild(fang_art, Vector2(200, 130), 3.0)
	fang_ergebnis.add_child(bild)
	var einsetzen := _knopf("Jetzt einsetzen", func():
		fang_fenster.visible = false
		spiel.tier_zum_einsetzen(spiel.kiste.find(fang_art)))
	einsetzen.custom_minimum_size = Vector2(240, 70)
	fang_ergebnis.add_child(einsetzen)
	var spaeter := _knopf("In die Kiste", func(): fang_fenster.visible = false)
	spaeter.custom_minimum_size = Vector2(220, 70)
	fang_ergebnis.add_child(spaeter)


func _fang_verpasst() -> void:
	fang_aktiv = false
	fang_ziel.visible = false
	fang_flaeche.visible = false
	var hatte_serie: int = spiel.serie
	spiel.fang_verpasst(fang_kontext)
	fang_titel.text = "Entkommen!"
	var text := "Schade, %s war zu schnell." % TierDaten.name_von(fang_art)
	if hatte_serie > 0:
		text += "\nDeine Serie von %d ist vorbei." % hatte_serie
	if fang_kontext.get("taeglich", false):
		text += "\nDie tägliche Expedition kannst du heute nochmal versuchen."
	fang_text.text = text
	var ok := _knopf("OK", func(): fang_fenster.visible = false)
	ok.custom_minimum_size = Vector2(200, 70)
	fang_ergebnis.add_child(ok)


# ---------------------------------------------------------------- Laufend

func _process(delta: float) -> void:
	if meldung_zeit > 0.0:
		meldung_zeit -= delta
		if meldung_zeit <= 0.0:
			meldung_box.visible = false
	if brut_fenster and brut_fenster.visible:
		if _brut_zustand() != _brut_stand:
			brut_neu_fuellen()
		else:
			_brut_anzeigen_aktualisieren()
	if fang_aktiv:
		fang_rest -= delta
		fang_richtungswechsel -= delta
		if fang_richtungswechsel <= 0.0:
			fang_richtungswechsel = randf_range(0.5, 1.3)
			fang_tempo = fang_tempo.rotated(randf_range(-1.5, 1.5))
		var pos := fang_ziel.position + fang_tempo * delta
		var grenze := fang_flaeche.size - fang_ziel.size
		if pos.x < 0 or pos.x > grenze.x:
			fang_tempo.x = -fang_tempo.x
		if pos.y < 0 or pos.y > grenze.y:
			fang_tempo.y = -fang_tempo.y
		fang_ziel.position = pos.clamp(Vector2.ZERO, grenze)
		fang_ziel.queue_redraw()
		_fang_text_aktualisieren()
		if fang_rest <= 0.0:
			_fang_verpasst()


func aktualisieren() -> void:
	var welt = spiel.welt
	geld_label.text = "Geld: %d $" % spiel.geld
	var anzahl := 0
	var gaeste_jetzt := 0
	for w in spiel.welten:
		gaeste_jetzt += w.gaeste.size()
		for nummer in w.gehege:
			anzahl += w.gehege[nummer]["tiere"].size()
	gaeste_label.text = "Gäste: %d" % gaeste_jetzt
	tiere_label.text = "Tiere: %d   Arten: %d/%d" % [anzahl, spiel.entdeckt.size(), TierDaten.TIERE.size()]
	attr_label.text = "Beliebtheit: %d" % spiel.beliebtheit_gesamt()
	level_label.text = "Level %d  (%d %%)" % [spiel.level, floori(100.0 * spiel.xp / TierDaten.xp_fuer_level(spiel.level))]
	sterne_bild.queue_redraw()
	var fertig: int = spiel.auftraege_fertig()
	auftraege_knopf.text = "Aufträge\n(%d fertig!)" % fertig if fertig > 0 else "Aufträge"
	for id in bau_level:
		var b: Button = bau_knoepfe[id]
		var gesperrt: bool = spiel.level < bau_level[id]
		var daten := TierDaten.bau_daten(id)
		if b.disabled != gesperrt or b.get_meta("info").text == "":
			b.disabled = gesperrt
			var groesse: int = daten["groesse"]
			b.get_meta("info").text = ("ab Level %d" % bau_level[id]) if gesperrt else ("%d $  ·  %dx%d" % [daten["preis"], groesse, groesse])
			b.get_meta("bild").queue_redraw()
	if auftraege_fenster.visible and _auftraege_zustand() != _auftraege_stand:
		auftraege_neu_fuellen()
	karte_label.text = TierDaten.KARTEN[spiel.aktive_karte]["name"]
	if not spiel.karte_verbunden(spiel.aktive_karte):
		karte_label.text += " (nicht verbunden!)"
		karte_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4))
	else:
		karte_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6))
	kiste_knopf.text = "Kiste\n(%d)" % spiel.kiste.size()
	for i in expedition_knoepfe.size():
		var kosten: int = TierDaten.GEBIETE[i]["kosten"]
		var offen: bool = spiel.freigeschaltet[i]
		expedition_knoepfe[i].disabled = not offen or fang_aktiv or spiel.geld < kosten
		expedition_knoepfe[i].text = "Starten" if offen else "Gesperrt"
	if expedition_fenster.visible:
		serie_label.text = "Fang-Serie: x%d  –  seltene Tiere %d %% häufiger. Ein Fehlgriff setzt die Serie zurück." % [spiel.serie, roundi((spiel.serien_bonus() - 1.0) * 100.0)]
		koeder_schalter.set_pressed_no_signal(spiel.koeder_an)
		koeder_schalter.text = "Köder benutzen (%d)" % spiel.koeder
		netz_schalter.set_pressed_no_signal(spiel.netz_an)
		netz_schalter.text = "Netz benutzen (%d)" % spiel.netze
		var frei: bool = spiel.taegliche_verfuegbar()
		taeglich_knopf.disabled = not frei or fang_aktiv
		taeglich_knopf.text = "Los!" if frei else "Morgen wieder"


func _oeffne(f: Control) -> void:
	for anderes in fenster:
		if anderes != fang_fenster or not fang_aktiv:
			anderes.visible = false
	if fang_fenster.visible:
		return
	if f == kiste_fenster:
		kiste_neu_fuellen()
	elif f == auftraege_fenster:
		auftraege_neu_fuellen()
	elif f == markt_fenster:
		markt_neu_fuellen()
	elif f == brut_fenster:
		brut_neu_fuellen()
	elif f == karten_fenster:
		karten_neu_fuellen()
	elif f == album_fenster:
		album_neu_fuellen()
	elif f == expedition_fenster:
		for i in expedition_tierlisten.size():
			var namen := []
			for art in TierDaten.GEBIETE[i]["tiere"]:
				namen.append(TierDaten.name_von(art) if spiel.entdeckt.has(art) else "???")
			expedition_tierlisten[i].text = "Tiere: " + ", ".join(namen)
			if not spiel.freigeschaltet[i]:
				expedition_tierlisten[i].text = "Gesperrt: Schalte die Karte unter \"Karten\" frei."
	f.visible = true


func schliesse_fenster() -> void:
	for f in fenster:
		if f != fang_fenster:
			f.visible = false


func meldung(text: String, dauer := 3.0) -> void:
	meldung_label.text = text
	meldung_box.visible = true
	meldung_zeit = dauer


func modus_anzeigen(modus: String) -> void:
	var im_baumenue: bool = modus in spiel.BAU_MODI
	modus_knoepfe["ansehen"].set_pressed_no_signal(modus == "ansehen")
	modus_knoepfe["bauen"].set_pressed_no_signal(im_baumenue)
	bau_leiste.visible = im_baumenue
	werkzeug_leiste.visible = im_baumenue
	# Beim Auswählen eines Baus den passenden Reiter zeigen
	if bau_knoepfe.has(modus) and bau_level.has(modus) and bau_knoepfe[modus].get_meta("kategorie") != bau_kategorie:
		bau_kategorie_zeigen(bau_knoepfe[modus].get_meta("kategorie"))
	for m in bau_knoepfe:
		bau_knoepfe[m].set_pressed_no_signal(m == modus)
	hinweis_label.offset_bottom = -268.0 if im_baumenue else -100.0
	hinweis_label.offset_top = hinweis_label.offset_bottom - 30.0
	match modus:
		"bauen":
			hinweis_label.text = "Baumenü: Tippe auf Gebautes, um es auszuwählen. Dann tippe dorthin, wo es hin soll, oder ziehe es."
		"essen", "merch":
			hinweis_label.text = "Tippe auf eine freie Wiese neben einem Weg. Nochmal tippen zum Bauen."
		"blumen", "bank", "brunnen", "statue":
			hinweis_label.text = "Tippe neben ein Gehege. Nochmal tippen zum Bauen. Deko macht die Tiere glücklicher."
		"brut":
			hinweis_label.text = "Tippe auf eine freie Wiese (3x3). Nochmal tippen zum Bauen."
		"ansehen":
			hinweis_label.text = "Tippe auf ein Gehege, um die Tiere anzusehen."
		"weg":
			hinweis_label.text = "Wische über die Wiese, um Wege zu bauen."
		"gehege":
			hinweis_label.text = "Tippe auf eine freie Wiese neben einem Weg."
		"abriss":
			hinweis_label.text = "Tippe auf Weg, Gehege, Stand oder Baum zum Abreißen (halbes Geld zurück)."
		"einsetzen":
			hinweis_label.text = "Tippe auf ein Gehege mit grünem Rahmen, um das Tier einzusetzen."


## Liegt dieser Bildschirmpunkt auf der Oberfläche (dann nicht in die Welt tippen)?
func ist_ueber_ui(pos: Vector2) -> bool:
	for f in fenster:
		if f.visible:
			return true
	if bau_leiste.visible and bau_leiste.get_global_rect().has_point(pos):
		return true
	if werkzeug_leiste.visible and werkzeug_leiste.get_global_rect().has_point(pos):
		return true
	return obere_leiste.get_global_rect().has_point(pos) or untere_leiste.get_global_rect().has_point(pos)
