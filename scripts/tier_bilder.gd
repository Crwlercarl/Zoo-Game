class_name TierBilder
extends Node
## Malt jedes Tier einmal groß in ein Bild und verschönert es dabei mit einem Shader:
## kräftiger Umriss, Licht von oben, Schattenkante. Dazu entstehen mehrere Posen:
## stehen, zwei Laufschritte (Beine schwingen), blinzeln und von hinten.
## Danach wird nur noch das fertige Bild gezeichnet (schöner und schneller).

const GROESSE := Vector2i(256, 256)
const FUSS := Vector2(128, 170) # hier liegt "pos" der Zeichnung im Bild
const SKALA := 2.6 # so viel größer als normal wird ins Bild gemalt
const POSEN := ["stehen", "lauf_a", "lauf_b", "zu", "hinten"]

static var ich: TierBilder

var _fertig := {} # "art|pose" -> [Texture2D, Versatz im großen Bild]
var _warteschlange: Array = []
var _arbeit: Array = [] # [art, bilder_bis_fertig, [[pose, viewport_a, viewport_b], ...]]
var _shader: Shader


func _ready() -> void:
	ich = self
	_shader = Shader.new()
	_shader.code = SHADER


## Das fertige Bild [Textur, Versatz] oder null (dann wird es im Hintergrund gemalt).
static func bild(art: String, pose: String) -> Array:
	if ich == null:
		return []
	var t: Array = ich._fertig.get(art + "|" + pose, [])
	if t.is_empty() and not ich._warteschlange.has(art) and (ich._arbeit.is_empty() or ich._arbeit[0] != art):
		ich._warteschlange.append(art)
	return t


## Zeichnet das Tier aus dem Bild. "pos" = Punkt der Zeichnung, "breite" < 1 = schmaler (von vorne/hinten).
## "basis" ist die Zeichen-Matrix, die gerade gilt. Gibt false zurück, wenn das Bild noch nicht fertig ist.
static func zeichne(ziel: CanvasItem, art: String, pose: String, pos: Vector2, skala: float, links: bool,
		breite := 1.0, basis := Transform2D.IDENTITY) -> bool:
	var t := bild(art, pose)
	if t.is_empty():
		return false
	var k := skala / SKALA
	var sx := (-k if links else k) * breite
	var m := Transform2D(0.0, Vector2(sx, k), 0.0, pos) * Transform2D(0.0, -FUSS)
	ziel.draw_set_transform_matrix(basis * m)
	ziel.draw_texture(t[0], t[1])
	ziel.draw_set_transform_matrix(basis)
	return true


func _process(_delta: float) -> void:
	if not _arbeit.is_empty():
		_arbeit[1] -= 1
		if _arbeit[1] <= 0:
			_abholen()
		return
	if _warteschlange.is_empty():
		return
	_starten(_warteschlange.pop_front())


func _starten(art: String) -> void:
	var teile: Array = []
	for pose in POSEN + (["rad"] if art == "pfau" else []):
		var a := SubViewport.new()
		a.size = GROESSE
		a.transparent_bg = true
		a.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		a.disable_3d = true
		var maler := Node2D.new()
		var p: String = pose
		maler.draw.connect(func():
			TierDaten.im_bild = true
			TierDaten.pose = p if p in ["zu", "hinten", "rad"] else ""
			TierDaten.zeichne_koerper(maler, art, FUSS, TierDaten.TIERE[art]["groesse"] * SKALA, false)
			TierDaten.pose = ""
			TierDaten.im_bild = false)
		a.add_child(maler)
		add_child(a)
		var b := SubViewport.new()
		b.size = GROESSE
		b.transparent_bg = true
		b.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		b.disable_3d = true
		var rect := TextureRect.new()
		rect.texture = a.get_texture()
		rect.size = Vector2(GROESSE)
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		var s: float = 14.0 * TierDaten.TIERE[art]["groesse"] * SKALA
		mat.set_shader_parameter("bein", {"lauf_a": 1.0, "lauf_b": -1.0}.get(pose, 0.0))
		mat.set_shader_parameter("bein_oben", (FUSS.y + s * 0.45) / GROESSE.y)
		mat.set_shader_parameter("fuss", (FUSS.y + s * 1.0) / GROESSE.y)
		mat.set_shader_parameter("mitte", FUSS.x / GROESSE.x)
		rect.material = mat
		b.add_child(rect)
		add_child(b)
		teile.append([pose, a, b])
	_arbeit = [art, 4, teile]


func _abholen() -> void:
	var art: String = _arbeit[0]
	for teil in _arbeit[2]:
		var bild_daten: Image = teil[2].get_texture().get_image()
		if bild_daten != null and not bild_daten.is_empty():
			# Nur den Teil behalten, auf dem wirklich etwas ist (spart Speicher)
			var r := bild_daten.get_used_rect().grow(2).intersection(Rect2i(Vector2i.ZERO, GROESSE))
			if r.size.x > 0 and r.size.y > 0:
				var stueck := bild_daten.get_region(r)
				stueck.generate_mipmaps()
				_fertig[art + "|" + teil[0]] = [ImageTexture.create_from_image(stueck), Vector2(r.position)]
		teil[1].queue_free()
		teil[2].queue_free()
	_arbeit = []


const SHADER := """
shader_type canvas_item;
uniform float bein = 0.0;
uniform float bein_oben = 0.8;
uniform float fuss = 0.95;
uniform float mitte = 0.5;
uniform vec4 umriss : source_color = vec4(0.17, 0.11, 0.08, 1.0);

// Beine schwingen: unten im Bild wird die vordere Hälfte nach vorne, die hintere nach hinten verschoben
vec4 probe(sampler2D t, vec2 uv) {
	if (uv.y > bein_oben) {
		float k = clamp((uv.y - bein_oben) / max(0.01, fuss - bein_oben), 0.0, 1.0);
		float seite = clamp((uv.x - mitte) / 0.07, -1.0, 1.0);
		uv.x -= bein * seite * k * 0.03;
		uv.y += k * 0.006 * max(0.0, seite * bein);
	}
	return texture(t, uv);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 c = probe(TEXTURE, UV);
	float innen = smoothstep(0.35, 0.65, c.a);
	// Kräftiger dunkler Umriss rund um das ganze Tier
	float nah = 0.0;
	for (int i = 0; i < 16; i++) {
		float w = float(i) * 6.2831853 / 16.0;
		nah = max(nah, smoothstep(0.35, 0.65, probe(TEXTURE, UV + vec2(cos(w), sin(w)) * px * 3.2).a));
	}
	// Licht von oben links, Schatten unten rechts
	float frei_oben = 1.0 - smoothstep(0.35, 0.65, probe(TEXTURE, UV + vec2(-2.0, -3.0) * px).a);
	float frei_unten = 1.0 - smoothstep(0.35, 0.65, probe(TEXTURE, UV + vec2(2.5, 4.5) * px).a);
	vec3 f = c.a > 0.0 ? c.rgb / max(c.a, 0.001) : vec3(0.0);
	f *= mix(1.1, 0.85, smoothstep(0.15, 0.95, UV.y));
	f = mix(f, vec3(1.0), frei_oben * innen * 0.28);
	f *= 1.0 - frei_unten * innen * 0.22;
	vec4 rand = vec4(umriss.rgb * nah, nah);
	vec4 tier = vec4(f, 1.0);
	COLOR = mix(rand, tier, innen);
}
"""
