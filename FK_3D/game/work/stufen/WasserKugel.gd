extends Fassung
## Brunnen ab Stufe 5: Wasserkunst. Die Dampfpumpe mit demselben Hahn treibt jetzt eine Fontäne. Eine goldene Kugel tanzt auf der Fontäne. Der Zeiger bestimmt, wie hoch das Wasser springt. Durch alle Ringe!

const Z: float = 0.55
const TIEF: float = 0.62
const HOCH: float = 1.42
const TEMPO: float = 0.78
var h: float = 0.8
var v: float = 0.0
var ringe: Array = []                           # {n, x, h, durch}
var _kugel: Node3D = null
var _griff: Node3D = null
var _strahl: MeshInstance3D = null
var _tropfen: CPUParticles3D = null
var _glanz: CPUParticles3D = null
var _ton: int = 0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.92, Z); feld_kamera = Vector3(0.0, 1.15, 2.55); feld_breite = 1.0

func titel() -> String: return "Die tanzende Goldkugel"
func unterbau() -> void: teil("Brunnenring")
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: Fontäne höher oder niedriger. Die Goldkugel durch jeden Ring führen"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": false, "t": 12.0, "v": 5.0, "s": [
	["s", "Neu: Die Dampfpumpe treibt eine Fontäne, und eine goldene Kugel tanzt darauf. Von rechts schweben bunte Ringe heran."],
	["m", "Nach oben und unten: Es ist derselbe Hahn. Der Strahl springt höher oder niedriger. Die Kugel soll durch jeden Ring."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(18, 5); _wort = "Musik ab!"; blick(Vector3(0.0, 1.12, 2.45), Vector3(0.0, 0.92, Z))
	var b: Node3D = teil("Zierbrunnen"); b.position = Vector3(0, 0, Z); b.scale = Vector3.ONE * 0.8
	walze(0.30, 0.10, Color("d9d2c4"), Vector3(0, 0.05, Z)); walze(0.055, 0.40, Color("d9d2c4"), Vector3(0, 0.28, Z), null, 0.0, 0.035); walze(0.13, 0.03, Color("d9b25a"), Vector3(0, 0.46, Z), null, 0.0, 0.16)
	walze(0.13, 0.42, Color("b8794a"), Vector3(0.62, 0.24, Z - 0.05)); walze(0.14, 0.04, Color("d9b25a"), Vector3(0.62, 0.46, Z - 0.05)); walze(0.035, 0.28, Color("4b4f57"), Vector3(0.62, 0.60, Z - 0.05)); walze(0.035, 0.52, Color("b8794a"), Vector3(0.30, 0.10, Z + 0.10)).rotation.z = PI * 0.5
	_griff = Node3D.new(); _griff.position = Vector3(0.36, 0.17, Z + 0.14); add_child(_griff); quader(Vector3(0.20, 0.032, 0.032), Color("cf4a3e"), Vector3.ZERO, _griff)
	var df: CPUParticles3D = funken(Color("eef2f4"), Vector3(0.62, 0.78, Z - 0.05), 12, 0.05); df.gravity = Vector3(0, 0.5, 0); df.emitting = true
	_kugel = kugel(0.062, Color("ffcf4d"), Vector3.ZERO, null, 0.35)
	_strahl = walze(0.022, 1.0, Color("9fdcf5"), Vector3.ZERO, null, 0.25, 0.034)
	_tropfen = funken(Color("bfe9fa"), Vector3.ZERO, 40, 0.018); _tropfen.initial_velocity_min = 0.3; _tropfen.initial_velocity_max = 0.9; _tropfen.emitting = true
	_glanz = splitter(Color("ffe08a"), Vector3.ZERO, 22, 0.022)
	var x: float = 1.75; var alt: float = 1.0
	for i in anzahl:
		var hh: float = clampf(alt + (zufall.randf_range(0.16, 0.42) * (1.0 if zufall.randf() < 0.5 else -1.0)), TIEF + 0.05, HOCH - 0.05)
		if absf(hh - alt) < 0.10: hh = TIEF + HOCH - alt
		var n: MeshInstance3D = ring(0.150, 0.020, [Color("e58a7a"), Color("7fb7d8"), Color("8ccf8a"), Color("c79be8")][i % 4], Vector3.ZERO); n.rotation = Vector3(0, 0.45, PI * 0.5); ringe.append({"n": n, "x": x, "h": hh, "durch": false}); alt = hh; x += 1.02

func schritt(dt: float) -> void:
	var soll: float = lerpf(TIEF, HOCH, zeiger.y * 0.5 + 0.5); v += ((soll - h) * 95.0 - v * 15.0) * dt; h += v * dt
	_griff.rotation.z = zeiger.y * 0.8; _kugel.position = Vector3(0.012 * sin(zeit * 7.0), h, Z); _kugel.rotation.y += dt * 4.0; _strahl.position = Vector3(0, (0.46 + h - 0.05) * 0.5, Z); _strahl.scale.y = maxf(0.05, h - 0.51); _tropfen.position = Vector3(0, h - 0.05, Z)
	for r in ringe:
		var alt: float = r["x"]; r["x"] = alt - TEMPO * dt; var n: MeshInstance3D = r["n"]; n.position = Vector3(r["x"], float(r["h"]), Z); n.visible = float(r["x"]) < 1.5 and float(r["x"]) > -1.4
		if alt > 0.0 and float(r["x"]) <= 0.0:
			nr += 1; var q: float = clampf(1.0 - (absf(h - float(r["h"])) - 0.085 * leicht) / 0.07, 0.0, 1.0); _punkte += q
			if q > 0.5: _wort = "Hindurch!"; _ton += 1; klang.emit("anvil", [1.2, 1.35, 1.5, 1.8][_ton % 4]); platzen(_glanz, n.position); farbe(n, Color("ffd76a"))
			else: _wort = "Vorbei"; klang.emit("splash", 1.5)
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Bravo! Das ist Wasserkunst"; platzen(_glanz, _kugel.position)
	abschluss(dt, 1.4)

func zug() -> Array:
	for r in ringe:
		if float(r["x"]) > -0.02: return [Vector2(0, (float(r["h"]) - TIEF) / (HOCH - TIEF) * 2.0 - 1.0), false]
	return [zeiger, false]
