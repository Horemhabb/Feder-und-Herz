class_name Wirkung extends RefCounted
# Kampfbild (4.4, Befunde C1 bis C6): was man beim Kämpfen sieht, ohne dass es die Regeln ändert.
#   Strahl des Re   ein lebender Sonnenstrahl: heller Kern, weicher Mantel, wandernde Glut, Aufblitzen an der Hand,
#                   Funken und Brandfleck am Einschlag, Licht, das mitflackert. Gehalten (immer neu gewirkt) bleibt es
#                   derselbe Strahl, er geht nicht bei jedem Wirken aus und an.
#   Pfeile          echte Pfeile mit Schaft, Spitze und Befiederung, feiner Schweif, sichtbarer Abschuss; sie stecken eine
#                   Weile im Getroffenen oder im Boden. Der Durchschuss ist größer und glüht, der Pfeilregen fällt vom Himmel.
#   Seelenlicht     wer fällt, gibt ein kleines Licht frei: es löst sich, zögert und fliegt zur Laterne der Figur, die ein
#                   Herz trägt. Rund und weich (ein gemaltes Leuchten statt eckiger Teilchen).
#   Zerbrechliches  Pfeile, Strahl, Funken und Blitze zerschlagen Krüge und Kisten, Ton zerspringt mit Staub.
# Alles ist kurzlebig, gezählt und räumt sich selbst auf. Bei „Grafik niedrig“ (game.low_gfx) gibt es eine schlichte
# Fassung: ohne Licht, mit weniger Teilchen, aber bewegt.

static var cache := {}
static var steckende := 0        # Pfeile, die gerade irgendwo stecken
static var lichter := 0          # Seelenlichter unterwegs
static var gezaehlt := {"strahl": 0, "pfeil": 0, "steckt": 0, "seele": 0, "regen": 0, "zerschlagen": 0}   # für den Spieltest
const STECK_MAX := 30
const SEELEN_MAX := 10

# ---------------------------------------------------------------- Grundstoffe
# Ein weiches, rundes Leuchten (in der Mitte hell, nach außen weich auslaufend): das Bild aller runden Teilchen
static func punkt() -> Texture2D:
	if not cache.has("punkt"):
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.18, Color(1, 1, 1, 0.85))
		gr.add_point(0.45, Color(1, 1, 1, 0.28))
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		cache["punkt"] = t
	return cache["punkt"]

# Ein Streifen, der nach hinten ausläuft (Schweif eines Pfeils): links voll, rechts leer, quer weich
static func schweif_bild() -> Texture2D:
	if not cache.has("schweif"):
		var img := Image.create(64, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			var q := 1.0 - absf((y + 0.5) / 8.0 - 1.0)
			q = q * q * (3.0 - 2.0 * q)
			for x in 64:
				var l := 1.0 - x / 63.0
				img.set_pixel(x, y, Color(1, 1, 1, l * l * q))
		img.generate_mipmaps()
		cache["schweif"] = ImageTexture.create_from_image(img)
	return cache["schweif"]

# Leuchtendes Material mit dem runden Bild. teilchen: für CPUParticles3D (Farbe aus den Teilchen), sonst fest
static func glanz_mat(farbe := Color.WHITE, teilchen := true, add := true) -> StandardMaterial3D:
	var k := "glanz_%s_%s_%s" % [farbe.to_html(), teilchen, add]
	if cache.has(k):
		return cache[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = punkt()
	m.albedo_color = farbe
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.disable_receive_shadows = true
	if teilchen:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
	else:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cache[k] = m
	return m

# eine leuchtende Scheibe, die immer zur Kamera blickt (eigenes Material, damit man sie ausblenden kann)
static func scheibe(farbe: Color, groesse: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(groesse, groesse)
	mi.mesh = q
	var m: StandardMaterial3D = glanz_mat(Color.WHITE, false).duplicate()
	m.albedo_color = farbe
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# Geschoss der Gegner (4.8.1): ein weißglühender Kern im Hof der Farbe, dahinter die gemalte Glut als Schweif. Zwei
# Flächen je Geschoss, Netze und Stoffe geteilt (je Farbe einmal), ohne Licht und Schatten: Ringe des Hüters haben zwanzig.
static func geschoss(farbe: Color) -> Node3D:
	var k := "geschoss_" + farbe.to_html()
	if not cache.has(k):
		var hell := farbe.lightened(0.35)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(farbe, 0.0))
		gr.add_point(0.22, Color(1.0, 1.0, 0.96, 1.0))
		gr.add_point(0.36, Color(hell, 0.95))
		gr.add_point(0.6, Color(farbe, 0.45))
		var t := GradientTexture2D.new()
		t.gradient = gr
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		var kern := glanz_mat(Color.WHITE, false, false).duplicate() as StandardMaterial3D
		kern.albedo_texture = t
		var q := QuadMesh.new()
		q.size = Vector2(1.05, 1.05)
		q.material = kern
		cache[k] = q
		var s := QuadMesh.new()
		s.size = Vector2(1.3, 1.9)
		s.center_offset = Vector3(0, -0.62, 0)   # der Kopf der Glut liegt im Kern, sie zieht nach hinten aus
		var sm := glanz_mat(farbe, false).duplicate() as StandardMaterial3D
		sm.albedo_texture = _glut_grau()
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		s.material = sm
		cache[k + "_s"] = s
	var n := Node3D.new()
	for teil in ["_s", ""]:
		var mi := MeshInstance3D.new()
		mi.mesh = cache[k + teil]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if teil == "_s":
			mi.name = "Schweif"
		n.add_child(mi)
	return n

# den Schweif hinter das Geschoss legen, flach zur Kamera (sie schaut immer aus derselben Richtung)
static func geschoss_richten(n: Node3D, richtung: Vector3, kamera: Basis) -> void:
	var s := n.get_node_or_null("Schweif") as Node3D
	var oben := (richtung - kamera.z * richtung.dot(kamera.z)).normalized()
	if s and oben.length() > 0.5:
		s.global_basis = Basis(oben.cross(kamera.z), oben, kamera.z)

# die gemalte Glut ohne ihre eigene Farbe, damit sie jede annimmt; fehlt das Bild, der runde Schein
static func _glut_grau() -> Texture2D:
	if not cache.has("glut_grau"):
		cache["glut_grau"] = punkt()
		if Zierwelt.fx_da("glut"):
			var img: Image = (load(Zierwelt.FX % "glut") as Texture2D).get_image()
			if img and (not img.is_compressed() or img.decompress() == OK):
				img.convert(Image.FORMAT_RGB8)
				img.resize(128, 128)
				for y in 128:
					for x in 128:
						var v := minf(1.0, img.get_pixel(x, y).v * 1.3)
						img.set_pixel(x, y, Color(v, v, v))
				img.generate_mipmaps()
				cache["glut_grau"] = ImageTexture.create_from_image(img)
	return cache["glut_grau"]

# ein flacher Lichtfleck am Boden (Widerschein, Brandfleck)
static func bodenfleck(farbe: Color, groesse: Vector2, add := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = groesse
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = punkt()
	m.albedo_color = farbe
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = add
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# Teilchen mit dem runden Bild; Richtung und Schwere setzt der Aufrufer
static func funken(menge: int, leben: float, groesse: float, farbe: Color) -> CPUParticles3D:
	var k := "funkq_%.2f" % groesse
	if not cache.has(k):
		var q := QuadMesh.new()
		q.size = Vector2(groesse, groesse)
		q.material = glanz_mat()
		cache[k] = q
	var p := CPUParticles3D.new()
	p.amount = maxi(1, menge)
	p.lifetime = leben
	p.mesh = cache[k]
	p.local_coords = false
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.set_color(0, Color(farbe, farbe.a))
	g.add_point(0.6, Color(farbe, farbe.a * 0.7))
	g.set_color(g.get_point_count() - 1, Color(farbe, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

# einmaliger Funkenstoß, räumt sich selbst auf
static func funkenstoss(g: Node, pos: Vector3, menge: int, farbe: Color, richtung := Vector3.UP, streu := 70.0, tempo := 5.0, schwere := -9.0, groesse := 0.12, leben := 0.5) -> void:
	var p := funken(menge, leben, groesse, farbe)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = richtung
	p.spread = streu
	p.initial_velocity_min = tempo * 0.4
	p.initial_velocity_max = tempo
	p.gravity = Vector3(0, schwere, 0)
	p.damping_min = 0.5
	p.damping_max = 2.0
	g.add_child(p)
	p.global_position = pos
	p.emitting = true
	g.get_tree().create_timer(leben + 0.3, false).timeout.connect(p.queue_free)

# ---------------------------------------------------------------- C1: Strahl des Re
# Feinschliff 4.5: schlank statt einer weißen Wurst. Ein dünner, goldheller Kern; darum ein Mantel, in dem zwei Fäden
# sich winden und Glutpakete von der Hand zum Ziel wandern. Die Macht zeigen Licht, Funken und Einschlag, nicht die Breite.
const STRAHL_SHADER := """shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 kern : source_color = vec4(1.0, 0.9, 0.62, 1.0);
uniform vec4 mantel : source_color = vec4(1.0, 0.52, 0.12, 1.0);
uniform float kraft = 1.0;
uniform float laenge = 10.0;
uniform float halo = 0.0;      // 1: der Mantel mit den Fäden, 0: der Kern
uniform float wellen = 1.0;    // Stärke des Pulsierens (schlicht: weniger)
varying float y_m;
void vertex() {
	y_m = (VERTEX.y + 0.5) * laenge;   // Meter ab der Hand (Zylinder der Höhe 1, +y zeigt nach vorn)
	float p = 1.0 + wellen * (0.16 * sin(TIME * 31.0 - y_m * 1.4) + 0.08 * sin(TIME * 13.0 + y_m * 0.45));
	VERTEX.xz *= p;
}
void fragment() {
	float mitte = abs(dot(NORMAL, VIEW));
	// Glutpakete, die von der Hand zum Ziel laufen
	float glut = 0.5 + 0.5 * sin(y_m * 1.6 - TIME * 26.0) * sin(y_m * 0.55 - TIME * 9.0 + 1.3);
	float flacker = 0.9 + 0.1 * sin(TIME * 47.0) * sin(TIME * 23.0 + 0.7);
	vec3 c;
	if (halo > 0.5) {
		// zwei Fäden winden sich gegenläufig um den Kern
		float a = UV.x * 6.2832;
		float f1 = pow(0.5 + 0.5 * sin(a * 2.0 + y_m * 2.4 - TIME * 15.0), 6.0);
		float f2 = pow(0.5 + 0.5 * sin(-a * 3.0 + y_m * 1.7 - TIME * 21.0 + 2.0), 8.0);
		c = mantel.rgb * pow(mitte, 1.4) * (0.14 + 0.7 * (f1 * 0.8 + f2 * 0.55) * (0.6 + 0.6 * glut));
	} else {
		c = kern.rgb * pow(mitte, 3.0) * (0.7 + 0.35 * glut) + mantel.rgb * pow(mitte, 1.2) * (0.2 + 0.45 * glut);
	}
	float ende = smoothstep(0.0, 0.5, y_m) * (1.0 - smoothstep(laenge - 1.4, laenge, y_m) * 0.85);
	ALBEDO = c * kraft * ende * flacker;
}"""

static func _strahl_shader() -> Shader:
	if not cache.has("strahl_shader"):
		var s := Shader.new()
		s.code = STRAHL_SHADER
		cache["strahl_shader"] = s
	return cache["strahl_shader"]

# Der Strahl des Re geht von der Laterne aus. Wird er gehalten (neu gewirkt, solange er noch steht), lebt derselbe
# Strahl weiter und richtet sich neu aus.
static func strahl(g: Node, h: Node3D, von: Vector3, richtung: Vector3, laenge: float, an_mauer: bool, getroffen: Array) -> Node3D:
	gezaehlt.strahl += 1
	var s = h.get_meta("strahl") if h.has_meta("strahl") else null
	if not is_instance_valid(s) or s.vergeht:
		s = Strahl.new()
		s.g = g
		s.held = h
		s.schlicht = g.low_gfx
		g.add_child(s)
		h.set_meta("strahl", s)
		s.bauen()
	s.ausrichten(von, richtung, laenge, an_mauer)
	s.aufblitzen()
	for f in getroffen:
		if is_instance_valid(f):
			funkenstoss(g, f.global_position + Vector3(0, 1.3, 0), 4 if s.schlicht else 9, Color(1.0, 0.8, 0.4), -richtung + Vector3(0, 0.6, 0), 55.0, 5.0, -10.0, 0.14, 0.45)
	g.shake = maxf(g.shake, 0.14 if not getroffen.is_empty() else 0.09)
	return s

class Strahl extends Node3D:
	const DAUER := 0.36       # so lange steht er nach dem letzten Wirken
	const NACH := 0.32        # Nachglühen
	var g: Node
	var held: Node3D
	var schlicht := false
	var rest := 0.0
	var nach := 0.0
	var vergeht := false
	var laenge := 10.0
	const BREIT := 0.09       # Halbmesser des Kerns; der Mantel ist MANTEL-mal so breit
	const MANTEL := 3.6
	var breite := BREIT
	var richtung := Vector3.FORWARD
	var kern_mi: MeshInstance3D
	var halo_mi: MeshInstance3D
	var kern_mat: ShaderMaterial
	var halo_mat: ShaderMaterial
	var hand: MeshInstance3D       # Aufblitzen an der Hand
	var hand_t := 0.0
	var ende_n: Node3D             # Einschlag
	var ende_glanz: MeshInstance3D
	var ende_funken: CPUParticles3D
	var boden: MeshInstance3D      # Widerschein auf dem Boden
	var licht: OmniLight3D
	var glimmer: CPUParticles3D    # Funken entlang des Strahls
	var an_mauer := false
	var brand_t := 0.0

	func bauen() -> void:
		top_level = true
		var zyl := CylinderMesh.new()
		zyl.top_radius = 1.0
		zyl.bottom_radius = 1.0
		zyl.height = 1.0
		zyl.radial_segments = 8 if not schlicht else 6
		zyl.rings = 28 if not schlicht else 14
		zyl.cap_top = false
		zyl.cap_bottom = false
		var zyl_m: CylinderMesh = zyl.duplicate()   # der Mantel braucht mehr Kanten für die Fäden
		zyl_m.radial_segments = 16
		kern_mat = ShaderMaterial.new()
		kern_mat.shader = Wirkung._strahl_shader()
		kern_mat.set_shader_parameter("wellen", 0.6 if schlicht else 1.0)
		kern_mi = _rohr(zyl, kern_mat)
		if not schlicht:
			halo_mat = ShaderMaterial.new()
			halo_mat.shader = Wirkung._strahl_shader()
			halo_mat.set_shader_parameter("halo", 1.0)
			halo_mi = _rohr(zyl_m, halo_mat)
		hand = Wirkung.scheibe(Color(1.0, 0.72, 0.36), 0.85)
		add_child(hand)
		boden = Wirkung.bodenfleck(Color(1.0, 0.62, 0.22, 0.32), Vector2(2.6, 1.0))
		add_child(boden)
		ende_n = Node3D.new()
		add_child(ende_n)
		ende_glanz = Wirkung.scheibe(Color(1.0, 0.7, 0.32), 1.15)
		ende_n.add_child(ende_glanz)
		ende_funken = Wirkung.funken(6 if schlicht else 16, 0.45, 0.13, Color(1.0, 0.75, 0.35))
		ende_funken.direction = Vector3(0, 0, 1)
		ende_funken.spread = 60.0
		ende_funken.initial_velocity_min = 2.0
		ende_funken.initial_velocity_max = 6.0
		ende_funken.gravity = Vector3(0, -9.0, 0)
		ende_funken.local_coords = false
		ende_n.add_child(ende_funken)
		glimmer = Wirkung.funken(6 if schlicht else 26, 0.55, 0.07, Color(1.0, 0.8, 0.45, 0.95))
		glimmer.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		glimmer.direction = Vector3(0, 1, 0)
		glimmer.spread = 180.0
		glimmer.initial_velocity_min = 0.3
		glimmer.initial_velocity_max = 1.4
		glimmer.gravity = Vector3(0, 0.6, 0)
		add_child(glimmer)
		if not schlicht:
			licht = OmniLight3D.new()
			licht.light_color = Color(1.0, 0.74, 0.38)
			licht.light_energy = 0.0
			licht.shadow_enabled = false
			add_child(licht)

	func _rohr(zyl: Mesh, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = zyl
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.x = -PI / 2   # die Achse des Zylinders (y) zeigt nach vorn (−z)
		add_child(mi)
		return mi

	func ausrichten(von: Vector3, r: Vector3, l: float, mauer: bool) -> void:
		richtung = Vector3(r.x, 0, r.z).normalized()
		laenge = maxf(l, 0.5)
		an_mauer = mauer
		global_position = von
		look_at(von + richtung, Vector3.UP)
		kern_mi.position = Vector3(0, 0, -laenge * 0.5)
		kern_mat.set_shader_parameter("laenge", laenge)
		if halo_mi:
			halo_mi.position = kern_mi.position
			halo_mat.set_shader_parameter("laenge", laenge)
		hand.position = Vector3(0, 0, -0.15)
		ende_n.position = Vector3(0, 0, -laenge)
		ende_n.visible = an_mauer
		ende_funken.emitting = an_mauer
		boden.position = Vector3(0, -von.y + 0.06, -laenge * 0.5)
		boden.scale = Vector3(1.0, 1.0, laenge)
		glimmer.position = Vector3(0, 0, -laenge * 0.5)
		glimmer.emission_box_extents = Vector3(0.16, 0.16, laenge * 0.45)
		glimmer.emitting = true
		if licht:
			licht.position = Vector3(0, -0.4, -minf(laenge * 0.5, 6.0))
			licht.omni_range = minf(laenge * 0.5, 6.0) + 4.0
		rest = DAUER
		nach = NACH
		vergeht = false

	func aufblitzen() -> void:
		hand_t = 0.16
		if an_mauer:
			brand_t -= 1.0

	func _process(delta: float) -> void:
		if held == null or not is_instance_valid(held):
			queue_free()
			return
		var t := Time.get_ticks_msec() * 0.001
		# die Hand folgt der Figur, der Strahl behält die Richtung
		var von: Vector3 = held.global_position + Vector3(0, 1.45, 0) + richtung * 0.55
		global_position = von
		var staerke := 1.0
		if rest > 0.0:
			rest -= delta
			# gleich zu Beginn etwas breiter und heller, dann ein ruhiges, pulsierendes Brennen
			breite = lerpf(breite, BREIT, 1.0 - exp(-delta * 10.0))
			if hand_t > 0.12:
				breite = BREIT * 1.6
		else:
			nach -= delta
			vergeht = true
			staerke = clampf(nach / NACH, 0.0, 1.0)
			breite = lerpf(BREIT * 0.3, BREIT, staerke)
			glimmer.emitting = false
			ende_funken.emitting = false
			if nach <= 0.0:
				if held.has_meta("strahl") and held.get_meta("strahl") == self:
					held.remove_meta("strahl")
				queue_free()
				return
		var flacker := 0.85 + 0.15 * sin(t * 41.0) * sin(t * 17.0 + 0.4)
		kern_mi.scale = Vector3(breite, laenge, breite)
		kern_mat.set_shader_parameter("kraft", (1.0 + 0.35 * clampf(hand_t / 0.16, 0.0, 1.0)) * staerke)
		if halo_mi:
			halo_mi.scale = Vector3(breite * MANTEL, laenge, breite * MANTEL)
			halo_mat.set_shader_parameter("kraft", staerke * flacker)
		hand_t = maxf(0.0, hand_t - delta)
		var hs := 0.75 + 0.7 * (hand_t / 0.16) + 0.1 * sin(t * 37.0)
		hand.scale = Vector3.ONE * hs * maxf(staerke, 0.3)
		(hand.material_override as StandardMaterial3D).albedo_color.a = (0.5 + 0.3 * hand_t / 0.16) * staerke
		ende_glanz.scale = Vector3.ONE * (0.9 + 0.25 * sin(t * 29.0)) * staerke
		(boden.material_override as StandardMaterial3D).albedo_color.a = 0.3 * staerke * flacker
		if licht:
			licht.light_energy = 3.2 * staerke * flacker
		if rest > 0.0:
			g.shake = maxf(g.shake, 0.045)
		# Brandfleck an der Mauer, höchstens alle 0,3 s einer
		brand_t -= delta
		if an_mauer and brand_t <= 0.0 and rest > 0.0 and not schlicht:
			brand_t = 0.3
			Wirkung.brandfleck(g, global_position + richtung * (laenge - 0.15))

# Brandspur am Einschlag: unten ein dunkler Fleck, darin kurz nachglühende Glut
static func brandfleck(g: Node, an: Vector3) -> void:
	var boden := Vector3(an.x, 0.05, an.z)
	var dunkel := bodenfleck(Color(0.05, 0.03, 0.02, 0.55), Vector2(1.3, 1.3), false)
	g.add_child(dunkel)
	dunkel.global_position = boden
	dunkel.rotation.y = randf() * TAU
	var glut := bodenfleck(Color(1.0, 0.45, 0.12, 0.7), Vector2(0.9, 0.9))
	g.add_child(glut)
	glut.global_position = boden + Vector3(0, 0.01, 0)
	var tw := dunkel.create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(dunkel.material_override, "albedo_color:a", 0.0, 1.2)
	tw.tween_callback(dunkel.queue_free)
	var tg := glut.create_tween()
	tg.tween_property(glut.material_override, "albedo_color:a", 0.0, 1.1).set_ease(Tween.EASE_IN)
	tg.tween_callback(glut.queue_free)
	var rauch: CPUParticles3D = Zierwelt.teilchen("rauch", 3, 1.6, 0.9, Color(0.2, 0.17, 0.15, 0.35))
	if rauch:
		rauch.one_shot = true
		rauch.explosiveness = 0.6
		rauch.direction = Vector3.UP
		rauch.spread = 20.0
		rauch.initial_velocity_min = 0.5
		rauch.initial_velocity_max = 1.0
		rauch.gravity = Vector3(0, 0.3, 0)
		g.add_child(rauch)
		rauch.global_position = an
		rauch.emitting = true
		g.get_tree().create_timer(2.4, false).timeout.connect(rauch.queue_free)

# ---------------------------------------------------------------- C2: Pfeile
# Ein Pfeil aus Schaft (Holz), Spitze (Bronze), Befiederung (drei Federn, rot gefärbt wie bei Neith) und Nocke.
# Die Spitze zeigt nach −z, der Ursprung liegt in der Mitte. stark: der Durchschuss, mit glühender Spitze.
static func pfeil_mesh(stark := false) -> Mesh:
	var k := "pfeil_%s" % stark
	if cache.has(k):
		return cache[k]
	var lang := 1.0
	var holz := StandardMaterial3D.new()
	holz.albedo_color = Color(0.62, 0.44, 0.24)
	holz.roughness = 0.8
	holz.emission_enabled = true
	holz.emission = Color(0.35, 0.24, 0.12)    # in der Nacht noch zu erkennen
	holz.emission_energy_multiplier = 0.5
	var spitze := StandardMaterial3D.new()
	spitze.albedo_color = Color(0.72, 0.5, 0.24)
	spitze.metallic = 0.8
	spitze.roughness = 0.35
	spitze.emission_enabled = true
	spitze.emission = Color(0.9, 1.0, 0.55) if stark else Color(0.5, 0.34, 0.14)
	spitze.emission_energy_multiplier = 2.6 if stark else 0.5
	var feder := StandardMaterial3D.new()
	feder.albedo_color = Color(0.86, 0.3, 0.2) if not stark else Color(0.95, 0.85, 0.45)
	feder.roughness = 0.9
	feder.cull_mode = BaseMaterial3D.CULL_DISABLED
	feder.emission_enabled = true
	feder.emission = feder.albedo_color * 0.6
	feder.emission_energy_multiplier = 0.6
	var st := SurfaceTool.new()
	var am := ArrayMesh.new()
	var dick := 0.03 if stark else 0.022
	# Schaft
	var schaft := CylinderMesh.new()
	schaft.top_radius = dick
	schaft.bottom_radius = dick
	schaft.height = lang * 0.86
	schaft.radial_segments = 6
	schaft.rings = 1
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(schaft, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.04)))
	# Nocke
	var nocke := CylinderMesh.new()
	nocke.top_radius = dick * 1.5
	nocke.bottom_radius = dick * 1.5
	nocke.height = 0.04
	nocke.radial_segments = 6
	nocke.rings = 1
	st.append_from(nocke, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, lang * 0.48)))
	st.set_material(holz)
	st.commit(am)
	# Spitze: ein flacher Kegel mit Widerhaken-Schultern
	var kopf := CylinderMesh.new()
	kopf.top_radius = 0.0
	kopf.bottom_radius = 0.07 if stark else 0.055
	kopf.height = 0.2 if stark else 0.17
	kopf.radial_segments = 4
	kopf.rings = 1
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(kopf, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3(1.0, 1.0, 0.45)), Vector3(0, 0, -lang * 0.39 - kopf.height * 0.5)))
	st.set_material(spitze)
	st.commit(am)
	# Befiederung: drei schmale, nach hinten breitere Federn
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(feder)
	for i in 3:
		var b := Basis(Vector3.BACK, TAU * i / 3.0)
		var a := Vector3(0, dick, lang * 0.22)
		var c := Vector3(0, dick + (0.085 if stark else 0.07), lang * 0.44)
		var d := Vector3(0, dick, lang * 0.46)
		var e := Vector3(0, dick + (0.05 if stark else 0.04), lang * 0.3)
		for v in [a, e, c, a, c, d]:
			st.set_normal(b * Vector3(1, 0, 0))
			st.add_vertex(b * v)
	st.commit(am)
	cache[k] = am
	return am

static func _schweif_mat(farbe: Color) -> StandardMaterial3D:
	var k := "schweif_" + farbe.to_html()
	if cache.has(k):
		return cache[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = schweif_bild()
	m.albedo_color = farbe
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cache[k] = m
	return m

# Der fliegende Pfeil: Pfeil und dahinter ein feiner, kurzer Schweif aus zwei gekreuzten Streifen
static func pfeil(art: String) -> Node3D:
	gezaehlt.pfeil += 1
	var stark := art == "durchschuss"
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = pfeil_mesh(stark)
	mi.scale = Vector3.ONE * (1.35 if stark else 1.15)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Pfeil"
	n.add_child(mi)
	var lang := 2.4 if stark else 1.1
	var breit := 0.22 if stark else 0.07
	var farbe := Color(0.85, 1.0, 0.6, 0.9) if stark else Color(1.0, 0.92, 0.75, 0.42)
	var q := QuadMesh.new()
	q.size = Vector2(lang, breit)
	for i in 2:
		var s := MeshInstance3D.new()
		s.mesh = q
		s.material_override = _schweif_mat(farbe)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# der Streifen liegt längs (x → +z, nach hinten), einmal waagrecht, einmal senkrecht
		s.basis = Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, i * PI / 2)
		s.position = Vector3(0, 0, 0.45 + lang * 0.5)
		n.add_child(s)
	if stark:
		# Durchschuss: ein Wirbel aus Glanz, der hinter dem Pfeil zurückbleibt
		var p := funken(14, 0.35, 0.18, Color(0.85, 1.0, 0.6, 0.8))
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.12
		p.spread = 180.0
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 0.8
		p.gravity = Vector3.ZERO
		p.position = Vector3(0, 0, 0.5)
		p.emitting = true
		n.add_child(p)
		var gl := scheibe(Color(0.8, 1.0, 0.55, 0.85), 0.9)
		gl.position = Vector3(0, 0, -0.55)
		n.add_child(gl)
	return n

# Abschuss: kurzer Lichtblitz an der Waffe, Staubhauch, die Figur federt zurück
static func abschuss(g: Node, h: Node3D, wo: Vector3, richtung: Vector3, stark := false) -> void:
	var b := scheibe(Color(1.0, 0.92, 0.7, 0.8) if not stark else Color(0.85, 1.0, 0.6, 0.95), 0.55 if not stark else 1.3)
	g.add_child(b)
	b.global_position = wo + richtung * 0.2
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * 1.8, 0.09)
	tw.parallel().tween_property(b.material_override, "albedo_color:a", 0.0, 0.11)
	tw.tween_callback(b.queue_free)
	if h.get("koerper") != null and h.koerper:
		h.koerper.treffer(Vector2(0, -1), 0.8 if stark else 0.4)
	if stark:
		funkenstoss(g, wo + richtung * 0.3, 10, Color(0.85, 1.0, 0.6), richtung, 25.0, 9.0, 0.0, 0.15, 0.3)
		g.shake = maxf(g.shake, 0.16)

# Wo die Waffe der Figur ist (Armbrust, Stab): dort beginnt der Schuss; sonst vor der Brust
static func waffenpunkt(h: Node3D, richtung: Vector3) -> Vector3:
	var std: Vector3 = h.global_position + Vector3(0, 1.3, 0) + richtung * 0.6
	if h.get("model") == null:
		return std
	for n in ["2H_Crossbow", "2H_Staff"]:
		var w: Node3D = h.model.find_child(n, true, false)
		if w and w.visible:
			var p := w.global_transform * (w as VisualInstance3D).get_aabb().get_center() if w is VisualInstance3D else w.global_position
			# nicht hinter oder neben der Figur beginnen, und nicht zu tief
			var rel: Vector3 = p - h.global_position
			if rel.length() < 2.0:
				return Vector3(p.x, clampf(p.y, 1.0, 1.7), p.z) + richtung * 0.35
	return std

# Ein Pfeil bleibt stecken: im Getroffenen (folgt ihm), in der Mauer oder im Boden; nach einer Weile vergeht er
static func stecken(g: Node, pfeil_n: Node3D, in_ding: Node3D, tiefe := 0.3, dauer := 1.6) -> void:
	var mi: MeshInstance3D = pfeil_n.get_node_or_null("Pfeil")
	if mi == null or steckende >= STECK_MAX:
		return
	steckende += 1
	gezaehlt.steckt += 1
	var t := mi.global_transform
	# ein Stück weiter hinein, damit die Spitze verschwindet
	t.origin += -t.basis.z.normalized() * tiefe
	var halter: Node = in_ding if in_ding != null and is_instance_valid(in_ding) else g
	var k := MeshInstance3D.new()
	k.mesh = mi.mesh
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halter.add_child(k)
	k.global_transform = t
	# Ruck beim Einschlag: der Pfeil zittert kurz nach
	var b0 := k.basis
	var tw := k.create_tween()
	for i in 4:
		var w := 0.12 * (1.0 - i / 4.0) * (1.0 if i % 2 == 0 else -1.0)
		tw.tween_property(k, "basis", b0 * Basis(Vector3.RIGHT, w), 0.04)
	tw.tween_property(k, "basis", b0, 0.04)
	tw.tween_interval(dauer)
	tw.tween_property(k, "scale", k.scale * Vector3(0.2, 0.2, 0.2), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		steckende = maxi(0, steckende - 1)
		k.queue_free())

# Ein Pfeil, der nichts getroffen hat, sinkt am Ende seines Fluges und bleibt schräg im Boden stecken
static func pfeil_faellt(g: Node, pfeil_n: Node3D, v: Vector3) -> void:
	var mi: MeshInstance3D = pfeil_n.get_node_or_null("Pfeil")
	if mi == null or steckende >= STECK_MAX:
		return
	var k := Node3D.new()
	g.add_child(k)
	k.global_transform = pfeil_n.global_transform
	var m := MeshInstance3D.new()
	m.mesh = mi.mesh
	m.scale = mi.scale
	m.name = "Pfeil"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(m)
	var d := Vector3(v.x, 0, v.z).normalized()
	var ziel := k.global_position + d * 2.6
	ziel.y = 0.0
	var neig := Basis.looking_at((d + Vector3(0, -0.8, 0)).normalized(), Vector3.UP)
	var tw := k.create_tween()
	tw.tween_property(k, "global_position", ziel + Vector3(0, 0.35, 0), 0.16).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(k, "basis", neig, 0.16)
	tw.tween_callback(func():
		staub(g, ziel, 0.5)
		stecken(g, k, null, 0.18, 1.2)
		k.queue_free())

# Pfeilregen: ein Pfeil fällt steil vom Himmel auf eine Stelle und bleibt stecken
static func regenpfeil(g: Node, ziel: Vector3) -> void:
	gezaehlt.regen += 1
	var n := pfeil("regen")
	g.add_child(n)
	var schraeg := Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))
	var start := ziel + Vector3(0, 9.0, 0) - schraeg * 9.0
	n.global_position = start
	n.look_at(ziel, Vector3.RIGHT if absf((ziel - start).normalized().y) > 0.99 else Vector3.UP)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", ziel + Vector3(0, 0.3, 0), 0.32).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		staub(g, ziel, 0.45)
		stecken(g, n, null, 0.12, 0.9)
		n.queue_free())

# ---------------------------------------------------------------- C3: Seelenlicht
# Wer fällt, gibt ein Licht frei. farbe: Gold für alle, die Irrenden Ba leuchten türkis wie im Leben.
static func seelenlicht(g: Node, von: Vector3, farbe := Color(1.0, 0.86, 0.55), gross := 1.0) -> void:
	if lichter >= SEELEN_MAX or g.get("hero") == null:
		return
	lichter += 1
	gezaehlt.seele += 1
	var s := Seele.new()
	s.g = g
	s.farbe = farbe
	s.gross = gross
	s.schlicht = g.low_gfx
	g.add_child(s)
	s.global_position = von
	s.start = von
	s.bauen()

class Seele extends Node3D:
	var g: Node
	var farbe := Color.WHITE
	var gross := 1.0
	var schlicht := false
	var start := Vector3.ZERO
	var t := 0.0
	var kern: MeshInstance3D
	var hof: MeshInstance3D
	var spur: CPUParticles3D
	var flug_von := Vector3.ZERO
	var phase := randf() * TAU
	const STEIGEN := 0.6
	const ZOEGERN := 0.5
	const FLUG := 0.6

	func bauen() -> void:
		top_level = true
		hof = Wirkung.scheibe(Color(farbe, 0.45), 1.1 * gross)
		add_child(hof)
		kern = Wirkung.scheibe(Color(1.0, 0.97, 0.9, 1.0), 0.38 * gross)
		add_child(kern)
		if not schlicht:
			spur = Wirkung.funken(10, 0.45, 0.16 * gross, Color(farbe, 0.8))
			spur.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			spur.emission_sphere_radius = 0.05
			spur.spread = 180.0
			spur.initial_velocity_min = 0.05
			spur.initial_velocity_max = 0.3
			spur.gravity = Vector3(0, 0.2, 0)
			spur.emitting = true
			add_child(spur)
		hof.scale = Vector3.ONE * 0.2
		kern.scale = Vector3.ONE * 0.2

	func _ziel() -> Vector3:
		var h = g.get("hero")
		if h == null or not is_instance_valid(h):
			return start + Vector3(0, 4, 0)
		return h.global_position + Vector3(0, 3.3, 0)   # die Laterne hängt über dem Kopf

	func _process(delta: float) -> void:
		t += delta
		var puls := 1.0 + 0.12 * sin(t * 9.0 + phase)
		if t < STEIGEN:
			# löst sich aus dem Körper und steigt auf, wird dabei hell
			var k := t / STEIGEN
			var e := 1.0 - pow(1.0 - k, 3.0)
			global_position = start + Vector3(sin(t * 5.0 + phase) * 0.12, 0.3 + 1.6 * e, cos(t * 4.0 + phase) * 0.12)
			hof.scale = Vector3.ONE * lerpf(0.2, 1.0, e) * puls
			kern.scale = Vector3.ONE * lerpf(0.2, 1.0, e) * puls
		elif t < STEIGEN + ZOEGERN:
			# zögert, kreist ein wenig, als sähe es sich um
			var k := (t - STEIGEN) / ZOEGERN
			global_position = start + Vector3(sin(t * 4.0 + phase) * 0.22, 1.9 + 0.12 * sin(k * PI), cos(t * 4.0 + phase) * 0.22)
			hof.scale = Vector3.ONE * puls
			kern.scale = Vector3.ONE * puls
			flug_von = global_position
		elif t < STEIGEN + ZOEGERN + FLUG:
			# fliegt im Bogen zur Laterne, immer schneller
			var k := (t - STEIGEN - ZOEGERN) / FLUG
			var e := k * k
			var ziel := _ziel()
			var mitte := (flug_von + ziel) * 0.5 + Vector3(0, 1.6, 0)
			global_position = flug_von.lerp(mitte, e).lerp(mitte.lerp(ziel, e), e)
			hof.scale = Vector3.ONE * lerpf(1.0, 0.55, e)
			kern.scale = Vector3.ONE * lerpf(1.0, 0.7, e)
		else:
			# angekommen: die Laterne nimmt es auf, ein kurzes Aufleuchten
			var b := Wirkung.scheibe(Color(farbe, 0.85), 1.4 * gross)
			g.add_child(b)
			b.global_position = _ziel()
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector3.ONE * 1.6, 0.25).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(b.material_override, "albedo_color:a", 0.0, 0.3)
			tw.tween_callback(b.queue_free)
			Wirkung.lichter = maxi(0, Wirkung.lichter - 1)
			queue_free()

# ---------------------------------------------------------------- C4: Zerbrechliches
# Alles, was ein Geschoss oder ein Strahl von a nach b überstreicht, zerspringt (Krüge, Kisten: main.gd › smash_around)
static func zerschlage_linie(g: Node, a: Vector3, b: Vector3, breite := 0.0) -> void:
	if g.breakables.is_empty():
		return
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var l := d.length()
	var schritte := maxi(1, int(ceil(l / 0.8)))
	for i in schritte + 1:
		if g.breakables.is_empty():
			return
		var p := a + d * (float(i) / schritte)
		g.smash_around(Vector3(p.x, 0, p.z), breite)

# Ein Krug oder eine Kiste ist zersprungen: Staubwolke und der passende Klang (Ton klirrt dumpf, Holz splittert)
static func zerbrochen(g: Node, br: Dictionary) -> void:
	gezaehlt.zerschlagen += 1
	var ton := false
	var n = br.get("n")
	if n is MeshInstance3D and n.mesh != null:
		ton = n.mesh == Deko.cache.get("req_amphore") or n.mesh == Deko.cache.get("req_kruege")
	staub(g, br.pos, 1.0 if ton else 0.8, Color(0.78, 0.62, 0.45, 0.6) if ton else Color(0.6, 0.5, 0.38, 0.55))
	if ton:
		g.sfx.play_at("krug_bricht", br.pos, 0.12, -4.0)
	funkenstoss(g, br.pos + Vector3(0, 0.7, 0), 5, Color(0.95, 0.8, 0.55, 0.7), Vector3.UP, 70.0, 4.0, -9.0, 0.1, 0.4)

# Staub, der aufwirbelt (Sandbild, sonst weiche Punkte)
static func staub(g: Node, wo: Vector3, gross := 1.0, farbe := Color(0.78, 0.66, 0.5, 0.5)) -> void:
	var p: CPUParticles3D = Zierwelt.teilchen("sand", 3 if g.low_gfx else 6, 0.9, 1.1 * gross, farbe)
	if p == null:
		p = funken(6, 0.8, 0.5 * gross, farbe)
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3 * gross
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.6 * gross
	p.initial_velocity_max = 1.6 * gross
	p.gravity = Vector3(0, -0.6, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	g.add_child(p)
	p.global_position = wo + Vector3(0, 0.35, 0)
	p.emitting = true
	g.get_tree().create_timer(1.5, false).timeout.connect(p.queue_free)
