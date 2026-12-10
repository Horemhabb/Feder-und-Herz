class_name Erfahrung extends Control
# Erfahrungsbalken über der Fähigkeitenleiste (4.3.5, Befund A3): schmale goldene Leiste mit Kerben je Zehntel,
# links ein Siegel mit der Stufe. Die Füllung läuft dem Wert sichtbar nach; jeder Gewinn blitzt am Ende der Füllung
# auf, beim Aufstieg läuft sie voll, glüht und beginnt von vorn.
# Seit 4.7 liegt die Bahn ohne Lücke auf der Oberkante der Platte. Die Zahlen stehen nicht mehr winzig im Balken:
# Sie kommen unter der Maus, nach dem Antippen und drei Sekunden nach einem Aufstieg, auf einem dunklen Schild.
# Sind Fähigkeitenpunkte frei, sitzt am rechten Ende ein rundes Goldsiegel mit ihrer Zahl und atmet in Laternenlicht
# (anklicken öffnet den Baum: die Fläche dafür legt die Oberfläche darüber, hud.gd › punkt_siegel).

const GOLD := Color("d9a440")
const GOLD_HELL := Color("f6dc9a")
const GOLD_DUNKEL := Color("6b4a1a")
const RAND := Color("c9a04a")
const LICHT := Color("ffc96b")
const NACHT := Color("07080f")
const SIEGEL_R := 15.0
const PUNKT_R := 14.0
const HOEHE := 20.0      # Fläche; die Bahn liegt an ihrem unteren Rand, direkt auf der Platte
const BAHN := 10.0
const RAND_X := 26.0     # so weit stehen die Papyrusdolden der Platte über: Bahn und Siegel sitzen über dem Leder

var schrift: Font
var schrift_fett: Font
var schrift_zahl: Font
var gezeigt := 0.0        # was die Füllung gerade zeigt (0 bis 1)
var ziel := 0.0
var lvl_alt := -1
var xp_alt := -1.0
var blitz := 0.0          # Aufleuchten nach einem Gewinn (1 bis 0)
var blitz_von := 0.0      # wo das gewonnene Stück beginnt
var aufstieg_t := 0.0     # nach einem Aufstieg: erst voll laufen, dann von vorn
var zahlen_t := 0.0       # Zahlen sichtbar (Antippen, Aufstieg: einige Sekunden)
var ruhe_zahlen := false  # die Herzwaage zeigt gerade ihr Wort an derselben Stelle: so lange schweigen die Zahlen
var siegel_blitz := 0.0   # das Punktesiegel leuchtet kurz auf (der Funke des Aufstiegs kommt an)
var ueber := false
var punkte := 0
var t := 0.0
var skal := 1.0:          # Verkleinerung der Leiste: die Schrift bleibt über der Untergrenze (Zier.gr)
	set(v):
		if v != skal:
			skal = v
			queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(0, HOEHE)
	mouse_filter = Control.MOUSE_FILTER_PASS
	z_index = 1   # Siegel und Schild ragen über die Platte darunter
	mouse_entered.connect(func(): ueber = true)
	mouse_exited.connect(func(): ueber = false)
	gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch and ev.pressed:
			zahlen_t = 3.5)

func anteil() -> float:
	return clampf(Spiel.xp / maxf(1.0, float(Daten.xp_need(Spiel.lvl))), 0.0, 1.0)

# Größen der Schrift (für den Spieltest: nichts unter der Untergrenze)
func zahlen_gr() -> int:
	return Zier.gr(15, skal)

func siegel_gr() -> int:
	return Zier.gr(17, skal)

# Mitte des Punktesiegels am rechten Ende (hud.gd legt die Klickfläche darüber)
func punkt_mitte() -> Vector2:
	return Vector2(size.x - RAND_X - PUNKT_R, size.y - BAHN / 2.0)

func zahlen_sichtbar() -> bool:
	return (ueber or zahlen_t > 0.0) and not ruhe_zahlen

# aus hud.refresh: Werte nachsehen
func pruefen(freie_punkte: int) -> void:
	if freie_punkte != punkte:
		queue_redraw()   # auch beim Fallen auf 0: sonst bliebe das Siegel stehen (Gegenprüfung S5)
	punkte = freie_punkte
	var a := anteil()
	if lvl_alt < 0:
		lvl_alt = Spiel.lvl
		xp_alt = Spiel.xp
		gezeigt = a
		ziel = a
		return
	if Spiel.lvl > lvl_alt:
		# Aufstieg: erst bis zum Ende laufen, dann leer von vorn; drei Sekunden lang stehen die Zahlen
		lvl_alt = Spiel.lvl
		xp_alt = Spiel.xp
		blitz_von = gezeigt
		ziel = 1.0
		aufstieg_t = 0.9
		blitz = 1.0
		zahlen_t = maxf(zahlen_t, 3.0)
	elif Spiel.xp > xp_alt + 0.001:
		blitz_von = gezeigt
		xp_alt = Spiel.xp
		ziel = a
		blitz = 1.0
	elif Spiel.xp < xp_alt:
		xp_alt = Spiel.xp
		ziel = a
		gezeigt = a

func _process(delta: float) -> void:
	t += delta
	var vorher := gezeigt
	if aufstieg_t > 0.0:
		aufstieg_t -= delta
		gezeigt = move_toward(gezeigt, 1.0, delta * 2.5)
		if aufstieg_t <= 0.0:
			gezeigt = 0.0
			blitz_von = 0.0
			ziel = anteil()
	else:
		gezeigt = move_toward(gezeigt, ziel, delta * maxf(0.25, absf(ziel - gezeigt) * 3.0))
	blitz = maxf(0.0, blitz - delta * 1.1)
	siegel_blitz = maxf(0.0, siegel_blitz - delta * 1.4)
	var zahlen_vorher := zahlen_t
	zahlen_t = maxf(0.0, zahlen_t - delta)
	if absf(vorher - gezeigt) > 0.0001 or blitz > 0.0 or punkte > 0 or ueber or zahlen_vorher > 0.0 or aufstieg_t > 0.0:
		queue_redraw()

func _draw() -> void:
	var w := size.x
	var mitte := size.y - BAHN / 2.0
	var x0 := RAND_X + SIEGEL_R * 2.0 - 4.0
	var bahn := Rect2(x0, size.y - BAHN, w - x0 - RAND_X - 2.0, BAHN)
	# Bahn: dunkel vertieft, Goldkante
	draw_rect(bahn.grow(2.0), Color(0, 0, 0, 0.55))
	draw_rect(bahn, Color(0.05, 0.035, 0.03, 0.92))
	# Füllung: Gold mit hellem Rand oben und dunklem unten
	var fw := bahn.size.x * gezeigt
	if fw > 0.5:
		var f := Rect2(bahn.position, Vector2(fw, BAHN))
		draw_rect(f, GOLD)
		draw_rect(Rect2(f.position, Vector2(fw, 2.0)), GOLD_HELL)
		draw_rect(Rect2(f.position + Vector2(0, BAHN - 2.0), Vector2(fw, 2.0)), GOLD_DUNKEL)
		# das gewonnene Stück leuchtet nach
		if blitz > 0.0:
			var bx := bahn.position.x + bahn.size.x * minf(blitz_von, gezeigt)
			var gewonnen := Rect2(bx, bahn.position.y, bahn.position.x + fw - bx, BAHN)
			draw_rect(gewonnen, Color(1.0, 0.97, 0.8, 0.75 * blitz))
			var spitze := Vector2(bahn.position.x + fw, mitte)
			for i in 3:
				draw_circle(spitze, (5.0 + i * 5.0) * (0.6 + blitz * 0.6), Color(1.0, 0.85, 0.45, 0.22 * blitz / float(i + 1)))
	# Kerben je Zehntel
	for i in range(1, 10):
		var kx := bahn.position.x + bahn.size.x * i / 10.0
		draw_line(Vector2(kx, bahn.position.y + 1.0), Vector2(kx, bahn.end.y - 1.0), Color(0, 0, 0, 0.55), 1.0)
	draw_rect(bahn, RAND, false, 1.0)
	# Siegel mit der Stufe
	var sm := Vector2(RAND_X + SIEGEL_R, mitte)
	draw_circle(sm, SIEGEL_R + 1.5, Color(0, 0, 0, 0.6))
	draw_circle(sm, SIEGEL_R, Color(0.09, 0.06, 0.04))
	draw_arc(sm, SIEGEL_R - 1.0, 0.0, TAU, 32, RAND, 2.0, true)
	draw_arc(sm, SIEGEL_R - 4.0, 0.0, TAU, 32, Color(GOLD_DUNKEL, 0.8), 1.0, true)
	if schrift_fett:
		_mittig(schrift_fett, sm, str(Spiel.lvl), siegel_gr(), GOLD_HELL, Color(0, 0, 0, 0.9), 4)
	# freie Punkte: rundes Goldsiegel mit der Zahl am rechten Ende, atmet in Laternenlicht
	if punkte > 0:
		var pm := punkt_mitte()
		var puls := 0.5 + 0.5 * sin(t * 3.2)
		var hell := maxf(puls, siegel_blitz)
		for i in 3:
			draw_circle(pm, PUNKT_R + 3.0 + i * 3.5 + hell * 3.0, Color(LICHT, (0.16 + 0.2 * hell) / float(i + 1)))
		draw_circle(pm, PUNKT_R + 1.5, Color(0, 0, 0, 0.7))
		draw_circle(pm, PUNKT_R, GOLD.lerp(GOLD_HELL, 0.25 + 0.45 * hell))
		draw_arc(pm, PUNKT_R - 1.0, 0.0, TAU, 32, GOLD_DUNKEL, 1.5, true)
		draw_arc(pm, PUNKT_R - 3.5, PI * 1.05, PI * 1.6, 12, Color(1.0, 0.97, 0.85, 0.85), 1.5, true)
		var zf: Font = schrift_zahl if schrift_zahl else schrift
		if zf:
			_mittig(zf, pm, str(punkte), siegel_gr(), NACHT, Color(1.0, 0.95, 0.8, 0.55), 2)
	# Zahlen: dunkles Schild mitten auf der Bahn (unter der Maus, nach dem Antippen, nach einem Aufstieg)
	if zahlen_sichtbar() and schrift:
		var need := Daten.xp_need(Spiel.lvl)
		var z := "Stufe %d  ·  %d / %d Erfahrung  ·  %d %%" % [Spiel.lvl, int(Spiel.xp), need, int(anteil() * 100.0)]
		var gr := zahlen_gr()
		var tw := schrift.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
		var m := Vector2(bahn.position.x + bahn.size.x / 2.0, mitte)
		var schild := Rect2(m - Vector2(tw.x / 2.0 + 12.0, gr * 0.5 + 5.0), Vector2(tw.x + 24.0, gr + 10.0))
		draw_rect(schild, Color(NACHT, 0.92))
		draw_rect(schild, Color(GOLD_DUNKEL, 0.9), false, 1.0)
		_mittig(schrift, m, z, gr, GOLD_HELL, Color(0, 0, 0, 0.9), 3)

# Text mittig um einen Punkt (waagrecht und nach der Höhe der Ziffern)
func _mittig(f: Font, um: Vector2, s: String, gr: int, farbe: Color, rand: Color, rand_px: int) -> void:
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
	var p := Vector2(um.x - tw.x / 2.0, um.y + (f.get_ascent(gr) - f.get_descent(gr)) / 2.0 - gr * 0.04)
	if rand_px > 0:
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, rand_px, rand)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, farbe)
