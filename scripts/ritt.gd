extends Control
## Der Lasso-Ritt (Expedition): Man reitet auf einem Zoo-Tier durch das Biom, von hinten gesehen.
## Finger halten = reiten, wischen = Spur wechseln, loslassen = abspringen,
## in der Luft tippen = Lasso werfen. Wer ein wildes Tier 20 Sekunden reitet, hat es gefangen.

const SPUREN := [-1, 0, 1]
const FANG_ZEIT := 20.0 # so lange muss man ein wildes Tier reiten
const LUFT_ZEIT := 1.5 # so lange ist man nach dem Absprung in der Luft
const Z0 := 3.0 # für die Tiefe: je größer, desto flacher
const WEIT := 60.0 # so weit voraus tauchen Dinge auf
const WISCH := 45.0 # so weit muss man wischen (Pixel)

var spiel # das Hauptspiel
var gebiet := 0
var phase := "" # "bereit", "reiten", "luft", "fallen", "ende"
var reittier := "" # das Zoo-Tier, mit dem man losreitet
var tier := {} # worauf man gerade sitzt: {"art", "wild", "zeit"}
var spur := 0.0 # wo der Reiter gerade ist (-1 bis 1)
var ziel_spur := 0
var strecke := 0.0
var tempo := 0.0
var zeit := 0.0
var objekte: Array = [] # Hindernisse, wilde Tiere und Bäume am Rand
var gefangen: Array = []
var koeder_stufe := -1
var netz := false
var netz_benutzt := false
var taeglich := false # tägliche Expedition: nur sehr seltene und legendäre Tiere
var luft := 0.0
var unverwundbar := 0.0 # kurz nach einem Lasso-Fang können Hindernisse nichts anhaben
var fallen := 0.0
var lasso := {} # {"t", "von", "nach", "treffer"}
var bock := {} # {"richtung", "ruck", "rest", "dauer"}: das Tier bockt und lässt sich nicht lenken
var naechster_bock := 0.0
var banner := "" # große Meldung in der Mitte
var banner_zeit := 0.0
var _druck := false
var _anker := Vector2.ZERO
var _naechstes_hindernis := 2.0
var _naechstes_tier := 1.0
var _naechste_deko := 0.0
var _abgeworfen_grund := ""
var _ende_knoepfe: HBoxContainer
var _schrift: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_schrift = ThemeDB.fallback_font
	_ende_knoepfe = HBoxContainer.new()
	_ende_knoepfe.add_theme_constant_override("separation", 20)
	_ende_knoepfe.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_ende_knoepfe.offset_top = -150
	_ende_knoepfe.offset_bottom = -70
	_ende_knoepfe.offset_left = -200
	_ende_knoepfe.offset_right = 200
	_ende_knoepfe.alignment = BoxContainer.ALIGNMENT_CENTER
	_ende_knoepfe.visible = false
	add_child(_ende_knoepfe)
	var fertig := Button.new()
	fertig.text = "Zurück zum Zoo"
	fertig.custom_minimum_size = Vector2(300, 80)
	fertig.add_theme_font_size_override("font_size", 26)
	fertig.pressed.connect(func():
		visible = false
		_ende_knoepfe.visible = false
		spiel.ritt_beendet())
	_ende_knoepfe.add_child(fertig)


## Startet einen neuen Ritt.
func starten(neues_gebiet: int, zoo_tier: String, koeder: int, mit_netz: bool, ist_taeglich := false) -> void:
	gebiet = neues_gebiet
	taeglich = ist_taeglich
	reittier = zoo_tier
	koeder_stufe = koeder
	netz = mit_netz
	netz_benutzt = false
	tier = {"art": zoo_tier, "wild": false, "zeit": 0.0}
	phase = "bereit"
	spur = 0.0
	ziel_spur = 0
	strecke = 0.0
	tempo = 0.0
	zeit = 0.0
	objekte.clear()
	gefangen.clear()
	lasso = {}
	bock = {}
	unverwundbar = 0.0
	_druck = false
	_naechstes_hindernis = 2.5
	_naechstes_tier = 1.5
	_naechste_deko = 0.0
	# Gleich zu Beginn stehen schon Bäume am Rand
	var z := 2.0
	while z < WEIT:
		_deko_setzen(z)
		z += randf_range(2.5, 5.0)
	# Das erste wilde Tier ist schon nah
	_tier_setzen()
	objekte[-1]["z"] = 22.0
	_banner("Halte den Finger gedrückt zum Losreiten!", 99.0)
	_ende_knoepfe.visible = false
	visible = true


# ---------------------------------------------------------------- Steuerung

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		get_viewport().set_input_as_handled()
		if event.pressed:
			_druck = true
			_anker = event.position
			match phase:
				"bereit":
					phase = "reiten"
					banner = ""
				"luft":
					_lasso_werfen()
		else:
			_druck = false
			if phase == "reiten":
				_abspringen()
	elif event is InputEventScreenDrag:
		if event.index != 0:
			return
		get_viewport().set_input_as_handled()
		if not _druck:
			return
		var dx: float = event.position.x - _anker.x
		if absf(dx) >= WISCH:
			_anker = event.position
			var richtung := 1 if dx > 0 else -1
			if not bock.is_empty():
				_bock_antwort(richtung)
			elif phase == "reiten":
				ziel_spur = clampi(ziel_spur + richtung, -1, 1)


func _abspringen() -> void:
	phase = "luft"
	luft = 0.0
	lasso = {}
	bock = {}
	if tier["wild"]:
		_banner("%s ist weggelaufen!" % TierDaten.name_von(tier["art"]), 1.2)
	# Das alte Reittier läuft zur Seite weg
	objekte.append({"typ": "weg", "art": tier["art"], "x": spur, "z": 0.0, "seite": 1.0 if spur <= 0.0 else -1.0})


func _lasso_werfen() -> void:
	if not lasso.is_empty():
		return # nur ein Wurf pro Sprung
	var bestes: Dictionary = {}
	for o in objekte:
		if o["typ"] == "tier" and absf(o["x"] - spur) < 0.55 and o["z"] > -0.6 and o["z"] < 1.8:
			if bestes.is_empty() or absf(o["z"]) < absf(bestes["z"]):
				bestes = o
	lasso = {"t": 0.0, "treffer": not bestes.is_empty(), "ziel": bestes}
	if not bestes.is_empty():
		objekte.erase(bestes)
		var neu: bool = not spiel.entdeckt.has(TierDaten.basis(bestes["art"]))
		tier = {"art": bestes["art"], "wild": true, "zeit": 0.0, "neu": neu}
		spur = bestes["x"]
		ziel_spur = roundi(spur)
		phase = "reiten"
		naechster_bock = _bock_abstand() * randf_range(0.5, 0.9)
		unverwundbar = 1.6
		_banner("Gefangen mit dem Lasso! Halte durch!" if _druck else "Halte den Finger gedrückt!", 1.5)
		if not _druck:
			_abspringen.call_deferred() # sofort wieder losgelassen: weiter springen
	else:
		_banner("Daneben!", 1.0)


func _bock_abstand() -> float:
	var stufe := TierDaten.seltenheit_von(tier["art"])
	var faktor := (1.0 + 0.6 * stufe) * (1.7 if tier.get("neu", false) else 1.0)
	return 11.0 / faktor


func _bock_antwort(richtung: int) -> void:
	if richtung == bock["richtung"]:
		_banner("Gut festgehalten!", 0.8)
		unverwundbar = max(unverwundbar, 0.6)
		bock = {}
		naechster_bock = _bock_abstand() * randf_range(0.7, 1.3)
	else:
		_banner("Andere Richtung!", 0.6)


## Ist in dieser Spur bis zur Tiefe "bis" kein Hindernis?
func _spur_frei(sp: int, bis: float) -> bool:
	for o in objekte:
		if o["typ"] == "hindernis" and absf(o["x"] - sp) < 0.3 and o["z"] > -0.5 and o["z"] < bis:
			return false
	return true


## Wie oft ein bockendes Tier ausbricht: seltene Tiere und später im Ritt öfter.
func _ruck_abstand() -> float:
	return max(0.35, 0.85 - 0.1 * TierDaten.seltenheit_von(tier["art"]) - 0.25 * schwierigkeit()) * randf_range(0.8, 1.2)


## Etwas ist schiefgegangen. Hat man ein Netz, rettet es einmal.
func _abgeworfen(grund: String) -> void:
	bock = {}
	if netz and not netz_benutzt:
		netz_benutzt = true
		spiel.netz_verbraucht()
		# Das Netz fängt dich auf, du sitzt wieder auf deinem Zoo-Tier
		if tier["wild"]:
			grund += " Es ist entkommen."
		tier = {"art": reittier, "wild": false, "zeit": 0.0}
		phase = "bereit"
		ziel_spur = roundi(spur)
		_freiraeumen()
		_banner(grund + "\nDein Netz hat dich gerettet!\nHalte den Finger gedrückt zum Weiterreiten.", 99.0)
		return
	phase = "fallen"
	fallen = 0.0
	_abgeworfen_grund = grund
	_banner(grund, 99.0)


## Nach einer Rettung: Hindernisse direkt vor dem Reiter wegräumen.
func _freiraeumen() -> void:
	var bleiben: Array = []
	for o in objekte:
		if o["typ"] == "hindernis" and o["z"] < 12.0:
			continue
		bleiben.append(o)
	objekte = bleiben


func _banner(text: String, dauer: float) -> void:
	banner = text
	banner_zeit = dauer


# ---------------------------------------------------------------- Ablauf

## Wie weit man schon ist: 0 am Anfang, 1 nach etwa 1500 Metern.
func schwierigkeit() -> float:
	return clampf(strecke / 1500.0, 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	zeit += delta
	if banner_zeit > 0.0:
		banner_zeit -= delta
		if banner_zeit <= 0.0:
			banner = ""
	if not lasso.is_empty():
		lasso["t"] += delta
		if lasso["t"] > 0.35:
			lasso = {}
	match phase:
		"reiten", "luft":
			_weiter(delta)
		"fallen":
			fallen += delta
			tempo = move_toward(tempo, 0.0, delta * 20.0)
			strecke += tempo * delta
			_objekte_bewegen(delta)
			if fallen > 1.4:
				_ende()
	queue_redraw()


func _weiter(delta: float) -> void:
	var f := schwierigkeit()
	var ziel_tempo := 7.0 + 9.0 * f
	tempo = move_toward(tempo, ziel_tempo, delta * 6.0)
	strecke += tempo * delta
	spur = move_toward(spur, float(ziel_spur), delta * 6.0)
	_objekte_bewegen(delta)
	# Neue Dinge tauchen in der Ferne auf
	_naechstes_hindernis -= delta
	if _naechstes_hindernis <= 0.0:
		_naechstes_hindernis = lerpf(2.4, 0.95, f) * randf_range(0.8, 1.2)
		_hindernis_setzen()
	_naechstes_tier -= delta
	if _naechstes_tier <= 0.0:
		_naechstes_tier = lerpf(2.6, 1.8, f) * randf_range(0.8, 1.2)
		_tier_setzen()
	_naechste_deko -= delta * tempo
	if _naechste_deko <= 0.0:
		_naechste_deko = randf_range(2.0, 4.5)
		_deko_setzen(WEIT)
	if phase == "luft":
		luft += delta
		if luft >= LUFT_ZEIT:
			_abgeworfen("Kein Tier gefangen, du bist gelandet.")
		return
	# Reiten
	if tier["wild"]:
		tier["zeit"] += delta
		if tier["zeit"] >= FANG_ZEIT:
			_tier_gefangen()
		elif bock.is_empty():
			naechster_bock -= delta
			if naechster_bock <= 0.0:
				# So viel Zeit hat man zum richtigen Wischen, sonst wird man abgeworfen
				var dauer: float = max(0.9, 1.9 - 0.2 * TierDaten.seltenheit_von(tier["art"]) - 0.4 * f)
				bock = {"richtung": 1 if randf() < 0.5 else -1, "ruck": 0.25, "rest": dauer, "dauer": dauer}
		else:
			# Das Tier bockt: es springt wild zwischen den Spuren hin und her,
			# bis man in Pfeilrichtung wischt. Läuft die Zeit ab, wird man abgeworfen.
			bock["rest"] -= delta
			if bock["rest"] <= 0.0:
				_abgeworfen("%s hat dich abgeworfen!" % TierDaten.name_von(tier["art"]))
				return
			bock["ruck"] -= delta
			# Das bockende Tier läuft nie selbst in ein Hindernis: kommt eins, springt es zur Seite
			var gefahr := not _spur_frei(ziel_spur, 5.0)
			if bock["ruck"] <= 0.0 or gefahr:
				bock["ruck"] = _ruck_abstand()
				var moeglich: Array = []
				for sp in SPUREN:
					if sp != ziel_spur and _spur_frei(sp, 7.0):
						moeglich.append(sp)
				if not moeglich.is_empty():
					ziel_spur = moeglich[randi() % moeglich.size()]
	if unverwundbar > 0.0:
		unverwundbar -= delta
	# Zusammenstoß mit einem Hindernis? (nicht beim Bocken und kurz nach einem Fang)
	if absf(spur - ziel_spur) < 0.5 and bock.is_empty() and unverwundbar <= 0.0:
		for o in objekte:
			if o["typ"] == "hindernis" and absf(o["x"] - spur) < 0.5 and o["z"] < 0.45 and o["z"] > -0.3:
				objekte.erase(o)
				_abgeworfen("Autsch! Du bist gegen %s geritten." % _hindernis_name(o["form"]))
				return


func _tier_gefangen() -> void:
	var art: String = tier["art"]
	var ergebnis: Dictionary = spiel.tier_gefangen(art, {"taeglich": taeglich})
	gefangen.append(art)
	tier["wild"] = false
	tier["gefangen"] = true
	bock = {}
	var text := "%s gefangen!" % TierDaten.name_von(art)
	if ergebnis.get("neu", false):
		text += "\nNeu im Album!"
	_banner(text, 2.5)
	spiel.ui.konfetti_klein()


func _ende() -> void:
	phase = "ende"
	banner = ""
	_ende_knoepfe.visible = true
	spiel.ritt_ergebnis(gefangen, strecke)


func _objekte_bewegen(delta: float) -> void:
	var bleiben: Array = []
	for o in objekte:
		match o["typ"]:
			"tier":
				o["z"] -= tempo * delta * 0.75 # wilde Tiere rennen auch, aber langsamer
				o["lauf"] = o.get("lauf", 0.0) + delta
				# Manche Tiere wechseln die Spur
				if o.has("ziel_x"):
					o["x"] = move_toward(o["x"], o["ziel_x"], delta * 1.5)
				elif randf() < delta * 0.15 and o["z"] > 10.0:
					o["ziel_x"] = float(clampi(roundi(o["x"]) + (1 if randf() < 0.5 else -1), -1, 1))
			"weg":
				o["z"] -= tempo * delta * 0.6
				o["x"] += o["seite"] * delta * 2.5
			_:
				o["z"] -= tempo * delta
		if o["z"] > -4.0 and absf(o["x"]) < 8.0:
			bleiben.append(o)
	objekte = bleiben


func _hindernis_setzen() -> void:
	var frei: Array = SPUREN.duplicate()
	# Nie alle drei Spuren gleichzeitig zu: höchstens zwei Hindernisse nebeneinander
	var anzahl := 2 if randf() < 0.25 + 0.35 * schwierigkeit() else 1
	frei.shuffle()
	var formen := ["fels", "busch", "stamm"]
	match gebiet:
		0:
			formen = ["heu", "fels", "zaun"]
		1:
			formen = ["fels", "termiten", "busch"]
		2:
			formen = ["eis", "schnee", "fels"]
		3:
			formen = ["stamm", "fels", "busch"]
	for i in anzahl:
		objekte.append({"typ": "hindernis", "x": float(frei[i]), "z": WEIT, "form": formen[randi() % formen.size()]})


func _tier_setzen() -> void:
	var liste: Array = TierDaten.GEBIETE[gebiet]["tiere"]
	# Je weiter man kommt, desto häufiger sind seltene Tiere
	var bonus := 1.0 + strecke / 400.0
	var gewichte: Array = []
	var summe := 0.0
	# Seltenere Tiere gibt es erst mit dem Skillbaum (Spurenleser, Legenden-Jäger)
	var hoechste := TierDaten.hoechste_stufe()
	for i in TierDaten.SELTENHEIT_GEWICHT.size():
		var w: float = float(TierDaten.SELTENHEIT_GEWICHT[i]) * pow(bonus, i)
		if i == koeder_stufe:
			w *= 4.0 # Köder: diese Seltenheit taucht viel öfter auf
		if i == 1 and Skills.hat("fallen"):
			w *= 2.0
		if taeglich and i < mini(2, hoechste):
			w = 0.0
		if i > hoechste:
			w = 0.0
		gewichte.append(w)
		summe += w
	var wurf := randf() * summe
	var stufe := 0
	for i in gewichte.size():
		wurf -= gewichte[i]
		if wurf < 0.0:
			stufe = i
			break
	var passend: Array = []
	for art in liste:
		if TierDaten.seltenheit_von(art) == stufe:
			passend.append(art)
	if passend.is_empty() and taeglich:
		for art in liste:
			if TierDaten.seltenheit_von(art) >= mini(2, hoechste) and TierDaten.seltenheit_von(art) <= hoechste:
				passend.append(art)
	if passend.is_empty():
		for art in liste:
			if TierDaten.seltenheit_von(art) <= hoechste:
				passend.append(art)
	if passend.is_empty():
		passend = liste
	var art: String = passend[randi() % passend.size()]
	if randi() % TierDaten.schimmer_chance() == 0:
		art += "*s"
	art = TierDaten.mit_geschlecht(art)
	var x := float(SPUREN[randi() % 3])
	objekte.append({"typ": "tier", "art": art, "x": x, "z": WEIT, "lauf": randf() * 3.0})


func _deko_setzen(z: float) -> void:
	for seite in [-1.0, 1.0]:
		if randf() < 0.75:
			objekte.append({"typ": "deko", "x": seite * randf_range(2.3, 4.5), "z": z + randf_range(-1.0, 1.0),
				"id": Vector2i(randi() % 999, randi() % 999), "g": randf_range(0.8, 1.2)})


func _hindernis_name(form: String) -> String:
	match form:
		"heu":
			return "einen Heuballen"
		"zaun":
			return "einen Zaun"
		"termiten":
			return "einen Termitenhügel"
		"eis":
			return "einen Eisblock"
		"schnee":
			return "einen Schneehaufen"
		"stamm":
			return "einen Baumstamm"
		"busch":
			return "einen Busch"
	return "einen Felsen"


# ---------------------------------------------------------------- Zeichnen

## Rechnet einen Punkt der Strecke (x = Spur, z = Abstand nach vorne) auf den Bildschirm um.
func _p(z: float) -> float:
	return Z0 / (max(z, -Z0 * 0.7) + Z0)


func _horizont() -> float:
	return size.y * (0.34 if size.y > size.x else 0.3)


func _boden_y() -> float:
	return size.y * (0.8 if size.y > size.x else 0.84)


func _spur_breite() -> float:
	return min(size.x * 0.3, size.y * 0.42)


func _kamera_x() -> float:
	return spur * 0.55


func _auf_schirm(x: float, z: float) -> Vector2:
	var p := _p(z)
	var h := _horizont()
	return Vector2(size.x / 2.0 + (x - _kamera_x()) * _spur_breite() * p, h + (_boden_y() - h) * p)


func _skala() -> float:
	return _spur_breite() / 85.0


func _draw() -> void:
	var karte: Dictionary = TierDaten.KARTEN[gebiet]
	_zeichne_himmel()
	_zeichne_boden(karte)
	# Alles nach Entfernung sortieren: hinten zuerst
	var liste := objekte.duplicate()
	liste.sort_custom(func(a, b): return a["z"] > b["z"])
	for o in liste:
		if o["z"] < -0.2 and o["typ"] != "weg":
			continue
		_zeichne_objekt(o, karte)
	_zeichne_reiter()
	_zeichne_anzeigen()


func _zeichne_himmel() -> void:
	var h := _horizont()
	var oben: Color
	var unten: Color
	match gebiet:
		1:
			oben = Color(0.45, 0.7, 0.95)
			unten = Color(1.0, 0.85, 0.6)
		2:
			oben = Color(0.6, 0.78, 0.95)
			unten = Color(0.92, 0.96, 1.0)
		3:
			oben = Color(0.35, 0.65, 0.7)
			unten = Color(0.75, 0.92, 0.8)
		_:
			oben = Color(0.4, 0.68, 1.0)
			unten = Color(0.82, 0.93, 1.0)
	for i in 16:
		var t := i / 16.0
		draw_rect(Rect2(0, h * t, size.x, h / 16.0 + 1), oben.lerp(unten, t))
	draw_circle(Vector2(size.x * 0.8, h * 0.3), 34, Color(1.0, 0.92, 0.55))
	# Berge oder Hügel am Horizont (ziehen langsam mit)
	var verschieben := -_kamera_x() * 30.0
	var berg := PackedVector2Array()
	berg.append(Vector2(0, h + 2))
	for i in 13:
		var x := size.x * i / 12.0
		var hoehe := 30.0 + 26.0 * sin(i * 1.7 + 0.5) + 14.0 * sin(i * 3.1)
		if gebiet == 2:
			hoehe *= 1.8
		berg.append(Vector2(x + verschieben, h - hoehe))
	berg.append(Vector2(size.x, h + 2))
	var berg_farbe: Color = TierDaten.KARTEN[gebiet]["aussen"]
	draw_colored_polygon(berg, berg_farbe.lerp(oben, 0.45))
	if gebiet == 2:
		for i in 13:
			var x := size.x * i / 12.0 + verschieben
			var hoehe := (30.0 + 26.0 * sin(i * 1.7 + 0.5) + 14.0 * sin(i * 3.1)) * 1.8
			draw_circle(Vector2(x, h - hoehe + 4), 8, Color(1, 1, 1, 0.9))


func _zeichne_boden(karte: Dictionary) -> void:
	var hell: Color = karte["gras"][0]
	var dunkel: Color = karte["gras"][1]
	var weg := Color(0.82, 0.7, 0.5)
	var weg2 := Color(0.76, 0.64, 0.45)
	match gebiet:
		1:
			weg = Color(0.85, 0.62, 0.42)
			weg2 = Color(0.78, 0.56, 0.37)
		2:
			weg = Color(0.8, 0.86, 0.92)
			weg2 = Color(0.72, 0.8, 0.88)
		3:
			weg = Color(0.55, 0.42, 0.28)
			weg2 = Color(0.48, 0.36, 0.24)
	var h := _horizont()
	draw_rect(Rect2(0, h, size.x, size.y - h), dunkel)
	# Streifen von hinten nach vorne: so sieht man, wie schnell man ist
	var z := WEIT
	while z > -Z0 * 0.6:
		var z2: float = max(z - max(0.6, z * 0.12), -Z0 * 0.6)
		var a1 := _auf_schirm(-1.65, z)
		var b1 := _auf_schirm(1.65, z)
		var a2 := _auf_schirm(-1.65, z2)
		var b2 := _auf_schirm(1.65, z2)
		var streifen := int(floor((z + strecke) / 2.5)) % 2 == 0
		draw_rect(Rect2(0, a1.y, size.x, a2.y - a1.y + 1), hell if streifen else dunkel)
		draw_colored_polygon(PackedVector2Array([a1, b1, b2, a2]), weg if streifen else weg2)
		# Rand des Weges
		var r1 := _auf_schirm(-1.75, z)
		var r2 := _auf_schirm(-1.75, z2)
		draw_colored_polygon(PackedVector2Array([r1, a1, a2, r2]), weg2.darkened(0.25))
		r1 = _auf_schirm(1.75, z)
		r2 = _auf_schirm(1.75, z2)
		draw_colored_polygon(PackedVector2Array([b1, r1, r2, b2]), weg2.darkened(0.25))
		z = z2
	# Gestrichelte Spurlinien
	for x in [-0.5, 0.5]:
		var zz := WEIT - fmod(strecke, 4.0)
		while zz > 0.0:
			var p1 := _auf_schirm(x, zz)
			var p2 := _auf_schirm(x, max(zz - 1.6, -1.0))
			draw_line(p1, p2, Color(1, 1, 1, 0.35), max(1.0, 4.0 * _p(zz)))
			zz -= 4.0


func _zeichne_objekt(o: Dictionary, karte: Dictionary) -> void:
	var pos := _auf_schirm(o["x"], o["z"])
	var p := _p(o["z"])
	var s := _skala() * p
	match o["typ"]:
		"deko":
			Landschaft.zeichne_baum(self, gebiet, karte, o["id"], pos - Vector2(0, 14 * s * o["g"]), s * o["g"] * 1.3, zeit)
		"hindernis":
			_zeichne_hindernis(o["form"], pos, s)
		"tier", "weg":
			var lauf: float = o.get("lauf", zeit)
			var hops := absf(sin(lauf * 10.0)) * 6.0 * s
			draw_circle(pos, 20 * s, Color(0, 0, 0, 0.2))
			# Zielring: Hier kann man das Lasso werfen
			if o["typ"] == "tier" and phase == "luft" and absf(o["x"] - spur) < 0.55 and o["z"] < 6.0:
				var nah: bool = o["z"] < 1.8 and o["z"] > -0.6
				var farbe := Color(0.3, 1.0, 0.3, 0.9) if nah else Color(1, 1, 1, 0.6)
				draw_arc(pos, 34 * s, 0, TAU, 28, farbe, 4.0)
			TierDaten.zeichne_tier(self, o["art"], pos - Vector2(0, hops), s * 1.6, o["typ"] == "weg" and o["seite"] < 0, false)
			if o["typ"] == "tier" and o["z"] < 25.0:
				# Seltenheit als farbiger Punkt über dem Tier
				var st := TierDaten.seltenheit_von(o["art"])
				if st > 0:
					draw_circle(pos - Vector2(0, 70 * s), 6 * s + 2, TierDaten.SELTENHEIT_FARBEN[st])


func _zeichne_hindernis(form: String, f: Vector2, s: float) -> void:
	draw_circle(f + Vector2(0, 2 * s), 34 * s, Color(0, 0, 0, 0.2))
	match form:
		"fels":
			var punkte := PackedVector2Array([f + Vector2(-36, 0) * s, f + Vector2(-30, -30) * s, f + Vector2(-6, -46) * s,
				f + Vector2(24, -38) * s, f + Vector2(38, -8) * s, f + Vector2(36, 0) * s])
			draw_colored_polygon(punkte, Color(0.55, 0.55, 0.58))
			draw_colored_polygon(PackedVector2Array([f + Vector2(-30, -30) * s, f + Vector2(-6, -46) * s, f + Vector2(24, -38) * s, f + Vector2(0, -26) * s]), Color(0.7, 0.7, 0.72))
		"heu":
			draw_rect(Rect2(f + Vector2(-38, -40) * s, Vector2(76, 40) * s), Color(0.92, 0.76, 0.3))
			draw_rect(Rect2(f + Vector2(-38, -40) * s, Vector2(76, 8) * s), Color(0.98, 0.86, 0.45))
			for i in 4:
				draw_line(f + Vector2(-28 + i * 18, -38) * s, f + Vector2(-24 + i * 18, -2) * s, Color(0.75, 0.58, 0.2), max(1.0, 2 * s))
		"zaun":
			for i in 3:
				draw_rect(Rect2(f + Vector2(-38 + i * 34, -44) * s, Vector2(8, 44) * s), Color(0.6, 0.38, 0.2))
			draw_rect(Rect2(f + Vector2(-42, -36) * s, Vector2(84, 8) * s), Color(0.7, 0.45, 0.24))
			draw_rect(Rect2(f + Vector2(-42, -18) * s, Vector2(84, 8) * s), Color(0.7, 0.45, 0.24))
		"termiten":
			draw_colored_polygon(PackedVector2Array([f + Vector2(-30, 0) * s, f + Vector2(-12, -70) * s, f + Vector2(0, -80) * s,
				f + Vector2(12, -62) * s, f + Vector2(30, 0) * s]), Color(0.72, 0.48, 0.3))
			draw_circle(f + Vector2(-4, -40) * s, 4 * s, Color(0.45, 0.28, 0.15))
		"eis":
			draw_rect(Rect2(f + Vector2(-34, -54) * s, Vector2(68, 54) * s), Color(0.7, 0.88, 1.0))
			draw_rect(Rect2(f + Vector2(-34, -54) * s, Vector2(68, 12) * s), Color(0.9, 0.97, 1.0))
			draw_line(f + Vector2(-20, -44) * s, f + Vector2(-8, -20) * s, Color(1, 1, 1, 0.8), max(1.0, 3 * s))
		"schnee":
			draw_circle(f + Vector2(-16, -14) * s, 22 * s, Color(0.95, 0.97, 1.0))
			draw_circle(f + Vector2(14, -16) * s, 24 * s, Color(1, 1, 1))
			draw_circle(f + Vector2(0, -30) * s, 18 * s, Color(1, 1, 1))
		"stamm":
			draw_rect(Rect2(f + Vector2(-44, -26) * s, Vector2(88, 26) * s), Color(0.5, 0.32, 0.16))
			draw_circle(f + Vector2(44, -13) * s, 13 * s, Color(0.85, 0.68, 0.42))
			draw_arc(f + Vector2(44, -13) * s, 6 * s, 0, TAU, 12, Color(0.6, 0.42, 0.22), max(1.0, 2 * s))
		_:
			draw_circle(f + Vector2(-16, -18) * s, 22 * s, Color(0.2, 0.5, 0.2))
			draw_circle(f + Vector2(16, -18) * s, 22 * s, Color(0.2, 0.5, 0.2))
			draw_circle(f + Vector2(0, -32) * s, 24 * s, Color(0.28, 0.6, 0.25))


func _zeichne_reiter() -> void:
	var s := _skala()
	var boden := _auf_schirm(spur, 0.0)
	if phase == "ende":
		return
	var hops := absf(sin(zeit * 11.0)) * 8.0 * s if phase == "reiten" else 0.0
	var wackeln := 0.0
	if not bock.is_empty():
		wackeln = sin(zeit * 30.0) * 0.18 # das Tier bockt
	if phase != "luft" and phase != "fallen":
		# Reittier
		draw_circle(boden, 24 * s, Color(0, 0, 0, 0.25))
		var m := Transform2D(wackeln, Vector2.ONE, 0.0, Vector2.ZERO)
		m.origin = boden - m.basis_xform(boden) + Vector2(0, -hops)
		draw_set_transform_matrix(m)
		TierDaten.zeichne_tier(self, tier["art"], boden, s * 1.6, false, false)
		var hoehe: float = TierDaten.groesse_von(tier["art"]) * s * 1.6 * 30.0
		_zeichne_ranger(boden - Vector2(0, hoehe * 0.8 - 4 * s), s * 0.9, false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	elif phase == "luft":
		var t := luft / LUFT_ZEIT
		var hoch := sin(t * PI) * size.y * 0.16
		draw_circle(boden, 16 * s * (1.0 - t * 0.3), Color(0, 0, 0, 0.2))
		_zeichne_ranger(boden - Vector2(0, 40 * s + hoch), s * 1.0, true)
	else:
		# Hingefallen: der Ranger kullert
		var t: float = min(1.0, fallen / 0.6)
		draw_circle(boden, 16 * s, Color(0, 0, 0, 0.2))
		var m := Transform2D(t * 1.6, Vector2.ONE, 0.0, Vector2.ZERO)
		var mitte := boden - Vector2(0, 20 * s)
		m.origin = mitte - m.basis_xform(mitte)
		draw_set_transform_matrix(m)
		_zeichne_ranger(mitte, s, false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	# Schutz-Schimmer, solange man unverwundbar ist
	if unverwundbar > 0.0 and phase == "reiten":
		var a: float = clampf(unverwundbar / 0.4, 0.0, 1.0) * (0.55 + 0.25 * sin(zeit * 18.0))
		draw_arc(boden - Vector2(0, 40 * s), 62 * s, 0, TAU, 40, Color(1.0, 0.9, 0.4, a), max(3.0, 5 * s))
		draw_arc(boden - Vector2(0, 40 * s), 70 * s, 0, TAU, 40, Color(1.0, 1.0, 0.8, a * 0.4), max(2.0, 3 * s))
	# Lasso
	if not lasso.is_empty():
		var von := boden - Vector2(0, 60 * s + sin(luft / LUFT_ZEIT * PI) * size.y * 0.16)
		var nach: Vector2
		if lasso["treffer"]:
			nach = boden - Vector2(0, 20 * s)
		else:
			nach = boden + Vector2(40 * s, -6 * s)
		var t: float = clamp(lasso["t"] / 0.2, 0.0, 1.0)
		var ende := von.lerp(nach, t)
		draw_line(von, ende, Color(0.85, 0.7, 0.4), max(2.0, 3 * s))
		draw_arc(ende, 14 * s, 0, TAU, 18, Color(0.85, 0.7, 0.4), max(2.0, 3 * s))


## Der Ranger von hinten: Hut, Hemd und Lasso.
func _zeichne_ranger(p: Vector2, s: float, arme_hoch: bool) -> void:
	var hemd := Color(0.3, 0.5, 0.25)
	var haut := Color(0.95, 0.78, 0.6)
	# Beine
	draw_line(p + Vector2(-6, 0) * s, p + Vector2(-14, 14) * s, Color(0.35, 0.28, 0.2), 6 * s)
	draw_line(p + Vector2(6, 0) * s, p + Vector2(14, 14) * s, Color(0.35, 0.28, 0.2), 6 * s)
	draw_circle(p + Vector2(-14, 15) * s, 4 * s, Color(0.3, 0.18, 0.1))
	draw_circle(p + Vector2(14, 15) * s, 4 * s, Color(0.3, 0.18, 0.1))
	# Körper
	draw_rect(Rect2(p + Vector2(-11, -26) * s, Vector2(22, 27) * s), hemd)
	draw_circle(p + Vector2(0, -24) * s, 11 * s, hemd)
	draw_rect(Rect2(p + Vector2(-11, -6) * s, Vector2(22, 4) * s), Color(0.45, 0.3, 0.15))
	# Arme
	var arm_l := p + Vector2(-20, -10) * s
	var arm_r := p + Vector2(20, -10) * s
	if arme_hoch:
		arm_l = p + Vector2(-22, -46) * s
		arm_r = p + Vector2(18, -50) * s
	draw_line(p + Vector2(-9, -22) * s, arm_l, hemd.darkened(0.1), 6 * s)
	draw_line(p + Vector2(9, -22) * s, arm_r, hemd.darkened(0.1), 6 * s)
	draw_circle(arm_l, 3.5 * s, haut)
	draw_circle(arm_r, 3.5 * s, haut)
	# Kopf von hinten und Cowboyhut
	draw_circle(p + Vector2(0, -38) * s, 9 * s, Color(0.45, 0.3, 0.18))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -44) * s, p + Vector2(20, -44) * s, p + Vector2(16, -40) * s, p + Vector2(-16, -40) * s]), Color(0.6, 0.4, 0.2))
	draw_rect(Rect2(p + Vector2(-10, -56) * s, Vector2(20, 13) * s), Color(0.6, 0.4, 0.2))
	draw_rect(Rect2(p + Vector2(-10, -47) * s, Vector2(20, 3) * s), Color(0.35, 0.2, 0.1))
	# Lasso: kreist über dem Kopf, wenn man springt
	if arme_hoch:
		var mitte := arm_r + Vector2(0, -14) * s
		draw_arc(mitte, 18 * s, 0, TAU, 20, Color(0.85, 0.7, 0.4), 3 * s)
		draw_line(arm_r, mitte + Vector2(cos(zeit * 14.0), sin(zeit * 14.0) * 0.4) * 18 * s, Color(0.85, 0.7, 0.4), 2.5 * s)
	else:
		draw_arc(p + Vector2(15, -4) * s, 7 * s, 0, TAU, 12, Color(0.85, 0.7, 0.4), 2.5 * s)


func _zeichne_anzeigen() -> void:
	var oben := 20.0
	var text := "%d m" % roundi(strecke)
	_text(Vector2(0, oben + 30), text, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var info := "Gefangen: %d" % gefangen.size()
	if netz and not netz_benutzt:
		info += "   ·   Netz bereit"
	if koeder_stufe >= 0:
		info += "   ·   Köder: %s" % TierDaten.SELTENHEIT_NAMEN[koeder_stufe]
	_text(Vector2(0, oben + 64), info, 20, Color(1, 0.9, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# Fang-Fortschritt beim wilden Tier
	if phase == "reiten" and tier["wild"]:
		var m := Vector2(size.x / 2.0, oben + 140)
		var anteil: float = tier["zeit"] / FANG_ZEIT
		draw_circle(m, 44, Color(0, 0, 0, 0.45))
		draw_arc(m, 38, -PI / 2, -PI / 2 + TAU * anteil, 40, Color(0.4, 1.0, 0.4), 9)
		_text(m + Vector2(-60, 10), "%d" % ceili(FANG_ZEIT - tier["zeit"]), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 120)
		var st := TierDaten.seltenheit_von(tier["art"])
		_text(Vector2(0, oben + 210), "%s  (%s)" % [TierDaten.name_von(tier["art"]), TierDaten.SELTENHEIT_NAMEN[st]], 24, TierDaten.SELTENHEIT_FARBEN[st], HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# Bocken: großer Pfeil, in diese Richtung wischen
	if not bock.is_empty():
		var m := Vector2(size.x / 2.0, size.y * 0.5)
		var r: int = bock["richtung"]
		var puls := 1.0 + 0.1 * sin(zeit * 20.0)
		var pfeil := PackedVector2Array([m + Vector2(-70 * r, -22) * puls, m + Vector2(10 * r, -22) * puls, m + Vector2(10 * r, -52) * puls,
			m + Vector2(80 * r, 0) * puls, m + Vector2(10 * r, 52) * puls, m + Vector2(10 * r, 22) * puls, m + Vector2(-70 * r, 22) * puls])
		draw_colored_polygon(pfeil, Color(1.0, 0.35, 0.2, 0.9))
		draw_polyline(pfeil + PackedVector2Array([pfeil[0]]), Color.WHITE, 4)
		_text(Vector2(0, m.y - 70), "Es bockt! Wische in Pfeilrichtung!", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		var anteil: float = bock["rest"] / bock["dauer"]
		draw_rect(Rect2(m + Vector2(-100, 70), Vector2(200, 12)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(m + Vector2(-100, 70), Vector2(200 * anteil, 12)), Color(1.0, 0.8, 0.2).lerp(Color(1.0, 0.25, 0.2), 1.0 - anteil))
	# Hilfe am Anfang
	if phase == "luft" and lasso.is_empty():
		_text(Vector2(0, size.y * 0.42), "Tippe, wenn du über einem Tier bist!", 26, Color(0.7, 1.0, 0.6), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if banner != "":
		var zeilen := banner.split("\n")
		var y := size.y * 0.3
		var hoehe := zeilen.size() * 40.0 + 24.0
		draw_rect(Rect2(20, y - 40, size.x - 40, hoehe), Color(0.08, 0.14, 0.1, 0.8))
		for i in zeilen.size():
			_text(Vector2(30, y + i * 40), zeilen[i], 28, Color(1.0, 0.9, 0.5), HORIZONTAL_ALIGNMENT_CENTER, size.x - 60)
	if phase == "ende":
		_zeichne_ergebnis()


func _zeichne_ergebnis() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var y := size.y * 0.2
	_text(Vector2(0, y), "Ritt vorbei!", 48, Color(1.0, 0.85, 0.3), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_text(Vector2(0, y + 50), _abgeworfen_grund, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_text(Vector2(0, y + 100), "Strecke: %d m   ·   Gefangen: %d" % [roundi(strecke), gefangen.size()], 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var n := gefangen.size()
	if n == 0:
		var nochmal := "Die tägliche Expedition kannst du heute nochmal versuchen." if taeglich else "Diesmal kein Tier. Versuch es gleich nochmal!"
		_text(Vector2(0, y + 200), nochmal, 24, Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	var spalten: int = min(n, 4)
	var breite: float = min(150.0, (size.x - 40) / spalten)
	for i in n:
		var zeile := i / spalten
		var spalte := i % spalten
		var anzahl_hier: int = min(spalten, n - zeile * spalten)
		var x := size.x / 2.0 + (spalte - (anzahl_hier - 1) / 2.0) * breite
		var p := Vector2(x, y + 230 + zeile * 150)
		draw_circle(p - Vector2(0, 20), 56, Color(1, 1, 1, 0.15))
		var art: String = gefangen[i]
		TierDaten.zeichne_tier(self, art, p, 1.6 / TierDaten.groesse_von(art), false)
		_text(p + Vector2(-breite / 2, 52), TierDaten.name_von(art).replace(" (schimmernd)", "*"), 18, TierDaten.SELTENHEIT_FARBEN[TierDaten.seltenheit_von(art)], HORIZONTAL_ALIGNMENT_CENTER, breite)


func _text(p: Vector2, text: String, groesse: int, farbe: Color, ausrichtung := HORIZONTAL_ALIGNMENT_LEFT, breite := -1.0) -> void:
	draw_string_outline(_schrift, p, text, ausrichtung, breite, groesse, max(4, groesse / 5), Color(0, 0, 0, 0.75))
	draw_string(_schrift, p, text, ausrichtung, breite, groesse, farbe)
