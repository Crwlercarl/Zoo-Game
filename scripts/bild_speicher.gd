class_name BildSpeicher
extends Node
## Malt Dinge, die immer gleich aussehen (Bäume, Hecken, Zaunstücke, Teile der Gäste),
## einmal in ein Bild. Danach wird nur noch das fertige Bild gezeichnet: Das sind viel weniger
## Malbefehle pro Bild, und das Spiel läuft flüssiger.

static var ich: BildSpeicher

var _fertig := {} # name -> [Textur, Versatz zum Fußpunkt, Skala]
var _wartet := {} # name -> [Größe in Pixeln, Fußpunkt im Bild, Skala, Maler, zuschneiden, Umriss]
var _arbeit: Array = [] # [[name, Viewport, Fußpunkt, Skala, zuschneiden], ...]
var _frames := 0
var _material: ShaderMaterial

const PRO_RUNDE := 16 # so viele Bilder werden gleichzeitig gemalt


func _ready() -> void:
	ich = self


## Das fertige Bild [Textur, Versatz, Skala] oder [] (dann wird es bald im Hintergrund gemalt).
## "maler" bekommt ein CanvasItem und malt um den Punkt (0, 0) herum in normaler Größe.
static func hole(name: String, groesse: Vector2i, fuss: Vector2, skala: float, maler: Callable,
		zuschneiden := true, umriss := false) -> Array:
	if ich == null:
		return []
	var t: Array = ich._fertig.get(name, [])
	if t.is_empty() and not ich._wartet.has(name) and not ich._in_arbeit(name):
		ich._wartet[name] = [groesse, fuss, skala, maler, zuschneiden, umriss]
	return t


## Zeichnet ein fertiges Bild mit dem Fußpunkt bei "pos".
## "scher" neigt das Bild (oben weiter zur Seite als unten), z.B. damit sich Bäume im Wind wiegen.
static func zeichne(ziel: CanvasItem, t: Array, pos: Vector2, skala := 1.0, spiegeln := false,
		scher := 0.0, farbe := Color.WHITE, basis := Transform2D.IDENTITY) -> void:
	var k: float = skala / t[2]
	var m := Transform2D(Vector2(-k if spiegeln else k, 0.0), Vector2(scher * k, k), pos)
	ziel.draw_set_transform_matrix(basis * m)
	ziel.draw_texture(t[0], t[1], farbe)
	ziel.draw_set_transform_matrix(basis)


func _in_arbeit(name: String) -> bool:
	for a in _arbeit:
		if a[0] == name:
			return true
	return false


func _process(_delta: float) -> void:
	if not _arbeit.is_empty():
		_frames -= 1
		if _frames <= 0:
			_abholen()
		return
	if _wartet.is_empty():
		return
	for name in _wartet.keys().slice(0, PRO_RUNDE):
		var w: Array = _wartet[name]
		_wartet.erase(name)
		var vp := SubViewport.new()
		vp.size = w[0]
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var maler := Node2D.new()
		maler.position = w[1]
		maler.scale = Vector2(w[2], w[2])
		var f: Callable = w[3]
		maler.draw.connect(func(): f.call(maler))
		vp.add_child(maler)
		add_child(vp)
		var roh: SubViewport = null
		if w[5]:
			# Zweiter Durchgang: dunkler Umriss und Licht, passend zu den Tieren
			roh = vp
			roh.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			vp = SubViewport.new()
			vp.size = w[0]
			vp.transparent_bg = true
			vp.disable_3d = true
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var rect := TextureRect.new()
			rect.texture = roh.get_texture()
			rect.size = Vector2(w[0])
			rect.material = _umriss_material()
			vp.add_child(rect)
			add_child(vp)
		_arbeit.append([name, vp, w[1], w[2], w[4], roh])
	_frames = 4


func _umriss_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = UMRISS
	return _material


const UMRISS := """
shader_type canvas_item;
uniform vec4 umriss : source_color = vec4(0.17, 0.11, 0.08, 1.0);

float voll(sampler2D t, vec2 uv) {
	return smoothstep(0.4, 0.7, texture(t, uv).a);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, UV);
	float innen = smoothstep(0.4, 0.7, c.a);
	float nah = 0.0;
	for (int i = 0; i < 16; i++) {
		float w = float(i) * 6.2831853 / 16.0;
		nah = max(nah, voll(TEXTURE, UV + vec2(cos(w), sin(w)) * px * 2.6));
	}
	float frei_oben = 1.0 - voll(TEXTURE, UV + vec2(-2.0, -4.0) * px);
	float frei_unten = 1.0 - voll(TEXTURE, UV + vec2(3.0, 5.0) * px);
	vec3 f = c.a > 0.0 ? c.rgb / max(c.a, 0.001) : vec3(0.0);
	f = mix(f, vec3(1.0, 1.0, 0.85), frei_oben * 0.25);
	f *= 1.0 - frei_unten * 0.2;
	// Durchsichtiges (der Schatten am Boden) bleibt, wie es ist
	vec4 rand = mix(vec4(0.0, 0.0, 0.0, c.a), umriss, nah);
	COLOR = mix(rand, vec4(f, 1.0), innen);
}
"""


func _abholen() -> void:
	for a in _arbeit:
		var vp: SubViewport = a[1]
		var bild: Image = vp.get_texture().get_image()
		if bild != null and not bild.is_empty():
			var r := Rect2i(Vector2i.ZERO, bild.get_size())
			if a[4]:
				# Nur den Teil behalten, auf dem wirklich etwas ist (spart Speicher)
				r = bild.get_used_rect().grow(2).intersection(r)
			if r.size.x > 0 and r.size.y > 0:
				var stueck := bild.get_region(r) if a[4] else bild
				stueck.fix_alpha_edges() # keine dunklen Ränder beim Verkleinern
				stueck.generate_mipmaps()
				_fertig[a[0]] = [ImageTexture.create_from_image(stueck), Vector2(r.position) - a[2], a[3]]
		vp.queue_free()
		if a[5] != null:
			a[5].queue_free()
	_arbeit = []
