class_name Feuerlohn extends Node
# Lohn der Feuerschalen (4.3.5, Befund A5). Brennen alle Schalen einer Stunde, ist das ein Moment: Sie lodern
# nacheinander hoch auf, vom nächsten zum fernsten, Funken steigen, und ein Schriftzug sagt, was man bekommt.
#   1. Der Hüter verliert ein Stück seines Lebens (orte.gd › hueter_abzug); seine Leiste zeigt es später als
#      ausgegraute Kerbe mit Flammenzeichen (hud.gd › _marken_zeichnen).
#   2. Glut des Re: Schaden +10 % bis zum Ende der Stunde (Spiel.segen["re"], wirkt in Spiel.calc).
# Der Lohn steht vorher schon in der Aufgabenliste (lohn_text).

const SCHADEN := 0.1
const FARBE := Color(1.0, 0.62, 0.25)

var game: Node
var schalen: Array = []      # {torch (Eintrag in game.torches), e0, start}
var t := 0.0

static func lohn_text(orte: Node) -> String:
	var mehr: float = orte.hueter_abzug(orte.boss_weak + 1) - orte.hueter_abzug()
	var teile: Array = []
	if mehr > 0.001 and orte.game.boss != null:
		teile.append("Hüter −%d %% Leben" % int(round(mehr * 100.0)))
	teile.append("Schaden +%d %%" % int(SCHADEN * 100.0))
	return "Lohn: " + " · ".join(teile)

static func geben(g: Node, orte: Node, abzug: float) -> void:
	Spiel.segen["re"] = true
	Spiel.calc()
	g.hero.apply_stats()
	orte.dirty = true
	var n := Feuerlohn.new()
	n.game = g
	g.add_child(n)
	n._lodern(orte)
	var unter: Array = []
	if abzug > 0.001:
		unter.append("Der Hüter der Stunde verliert ein %s seines Lebens." % ("Fünftel" if absf(abzug - 0.2) < 0.01 else ("Zehntel" if absf(abzug - 0.1) < 0.01 else "Stück")))
	unter.append("Glut des Re: Schaden +%d %% bis zum Ende der Stunde." % int(SCHADEN * 100.0))
	g.hud.schriftzug("ALLE FEUERSCHALEN BRENNEN", "Das Licht des Re", unter, FARBE, 3.2, g.hud.herzwaage)

func _lodern(orte: Node) -> void:
	var hp: Vector3 = game.hero.global_position
	var liste: Array = []
	for s in orte.sites:
		if s.kind == "feuer":
			liste.append(s)
	liste.sort_custom(func(a, b): return (a.pos - hp).length() < (b.pos - hp).length())
	var i := 0
	for s in liste:
		var start := 0.15 * i
		i += 1
		for tc in game.torches:
			if is_instance_valid(tc.l) and tc.l.get_parent() == s.vis.n:
				schalen.append({"tc": tc, "e0": float(tc.get("e", 3.0)), "start": start, "pos": s.pos})
		var pos: Vector3 = s.pos
		get_tree().create_timer(start, false).timeout.connect(func():
			if not is_instance_valid(game):
				return
			Zierwelt.stoss(game, "goldstaub", pos + Vector3(0, 1.6, 0), 10 if game.low_gfx else 24, 0.9, FARBE, 5.0, 1.5, 1.4, 0.4)
			game.ring_fx(pos, 3.2, Color(FARBE, 0.8))
			game.sfx.play_at("feuer_an", pos, 0.1))
	game.sfx.play("segen", 0.02)
	game.shake = maxf(game.shake, 0.25)
	# auch um die Figur: ein Kreis aus Glut
	game.zeichen_fx(hp, 3.5, FARBE, "sonne")

func _process(delta: float) -> void:
	t += delta
	var offen := false
	for s in schalen:
		var lt: float = t - float(s.start)
		if lt < 0.0:
			offen = true
			continue
		# hoch auflodern (in 0,25 s auf das Dreifache), dann in zwei Sekunden zurück
		var k := clampf(lt / 0.25, 0.0, 1.0) if lt < 0.25 else clampf(1.0 - (lt - 0.25) / 2.0, 0.0, 1.0)
		s.tc.e = float(s.e0) * (1.0 + 2.0 * k)
		if lt < 2.3:
			offen = true
	if not offen:
		for s in schalen:
			s.tc.e = s.e0
		queue_free()
