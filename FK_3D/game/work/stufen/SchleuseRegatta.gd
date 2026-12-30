extends Fassung
## Schleuse ab Stufe 5: Papierbootregatta. Das goldene Boot durch die Bojentore lenken und den Steinen ausweichen. Es gleitet nach, also früh lenken.

const TIEFE: float = 0.34
const Y: float = 0.52
const BUG: float = -0.55
const TEMPO: float = 0.72
var z: float = 0.0
var vz: float = 0.0
var sachen: Array = []                          # {n, x, z, tor}
var _boot: Node3D = null
var _gischt: CPUParticles3D = null
var _glanz: CPUParticles3D = null
var _wellen: Array = []
var _laut: float = 0.0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.55, 0.0); feld_kamera = Vector3(0.0, 1.75, 1.75); feld_breite = 1.1

func titel() -> String: return "Papierbootregatta"
func unterbau() -> void: quader(Vector3(2.3, 1.3, 0.84), Color("8d857c"), Vector3(0, -0.66, 0))
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: Boot lenken. Zwischen den Bojen hindurch, an den Steinen vorbei"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": false, "t": 13.0, "v": 5.0, "s": [
	["s", "Das goldene Boot fährt im Kanal. Von rechts kommen Bojentore und Steine."],
	["m", "Nach oben und unten: Lenk das Boot mitten durch die roten Bojen und an den Steinen vorbei."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(20, 5); _wort = "Leinen los!"; blick(Vector3(0.0, 1.66, 1.62), Vector3(0.0, 0.50, 0.02))
	quader(Vector3(2.5, 0.03, 0.98), Color("3f9fd0"), Vector3(0, Y - 0.05, 0), null, 0.08); quader(Vector3(2.5, 0.50, 0.94), Color("a39b90"), Vector3(0, 0.21, 0))
	for s in [-1, 1]: quader(Vector3(2.56, 0.12, 0.09), Color("b5a999"), Vector3(0, Y - 0.01, s * 0.52)); quader(Vector3(2.58, 0.025, 0.12), Color("d9b25a"), Vector3(0, Y + 0.06, s * 0.52))
	for i in 9: _wellen.append(quader(Vector3(0.14, 0.006, 0.016), Color("bfe6f7"), Vector3(zufall.randf_range(-1.2, 1.2), Y - 0.032, zufall.randf_range(-0.42, 0.42)), null, 0.3))
	_boot = teil("Papierboot"); _boot.scale = Vector3.ONE * 0.95; _gischt = funken(Color("e6f7fd"), Vector3.ZERO, 26, 0.016); _gischt.direction = Vector3(-1, 0.6, 0); _gischt.emitting = true; _glanz = splitter(Color("ffe08a"), Vector3.ZERO, 20, 0.02)
	for n in _boot.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_override = stoff(Color("ffcf4d"), 0.12)
	var x: float = 1.5; var alt: float = 0.0
	for i in anzahl:
		var tor: bool = i % 3 != 2; var hin: float = zufall.randf_range(-TIEFE, TIEFE) if tor else alt
		if tor and absf(hin - alt) < 0.14: hin = -signf(alt if alt != 0.0 else 1.0) * zufall.randf_range(0.12, TIEFE)
		var k := Node3D.new(); add_child(k)
		if tor:
			for s in [-1, 1]: teil("Boje", k).position = Vector3(0, 0, s * 0.155)
		else: var f: Node3D = teil("Fels_%d" % (1 + i % 3), k); f.scale = Vector3.ONE * 0.55
		sachen.append({"n": k, "x": x, "z": clampf(hin, -TIEFE, TIEFE), "tor": tor}); alt = hin; x += 0.86

func schritt(dt: float) -> void:
	vz += ((-zeiger.y * TIEFE - z) * 34.0 - vz * 8.5) * dt; z = clampf(z + vz * dt, -0.42, 0.42)
	_boot.position = Vector3(BUG, Y - 0.03 + 0.006 * sin(zeit * 5.0), z); _boot.rotation = Vector3(vz * 0.25, -vz * 0.55, 0.04 * sin(zeit * 4.0)); _gischt.position = _boot.position + Vector3(-0.12, 0, 0)
	for w in _wellen: (w as Node3D).position.x = wrapf((w as Node3D).position.x - TEMPO * dt, -1.2, 1.2)
	_laut -= dt
	if _laut <= 0.0: _laut = 1.4; klang.emit("water", 1.1)
	for s in sachen:
		var alt: float = s["x"]; s["x"] = alt - TEMPO * dt; var n: Node3D = s["n"]; n.position = Vector3(s["x"], Y - 0.03 + 0.006 * sin(zeit * 3.0 + float(s["z"]) * 9.0), s["z"]); n.visible = absf(float(s["x"])) < 1.22
		if alt <= BUG or float(s["x"]) > BUG: continue
		nr += 1; var d: float = absf(z - float(s["z"]))
		if s["tor"]:
			var q: float = clampf(1.0 - (d - 0.085 * leicht) / 0.08, 0.0, 1.0); _punkte += q; _wort = "Mitten hindurch!" if q > 0.8 else "Tor verpasst"; klang.emit("bubble" if q > 0.5 else "rustle", 1.7)
			if q > 0.5: platzen(_glanz, n.position + Vector3(0, 0.1, 0))
		elif d > 0.14 / leicht: _punkte += 1.0; _wort = "Gut ausgewichen"
		else: _wort = "Rumms!"; vz = 1.6 * (signf(z - float(s["z"])) if d > 0.001 else 1.0); klang.emit("pick", 0.6)
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Im Ziel!"; platzen(_glanz, _boot.position + Vector3(0, 0.15, 0))
	abschluss(dt, 1.2)

func zug() -> Array:
	for s in sachen:
		if float(s["x"]) < BUG - 0.02: continue
		var hin: float = s["z"]
		if not s["tor"]: hin = hin - 0.24 if hin > 0.0 else hin + 0.24
		return [Vector2(0, -hin / TIEFE), false]
	return [zeiger, false]
