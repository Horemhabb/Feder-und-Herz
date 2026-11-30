class_name Bildrate extends RefCounted
# Bildrate (4.6.2, Spieltest vom 30.11.: „ruckelt sehr auf Edge“). Gemessen mit „-- --neu --leistung“ (leistung.gd):
# Im Kompatibilitäts-Renderer (WebGL 2) zeichnet jedes Licht mit Schatten alles, was es erreicht, ein zweites Mal
# (eigener Durchgang, dazu die Schattenkarte; die Laterne als Rundumlicht sogar in sechs Richtungen). Mond und Laterne
# warfen beide Schatten: Im Freiland lief der Boden mit seinem Shader dreimal über den ganzen Bildschirm.
# Hier steht, was ein Bild billiger macht, ohne dass man es sieht:
#   - nur ein Licht wirft Schatten: draußen der Mond, in Grüften die Laterne (dort ist der Mond fast aus)
#   - der Mondschatten reicht so weit, wie die Kamera sieht (48 statt 70 m): weniger Körper in der Schattenkarte,
#     und dieselbe Karte ist auf kleinerer Fläche schärfer
#   - Teilchen, Schilder, Bildtafeln und leuchtende Flächen (ungeschattet, durchscheinend) werfen keinen Schatten,
#     ebenso der Boden des Freilands (gelaende.gd): Was darauf steht, wirft weiter Schatten auf ihn
#   - im Browser rechnet die 3D-Welt höchstens mit so vielen Bildpunkten, wie die Stufe erlaubt (großer Bildschirm:
#     3440 × 1440 sind fünf Millionen Bildpunkte); die Oberfläche bleibt scharf
# Einhängepunkte: main.gd (_ready, set_low, guete_setzen), dunkel.gd (setzen, _zurueck).

# true: draußen wirft auch die Laterne Schatten (wie bis 4.6.1). Gemessen kostet das 20 bis 30 % mehr Bildzeit und
# etwa 60 Zeichenaufrufe (die Laterne leuchtet rundum: sechs Schattenbilder, dazu ein zweiter Durchgang); dafür
# fallen um die Figur die langen Schatten von Palmen, Säulen und Mauern, die jetzt das Laternenlicht aufhellt.
const LATERNE_DRAUSSEN := false
const MOND_WEITE := 48.0   # Bildrand oben: etwa 35 m Tiefe (Torblick 37 m), die Schatten blenden ab 80 % aus
# 3D-Bildpunkte je Stufe im Browser (Millionen): Hoch etwa 1920 × 1200, darunter jeweils deutlich weniger
const WEB_PIXEL := [2.8, 1.4, 0.8, 0.45]

const TEILCHEN_WEITE := 34.0   # so weit reicht das Bild um den Blickpunkt der Kamera (21:9, Blick von schräg oben)

static var _verbunden := false
static var _teilchen: Array = []   # Teilchen, die zur Welt gehören (Feuer, Sandfall, Staub im Licht): ruhen fern vom Bild

static func einhaengen(g: Node) -> void:
	g.moon.directional_shadow_max_distance = MOND_WEITE
	# was beim Aufbau entstand: einmal durchsehen; was später dazukommt (Treffer, Beute, Zauber): beim Eintreten
	_teilchen.clear()
	for n in g.find_children("*", "GeometryInstance3D", true, false):
		_ohne_schatten(n)
		if n is CPUParticles3D and n != g.staub:
			_teilchen.append(n)
	if not _verbunden:
		_verbunden = true
		g.get_tree().node_added.connect(_neu)
	# Vollbild an oder aus, Fenster größer: die Grenze der Bildpunkte neu rechnen
	var vp: Viewport = g.get_viewport()
	var neu_rechnen := func():
		if is_instance_valid(g) and g.is_inside_tree():
			aufloesung_setzen(g)
	vp.size_changed.connect(neu_rechnen)
	g.tree_exiting.connect(func():
		if vp.size_changed.is_connected(neu_rechnen):
			vp.size_changed.disconnect(neu_rechnen))
	aufloesung_setzen(g)
	schatten(g)

# Bodenplatten (boden.gdshader: Sand, Pflaster, Gruft) liegen flach: ihr Schatten fiele unter sie
static func _ist_boden(n: GeometryInstance3D) -> bool:
	var m: Material = n.material_override
	if m == null and n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() == 1:
		m = n.mesh.surface_get_material(0)
	return m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path == "res://scripts/boden.gdshader"

# Teilchen außerhalb des Bildes rechnen nicht (alle 0,3 s aus main.gd › _spar_tick): Jedes Feuer, jeder Sandfall
# und jeder Staub im Licht bewegte sonst jedes Bild alle seine Teilchen und schickte sie neu an die Grafik
static func ferne(g: Node) -> void:
	var c: Vector3 = g.cam_pos
	for i in range(_teilchen.size() - 1, -1, -1):
		var p = _teilchen[i]
		if not is_instance_valid(p):
			_teilchen.remove_at(i)
			continue
		if not p.is_inside_tree():
			continue
		var fern: bool = Vector2(p.global_position.x - c.x, p.global_position.z - c.z).length() > TEILCHEN_WEITE
		var soll := Node.PROCESS_MODE_DISABLED if fern else Node.PROCESS_MODE_INHERIT
		if p.process_mode != soll:
			p.process_mode = soll

static func _neu(n: Node) -> void:
	if n is GeometryInstance3D:
		_ohne_schatten(n)

# Dinge, deren Schatten man nicht sieht: Teilchen, Schrift, Bildtafeln, leuchtende durchscheinende Flächen
static func _ohne_schatten(n: GeometryInstance3D) -> void:
	if n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return
	# der Boden selbst wirft keinen Schatten: Dünen und Senken sind zu flach, Platten liegen flach, aber jedes Stück ging
	# mit allen Punkten in die Schattenkarte, bei der Laterne sechsmal (gemessen: ein Zehntel der Bildzeit). Was auf
	# ihm steht, wirft weiter Schatten auf ihn.
	var aus: bool = n is CPUParticles3D or n is GPUParticles3D or n is Label3D or n is SpriteBase3D or bool(n.get_meta("gelaende_fest", false)) or _ist_boden(n)
	if not aus:
		var m: Material = n.material_override
		if m == null and n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() == 1:
			m = n.mesh.surface_get_material(0)
		if m is BaseMaterial3D:
			var b := m as BaseMaterial3D
			# leuchtend und durchscheinend (Ringe, Glanz, Funken, Hof) oder aufaddiert; Festes wirft weiter Schatten,
			# auch wenn es ungeschattet leuchtet (der Irrende Ba, Augen …)
			var durch := b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			aus = b.blend_mode == BaseMaterial3D.BLEND_MODE_ADD or (durch and b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
	if aus:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Welches Licht wirft Schatten? Höchstens eines, und nur auf der hohen Stufe.
static func schatten(g: Node) -> void:
	if g.moon == null:
		return
	var hoch: bool = not g.low_gfx
	var dunkel: bool = g.dunkel != null and g.dunkel.stufe != ""
	g.moon.shadow_enabled = hoch and not dunkel
	if g.hero != null and g.hero.lantern != null:
		g.hero.lantern.shadow_enabled = hoch and (dunkel or LATERNE_DRAUSSEN)
	# ohne Schatten gibt der Mond im Kompatibilitäts-Renderer sichtbar weniger Licht: dann die hellere Farbe (gelaende.gd,
	# Helfer N); die Laterne gleicht hero.gd selbst aus (LATERNE_OHNE_SCHATTEN)
	g.moon.light_color = g.MOND if g.moon.shadow_enabled else g.MOND_OHNE_SCHATTEN

# 3D-Auflösung der Stufe setzen: im Browser höchstens so viele Bildpunkte, wie die Stufe erlaubt (die Oberfläche
# bleibt scharf, nur die Welt wird hochgerechnet); auf dem Rechner wie bisher der Anteil der Stufe
static func aufloesung_setzen(g: Node) -> void:
	var w := Vector2(DisplayServer.window_get_size())
	# „--wie-im-browser“: der Messlauf rechnet auf dem Rechner mit derselben Grenze (leistung.gd)
	var web := OS.has_feature("web") or "--wie-im-browser" in OS.get_cmdline_user_args()
	g.get_viewport().scaling_3d_scale = anteil(g.guete, g.GUETE_3D[g.guete] * (0.85 if g.touch and g.guete >= 1 else 1.0), w.x * w.y, web)

# Anteil der 3D-Auflösung für eine Stufe bei px Bildpunkten im Fenster (für den Spieltest frei aufrufbar)
static func anteil(stufe: int, vorgabe: float, px: float, web: bool) -> float:
	if not web:
		return vorgabe
	return clampf(minf(vorgabe, sqrt(WEB_PIXEL[clampi(stufe, 0, 3)] * 1000000.0 / maxf(1.0, px))), 0.25, 1.0)

# Schriftfarbe nur setzen, wenn sie sich ändert: Jedes Setzen meldet der Oberfläche ein neues Aussehen, und die Leiste
# rechnete ihr Gefüge (hud.gd › refresh lief so jedes Bild für acht Knöpfe und Schilder) jedes Bild neu
static func schriftfarbe(c: Control, farbe: Color, name := "font_color") -> void:
	if not c.has_theme_color_override(name) or c.get_theme_color(name) != farbe:
		c.add_theme_color_override(name, farbe)
