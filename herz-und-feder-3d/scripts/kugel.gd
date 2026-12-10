class_name Kugel extends Control
# Lebens- und Kraftkugel wie in der 2D-Fassung: eine Glaskugel, in der die Flüssigkeit mit dem Wert steigt und fällt.
# Seit 4.3 sitzt sie in einer getriebenen Goldfassung (ui/zier/kugel_fassung.webp: Lotos oben, Federn der Maat zu den
# Seiten, Skarabäus unten), die etwas über den Platz der Kugel hinausragt. Wenig Leben: das Glas pulsiert langsam.
# Seit 4.7 hat das Glas Tiefe: Die Flüssigkeit dunkelt zum Rand und nach unten ab, ihre Oberfläche ist eine helle
# Ellipse, unten rechts liegt ein zweiter Widerschein in ihrer Farbe, und leeres Glas ist nachtblau statt grau.
# Gerechnet wie bisher in einem kleinen Shader ohne Textur. Liegt ui/zier/gemalt/kugel_glanz.webp vor (Spiegelungen
# auf schwarzem Grund), legt sie sich additiv über das Glas; ohne die Datei bleibt es beim gerechneten Glanz.
# Maus darüber (oder antippen): statt der Zahl steht „372 / 448“.

const CODE := "
shader_type canvas_item;
uniform float fill = 1.0;
uniform vec4 col : source_color = vec4(0.7, 0.15, 0.12, 1.0);
uniform vec4 glut : source_color = vec4(1.0, 0.42, 0.24, 1.0);
uniform float off = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float z = sqrt(max(0.0, 1.0 - r * r));
	float level = 1.0 - fill * 2.0;
	float halb = step(0.01, fill) * step(fill, 0.99);
	float wave = (sin(p.x * 7.0 + TIME * 2.2 + off) * 0.035 + sin(p.x * 13.0 - TIME * 3.1 + off) * 0.015) * halb;
	float inside = smoothstep(level + wave - 0.02, level + wave + 0.02, p.y);
	vec3 glass = vec3(0.027, 0.031, 0.059);
	float swirl = sin(p.x * 5.0 + p.y * 4.0 + TIME * 0.9 + off) * 0.5 + 0.5;
	float tiefe = clamp((p.y - level) / max(0.3, 1.0 - level), 0.0, 1.0);
	vec3 liq = mix(col.rgb, glut.rgb, 0.34 * swirl * z * z) * (0.84 + 0.28 * swirl);
	liq *= mix(0.18, 1.0, z * z) * mix(1.15, 0.6, tiefe);
	vec3 c = mix(glass, liq, inside);
	float breit = sqrt(max(0.0, 1.0 - level * level));
	vec2 e = vec2(p.x / max(breit, 0.05), (p.y - level - wave) / max(0.13 * breit, 0.01));
	c = mix(c, glut.rgb * 0.85 + vec3(0.1), (1.0 - smoothstep(0.7, 1.0, dot(e, e))) * 0.6 * halb);
	c *= 0.55 + 0.6 * z;
	vec3 n = normalize(vec3(p.x, p.y, z));
	float spec = pow(max(0.0, dot(n, normalize(vec3(-0.45, -0.6, 0.65)))), 22.0);
	c += vec3(1.0, 0.97, 0.9) * spec * 0.6;
	float wider = pow(max(0.0, dot(n, normalize(vec3(0.52, 0.64, 0.4)))), 9.0);
	c += mix(col.rgb, glut.rgb, 0.55) * wider * 0.42;
	c += col.rgb * 0.1 * pow(1.0 - z, 3.0);
	COLOR = vec4(c, smoothstep(1.0, 0.96, r));
}
"

static var shader: Shader

var value := 1.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		if mat and value != _fill_gesetzt:   # die Leiste setzt jedes Bild; unverändert muss nichts an die Grafik (4.6.2)
			_fill_gesetzt = value
			mat.set_shader_parameter("fill", value)
var _fill_gesetzt := -1.0
var text := "":
	set(v):
		if v != text:
			text = v
			queue_top()
var voll := ""              # „372 / 448“: steht unter der Maus oder nach dem Antippen statt der Zahl
var caption := ""
var font: Font
var mat: ShaderMaterial
var glass: ColorRect
var glanz: TextureRect      # gemalte Spiegelungen, additiv (nur wenn die Datei da ist)
var top: Control
var fassung: Texture2D
var skal := 1.0:            # Verkleinerung der Leiste: die kleine Schrift bleibt über der Untergrenze
	set(v):
		if v != skal:
			skal = v
			queue_top()
var ueber := false
var tipp := false
var puls := false:          # wenig Leben: das Glas atmet hell und dunkel
	set(v):
		if v != puls:
			puls = v
			set_process(v)
			if not v and glass:
				glass.modulate = Color.WHITE
var _t := 0.0

# Godot schaltet _process beim Eintritt in den Baum von selbst ein; ohne diese Zeile lief der Herzschlag auch bei
# vollem Leben (seit 4.3, Gegenprüfung 4.7 T4)
func _ready() -> void:
	set_process(puls)

func _process(d: float) -> void:
	_t += d
	if fmod(_t, TAU / 5.0) < d: Sfx.spiele(self, "herzschlag")   # ein Herzschlag je Atemzug des Glases
	var k := 0.5 + 0.5 * sin(_t * 5.0)
	glass.modulate = Color(1.0 + 0.45 * k, 1.0 + 0.1 * k, 1.0 + 0.1 * k)

# col: Farbe der Flüssigkeit; glut_farbe: ihr heller Kern (ohne Angabe eine aufgehellte Fassung der Farbe)
func setup(col: Color, cap: String, f: Font, px: float, glut_farbe := Color(0, 0, 0, 0)) -> void:
	caption = cap
	font = f
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func():
		ueber = true
		queue_top())
	mouse_exited.connect(func():
		ueber = false
		queue_top())
	gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch and ev.pressed:
			tipp = true
			queue_top()
			get_tree().create_timer(3.0).timeout.connect(func():
				tipp = false
				queue_top()))
	fassung = Zier.tex("kugel_fassung")
	set_process(false)
	if shader == null:
		shader = Shader.new()
		shader.code = CODE
	mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("col", col)
	mat.set_shader_parameter("glut", glut_farbe if glut_farbe.a > 0.0 else col.lerp(Color(1, 1, 1), 0.38))
	mat.set_shader_parameter("off", col.r * 7.0)
	glass = ColorRect.new()
	glass.material = mat
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glass)
	var gt := Zier.tex("kugel_glanz")
	if gt:
		glanz = TextureRect.new()
		glanz.texture = gt
		glanz.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glanz.stretch_mode = TextureRect.STRETCH_SCALE
		var gm := CanvasItemMaterial.new()
		gm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glanz.material = gm
		glanz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glanz)
	# Ring und Zahl liegen über der Kugel
	top = Control.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(_draw_top)
	add_child(top)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	var m := 7.0
	glass.position = Vector2(m, m)
	glass.size = size - Vector2(m, m) * 2.0
	if glanz:
		glanz.position = glass.position
		glanz.size = glass.size
	top.size = size
	top.queue_redraw()

func queue_top() -> void:
	if top:
		top.queue_redraw()

# Größe der Zahl in der Mitte und der kleinen Zeile „372 / 448“ (für den Spieltest: nichts unter der Untergrenze)
func zahl_gr() -> int:
	return maxi(int(size.y * 0.2), Zier.gr(17, skal))

func voll_gr() -> int:
	return Zier.gr(17, skal)

func _draw_top() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 4.0
	if fassung:
		# die Fassung so groß, dass ihr innerer Rand am Glas liegt: bei der erzeugten 99 von 144 Pixeln des Halbmessers,
		# bei der gemalten (ui/zier/gemalt, 4.7) 0,625 des Halbmessers (gemessen von tools/ui/gemalt_einbau.py)
		var loch := 0.6249 if Zier.gemalt("kugel_fassung") else 99.0 / 144.0
		var halb := (r - 2.0) / loch
		top.draw_texture_rect(fassung, Rect2(c - Vector2(halb, halb), Vector2(halb, halb) * 2.0), false)
	else:
		_ring_alt(c, r)
	if font:
		var ganz: bool = (ueber or tipp) and voll != ""
		var t := voll if ganz else text
		var fs := voll_gr() if ganz else zahl_gr()
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := c + Vector2(-w / 2.0, fs * 0.36)
		top.draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.85))
		top.draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("f3ead2"))

# der frühere Ring aus Bronze und Gold, falls die Fassung fehlt
func _ring_alt(c: Vector2, r: float) -> void:
	top.draw_arc(c, r, 0.0, TAU, 64, Color("1c1712"), 8.0, true)
	top.draw_arc(c, r + 2.5, 0.0, TAU, 64, Color("7a5a26"), 2.0, true)
	top.draw_arc(c, r - 3.0, 0.0, TAU, 64, Color("c9a04a"), 1.5, true)
	top.draw_arc(c, r, PI * 1.1, PI * 1.55, 20, Color(1.0, 0.9, 0.6, 0.35), 3.0, true)
	# vier Nieten
	for i in 4:
		var a := PI / 4 + i * PI / 2
		top.draw_circle(c + Vector2(cos(a), sin(a)) * r, 3.2, Color("c9a04a"))
		top.draw_circle(c + Vector2(cos(a), sin(a)) * r, 1.6, Color("3a2c14"))

func set_text(v: String) -> void:
	if v != text:
		text = v
		queue_top()

func set_voll(v: String) -> void:
	if v != voll:
		voll = v
		if ueber or tipp:
			queue_top()
