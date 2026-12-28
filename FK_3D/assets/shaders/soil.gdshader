shader_type spatial;
// Ackerfurchen (rendering/FieldPlants.gd): Farbe aus den Eckpunkten, im Winter Schnee auf den Kämmen
global uniform float season_snow;

void fragment() {
	vec3 c = COLOR.rgb;
	float kamm = smoothstep(0.32, 0.46, c.r);
	if (!OUTPUT_IS_SRGB) c = c * c * (0.55 + 0.45 * c);      // sRGB-Töne nach linear. Browser und Handy rechnen gleich in sRGB, dort wären die Felder fast schwarz
	ALBEDO = mix(c, vec3(0.88, 0.92, 0.98), season_snow * mix(0.35, 0.9, kamm));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
