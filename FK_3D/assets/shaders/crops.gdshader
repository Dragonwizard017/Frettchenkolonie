shader_type spatial;
render_mode cull_disabled;
// Getreide auf den Feldern (rendering/FieldPlants.gd). Ein Büschel für alles: Der Shader lässt es wachsen, reifen und im Wind wiegen.
// INSTANCE_CUSTOM: x = Wachstum 0..1 (unter 0 = nichts gesät), y = Reife 0..1, z = Zufall
// COLOR.r = 1 Halm und Ähre, 0 Blatt; COLOR.g = Höhe im Büschel 0..1; UV2 = Achse des Halms (die Ähre wird erst spät dick)
global uniform float season_snow;
varying vec3 farbe;
varying float oben;
varying float korn;

void vertex() {
	float g = INSTANCE_CUSTOM.x;
	float reif = INSTANCE_CUSTOM.y;
	float zufall = INSTANCE_CUSTOM.z;
	float dick = smoothstep(0.45, 0.95, g);
	VERTEX.xz = mix(VERTEX.xz, mix(UV2, VERTEX.xz, dick), COLOR.r);
	float hoch = g < 0.0 ? 0.0 : mix(0.24, 1.0, g);
	VERTEX.y *= hoch * mix(1.0, smoothstep(0.35, 0.8, g), COLOR.r);
	VERTEX.xz *= g < 0.0 ? 0.0 : mix(0.6, 1.0, sqrt(max(g, 0.0)));
	oben = COLOR.g;
	korn = COLOR.r;
	// Wind: Wellen laufen über das ganze Feld
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float welle = sin(TIME * 1.7 + w.x * 0.55 + w.z * 0.35 + zufall) + 0.5 * sin(TIME * 3.1 + w.z * 1.1 + zufall * 3.0);
	VERTEX.xz += vec2(0.045, 0.025) * welle * oben * oben * hoch;
	vec3 blatt = mix(vec3(0.26, 0.50, 0.12), vec3(0.52, 0.76, 0.22), oben);
	vec3 stroh = mix(vec3(0.74, 0.54, 0.18), vec3(1.0, 0.78, 0.28), oben);
	vec3 aehre = mix(vec3(0.52, 0.68, 0.24), vec3(1.0, 0.74, 0.22), reif);
	farbe = mix(mix(blatt, stroh, reif), aehre, COLOR.r * smoothstep(0.6, 0.75, oben)) * mix(0.88, 1.10, fract(zufall * 7.3));
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.55 * (1.0 - 0.6 * korn)));   // weiches Licht, keine harten Blattkanten
	vec3 c = farbe * mix(0.72, 1.0, oben);
	if (!OUTPUT_IS_SRGB) c = c * c * (0.55 + 0.45 * c);      // sRGB-Töne nach linear. Browser und Handy rechnen gleich in sRGB, dort wären die Felder fast schwarz
	ALBEDO = mix(c, vec3(0.88, 0.92, 0.98), season_snow * smoothstep(0.35, 0.9, oben) * 0.75);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
