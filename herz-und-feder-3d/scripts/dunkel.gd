class_name Dunkel extends Node
# Der Lichtkreis (4.6, Befund G1): In den Grüften ist es wirklich dunkel. Die Laterne der Figur trägt ihr eigenes Herz,
# und nur sie leuchtet: ein Kreis, der mit ihrem Schritt schwingt und lange Schatten an die Mauern wirft. Dazu brennen
# Wandlampen und Feuerschalen als Inseln. Was außerhalb liegt, ahnt man nur: Umrisse im Nebel, glimmende Augen.
#
# Stufen:
#   ""        Freiland: nichts ändert sich
#   "stunde"  Grüfte der Stunden (2 bis 5): dunkler als früher, aber der Hüterkampf bleibt lesbar (Grundlicht ein Drittel)
#   "gruft"   Nebengrüfte (gruft.gd): fast nur noch Laterne und Feuer
# Bei „Grafik niedrig“ bleibt der Kreis, nur ohne Schleier am Bildrand und ohne Augen der Rudel.

const AUGEN_FARBE := {"guard": Color(3.0, 0.7, 0.25), "hohl": Color(3.2, 0.5, 0.2), "lance": Color(2.4, 1.6, 0.6),
	"seer": Color(1.4, 2.6, 0.8), "fahl": Color(1.2, 1.8, 3.0), "haut": Color(3.0, 1.2, 0.3)}
const SCHLEIER := """shader_type canvas_item;
uniform vec2 mitte = vec2(0.5, 0.5);
uniform float innen = 0.22;
uniform float aussen = 0.62;
uniform float kraft = 0.6;
uniform vec4 farbe : source_color = vec4(0.01, 0.008, 0.012, 1.0);
void fragment() {
	vec2 sz = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 d = (SCREEN_UV - mitte) * vec2(sz.x / sz.y, 1.0);
	float r = length(d);
	float a = smoothstep(innen, aussen, r) * kraft;
	COLOR = vec4(farbe.rgb, a);
}
"""

var game: Node
var stufe := ""
var vorher := {}            # Umgebung vor dem Abdunkeln: zum Zurückstellen
var schleier: ColorRect
var ebene: CanvasLayer
var t := 0.0
var lampe_basis := Vector3.ZERO
var lampe_alt := {}
var augen_t := 0.0

static func einhaengen(g: Node) -> Dunkel:
	var d := Dunkel.new()
	d.name = "Dunkel"
	d.game = g
	g.add_child(d)
	return d

# die Stufe der gebauten Karte: Grüfte der Stunden „stunde“, Freiland nichts
static func stufe_der(k: Karte) -> String:
	return "stunde" if k != null and k.indoor else ""

func setzen(s: String) -> void:
	if s == stufe:
		return
	if stufe != "":
		_zurueck()
	stufe = s
	if s == "":
		_schleier_an(false)
		Bildrate.schatten(game)
		return
	var env: Environment = game.env
	var moon: DirectionalLight3D = game.moon
	vorher = {"amb_e": env.ambient_light_energy, "amb": env.ambient_light_color, "fog": env.fog_light_color,
		"fog_d": env.fog_density, "bg": env.background_color, "moon": moon.light_energy, "moon_s": moon.shadow_enabled,
		"fill": _fill_energie()}
	var gruft := s == "gruft"
	# Grundlicht: in den Grüften der Stunden ein Drittel, in der Nebengruft fast nichts; der Rest kommt aus der Laterne
	# Nebengruft: 0,21 war auf den Fotos jenseits der Laterne fast schwarz (Bildhelligkeit 2 %): Man soll Mauern und
	# Gegner als Umriss ahnen, nicht raten (30.11.)
	env.ambient_light_energy = vorher.amb_e * (0.45 if gruft else 0.4)
	env.ambient_light_color = (vorher.amb as Color).lerp(Color(0.32, 0.36, 0.55), 0.35)
	# Nebel in der Farbe der Finsternis: Was weiter weg ist, sinkt ins Schwarze (Umrisse statt Raum)
	env.fog_light_color = Color(0.012, 0.01, 0.014) if gruft else (vorher.fog as Color).darkened(0.55)
	env.fog_density = 0.010 if gruft else 0.011
	env.background_color = Color(0.004, 0.003, 0.005)
	moon.light_energy = 0.0 if gruft else vorher.moon * 0.35
	moon.shadow_enabled = not gruft and vorher.moon_s
	_fill_setzen(vorher.fill * (0.4 if gruft else 0.6))
	_laterne(true)
	_schleier_an(not game.low_gfx)
	Bildrate.schatten(game)   # in der Gruft wirft nur die Laterne Schatten (bildrate.gd)

func _zurueck() -> void:
	var env: Environment = game.env
	if vorher.is_empty():
		return
	env.ambient_light_energy = vorher.amb_e
	env.ambient_light_color = vorher.amb
	env.fog_light_color = vorher.fog
	env.fog_density = vorher.fog_d
	env.background_color = vorher.bg
	game.moon.light_energy = vorher.moon
	game.moon.shadow_enabled = vorher.moon_s
	_fill_setzen(vorher.fill)
	_laterne(false)
	vorher = {}
	Bildrate.schatten(game)

# die Aufhellung von der Kameraseite (main.gd › _build_env, ohne Namen): das zweite Richtungslicht
func _fill() -> DirectionalLight3D:
	for c in game.get_children():
		if c is DirectionalLight3D and c != game.moon:
			return c
	return null

func _fill_energie() -> float:
	var f := _fill()
	return f.light_energy if f else 0.0

func _fill_setzen(e: float) -> void:
	var f := _fill()
	if f:
		f.light_energy = e

# Die Laterne: im Dunkeln hängt sie tiefer und seitlich an der Hand (lange Schatten), fällt weicher ab und
# leuchtet etwas kräftiger, damit der Kreis um die Figur warm und deutlich bleibt.
func _laterne(an: bool) -> void:
	var h: Hero = game.hero
	if h == null or h.lantern == null:
		return
	var l: OmniLight3D = h.lantern
	if an:
		if lampe_alt.is_empty():
			lampe_alt = {"pos": l.position, "att": l.omni_attenuation}
		lampe_basis = Vector3(0.55, 2.3, 0.35)
		# steiler Abfall: hell an der Figur, weich auslaufend statt einer hellen Scheibe mit harter Kante
		l.omni_attenuation = 2.1
		h.laterne_kraft = 2.5 if stufe == "gruft" else 1.5
	elif not lampe_alt.is_empty():
		l.position = lampe_alt.pos
		l.omni_attenuation = lampe_alt.att
		h.laterne_kraft = 1.0
		lampe_alt = {}

func _schleier_an(an: bool) -> void:
	if an and schleier == null:
		ebene = CanvasLayer.new()
		ebene.layer = 0   # über der Welt, unter der Leiste (hud.gd liegt auf Ebene 1)
		add_child(ebene)
		schleier = ColorRect.new()
		schleier.set_anchors_preset(Control.PRESET_FULL_RECT)
		schleier.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = SCHLEIER
		var m := ShaderMaterial.new()
		m.shader = sh
		schleier.material = m
		ebene.add_child(schleier)
	if schleier:
		schleier.visible = an
		if an:
			var m: ShaderMaterial = schleier.material
			m.set_shader_parameter("kraft", 0.72 if stufe == "gruft" else 0.42)
			m.set_shader_parameter("innen", 0.2 if stufe == "gruft" else 0.3)
			m.set_shader_parameter("aussen", 0.66 if stufe == "gruft" else 0.85)

func _process(delta: float) -> void:
	if stufe == "" or game == null or game.hero == null:
		return
	t += delta
	var h: Hero = game.hero
	if schleier and schleier.visible == bool(game.low_gfx):
		_schleier_an(not game.low_gfx)
	# die Laterne schwingt mit dem Schritt: ein wenig vor und zurück, ein wenig zur Seite
	if not lampe_alt.is_empty() and h.lantern:
		var v: Vector3 = h.velocity
		var lauf := clampf(Vector2(v.x, v.z).length() / 6.0, 0.0, 1.0)
		var sw := sin(t * 7.0) * 0.16 * lauf + sin(t * 1.3) * 0.04
		var nach := -Vector3(v.x, 0, v.z) * 0.035
		h.lantern.position = lampe_basis + Vector3(sw, absf(sin(t * 7.0)) * 0.05 * lauf, sw * 0.5) + nach
	# der Schleier folgt der Figur auf dem Bildschirm
	if schleier and schleier.visible and game.cam:
		var vp := get_viewport()
		var sp: Vector2 = game.cam.unproject_position(h.global_position + Vector3(0, 1.0, 0))
		var gr: Vector2 = vp.get_visible_rect().size
		(schleier.material as ShaderMaterial).set_shader_parameter("mitte", sp / gr)
	augen_t -= delta
	if augen_t <= 0.0:
		augen_t = 0.5
		if not game.low_gfx:
			for f in game.foes:
				if is_instance_valid(f) and not f.has_meta("augen") and f.kind != "boss" and f.state != Foe.St.DEAD:
					augen(f)

# Glimmende Augen: zwei winzige Punkte am Kopf, die auch im Finstern leuchten. So sieht man ein Rudel, bevor man es sieht.
static func augen(f: Foe) -> void:
	f.set_meta("augen", true)
	var col: Color = AUGEN_FARBE.get(f.typ, Color(2.6, 1.0, 0.4))
	if f.elite != "":
		col = Color(3.2, 0.35, 0.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	var sm := SphereMesh.new()
	sm.radius = 0.028
	sm.height = 0.05
	sm.radial_segments = 6
	sm.rings = 3
	var paar := Node3D.new()
	for s in [-1.0, 1.0]:
		var a := MeshInstance3D.new()
		a.mesh = sm
		a.material_override = m
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.position = Vector3(0.045 * s, 0.0, 0.0)
		paar.add_child(a)
	if f.skel and f.skel.find_bone("head") >= 0:
		paar.position = Vector3(0, 0.09, 0.11)
		f.attach("head", paar)
	elif f.model:
		paar.position = Vector3(0, 0.6, 0.25)
		f.model.add_child(paar)
	else:
		f.add_child(paar)
		paar.position = Vector3(0, 1.4, 0.2)
	f.set_meta("augen_n", paar)
