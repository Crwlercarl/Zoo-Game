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
var kiste_knopf: Button
var fenster: Array[Control] = []

var expedition_fenster: Control
var expedition_knoepfe: Array[Button] = []
var expedition_tierlisten: Array[Label] = []
var kiste_fenster: Control
var kiste_liste: VBoxContainer
var album_fenster: Control
var album_titel: Label
var album_raster: GridContainer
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
			var g: float = TierDaten.TIERE[art]["groesse"]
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
	reihe.add_theme_constant_override("separation", 26)
	for l in [karte_label, geld_label, gaeste_label, tiere_label, attr_label]:
		reihe.add_child(l)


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
	reihe.add_child(_knopf("Brut-\nstation", func(): _oeffne(brut_fenster)))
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
func _baue_bau_leiste() -> void:
	bau_leiste = PanelContainer.new()
	bau_leiste.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bau_leiste.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bau_leiste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bau_leiste.position.y -= 98
	bau_leiste.visible = false
	wurzel.add_child(bau_leiste)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 8)
	bau_leiste.add_child(reihe)
	var gruppe := ButtonGroup.new()
	var eintraege := [["bauen", "Verschieben", ""]]
	for bau in TierDaten.BAUTEN:
		eintraege.append([bau["id"], bau["name"], "%d $" % bau["preis"]])
	eintraege.append(["abriss", "Abreißen", "½ zurück"])
	for e in eintraege:
		var modus: String = e[0]
		var b := _knopf(e[1] + ("\n" + e[2] if e[2] != "" else ""), func(): spiel.modus_setzen(modus))
		b.toggle_mode = true
		b.button_group = gruppe
		b.custom_minimum_size = Vector2(130, 70)
		b.add_theme_font_size_override("font_size", 19)
		reihe.add_child(b)
		bau_knoepfe[modus] = b
	var fertig := _knopf("Fertig", func(): spiel.modus_setzen("ansehen"))
	fertig.custom_minimum_size = Vector2(100, 70)
	reihe.add_child(fertig)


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
	inhalt.add_child(_label("Wähle ein Gebiet und tippe das Tier schnell an, um es zu fangen!\nExpeditionen gehen nur in Biome, die du schon freigeschaltet hast.", 20))
	for i in TierDaten.GEBIETE.size():
		var gebiet: Dictionary = TierDaten.GEBIETE[i]
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation", 16)
		inhalt.add_child(reihe)
		var spalte := VBoxContainer.new()
		spalte.custom_minimum_size = Vector2(620, 0)
		reihe.add_child(spalte)
		var name_label := _label("%s   –   %d $" % [gebiet["name"], gebiet["kosten"]], 24)
		spalte.add_child(name_label)
		var tierliste := _label("", 18)
		tierliste.add_theme_color_override("font_color", Color(0.75, 0.85, 0.75))
		spalte.add_child(tierliste)
		expedition_tierlisten.append(tierliste)
		var index: int = i
		var start := _knopf("Starten", func(): spiel.expedition_starten(index))
		start.custom_minimum_size = Vector2(150, 64)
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
			elif spiel.geld < karte["preis"]:
				b.disabled = true
		b.custom_minimum_size = Vector2(0, 56)
		spalte.add_child(b)


func zeige_karten() -> void:
	_oeffne(karten_fenster)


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
			b.disabled = spiel.geld < preis or (i > 0 and not spiel.nester[i - 1]["offen"])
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
	scroll.custom_minimum_size = Vector2(900, 440)
	inhalt.add_child(scroll)
	album_raster = GridContainer.new()
	album_raster.columns = 5
	album_raster.add_theme_constant_override("h_separation", 14)
	album_raster.add_theme_constant_override("v_separation", 10)
	scroll.add_child(album_raster)


func album_neu_fuellen() -> void:
	for kind in album_raster.get_children():
		kind.queue_free()
	var zaehler := 0
	for art in TierDaten.TIERE:
		var bekannt: bool = spiel.entdeckt.has(art)
		if bekannt:
			zaehler += 1
		var zelle := VBoxContainer.new()
		zelle.custom_minimum_size = Vector2(165, 0)
		zelle.add_child(_tier_bild(art, Vector2(165, 80), 2.0, not bekannt))
		var s := TierDaten.seltenheit_von(art)
		var text := _label(TierDaten.name_von(art) if bekannt else "???", 18)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_color", TierDaten.SELTENHEIT_FARBEN[s] if bekannt else Color(0.5, 0.5, 0.5))
		zelle.add_child(text)
		album_raster.add_child(zelle)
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
		"7.  Im \"Markt\" verkaufst du Tiere. In der \"Brutstation\" bekommen Tierpaare Babys.\n\n" +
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
		fang_ziel.draw_circle(fang_ziel.size / 2, 60, leuchten)
		TierDaten.zeichne_tier(fang_ziel, fang_art, fang_ziel.size / 2 + Vector2(0, 8), 2.4, fang_tempo.x < 0))
	fang_flaeche.add_child(fang_ziel)
	fang_ergebnis = HBoxContainer.new()
	fang_ergebnis.add_theme_constant_override("separation", 20)
	fang_ergebnis.alignment = BoxContainer.ALIGNMENT_CENTER
	inhalt.add_child(fang_ergebnis)
	fang_bild = Control.new()


func starte_fangen(art: String, gebiet_name: String) -> void:
	for f in fenster:
		f.visible = false
	fang_art = art
	fang_rest = FANG_ZEIT
	fang_aktiv = true
	fang_titel.text = "Ein wildes Tier in: %s!" % gebiet_name
	fang_ziel.visible = true
	fang_flaeche.visible = true
	fang_ziel.position = Vector2(345, 105)
	var tempo: float = TierDaten.SELTENHEIT_TEMPO[TierDaten.seltenheit_von(art)]
	fang_tempo = Vector2.RIGHT.rotated(randf() * TAU) * tempo
	fang_richtungswechsel = 1.0
	for kind in fang_ergebnis.get_children():
		kind.queue_free()
	fang_fenster.visible = true
	_fang_text_aktualisieren()


func _fang_text_aktualisieren() -> void:
	fang_text.text = "Tippe das Tier schnell an, um es zu fangen!   Noch %.1f Sekunden" % max(fang_rest, 0.0)


func _ziel_getroffen() -> void:
	if not fang_aktiv:
		return
	fang_aktiv = false
	fang_ziel.visible = false
	fang_flaeche.visible = false
	var neu: bool = spiel.tier_gefangen(fang_art)
	var s := TierDaten.seltenheit_von(fang_art)
	fang_titel.text = "Gefangen!"
	fang_text.text = "Du hast gefangen: %s (%s)%s" % [TierDaten.name_von(fang_art), TierDaten.SELTENHEIT_NAMEN[s],
		"\nNeu im Album!" if neu else ""]
	var bild := _tier_bild(fang_art, Vector2(200, 130), 3.0)
	fang_ergebnis.add_child(bild)
	var einsetzen := _knopf("Jetzt einsetzen", func():
		fang_fenster.visible = false
		spiel.tier_zum_einsetzen(spiel.kiste.size() - 1))
	einsetzen.custom_minimum_size = Vector2(240, 70)
	fang_ergebnis.add_child(einsetzen)
	var spaeter := _knopf("In die Kiste", func(): fang_fenster.visible = false)
	spaeter.custom_minimum_size = Vector2(220, 70)
	fang_ergebnis.add_child(spaeter)


func _fang_verpasst() -> void:
	fang_aktiv = false
	fang_ziel.visible = false
	fang_flaeche.visible = false
	fang_titel.text = "Entkommen!"
	fang_text.text = "Schade, der/die %s war zu schnell. Versuch es mit einer neuen Expedition!" % TierDaten.name_von(fang_art)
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


func _oeffne(f: Control) -> void:
	for anderes in fenster:
		if anderes != fang_fenster or not fang_aktiv:
			anderes.visible = false
	if fang_fenster.visible:
		return
	if f == kiste_fenster:
		kiste_neu_fuellen()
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
	for m in bau_knoepfe:
		bau_knoepfe[m].set_pressed_no_signal(m == modus)
	hinweis_label.offset_bottom = -215.0 if im_baumenue else -100.0
	hinweis_label.offset_top = hinweis_label.offset_bottom - 30.0
	match modus:
		"bauen":
			hinweis_label.text = "Baumenü: Tippe auf Gebautes, um es auszuwählen. Dann tippe dorthin, wo es hin soll, oder ziehe es."
		"essen", "merch":
			hinweis_label.text = "Tippe auf eine freie Wiese neben einem Weg. Nochmal tippen zum Bauen."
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
	return obere_leiste.get_global_rect().has_point(pos) or untere_leiste.get_global_rect().has_point(pos)
