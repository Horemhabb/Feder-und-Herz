// Pflanzen (4.4): ein Shader für Palmen, Tamarisken, Akazien, Sträucher. Rinde und Laub kommen aus einer Tafel
// (textures/pflanzen_tafel.webp, gemalt von tools/pflanzen_tafel.py), Blätter mit Durchsicht (Alpha-Schnitt).
// Der Wind bewegt die Punkte: wie weit, sagt die Farbe jedes Punkts (pflanzen.gd):
//   COLOR.r  Biegung (0 am Stammfuß … 1 an der Wedelspitze): die ganze Pflanze wiegt sich langsam
//   COLOR.g  Flattern: einzelne Blätter zittern schnell und klein
//   COLOR.b  dürr: Farbe zum Braun der alten Wedel hin
//   COLOR.a  Licht: innen im Laub dunkler (Eigenschatten der Krone)
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D tafel : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind = 1.0;          // 0 = still (niedrige Grafik bleibt beweglich, kostet fast nichts)
uniform float schnitt = 0.42;
uniform vec3 duerr : source_color = vec3(0.55, 0.42, 0.24);
// Kein „instance uniform“ (4.6.4): Im Browser (WebGL) blieb es bei null, die Pflanzen waren ganz schwarz.

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = o.x * 0.37 + o.z * 0.53;
	float b = COLOR.r;
	float f = COLOR.g;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Böen: langsames Wiegen mit einer zweiten, schnelleren Welle; die Richtung dreht sich kaum
	float boe = 0.65 + 0.35 * sin(TIME * 0.23 + ph * 0.2);
	float s = sin(TIME * 0.85 + ph) * 0.65 + sin(TIME * 1.9 + ph * 1.7) * 0.25;
	vec3 weg = vec3(0.92, 0.0, 0.38) * s * b * 0.16 * boe;
	weg.y -= abs(s) * b * b * 0.04;
	weg += vec3(sin(TIME * 5.7 + wp.x * 3.1 + wp.y * 2.3), 0.6 * sin(TIME * 7.1 + wp.z * 2.9), cos(TIME * 6.3 + wp.z * 3.3 + wp.y)) * f * 0.03 * boe;
	weg *= wind;
	// in die Lage des Körpers zurück (gleichmäßige Größe)
	float s2 = dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * weg) / max(s2, 0.0001);
}

void fragment() {
	vec4 c = texture(tafel, UV);
	vec3 col = c.rgb;
	col = mix(col, duerr * (0.7 + 0.5 * c.g), COLOR.b);
	ALBEDO = col * mix(0.45, 1.0, COLOR.a);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = schnitt;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Licht, das durch die Blätter scheint
	BACKLIGHT = vec3(0.22, 0.26, 0.12) * c.a * (1.0 - COLOR.b * 0.6);
}
