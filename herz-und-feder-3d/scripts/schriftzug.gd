class_name Schriftzug extends Control
# Großer Schriftzug ohne Kasten (4.3.5, Befunde A2 und A5): ein Wort in Gold steht kurz im Licht über der Bildmitte,
# darunter höchstens zwei kleine Zeilen, und vergeht. Für den Aufstieg („Stufe 5“) und die Feuerschalen („Das Licht
# des Re“). Hinter der Schrift ein weicher Lichthof und Strahlen, die sich langsam drehen; kein Fenster, nichts hält an.
# Mehrere stehen nacheinander an (hud.schriftzug). Am Ende kann ein Funke zu einer Stelle der Oberfläche fliegen
# (zum Beispiel zum Siegel des Erfahrungsbalkens): Dort geht es weiter.

signal fertig

var farbe := Color("f6dc9a")
var licht := Color(1.0, 0.8, 0.4)
var dauer := 2.2
var ziel_funke := Vector2.INF   # wohin der Funke am Ende fliegt (Bildschirmpunkt), INF: keiner
var t := 0.0
var staerke := 0.0              # Lichthof 0 bis 1
var titel: Label
var zeilen: VBoxContainer
var hof: TextureRect
static var _hof_tex: GradientTexture2D

static func hof_tex() -> GradientTexture2D:
	if _hof_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.55))
		g.set_color(1, Color(1, 1, 1, 0.0))
		g.add_point(0.35, Color(1, 1, 1, 0.22))
		_hof_tex = GradientTexture2D.new()
		_hof_tex.gradient = g
		_hof_tex.fill = GradientTexture2D.FILL_RADIAL
		_hof_tex.fill_from = Vector2(0.5, 0.5)
		_hof_tex.fill_to = Vector2(1.0, 0.5)
		_hof_tex.width = 128
		_hof_tex.height = 128
	return _hof_tex

# hud: die Oberfläche (Schriften), stempel: kleine Zeile darüber, text: das große Wort, unter: kleine Zeilen darunter
func bauen(hud: Node, stempel: String, text: String, unter: Array) -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	position = Vector2(-400, 150)
	custom_minimum_size = Vector2(800, 0)
	size = Vector2(800, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hof = TextureRect.new()
	hof.texture = hof_tex()
	hof.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hof.size = Vector2(620, 230)
	hof.position = Vector2(90, -40)
	hof.modulate = Color(licht, 0.0)
	hof.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hof)
	var v := VBoxContainer.new()
	v.size = Vector2(800, 0)
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	if stempel != "":
		var s: Label = hud._label(stempel, 15, Color(licht.lerp(Color.WHITE, 0.45), 1.0))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_theme_constant_override("outline_size", 5)
		s.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.0, 0.85))
		v.add_child(s)
	titel = Label.new()
	titel.text = text
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titel.add_theme_font_override("font", hud.f_fett)
	titel.add_theme_font_size_override("font_size", 58)
	titel.add_theme_color_override("font_color", farbe)
	titel.add_theme_constant_override("outline_size", 12)
	titel.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.0, 0.9))
	titel.add_theme_color_override("font_shadow_color", Color(licht, 0.55))
	titel.add_theme_constant_override("shadow_offset_x", 0)
	titel.add_theme_constant_override("shadow_offset_y", 0)
	titel.add_theme_constant_override("shadow_outline_size", 22)
	titel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(titel)
	var zl := Zier.leiste(320.0, "sonne", 16.0)
	zl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(zl)
	zeilen = VBoxContainer.new()
	zeilen.add_theme_constant_override("separation", 1)
	zeilen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(zeilen)
	for z in unter:
		var l: Label = hud._label(str(z), 16, Color("ece3cb"))
		l.add_theme_font_override("font", hud.f_text)
		l.add_theme_font_size_override("font_size", 19)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.0, 0.92))
		zeilen.add_child(l)
	modulate.a = 0.0

func starten() -> void:
	pivot_offset = Vector2(400, 60)
	scale = Vector2(1.12, 1.12)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "staerke", 1.0, 0.35)
	tw.tween_interval(dauer)
	if ziel_funke != Vector2.INF:
		tw.tween_callback(_funke)
	tw.tween_property(self, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(self, "position:y", position.y - 18.0, 0.7)
	tw.tween_callback(func():
		fertig.emit()
		queue_free())

func _process(delta: float) -> void:
	t += delta
	if hof:
		hof.modulate = Color(licht, staerke * (0.75 + 0.25 * sin(t * 2.4)))
	queue_redraw()

# Strahlen hinter der Schrift: schmale Keile, die sich langsam drehen
func _draw() -> void:
	if staerke <= 0.0:
		return
	var m := Vector2(400, 66)
	for i in 14:
		var a := t * 0.25 + TAU * float(i) / 14.0
		var laenge := 150.0 + 40.0 * sin(t * 1.7 + i * 1.3)
		var b := 0.045
		var p := PackedVector2Array([m, m + Vector2(cos(a - b), sin(a - b) * 0.42) * laenge, m + Vector2(cos(a + b), sin(a + b) * 0.42) * laenge])
		draw_colored_polygon(p, Color(licht, 0.1 * staerke))

# ein Funke fliegt von der Schrift zur Stelle, an der es weitergeht
func _funke() -> void:
	var f := Funke.new()
	f.farbe = licht
	get_parent().add_child(f)
	var start := global_position + Vector2(400, 70)
	f.global_position = start
	var mitte := start.lerp(ziel_funke, 0.5) + Vector2(0, -80)
	var tw := f.create_tween()
	tw.tween_method(func(s: float):
		var a := start.lerp(mitte, s)
		var b := mitte.lerp(ziel_funke, s)
		f.global_position = a.lerp(b, s), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(f, "groesse", 3.0, 0.25)
	tw.parallel().tween_property(f, "modulate:a", 0.0, 0.3)
	tw.tween_callback(f.queue_free)

class Funke extends Control:
	var farbe := Color(1.0, 0.85, 0.45)
	var groesse := 1.0:
		set(v):
			groesse = v
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 30

	func _draw() -> void:
		for i in 4:
			draw_circle(Vector2.ZERO, (3.0 + i * 4.0) * groesse, Color(farbe.lerp(Color.WHITE, 0.5), 0.5 / float(i + 1)))
