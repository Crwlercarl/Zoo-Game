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
var reparatur_fenster: Control
var safari_fenster: Control
var safari_inhalt: VBoxContainer
var safari_nummer := -1
var _safari_neu := 0.0
var reparatur_inhalt: VBoxContainer
var pruefer_fenster: Control
var pruefer_inhalt: VBoxContainer
var zoo_fenster: Control
var zoo_inhalt: VBoxContainer
var zoo_reiter := {}
var zoo_tab := "finanzen"
var _zoo_stand := ""
var auftraege_liste: VBoxContainer
var _auftraege_stand := ""
var bau_level := {} # Bau-Id -> benötigtes Level
var _bau_gewischt := false
var _wisch_start := 0.0
var _wisch_scroll := 0
var markt_fenster: Control
var markt_liste: VBoxContainer
var info_nummer := -1 # welches Gehege im Gehege-Fenster gezeigt wird
var info_brut_text: Label
var info_brut_balken: ProgressBar
var _info_stand := "" # merkt sich, ob sich im Gehege etwas geändert hat
var karten_fenster: Control
var karten_raster: GridContainer
var skills_fenster: Control
var skills_kopf: Label
var skills_spalten: BoxContainer
var skills_knopf: Button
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
# Gehege gestalten
var gestalten_leiste: PanelContainer
var gestalten_text: Label
var gestalten_wert: Label
var gestalten_scroll: ScrollContainer
var gestalten_knoepfe := {} # Werkzeug -> Knopf
var gestalten_reiter := {}
var gestalten_vorlage: Button
var gestalten_kategorie := "boden"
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
var tier_koeder_knoepfe: Array[Button] = [] # Köder kaufen, je Seltenheit
var koeder_wahl_knoepfe: Array[Button] = [] # ohne, Häufig, Selten, Sehr selten, Legendär
var reittier_fenster: Control
var reittier_titel: Label
var reittier_liste: GridContainer
var reittier_gebiet := 0
var reittier_taeglich := false
var ritt: Control # der Lasso-Ritt (ritt.gd)
var taeglich_knopf: Button
var fang_rest := 0.0
var fang_tempo := Vector2.ZERO
var fang_aktiv := false
var fang_richtungswechsel := 0.0

# Wetter und Uhrzeit oben links
var wetter_knopf: Button
var wetter_bild: Control

# Angeln
var angel_knopf: Button
var angel_liste: Label
var angel_fenster: Control
var angel_titel: Label
var angel_text: Label
var angel_flaeche: Button
var angel_ergebnis: HBoxContainer
var angel_art := ""
var angel_kontext := {}
var angel_phase := "" # "warten", "biss", "drill" oder "" (kein Angeln)
var angel_warten := 0.0
var angel_biss := 0.0
var angel_distanz := 100.0
var angel_spannung := 0.0
var angel_halten := false
var angel_zieht := 0.0 # solange > 0 zieht der Fisch besonders stark
var angel_zieh_timer := 2.0
var angel_zu_frueh := 0.0

# Aquariat (Innenansicht)
var aq_fenster: Control
var haus_fenster: Control
var entwurf_leiste: PanelContainer
var entwurf_text: Label
var entwurf_bauen: Button
var haus_titel: Label
var haus_info: Label
var haus_plaetze: Array = [] # Knöpfe für die 8 Terrarien/Beete
var haus_laden: HBoxContainer
var haus_nummer := -1
var _haus_leeren_wahl := -1 # zweimal tippen = frei machen
var _haus_timer := 0.0
var _umriss: ShaderMaterial
var abdunkeln: ColorRect # dunkelt die Welt ab, solange ein Fenster offen ist
var arten_label: Label
var level_balken: ProgressBar
var expedition_raster: GridContainer
var karten_scroll: ScrollContainer
var skills_scroll: ScrollContainer
var hilfe_scroll: ScrollContainer
var hilfe_raster: GridContainer
var haus_raster: GridContainer
var haus_scroll: ScrollContainer
var zoo_spalte: VBoxContainer # hier hinein kommen die Zeilen im Finanz-Fenster
var info_scroll: ScrollContainer
var aq_hinten: Control
var aq_nummer := -1
var aq_titel: Label
var aq_info: Label
var aq_becken: Array[Button] = []
var aq_eimer_label: Label
var aq_popup: Control
var aq_popup_titel: Label
var aq_popup_liste: VBoxContainer
var aq_popup_becken := -1
var aq_raster: GridContainer

# Hochformat: Leisten brechen in mehrere Reihen um, Fenster werden passend verkleinert
var hochformat := false
var titel_bildschirm: Control
var _wartende_meldung: Array = []
var _geld_anzeige := -1.0 # zählt sichtbar zum echten Geld hoch
var _geld_puls := 0.0
var konfetti_ebene: Control
var _konfetti: Array = []
var leisten_symbole: Array[Control] = []
var album_spalten := 5
var album_scroll: ScrollContainer
var umbruch_labels: Array[Label] = []


func _ready() -> void:
	layer = 2 # über dem Wetter (Ebene 1)
	wurzel = Control.new()
	wurzel.set_anchors_preset(Control.PRESET_FULL_RECT)
	wurzel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wurzel.theme = Stil.theme()
	add_child(wurzel)
	_baue_obere_leiste()
	_baue_untere_leiste()
	_baue_meldung()
	abdunkeln = ColorRect.new()
	abdunkeln.color = Color(0.12, 0.07, 0.02, 0.5)
	abdunkeln.set_anchors_preset(Control.PRESET_FULL_RECT)
	abdunkeln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	abdunkeln.visible = false
	wurzel.add_child(abdunkeln)
	_baue_expedition()
	_baue_karten()
	_baue_skills()
	_baue_markt()
	_baue_auftraege()
	var rt := _fenster("Kaputt!")
	reparatur_fenster = rt[0]
	reparatur_inhalt = rt[1]
	var st := _fenster("Safari-Ökosystem")
	safari_fenster = st[0]
	safari_inhalt = st[1]
	var pt := _fenster("Besuch vom Zoo-Prüfer")
	pruefer_fenster = pt[0]
	pruefer_inhalt = pt[1]
	_baue_zoo_fenster()
	_baue_kiste()
	_baue_album()
	_baue_info()
	_baue_hilfe()
	_baue_fangen()
	_baue_angeln()
	_baue_aquariat()
	_baue_haus()
	_baue_becken_popup()
	_baue_wetter_anzeige()
	_baue_reittier_wahl()
	ritt = preload("res://scripts/ritt.gd").new()
	ritt.spiel = spiel
	ritt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wurzel.add_child(ritt)
	_baue_konfetti()
	_baue_titel()
	get_tree().root.size_changed.connect(_bildschirm_geaendert)
	_bildschirm_geaendert()


# ---------------------------------------------------------------- Aufbau

func _knopf(text: String, aktion: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 70)
	b.pressed.connect(aktion)
	if text.begins_with("Verkaufen") or text.ends_with("verkaufen"):
		Stil.knopf_farbe(b, Stil.ORANGE)
	return b


## Menüpunkt der unteren Leiste: farbige Kachel mit Bild, darunter der Name
## (und ein roter Punkt mit Zahl, z.B. für die Kiste).
func _symbol_knopf(b: Button, symbol: String, farbe: Color) -> void:
	for zustand in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var leer := StyleBoxEmpty.new()
		leer.content_margin_top = 58
		b.add_theme_stylebox_override(zustand, leer)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.87, 0.4))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.87, 0.4))
	b.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.03, 0.9))
	b.add_theme_constant_override("outline_size", 6)
	var normal := Stil.knopf(farbe, false, 17)
	var gedrueckt := Stil.knopf(farbe.lightened(0.1), true, 17, Stil.GOLD)
	var bild := Control.new()
	bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.set_meta("symbol", symbol)
	bild.set_meta("zahl", 0)
	bild.draw.connect(func():
		var an := b.button_pressed or b.is_pressed()
		var r := Rect2(bild.size.x / 2.0 - 34, 0, 68, 60)
		(gedrueckt if an else normal).draw(bild.get_canvas_item(), r)
		Symbole.zeichne(bild, symbol, r.position + Vector2(34, 29.0 if an else 27.0), 1.26)
		var zahl: int = bild.get_meta("zahl")
		if zahl != 0:
			var p := Vector2(r.end.x - 4, 9)
			bild.draw_circle(p + Vector2(0, 2), 14, Color(0.2, 0.1, 0.0, 0.35))
			bild.draw_circle(p, 13.5, Color.WHITE, true, -1.0, true)
			bild.draw_circle(p, 11.5, Color(0.9, 0.2, 0.2), true, -1.0, true)
			var text := "!" if zahl < 0 else str(zahl)
			bild.draw_string(ThemeDB.fallback_font, p + Vector2(-14, 6), text, HORIZONTAL_ALIGNMENT_CENTER, 28, 17, Color.WHITE))
	b.add_child(bild)
	b.toggled.connect(func(_an): bild.queue_redraw())
	b.button_down.connect(bild.queue_redraw)
	b.button_up.connect(bild.queue_redraw)
	b.set_meta("symbol_bild", bild)
	leisten_symbole.append(bild)


## Kleines Symbol als eigenes Feld, z.B. neben einer Zahl.
func _symbol_bild(symbol: String, groesse := 30.0) -> Control:
	var bild := Control.new()
	bild.custom_minimum_size = Vector2(groesse, groesse)
	bild.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bild.draw.connect(func(): Symbole.zeichne(bild, symbol, bild.size / 2.0, groesse / 36.0))
	return bild


## Legt eine Zeile auf eine helle Karte.
func _karte(inhalt: Control, farbe := Stil.KARTE, rand := Stil.KARTE_RAND, abstand := 8) -> PanelContainer:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", Stil.karte(farbe, rand, abstand))
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.add_child(inhalt)
	return k


## Farbiger Rand je nach Seltenheit.
func _rand_farbe(stufe: int) -> Color:
	return Stil.KARTE_RAND if stufe <= 0 else TierDaten.SELTENHEIT_FARBEN[stufe].lerp(Stil.PAPIER, 0.25)


func _label(text: String, groesse := 22) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", groesse)
	return l


## Zeigt nur den Umriss: für Tiere, die man noch nicht entdeckt hat.
func _schatten_material() -> ShaderMaterial:
	if _umriss == null:
		var code := Shader.new()
		code.code = "shader_type canvas_item; void fragment() { COLOR.rgb = vec3(0.77, 0.67, 0.52); }"
		_umriss = ShaderMaterial.new()
		_umriss.shader = code
	return _umriss


## Ein kleines Bild, auf das ein Tier gezeichnet wird.
func _tier_bild(art: String, groesse: Vector2, skala: float, unbekannt := false) -> Control:
	var bild := Control.new()
	bild.custom_minimum_size = groesse
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unbekannt:
		bild.material = _schatten_material()
	bild.draw.connect(func():
		# Alle Tiere gleich groß zeigen, damit sie ins Bild passen
		var g: float = TierDaten.groesse_von(art)
		TierDaten.zeichne_tier(bild, art, bild.size / 2 + Vector2(0, 6), skala * 0.9 / g, false))
	return bild


## Erstellt ein Fenster in der Bildschirmmitte mit Titel und Schließen-Knopf.
func _fenster(titel: String, schliessbar := true) -> Array:
	var mitte := CenterContainer.new()
	mitte.set_anchors_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ist das Fenster größer als der Bildschirm, wächst es zu beiden Seiten (bleibt mittig)
	mitte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mitte.grow_vertical = Control.GROW_DIRECTION_BOTH
	mitte.visible = false
	wurzel.add_child(mitte)
	var panel := PanelContainer.new()
	mitte.add_child(panel)
	var inhalt := VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 12)
	panel.add_child(inhalt)
	var menue: Array = Stil.MENUE.get(Stil.FENSTER.get(titel, ""), ["", Stil.GRUEN])
	var leiste := PanelContainer.new()
	leiste.add_theme_stylebox_override("panel", Stil.titel(menue[1]))
	inhalt.add_child(leiste)
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 12)
	leiste.add_child(kopf)
	if menue[0] != "":
		kopf.add_child(_symbol_bild(menue[0], 46.0))
	var titel_label := _label(titel, 30)
	titel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titel_label.add_theme_color_override("font_color", Color.WHITE)
	titel_label.add_theme_color_override("font_outline_color", menue[1].darkened(0.55))
	titel_label.add_theme_constant_override("outline_size", 8)
	titel_label.custom_minimum_size.y = 50
	titel_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kopf.add_child(titel_label)
	if schliessbar:
		var zu := _knopf("", func(): mitte.visible = false)
		Stil.knopf_farbe(zu, Stil.ROT)
		zu.custom_minimum_size = Vector2(62, 54)
		zu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		zu.draw.connect(func(): Symbole.zeichne(zu, "kreuz", zu.size / 2.0 + Vector2(0, 1.0 if zu.is_pressed() else -2.0), 0.78))
		kopf.add_child(zu)
	fenster.append(mitte)
	return [mitte, inhalt, titel_label]


func _baue_obere_leiste() -> void:
	obere_leiste = PanelContainer.new()
	obere_leiste.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var stil := StyleBoxEmpty.new()
	stil.set_content_margin_all(8)
	obere_leiste.add_theme_stylebox_override("panel", stil)
	wurzel.add_child(obere_leiste)
	var reihe := HFlowContainer.new()
	reihe.alignment = FlowContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("h_separation", 8)
	reihe.add_theme_constant_override("v_separation", 6)
	obere_leiste.add_child(reihe)
	# Jede Zahl bekommt ihr eigenes Schild mit Symbol
	karte_label = _anzeige(reihe, "karte")
	geld_label = _anzeige(reihe, "muenze")
	gaeste_label = _anzeige(reihe, "gast")
	tiere_label = _anzeige(reihe, "pfote")
	arten_label = _anzeige(reihe, "album")
	attr_label = _anzeige(reihe, "herz")
	level_label = _anzeige(reihe, "stern")
	level_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	level_balken = ProgressBar.new()
	level_balken.custom_minimum_size = Vector2(64, 16)
	level_balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level_balken.show_percentage = false
	level_balken.max_value = 1.0
	level_balken.step = 0.01
	level_balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_label.get_parent().add_child(level_balken)
	# Fünf Sterne: zeigen, wie glücklich die Tiere im Zoo sind
	sterne_bild = Control.new()
	sterne_bild.custom_minimum_size = Vector2(118, 30)
	sterne_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sterne_bild.draw.connect(func():
		var voll: int = spiel.sterne()
		for i in 5:
			Symbole.zeichne(sterne_bild, "stern" if i < voll else "stern_leer", Vector2(12 + i * 23.5, 15), 0.64))
	var schild := PanelContainer.new()
	schild.add_theme_stylebox_override("panel", Stil.schild(12))
	schild.add_child(sterne_bild)
	reihe.add_child(schild)


## Ein Schild der oberen Leiste: Symbol und Text. Gibt den Text zurück.
func _anzeige(reihe: Control, symbol: String) -> Label:
	var schild := PanelContainer.new()
	schild.add_theme_stylebox_override("panel", Stil.schild(6))
	reihe.add_child(schild)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 6)
	schild.add_child(zeile)
	zeile.add_child(_symbol_bild(symbol, 30.0))
	var l := _label("", 21)
	l.add_theme_color_override("font_color", Color.WHITE)
	zeile.add_child(l)
	return l


func _baue_untere_leiste() -> void:
	untere_leiste = PanelContainer.new()
	untere_leiste.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	untere_leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	untere_leiste.add_theme_stylebox_override("panel", Stil.brett())
	wurzel.add_child(untere_leiste)
	var reihe := HFlowContainer.new()
	reihe.alignment = FlowContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("h_separation", 6)
	reihe.add_theme_constant_override("v_separation", 6)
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
	auftraege_knopf = _knopf("Aufträge", func(): _oeffne(auftraege_fenster))
	reihe.add_child(auftraege_knopf)
	reihe.add_child(_knopf("Album", func(): _oeffne(album_fenster)))
	skills_knopf = _knopf("Skills", func(): _oeffne(skills_fenster))
	reihe.add_child(skills_knopf)
	reihe.add_child(_knopf("Zoo", func(): _oeffne(zoo_fenster)))
	var hilfe := _knopf("?", func(): _oeffne(hilfe_fenster))
	hilfe.custom_minimum_size = Vector2(60, 76)
	reihe.add_child(hilfe)
	for kind in reihe.get_children():
		if kind is Button and Stil.MENUE.has(kind.text):
			var menue: Array = Stil.MENUE[kind.text]
			kind.custom_minimum_size = Vector2(98, 84)
			kind.add_theme_font_size_override("font_size", 18)
			_symbol_knopf(kind, menue[0], menue[1])
			if kind.text == "?":
				kind.text = "Hilfe"
	_baue_bau_leiste()
	_baue_gestalten_leiste()

	hinweis_label = _label("", 20)
	hinweis_label.add_theme_color_override("font_color", Color.WHITE)
	hinweis_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hinweis_label.offset_left = 20
	hinweis_label.offset_right = -20
	hinweis_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hinweis_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hinweis_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinweis_label.add_theme_color_override("font_outline_color", Color(0.2, 0.11, 0.04))
	hinweis_label.add_theme_constant_override("outline_size", 9)
	hinweis_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wurzel.add_child(hinweis_label)


## Das Baumenü: eine Leiste über der unteren Leiste mit allem, was man bauen kann.
const BAU_KATEGORIEN := [["wege", "Wege"], ["boden", "Boden"], ["gehege", "Gehege"], ["staende", "Stände"], ["deko", "Deko"], ["spezial", "Spezial"]]


func _baue_bau_leiste() -> void:
	bau_leiste = PanelContainer.new()
	bau_leiste.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bau_leiste.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bau_leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bau_leiste.position.y -= 98
	bau_leiste.visible = false
	bau_leiste.add_theme_stylebox_override("panel", Stil.fenster(16))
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
		r.set_meta("reiter", true)
		Stil.reiter(r)
		reiter.add_child(r)
		bau_reiter[id] = r
	# Kacheln, die sich seitlich wischen lassen
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1060, 116)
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
		b.custom_minimum_size = Vector2(152, 112)
		b.set_meta("kategorie", bau["kategorie"])
		Stil.kachel(b)
		var inhalt := VBoxContainer.new()
		inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inhalt.set_anchors_preset(Control.PRESET_FULL_RECT)
		inhalt.add_theme_constant_override("separation", 0)
		b.add_child(inhalt)
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(152, 60)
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
		info.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35)))
		inhalt.add_child(info)
		b.set_meta("info", info)
		b.set_meta("bild", bild)
		reihe.add_child(b)
		bau_knoepfe[modus] = b
		_wischbar(b, scroll)
	_baue_werkzeuge()
	bau_kategorie_zeigen("wege")


# ---------------------------------------------------------------- Gehege gestalten

## Leiste unten beim Gestalten: Wünsche der Tiere, Werkzeuge (Boden, Dinge, Entfernen).
func _baue_gestalten_leiste() -> void:
	gestalten_leiste = PanelContainer.new()
	gestalten_leiste.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	gestalten_leiste.grow_horizontal = Control.GROW_DIRECTION_BOTH
	gestalten_leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	gestalten_leiste.visible = false
	gestalten_leiste.add_theme_stylebox_override("panel", Stil.fenster(16))
	wurzel.add_child(gestalten_leiste)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 6)
	gestalten_leiste.add_child(spalte)
	# Oben: Wie gut passt das Gehege? Was wünschen sich die Tiere?
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 12)
	spalte.add_child(kopf)
	gestalten_wert = _label("", 26)
	gestalten_wert.custom_minimum_size.x = 150
	gestalten_wert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gestalten_wert.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kopf.add_child(gestalten_wert)
	gestalten_text = _label("", 17)
	gestalten_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gestalten_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gestalten_text.custom_minimum_size.x = 400
	kopf.add_child(gestalten_text)
	# Reiter und Knöpfe
	var reiter := HBoxContainer.new()
	reiter.add_theme_constant_override("separation", 6)
	spalte.add_child(reiter)
	for k in [["boden", "Boden"], ["objekt", "Dinge"]]:
		var id: String = k[0]
		var r := _knopf(k[1], func(): _gestalten_kategorie_zeigen(id))
		r.toggle_mode = true
		r.custom_minimum_size = Vector2(120, 46)
		r.add_theme_font_size_override("font_size", 19)
		Stil.reiter(r)
		reiter.add_child(r)
		gestalten_reiter[id] = r
	var weg := _knopf("Entfernen", func(): spiel.gestalten_werkzeug_setzen("entfernen"))
	weg.toggle_mode = true
	Stil.reiter(weg)
	weg.custom_minimum_size = Vector2(130, 46)
	weg.add_theme_font_size_override("font_size", 19)
	reiter.add_child(weg)
	gestalten_knoepfe["entfernen"] = weg
	var luecke := Control.new()
	luecke.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reiter.add_child(luecke)
	gestalten_vorlage = _knopf("Passend\neinrichten", func(): spiel.gestalten_vorlage())
	gestalten_vorlage.custom_minimum_size = Vector2(150, 46)
	gestalten_vorlage.add_theme_font_size_override("font_size", 16)
	reiter.add_child(gestalten_vorlage)
	var fertig := _knopf("Fertig", func(): spiel.gestalten_beenden())
	fertig.custom_minimum_size = Vector2(110, 46)
	fertig.add_theme_font_size_override("font_size", 19)
	reiter.add_child(fertig)
	# Werkzeuge zum Wischen
	gestalten_scroll = ScrollContainer.new()
	gestalten_scroll.custom_minimum_size = Vector2(1060, 108)
	gestalten_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gestalten_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	spalte.add_child(gestalten_scroll)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 8)
	gestalten_scroll.add_child(reihe)
	var liste: Array = []
	for typ in Gestaltung.BODEN_REIHE:
		liste.append(["boden", typ, Gestaltung.BODEN[typ]])
	for typ in Gestaltung.OBJEKT_REIHE:
		liste.append(["objekt", typ, Gestaltung.OBJEKTE[typ]])
	for eintrag in liste:
		var art: String = eintrag[0]
		var typ: String = eintrag[1]
		var daten: Dictionary = eintrag[2]
		var werkzeug := art + ":" + typ
		var b := _knopf("", func():
			if _bau_gewischt:
				_gestalten_knoepfe_markieren()
				return
			spiel.gestalten_werkzeug_setzen(werkzeug))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(122, 104)
		b.set_meta("kategorie", art)
		Stil.kachel(b)
		var inhalt := VBoxContainer.new()
		inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inhalt.set_anchors_preset(Control.PRESET_FULL_RECT)
		inhalt.add_theme_constant_override("separation", 0)
		b.add_child(inhalt)
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(122, 56)
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bild.draw.connect(func(): _gestalten_symbol(bild, art, typ))
		inhalt.add_child(bild)
		var name_label := _label(daten["name"], 16)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inhalt.add_child(name_label)
		var preis := _label("%d $" % daten["preis"], 15)
		preis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		preis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preis.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35)))
		inhalt.add_child(preis)
		b.set_meta("wunsch", name_label)
		reihe.add_child(b)
		gestalten_knoepfe[werkzeug] = b
		_wischbar(b, gestalten_scroll)
	_gestalten_kategorie_zeigen("boden")


func _gestalten_symbol(c: Control, art: String, typ: String) -> void:
	var m := c.size / 2.0
	if art == "boden":
		# Kleine schräge Bodenplatte wie im Zoo
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0.5), Vector2(-1, 0.5), m + Vector2(0, -24)))
		Gestaltung.zeichne_boden(c, typ, Rect2(0, 0, 34, 34), 3, 5, [true, true, true, true], 0.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		Gestaltung.zeichne_objekt(c, typ, m + Vector2(0, 22), 0.5, 0.0, 1)


func _gestalten_kategorie_zeigen(id: String) -> void:
	gestalten_kategorie = id
	for w in gestalten_knoepfe:
		var b: Button = gestalten_knoepfe[w]
		if b.has_meta("kategorie"):
			b.visible = b.get_meta("kategorie") == id
	gestalten_scroll.scroll_horizontal = 0
	# Ein passendes Werkzeug wählen, wenn das alte nicht in diesem Reiter liegt
	if not spiel.gestalten_werkzeug.begins_with(id + ":"):
		var erstes: String = (id + ":" + (Gestaltung.BODEN_REIHE[0] if id == "boden" else Gestaltung.OBJEKT_REIHE[0]))
		var w := gestalten_wunsch_werkzeug(id)
		spiel.gestalten_werkzeug_setzen(w if w != "" else erstes)
	_gestalten_knoepfe_markieren()


## Das erste gewünschte Ding/den ersten gewünschten Boden der Tierart als Werkzeug vorschlagen.
func gestalten_wunsch_werkzeug(id: String) -> String:
	var art: String = spiel.welt.gehege_art(spiel.welt.gestalten_gehege) if spiel.welt.gehege.has(spiel.welt.gestalten_gehege) else ""
	if art == "":
		return ""
	var w := Gestaltung.wuensche(art)
	var schluessel: Array = w["boden" if id == "boden" else "objekte"].keys()
	return (id + ":" + schluessel[0]) if not schluessel.is_empty() else ""


func _gestalten_knoepfe_markieren() -> void:
	for w in gestalten_knoepfe:
		gestalten_knoepfe[w].set_pressed_no_signal(w == spiel.gestalten_werkzeug)
	for id in gestalten_reiter:
		gestalten_reiter[id].set_pressed_no_signal(spiel.gestalten_werkzeug.begins_with(id + ":"))


## Was sich die Tiere wünschen, steht in der Liste ganz vorne.
func _gestalten_wuensche_nach_vorne() -> void:
	var welt = spiel.welt
	var art: String = welt.gehege_art(welt.gestalten_gehege) if welt.gehege.has(welt.gestalten_gehege) else ""
	var w: Dictionary = Gestaltung.wuensche(art) if art != "" else {"boden": {}, "objekte": {}}
	var reihe: Array = []
	for typ in Gestaltung.BODEN_REIHE:
		reihe.append(["boden:" + typ, w["boden"].has(typ)])
	for typ in Gestaltung.OBJEKT_REIHE:
		reihe.append(["objekt:" + typ, w["objekte"].has(typ)])
	var gewuenscht := reihe.filter(func(e): return e[1])
	var rest := reihe.filter(func(e): return not e[1])
	var pos := 0
	for e in gewuenscht + rest:
		var b: Button = gestalten_knoepfe[e[0]]
		b.get_parent().move_child(b, pos)
		pos += 1


func zeige_gestalten(nummer: int) -> void:
	for f in fenster:
		f.visible = false
	gestalten_leiste.visible = true
	untere_leiste.visible = false
	_gestalten_wuensche_nach_vorne()
	spiel.gestalten_werkzeug = ""
	_gestalten_kategorie_zeigen("boden")
	gestalten_aktualisieren()
	_leisten_anordnen()


func verstecke_gestalten() -> void:
	gestalten_leiste.visible = false
	untere_leiste.visible = true
	_leisten_anordnen()


## Text oben in der Leiste: Wünsche der Tiere, was schon passt, Preis der Vorlage.
func gestalten_aktualisieren() -> void:
	if not gestalten_leiste.visible:
		return
	_gestalten_knoepfe_markieren()
	var welt = spiel.welt
	var nummer: int = welt.gestalten_gehege
	if not welt.gehege.has(nummer):
		return
	var art: String = welt.gehege_art(nummer)
	var g: Dictionary = welt.gehege[nummer]
	var wunsch_boden := {}
	var wunsch_dinge := {}
	if art == "":
		gestalten_wert.text = "–"
		gestalten_wert.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.8, 0.8)))
		gestalten_text.text = "Noch keine Tiere im Gehege. Du kannst trotzdem schon gestalten. Wenn ein Tier einzieht, siehst du hier, was es sich wünscht."
		gestalten_vorlage.disabled = true
		gestalten_vorlage.text = "Passend\neinrichten"
	else:
		var b: Dictionary = Gestaltung.bewertung(g["boden"], g["objekte"], art, welt.gestaltbare_kacheln(nummer))
		var wert: int = b["wert"]
		gestalten_wert.text = "%d %%" % wert
		gestalten_wert.add_theme_color_override("font_color", Stil.tinte(Color(1.0 - wert / 100.0, 0.55 + wert / 250.0, 0.3)))
		var teile: Array = []
		for typ in b["boden"]:
			var ist: float = b["boden"][typ][0]
			var soll: float = b["boden"][typ][1]
			wunsch_boden[typ] = true
			teile.append("%s %s %d/%d %%" % ["✓" if ist >= soll - 0.03 else "✗", Gestaltung.BODEN[typ]["name"], roundi(ist * 100), roundi(soll * 100)])
		for typ in b["objekte"]:
			var ist: int = b["objekte"][typ][0]
			var soll: int = b["objekte"][typ][1]
			wunsch_dinge[typ] = true
			teile.append("%s %s %d/%d" % ["✓" if ist >= soll else "✗", Gestaltung.OBJEKTE[typ]["name"], ist, soll])
		gestalten_text.text = "%s wünscht sich:  %s\nPasst das Gehege gut, sind die Tiere glücklicher und locken mehr Gäste." % [TierDaten.TIERE[art]["name"], "   ".join(teile)]
		var v: Dictionary = welt.vorlage_fuer(nummer, art)
		var preis: int = Gestaltung.vorlage_preis(g["boden"], g["objekte"], v)
		gestalten_vorlage.disabled = preis == 0
		gestalten_vorlage.text = "Passend einrichten\n%d $" % preis if preis > 0 else "Passt schon\nperfekt"
	# Gewünschte Sachen in den Werkzeugen grün hervorheben
	for w in gestalten_knoepfe:
		var knopf: Button = gestalten_knoepfe[w]
		if not knopf.has_meta("wunsch"):
			continue
		var typ: String = w.get_slice(":", 1)
		var gewuenscht: bool = wunsch_boden.has(typ) if w.begins_with("boden:") else wunsch_dinge.has(typ)
		knopf.get_meta("wunsch").add_theme_color_override("font_color", Stil.tinte(Color(0.55, 1.0, 0.45) if gewuenscht else Color(1, 1, 1)))
		knopf.get_meta("wunsch").text = ("♥ " if gewuenscht else "") + (Gestaltung.BODEN[typ]["name"] if w.begins_with("boden:") else Gestaltung.OBJEKTE[typ]["name"])


## Runde Knöpfe am rechten Rand: Verschieben, Abreißen, Fertig.
func _baue_werkzeuge() -> void:
	werkzeug_leiste = VBoxContainer.new()
	werkzeug_leiste.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	werkzeug_leiste.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	werkzeug_leiste.grow_vertical = Control.GROW_DIRECTION_BOTH
	werkzeug_leiste.position.x -= 14
	werkzeug_leiste.position.y -= 88
	werkzeug_leiste.add_theme_constant_override("separation", 12)
	werkzeug_leiste.visible = false
	wurzel.add_child(werkzeug_leiste)
	for w in [["bauen", "Schieben", Stil.BLAU, "schieben"], ["abriss", "Abreißen", Stil.ROT, "abriss"], ["fertig", "Fertig", Stil.GRUEN, "haken"]]:
		var id: String = w[0]
		var b := _knopf(w[1], func():
			if id == "fertig":
				spiel.modus_setzen("ansehen")
			else:
				spiel.modus_setzen(id))
		b.custom_minimum_size = Vector2(98, 92)
		b.add_theme_font_size_override("font_size", 17)
		var farbe: Color = w[2]
		for zustand in ["normal", "hover", "pressed", "hover_pressed"]:
			var an: bool = zustand.contains("pressed")
			var st := Stil.knopf(farbe, an, 24, Stil.GOLD if an else Color.TRANSPARENT)
			st.content_margin_top = 54
			st.content_margin_left = 4
			st.content_margin_right = 4
			b.add_theme_stylebox_override(zustand, st)
		var symbol: String = w[3]
		b.draw.connect(func(): Symbole.zeichne(b, symbol, Vector2(b.size.x / 2.0, 33), 1.1))
		if id != "fertig":
			b.toggle_mode = true
			bau_knoepfe[id] = b
		werkzeug_leiste.add_child(b)
	_baue_entwurf_leiste()


## Leiste oben beim Gehege-Malen: Größe, Preis, Plätze und die Knöpfe "Bauen" und "Löschen".
func _baue_entwurf_leiste() -> void:
	entwurf_leiste = PanelContainer.new()
	entwurf_leiste.set_anchors_preset(Control.PRESET_CENTER_TOP)
	entwurf_leiste.grow_horizontal = Control.GROW_DIRECTION_BOTH
	entwurf_leiste.position.y = 120
	entwurf_leiste.visible = false
	entwurf_leiste.add_theme_stylebox_override("panel", Stil.fenster(18))
	wurzel.add_child(entwurf_leiste)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 12)
	entwurf_leiste.add_child(reihe)
	entwurf_text = _label("", 19)
	entwurf_text.custom_minimum_size = Vector2(380, 0)
	entwurf_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reihe.add_child(entwurf_text)
	entwurf_bauen = _knopf("Gehege\nbauen", func(): spiel.entwurf_bauen())
	entwurf_bauen.custom_minimum_size = Vector2(130, 70)
	reihe.add_child(entwurf_bauen)
	var loeschen := _knopf("Löschen", func(): spiel.entwurf_loeschen())
	loeschen.custom_minimum_size = Vector2(110, 70)
	Stil.knopf_farbe(loeschen, Stil.ROT)
	reihe.add_child(loeschen)


func entwurf_anzeigen() -> void:
	var w = spiel.welt
	var n: int = w.entwurf.size()
	entwurf_leiste.visible = spiel.modus == "gehege" and n > 0
	if not entwurf_leiste.visible:
		return
	var preis: int = w.gehege_preis(n)
	if w.entwurf_fehler != "":
		entwurf_text.text = "%d Felder  ·  %s" % [n, w.entwurf_fehler]
		entwurf_text.add_theme_color_override("font_color", Stil.tinte(Color(1, 0.8, 0.4)))
	else:
		entwurf_text.text = "%d Felder  ·  Platz für %d Tiere  ·  %d $" % [n, w.plaetze_fuer(n), preis]
		entwurf_text.add_theme_color_override("font_color", Stil.tinte(Color(0.7, 1.0, 0.7)))
	entwurf_bauen.disabled = w.entwurf_fehler != "" or spiel.geld < preis


## Zeigt nur die Kacheln einer Kategorie.
func bau_kategorie_zeigen(kategorie: String) -> void:
	bau_kategorie = kategorie
	for k in bau_reiter:
		bau_reiter[k].set_pressed_no_signal(k == kategorie)
	_bau_sichtbarkeit()
	bau_scroll.scroll_horizontal = 0


## Zeigt nur die Bauten der gewählten Kategorie, die es auf dieser Karte gibt (Safari oder nicht).
func _bau_sichtbarkeit() -> void:
	var safari: bool = spiel.welt != null and spiel.welt.safari
	for id in bau_level:
		var b: Button = bau_knoepfe[id]
		var regel: String = TierDaten.bau_daten(id).get("safari", "")
		b.visible = b.get_meta("kategorie") == bau_kategorie and not (regel == "nein" and safari) and not (regel == "nur" and not safari)
	# Reiter ohne Bauten (z.B. Stände in der Safari) ausblenden
	var belegt := {}
	for id in bau_level:
		var regel: String = TierDaten.bau_daten(id).get("safari", "")
		if not (regel == "nein" and safari) and not (regel == "nur" and not safari):
			belegt[bau_knoepfe[id].get_meta("kategorie")] = true
	for k in bau_reiter:
		bau_reiter[k].visible = belegt.has(k)
	if not belegt.has(bau_kategorie):
		bau_kategorie_zeigen("wege")


## Kleines Vorschaubild für eine Kachel im Baumenü.
func _bau_vorschau(c: Control, id: String) -> void:
	var m := c.size / 2 + Vector2(0, 2)
	var gesperrt: bool = spiel.bau_sperre(id) != ""
	var daten := TierDaten.bau_daten(id)
	if id.begins_with("boden_"):
		var typ := id.trim_prefix("boden_")
		for i in 3:
			Gestaltung.zeichne_boden(c, typ, Rect2(m + Vector2(-45 + i * 30, -15), Vector2(30, 30)), i, 7, [], 0.0)
		c.draw_rect(Rect2(m + Vector2(-45, -15), Vector2(90, 30)), Color(0, 0, 0, 0.25), false, 2)
		return
	match id:
		"spur":
			c.draw_rect(Rect2(m + Vector2(-45, -16), Vector2(90, 32)), Color(0.78, 0.7, 0.42))
			c.draw_rect(Rect2(m + Vector2(-45, -11), Vector2(90, 22)), Color(0.7, 0.55, 0.36))
			c.draw_line(m + Vector2(-45, -6), m + Vector2(45, -6), Color(0.52, 0.38, 0.24), 4)
			c.draw_line(m + Vector2(-45, 6), m + Vector2(45, 6), Color(0.52, 0.38, 0.24), 4)
		"unterschlupf":
			c.draw_rect(Rect2(m + Vector2(-22, -6), Vector2(44, 26)), Color(0.72, 0.5, 0.32))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -30), m + Vector2(30, -2), m + Vector2(-30, -2)]), Color(0.86, 0.72, 0.38))
			c.draw_rect(Rect2(m + Vector2(-7, 4), Vector2(14, 16)), Color(0.18, 0.11, 0.06))
		"pfad":
			c.draw_rect(Rect2(m + Vector2(-45, -16), Vector2(90, 32)), Color(0.45, 0.72, 0.35))
			c.draw_line(m + Vector2(-45, 0), m + Vector2(45, 0), Color(0.62, 0.66, 0.42), 16)
			for i in 4:
				c.draw_circle(m + Vector2(-33 + i * 22, (i % 2) * 6 - 3), 4.5, Color(0.88, 0.82, 0.68))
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
		"eiswagen", "getraenke", "popcorn", "ballon":
			var farbe: Color = daten["farbe"]
			c.draw_rect(Rect2(m + Vector2(-20, -2), Vector2(40, 18)), Color(0.95, 0.95, 0.92))
			c.draw_rect(Rect2(m + Vector2(-20, -2), Vector2(40, 5)), farbe)
			c.draw_circle(m + Vector2(-12, 18), 5, Color(0.2, 0.2, 0.22))
			c.draw_circle(m + Vector2(12, 18), 5, Color(0.2, 0.2, 0.22))
			c.draw_line(m + Vector2(0, -2), m + Vector2(0, -20), Color(0.4, 0.4, 0.42), 2)
			var schirm := PackedVector2Array()
			for i in 9:
				var w := PI + PI * i / 8.0
				schirm.append(m + Vector2(0, -18) + Vector2(cos(w) * 26, sin(w) * 12))
			c.draw_colored_polygon(schirm, farbe)
			match id:
				"eiswagen":
					c.draw_circle(m + Vector2(26, -4), 6, Color(1, 0.7, 0.8))
					c.draw_colored_polygon(PackedVector2Array([m + Vector2(21, -2), m + Vector2(31, -2), m + Vector2(26, 12)]), Color(0.85, 0.65, 0.35))
				"getraenke":
					c.draw_rect(Rect2(m + Vector2(21, -6), Vector2(10, 18)), Color(0.3, 0.75, 0.95))
				"popcorn":
					c.draw_rect(Rect2(m + Vector2(20, -2), Vector2(12, 14)), Color(0.9, 0.2, 0.2))
					for i in 4:
						c.draw_circle(m + Vector2(22 + i * 3, -4), 3, Color(1, 0.95, 0.75))
				"ballon":
					for i in 3:
						var bp := m + Vector2(22 + i * 6, -26 + (i % 2) * 6)
						c.draw_line(bp, m + Vector2(26, 6), Color(0.3, 0.3, 0.3), 1)
						c.draw_circle(bp, 6, [Color(1, 0.3, 0.4), Color(0.3, 0.6, 1), Color(1, 0.85, 0.2)][i])
		"restaurant":
			c.draw_rect(Rect2(m + Vector2(-34, -6), Vector2(68, 28)), Color(0.95, 0.88, 0.75))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-40, -4), m + Vector2(0, -26), m + Vector2(40, -4)]), Color(0.6, 0.22, 0.18))
			c.draw_rect(Rect2(m + Vector2(-6, 6), Vector2(12, 16)), Color(0.45, 0.28, 0.15))
			for x in [-24, 14]:
				c.draw_rect(Rect2(m + Vector2(x, 2), Vector2(10, 9)), Color(1, 0.9, 0.5))
		"spielplatz":
			c.draw_rect(Rect2(m + Vector2(-34, 12), Vector2(68, 8)), Color(0.92, 0.82, 0.55))
			c.draw_line(m + Vector2(-26, 14), m + Vector2(-26, -18), Color(0.9, 0.3, 0.25), 4)
			c.draw_line(m + Vector2(-10, 14), m + Vector2(-10, -18), Color(0.9, 0.3, 0.25), 4)
			c.draw_rect(Rect2(m + Vector2(-28, -22), Vector2(20, 6)), Color(0.3, 0.55, 0.9))
			c.draw_line(m + Vector2(-10, -12), m + Vector2(26, 12), Color(1, 0.8, 0.2), 6)
			c.draw_line(m + Vector2(12, -20), m + Vector2(12, 4), Color(0.45, 0.45, 0.5), 2)
			c.draw_rect(Rect2(m + Vector2(6, 4), Vector2(12, 4)), Color(0.6, 0.38, 0.2))
		"hecke":
			c.draw_rect(Rect2(m + Vector2(-8, 8), Vector2(16, 12)), Color(0.7, 0.45, 0.3))
			c.draw_circle(m + Vector2(0, -4), 17, Color(0.2, 0.5, 0.22))
			c.draw_circle(m + Vector2(-5, -9), 7, Color(0.3, 0.62, 0.3))
		"blumenbogen":
			c.draw_arc(m + Vector2(0, 14), 26, PI, TAU, 16, Color(0.25, 0.5, 0.2), 6)
			for i in 9:
				var w := PI + PI * i / 8.0
				c.draw_circle(m + Vector2(0, 14) + Vector2(cos(w), sin(w)) * 26, 4, Color(1, 0.35, 0.5) if i % 2 == 0 else Color(1, 0.9, 0.9))
		"teich":
			c.draw_circle(m, 26, Color(0.5, 0.4, 0.3))
			c.draw_circle(m, 22, Color(0.3, 0.6, 0.8))
			c.draw_circle(m + Vector2(-8, -4), 6, Color(0.3, 0.65, 0.3))
			c.draw_circle(m + Vector2(-8, -4), 2.5, Color(1, 0.8, 0.9))
			c.draw_circle(m + Vector2(9, 6), 5, Color(0.3, 0.65, 0.3))
		"pavillon":
			for x in [-24, 24]:
				c.draw_line(m + Vector2(x, 20), m + Vector2(x, -6), Color(0.95, 0.95, 0.92), 4)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-34, -4), m + Vector2(0, -28), m + Vector2(34, -4)]), Color(0.3, 0.55, 0.45))
			c.draw_rect(Rect2(m + Vector2(-26, 18), Vector2(52, 5)), Color(0.8, 0.78, 0.72))
		"toilette":
			c.draw_rect(Rect2(m + Vector2(-20, -20), Vector2(40, 40)), Color(0.92, 0.9, 0.84))
			c.draw_rect(Rect2(m + Vector2(-24, -26), Vector2(48, 8)), Color(0.25, 0.42, 0.7))
			c.draw_rect(Rect2(m + Vector2(-8, -6), Vector2(16, 26)), Color(0.2, 0.45, 0.8))
			c.draw_string(ThemeDB.fallback_font, m + Vector2(-20, -8), "WC", HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(0.2, 0.4, 0.75))
		"muelleimer":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-12, 20), m + Vector2(12, 20), m + Vector2(14, -16), m + Vector2(-14, -16)]), Color(0.2, 0.5, 0.3))
			c.draw_rect(Rect2(m + Vector2(-16, -22), Vector2(32, 6)), Color(0.15, 0.38, 0.22))
			c.draw_line(m + Vector2(-5, -10), m + Vector2(-4, 14), Color(0.3, 0.62, 0.4), 3)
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
		"kleintierhaus":
			c.draw_rect(Rect2(m + Vector2(-30, -4), Vector2(60, 26)), Color(0.78, 0.6, 0.4))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-36, -2), m + Vector2(0, -26), m + Vector2(36, -2)]), Color(0.3, 0.55, 0.28))
			c.draw_rect(Rect2(m + Vector2(-24, 2), Vector2(22, 16)), Color(0.55, 0.78, 0.5))
			Haeuser.zeichne_kleintier(c, "pfeilgiftfrosch", m + Vector2(-13, 17), 0.5, 0.0)
			Haeuser.zeichne_kleintier(c, "schmetterling", m + Vector2(16, 0), 0.5, 0.0)
		"gewaechshaus":
			c.draw_rect(Rect2(m + Vector2(-32, -4), Vector2(64, 26)), Color(0.7, 0.9, 0.88))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-34, -4), m + Vector2(0, -24), m + Vector2(34, -4)]), Color(0.8, 0.95, 0.95))
			Haeuser.zeichne_pflanze(c, "sonnenblume", m + Vector2(-14, 22), 0.45, 1.0, 0.0)
			Haeuser.zeichne_pflanze(c, "tulpe", m + Vector2(12, 22), 0.5, 1.0, 0.0)
			for x in [-32, 0, 32]:
				c.draw_line(m + Vector2(x, 22), m + Vector2(x, -4), Color.WHITE, 2)
		"aquariat":
			c.draw_rect(Rect2(m + Vector2(-30, 0), Vector2(60, 22)), Color(0.85, 0.92, 0.98))
			var kuppel := PackedVector2Array()
			for i in 13:
				var w := PI + PI * i / 12.0
				kuppel.append(m + Vector2(0, 2) + Vector2(cos(w), sin(w)) * 22)
			c.draw_colored_polygon(kuppel, Color(0.25, 0.6, 0.95))
			FischDaten.zeichne(c, "clownfisch", m + Vector2(0, -8), 0.55, false)
			c.draw_rect(Rect2(m + Vector2(-5, 8), Vector2(10, 14)), Color(0.4, 0.7, 0.95))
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
	meldung_box.add_theme_stylebox_override("panel", Stil.fenster(16))
	meldung_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	meldung_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	meldung_box.position.y += 64
	meldung_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meldung_box.visible = false
	wurzel.add_child(meldung_box)
	meldung_label = _label("", 21)
	meldung_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meldung_box.add_child(meldung_label)


func _baue_expedition() -> void:
	var teile := _fenster("Expedition: Tiere fangen")
	expedition_fenster = teile[0]
	expedition_raster = GridContainer.new()
	expedition_raster.columns = 2
	expedition_raster.add_theme_constant_override("h_separation", 14)
	expedition_raster.add_theme_constant_override("v_separation", 12)
	teile[1].add_child(expedition_raster)
	var links := VBoxContainer.new()
	links.add_theme_constant_override("separation", 10)
	links.custom_minimum_size.x = 520
	expedition_raster.add_child(links)
	var rechts := VBoxContainer.new()
	rechts.add_theme_constant_override("separation", 8)
	expedition_raster.add_child(rechts)

	# Links: So geht's, Tier-Köder, Angelköder und Netz
	serie_label = _label("", 18)
	serie_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	serie_label.custom_minimum_size.x = 480
	links.add_child(_karte(serie_label, Color(1.0, 0.94, 0.78), Color(0.93, 0.76, 0.42), 12))
	var koeder := VBoxContainer.new()
	koeder.add_theme_constant_override("separation", 8)
	links.add_child(_karte(koeder, Stil.KARTE, Stil.KARTE_RAND, 12))
	koeder.add_child(_zoo_ueberschrift("Tier-Köder"))
	var koeder_text := _label("Damit tauchen Tiere dieser Seltenheit viel öfter auf.", 17)
	koeder_text.add_theme_color_override("font_color", Stil.TINTE_HELL)
	koeder.add_child(koeder_text)
	var kauf_reihe := GridContainer.new()
	kauf_reihe.columns = 4
	kauf_reihe.add_theme_constant_override("h_separation", 6)
	koeder.add_child(kauf_reihe)
	for stufe in 4:
		var st: int = stufe
		var b := _knopf("", func(): spiel.tier_koeder_kaufen(st))
		b.custom_minimum_size = Vector2(120, 78)
		b.add_theme_font_size_override("font_size", 16)
		Stil.kachel(b)
		b.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[stufe]))
		kauf_reihe.add_child(b)
		tier_koeder_knoepfe.append(b)
	koeder.add_child(_label("Beim nächsten Ritt benutzen:", 17))
	var wahl_reihe := GridContainer.new()
	wahl_reihe.columns = 5
	wahl_reihe.add_theme_constant_override("h_separation", 6)
	koeder.add_child(wahl_reihe)
	var gruppe := ButtonGroup.new()
	for wahl in range(-1, 4):
		var w: int = wahl
		var b := _knopf("", func():
			spiel.koeder_wahl = w
			aktualisieren())
		b.toggle_mode = true
		b.button_group = gruppe
		b.custom_minimum_size = Vector2(94, 58)
		b.add_theme_font_size_override("font_size", 15)
		Stil.reiter(b)
		wahl_reihe.add_child(b)
		koeder_wahl_knoepfe.append(b)
	var ausruestung := GridContainer.new()
	ausruestung.columns = 2
	ausruestung.add_theme_constant_override("h_separation", 10)
	ausruestung.add_theme_constant_override("v_separation", 8)
	links.add_child(_karte(ausruestung, Stil.KARTE, Stil.KARTE_RAND, 12))
	var netz_kauf := _knopf("Netz\n%d $" % spiel.NETZ_PREIS, spiel.netz_kaufen)
	netz_kauf.custom_minimum_size = Vector2(130, 62)
	netz_kauf.add_theme_font_size_override("font_size", 18)
	ausruestung.add_child(netz_kauf)
	netz_schalter = _schalter(func(an): spiel.netz_an = an)
	ausruestung.add_child(netz_schalter)
	var koeder_kauf := _knopf("Angelköder\n%d $" % spiel.KOEDER_PREIS, spiel.koeder_kaufen)
	koeder_kauf.custom_minimum_size = Vector2(130, 62)
	koeder_kauf.add_theme_font_size_override("font_size", 18)
	ausruestung.add_child(koeder_kauf)
	koeder_schalter = _schalter(func(an): spiel.koeder_an = an)
	koeder_schalter.tooltip_text = "Angelköder: seltene Fische doppelt so oft"
	ausruestung.add_child(koeder_schalter)

	# Rechts: wohin geht die Reise?
	taeglich_knopf = _knopf("Los!", spiel.taegliche_starten)
	var t_text := _reiseziel(rechts, "Täglicher Lasso-Ritt", Color(0.56, 0.38, 0.83), -1, taeglich_knopf, Color(0.95, 0.91, 1.0))
	t_text.text = "Gratis! Nur die seltensten Tiere, die du schon finden kannst. Klappt es nicht, versuch es heute nochmal."
	for i in TierDaten.GEBIETE.size():
		var gebiet: Dictionary = TierDaten.GEBIETE[i]
		var index: int = i
		var start := _knopf("Starten", func(): spiel.expedition_starten(index))
		expedition_knoepfe.append(start)
		expedition_tierlisten.append(_reiseziel(rechts, "%s  ·  %d $" % [gebiet["name"], gebiet["kosten"]], Stil.TINTE, i, start))
	angel_knopf = _knopf("Angeln", spiel.angeln_starten)
	angel_liste = _reiseziel(rechts, "Angeln am Meer  ·  %d $" % FischDaten.ANGEL_PREIS, Color(0.1, 0.45, 0.72), 4, angel_knopf, Color(0.9, 0.96, 1.0))


func _schalter(aktion: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.focus_mode = Control.FOCUS_NONE
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_font_size_override("font_size", 18)
	c.toggled.connect(aktion)
	return c


## Eine Zeile mit Landschaftsbild, Name, Text und Knopf. Gibt das Textfeld zurück.
func _reiseziel(eltern: Control, name: String, farbe: Color, bild: int, knopf: Button, grund := Stil.KARTE) -> Label:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 12)
	eltern.add_child(_karte(reihe, grund, Stil.KARTE_RAND, 8))
	reihe.add_child(_landschaft(bild, Vector2(112, 70)))
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 0)
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalte.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(spalte)
	var titel := _label(name, 21)
	titel.add_theme_color_override("font_color", farbe)
	spalte.add_child(titel)
	var text := _label("", 15)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 280
	text.add_theme_color_override("font_color", Stil.TINTE_HELL)
	spalte.add_child(text)
	knopf.custom_minimum_size = Vector2(124, 58)
	knopf.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	knopf.add_theme_font_size_override("font_size", 19)
	reihe.add_child(knopf)
	return text


## Kleines Landschaftsbild einer Karte mit einem typischen Tier.
## 0 bis 3 = Karten, 4 = Meer, -1 = täglicher Ritt. Gesperrte Karten sind blass mit Schloss.
func _landschaft(nr: int, groesse: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = groesse
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var g := c.size
		var himmel: Array = [[Color(0.5, 0.8, 1.0), Color(0.85, 0.95, 1.0)], [Color(1.0, 0.72, 0.38), Color(1.0, 0.92, 0.7)],
			[Color(0.55, 0.72, 0.95), Color(0.9, 0.95, 1.0)], [Color(0.35, 0.72, 0.68), Color(0.8, 0.95, 0.8)],
			[Color(0.4, 0.75, 1.0), Color(0.85, 0.96, 1.0)], [Color(0.35, 0.22, 0.6), Color(0.95, 0.6, 0.6)]][nr]
		c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]),
			PackedColorArray([himmel[0], himmel[0], himmel[1], himmel[1]]))
		c.draw_circle(Vector2(g.x * 0.8, g.y * 0.26), g.y * 0.13, Color(1.0, 0.93, 0.6), true, -1.0, true)
		var boden: Color = Color(0.16, 0.5, 0.82) if nr == 4 else (Color(0.3, 0.45, 0.3) if nr == -1 else TierDaten.KARTEN[nr]["gras"][0])
		for lage in 2:
			var p := PackedVector2Array([Vector2(0, g.y)])
			for i in 13:
				p.append(Vector2(g.x * i / 12.0, g.y * (0.56 + lage * 0.2 + sin(i * 0.75 + lage * 2.4) * 0.06)))
			p.append(g)
			c.draw_colored_polygon(p, boden.darkened(0.16) if lage == 0 else boden)
		if nr >= 0 and nr < 4:
			var karte: Dictionary = TierDaten.KARTEN[nr]
			Landschaft.zeichne_baum_art(c, nr, karte, 0, Vector2(g.x * 0.2, g.y * 0.86), g.y / 105.0, 0.0, 0.0, 0.0)
			var tier: String = ["kuh", "loewe", "eisbaer", "affe"][nr]
			TierDaten.zeichne_tier(c, tier, Vector2(g.x * 0.63, g.y * 0.68), g.y / 62.0 / TierDaten.groesse_von(tier), true)
		elif nr == 4:
			FischDaten.zeichne(c, FischDaten.FISCHE.keys()[0], Vector2(g.x * 0.5, g.y * 0.72), g.y / 60.0, false)
		else:
			TierDaten.zeichne_tier(c, "weisser_hirsch", Vector2(g.x * 0.5, g.y * 0.66), g.y / 70.0 / TierDaten.groesse_von("weisser_hirsch"), false)
		if nr >= 0 and nr < 4 and not spiel.freigeschaltet[nr]:
			c.draw_rect(Rect2(Vector2.ZERO, g), Color(0.93, 0.87, 0.76, 0.62))
			Symbole.zeichne(c, "schloss", g / 2.0, g.y / 80.0)
		var rahmen := Stil.flaeche(Color.TRANSPARENT, 9, Stil.HOLZ, 3)
		rahmen.draw_center = false
		c.draw_style_box(rahmen, Rect2(Vector2.ZERO, g)))
	return c


func _baue_karten() -> void:
	var teile := _fenster("Deine Karten")
	karten_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	var info := _label("Jede Karte hat eigene Tiere. Neue Karten brauchen einen Skill, Aufgaben und Geld. Verbinde sie mit einem Weg bis zum Tor.", 18)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 300
	inhalt.add_child(info)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(960, 470)
	karten_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	karten_raster = GridContainer.new()
	karten_raster.columns = 1
	karten_raster.add_theme_constant_override("v_separation", 12)
	scroll.add_child(karten_raster)


func karten_neu_fuellen() -> void:
	for kind in karten_raster.get_children():
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
		kind.queue_free()
	# Der Reihe nach, so wie man sie im Spiel freischaltet
	for i in TierDaten.KARTEN.size():
		var karte: Dictionary = TierDaten.KARTEN[i]
		var kachel := PanelContainer.new()
		var hier: bool = i == spiel.aktive_karte
		var ton: Color = karte["gras"][0]
		kachel.add_theme_stylebox_override("panel", Stil.karte(ton.lerp(Color(1.0, 0.99, 0.95), 0.74), Stil.ORANGE if hier else ton.darkened(0.12), 12))
		kachel.custom_minimum_size = Vector2(620 if hochformat else 932, 0)
		karten_raster.add_child(kachel)
		var zeile := HBoxContainer.new()
		zeile.add_theme_constant_override("separation", 14)
		kachel.add_child(zeile)
		zeile.add_child(_landschaft(i, Vector2(150, 110) if hochformat else Vector2(220, 130)))
		var spalte := VBoxContainer.new()
		spalte.add_theme_constant_override("separation", 2)
		spalte.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zeile.add_child(spalte)
		spalte.add_child(_label("%d.  %s" % [i + 1, karte["name"]], 26))
		var anzahl := 0
		for nummer in spiel.welten[i].gehege:
			anzahl += spiel.welten[i].gehege[nummer]["tiere"].size()
		anzahl += spiel.welten[i].wildtiere.size()
		var index: int = i
		var b: Button
		if spiel.freigeschaltet[i]:
			var status := "Verbunden  ·  %d Tiere" % anzahl if spiel.karte_verbunden(i) else "Nicht verbunden: Weg zum Tor bauen!  ·  %d Tiere" % anzahl
			spalte.add_child(_label(status, 18))
			b = _knopf("Hier bin ich" if i == spiel.aktive_karte else "Hingehen", func(): spiel.karte_wechseln(index))
			b.disabled = i == spiel.aktive_karte
		else:
			# Alle Bedingungen mit Häkchen
			var bedingungen: Array = []
			var eltern: int = karte["eltern"]
			if eltern >= 0:
				bedingungen.append([spiel.freigeschaltet[eltern], "%s freigeschaltet" % TierDaten.KARTEN[eltern]["name"]])
			bedingungen.append([spiel.level >= int(karte.get("level", 1)), "Zoo-Level %d" % int(karte.get("level", 1))])
			var skill := Skills.fuer_karte(i)
			if skill != "":
				bedingungen.append([Skills.hat(skill), "Skill \"%s\" (unter Skills)" % Skills.daten(skill)["name"]])
			for a in spiel.karten_aufgaben(i):
				bedingungen.append([a["stand"] >= a["ziel"], "%s  (%d/%d)" % [a["text"], mini(a["stand"], a["ziel"]), a["ziel"]]])
			bedingungen.append([spiel.geld >= int(karte["preis"]), "%d $" % karte["preis"]])
			for bed in bedingungen:
				var l := _label(("✓  " if bed[0] else "✗  ") + bed[1], 17)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 1.0, 0.6) if bed[0] else Color(1.0, 0.72, 0.5)))
				spalte.add_child(l)
			b = _knopf("Freischalten", func():
				spiel.karte_freischalten(index)
				if karten_fenster.visible:
					karten_neu_fuellen())
			b.disabled = not spiel.karte_fehlt(i).is_empty() or spiel.geld < int(karte["preis"])
		b.custom_minimum_size = Vector2(150 if hochformat else 190, 60)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		zeile.add_child(b)


func zeige_karten() -> void:
	_oeffne(karten_fenster)


# ---------------------------------------------------------------- Skillbaum

func _baue_skills() -> void:
	var teile := _fenster("Skillbaum")
	skills_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	skills_kopf = _label("", 21)
	skills_kopf.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 0.85, 1.0)))
	inhalt.add_child(skills_kopf)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1130, 470)
	skills_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	skills_spalten = BoxContainer.new()
	skills_spalten.add_theme_constant_override("separation", 14)
	skills_spalten.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(skills_spalten)


func skills_neu_fuellen() -> void:
	skills_kopf.text = "Skillpunkte: %d   ·   5-Sterne-Bewertungen bis zum nächsten Punkt: %d von %d" % [
		spiel.skillpunkte, spiel.fuenf_sterne % Skills.FUENF_STERNE_PRO_PUNKT, Skills.FUENF_STERNE_PRO_PUNKT]
	for kind in skills_spalten.get_children():
		kind.get_parent().remove_child(kind)
		kind.queue_free()
	for zweig in Skills.ZWEIGE:
		var spalte := VBoxContainer.new()
		spalte.custom_minimum_size = Vector2(580 if hochformat else 365, 0)
		spalte.add_theme_constant_override("separation", 8)
		skills_spalten.add_child(spalte)
		var titel := _label(zweig["name"], 26)
		titel.add_theme_color_override("font_color", Stil.tinte(zweig["farbe"]))
		spalte.add_child(titel)
		var unter := _label(zweig["text"], 16)
		unter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		spalte.add_child(unter)
		for sk in Skills.LISTE:
			if sk["zweig"] == zweig["id"]:
				spalte.add_child(_skill_karte(sk, zweig["farbe"]))


func _skill_karte(sk: Dictionary, farbe: Color) -> Control:
	var id: String = sk["id"]
	var gelernt := Skills.hat(id)
	var grund := Skills.grund(id, spiel.skillpunkte)
	var karte := PanelContainer.new()
	var offen := gelernt or grund == ""
	var stil := Stil.karte(farbe.lerp(Color.WHITE, 0.72) if gelernt else (Stil.KARTE if offen else Color(0.93, 0.87, 0.76)),
		farbe if offen else Color(0.8, 0.72, 0.58), 9)
	karte.add_theme_stylebox_override("panel", stil)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 8)
	karte.add_child(zeile)
	var bild := Control.new()
	bild.custom_minimum_size = Vector2(46, 46)
	bild.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bild.draw.connect(func():
		bild.draw_circle(Vector2(23, 23), 23, farbe.darkened(0.35) if offen else Color(0.62, 0.54, 0.43), true, -1.0, true)
		bild.draw_circle(Vector2(23, 22), 21, farbe if offen else Color(0.75, 0.67, 0.55), true, -1.0, true)
		Symbole.zeichne(bild, sk["symbol"] if offen else "schloss", Vector2(23, 22), 0.82))
	zeile.add_child(bild)
	var rechts := VBoxContainer.new()
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rechts.add_theme_constant_override("separation", 2)
	zeile.add_child(rechts)
	var name := _label("%s  (%d)" % [sk["name"], sk["kosten"]], 19)
	name.add_theme_color_override("font_color", Stil.tinte(Color(1, 1, 1) if gelernt or grund == "" else Color(0.75, 0.78, 0.75)))
	rechts.add_child(name)
	var text := _label(sk["text"], 15)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 280
	rechts.add_child(text)
	if gelernt:
		var ok := _label("Gelernt", 17)
		ok.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 1.0, 0.6)))
		rechts.add_child(ok)
	elif grund == "":
		var b := _knopf("Lernen", func():
			var fehler: String = spiel.skill_lernen(id)
			if fehler != "":
				meldung(fehler)
			else:
				meldung("Neuer Skill: %s!" % sk["name"], 3.0)
				konfetti()
			skills_neu_fuellen())
		b.custom_minimum_size = Vector2(0, 46)
		rechts.add_child(b)
	else:
		var g := _label(grund, 15)
		g.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.7, 0.45)))
		rechts.add_child(g)
	return karte


# ---------------------------------------------------------------- Zoo-Verwaltung

func _baue_zoo_fenster() -> void:
	var teile := _fenster("Dein Zoo")
	zoo_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	var reiter := HBoxContainer.new()
	reiter.add_theme_constant_override("separation", 8)
	inhalt.add_child(reiter)
	for k in [["finanzen", "Finanzen"], ["personal", "Personal"], ["gaeste", "Gäste"]]:
		var id: String = k[0]
		var r := _knopf(k[1], func():
			zoo_tab = id
			zoo_neu_fuellen())
		r.toggle_mode = true
		r.custom_minimum_size = Vector2(170, 52)
		Stil.reiter(r)
		reiter.add_child(r)
		zoo_reiter[id] = r
	zoo_inhalt = VBoxContainer.new()
	zoo_inhalt.add_theme_constant_override("separation", 8)
	zoo_inhalt.custom_minimum_size = Vector2(820, 0)
	inhalt.add_child(zoo_inhalt)


func _zoo_zustand() -> String:
	var w = spiel.welt
	var teile: Array = [zoo_tab, spiel.preise, spiel.aktive_karte, spiel.geld / 50, spiel.buchung_heute.hash() if zoo_tab == "finanzen" else 0]
	if zoo_tab == "personal":
		teile.append(w.personal.size())
	elif zoo_tab == "gaeste":
		teile.append(roundi(w.zufriedenheit / 2.0))
		teile.append(w.gaeste.size() / 3)
		teile.append(w.beschwerden.keys())
	return JSON.stringify(teile)


func _zoo_zeile(links: String, rechts: String, farbe := Color.WHITE, groesse := 19) -> HBoxContainer:
	var z := HBoxContainer.new()
	var a := _label(links, groesse)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z.add_child(a)
	var b := _label(rechts, groesse)
	b.add_theme_color_override("font_color", Stil.tinte(farbe))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	z.add_child(b)
	return z


func _zoo_ueberschrift(text: String) -> Label:
	var l := _label(text, 22)
	l.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35)))
	return l


func zoo_neu_fuellen() -> void:
	_zoo_stand = _zoo_zustand()
	for id in zoo_reiter:
		zoo_reiter[id].set_pressed_no_signal(id == zoo_tab)
	for kind in zoo_inhalt.get_children():
		zoo_inhalt.remove_child(kind)
		kind.queue_free()
	match zoo_tab:
		"finanzen":
			_zoo_finanzen()
		"personal":
			_zoo_personal()
		"gaeste":
			_zoo_gaeste()


func _geld_text(betrag: int) -> String:
	return ("+%d $" % betrag) if betrag > 0 else ("%d $" % betrag)


func _zoo_finanzen() -> void:
	var spalten := BoxContainer.new()
	spalten.vertical = hochformat
	spalten.add_theme_constant_override("separation", 14)
	zoo_inhalt.add_child(spalten)
	var seiten: Array = []
	for i in 2:
		var seite := VBoxContainer.new()
		seite.add_theme_constant_override("separation", 6)
		seite.custom_minimum_size.x = 560 if i == 0 else 480
		spalten.add_child(_karte(seite, Stil.KARTE, Stil.KARTE_RAND, 14))
		seiten.append(seite)
	zoo_spalte = seiten[0]
	var farbe := Color(0.5, 1.0, 0.5) if spiel.geld >= 0 else Color(1.0, 0.45, 0.4)
	zoo_spalte.add_child(_zoo_zeile("Kontostand", "%d $" % spiel.geld, farbe, 24))
	_zoo_pruefer()
	zoo_spalte.add_child(_zoo_ueberschrift("Preise"))
	var namen := {"eintritt": "Eintritt", "essen": "Snack am Imbiss", "merch": "Souvenir"}
	for art in ["eintritt", "essen", "merch"]:
		var z := HBoxContainer.new()
		z.add_theme_constant_override("separation", 8)
		zoo_spalte.add_child(z)
		var n := _label(namen[art], 20)
		n.custom_minimum_size.x = 150
		z.add_child(n)
		var schritte: Array = [-5, -1, 1, 5] if art == "eintritt" else [-1, 1]
		for st in schritte:
			if st == schritte[schritte.size() / 2]:
				var wert := _label("%d $" % spiel.preis(art), 22)
				wert.custom_minimum_size.x = 64
				wert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				z.add_child(wert)
			var schritt: int = st
			var b := _knopf(("+%d" % schritt) if schritt > 0 else str(schritt), func():
				spiel.preis_setzen(art, spiel.preis(art) + schritt)
				zoo_neu_fuellen())
			b.custom_minimum_size = Vector2(54, 44)
			z.add_child(b)
		var meinung: String = spiel.preis_meinung(art)
		var m_farbe := {"sehr günstig": Color(0.5, 0.9, 1.0), "günstig": Color(0.6, 1.0, 0.6), "fair": Color(0.85, 1.0, 0.5),
			"teuer": Color(1.0, 0.75, 0.3), "viel zu teuer": Color(1.0, 0.4, 0.35)}
		var ml := _label("%s" % meinung, 18)
		ml.add_theme_color_override("font_color", Stil.tinte(m_farbe[meinung]))
		z.add_child(ml)
	var tipp := _label("Fairer Eintritt im Moment: etwa %d $. Er steigt mit glücklichen Tieren, vielen Arten und einem Aquariat. Teurer Eintritt = mehr Geld pro Gast, aber weniger Gäste und schlechtere Laune." % roundi(spiel.fairer_preis("eintritt")), 17)
	tipp.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.85, 0.8)))
	tipp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tipp.custom_minimum_size.x = 400
	zoo_spalte.add_child(tipp)
	zoo_spalte = seiten[1]
	zoo_spalte.add_child(_zoo_ueberschrift("Einnahmen und Ausgaben"))
	var kopf := _zoo_zeile("", "heute          gestern", Color(0.8, 0.8, 0.8), 17)
	zoo_spalte.add_child(kopf)
	var summe_h := 0
	var summe_g := 0
	for k in spiel.KONTEN:
		var h: int = spiel.buchung_heute.get(k, 0)
		var g: int = spiel.buchung_gestern.get(k, 0)
		summe_h += h
		summe_g += g
		var z := HBoxContainer.new()
		zoo_spalte.add_child(z)
		var n := _label(spiel.KONTO_NAMEN[k], 19)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		z.add_child(n)
		for betrag in [h, g]:
			var l := _label(_geld_text(betrag), 19)
			l.custom_minimum_size.x = 105
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 1.0, 0.6) if betrag > 0 else (Color(1.0, 0.6, 0.5) if betrag < 0 else Color(0.7, 0.7, 0.7))))
			z.add_child(l)
	var sz := HBoxContainer.new()
	zoo_spalte.add_child(sz)
	var sn := _label("Gewinn", 21)
	sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sz.add_child(sn)
	for betrag in [summe_h, summe_g]:
		var l := _label(_geld_text(betrag), 21)
		l.custom_minimum_size.x = 105
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_color_override("font_color", Stil.tinte(Color(0.5, 1.0, 0.5) if betrag >= 0 else Color(1.0, 0.45, 0.4)))
		sz.add_child(l)
	zoo_spalte = seiten[0]
	zoo_spalte.add_child(_zoo_ueberschrift("Laufende Kosten pro Tag"))
	var futter: int = spiel.futter_pro_tag_gesamt()
	var lohn: int = spiel.loehne_pro_tag()
	var unterhalt: int = spiel.unterhalt_pro_tag()
	zoo_spalte.add_child(_zoo_zeile("Futter für alle Tiere (wenn immer satt)", "%d $" % futter, Color(1.0, 0.75, 0.6)))
	zoo_spalte.add_child(_zoo_zeile("Löhne für das Personal", "%d $" % lohn, Color(1.0, 0.75, 0.6)))
	zoo_spalte.add_child(_zoo_zeile("Unterhalt für Gebäude und Gehege", "%d $" % unterhalt, Color(1.0, 0.75, 0.6)))
	zoo_spalte.add_child(_zoo_zeile("Zusammen", "%d $" % (futter + lohn + unterhalt), Color(1.0, 0.6, 0.5), 21))


## Der Zoo-Prüfer: letzte Bewertung und Einladen.
func _zoo_pruefer() -> void:
	zoo_spalte.add_child(_zoo_ueberschrift("Zoo-Prüfer"))
	if spiel.level < TierDaten.PRUEFER_LEVEL:
		zoo_spalte.add_child(_label("Ab Zoo-Level %d kommt ab und zu der Zoo-Prüfer und vergibt 1 bis 5 Sterne. Gute Bewertungen bringen Geld und Erfahrung, schlechte kosten Strafe." % TierDaten.PRUEFER_LEVEL, 17))
		zoo_spalte.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 12)
	zoo_spalte.add_child(reihe)
	var text := ""
	if not spiel.pruefer.is_empty():
		text = spiel.pruefer_anzeige()
	elif not spiel.pruefer_letzte.is_empty():
		text = "Letzte Bewertung: %d von 5 Sternen" % int(spiel.pruefer_letzte["sterne"])
	else:
		text = "Der Prüfer war noch nicht da."
	var l := _label(text, 19)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reihe.add_child(l)
	var grund: String = spiel.pruefer_einladen_grund()
	var knopf := _knopf("Prüfer einladen", func():
		spiel.pruefer_einladen()
		zoo_neu_fuellen())
	knopf.custom_minimum_size = Vector2(200, 56)
	knopf.disabled = grund != ""
	reihe.add_child(knopf)
	if grund != "" and spiel.pruefer.is_empty():
		var g := _label(grund, 16)
		g.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.85, 0.8)))
		zoo_spalte.add_child(g)


## Fenster für einen kaputten Stand.
func zeige_reparatur(nummer: int) -> void:
	for kind in reparatur_inhalt.get_children().slice(1):
		kind.get_parent().remove_child(kind)
		kind.queue_free()
	var stand: Dictionary = spiel.welt.staende[nummer]
	var bau := TierDaten.bau_daten(stand["art"])
	var l := _label("%s ist beim Sturm kaputtgegangen. Gäste können es nicht benutzen,\nbis es repariert ist. Wartungsarbeiter reparieren kaputte Sachen von allein." % bau["name"], 20)
	reparatur_inhalt.add_child(l)
	var kosten: int = spiel.reparatur_kosten(nummer)
	var knopf := _knopf("Jetzt reparieren (%d $)" % kosten, func():
		spiel.stand_reparieren(nummer)
		reparatur_fenster.visible = false)
	knopf.custom_minimum_size = Vector2(320, 64)
	reparatur_inhalt.add_child(knopf)
	_oeffne(reparatur_fenster)


func _balken(wert: float, breite := 220.0, umgekehrt := false) -> ProgressBar:
	var balken := ProgressBar.new()
	balken.custom_minimum_size = Vector2(breite, 20)
	balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	balken.max_value = 1.0
	balken.step = 0.01
	balken.value = wert
	balken.show_percentage = false
	var gut := 1.0 - wert if umgekehrt else wert
	var fuell := Stil.balken_fuellung(Color(0.9, 0.3, 0.2) if gut < 0.35 else (Color(0.95, 0.75, 0.2) if gut < 0.65 else Color(0.35, 0.8, 0.35)))
	balken.add_theme_stylebox_override("fill", fuell)
	return balken


## Das Safari-Fenster: Gras, alle Tierarten mit Hunger und Tipps fürs Gleichgewicht.
func zeige_safari(nummer: int) -> void:
	safari_nummer = nummer
	_safari_fuellen()
	_oeffne(safari_fenster)


func _safari_fuellen() -> void:
	for kind in safari_inhalt.get_children().slice(1):
		kind.get_parent().remove_child(kind)
		kind.queue_free()
	var w = spiel.welt
	if not w.safari:
		return
	var bericht: Dictionary = w.oeko_bericht()
	var oben := GridContainer.new()
	oben.columns = 3
	oben.add_theme_constant_override("h_separation", 14)
	safari_inhalt.add_child(oben)
	oben.add_child(_label("Gleichgewicht", 20))
	oben.add_child(_balken(bericht["wert"] / 100.0, 260))
	oben.add_child(_label("%d von 100" % bericht["wert"], 20))
	oben.add_child(_label("Gras", 20))
	oben.add_child(_balken(bericht["gras"], 260))
	oben.add_child(_label("%d %%" % roundi(bericht["gras"] * 100.0), 20))
	var zahlen := _label("Pflanzenfresser: %d     Fleischfresser: %d" % [bericht["pflanzen"], bericht["fleisch"]], 19)
	zahlen.add_theme_color_override("font_color", Stil.tinte(Color(0.85, 0.9, 0.85)))
	safari_inhalt.add_child(zahlen)
	if safari_nummer >= 0 and w.staende.has(safari_nummer) and w.staende[safari_nummer].get("tierart", "") == "":
		var leer := _label("Dieser Unterschlupf ist noch leer. Setze ein Tier aus der Kiste ein (Kiste > Einsetzen).", 18)
		leer.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.4)))
		safari_inhalt.add_child(leer)
	var raster := GridContainer.new()
	raster.columns = 5
	raster.add_theme_constant_override("h_separation", 12)
	raster.add_theme_constant_override("v_separation", 4)
	safari_inhalt.add_child(raster)
	var arten: Dictionary = bericht["arten"]
	var reihenfolge: Array = arten.keys()
	reihenfolge.sort_custom(func(a, b): return Safari.fleischfresser(a) and not Safari.fleischfresser(b))
	for b in reihenfolge:
		var a: Dictionary = arten[b]
		raster.add_child(_tier_bild(b, Vector2(70, 56), 0.7))
		var name_box := VBoxContainer.new()
		name_box.add_theme_constant_override("separation", 0)
		name_box.add_child(_label(TierDaten.TIERE[b]["name"], 20))
		var rolle := _label(Safari.rolle_name(b), 15)
		rolle.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.55, 0.45) if Safari.fleischfresser(b) else Color(0.6, 0.95, 0.55)))
		name_box.add_child(rolle)
		name_box.custom_minimum_size.x = 170
		raster.add_child(name_box)
		var jung := "" if a["jung"] == 0 else "\n(%d Jungtier%s)" % [a["jung"], "" if a["jung"] == 1 else "e"]
		raster.add_child(_label("%d / %d Plätze%s" % [a["anzahl"], a["plaetze"], jung], 17))
		var hunger_box := VBoxContainer.new()
		hunger_box.add_theme_constant_override("separation", 0)
		hunger_box.add_child(_label("Hunger", 14))
		hunger_box.add_child(_balken(a["hunger"], 130, true))
		raster.add_child(hunger_box)
		var art: String = b
		var holen := _knopf("In die Kiste", func():
			spiel.safari_tiere_holen(art)
			_safari_fuellen())
		holen.custom_minimum_size = Vector2(150, 50)
		holen.disabled = a["anzahl"] == 0
		raster.add_child(holen)
	for t in bericht["tipps"]:
		var tipp := _label("• " + t, 18)
		tipp.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.8, 0.45)))
		tipp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tipp.custom_minimum_size.x = 760
		safari_inhalt.add_child(tipp)
	var info := _label("Pflanzenfresser fressen Gras, Löwen jagen Zebras, Strauße, Büffel, Giraffen und Flamingos.\nSatte Paare bekommen Babys, wenn im Unterschlupf Platz ist. Hungrige Tiere wandern ab.", 15)
	info.add_theme_color_override("font_color", Stil.tinte(Color(0.75, 0.8, 0.75)))
	safari_inhalt.add_child(info)


## Das Ergebnis vom Zoo-Prüfer mit Sternen und Bereichen.
func zeige_pruefer(e: Dictionary) -> void:
	for kind in pruefer_inhalt.get_children().slice(1):
		kind.get_parent().remove_child(kind)
		kind.queue_free()
	var sterne: int = e["sterne"]
	var sterne_bild := Control.new()
	sterne_bild.custom_minimum_size = Vector2(760, 64)
	sterne_bild.draw.connect(func():
		for i in 5:
			var m := Vector2(sterne_bild.size.x / 2 + (i - 2) * 66, 32)
			var punkte := PackedVector2Array()
			for k in 10:
				var w := -PI / 2 + k * PI / 5
				punkte.append(m + Vector2(cos(w), sin(w)) * (28.0 if k % 2 == 0 else 12.0))
			sterne_bild.draw_colored_polygon(punkte, Color(1.0, 0.82, 0.2) if i < sterne else Color(0.35, 0.35, 0.38)))
	pruefer_inhalt.add_child(sterne_bild)
	var urteil: String = ["", "Das war gar nichts. Hier muss sich viel ändern!", "Nicht so gut. Da geht noch einiges.",
		"Ein ordentlicher Zoo.", "Ein richtig schöner Zoo!", "Hervorragend! Einer der besten Zoos!"][sterne]
	var u := _label("„%s“" % urteil, 24)
	u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pruefer_inhalt.add_child(u)
	var raster := GridContainer.new()
	raster.columns = 3
	raster.add_theme_constant_override("h_separation", 14)
	raster.add_theme_constant_override("v_separation", 6)
	pruefer_inhalt.add_child(raster)
	for t in e["teile"]:
		var wert: float = t["wert"]
		raster.add_child(_label(t["name"], 19))
		var balken := ProgressBar.new()
		balken.custom_minimum_size = Vector2(200, 20)
		balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		balken.max_value = 1.0
		balken.step = 0.01
		balken.value = wert
		balken.show_percentage = false
		var fuell := Stil.balken_fuellung(Color(0.9, 0.3, 0.2) if wert < 0.5 else (Color(0.95, 0.75, 0.2) if wert < 0.8 else Color(0.35, 0.8, 0.35)))
		balken.add_theme_stylebox_override("fill", fuell)
		raster.add_child(balken)
		var tipp := _label(t["tipp"] if wert < 0.8 else "Prima!", 16)
		tipp.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.75, 0.4) if wert < 0.8 else Color(0.6, 1.0, 0.6)))
		tipp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tipp.custom_minimum_size.x = 330
		raster.add_child(tipp)
	var lohn := ""
	if e["geld"] > 0:
		lohn = "Belohnung: +%d $ und +%d Erfahrung" % [e["geld"], e["xp"]]
	elif e["geld"] < 0:
		lohn = "Strafe: %d $" % e["geld"]
	else:
		lohn = "Keine Belohnung diesmal."
	var ll := _label(lohn, 21)
	ll.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35) if e["geld"] >= 0 else Color(1.0, 0.5, 0.45)))
	pruefer_inhalt.add_child(ll)
	# Fortschritt zum nächsten Skillpunkt
	var sp_text := ""
	if e.get("skillpunkt", false):
		sp_text = "Du bekommst 1 Skillpunkt! Lerne damit etwas Neues unter \"Skills\"."
	elif e.has("fuenf_sterne"):
		sp_text = "5-Sterne-Bewertungen bis zum nächsten Skillpunkt: %d von %d" % [e["fuenf_sterne"], Skills.FUENF_STERNE_PRO_PUNKT]
	if sp_text != "":
		var sl := _label(sp_text, 20)
		sl.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 0.85, 1.0)))
		pruefer_inhalt.add_child(sl)
	_oeffne(pruefer_fenster)


func _zoo_personal() -> void:
	var w = spiel.welt
	var kopf := _label("Personal auf der Karte \"%s\". Jede Karte braucht ihr eigenes Personal." % TierDaten.KARTEN[spiel.aktive_karte]["name"], 18)
	kopf.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.85, 0.8)))
	zoo_inhalt.add_child(kopf)
	var hoechstens := LevelZiele.personal_max(spiel.level)
	var hinweis := _label("Auf Zoo-Level %d kannst du bis zu %d von jeder Sorte einstellen." % [spiel.level, hoechstens], 17)
	hinweis.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.85, 0.8)))
	zoo_inhalt.add_child(hinweis)
	for typ in ["pfleger", "wartung", "fuehrer", "tierarzt"]:
		var d: Dictionary = w.PERSONAL[typ]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 12)
		zoo_inhalt.add_child(_karte(reihe))
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(60, 70)
		var t: String = typ
		bild.draw.connect(func():
			var hemd: Color = w.PERSONAL[t]["hemd"]
			var hose: Color = w.PERSONAL[t]["hose"]
			var m := bild.size / 2 + Vector2(0, 26)
			bild.draw_line(m + Vector2(-5, -16), m + Vector2(-5, 0), hose, 6)
			bild.draw_line(m + Vector2(5, -16), m + Vector2(5, 0), hose, 6)
			bild.draw_rect(Rect2(m + Vector2(-10, -36), Vector2(20, 22)), hemd)
			bild.draw_circle(m + Vector2(0, -44), 9, Color(1.0, 0.85, 0.7))
			if t == "pfleger":
				bild.draw_rect(Rect2(m + Vector2(-12, -54), Vector2(24, 4)), hose.darkened(0.3))
				bild.draw_rect(Rect2(m + Vector2(-7, -60), Vector2(14, 7)), hose.darkened(0.3))
			elif t == "tierarzt":
				bild.draw_rect(Rect2(m + Vector2(-3, -33), Vector2(6, 14)), Color(0.85, 0.15, 0.15))
				bild.draw_rect(Rect2(m + Vector2(-7, -29), Vector2(14, 6)), Color(0.85, 0.15, 0.15))
			elif t == "fuehrer":
				bild.draw_line(m + Vector2(14, -20), m + Vector2(14, -62), Color(0.3, 0.3, 0.3), 2)
				bild.draw_colored_polygon(PackedVector2Array([m + Vector2(14, -62), m + Vector2(30, -57), m + Vector2(14, -52)]), Color(1, 0.85, 0.15))
			else:
				bild.draw_line(m + Vector2(-16, -30), m + Vector2(-22, 0), Color(0.6, 0.42, 0.22), 3)
				bild.draw_rect(Rect2(m + Vector2(-28, -4), Vector2(12, 6)), Color(0.9, 0.75, 0.35)))
		reihe.add_child(bild)
		var spalte := VBoxContainer.new()
		spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_child(spalte)
		var anzahl: int = w.anzahl_personal(typ)
		var titel := _label("%s   ·   %d angestellt   ·   %d $ pro Tag" % [d["name"], anzahl, d["lohn"]], 20)
		titel.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.9, 0.6)))
		spalte.add_child(titel)
		var text := _label(d["text"], 17)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = 380
		spalte.add_child(text)
		var plus := _knopf("Einstellen", func():
			spiel.personal_einstellen(t)
			zoo_neu_fuellen())
		plus.custom_minimum_size = Vector2(130, 56)
		plus.disabled = anzahl >= hoechstens or (typ == "tierarzt" and spiel.level < TierDaten.EREIGNIS_LEVEL)
		if typ == "tierarzt" and spiel.level < TierDaten.EREIGNIS_LEVEL:
			plus.text = "ab Level %d" % TierDaten.EREIGNIS_LEVEL
		reihe.add_child(plus)
		var minus := _knopf("Entlassen", func():
			spiel.personal_entlassen(t)
			zoo_neu_fuellen())
		minus.custom_minimum_size = Vector2(130, 56)
		minus.disabled = anzahl == 0
		reihe.add_child(minus)
	# Hinweise, was gerade gebraucht wird
	var tipps: Array = []
	var hungrig := 0
	for nummer in w.gehege:
		var g: Dictionary = w.gehege[nummer]
		if not g["tiere"].is_empty() and (g["futter"] < 0.3 or g["mist"] > 0.5):
			hungrig += 1
	if hungrig > 0 and w.anzahl_personal("pfleger") == 0:
		tipps.append("%d Gehege brauchen Pflege. Ein Tierpfleger kümmert sich darum." % hungrig)
	var stuecke := 0
	for q in w.muell:
		stuecke += w.muell[q]
	if stuecke > 4:
		tipps.append("Auf den Wegen liegen %d Stück Müll. Wartungsarbeiter und Mülleimer helfen." % stuecke)
	if not tipps.is_empty():
		var l := _label("\n".join(tipps), 18)
		l.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.75, 0.4)))
		zoo_inhalt.add_child(l)
	zoo_inhalt.add_child(_zoo_zeile("Löhne im ganzen Zoo", "%d $ pro Tag" % spiel.loehne_pro_tag(), Color(1.0, 0.7, 0.55), 20))


func _zoo_gaeste() -> void:
	var w = spiel.welt
	var z: float = w.zufriedenheit
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 12)
	zoo_inhalt.add_child(zeile)
	zeile.add_child(_label("Zufriedenheit der Gäste:", 22))
	var balken := ProgressBar.new()
	balken.custom_minimum_size = Vector2(260, 24)
	balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	balken.max_value = 100
	balken.value = z
	balken.show_percentage = false
	var fuell := Stil.balken_fuellung(Color(0.9, 0.3, 0.2) if z < 40 else (Color(0.95, 0.75, 0.2) if z < 70 else Color(0.35, 0.8, 0.35)))
	balken.add_theme_stylebox_override("fill", fuell)
	zeile.add_child(balken)
	zeile.add_child(_label("%d %%" % roundi(z), 22))
	var erkl := _label("Zufriedene Gäste erzählen es weiter: Dann kommen mehr Besucher. Gäste brauchen Imbiss, Toiletten,\nBänke zum Ausruhen und saubere Wege. Glückliche Tiere, Deko und Zooführer machen gute Laune.", 17)
	erkl.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.85, 0.8)))
	zoo_inhalt.add_child(erkl)
	if not w.safari:
		var platz := _zoo_zeile("Platz für Gäste (Toiletten, Imbisse, Bänke)", "%d / %d" % [w.gaeste.size(), w.gaeste_kapazitaet()])
		zoo_inhalt.add_child(platz)
	var n: int = w.gaeste.size()
	if n > 0:
		var hunger := 0
		var klo := 0
		var muede := 0
		var laune := 0.0
		for g in w.gaeste:
			hunger += int(g["hunger"] > 0.7)
			klo += int(g["klo"] > 0.7)
			muede += int(g["muede"] > 0.7)
			laune += g["laune"]
		zoo_inhalt.add_child(_zoo_zeile("Gäste gerade auf dieser Karte", "%d" % n))
		zoo_inhalt.add_child(_zoo_zeile("Gute Laune", "%d %%" % roundi(laune / n * 100.0)))
		zoo_inhalt.add_child(_zoo_zeile("Haben Hunger  /  müssen mal  /  sind müde", "%d  /  %d  /  %d" % [hunger, klo, muede]))
	zoo_inhalt.add_child(_zoo_ueberschrift("Was die Gäste auf Level %d erwarten" % spiel.level))
	var arten_jetzt: int = spiel.ziel_wert("arten")
	var arten_ok: bool = arten_jetzt >= spiel.anspruch_arten()
	zoo_inhalt.add_child(_zoo_zeile("Verschiedene Tierarten im ganzen Zoo", "%d von %d" % [arten_jetzt, spiel.anspruch_arten()],
		Color(0.6, 1.0, 0.6) if arten_ok else Color(1.0, 0.6, 0.5)))
	if spiel.anspruch_deko() > 0:
		var deko_jetzt: int = spiel.deko_summe(w)
		zoo_inhalt.add_child(_zoo_zeile("Deko auf dieser Karte (Punkte)", "%d von %d" % [deko_jetzt, spiel.anspruch_deko()],
			Color(0.6, 1.0, 0.6) if deko_jetzt >= spiel.anspruch_deko() else Color(1.0, 0.6, 0.5)))
	zoo_inhalt.add_child(_zoo_ueberschrift("Was die Gäste sagen"))
	var tipps := {"hunger": "Baue einen Imbiss an den Weg, bei langen Wegen auch einen zweiten.", "klo": "Baue eine Toilette (Baumenü, Stände), bei langen Wegen auch eine zweite.",
		"muede": "Stelle Parkbänke an die Wege.", "muell": "Stelle Mülleimer auf und stelle Wartungsarbeiter ein.",
		"teuer": "Senke die Preise am Imbiss oder Souvenirstand (Finanzen).", "traurig": "Kümmere dich um unglückliche Tiere.",
		"eintritt": "Senke den Eintritt (Finanzen).",
		"langweilig": "Fange neue Tierarten und setze sie in Gehege.", "kahl": "Baue Deko an die Wege: Blumen, Bänke, Brunnen und Statuen.",
		"krank": "Rufe den Tierarzt (Gehege antippen) oder stelle einen ein.", "ausbruch": "Tippe ausgebüxte Tiere an, um sie einzufangen.",
		"kaputt": "Tippe kaputte Stände an, um sie zu reparieren, oder stelle Wartungsarbeiter ein."}
	var liste: Array = []
	for k in w.beschwerden:
		if w.beschwerden[k] >= 0.8:
			liste.append([k, w.beschwerden[k]])
	liste.sort_custom(func(a, b): return a[1] > b[1])
	if liste.is_empty():
		var l := _label("Niemand beschwert sich. Die Gäste fühlen sich wohl!", 19)
		l.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 1.0, 0.6)))
		zoo_inhalt.add_child(l)
	for e in liste.slice(0, 4):
		var k: String = e[0]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 10)
		zoo_inhalt.add_child(_karte(reihe, Stil.KARTE, Stil.KARTE_RAND, 5))
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(36, 36)
		var symbol: String = {"hunger": "hunger", "klo": "toilette", "muede": "muede", "muell": "muell", "teuer": "teuer", "traurig": "traurig", "eintritt": "teuer",
			"langweilig": "artgenossen", "kahl": "lebensraum", "krank": "krank", "ausbruch": "traurig", "kaputt": "traurig"}.get(k, "traurig")
		bild.draw.connect(func(): Symbole.beduerfnis(bild, symbol, bild.size / 2, 1.1))
		reihe.add_child(bild)
		var l := _label("„%s“  %s" % [w.BESCHWERDE_TEXT[k], tipps[k]], 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 740
		reihe.add_child(l)


func _baue_auftraege() -> void:
	var teile := _fenster("Aufträge")
	auftraege_fenster = teile[0]
	auftraege_liste = teile[1]


func _auftraege_zustand() -> String:
	var ziele: Array = []
	for z in spiel.level_ziele():
		ziele.append([z["wert"], z["fertig"]])
	return JSON.stringify([spiel.level, spiel.xp, spiel.auftraege, ziele])


func auftraege_neu_fuellen() -> void:
	_auftraege_stand = _auftraege_zustand()
	for kind in auftraege_liste.get_children().slice(1):
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
		kind.queue_free()
	# Zoo-Level mit Fortschrittsbalken
	var bedarf := TierDaten.xp_fuer_level(spiel.level)
	var lv := _label("Zoo-Level %d   –   %d von %d Erfahrung" % [spiel.level, spiel.xp, bedarf], 24)
	lv.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 0.9, 1.0)))
	auftraege_liste.add_child(lv)
	var balken := ProgressBar.new()
	balken.custom_minimum_size = Vector2(760, 20)
	balken.show_percentage = false
	balken.max_value = bedarf
	balken.value = spiel.xp
	auftraege_liste.add_child(balken)
	if spiel.level < TierDaten.MAX_LEVEL:
		# Level-Ziele mit Häkchen
		var ziel_kasten := PanelContainer.new()
		ziel_kasten.add_theme_stylebox_override("panel", Stil.karte(Color(0.88, 0.94, 1.0), Color(0.6, 0.75, 0.9), 12))
		auftraege_liste.add_child(ziel_kasten)
		var zspalte := VBoxContainer.new()
		zspalte.add_theme_constant_override("separation", 4)
		ziel_kasten.add_child(zspalte)
		var zt := _label("Ziele für Level %d (dazu brauchst du die volle Erfahrung):" % (spiel.level + 1), 21)
		zt.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35)))
		zspalte.add_child(zt)
		for z in spiel.level_ziele():
			var zreihe := HBoxContainer.new()
			zreihe.add_theme_constant_override("separation", 10)
			zspalte.add_child(zreihe)
			var haken := Control.new()
			haken.custom_minimum_size = Vector2(30, 30)
			var fertig_z: bool = z["fertig"]
			haken.draw.connect(func():
				var m := haken.size / 2
				if fertig_z:
					haken.draw_circle(m, 13, Color(0.3, 0.75, 0.3))
					haken.draw_polyline(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(-1, 5), m + Vector2(7, -6)]), Color.WHITE, 3.5)
				else:
					haken.draw_arc(m, 12, 0, TAU, 24, Color(0.5, 0.6, 0.72), 2.5, true))
			zreihe.add_child(haken)
			var stand_text := "" if fertig_z else "   (%d / %d)" % [mini(z["wert"], z["ziel"]), z["ziel"]]
			var zl := _label(z["text"] + stand_text, 19)
			zl.add_theme_color_override("font_color", Stil.tinte(Color(0.6, 1.0, 0.6) if fertig_z else Color(0.92, 0.92, 0.92)))
			zl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			zl.custom_minimum_size.x = 700
			zreihe.add_child(zl)
		var neu: Array = TierDaten.freischaltungen(spiel.level + 1)
		var bringt := "Nächstes Level bringt: %d $" % ((spiel.level + 1) * 150)
		if not neu.is_empty():
			bringt += ", " + ", ".join(neu)
		var bl := _label(bringt, 18)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.custom_minimum_size.x = 740
		zspalte.add_child(bl)
	auftraege_liste.add_child(_label("Erfahrung gibt es für Gäste, gefangene Tiere und erledigte Aufträge.", 18))
	for i in spiel.auftraege.size():
		var a: Dictionary = spiel.auftraege[i]
		var kasten := PanelContainer.new()
		var fertig: bool = a["stand"] >= a["ziel"]
		kasten.add_theme_stylebox_override("panel", Stil.karte(Color(0.89, 0.97, 0.8), Color(0.56, 0.78, 0.38)) if fertig else Stil.karte())
		auftraege_liste.add_child(kasten)
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 12)
		kasten.add_child(reihe)
		var spalte := VBoxContainer.new()
		spalte.custom_minimum_size = Vector2(560, 0)
		reihe.add_child(spalte)
		spalte.add_child(_label(a["text"], 22))
		var fort := _label("Fortschritt: %d / %d     Belohnung: %d $ und %d Erfahrung" % [a["stand"], a["ziel"], a["geld"], a["xp"]], 18)
		fort.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35) if fertig else Color(0.8, 0.85, 0.8)))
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
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
		kind.queue_free()
	if spiel.kiste.is_empty() and spiel.fisch_eimer.is_empty():
		markt_liste.add_child(_label("Deine Kiste ist leer. Es gibt nichts zu verkaufen."))
		return
	_markt_fische()
	# Gleiche Tiere zusammenfassen
	var anzahl := {}
	for art in spiel.kiste:
		anzahl[art] = anzahl.get(art, 0) + 1
	for art in anzahl:
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 12)
		reihe.add_child(_tier_bild(art, Vector2(80, 64), 1.5))
		var s := TierDaten.seltenheit_von(art)
		var text := _label("%s, %s  x%d\n%s, je %d $" % [TierDaten.name_von(art), TierDaten.geschlecht_name(art), anzahl[art], TierDaten.SELTENHEIT_NAMEN[s], TierDaten.preis_von(art)])
		text.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[s]))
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
		markt_liste.add_child(_karte(reihe, Stil.KARTE, _rand_farbe(s)))


## Fische aus dem Eimer im Markt verkaufen.
func _markt_fische() -> void:
	var anzahl := {}
	for art in spiel.fisch_eimer:
		anzahl[art] = anzahl.get(art, 0) + 1
	for art in anzahl:
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 12)
		reihe.add_child(_fisch_bild(art, Vector2(80, 64), 1.5))
		var s := FischDaten.seltenheit_von(art)
		var text := _label("%s  x%d  (Eimer)\n%s, je %d $" % [FischDaten.name_von(art), anzahl[art], TierDaten.SELTENHEIT_NAMEN[s], FischDaten.preis_von(art)])
		text.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[s]))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_child(text)
		var art_kopie: String = art
		var eins := _knopf("1 verkaufen", func():
			spiel.fisch_verkaufen(art_kopie)
			markt_neu_fuellen())
		eins.custom_minimum_size = Vector2(170, 60)
		reihe.add_child(eins)
		var platz := Control.new()
		platz.custom_minimum_size = Vector2(190, 60)
		reihe.add_child(platz)
		markt_liste.add_child(_karte(reihe, Stil.KARTE, _rand_farbe(s)))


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
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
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
		var text := _label("%s, %s  (%s)\nLebt in: %s" % [TierDaten.name_von(art), TierDaten.geschlecht_name(art), TierDaten.SELTENHEIT_NAMEN[s], TierDaten.biom_name(art)])
		text.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[s]))
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_child(text)
		var index: int = i
		var b := _knopf("Einsetzen", func(): spiel.tier_zum_einsetzen(index))
		b.custom_minimum_size = Vector2(160, 64)
		if not spiel.freigeschaltet[TierDaten.biom_von(art)]:
			b.text = "Karte\ngesperrt"
			b.disabled = true
		reihe.add_child(b)
		kiste_liste.add_child(_karte(reihe, Stil.KARTE, _rand_farbe(s)))


func _baue_album() -> void:
	var teile := _fenster("Tier-Album")
	album_fenster = teile[0]
	album_titel = teile[2]
	var inhalt: VBoxContainer = teile[1]
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(920, 460)
	album_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	album_raster = VBoxContainer.new()
	album_raster.add_theme_constant_override("separation", 10)
	scroll.add_child(album_raster)


func album_neu_fuellen() -> void:
	for kind in album_raster.get_children():
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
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
		kopf_label.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35) if spiel.album_belohnt[b] else Color(0.8, 0.95, 0.8)))
		album_raster.add_child(kopf_label)
		var raster := GridContainer.new()
		raster.columns = album_spalten
		raster.add_theme_constant_override("h_separation", 12)
		album_raster.add_child(raster)
		for art in liste:
			var bekannt: bool = spiel.entdeckt.has(art)
			var zelle := VBoxContainer.new()
			zelle.custom_minimum_size = Vector2(160, 0)
			zelle.add_child(_tier_bild(art, Vector2(160, 82), 1.7, not bekannt))
			var s := TierDaten.seltenheit_von(art)
			var text := _label(TierDaten.name_von(art) if bekannt else "???", 17)
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			text.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[s] if bekannt else Color(0.5, 0.5, 0.5)))
			zelle.add_child(text)
			raster.add_child(_karte(zelle, Stil.KARTE if bekannt else Color(0.95, 0.89, 0.78), _rand_farbe(s) if bekannt else Stil.KARTE_RAND, 4))
	# Meerestiere aus dem Aquariat
	var kopf := "Ozean (Angeln):  %d von %d" % [spiel.fische_entdeckt.size(), FischDaten.FISCHE.size()]
	if spiel.ozean_belohnt:
		kopf += "   –   Komplett!"
	else:
		kopf += "   –   Belohnung: %d $" % FischDaten.OZEAN_BELOHNUNG
	var kopf_label := _label(kopf, 22)
	kopf_label.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35) if spiel.ozean_belohnt else Color(0.6, 0.85, 1.0)))
	album_raster.add_child(kopf_label)
	var raster := GridContainer.new()
	raster.columns = album_spalten
	raster.add_theme_constant_override("h_separation", 12)
	album_raster.add_child(raster)
	for art in FischDaten.FISCHE:
		var bekannt: bool = spiel.fische_entdeckt.has(art)
		var zelle := VBoxContainer.new()
		zelle.custom_minimum_size = Vector2(160, 0)
		zelle.add_child(_fisch_bild(art, Vector2(160, 82), 1.7, not bekannt))
		var s := FischDaten.seltenheit_von(art)
		var text := _label(FischDaten.name_von(art) if bekannt else "???", 17)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[s] if bekannt else Color(0.5, 0.5, 0.5)))
		zelle.add_child(text)
		raster.add_child(_karte(zelle, Stil.KARTE if bekannt else Color(0.95, 0.89, 0.78), _rand_farbe(s) if bekannt else Stil.KARTE_RAND, 4))
	zaehler += spiel.fische_entdeckt.size()
	album_titel.text = "Tier-Album: %d von %d Arten entdeckt" % [zaehler, TierDaten.TIERE.size() + FischDaten.FISCHE.size()]


func _baue_info() -> void:
	var teile := _fenster("Gehege")
	info_fenster = teile[0]
	info_titel = teile[2]
	info_liste = teile[1]


func zeige_gehege_info(nummer: int) -> void:
	var welt = spiel.welt
	var tiere: Array = welt.gehege[nummer]["tiere"]
	info_nummer = nummer
	_info_stand = _info_zustand()
	for kind in info_liste.get_children().slice(1):
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
		kind.queue_free()
	if tiere.is_empty():
		info_titel.text = "Leeres Gehege  (0/%d)" % welt.gehege_plaetze(nummer)
	else:
		info_titel.text = "%s  ·  %s  (%d/%d)" % [TierDaten.TIERE[welt.gehege_art(nummer)]["name"], Lebensraum.name_von(welt.lebensraum(nummer)), tiere.size(), welt.gehege_plaetze(nummer)]
	# Im Querformat stehen die Tiere neben der Pflege, im Hochformat darunter
	var spalten := BoxContainer.new()
	spalten.vertical = hochformat
	spalten.add_theme_constant_override("separation", 16)
	info_liste.add_child(spalten)
	var links := VBoxContainer.new()
	links.add_theme_constant_override("separation", 9)
	spalten.add_child(links)
	var rechts := VBoxContainer.new()
	rechts.add_theme_constant_override("separation", 6)
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not tiere.is_empty():
		var alte_stelle: int = info_scroll.scroll_vertical if is_instance_valid(info_scroll) and info_fenster.visible else 0
		info_scroll = ScrollContainer.new()
		info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		info_scroll.custom_minimum_size = Vector2(620, mini(tiere.size(), 6) * 82) if hochformat else Vector2(472, 470)
		spalten.add_child(info_scroll)
		info_scroll.add_child(rechts)
		info_scroll.set_deferred.call_deferred("scroll_vertical", alte_stelle)
	if not welt.gehege_sichtbar(nummer):
		var warnung := _label("Kein Weg führt hierher! Baue einen Weg bis an den Zaun,\ndamit Gäste die Tiere sehen können.", 20)
		warnung.add_theme_color_override("font_color", Stil.tinte(Color(1, 0.5, 0.4)))
		links.add_child(warnung)
	if not tiere.is_empty():
		var n: float = welt.neuheit(nummer)
		var neu_label := _label("Neuheit: %d %%  ·  %s" % [roundi(n * 100.0), welt.neuheit_text(nummer)], 18)
		neu_label.add_theme_color_override("font_color", Stil.tinte(Color(0.5, 1.0, 0.55) if n > 1.0 else (Color(1, 0.85, 0.4) if n > 0.65 else Color(1, 0.5, 0.4))))
		links.add_child(neu_label)
	# Brut-Anbau
	var brut_reihe := HBoxContainer.new()
	brut_reihe.add_theme_constant_override("separation", 12)
	links.add_child(brut_reihe)
	if welt.gehege[nummer]["brut"]:
		var brut_spalte := VBoxContainer.new()
		brut_spalte.add_theme_constant_override("separation", 4)
		brut_reihe.add_child(brut_spalte)
		var kopf := _label("Brut-Anbau", 20)
		kopf.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.6, 0.75)))
		brut_spalte.add_child(kopf)
		info_brut_text = _label("", 18)
		info_brut_text.custom_minimum_size.x = 600
		info_brut_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		brut_spalte.add_child(info_brut_text)
		info_brut_balken = ProgressBar.new()
		info_brut_balken.custom_minimum_size = Vector2(600, 18)
		info_brut_balken.show_percentage = false
		info_brut_balken.max_value = 1.0
		brut_spalte.add_child(info_brut_balken)
		_gehege_info_aktualisieren()
	else:
		var bau := TierDaten.bau_daten("brut")
		var anbauen := _knopf("Brut-Anbau\n%d $" % bau["preis"], func():
			spiel.brut_anbau_bauen(nummer)
			zeige_gehege_info(nummer))
		anbauen.custom_minimum_size = Vector2(190, 60)
		anbauen.disabled = spiel.geld < int(bau["preis"]) or spiel.level < int(bau["level"])
		brut_reihe.add_child(anbauen)
		brut_reihe.add_child(_label("Mit einem Brut-Anbau bekommen Männchen und Weibchen\nderselben Art hier Babys.", 17))
	var gestalten_reihe := HBoxContainer.new()
	gestalten_reihe.add_theme_constant_override("separation", 12)
	links.add_child(gestalten_reihe)
	var gestalten := _knopf("Gehege\ngestalten", func(): spiel.gestalten_starten(nummer))
	gestalten.custom_minimum_size = Vector2(190, 60)
	Stil.knopf_farbe(gestalten, Stil.BLAU)
	gestalten_reihe.add_child(gestalten)
	gestalten_reihe.add_child(_label("Boden malen, Bäume, Felsen, Teiche und Hütten:\nJe besser es passt, desto glücklicher die Tiere.", 17))
	if tiere.is_empty():
		links.add_child(_label("Noch leer. Setze ein Tier aus der Kiste ein: Das Gehege verwandelt\nsich dann in seinen Lebensraum. Hier wohnt immer nur eine Tierart."))
	else:
		# Tierglück und Pflege
		var g: Dictionary = welt.gehege[nummer]
		var gl: int = welt.glueck(nummer)
		var gl_reihe := HBoxContainer.new()
		gl_reihe.add_theme_constant_override("separation", 12)
		links.add_child(gl_reihe)
		var gl_text := _label("Glück: %d %%%s" % [gl, ("   (Deko +%d)" % roundi(welt.deko_bei(nummer) / 3.0)) if welt.deko_bei(nummer) > 0 else ""], 22)
		gl_text.add_theme_color_override("font_color", Stil.tinte(Color(1.0 - gl / 100.0, 0.9, 0.3)))
		gl_reihe.add_child(gl_text)
		var art_name: String = TierDaten.TIERE[welt.gehege_art(nummer)]["name"]
		var gruppe_text: String = "lebt lieber allein" if welt.einzelgaenger(welt.gehege_art(nummer)) else "lebt gern in der Gruppe (3 oder mehr)"
		var hinweis_gruppe := _label("%s %s" % [art_name, gruppe_text], 17)
		hinweis_gruppe.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.85, 0.8)))
		gl_reihe.add_child(hinweis_gruppe)
		# Bedürfnisse als Balken
		var b: Dictionary = welt.beduerfnisse(nummer)
		var raster := GridContainer.new()
		raster.columns = 4
		raster.add_theme_constant_override("h_separation", 10)
		raster.add_theme_constant_override("v_separation", 4)
		links.add_child(raster)
		for k in welt.BEDUERFNIS_GEWICHT:
			var wert: float = b[k]
			var name_l := _label(welt.BEDUERFNIS_NAMEN[k], 18)
			name_l.custom_minimum_size.x = 130
			raster.add_child(name_l)
			var balken := ProgressBar.new()
			balken.custom_minimum_size = Vector2(150, 20)
			balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			balken.max_value = 1.0
			balken.value = wert
			balken.show_percentage = false
			var fuell := Stil.balken_fuellung(Color(0.9, 0.3, 0.2) if wert < 0.4 else (Color(0.95, 0.75, 0.2) if wert < 0.75 else Color(0.35, 0.8, 0.35)))
			balken.add_theme_stylebox_override("fill", fuell)
			raster.add_child(balken)
		var problem: String = welt.groesstes_problem(nummer)
		if problem != "":
			var tipps := {
				"futter": "Die Tiere haben Hunger: Füttern, oder einen Tierpfleger einstellen (Zoo > Personal).",
				"lebensraum": "Das Gehege passt nicht gut: Tippe auf \"Gehege gestalten\" und erfülle die Wünsche.",
				"platz": "Zu eng! Stelle weniger Dinge ins Gehege oder setze ein Tier um.",
				"artgenossen": "Zu allein! Setze weitere Tiere dieser Art ein." if not welt.einzelgaenger(welt.gehege_art(nummer)) else "Zu viele Tiere: Diese Art lebt lieber allein.",
				"beschaeftigung": "Langeweile! Kaufe Spielzeug oder stelle Klettergerüst, Baumstamm, Felsen oder eine Höhle auf.",
				"sauberkeit": "Schmutzig! Miste aus, oder stelle einen Tierpfleger ein.",
				"krank": "Ein Tier ist krank! Rufe den Tierarzt, oder stelle einen ein (Zoo > Personal).",
			}
			var tipp := _label("Tipp: " + tipps[problem], 18)
			tipp.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.75, 0.4)))
			tipp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tipp.custom_minimum_size.x = 600
			links.add_child(tipp)
		var pflege := HFlowContainer.new()
		pflege.add_theme_constant_override("h_separation", 8)
		pflege.add_theme_constant_override("v_separation", 8)
		links.add_child(pflege)
		var kosten_text := _label("Futter: %d $ pro Tag (ein voller Napf reicht einen halben Tag).   Lockt Gäste: %d %%" % [welt.futter_pro_tag(nummer), roundi(welt.gaeste_faktor(nummer) * 100)], 18)
		kosten_text.add_theme_color_override("font_color", Stil.tinte(Color(0.85, 0.85, 0.75)))
		kosten_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		links.add_child(kosten_text)
		var fk: int = welt.fuetter_kosten(nummer)
		var futter := _knopf("Füttern\n%d $" % fk if fk > 0 else "Satt", func():
			spiel.gehege_fuettern(nummer)
			zeige_gehege_info(nummer))
		futter.custom_minimum_size = Vector2(130, 60)
		pflege.add_child(futter)
		var mist: float = g["mist"]
		var misten := _knopf("Ausmisten" if mist > 0.05 else "Sauber", func():
			spiel.gehege_ausmisten(nummer)
			zeige_gehege_info(nummer))
		misten.custom_minimum_size = Vector2(130, 60)
		misten.disabled = mist <= 0.05
		pflege.add_child(misten)
		if welt.kranke_im_gehege(nummer) > 0:
			var arzt := _knopf("Tierarzt rufen\n%d $" % spiel.tierarzt_kosten(), func():
				spiel.tierarzt_rufen(nummer)
				zeige_gehege_info(nummer))
			arzt.custom_minimum_size = Vector2(170, 60)
			arzt.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
			pflege.add_child(arzt)
		if not g["spielzeug"]:
			var spiel_knopf := _knopf("Spielzeug\n%d $" % TierDaten.SPIELZEUG_PREIS, func():
				spiel.gehege_spielzeug(nummer)
				zeige_gehege_info(nummer))
			spiel_knopf.custom_minimum_size = Vector2(130, 60)
			if spiel.level < TierDaten.SPIELZEUG_LEVEL:
				spiel_knopf.text = "Spielzeug\nab Level %d" % TierDaten.SPIELZEUG_LEVEL
				spiel_knopf.disabled = true
			pflege.add_child(spiel_knopf)
		if not g["automat"]:
			var automat := _knopf("Futterautomat\n%d $" % TierDaten.AUTOMAT_PREIS, func():
				spiel.gehege_automat(nummer)
				zeige_gehege_info(nummer))
			automat.custom_minimum_size = Vector2(160, 60)
			if spiel.level < TierDaten.AUTOMAT_LEVEL:
				automat.text = "Futterautomat\nab Level %d" % TierDaten.AUTOMAT_LEVEL
				automat.disabled = true
			pflege.add_child(automat)
	for i in tiere.size():
		var tier: Dictionary = tiere[i]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 10)
		reihe.add_child(_tier_bild(tier["art"], Vector2(72, 62), 1.35))
		var s := TierDaten.seltenheit_von(tier["art"])
		var zweite := "%s, lockt +%d" % [TierDaten.SELTENHEIT_NAMEN[s], TierDaten.wert_von(tier["art"])]
		match tier["phase"]:
			"schwanger":
				zweite = "Ist schwanger!"
			"aufzucht":
				zweite = "Zieht %d %s groß" % [tier["babys"].size(), "Junges" if tier["babys"].size() == 1 else "Junge"]
		var text := _label("%s, %s\n%s" % [TierDaten.name_von(tier["art"]), TierDaten.geschlecht_name(tier["art"]), zweite], 17)
		text.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.6, 0.75) if tier["phase"] != "" else TierDaten.SELTENHEIT_FARBEN[s]))
		text.custom_minimum_size = Vector2(150, 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reihe.add_child(text)
		var index: int = i
		var beschaeftigt: bool = tier["phase"] != ""
		var raus := _knopf("In die\nKiste", func():
			spiel.tier_aus_gehege(nummer, index, false)
			zeige_gehege_info(nummer))
		raus.custom_minimum_size = Vector2(82, 58)
		raus.add_theme_font_size_override("font_size", 16)
		raus.disabled = beschaeftigt
		reihe.add_child(raus)
		var weg := _knopf("Verkaufen\n%d $" % TierDaten.preis_von(tier["art"]), func():
			spiel.tier_aus_gehege(nummer, index, true)
			zeige_gehege_info(nummer))
		weg.custom_minimum_size = Vector2(104, 58)
		weg.add_theme_font_size_override("font_size", 16)
		weg.disabled = beschaeftigt
		reihe.add_child(weg)
		rechts.add_child(_karte(reihe, Stil.KARTE, _rand_farbe(s), 5))
	_oeffne(info_fenster)


const HILFE := [
	["hammer", "Gehege bauen", "Tippe auf \"Bauen\" und mal ein Gehege mit dem Finger auf die Wiese, in jeder Form, neben einem Weg. Über Gemaltes wischen = wegradieren. Dann oben auf \"Gehege bauen\" tippen."],
	["kiste", "Tiere einsetzen", "Öffne die \"Kiste\" und setze deine Tiere ins Gehege. In jedem Gehege wohnt nur eine Tierart."],
	["blume", "Gehege gestalten", "Tippe ein Gehege an und dann auf \"Gehege gestalten\": Boden, Bäume, Felsen, Teiche und Hütten. Passt es zu den Wünschen der Tiere, sind sie glücklicher."],
	["herz", "Tiere pflegen", "Tiere brauchen Futter, Platz, Artgenossen, Beschäftigung und ein sauberes Gehege. Fehlt etwas, zeigen sie es in einer Gedankenblase. Futter kostet jeden Tag Geld."],
	["kompass", "Expedition", "Lasso-Ritt: Finger halten, wischen, loslassen und in der Luft tippen. Seltene Tiere locken viel mehr Gäste an! Ab Level 3 kannst du auch angeln. Die Fische kommen ins Aquariat (Bauen, Spezial)."],
	["gast", "Gäste", "Gäste zahlen Eintritt. Sie brauchen Imbiss, Toiletten, Bänke und Mülleimer: Erst sie schaffen Platz für mehr Gäste. Bei Regen und nachts kommen weniger."],
	["stern", "Abwechslung", "Gehege werden mit der Zeit langweilig: Gestalte um, bring neue Tiere oder Babys! Ein Brut-Anbau am Gehege sorgt für Babys."],
	["auftrag", "Level und Aufträge", "Sammle Erfahrung und schaffe die Level-Ziele unter \"Aufträge\". Jedes Level schaltet Neues frei. Die Gäste erwarten dann aber auch mehr Tierarten und Deko."],
	["zoo", "Dein Zoo", "Unter \"Zoo\" stellst du Preise ein, stellst Personal ein und siehst Einnahmen und Ausgaben. Im \"Markt\" verkaufst du Tiere."],
	["skill", "Prüfer und Skills", "Ab Level 3 kommen Überraschungen und der Zoo-Prüfer. Je 5 Bewertungen mit 5 Sternen geben einen Skillpunkt für den Skillbaum: neue Karten, Kleintierhaus, Gewächshaus und mehr."],
	["karte", "Karten", "Bauernhof, Savanne, Eiswelt, Dschungel: Schalte sie mit Aufgaben, Skill und Geld frei. Verbinde sie mit einem Weg bis zum Tor."],
	["pfote", "Safari in der Savanne", "Hier baust du Unterschlüpfe statt Gehege, die Tiere laufen frei herum. Male eine Jeep-Spur für die Gäste. Löwen jagen, Pflanzenfresser fressen Gras. Halte das Gleichgewicht!"],
]


func _baue_hilfe() -> void:
	var teile := _fenster("So spielst du")
	hilfe_fenster = teile[0]
	var inhalt: VBoxContainer = teile[1]
	var ziel := _label("Ziel: Sammle so viele verschiedene Tiere wie möglich!  Ein Finger = verschieben, zwei Finger = zoomen.", 18)
	ziel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ziel.custom_minimum_size.x = 300
	inhalt.add_child(ziel)
	hilfe_scroll = ScrollContainer.new()
	hilfe_scroll.custom_minimum_size = Vector2(1040, 430)
	hilfe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(hilfe_scroll)
	hilfe_raster = GridContainer.new()
	hilfe_raster.columns = 2
	hilfe_raster.add_theme_constant_override("h_separation", 10)
	hilfe_raster.add_theme_constant_override("v_separation", 10)
	hilfe_raster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hilfe_scroll.add_child(hilfe_raster)
	for h in HILFE:
		var zeile := HBoxContainer.new()
		zeile.add_theme_constant_override("separation", 12)
		var bild := _symbol_bild(h[0], 52.0)
		if h[0] == "pfote":
			bild.self_modulate = Color(0.95, 0.75, 0.45) # Weiß wäre auf der hellen Karte kaum zu sehen
		zeile.add_child(bild)
		var spalte := VBoxContainer.new()
		spalte.add_theme_constant_override("separation", 0)
		spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zeile.add_child(spalte)
		spalte.add_child(_zoo_ueberschrift(h[1]))
		var text := _label(h[2], 17)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = 405
		spalte.add_child(text)
		hilfe_raster.add_child(_karte(zeile, Stil.KARTE, Stil.KARTE_RAND, 10))
	var reihe := HBoxContainer.new()
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("separation", 20)
	inhalt.add_child(reihe)
	var los := _knopf("Los geht's!", func(): hilfe_fenster.visible = false)
	los.custom_minimum_size = Vector2(240, 62)
	reihe.add_child(los)
	neu_knopf = _knopf("Neues Spiel", _neu_gedrueckt)
	neu_knopf.custom_minimum_size = Vector2(240, 62)
	Stil.knopf_farbe(neu_knopf, Stil.ROT)
	reihe.add_child(neu_knopf)


func _neu_gedrueckt() -> void:
	if neu_knopf.text == "Neues Spiel":
		neu_knopf.text = "Wirklich? Nochmal!"
		return
	neu_knopf.text = "Neues Spiel"
	hilfe_fenster.visible = false
	spiel.neues_spiel()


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
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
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
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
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
	var text := "Du hast gefangen: %s (%s)  –  %s" % [TierDaten.name_von(fang_art), TierDaten.geschlecht_name(fang_art), TierDaten.SELTENHEIT_NAMEN[s]]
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
	_geld_zaehlen(delta)
	_konfetti_bewegen(delta)
	if titel_bildschirm and titel_bildschirm.visible:
		titel_bildschirm.queue_redraw()
	if meldung_zeit > 0.0:
		meldung_zeit -= delta
		if meldung_zeit <= 0.0:
			meldung_box.visible = false
	if info_fenster.visible:
		_gehege_info_aktualisieren()
	if haus_fenster.visible:
		_haus_timer -= delta
		for b in haus_plaetze:
			b.queue_redraw()
		if _haus_timer <= 0.0:
			_haus_timer = 1.0
			_haus_info_setzen()
	_fenster_einpassen()
	_leisten_anordnen()
	if angel_phase != "":
		_angeln_weiter(delta)
	if aq_fenster.visible:
		aq_hinten.queue_redraw()
		for b in aq_becken:
			b.queue_redraw()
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
	if entwurf_leiste and entwurf_leiste.visible:
		entwurf_anzeigen()
	var welt = spiel.welt
	if _geld_anzeige < 0.0:
		_geld_anzeige = spiel.geld
	var anzahl := 0
	var gaeste_jetzt := 0
	for w in spiel.welten:
		for gast in w.gaeste:
			gaeste_jetzt += gast.get("passagiere", 1)
		for nummer in w.gehege:
			anzahl += w.gehege[nummer]["tiere"].size()
		anzahl += w.wildtiere.size()
	if safari_fenster.visible:
		_safari_neu += get_process_delta_time()
		if _safari_neu > 2.0:
			_safari_neu = 0.0
			_safari_fuellen()
	gaeste_label.text = "%d" % gaeste_jetzt
	tiere_label.text = str(anzahl)
	arten_label.text = "%d/%d" % [spiel.entdeckt.size() + spiel.fische_entdeckt.size(), TierDaten.TIERE.size() + FischDaten.FISCHE.size()]
	wetter_knopf.text = "%s   %s" % [spiel.uhrzeit(), spiel.wetter_name()]
	if spiel.pruefer_anzeige() != "":
		wetter_knopf.text += "   ·   " + spiel.pruefer_anzeige()
	wetter_bild.queue_redraw()
	attr_label.text = "%d" % spiel.beliebtheit_gesamt()
	if spiel.level < TierDaten.MAX_LEVEL and spiel.xp >= TierDaten.xp_fuer_level(spiel.level):
		level_label.text = "Level %d  Ziele!" % spiel.level
	else:
		level_label.text = "Level %d" % spiel.level
	level_balken.value = float(spiel.xp) / TierDaten.xp_fuer_level(spiel.level)
	sterne_bild.queue_redraw()
	var skill_bild: Control = skills_knopf.get_meta("symbol_bild")
	if skill_bild.get_meta("zahl") != spiel.skillpunkte:
		skill_bild.set_meta("zahl", spiel.skillpunkte)
		skill_bild.queue_redraw()
	var fertig: int = spiel.auftraege_fertig()
	var auftrag_bild: Control = auftraege_knopf.get_meta("symbol_bild")
	if auftrag_bild.get_meta("zahl") != fertig:
		auftrag_bild.set_meta("zahl", fertig)
		auftrag_bild.queue_redraw()
	for id in bau_level:
		var b: Button = bau_knoepfe[id]
		var sperre: String = spiel.bau_sperre(id)
		var gesperrt := sperre != ""
		var daten := TierDaten.bau_daten(id)
		if b.disabled != gesperrt or b.get_meta("info").text == "":
			b.disabled = gesperrt
			var groesse: int = daten["groesse"]
			b.get_meta("info").text = sperre.replace(" lernen", "") if gesperrt else ("%d $  ·  %dx%d" % [daten["preis"], groesse, groesse])
			if id == "gehege" and not gesperrt:
				b.get_meta("info").text = "ab %d $  ·  frei malen" % spiel.welt.gehege_preis(spiel.welt.GEHEGE_MIN)
			if id == "brut" and not gesperrt:
				b.get_meta("info").text = "%d $  ·  am Gehege" % daten["preis"]
			b.get_meta("bild").queue_redraw()
	if auftraege_fenster.visible and _auftraege_zustand() != _auftraege_stand:
		auftraege_neu_fuellen()
	if zoo_fenster.visible and _zoo_zustand() != _zoo_stand:
		zoo_neu_fuellen()
	karte_label.text = TierDaten.KARTEN[spiel.aktive_karte]["name"]
	if not spiel.karte_verbunden(spiel.aktive_karte):
		karte_label.text += " (nicht verbunden!)"
		karte_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4))
	else:
		karte_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.6))
	var kiste_bild: Control = kiste_knopf.get_meta("symbol_bild")
	if kiste_bild.get_meta("zahl") != spiel.kiste.size():
		kiste_bild.set_meta("zahl", spiel.kiste.size())
		kiste_bild.queue_redraw()
	for i in expedition_knoepfe.size():
		var kosten: int = TierDaten.GEBIETE[i]["kosten"]
		var offen: bool = spiel.freigeschaltet[i]
		expedition_knoepfe[i].disabled = not offen or _minispiel_aktiv() or spiel.geld < kosten
		expedition_knoepfe[i].text = "Starten" if offen else "Gesperrt"
	var angeln_erlaubt: bool = spiel.level >= FischDaten.ANGEL_LEVEL
	angel_knopf.disabled = not angeln_erlaubt or _minispiel_aktiv() or spiel.geld < FischDaten.ANGEL_PREIS
	angel_knopf.text = "Angeln" if angeln_erlaubt else "Ab Level %d" % FischDaten.ANGEL_LEVEL
	if expedition_fenster.visible:
		serie_label.text = "Finger halten = reiten,  wischen = ausweichen,  loslassen = springen,  in der Luft tippen = Lasso.\nReite ein wildes Tier 20 Sekunden, dann gehört es dir!"
		koeder_schalter.set_pressed_no_signal(spiel.koeder_an)
		koeder_schalter.text = "Angelköder benutzen (%d)" % spiel.koeder
		netz_schalter.set_pressed_no_signal(spiel.netz_an)
		netz_schalter.text = "Netz mitnehmen (%d)" % spiel.netze
		for stufe in 4:
			tier_koeder_knoepfe[stufe].text = "%s\n%d $\nhast %d" % [TierDaten.SELTENHEIT_NAMEN[stufe], spiel.TIER_KOEDER_PREIS[stufe], spiel.tier_koeder[stufe]]
			if stufe > TierDaten.hoechste_stufe():
				tier_koeder_knoepfe[stufe].text = "%s\nSkill nötig" % TierDaten.SELTENHEIT_NAMEN[stufe]
		for i in koeder_wahl_knoepfe.size():
			var wahl := i - 1
			var b := koeder_wahl_knoepfe[i]
			b.text = "Ohne" if wahl < 0 else "%s\n(%d)" % [TierDaten.SELTENHEIT_NAMEN[wahl], spiel.tier_koeder[wahl]]
			b.disabled = wahl >= 0 and spiel.tier_koeder[wahl] <= 0
			b.set_pressed_no_signal(spiel.koeder_wahl == wahl)
		var frei: bool = spiel.taegliche_verfuegbar()
		taeglich_knopf.disabled = not frei or _minispiel_aktiv()
		taeglich_knopf.text = "Los!" if frei else "Morgen wieder"


func _oeffne(f: Control) -> void:
	for anderes in fenster:
		if (anderes != fang_fenster or not fang_aktiv) and (anderes != angel_fenster or angel_phase == ""):
			anderes.visible = false
	if fang_fenster.visible or angel_fenster.visible:
		return
	if f == kiste_fenster:
		kiste_neu_fuellen()
	elif f == auftraege_fenster:
		auftraege_neu_fuellen()
	elif f == markt_fenster:
		markt_neu_fuellen()
	elif f == karten_fenster:
		karten_neu_fuellen()
	elif f == skills_fenster:
		skills_neu_fuellen()
	elif f == album_fenster:
		album_neu_fuellen()
	elif f == zoo_fenster:
		zoo_neu_fuellen()
	elif f == expedition_fenster:
		for i in expedition_tierlisten.size():
			var namen := []
			var alle: Array = TierDaten.GEBIETE[i]["tiere"]
			for art in alle:
				if spiel.entdeckt.has(art):
					namen.append(TierDaten.name_von(art))
			expedition_tierlisten[i].text = "%d von %d Tieren entdeckt%s" % [namen.size(), alle.size(), (": " + ", ".join(namen)) if not namen.is_empty() else ""]
			if not spiel.freigeschaltet[i]:
				expedition_tierlisten[i].text = "Schalte die Karte unter \"Karten\" frei."
		if spiel.level < FischDaten.ANGEL_LEVEL:
			angel_liste.text = "Ab Zoo-Level %d. Die Fische kommen ins Aquariat." % FischDaten.ANGEL_LEVEL
		else:
			var namen := []
			for art in FischDaten.FISCHE:
				if spiel.fische_entdeckt.has(art):
					namen.append(FischDaten.name_von(art))
			angel_liste.text = "%d von %d Fischen entdeckt%s" % [namen.size(), FischDaten.FISCHE.size(), (": " + ", ".join(namen)) if not namen.is_empty() else ""]
		_neu_malen(expedition_raster)
	elif f == aq_fenster:
		_aquariat_aktualisieren()
	f.visible = true


## Alle gemalten Bilder darin neu malen (z.B. wenn eine Karte freigeschaltet wurde).
func _neu_malen(c: Control) -> void:
	c.queue_redraw()
	for kind in c.get_children():
		if kind is Control:
			_neu_malen(kind)


func schliesse_fenster() -> void:
	for f in fenster:
		if f != fang_fenster and f != angel_fenster:
			f.visible = false


func meldung(text: String, dauer := 3.0) -> void:
	if titel_bildschirm and titel_bildschirm.visible:
		_wartende_meldung = [text, dauer] # erst nach dem Startbildschirm zeigen
		return
	# Zu lange Zeilen umbrechen, damit die Meldung auf den Bildschirm passt
	meldung_label.text = _umbrechen(text, wurzel.size.x - (90.0 if hochformat else 560.0), 21)
	meldung_box.reset_size()
	meldung_box.position.y = obere_leiste.size.y + (70.0 if hochformat else 6.0)
	meldung_box.position.x = (wurzel.size.x - meldung_box.get_combined_minimum_size().x) / 2.0
	meldung_box.visible = true
	meldung_zeit = dauer


func modus_anzeigen(modus: String) -> void:
	var im_baumenue: bool = modus in spiel.BAU_MODI
	modus_knoepfe["ansehen"].set_pressed_no_signal(modus == "ansehen")
	modus_knoepfe["bauen"].set_pressed_no_signal(im_baumenue)
	bau_leiste.visible = im_baumenue
	werkzeug_leiste.visible = im_baumenue
	if im_baumenue:
		_bau_sichtbarkeit()
	# Beim Auswählen eines Baus den passenden Reiter zeigen
	if bau_knoepfe.has(modus) and bau_level.has(modus) and bau_knoepfe[modus].get_meta("kategorie") != bau_kategorie:
		bau_kategorie_zeigen(bau_knoepfe[modus].get_meta("kategorie"))
	for m in bau_knoepfe:
		bau_knoepfe[m].set_pressed_no_signal(m == modus)
	_leisten_anordnen()
	entwurf_anzeigen()
	var safari: bool = spiel.welt.safari
	match modus:
		"ansehen" when safari:
			hinweis_label.text = "Safari: Tippe auf einen Unterschlupf oder ein Tier, um das Ökosystem zu sehen."
		"einsetzen" when safari:
			hinweis_label.text = "Tippe auf einen Unterschlupf, um das Tier dort einziehen zu lassen."
		"spur":
			hinweis_label.text = "Wische über die Savanne, um eine Jeep-Spur zu malen. Sie muss am Eingang beginnen."
		"unterschlupf":
			hinweis_label.text = "Tippe auf eine freie Stelle (2x2). Nochmal tippen zum Bauen. Ein Weg ist nicht nötig."
		"blumen", "brunnen", "statue" when safari:
			hinweis_label.text = "Deko macht die Safari schöner für die Gäste. Nochmal tippen zum Bauen."
		"bauen":
			hinweis_label.text = "Baumenü: Tippe auf Gebautes, um es auszuwählen. Dann tippe dorthin, wo es hin soll, oder ziehe es."
		"essen", "merch", "toilette", "muelleimer":
			hinweis_label.text = "Tippe auf eine freie Wiese neben einem Weg. Nochmal tippen zum Bauen."
		"blumen", "bank", "brunnen", "statue":
			hinweis_label.text = "Tippe neben ein Gehege. Nochmal tippen zum Bauen. Deko macht die Tiere glücklicher."
		"brut":
			hinweis_label.text = "Tippe auf ein Gehege, um den Brut-Anbau anzubauen."
		"aquariat":
			hinweis_label.text = "Tippe auf eine freie Wiese neben einem Weg (3x3). Nochmal tippen zum Bauen."
		"ansehen":
			hinweis_label.text = "Tippe auf ein Gehege, um die Tiere anzusehen."
		"weg":
			hinweis_label.text = "Wische über die Wiese, um Wege zu bauen."
		"pfad":
			hinweis_label.text = "Wische über die Wiese, um Graspfade einzuzeichnen. Gäste laufen darauf wie auf Wegen."
		_ when modus.begins_with("boden_"):
			hinweis_label.text = "Wische über die Wiese, um den Boden zu malen. \"Gras\" macht es wieder grün."
		"gehege":
			hinweis_label.text = "Male das Gehege mit dem Finger auf die Wiese (%d bis %d Felder). Über Gemaltes wischen = wegradieren. Dann oben auf \"Gehege bauen\"." % [spiel.welt.GEHEGE_MIN, spiel.welt.gehege_max()]
		"abriss":
			hinweis_label.text = "Tippe auf Weg, Gehege, Stand oder Baum zum Abreißen (halbes Geld zurück)."
		"einsetzen":
			hinweis_label.text = "Tippe auf ein Gehege mit grünem Rahmen, um das Tier einzusetzen."
		"gestalten":
			hinweis_label.text = "Wähle unten Boden oder ein Ding und tippe ins Gehege. Über Boden kannst du auch wischen."


## Liegt dieser Bildschirmpunkt auf der Oberfläche (dann nicht in die Welt tippen)?
func ist_ueber_ui(pos: Vector2) -> bool:
	for f in fenster:
		if f.visible:
			return true
	if bau_leiste.visible and bau_leiste.get_global_rect().has_point(pos):
		return true
	if werkzeug_leiste.visible and werkzeug_leiste.get_global_rect().has_point(pos):
		return true
	if gestalten_leiste.visible and gestalten_leiste.get_global_rect().has_point(pos):
		return true
	if wetter_knopf.get_global_rect().has_point(pos):
		return true
	return obere_leiste.get_global_rect().has_point(pos) or (untere_leiste.visible and untere_leiste.get_global_rect().has_point(pos))


func _minispiel_aktiv() -> bool:
	return fang_aktiv or angel_phase != "" or (ritt != null and ritt.visible)


## Kleines Konfetti, z.B. wenn beim Lasso-Ritt ein Tier gefangen wurde.
func konfetti_klein() -> void:
	var breite: float = wurzel.size.x
	for i in 50:
		_konfetti.append({
			"pos": Vector2(breite / 2.0 + randf_range(-150, 150), wurzel.size.y * 0.3),
			"tempo": Vector2(randf_range(-260, 260), randf_range(-420, -120)),
			"farbe": Color.from_hsv(randf(), 0.75, 1.0), "winkel": randf() * TAU, "dreh": randf() * TAU,
			"t": 0.0, "dauer": randf_range(1.2, 2.0), "schwer": true,
		})


## Fenster: Mit welchem Zoo-Tier willst du reiten?
func _baue_reittier_wahl() -> void:
	var teile := _fenster("Wähle dein Reittier")
	reittier_fenster = teile[0]
	reittier_titel = teile[2]
	var inhalt: VBoxContainer = teile[1]
	var text := _label("Nur Tiere aus deinen Gehegen können mit. Sie kommen danach wieder nach Hause.", 18)
	text.add_theme_color_override("font_color", Stil.tinte(Color(0.8, 0.9, 0.8)))
	inhalt.add_child(text)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	reittier_liste = GridContainer.new()
	reittier_liste.columns = 4
	reittier_liste.add_theme_constant_override("h_separation", 10)
	reittier_liste.add_theme_constant_override("v_separation", 10)
	scroll.add_child(reittier_liste)


func zeige_reittier_wahl(gebiet: int, taeglich := false) -> void:
	reittier_gebiet = gebiet
	reittier_taeglich = taeglich
	if taeglich:
		reittier_titel.text = "Tägliche Expedition: %s  (gratis)" % TierDaten.GEBIETE[gebiet]["name"]
	else:
		reittier_titel.text = "Reittier für: %s  (%d $)" % [TierDaten.GEBIETE[gebiet]["name"], TierDaten.GEBIETE[gebiet]["kosten"]]
	for kind in reittier_liste.get_children():
		reittier_liste.remove_child(kind)
		kind.queue_free()
	reittier_liste.columns = 3 if hochformat else 4
	for art in spiel.reittiere():
		var feld := VBoxContainer.new()
		feld.add_theme_constant_override("separation", 2)
		feld.custom_minimum_size = Vector2(150, 0)
		reittier_liste.add_child(_karte(feld, Stil.KARTE, Stil.KARTE_RAND, 5))
		feld.add_child(_tier_bild(art, Vector2(150, 90), 1.4))
		var name := _label("%s\n%s" % [TierDaten.name_von(art).replace(" (schimmernd)", " *"), TierDaten.geschlecht_name(art)], 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		feld.add_child(name)
		var a: String = art
		var los := _knopf("Reiten!", func(): spiel.ritt_starten(reittier_gebiet, a, reittier_taeglich))
		los.custom_minimum_size = Vector2(150, 54)
		feld.add_child(los)
	_oeffne(reittier_fenster)


## Ein kleines Bild, auf das ein Fisch gezeichnet wird.
func _fisch_bild(art: String, groesse: Vector2, skala: float, unbekannt := false) -> Control:
	var bild := Control.new()
	bild.custom_minimum_size = groesse
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if unbekannt:
		bild.material = _schatten_material()
	bild.draw.connect(func():
		# Lange Fische etwas kleiner, damit sie ins Bild passen
		var g: float = FischDaten.FISCHE[art]["groesse"] * (1.5 if art in ["hai", "rochen"] else 1.0)
		FischDaten.zeichne(bild, art, bild.size / 2, skala * 0.9 / g, false))
	return bild


# ---------------------------------------------------------------- Wetter-Anzeige

func _baue_wetter_anzeige() -> void:
	wetter_knopf = Button.new()
	wetter_knopf.position = Vector2(10, 56)
	wetter_knopf.custom_minimum_size = Vector2(230, 52)
	wetter_knopf.alignment = HORIZONTAL_ALIGNMENT_LEFT
	wetter_knopf.focus_mode = Control.FOCUS_NONE
	wetter_knopf.add_theme_font_size_override("font_size", 20)
	for zustand in ["normal", "hover", "pressed", "hover_pressed"]:
		var st := Stil.schild(54)
		wetter_knopf.add_theme_stylebox_override(zustand, st)
	wetter_knopf.add_theme_color_override("font_pressed_color", Color.WHITE)
	wetter_knopf.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	wetter_knopf.pressed.connect(func(): meldung(spiel.wetter_erklaerung(), 6.0))
	wurzel.add_child(wetter_knopf)
	# Fenster sollen über der Anzeige liegen
	wurzel.move_child(wetter_knopf, 2)
	wetter_bild = Control.new()
	wetter_bild.position = Vector2(6, 4)
	wetter_bild.size = Vector2(44, 44)
	wetter_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wetter_bild.draw.connect(func(): _zeichne_wetter_symbol(wetter_bild, Vector2(22, 22), 1.0))
	wetter_knopf.add_child(wetter_bild)


## Sonne, Mond, Wolke, Regen oder Gewitter als kleines Symbol.
func _zeichne_wetter_symbol(c: CanvasItem, m: Vector2, g: float) -> void:
	var nacht: bool = spiel.ist_nacht()
	var w: String = spiel.wetter
	var zeit := Time.get_ticks_msec() / 1000.0
	if w == "sonne" or w == "wolken":
		var himmels_pos := m + (Vector2(-5, -5) * g if w == "wolken" else Vector2.ZERO)
		if nacht:
			c.draw_circle(himmels_pos, 12 * g, Color(1.0, 0.95, 0.7))
			c.draw_circle(himmels_pos + Vector2(6, -4) * g, 10 * g, Color(0.24, 0.14, 0.07))
		else:
			for k in 8:
				var a := TAU * k / 8.0 + zeit * 0.5
				c.draw_line(himmels_pos + Vector2(cos(a), sin(a)) * 13 * g, himmels_pos + Vector2(cos(a), sin(a)) * 18 * g, Color(1.0, 0.85, 0.2), 3 * g)
			c.draw_circle(himmels_pos, 10 * g, Color(1.0, 0.85, 0.2))
	if w == "sonne":
		return
	var wolke := Color(0.92, 0.94, 0.97) if w == "wolken" else Color(0.55, 0.6, 0.7)
	var wm := m + Vector2(3, 3) * g
	c.draw_circle(wm + Vector2(-8, 2) * g, 8 * g, wolke)
	c.draw_circle(wm + Vector2(2, -3) * g, 10 * g, wolke)
	c.draw_circle(wm + Vector2(10, 3) * g, 7 * g, wolke)
	c.draw_rect(Rect2(wm + Vector2(-8, 2) * g, Vector2(18, 8) * g), wolke)
	if w == "regen":
		var schnee: bool = spiel.aktive_karte == 2
		for k in 3:
			var p := wm + Vector2(-6 + k * 7, 14 + fmod(zeit * 10.0 + k * 3, 6.0)) * g
			if schnee:
				c.draw_circle(p, 2 * g, Color.WHITE)
			else:
				c.draw_line(p, p + Vector2(-2, 5) * g, Color(0.5, 0.75, 1.0), 2 * g)
	elif w == "gewitter":
		c.draw_colored_polygon(PackedVector2Array([wm + Vector2(2, 8) * g, wm + Vector2(-4, 18) * g, wm + Vector2(1, 18) * g,
			wm + Vector2(-3, 26) * g, wm + Vector2(7, 14) * g, wm + Vector2(2, 14) * g]), Color(1.0, 0.9, 0.2))


# ---------------------------------------------------------------- Angeln

func _baue_angeln() -> void:
	var teile := _fenster("Angeln am Meer", false)
	angel_fenster = teile[0]
	angel_titel = teile[2]
	var inhalt: VBoxContainer = teile[1]
	angel_text = _label("", 22)
	angel_text.custom_minimum_size = Vector2(820, 0)
	angel_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inhalt.add_child(angel_text)
	angel_flaeche = Button.new()
	angel_flaeche.flat = true
	angel_flaeche.focus_mode = Control.FOCUS_NONE
	angel_flaeche.custom_minimum_size = Vector2(820, 360)
	angel_flaeche.clip_contents = true
	angel_flaeche.button_down.connect(func(): _angel_druck(true))
	angel_flaeche.button_up.connect(func(): _angel_druck(false))
	angel_flaeche.draw.connect(_zeichne_angeln)
	inhalt.add_child(angel_flaeche)
	angel_ergebnis = HBoxContainer.new()
	angel_ergebnis.add_theme_constant_override("separation", 20)
	angel_ergebnis.alignment = BoxContainer.ALIGNMENT_CENTER
	inhalt.add_child(angel_ergebnis)


func starte_angeln(art: String, kontext: Dictionary) -> void:
	for f in fenster:
		f.visible = false
	angel_art = art
	angel_kontext = kontext
	angel_phase = "warten"
	# Bei Regen beißen die Fische schneller an
	angel_warten = randf_range(2.0, 5.0) * (0.5 if kontext.get("regen", false) else 1.0)
	angel_distanz = 100.0
	angel_spannung = 0.0
	angel_halten = false
	angel_zieht = 0.0
	angel_zieh_timer = randf_range(1.5, 3.0)
	angel_zu_frueh = 0.0
	angel_titel.text = "Angeln am Meer"
	angel_flaeche.visible = true
	for kind in angel_ergebnis.get_children():
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
		kind.queue_free()
	angel_fenster.visible = true
	_angel_text_aktualisieren()


func _angel_druck(gedrueckt: bool) -> void:
	match angel_phase:
		"warten":
			if gedrueckt:
				# Zu früh gezogen: Der Fisch erschrickt und braucht etwas länger
				angel_warten += 1.5
				angel_zu_frueh = 1.3
		"biss":
			if gedrueckt:
				angel_phase = "drill"
				angel_halten = true
		"drill":
			angel_halten = gedrueckt
	_angel_text_aktualisieren()


func _angeln_weiter(delta: float) -> void:
	var s := FischDaten.seltenheit_von(angel_art)
	match angel_phase:
		"warten":
			angel_warten -= delta
			angel_zu_frueh -= delta
			if angel_warten <= 0.0:
				angel_phase = "biss"
				angel_biss = FischDaten.BISS_ZEIT[s]
		"biss":
			angel_biss -= delta
			if angel_biss <= 0.0:
				_angel_ende("Zu langsam! Der Fisch hat sich den Köder geschnappt und ist weg.")
				return
		"drill":
			angel_zieh_timer -= delta
			if angel_zieht > 0.0:
				angel_zieht -= delta
			elif angel_zieh_timer <= 0.0:
				angel_zieht = randf_range(0.8, 1.0 + 0.25 * s)
				angel_zieh_timer = randf_range(1.8, 3.5)
			var stark := 2.0 if angel_zieht > 0.0 else 1.0
			if angel_halten:
				angel_distanz -= 20.0 * delta
				angel_spannung += FischDaten.SPANNUNG[s] * stark * delta
			else:
				angel_spannung = max(0.0, angel_spannung - 45.0 * delta)
				angel_distanz += FischDaten.ZUG[s] * stark * delta
			if angel_spannung >= 100.0:
				_angel_ende("Ritsch! Die Schnur ist gerissen. Lass los, wenn die Schnur rot wird!")
				return
			if angel_distanz >= 125.0:
				_angel_ende("Der Fisch ist weggeschwommen. Halte öfter gedrückt!")
				return
			if angel_distanz <= 0.0:
				_angel_gefangen()
				return
	angel_flaeche.queue_redraw()
	_angel_text_aktualisieren()


func _angel_text_aktualisieren() -> void:
	match angel_phase:
		"warten":
			if angel_zu_frueh > 0.0:
				angel_text.text = "Zu früh! Der Fisch hat sich erschreckt. Warte noch ein bisschen..."
			else:
				angel_text.text = "Warte, bis der Schwimmer untertaucht. Dann tippe schnell aufs Wasser!"
		"biss":
			angel_text.text = "BISS! Tippe jetzt!"
		"drill":
			var text := "Halte gedrückt, um den Fisch einzuholen. Wird die Schnur rot: loslassen!"
			if angel_zieht > 0.0:
				text = "Er zieht stark! Lieber kurz loslassen!"
			if spiel.serie > 0:
				text += "   Serie x%d" % spiel.serie
			angel_text.text = text


func _angel_gefangen() -> void:
	angel_phase = ""
	angel_flaeche.visible = false
	var ergebnis: Dictionary = spiel.fisch_gefangen(angel_art)
	var s := FischDaten.seltenheit_von(angel_art)
	angel_titel.text = "Gefangen!"
	var text := "Du hast geangelt: %s  –  %s" % [FischDaten.name_von(angel_art), TierDaten.SELTENHEIT_NAMEN[s]]
	if ergebnis["neu"]:
		text += "\nNeu im Album!"
	if ergebnis["belohnung"] > 0:
		text += "\nAlle Meerestiere entdeckt! Belohnung: %d $!" % ergebnis["belohnung"]
	text += "\nSerie: x%d" % ergebnis["serie"]
	if not spiel.hat_aquariat():
		text += "\nDer Fisch wartet im Eimer. Baue ein Aquariat (Baumenü, Spezial), um ihn zu zeigen."
	angel_text.text = text
	angel_ergebnis.add_child(_fisch_bild(angel_art, Vector2(200, 130), 3.0))
	if spiel.hat_aquariat():
		var hin := _knopf("Ins Aquariat", func():
			angel_fenster.visible = false
			spiel.aquariat_oeffnen())
		hin.custom_minimum_size = Vector2(220, 70)
		angel_ergebnis.add_child(hin)
	var nochmal := _knopf("Nochmal angeln\n%d $" % FischDaten.ANGEL_PREIS, spiel.angeln_starten)
	nochmal.custom_minimum_size = Vector2(220, 70)
	nochmal.disabled = spiel.geld < FischDaten.ANGEL_PREIS
	angel_ergebnis.add_child(nochmal)
	var fertig := _knopf("Fertig", func(): angel_fenster.visible = false)
	fertig.custom_minimum_size = Vector2(150, 70)
	angel_ergebnis.add_child(fertig)


func _angel_ende(grund: String) -> void:
	angel_phase = ""
	angel_flaeche.visible = false
	var hatte_serie: int = spiel.serie
	spiel.fang_verpasst()
	angel_titel.text = "Entwischt!"
	var text := grund
	if hatte_serie > 0:
		text += "\nDeine Serie von %d ist vorbei." % hatte_serie
	angel_text.text = text
	var nochmal := _knopf("Nochmal angeln\n%d $" % FischDaten.ANGEL_PREIS, spiel.angeln_starten)
	nochmal.custom_minimum_size = Vector2(220, 70)
	nochmal.disabled = spiel.geld < FischDaten.ANGEL_PREIS
	angel_ergebnis.add_child(nochmal)
	var ok := _knopf("OK", func(): angel_fenster.visible = false)
	ok.custom_minimum_size = Vector2(150, 70)
	angel_ergebnis.add_child(ok)


## Malt das Meer mit Steg, Angler, Schwimmer und dem Schatten des Fisches.
func _zeichne_angeln() -> void:
	var c := angel_flaeche
	var gr := c.size
	var zeit := Time.get_ticks_msec() / 1000.0
	var dunkel: float = spiel.dunkelheit()
	var wasser_y := 120.0
	var s := FischDaten.seltenheit_von(angel_art) if angel_art != "" else 0
	# Himmel mit Sonne oder Mond
	var himmel := Color(0.55, 0.8, 1.0).lerp(Color(0.06, 0.08, 0.22), dunkel)
	if spiel.regnet():
		himmel = himmel.lerp(Color(0.35, 0.4, 0.5), 0.6 * (1.0 - dunkel))
	c.draw_rect(Rect2(0, 0, gr.x, wasser_y), himmel)
	if dunkel > 0.5:
		for k in 12:
			c.draw_circle(Vector2(fmod(k * 137.0, gr.x - 120) + 40, fmod(k * 53.0, wasser_y - 30) + 10), 1.5, Color(1, 1, 0.9, 0.8))
		c.draw_circle(Vector2(680, 45), 22, Color(1.0, 0.96, 0.75))
		c.draw_circle(Vector2(691, 38), 19, himmel)
	elif not spiel.regnet():
		c.draw_circle(Vector2(680, 45), 34, Color(1.0, 0.9, 0.4, 0.35))
		c.draw_circle(Vector2(680, 45), 25, Color(1.0, 0.88, 0.3))
	if spiel.wetter != "sonne":
		var wolke := Color(0.95, 0.96, 0.98, 0.9).lerp(Color(0.45, 0.48, 0.55, 0.95), 1.0 if spiel.regnet() else 0.0)
		for k in 3:
			var wm := Vector2(fmod(150 + k * 260 + zeit * 8.0, gr.x + 160) - 80, 35 + (k % 2) * 18)
			c.draw_circle(wm, 22, wolke)
			c.draw_circle(wm + Vector2(25, 6), 18, wolke)
			c.draw_circle(wm + Vector2(-25, 8), 16, wolke)
	# Meer mit Wellen
	var meer := Color(0.15, 0.5, 0.85).lerp(Color(0.04, 0.12, 0.3), dunkel)
	c.draw_rect(Rect2(0, wasser_y, gr.x, gr.y - wasser_y), meer)
	c.draw_rect(Rect2(0, wasser_y + 130, gr.x, gr.y - wasser_y - 130), meer.darkened(0.15))
	for reihe in 4:
		var linie := PackedVector2Array()
		for k in 22:
			var x := k * gr.x / 20.0
			linie.append(Vector2(x, wasser_y + 8 + reihe * 58 + sin(x * 0.03 + zeit * 1.5 + reihe) * 4))
		c.draw_polyline(linie, Color(1, 1, 1, 0.18), 2)
	# Wo ist der Schwimmer (oder der Fisch am Haken)?
	var schwimmer := Vector2(560, wasser_y + 6 + sin(zeit * 2.5) * 3)
	match angel_phase:
		"biss":
			schwimmer = Vector2(560 + sin(zeit * 40.0) * 3, wasser_y + 18)
		"drill":
			schwimmer = Vector2(190 + angel_distanz / 100.0 * 400.0, wasser_y + 10)
			if angel_zieht > 0.0:
				schwimmer += Vector2(sin(zeit * 30.0) * 4, cos(zeit * 25.0) * 3)
	# Schatten des Fisches: größer bei selteneren Fischen
	var schatten := schwimmer + Vector2(25, 45)
	if angel_phase == "warten":
		var weit: float = clampf(angel_warten / 4.0, 0.0, 1.0)
		schatten = Vector2(560 + cos(zeit * 0.9) * (40 + 120 * weit), wasser_y + 80 + sin(zeit * 0.9) * 30)
	elif angel_phase == "drill":
		schatten += Vector2(sin(zeit * 6.0) * 6, 0)
	var rx := 28.0 + 10.0 * s
	var richtung := -1.0 if angel_phase == "drill" else (1.0 if sin(zeit * 0.9) < 0.0 else -1.0)
	var schatten_farbe := Color(0.02, 0.06, 0.15, 0.45)
	TierDaten._ellipse(c, schatten, rx, rx * 0.42, schatten_farbe)
	c.draw_colored_polygon(PackedVector2Array([schatten + Vector2(-rx * 0.8 * richtung, 0), schatten + Vector2(-rx * 1.5 * richtung, -rx * 0.45),
		schatten + Vector2(-rx * 1.5 * richtung, rx * 0.45)]), schatten_farbe)
	# Steg mit Pfählen
	for k in 3:
		c.draw_rect(Rect2(20 + k * 60, wasser_y - 8, 12, 60), Color(0.4, 0.25, 0.12))
	c.draw_rect(Rect2(0, wasser_y - 22, 190, 20), Color(0.6, 0.4, 0.2))
	for k in 6:
		c.draw_line(Vector2(k * 32, wasser_y - 22), Vector2(k * 32, wasser_y - 2), Color(0.45, 0.28, 0.14), 2)
	# Angler: ein Kind mit Mütze
	var kind := Vector2(110, wasser_y - 22)
	c.draw_rect(Rect2(kind + Vector2(-12, -38), Vector2(24, 30)), Color(0.9, 0.3, 0.25))
	c.draw_rect(Rect2(kind + Vector2(-11, -10), Vector2(9, 10)), Color(0.2, 0.3, 0.6))
	c.draw_rect(Rect2(kind + Vector2(2, -10), Vector2(9, 10)), Color(0.2, 0.3, 0.6))
	c.draw_circle(kind + Vector2(0, -50), 14, Color(1.0, 0.85, 0.7))
	c.draw_circle(kind + Vector2(5, -52), 2.5, Color(0.1, 0.1, 0.1))
	c.draw_arc(kind + Vector2(4, -46), 5, 0.3, PI - 0.3, 6, Color(0.1, 0.1, 0.1), 2)
	c.draw_rect(Rect2(kind + Vector2(-15, -66), Vector2(30, 8)), Color(0.2, 0.55, 0.3))
	c.draw_rect(Rect2(kind + Vector2(-2, -62), Vector2(22, 5)), Color(0.2, 0.55, 0.3))
	# Angel: biegt sich, wenn ein Fisch dran ist
	var hand := kind + Vector2(14, -28)
	var biegen := 0.0
	if angel_phase == "drill":
		biegen = 25.0 + angel_spannung * 0.3
	elif angel_phase == "biss":
		biegen = 20.0
	var spitze := hand + Vector2(175, -50 + biegen)
	var knick := hand + Vector2(95, -48)
	var rute := PackedVector2Array()
	for k in 11:
		var t := k / 10.0
		rute.append(hand.lerp(knick, t).lerp(knick.lerp(spitze, t), t))
	c.draw_polyline(rute, Color(0.35, 0.22, 0.1), 4, true)
	c.draw_circle(hand + Vector2(8, 0), 6, Color(0.3, 0.3, 0.35))
	# Schnur: wird rot, wenn sie zu straff ist
	var schnur := Color(0.95, 0.95, 0.95, 0.85).lerp(Color(1.0, 0.15, 0.1), clampf((angel_spannung - 40.0) / 60.0, 0.0, 1.0))
	c.draw_line(spitze, schwimmer, schnur, 2.0)
	# Schwimmer
	if angel_phase == "biss":
		for k in 3:
			var r := fmod(zeit * 60.0 + k * 15.0, 45.0)
			c.draw_arc(Vector2(560, wasser_y + 8), r, 0, TAU, 20, Color(1, 1, 1, 0.8 - r / 60.0), 3)
		c.draw_string(ThemeDB.fallback_font, Vector2(520, wasser_y - 30), "!", HORIZONTAL_ALIGNMENT_CENTER, 80, 64, Color(1.0, 0.9, 0.2))
	elif angel_phase == "warten":
		c.draw_circle(schwimmer, 9, Color.WHITE)
		c.draw_rect(Rect2(schwimmer + Vector2(-9, -9), Vector2(18, 9)), Color(0.9, 0.15, 0.15))
		c.draw_circle(schwimmer + Vector2(0, -12), 2.5, Color(0.9, 0.15, 0.15))
	elif angel_phase == "drill" and angel_zieht > 0.0:
		for k in 4:
			var w := TAU * k / 4.0 + zeit * 8.0
			c.draw_circle(schwimmer + Vector2(cos(w) * 18, -abs(sin(w)) * 12), 5, Color(1, 1, 1, 0.8))
	# Regen über dem Meer
	if spiel.regnet():
		for k in 40:
			var x := fposmod(k * 97.0 - zeit * 120.0, gr.x)
			var y := fposmod(k * 61.0 + zeit * 600.0, gr.y)
			c.draw_line(Vector2(x, y), Vector2(x - 3, y + 14), Color(0.8, 0.9, 1.0, 0.5), 1.5)
	# Schnur-Spannung und Entfernung
	if angel_phase == "drill":
		var balken := Rect2(gr.x - 56, 40, 30, gr.y - 80)
		c.draw_rect(balken.grow(3), Color(0.1, 0.1, 0.15, 0.8))
		var anteil := clampf(angel_spannung / 100.0, 0.0, 1.0)
		var farbe := Color(0.3, 0.85, 0.3).lerp(Color(1.0, 0.85, 0.2), clampf(anteil * 2.0, 0.0, 1.0))
		if anteil > 0.5:
			farbe = Color(1.0, 0.85, 0.2).lerp(Color(1.0, 0.15, 0.1), (anteil - 0.5) * 2.0)
		c.draw_rect(Rect2(balken.position.x, balken.end.y - balken.size.y * anteil, balken.size.x, balken.size.y * anteil), farbe)
		c.draw_string(ThemeDB.fallback_font, Vector2(balken.position.x - 30, balken.end.y + 26), "Schnur", HORIZONTAL_ALIGNMENT_CENTER, 90, 18, Color.WHITE)
		c.draw_string(ThemeDB.fallback_font, Vector2(220, 30), "Noch %d m" % ceili(max(angel_distanz, 0.0) / 5.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)


# ---------------------------------------------------------------- Aquariat

## Merkt sich, was im Gehege los ist. Ändert sich etwas, wird das Fenster neu gebaut.
func _info_zustand() -> String:
	var welt = spiel.welt
	if not welt.gehege.has(info_nummer):
		return ""
	var g: Dictionary = welt.gehege[info_nummer]
	var teile: Array = [g["brut"], g["tiere"].size(), welt.glueck(info_nummer) / 5, welt.groesstes_problem(info_nummer), g["mist"] > 0.05, welt.fuetter_kosten(info_nummer) > 0]
	for tier in g["tiere"]:
		teile.append(tier["phase"])
		teile.append(tier["babys"].size())
	return JSON.stringify(teile)


func _gehege_info_aktualisieren() -> void:
	var welt = spiel.welt
	if not welt.gehege.has(info_nummer):
		info_fenster.visible = false
		return
	if _info_zustand() != _info_stand:
		zeige_gehege_info(info_nummer)
		return
	if welt.gehege[info_nummer]["brut"] and is_instance_valid(info_brut_text):
		var status: Dictionary = welt.brut_status(info_nummer)
		info_brut_text.text = status["text"]
		info_brut_balken.value = status["anteil"]
		info_brut_balken.visible = status["anteil"] > 0.0


## Die Innenansicht: Man "betritt" das Aquariat und sieht alle Becken.
func _baue_aquariat() -> void:
	aq_fenster = Control.new()
	aq_fenster.set_anchors_preset(Control.PRESET_FULL_RECT)
	aq_fenster.visible = false
	wurzel.add_child(aq_fenster)
	fenster.append(aq_fenster)
	aq_hinten = Control.new()
	aq_hinten.set_anchors_preset(Control.PRESET_FULL_RECT)
	aq_hinten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aq_hinten.draw.connect(_zeichne_aquariat_raum)
	aq_fenster.add_child(aq_hinten)
	var mitte := CenterContainer.new()
	mitte.set_anchors_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ist das Fenster größer als der Bildschirm, wächst es zu beiden Seiten (bleibt mittig)
	mitte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mitte.grow_vertical = Control.GROW_DIRECTION_BOTH
	aq_fenster.add_child(mitte)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 12)
	mitte.add_child(spalte)
	var kopf := HBoxContainer.new()
	kopf.add_theme_constant_override("separation", 16)
	spalte.add_child(kopf)
	var titel_spalte := VBoxContainer.new()
	titel_spalte.add_theme_constant_override("separation", 0)
	titel_spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(titel_spalte)
	aq_titel = _label("Aquariat", 34)
	aq_titel.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
	titel_spalte.add_child(aq_titel)
	aq_info = _label("", 19)
	aq_info.add_theme_color_override("font_color", Color.WHITE)
	titel_spalte.add_child(aq_info)
	var angeln := _knopf("Angeln\n%d $" % FischDaten.ANGEL_PREIS, spiel.angeln_starten)
	angeln.custom_minimum_size = Vector2(150, 68)
	kopf.add_child(angeln)
	var raus := _knopf("Verlassen", func(): aq_fenster.visible = false)
	raus.custom_minimum_size = Vector2(170, 68)
	kopf.add_child(raus)
	var raster := GridContainer.new()
	raster.columns = 3
	raster.add_theme_constant_override("h_separation", 14)
	raster.add_theme_constant_override("v_separation", 14)
	spalte.add_child(raster)
	aq_raster = raster
	for i in FischDaten.BECKEN_MAX:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(390, 212)
		var nr: int = i
		b.pressed.connect(func(): _becken_getippt(nr))
		b.draw.connect(_zeichne_becken.bind(b, nr))
		raster.add_child(b)
		aq_becken.append(b)
	aq_eimer_label = _label("", 20)
	aq_eimer_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	spalte.add_child(aq_eimer_label)


# ---------------------------------------------------------------- Kleintierhaus und Gewächshaus

func _baue_haus() -> void:
	var teile := _fenster("Kleintierhaus")
	haus_fenster = teile[0]
	haus_titel = teile[2]
	var inhalt: VBoxContainer = teile[1]
	haus_info = _label("", 18)
	haus_info.add_theme_color_override("font_color", Stil.tinte(Color(0.75, 0.95, 0.75)))
	inhalt.add_child(haus_info)
	var raster := GridContainer.new()
	raster.columns = 4
	raster.add_theme_constant_override("h_separation", 10)
	raster.add_theme_constant_override("v_separation", 10)
	inhalt.add_child(raster)
	haus_raster = raster
	haus_plaetze.clear()
	for i in Haeuser.PLAETZE:
		var b := Button.new()
		b.custom_minimum_size = Vector2(220, 150)
		b.pressed.connect(func(): _haus_platz_getippt(i))
		b.draw.connect(func(): _zeichne_haus_platz(b, i))
		Stil.knopf_farbe(b, Stil.HOLZ_HELL)
		raster.add_child(b)
		haus_plaetze.append(b)
	var unter := _label("Kaufen (kommt in den ersten freien Platz):", 18)
	inhalt.add_child(unter)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(920, 128)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inhalt.add_child(scroll)
	haus_scroll = scroll
	haus_laden = HBoxContainer.new()
	haus_laden.add_theme_constant_override("separation", 8)
	scroll.add_child(haus_laden)


func zeige_haus(nummer: int) -> void:
	haus_nummer = nummer
	_haus_leeren_wahl = -1
	var stand: Dictionary = spiel.welt.staende.get(nummer, {})
	if stand.is_empty():
		return
	var haus: String = stand["art"]
	haus_titel.text = "Kleintierhaus" if haus == "kleintierhaus" else "Gewächshaus"
	for kind in haus_laden.get_children():
		kind.get_parent().remove_child(kind)
		kind.queue_free()
	var arten: Array = Haeuser.daten(haus).keys()
	arten.sort_custom(func(a, b): return Haeuser.stufe_von(haus, a) < Haeuser.stufe_von(haus, b))
	for art in arten:
		var stufe := Haeuser.stufe_von(haus, art)
		var gesperrt: bool = spiel.level < Haeuser.STUFE_LEVEL[stufe]
		var b := _knopf("", func():
			var fehler: String = spiel.haus_kaufen(haus_nummer, art)
			if fehler != "":
				meldung(fehler)
			else:
				meldung("%s %s!" % [Haeuser.name_von(haus, art), "eingezogen" if haus == "kleintierhaus" else "gepflanzt"], 2.0)
			_haus_info_setzen())
		b.custom_minimum_size = Vector2(150, 120)
		Stil.kachel(b)
		b.disabled = gesperrt
		var bild := Control.new()
		bild.custom_minimum_size = Vector2(150, 64)
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bild.draw.connect(func():
			var z := Time.get_ticks_msec() / 1000.0
			if haus == "kleintierhaus":
				Haeuser.zeichne_kleintier(bild, art, Vector2(75, 58), 0.9, z)
			else:
				Haeuser.zeichne_pflanze(bild, art, Vector2(75, 62), 0.85, 1.0, z))
		var spalte := VBoxContainer.new()
		spalte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spalte.set_anchors_preset(Control.PRESET_FULL_RECT)
		spalte.add_theme_constant_override("separation", 0)
		spalte.add_child(bild)
		var name_label := _label(Haeuser.name_von(haus, art), 15)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[stufe]))
		spalte.add_child(name_label)
		var preis_label := _label(("ab Level %d" % Haeuser.STUFE_LEVEL[stufe]) if gesperrt else ("%d $" % Haeuser.preis_von(haus, art)), 15)
		preis_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		preis_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preis_label.add_theme_color_override("font_color", Stil.tinte(Color(1.0, 0.85, 0.35)))
		spalte.add_child(preis_label)
		b.add_child(spalte)
		haus_laden.add_child(b)
	_haus_info_setzen()
	_oeffne(haus_fenster)


func _haus_info_setzen() -> void:
	var stand: Dictionary = spiel.welt.staende.get(haus_nummer, {})
	if stand.is_empty():
		haus_fenster.visible = false
		return
	var belegt := 0
	var bluehend := 0
	for pl in stand["plaetze"]:
		if pl["art"] != "":
			belegt += 1
			if pl["wachs"] >= 1.0:
				bluehend += 1
	var text := ""
	if stand["art"] == "kleintierhaus":
		text = "%d von %d Terrarien belegt  ·  lockt %d Gäste-Punkte an" % [belegt, Haeuser.PLAETZE, Haeuser.punkte(stand)]
	else:
		text = "%d von %d Beeten bepflanzt, %d blühen  ·  lockt %d Gäste-Punkte an" % [belegt, Haeuser.PLAETZE, bluehend, Haeuser.punkte(stand)]
	if not spiel.welt.rect_am_weg(stand["rect"]):
		text += "\nKein Weg! Gäste können nicht herein."
	else:
		text += "\nVerschiedene Arten bringen extra Punkte. Bei Regen und nachts besonders beliebt."
	haus_info.text = text


func _haus_platz_getippt(i: int) -> void:
	var stand: Dictionary = spiel.welt.staende.get(haus_nummer, {})
	if stand.is_empty():
		return
	var pl: Dictionary = stand["plaetze"][i]
	if pl["art"] == "":
		meldung("Dieser Platz ist frei. Kaufe unten etwas!", 2.0)
		return
	var haus: String = stand["art"]
	if _haus_leeren_wahl != i:
		_haus_leeren_wahl = i
		var was := "verkaufen (für %d $)" % (Haeuser.preis_von(haus, pl["art"]) / 2) if haus == "kleintierhaus" else "ausgraben"
		var zustand := "" if haus == "kleintierhaus" else ("  ·  blüht" if pl["wachs"] >= 1.0 else "  ·  wächst noch: %d %%" % roundi(pl["wachs"] * 100.0))
		meldung("%s (%s)%s\nNochmal tippen zum %s." % [Haeuser.name_von(haus, pl["art"]), Haeuser.STUFEN_NAMEN[Haeuser.stufe_von(haus, pl["art"])], zustand, was], 3.5)
		return
	_haus_leeren_wahl = -1
	var zurueck: int = spiel.haus_leeren(haus_nummer, i)
	meldung("Platz ist frei%s." % ((" (+%d $)" % zurueck) if zurueck > 0 else ""), 2.0)
	_haus_info_setzen()


func _zeichne_haus_platz(b: Button, i: int) -> void:
	var stand: Dictionary = spiel.welt.staende.get(haus_nummer, {})
	if stand.is_empty() or i >= stand["plaetze"].size():
		return
	var pl: Dictionary = stand["plaetze"][i]
	var r := Rect2(Vector2(8, 8), b.size - Vector2(16, 16))
	var zeit := Time.get_ticks_msec() / 1000.0 + i
	if stand["art"] == "kleintierhaus":
		Haeuser.zeichne_terrarium(b, r, pl["art"], zeit)
		if pl["art"] != "":
			Haeuser.zeichne_kleintier(b, pl["art"], r.position + Vector2(r.size.x * 0.5, r.size.y * 0.85), 1.1, zeit)
	else:
		b.draw_rect(r, Color(0.78, 0.92, 0.9))
		b.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.72), Vector2(r.size.x, r.size.y * 0.28)), Color(0.42, 0.3, 0.18))
		if pl["art"] != "":
			Haeuser.zeichne_pflanze(b, pl["art"], r.position + Vector2(r.size.x * 0.5, r.size.y * 0.8), 1.25, pl["wachs"], zeit)
			if pl["wachs"] < 1.0:
				b.draw_rect(Rect2(r.position + Vector2(10, r.size.y - 12), Vector2((r.size.x - 20) * pl["wachs"], 6)), Color(0.4, 0.85, 0.35))
		b.draw_rect(r, Color(0.95, 0.95, 0.93), false, 4.0)
	if pl["art"] == "":
		b.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, r.size.y * 0.5), "frei", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color(1, 1, 1, 0.6))
	if _haus_leeren_wahl == i:
		b.draw_rect(r, Color(1, 0.4, 0.3), false, 5.0)


func zeige_aquariat(nummer: int) -> void:
	aq_nummer = nummer
	_oeffne(aq_fenster)


func _aquariat_stand() -> Dictionary:
	return spiel.welt.staende.get(aq_nummer, {})


func _aquariat_aktualisieren() -> void:
	var stand := _aquariat_stand()
	if stand.is_empty():
		aq_fenster.visible = false
		return
	var becken: Array = stand["becken"]
	var fische: int = spiel.welt.anzahl_fische(aq_nummer)
	var text := "%d von %d Becken  ·  %d Fische" % [becken.size(), FischDaten.BECKEN_MAX, fische]
	if not spiel.welt.rect_am_weg(stand["rect"]):
		text += "  ·  Kein Weg! Gäste können nicht herein."
	else:
		text += "  ·  Bei Regen und nachts besonders beliebt"
	aq_info.text = text
	if spiel.fisch_eimer.is_empty():
		aq_eimer_label.text = "Dein Eimer ist leer. Fische fängst du beim Angeln."
	else:
		var anzahl := {}
		for art in spiel.fisch_eimer:
			anzahl[art] = anzahl.get(art, 0) + 1
		var teile := []
		for art in anzahl:
			teile.append("%s x%d" % [FischDaten.name_von(art), anzahl[art]])
		aq_eimer_label.text = "Im Eimer: " + ", ".join(teile) + "   –   Tippe auf ein Becken, um Fische einzusetzen."
	for b in aq_becken:
		b.queue_redraw()


func _becken_getippt(i: int) -> void:
	var stand := _aquariat_stand()
	if stand.is_empty():
		return
	var becken: Array = stand["becken"]
	if i < becken.size():
		_zeige_becken_popup(i)
	elif i == becken.size():
		spiel.aquariat_ausbauen(aq_nummer)
		_aquariat_aktualisieren()
	else:
		meldung("Baue zuerst Becken %d an." % (becken.size() + 1))


## Dunkelblauer Raum mit Lichtstrahlen und Blasen.
func _zeichne_aquariat_raum() -> void:
	var c := aq_hinten
	var gr := c.size
	var zeit := Time.get_ticks_msec() / 1000.0
	for k in 12:
		var f := k / 11.0
		c.draw_rect(Rect2(0, gr.y * k / 12.0, gr.x, gr.y / 12.0 + 1), Color(0.06, 0.17, 0.32).lerp(Color(0.02, 0.06, 0.14), f))
	for k in 5:
		var x := gr.x * (0.1 + k * 0.2) + sin(zeit * 0.3 + k) * 30
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 30, 0), Vector2(x + 30, 0), Vector2(x + 140, gr.y), Vector2(x + 20, gr.y)]),
			Color(0.5, 0.8, 1.0, 0.05))
	for k in 18:
		var x := fmod(k * 173.0, gr.x)
		var y := gr.y - fposmod(zeit * (20.0 + k % 5 * 8) + k * 90.0, gr.y + 40)
		c.draw_arc(Vector2(x + sin(zeit + k) * 8, y), 3 + k % 4, 0, TAU, 12, Color(0.7, 0.9, 1.0, 0.35), 1.5)
	c.draw_rect(Rect2(0, gr.y - 30, gr.x, 30), Color(0.04, 0.08, 0.14))


## Ein Becken: Glas, Wasser, Sand, Pflanzen und schwimmende Fische.
func _zeichne_becken(b: Button, i: int) -> void:
	var stand := _aquariat_stand()
	if stand.is_empty():
		return
	var becken: Array = stand["becken"]
	var gr := b.size
	var r := Rect2(Vector2(8, 8), gr - Vector2(16, 16))
	var zeit := Time.get_ticks_msec() / 1000.0
	var schrift := ThemeDB.fallback_font
	if i < becken.size():
		var fische: Array = becken[i]
		b.draw_rect(r.grow(7), Color(0.12, 0.14, 0.18))
		b.draw_rect(r.grow(3), Color(0.35, 0.4, 0.48))
		b.draw_rect(r, Color(0.3, 0.7, 1.0))
		b.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.5), Vector2(r.size.x, r.size.y * 0.5)), Color(0.18, 0.5, 0.88))
		# Sand mit Kieseln
		var sand := Rect2(r.position + Vector2(0, r.size.y - 26), Vector2(r.size.x, 26))
		b.draw_rect(sand, Color(0.93, 0.82, 0.55))
		for k in 9:
			b.draw_circle(sand.position + Vector2(20 + k * 40, 14 + (k % 3) * 3), 4 + k % 3, Color(0.75, 0.68, 0.5))
		# Wiegende Wasserpflanzen
		for k in 3:
			var unten := sand.position + Vector2(40 + k * 140 + (i * 37) % 60, 8)
			var halm := PackedVector2Array()
			for h in 8:
				halm.append(unten + Vector2(sin(zeit * 1.5 + h * 0.6 + k) * h * 1.5, -h * 12))
			b.draw_polyline(halm, Color(0.2, 0.65, 0.3), 7, true)
		# Blasen aus dem Sprudler
		for k in 5:
			var y := fposmod(zeit * 45.0 + k * 30.0, r.size.y - 30)
			b.draw_arc(Vector2(r.end.x - 30 + sin(zeit * 3 + k) * 4, sand.position.y - y), 3 + k % 3, 0, TAU, 10, Color(1, 1, 1, 0.7), 1.5)
		# Fische
		for j in fische.size():
			var art: String = fische[j]
			var t := zeit * (0.45 + 0.12 * j) + j * 1.7 + i
			var pos: Vector2
			var links := false
			match art:
				"seestern":
					pos = Vector2(r.position.x + 60 + j * 85 + sin(t * 0.3) * 20, sand.position.y + 2)
				"qualle":
					pos = Vector2(r.position.x + r.size.x * (0.2 + 0.2 * j) + sin(t * 0.5) * 30, r.position.y + r.size.y * 0.38 + sin(t * 1.2) * 22)
				"seepferdchen":
					pos = Vector2(r.position.x + r.size.x * (0.2 + 0.2 * j) + sin(t * 0.4) * 25, r.position.y + r.size.y * 0.45 + sin(t * 1.5) * 12)
					links = cos(t * 0.4) < 0.0
				_:
					pos = Vector2(r.get_center().x + sin(t) * r.size.x * 0.32, r.position.y + r.size.y * (0.25 + 0.14 * j) + sin(t * 1.7) * 8)
					links = cos(t) < 0.0
			FischDaten.zeichne(b, art, pos, 1.25, links)
		# Glanz auf dem Glas
		b.draw_line(r.position + Vector2(20, 10), r.position + Vector2(60, 80), Color(1, 1, 1, 0.25), 6)
		# Schild
		b.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(150, 26)), Color(0.05, 0.1, 0.2, 0.75))
		b.draw_string(schrift, r.position + Vector2(6, 25), "Becken %d  ·  %d/%d" % [i + 1, fische.size(), FischDaten.BECKEN_PLAETZE],
			HORIZONTAL_ALIGNMENT_CENTER, 150, 17, Color.WHITE)
		if fische.is_empty():
			b.draw_string(schrift, r.position + Vector2(0, r.size.y * 0.5), "Leer: antippen zum Einsetzen",
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Color(1, 1, 1, 0.9))
	else:
		var naechstes := i == becken.size()
		b.draw_rect(r, Color(0.08, 0.13, 0.2, 0.85))
		b.draw_rect(r, Color(0.5, 0.7, 0.9, 0.6) if naechstes else Color(0.3, 0.35, 0.4, 0.5), false, 3)
		var m := r.get_center()
		if naechstes:
			var zu_frueh: bool = spiel.level < FischDaten.BECKEN_LEVEL[i]
			var farbe := Color(0.6, 0.85, 1.0) if not zu_frueh else Color(0.6, 0.6, 0.65)
			b.draw_rect(Rect2(m + Vector2(-6, -60), Vector2(12, 44)), farbe)
			b.draw_rect(Rect2(m + Vector2(-22, -44), Vector2(44, 12)), farbe)
			b.draw_string(schrift, Vector2(r.position.x, m.y + 18), "Becken %d anbauen" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, farbe)
			var info := "%d $" % FischDaten.BECKEN_PREISE[i]
			if zu_frueh:
				info = "ab Zoo-Level %d" % FischDaten.BECKEN_LEVEL[i]
			b.draw_string(schrift, Vector2(r.position.x, m.y + 50), info, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color(1.0, 0.85, 0.35))
		else:
			b.draw_arc(m + Vector2(0, -14), 14, PI, TAU, 12, Color(0.45, 0.5, 0.55), 5)
			b.draw_rect(Rect2(m + Vector2(-20, -14), Vector2(40, 30)), Color(0.45, 0.5, 0.55))
			b.draw_string(schrift, Vector2(r.position.x, m.y + 50), "Gesperrt", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Color(0.55, 0.6, 0.65))


func _baue_becken_popup() -> void:
	var teile := _fenster("Becken")
	aq_popup = teile[0]
	aq_popup_liste = teile[1]
	aq_popup_titel = teile[2]


func _zeige_becken_popup(i: int) -> void:
	aq_popup_becken = i
	for kind in aq_popup_liste.get_children().slice(1):
		kind.get_parent().remove_child(kind) # sofort raus, sonst springt das Fenster kurz
		kind.queue_free()
	var stand := _aquariat_stand()
	var fische: Array = stand["becken"][i]
	aq_popup_titel.text = "Becken %d: %d von %d Fischen" % [i + 1, fische.size(), FischDaten.BECKEN_PLAETZE]
	for j in fische.size():
		var art: String = fische[j]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 10)
		reihe.add_child(_fisch_bild(art, Vector2(80, 60), 1.4))
		var s := FischDaten.seltenheit_von(art)
		var text := _label("%s\n%s, lockt +%d" % [FischDaten.name_von(art), TierDaten.SELTENHEIT_NAMEN[s], FischDaten.wert_von(art)], 20)
		text.add_theme_color_override("font_color", Stil.tinte(TierDaten.SELTENHEIT_FARBEN[s]))
		text.custom_minimum_size = Vector2(260, 0)
		reihe.add_child(text)
		var index: int = j
		var raus := _knopf("In den Eimer", func():
			spiel.fisch_aus_becken(aq_nummer, i, index, false)
			_becken_geaendert())
		raus.custom_minimum_size = Vector2(170, 56)
		reihe.add_child(raus)
		var weg := _knopf("Verkaufen\n%d $" % FischDaten.preis_von(art), func():
			spiel.fisch_aus_becken(aq_nummer, i, index, true)
			_becken_geaendert())
		weg.custom_minimum_size = Vector2(150, 56)
		reihe.add_child(weg)
		aq_popup_liste.add_child(_karte(reihe, Stil.KARTE, _rand_farbe(s), 5))
	if fische.is_empty():
		aq_popup_liste.add_child(_label("Dieses Becken ist noch leer."))
	var ueberschrift := _label("Fische aus dem Eimer einsetzen:", 22)
	ueberschrift.add_theme_color_override("font_color", Stil.tinte(Color(0.65, 0.9, 1.0)))
	aq_popup_liste.add_child(ueberschrift)
	if spiel.fisch_eimer.is_empty():
		aq_popup_liste.add_child(_label("Dein Eimer ist leer. Geh angeln (Expedition oder Knopf oben)!", 20))
	elif fische.size() >= FischDaten.BECKEN_PLAETZE:
		aq_popup_liste.add_child(_label("Das Becken ist voll. Baue weitere Becken an!", 20))
	else:
		var anzahl := {}
		for art in spiel.fisch_eimer:
			anzahl[art] = anzahl.get(art, 0) + 1
		var raster := GridContainer.new()
		raster.columns = 3
		raster.add_theme_constant_override("h_separation", 8)
		raster.add_theme_constant_override("v_separation", 8)
		aq_popup_liste.add_child(raster)
		for art in anzahl:
			var art_kopie: String = art
			var b := _knopf("%s (%d)" % [FischDaten.name_von(art), anzahl[art]], func():
				spiel.fisch_einsetzen(aq_nummer, i, art_kopie)
				_becken_geaendert())
			b.custom_minimum_size = Vector2(260, 56)
			b.add_theme_font_size_override("font_size", 19)
			raster.add_child(b)
	aq_popup.visible = true


func _becken_geaendert() -> void:
	_aquariat_aktualisieren()
	if aq_popup_becken >= 0:
		_zeige_becken_popup(aq_popup_becken)


# ---------------------------------------------------------------- Hoch- und Querformat

## Bricht Zeilen, die breiter als "max_breite" sind, an Leerzeichen um.
func _umbrechen(text: String, max_breite: float, groesse: int) -> String:
	var schrift := meldung_label.get_theme_font("font")
	var ergebnis: Array = []
	for zeile in text.split("\n"):
		var aktuell := ""
		for wort in zeile.split(" "):
			var probe: String = wort if aktuell == "" else aktuell + " " + wort
			if aktuell != "" and schrift.get_string_size(probe, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x > max_breite:
				ergebnis.append(aktuell)
				aktuell = wort
			else:
				aktuell = probe
		ergebnis.append(aktuell)
	return "\n".join(ergebnis)


## Das Handy wurde gedreht (oder das Fenster verändert).
func _bildschirm_geaendert() -> void:
	var groesse: Vector2i = get_tree().root.size
	var hoch := groesse.y > groesse.x
	var basis := Vector2i(720, 1280) if hoch else Vector2i(1280, 720)
	if get_tree().root.content_scale_size != basis:
		get_tree().root.content_scale_size = basis
	if hoch == hochformat and album_spalten == (3 if hoch else 5):
		return
	hochformat = hoch
	album_spalten = 3 if hoch else 5
	aq_raster.columns = 2 if hoch else 3
	for r in bau_reiter.values():
		r.custom_minimum_size.x = 101 if hoch else 150
	# Breite Fenster im Hochformat schmaler und höher anordnen
	album_scroll.custom_minimum_size = Vector2(580, 900) if hoch else Vector2(920, 460)
	hilfe_raster.columns = 1 if hoch else 2
	hilfe_scroll.custom_minimum_size = Vector2(590, 900) if hoch else Vector2(1040, 430)
	expedition_raster.columns = 1 if hoch else 2
	karten_scroll.custom_minimum_size = Vector2(645, 860) if hoch else Vector2(960, 470)
	skills_spalten.vertical = hoch
	skills_scroll.custom_minimum_size = Vector2(600, 900) if hoch else Vector2(1130, 470)
	haus_raster.columns = 2 if hoch else 4
	for b in haus_plaetze:
		b.custom_minimum_size.x = 295 if hoch else 220
	haus_scroll.custom_minimum_size.x = 600 if hoch else 920
	if album_fenster.visible:
		album_neu_fuellen()
	_leisten_anordnen.call_deferred()


## Baumenü, Hinweis und Wetter-Anzeige passend zu den Leisten setzen.
func _leisten_anordnen() -> void:
	var breite: float = wurzel.size.x
	bau_scroll.custom_minimum_size.x = min(1060.0, breite - 60.0)
	var mindest: Vector2 = bau_leiste.get_combined_minimum_size()
	var unten: float = untere_leiste.size.y
	bau_leiste.offset_left = -mindest.x / 2.0
	bau_leiste.offset_right = mindest.x / 2.0
	bau_leiste.offset_bottom = -unten - 8.0
	bau_leiste.offset_top = bau_leiste.offset_bottom - mindest.y
	gestalten_scroll.custom_minimum_size.x = min(1060.0, breite - 60.0)
	var g_mindest: Vector2 = gestalten_leiste.get_combined_minimum_size()
	gestalten_leiste.offset_left = -g_mindest.x / 2.0
	gestalten_leiste.offset_right = g_mindest.x / 2.0
	gestalten_leiste.offset_bottom = -8.0
	gestalten_leiste.offset_top = gestalten_leiste.offset_bottom - g_mindest.y
	var im_baumenue: bool = bau_leiste.visible
	hinweis_label.offset_bottom = (bau_leiste.offset_top - 8.0) if im_baumenue else (-unten - 12.0)
	if gestalten_leiste.visible:
		hinweis_label.offset_bottom = gestalten_leiste.offset_top - 8.0
	hinweis_label.offset_top = hinweis_label.offset_bottom - 80.0
	wetter_knopf.position.y = obere_leiste.size.y + 8.0


## Fenster, die breiter als der Bildschirm sind, werden verkleinert.
## Ein frisch geöffnetes Fenster bleibt zwei Bilder lang unsichtbar und blendet dann ein.
## So sieht man nie den Moment, in dem Godot die Größe noch ausrechnet (das flackerte).
func _fenster_einpassen() -> void:
	var platz: Vector2 = wurzel.size - Vector2(24, 24)
	abdunkeln.visible = fenster.any(func(f): return f.visible)
	for f in fenster:
		var mitte: Control = f if f is CenterContainer else f.get_child(1)
		var inhalt: Control = mitte.get_child(0)
		if not f.visible:
			if inhalt.has_meta("offen"):
				inhalt.remove_meta("offen")
			continue
		if not inhalt.has_meta("offen"):
			inhalt.set_meta("offen", 0)
			inhalt.modulate.a = 0.0
		var bilder: int = inhalt.get_meta("offen") + 1
		inhalt.set_meta("offen", bilder)
		# Die Mindestgröße steht sofort fest, die echte Größe erst ein Bild später
		var g: Vector2 = inhalt.get_combined_minimum_size().max(inhalt.size)
		if g.x <= 0.0 or g.y <= 0.0:
			continue
		var skala: float = min(1.0, min(platz.x / g.x, platz.y / g.y))
		if absf(inhalt.scale.x - skala) > 0.002 or inhalt.pivot_offset != g / 2.0:
			inhalt.pivot_offset = g / 2.0
			inhalt.scale = Vector2(skala, skala)
		if bilder > 2 and inhalt.modulate.a < 1.0:
			inhalt.modulate.a = min(1.0, inhalt.modulate.a + 0.34)


# ---------------------------------------------------------------- Geld, Konfetti, Startbildschirm

## Das Geld zählt sichtbar hoch (oder runter) und leuchtet kurz auf.
func _geld_zaehlen(delta: float) -> void:
	if _geld_anzeige < 0.0:
		return
	var ziel := float(spiel.geld)
	if absf(ziel - _geld_anzeige) > 0.5:
		if ziel > _geld_anzeige + 0.5:
			_geld_puls = 1.0
		_geld_anzeige = move_toward(_geld_anzeige, ziel, max(1.0, absf(ziel - _geld_anzeige) * 6.0 * delta))
		if absf(ziel - _geld_anzeige) < 1.0:
			_geld_anzeige = ziel
	_geld_puls = max(0.0, _geld_puls - delta * 2.5)
	geld_label.text = "%d $" % roundi(_geld_anzeige)
	geld_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3).lerp(Color(0.6, 1.0, 0.5), _geld_puls))


func _baue_konfetti() -> void:
	konfetti_ebene = Control.new()
	konfetti_ebene.set_anchors_preset(Control.PRESET_FULL_RECT)
	konfetti_ebene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	konfetti_ebene.draw.connect(func():
		for k in _konfetti:
			var a: float = clamp(k["t"] / k["dauer"], 0.0, 1.0)
			var farbe: Color = k["farbe"]
			farbe.a = 1.0 if a < 0.7 else (1.0 - a) / 0.3
			var breite := absf(cos(k["dreh"])) * 10.0 + 2.0
			konfetti_ebene.draw_set_transform(k["pos"], k["winkel"], Vector2.ONE)
			konfetti_ebene.draw_rect(Rect2(Vector2(-breite / 2, -4), Vector2(breite, 8)), farbe)
		konfetti_ebene.draw_set_transform(Vector2.ZERO))
	wurzel.add_child(konfetti_ebene)


## Konfetti regnet von oben, z.B. beim Level-Aufstieg.
func konfetti() -> void:
	var breite: float = wurzel.size.x
	for i in 160:
		_konfetti.append({
			"pos": Vector2(randf() * breite, randf_range(-300, -10)),
			"tempo": Vector2(randf_range(-60, 60), randf_range(180, 360)),
			"farbe": Color.from_hsv(randf(), 0.75, 1.0), "winkel": randf() * TAU, "dreh": randf() * TAU,
			"t": 0.0, "dauer": randf_range(2.5, 4.0),
		})


func _konfetti_bewegen(delta: float) -> void:
	if _konfetti.is_empty():
		return
	var bleiben: Array = []
	for k in _konfetti:
		k["t"] += delta
		k["pos"] += k["tempo"] * delta
		if k.get("schwer", false):
			k["tempo"].y += 700.0 * delta
		k["pos"].x += sin(k["t"] * 3.0 + k["dreh"]) * 40.0 * delta
		k["winkel"] += delta * 2.0
		k["dreh"] += delta * 8.0
		if k["t"] < k["dauer"]:
			bleiben.append(k)
	_konfetti = bleiben
	konfetti_ebene.queue_redraw()


## Der Startbildschirm mit Logo, Tieren und dem Spielen-Knopf.
func _baue_titel() -> void:
	titel_bildschirm = Control.new()
	titel_bildschirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	titel_bildschirm.mouse_filter = Control.MOUSE_FILTER_STOP
	titel_bildschirm.draw.connect(_zeichne_titel)
	wurzel.add_child(titel_bildschirm)
	var knopf := _knopf("Spielen!", func():
		titel_bildschirm.visible = false
		if not _wartende_meldung.is_empty():
			meldung(_wartende_meldung[0], _wartende_meldung[1])
			_wartende_meldung = [])
	knopf.add_theme_font_size_override("font_size", 40)
	knopf.custom_minimum_size = Vector2(300, 96)
	knopf.set_anchors_preset(Control.PRESET_CENTER)
	knopf.offset_left = -150
	knopf.offset_right = 150
	knopf.offset_top = -26
	knopf.offset_bottom = 70
	titel_bildschirm.add_child(knopf)


func _zeichne_titel() -> void:
	var z := titel_bildschirm
	var g: Vector2 = z.size
	var hoch := g.x < g.y
	var zeit := Time.get_ticks_msec() / 1000.0
	var schrift := ThemeDB.fallback_font
	# Himmel: oben blau, unten warm
	var fy := g.y * (0.7 if hoch else 0.74) # hier steht der Zaun
	var mitte_y := fy * 0.62
	var blau := Color(0.32, 0.68, 0.98)
	var hell := Color(0.72, 0.91, 1.0)
	var warm := Color(1.0, 0.94, 0.78)
	z.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(g.x, 0), Vector2(g.x, mitte_y), Vector2(0, mitte_y)]), PackedColorArray([blau, blau, hell, hell]))
	z.draw_polygon(PackedVector2Array([Vector2(0, mitte_y), Vector2(g.x, mitte_y), Vector2(g.x, fy), Vector2(0, fy)]), PackedColorArray([hell, hell, warm, warm]))
	# Sonne mit weichem Schein und Strahlen
	var sonne := Vector2(g.x * 0.84, g.y * (0.13 if hoch else 0.17))
	for i in 24:
		z.draw_circle(sonne, 170 - i * 5, Color(1.0, 0.95, 0.65, 0.022))
	for i in 12:
		var r := Vector2.from_angle(TAU * i / 12.0 + zeit * 0.12)
		var q := Vector2(-r.y, r.x) * 9.0
		z.draw_colored_polygon(PackedVector2Array([sonne + r * 62 + q, sonne + r * (92 + 6 * sin(zeit * 2.0 + i)), sonne + r * 62 - q]), Color(1.0, 0.8, 0.25))
	z.draw_circle(sonne, 54, Color(1.0, 0.72, 0.2), true, -1.0, true)
	z.draw_circle(sonne, 49, Color(1.0, 0.87, 0.35), true, -1.0, true)
	# Wolken ziehen vorbei, unten etwas grauer
	for i in 4:
		var wx := fposmod(zeit * (9 + i * 4) + i * 390.0, g.x + 360) - 180
		var wy := g.y * (0.07 + (i * 37 % 4) * 0.075)
		var wg := 0.8 + (i % 3) * 0.25
		for lage in 2:
			for b in [[-46, 6, 22], [-20, -8, 30], [14, -14, 34], [44, 2, 24], [0, 8, 26]]:
				z.draw_circle(Vector2(wx + b[0] * wg, wy + (b[1] + (7 if lage == 0 else 0)) * wg), b[2] * wg, Color(0.78, 0.88, 0.97) if lage == 0 else Color.WHITE)
	# Drei Hügelketten mit Bäumen
	for k in 3:
		var farbe: Color = [Color(0.62, 0.84, 0.62), Color(0.5, 0.77, 0.42), Color(0.42, 0.7, 0.33)][k]
		var punkte := PackedVector2Array([Vector2(0, g.y)])
		for i in 33:
			punkte.append(_huegel_punkt(k, i / 32.0, g.x, fy))
		punkte.append(g)
		z.draw_colored_polygon(punkte, farbe)
		if k == 0:
			continue
		var anzahl := 5 if hoch else 9
		for i in anzahl:
			var t := (i + 0.25 + Landschaft.h(i, k, 71) * 0.5) / anzahl
			_titel_baum(z, int(Landschaft.h(i, k, 72) * 4.0) % 4, _huegel_punkt(k, t, g.x, fy) + Vector2(0, 8), 0.7 + k * 0.45, sin(zeit * 1.1 + i * 1.7 + k))
	z.draw_rect(Rect2(0, fy - 14, g.x, g.y - fy + 14), Color(0.48, 0.75, 0.35))
	z.draw_rect(Rect2(0, fy + 74, g.x, g.y - fy - 74), Color(0.42, 0.69, 0.31))
	# Holzzaun
	var holz := Color(0.6, 0.4, 0.22)
	for dy in [-30, -10]:
		z.draw_rect(Rect2(0, fy + dy - 6, g.x, 13), Stil.HOLZ_DUNKEL)
		z.draw_rect(Rect2(0, fy + dy - 4, g.x, 9), holz)
		z.draw_rect(Rect2(0, fy + dy - 4, g.x, 3), holz.lightened(0.2))
	var x := 24.0
	while x < g.x:
		z.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, fy + 8), Vector2(x - 10, fy - 44), Vector2(x, fy - 56), Vector2(x + 10, fy - 44), Vector2(x + 10, fy + 8)]), Stil.HOLZ_DUNKEL)
		z.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, fy + 6), Vector2(x - 7, fy - 43), Vector2(x, fy - 51), Vector2(x + 7, fy - 43), Vector2(x + 7, fy + 6)]), holz.lightened(0.06))
		x += 86.0
	# Gras und Blumen
	for i in 60:
		var p := Vector2(Landschaft.h(i, 1, 81) * g.x, fy + 22 + Landschaft.h(i, 2, 81) * (g.y - fy - 26))
		if i % 3 > 0:
			Landschaft._buschel(z, p, Color(0.33, 0.58, 0.25), 1.8)
			continue
		for k in 5:
			z.draw_circle(p + Vector2.from_angle(TAU * k / 5.0) * 4.6, 3.6, [Color.WHITE, Color(1, 0.6, 0.72), Color(1, 0.88, 0.35), Color(0.75, 0.65, 1.0)][i / 3 % 4])
		z.draw_circle(p, 2.9, Color(1, 0.7, 0.2))
	# Tiere hüpfen vor dem Zaun: im Hochformat in zwei Reihen
	var tiere := ["kuh", "loewe", "walross", "elefant", "panda", "giraffe", "nilpferd", "affe"]
	if hoch:
		tiere = ["kuh", "elefant", "loewe", "panda", "giraffe", "nilpferd", "affe", "walross"]
	for i in tiere.size():
		var px := g.x * (i + 0.5) / 8.0
		var py := fy + 52.0
		if hoch:
			px = g.x * ((i + 0.5) / 4.0 if i < 4 else (i - 4 + 0.5) / 4.0)
			py = fy + (44.0 if i < 4 else 44.0 + (g.y - fy) * 0.5)
		TierDaten.zeichne_tier(z, tiere[i], Vector2(px, py - absf(sin(zeit * 3.0 + i * 0.9)) * 16.0), 2.5, i % 2 == 0, false)
	# Logo: zwei Wörter in zwei Farben mit dickem Rand
	var groesse := 92 if hoch else 100
	var oben := g.y * (0.25 if hoch else 0.3) + sin(zeit * 1.5) * 4.0
	var woerter := [["Wildpark", Color(1.0, 0.82, 0.25)], ["Wunderland", Color(0.62, 0.92, 0.38)]]
	var breiten := []
	for w in woerter:
		breiten.append(schrift.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x)
	var stellen := [Vector2((g.x - breiten[0]) / 2.0, oben), Vector2((g.x - breiten[1]) / 2.0, oben + 92)]
	if not hoch:
		var links: float = (g.x - breiten[0] - breiten[1] - 28.0) / 2.0
		stellen = [Vector2(links, oben), Vector2(links + breiten[0] + 28.0, oben)]
	for lage in [[30, Color(0.15, 0.08, 0.03, 0.35), 10], [30, Color(1.0, 0.98, 0.9), 0], [18, Stil.HOLZ_DUNKEL, 0]]:
		for k in 2:
			z.draw_string_outline(schrift, stellen[k] + Vector2(0, lage[2]), woerter[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, lage[0], lage[1])
	for k in 2:
		z.draw_string(schrift, stellen[k] + Vector2(0, 4), woerter[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, woerter[k][1].darkened(0.25))
		z.draw_string(schrift, stellen[k], woerter[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, woerter[k][1])
	var unter := oben + (170 if hoch else 74)
	z.draw_string_outline(schrift, Vector2(0, unter), "Baue deinen eigenen Zoo!", HORIZONTAL_ALIGNMENT_CENTER, g.x, 30, 10, Color(0.1, 0.3, 0.55))
	z.draw_string(schrift, Vector2(0, unter), "Baue deinen eigenen Zoo!", HORIZONTAL_ALIGNMENT_CENTER, g.x, 30, Color.WHITE)


func _huegel_punkt(k: int, t: float, breite: float, fy: float) -> Vector2:
	return Vector2(breite * t, fy - [150.0, 100.0, 48.0][k] + sin(t * [9.0, 7.0, 11.0][k] + k * 2.1) * [34.0, 26.0, 14.0][k])


func _titel_baum(z: CanvasItem, art: int, p: Vector2, g: float, wind: float) -> void:
	var karte: Dictionary = TierDaten.KARTEN[0]
	var t := BildSpeicher.hole("baum|0|%d" % art, Vector2i(340, 360), Vector2(170, 310), 2.0,
		func(c: CanvasItem): Landschaft.zeichne_baum_art(c, 0, karte, art, Vector2(0, -14), 1.0, 0.0, 0.0, 0.0), true, true)
	if t.is_empty():
		Landschaft.zeichne_baum_art(z, 0, karte, art, p - Vector2(0, 14 * g), g, 0.0, 0.0, 0.0)
	else:
		BildSpeicher.zeichne(z, t, p, g, false, -wind * 0.05)


