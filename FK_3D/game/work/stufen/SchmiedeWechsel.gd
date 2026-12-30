extends Fassung
## Werkzeuge ab Stufe 2: Im Wechsel schmieden. Der Helfer schlägt auf eins, du auf zwei. Das Eisen wandert, der Takt wird schneller.

const N: int = 5
var folge: Array = []                           # {t, x}: deine Schläge
var stelle: int = 0
var _halb: float = 0.4
var _teile: Array = []
var _haemmer: Array = []
var _hieb: Array = [0.0, 0.0]
var _wo: int = 2
var _gehoert: int = -1
var _ring: MeshInstance3D = null
var _funken: CPUParticles3D = null
var _werke: int = 0

func titel() -> String: return "Im Wechsel schmieden"
func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: zur glühenden Stelle. [E]: genau zwischen zwei Schlägen deines Helfers zuschlagen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 16.0, "v": 9.0, "s": [
	["s", "Dein Helfer schlägt im festen Takt. Hör kurz hin: Kling ... kling ..."],
	["m", "Nach links und rechts: Halte deinen Hammer über die Stelle, die hell glüht."],
	["e", "[E] drücken, genau in der Mitte zwischen zwei Schlägen: Der Ring wird dann grün."]]}

func aufbauen() -> void:
	dauer = 60.0; blick(Vector3(0.0, 0.92, 1.18), Vector3(0.0, 0.10, 0.0)); _wort = "Hör auf den Takt"
	for i in N: _teile.append(quader(Vector3(0.142, 0.05, 0.13), Color("5a4a48"), Vector3(_x(i), 0.027, 0), null, 0.1))
	for i in 2: _haemmer.append(teil("Faeustel"))
	helfer(Vector3(-0.72, -0.50, -0.42), 0.95, "Forge", 3310)
	_ring = ring(0.085, 0.011, Color("ffc15e"), Vector3.ZERO); _funken = splitter(Color("ffc24a"), Vector3.ZERO, 26, 0.014); _funken.initial_velocity_max = 2.4
	anzahl = menge(26, 6); var t: float = 1.6; var x: int = 2; var takt: float = 1.06
	for i in anzahl:
		if i % 3 == 0 and i > 0: x = (x + zufall.randi_range(1, N - 1)) % N
		folge.append({"t": t, "x": x, "h": takt * 0.5}); takt = maxf(0.70, takt - 0.016); t += takt

func _x(i: int) -> float: return (i - 2) * 0.145

func schritt(dt: float) -> void:
	_pause -= dt
	for k in 2:
		_hieb[k] = move_toward(_hieb[k], 0.0, dt * 5.0); var s: float = sin(float(_hieb[k]) * PI); var i: int = feld(N) if k == 1 else _wo; var h: Node3D = _haemmer[k]
		h.position = h.position.lerp(Vector3(_x(i) + (0.02 if k == 1 else -0.02), 0.40 - 0.27 * s, 0.03 if k == 1 else -0.10), minf(1.0, dt * 20.0)); h.rotation = Vector3(0, -0.55 if k == 1 else 2.7, 0.5 - 0.5 * s)
	if abschluss(dt, 0.9): return
	if stelle >= folge.size(): _schluss = 0.0; _wort = "Ein ganzer Satz Werkzeug, gemeinsam geschafft!"; return
	var f: Dictionary = folge[stelle]; var bis: float = float(f["t"]) - zeit; _wo = int(f["x"])
	for i in N:
		var hell: float = (0.95 if i == _wo else 0.22); var m: StandardMaterial3D = _teile[i].material_override
		m.albedo_color = m.albedo_color.lerp(Color("ffe39a") if i == _wo else Color("9a3a28"), minf(1.0, dt * 10.0)); m.emission = m.albedo_color; m.emission_energy_multiplier = lerpf(m.emission_energy_multiplier, hell * 1.4, minf(1.0, dt * 10.0))
	if _gehoert < stelle and bis <= float(f["h"]):                       # der Schlag des Helfers, eine halbe Runde vorher
		_gehoert = stelle; _hieb[0] = 1.0; klang.emit("anvil", 0.72); platzen(_funken, Vector3(_x(_wo), 0.07, 0.0))
	_ring.position = Vector3(_x(_wo), 0.062, 0); zeitring(_ring, bis, float(f["h"]) * 0.98, 0.09 * leicht)
	if gedrueckt and _pause <= 0.0:
		_pause = 0.14; _hieb[1] = 1.0
		if absf(bis) > 0.26 or feld(N) != _wo: strafe(0.45); _wort = "Dem Helfer in den Schlag geraten" if absf(bis) > 0.26 else "Dort ist es kalt"; klang.emit("anvil", 0.55); return
		_punkte += clampf(1.0 - (absf(bis) - 0.09 * leicht) / 0.18, 0.2, 1.0); klang.emit("anvil", 1.1); platzen(_funken, Vector3(_x(_wo), 0.07, 0)); _wort = "Kling, klang!" if absf(bis) < 0.10 else "Fast im Takt"; _naechster()
	elif bis < -0.22 * leicht: _wort = "Ausgelassen"; _naechster()

func _naechster() -> void:
	stelle += 1; nr += 1
	if nr % 6 != 0: return
	var n: Node3D = teil(["Axt", "Faeustel", "Schaufel"][_werke % 3]); n.scale = Vector3.ONE * 0.7; n.position = Vector3(0, 0.1, 0); _werke += 1
	werfen(n, Vector3(0.62, 0.02 + 0.05 * _werke, -0.12), 0.25, 0.5); bewegung().tween_property(n, "rotation:z", 1.5, 0.5)

func zug() -> Array:
	if stelle >= folge.size(): return [zeiger, false]
	return [Vector2(feld_x(int(folge[stelle]["x"]), N), 0), feld(N) == int(folge[stelle]["x"]) and absf(zeit - float(folge[stelle]["t"])) < 0.04]
