class_name Webfilm extends RefCounted
# Videos im Browser als HTML-Video (4.6.3). Godot entschlüsselt Ogg Theora im WebAssembly ohne Threads auf dem
# Hauptstrang: das Titelvideo (1280 × 720) kostet im Browser 5 ms je Bild (gemessen in Chromium), ohne JIT 150 ms, das
# Tor im Auftakt (1600 × 900) 9 ms; dazu geht jedes Videobild als großes Bild an die Grafik. Der Browser kann dasselbe
# Video selbst abspielen, mit der Grafikkarte und auf eigenen Strängen: Es läuft auch dann flüssig weiter, wenn das
# Spiel gerade rechnet (die Stunde entsteht ja während des Auftakts).
# Darum liegt im Browser hinter der Spielfläche ein <video> (web/<name>.webm oder .mp4, neben der Seite), und das Spiel
# zeichnet mit durchsichtigem Hintergrund darüber. Ein Filmloch (unten) macht alles darunter Gezeichnete durchsichtig;
# darüber liegt zuerst das stehende Bild, bis der Film wirklich läuft, dann blendet es aus. Spielt der Browser nicht ab
# (Stromsparen, „weniger Bewegung“, „Daten sparen“), bleibt es beim stehenden Bild.
# Voraussetzung: project.godot › display/window/per_pixel_transparency/allowed.web (die Spielfläche bekommt einen
# Alphakanal; auf dem Rechner bleibt alles, wie es war, und Godot spielt die .ogv-Dateien).
# Einhängepunkte: titelbuehne.gd (_ready), szene.gd (_bild).

# Bild → [Film neben der Seite (webm und mp4), Länge in Sekunden]; entstanden aus ui/videos/<name>.ogv (BILDWERK.md 8)
const FILME := {"titel": ["titel", 9.6], "sz_auftakt_4": ["sz_auftakt_4", 8.28]}

static var _offen := 0   # so viele Filmlöcher gibt es gerade (die Spielfläche ist durchsichtig, solange eins da ist)

static func moeglich() -> bool:
	if not OS.has_feature("web") or "--ohne-webfilm" in OS.get_cmdline_user_args():
		return false
	# JavaScriptBridge gibt Wahrheitswerte nicht verlässlich als bool zurück: darum Worte. Entscheidend ist, ob die
	# Spielfläche wirklich einen Alphakanal bekam.
	var r = JavaScriptBridge.eval("(function(){try{var g=document.getElementById('canvas').getContext('webgl2');return (g&&g.getContextAttributes().alpha)?'ja':'nein';}catch(e){return 'Fehler '+e;}})()", true)
	return str(r) == "ja"

static func hat_film(bild: String) -> bool:
	return FILME.has(bild.get_file().get_basename())

static func laenge(bild: String) -> float:
	return float(FILME.get(bild.get_file().get_basename(), ["", 0.0])[1])

# Film schon laden lassen, bevor er gebraucht wird (Szene: beim Beginn, die Einstellung kommt später)
static func vorladen(bild: String) -> void:
	if not hat_film(bild) or not moeglich():
		return
	var name: String = FILME[bild.get_file().get_basename()][0]
	JavaScriptBridge.eval("""(function(){
		if (document.getElementById('hf_film_%s')) return;
		var v = document.createElement('video');
		v.id = 'hf_film_%s'; v.muted = true; v.playsInline = true; v.preload = 'auto';
		v.setAttribute('muted', ''); v.setAttribute('playsinline', '');
		v.style.cssText = 'position:fixed;left:0;top:0;width:1px;height:1px;opacity:0;pointer-events:none;z-index:0';
		[['%s.webm', 'video/webm'], ['%s.mp4', 'video/mp4']].forEach(function (q) {
			var s = document.createElement('source'); s.src = q[0]; s.type = q[1]; v.appendChild(s);
		});
		var c = document.getElementById('canvas');
		if (getComputedStyle(c).position === 'static') c.style.position = 'relative'; c.style.zIndex = '1';
		document.body.insertBefore(v, c);
	})()""" % [name, name, name, name], true)

# Filmloch für ein Bild (res://ui/titel.webp, res://ui/szenen/sz_auftakt_4.webp …), oder null: Dann spielt Godot
# selbst (Zier.video) oder es bleibt beim stehenden Bild.
#   bild_node  das stehende Bild, das ausblendet, sobald der Film läuft
#   fokus      Ausschnitt wie object-position in CSS (0,5 = Mitte)
#   ab         Startstelle in Sekunden (der Titel übernimmt sie von der Ladeseite), < 0: von vorn
#   tempo      Abspieltempo; schleife: von vorn, wenn zu Ende (sonst bleibt das letzte Bild)
static func loch(bild: String, bild_node: CanvasItem, schleife: bool, fokus := Vector2(0.5, 0.5), ab := -1.0, tempo := 1.0) -> Filmloch:
	if not hat_film(bild) or not moeglich():
		return null
	var name: String = FILME[bild.get_file().get_basename()][0]
	var id := "hf_film_" + name
	var ok = JavaScriptBridge.eval("""(function(){
		try {
			var alt = document.getElementById('film');
			// die Ladeseite hat ihre Quellen entfernt (weniger Bewegung, Daten sparen): dann auch hier kein Film
			if (alt && !alt.querySelector('source')) return 'Ladeseite ohne Film';
			var v = document.getElementById('%s');
			if (!v) {
				v = document.createElement('video');
				v.id = '%s';
				v.muted = true; v.playsInline = true; v.preload = 'auto';
				v.setAttribute('muted', ''); v.setAttribute('playsinline', ''); v.setAttribute('aria-hidden', 'true');
				v.disablePictureInPicture = true;
				[['%s.webm', 'video/webm'], ['%s.mp4', 'video/mp4']].forEach(function (q) {
					var s = document.createElement('source'); s.src = q[0]; s.type = q[1]; v.appendChild(s);
				});
				var c = document.getElementById('canvas');
				if (getComputedStyle(c).position === 'static') c.style.position = 'relative'; c.style.zIndex = '1';
				document.body.insertBefore(v, c);
			}
			v.style.cssText = 'position:fixed;left:0;top:0;width:100%%;height:100%%;object-fit:cover;object-position:%s%% %s%%;z-index:0;pointer-events:none;background:#05050a;transform-origin:50%% 50%%';
			v.loop = %s;
			v.playbackRate = %s;
			var ab = %s;
			if (ab < 0 && window.hfTitelZeit && '%s' === 'titel') ab = window.hfTitelZeit();
			if (ab > 0.01 && Math.abs(v.currentTime - ab) > 0.05) { try { v.currentTime = ab; } catch (e) {} }
			var p = v.play(); if (p && p.catch) p.catch(function () {});
			return 'ja';
		} catch (e) { return 'Fehler ' + e; }
	})()""" % [id, id, name, name, str(fokus.x * 100.0), str(fokus.y * 100.0), "true" if schleife else "false", str(tempo), str(ab), name], true)
	if str(ok) != "ja":
		Protokoll.schreib("WEBFILM %s aus (%s): stehendes Bild" % [name, str(ok)])
		return null
	Protokoll.schreib("WEBFILM %s: der Browser spielt den Film hinter der Spielfläche" % name)
	var l := Filmloch.new()
	l.id = id
	l.bild_node = bild_node
	return l

# Fläche, die alles darunter Gezeichnete (bei einer Szene das Schwarz, beim Titel Leiste, Kugeln und Karte des Spiels)
# durchsichtig macht: Dort liegt dann der Film. Geht sie, geht der Film mit.
class Filmloch extends ColorRect:
	var id := ""
	var bild_node: CanvasItem     # das stehende Bild darüber: blendet aus, sobald der Film läuft
	var laeuft := false           # der Film läuft und ist zu sehen
	var _t := 0.0

	func _init() -> void:
		name = "Filmloch"
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nrender_mode blend_disabled, unshaded;\nvoid fragment() { COLOR = vec4(0.0); }\n"
		var m := ShaderMaterial.new()
		m.shader = sh
		material = m
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _enter_tree() -> void:
		Webfilm._offen += 1
		get_viewport().transparent_bg = true

	func _exit_tree() -> void:
		Webfilm._offen -= 1
		if Webfilm._offen <= 0:
			Webfilm._offen = 0
			get_viewport().transparent_bg = false
		if OS.has_feature("web") and id != "":
			JavaScriptBridge.eval("(function(){var v=document.getElementById('%s');if(v){v.pause();v.remove();}})()" % id, true)

	# Läuft der Film, und sieht man ihn? Im Vollbild der Spielfläche (Godot stellt nur die Fläche selbst auf Vollbild)
	# liegt nichts dahinter: dann wieder das stehende Bild. Viermal je Sekunde gefragt.
	func _process(d: float) -> void:
		if id == "":
			return
		_t -= d
		if _t > 0.0:
			return
		_t = 0.25
		var r = JavaScriptBridge.eval("(function(){var v=document.getElementById('%s');var c=document.getElementById('canvas');return (v && !v.paused && v.readyState >= 3 && v.currentTime > 0 && document.fullscreenElement !== c)?'ja':'nein';})()" % id, true)
		var sicht := str(r) == "ja"
		if sicht == laeuft:
			return
		laeuft = sicht
		if bild_node and is_instance_valid(bild_node):
			create_tween().tween_property(bild_node, "modulate:a", 0.0 if sicht else 1.0, 0.5)

	# Kamerafahrt über den Film (wie szene.gd › _fahrt für eine Ebene mit dieser Tiefe): als CSS-Übergang, den der
	# Browser selbst flüssig zeichnet, auch wenn das Spiel gerade rechnet. von/nach: [Zoom, x, y] wie in szenen.gd,
	# Verlauf wie smoothstep (die Bézierkurve mit 1/3 und 2/3 ist genau smoothstep).
	func fahrt(von: Array, nach: Array, tiefe: float, dauer: float) -> void:
		if not OS.has_feature("web") or id == "":
			return
		var a := Filmloch.css(von, tiefe)
		var b := Filmloch.css(nach, tiefe)
		JavaScriptBridge.eval("(function(){var v=document.getElementById('%s');if(!v)return;v.style.transition='none';v.style.transform='%s';void v.offsetWidth;v.style.transition='transform %ss cubic-bezier(0.333,0,0.667,1)';v.style.transform='%s';})()" % [id, a, str(maxf(0.1, dauer)), b], true)

	static func css(f: Array, tiefe: float) -> String:
		var zt := 1.0 + (float(f[0]) - 1.0) * tiefe
		var rand := maxf(0.0, zt - 1.0) * 0.5
		return "translate(%s%%, %s%%) scale(%s)" % [str(float(f[1]) * rand * 100.0), str(float(f[2]) * rand * 100.0), str(zt)]
