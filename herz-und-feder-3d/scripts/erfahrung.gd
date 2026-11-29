class_name Erfahrung extends Control
# Erfahrungsbalken über der Fähigkeitenleiste (4.3.5, Befund A3): schmale goldene Leiste mit Kerben je Zehntel,
# links ein Siegel mit der Stufe. Die Füllung läuft dem Wert sichtbar nach; jeder Gewinn blitzt am Ende der Füllung
# auf, beim Aufstieg läuft sie voll, glüht und beginnt von vorn. Maus darüber (oder antippen): Zahlen.
# Sind Fähigkeitenpunkte frei, atmet das Siegel leise.

const GOLD := Color("d9a440")
const GOLD_HELL := Color("f6dc9a")
const GOLD_DUNKEL := Color("6b4a1a")
const RAND := Color("c9a04a")
const SIEGEL_R := 15.0

var schrift: FontFile
var schrift_fett: FontFile
var gezeigt := 0.0        # was die Füllung gerade zeigt (0 bis 1)
var ziel := 0.0
var lvl_alt := -1
var xp_alt := -1.0
var blitz := 0.0          # Aufleuchten nach einem Gewinn (1 bis 0)
var blitz_von := 0.0      # wo das gewonnene Stück beginnt
var aufstieg_t := 0.0     # nach einem Aufstieg: erst voll laufen, dann von vorn
var zahlen_t := 0.0       # Zahlen sichtbar (Antippen: einige Sekunden)
var ueber := false
var punkte := 0
var t := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(0, 26)
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func(): ueber = true)
	mouse_exited.connect(func(): ueber = false)
	gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch and ev.pressed:
			zahlen_t = 3.5)

func anteil() -> float:
	return clampf(Spiel.xp / maxf(1.0, float(Daten.xp_need(Spiel.lvl))), 0.0, 1.0)

# aus hud.refresh: Werte nachsehen
func pruefen(freie_punkte: int) -> void:
	punkte = freie_punkte
	var a := anteil()
	if lvl_alt < 0:
		lvl_alt = Spiel.lvl
		xp_alt = Spiel.xp
		gezeigt = a
		ziel = a
		return
	if Spiel.lvl > lvl_alt:
		# Aufstieg: erst bis zum Ende laufen, dann leer von vorn
		lvl_alt = Spiel.lvl
		xp_alt = Spiel.xp
		blitz_von = gezeigt
		ziel = 1.0
		aufstieg_t = 0.9
		blitz = 1.0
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
	zahlen_t = maxf(0.0, zahlen_t - delta)
	if absf(vorher - gezeigt) > 0.0001 or blitz > 0.0 or punkte > 0 or ueber or zahlen_t > 0.0 or aufstieg_t > 0.0:
		queue_redraw()

func _draw() -> void:
	var w := size.x
	var mitte := size.y / 2.0
	var h := 10.0
	var x0 := SIEGEL_R * 2.0 - 4.0
	var bahn := Rect2(x0, mitte - h / 2.0, w - x0 - 4.0, h)
	# Bahn: dunkel vertieft, Goldkante
	draw_rect(bahn.grow(2.0), Color(0, 0, 0, 0.55))
	draw_rect(bahn, Color(0.05, 0.035, 0.03, 0.92))
	# Füllung: Gold mit hellem Rand oben und dunklem unten
	var fw := bahn.size.x * gezeigt
	if fw > 0.5:
		var f := Rect2(bahn.position, Vector2(fw, h))
		draw_rect(f, GOLD)
		draw_rect(Rect2(f.position, Vector2(fw, 2.0)), GOLD_HELL)
		draw_rect(Rect2(f.position + Vector2(0, h - 2.0), Vector2(fw, 2.0)), GOLD_DUNKEL)
		# das gewonnene Stück leuchtet nach
		if blitz > 0.0:
			var bx := bahn.position.x + bahn.size.x * minf(blitz_von, gezeigt)
			var gewonnen := Rect2(bx, bahn.position.y, bahn.position.x + fw - bx, h)
			draw_rect(gewonnen, Color(1.0, 0.97, 0.8, 0.75 * blitz))
			var spitze := Vector2(bahn.position.x + fw, mitte)
			for i in 3:
				draw_circle(spitze, (5.0 + i * 5.0) * (0.6 + blitz * 0.6), Color(1.0, 0.85, 0.45, 0.22 * blitz / float(i + 1)))
	# Kerben je Zehntel
	for i in range(1, 10):
		var kx := bahn.position.x + bahn.size.x * i / 10.0
		draw_line(Vector2(kx, bahn.position.y + 1.0), Vector2(kx, bahn.end.y - 1.0), Color(0, 0, 0, 0.55), 1.0)
	draw_rect(bahn, RAND, false, 1.0)
	# Siegel mit der Stufe; atmet, wenn Punkte frei sind
	var sm := Vector2(SIEGEL_R, mitte)
	var puls := 0.5 + 0.5 * sin(t * 3.2) if punkte > 0 else 0.0
	if punkte > 0:
		draw_circle(sm, SIEGEL_R + 4.0 + puls * 3.0, Color(1.0, 0.8, 0.35, 0.18 + puls * 0.2))
	draw_circle(sm, SIEGEL_R + 1.5, Color(0, 0, 0, 0.6))
	draw_circle(sm, SIEGEL_R, Color(0.09, 0.06, 0.04))
	draw_arc(sm, SIEGEL_R - 1.0, 0.0, TAU, 32, RAND.lerp(GOLD_HELL, puls), 2.0, true)
	draw_arc(sm, SIEGEL_R - 4.0, 0.0, TAU, 32, Color(GOLD_DUNKEL, 0.8), 1.0, true)
	if schrift_fett:
		var s := str(Spiel.lvl)
		var gr := 17
		var tw := schrift_fett.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
		var p := sm + Vector2(-tw.x / 2.0, gr * 0.36)
		draw_string_outline(schrift_fett, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 4, Color(0, 0, 0, 0.9))
		draw_string(schrift_fett, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, GOLD_HELL)
	# Zahlen über der Bahn
	if (ueber or zahlen_t > 0.0) and schrift:
		var need := Daten.xp_need(Spiel.lvl)
		var z := "Stufe %d  ·  %d / %d Erfahrung  ·  %d %%" % [Spiel.lvl, int(Spiel.xp), need, int(anteil() * 100.0)]
		var gr := 15
		var tw := schrift.get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
		var p := Vector2(bahn.position.x + (bahn.size.x - tw.x) / 2.0, mitte + gr * 0.35)   # auf der Bahn: darüber steht die Waage
		draw_string_outline(schrift, p, z, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 5, Color(0, 0, 0, 0.95))
		draw_string(schrift, p, z, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, GOLD_HELL)
