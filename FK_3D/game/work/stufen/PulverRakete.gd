extends Fassung
## Dynamit ab Stufe 5: Das große Feuerwerk. Raketen steigen auf. Jede soll genau in ihrem Ring platzen, dann blüht sie am schönsten.

const X: float = 0.50
const FARBEN: Array = ["e2342a", "e89a10", "2f86d8", "4fae2c", "9a3fd0"]
const UNTEN: float = 0.16
const G: float = 0.30
var raketen: Array = [null, null, null]
var wahl: int = 1
var _kommt: int = 0
var _takt: float = 0.5
var _rohre: Array = []
var _knall: Array = []
var _k: int = 0
var _marke: MeshInstance3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.55, 0.0)

func felder() -> Vector2i: return Vector2i(3, 0)
func titel() -> String: return "Das große Feuerwerk"
func hilfe() -> String: return "Maus oder Pfeiltasten: Rakete wählen, [E]: platzen lassen, genau wenn sie in ihrem Ring ist"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 12.0, "s": [
	["s", "Raketen zischen in den Nachthimmel. Jede hat ihren Ring."],
	["m", "Links und rechts: die Rakete wählen, die als Nächste dran ist."],
	["e", "Genau im Ring [E] drücken, dann blüht sie auf."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(17, 4); _wort = "Licht aus, Feuerwerk an!"; blick(Vector3(0.0, 0.74, 1.72), Vector3(0.0, 0.56, 0.0)); zeiger = Vector2.ZERO
	quader(Vector3(1.96, 1.24, 0.03), Color("6b4a35"), Vector3(0, 0.68, -0.22)); quader(Vector3(1.88, 1.16, 0.03), Color("1c2340"), Vector3(0, 0.68, -0.21))
	for i in 26: kugel(0.006, Color("fff3c8"), Vector3(zufall.randf_range(-0.9, 0.9), zufall.randf_range(0.35, 1.22), -0.19), null, 1.0)
	for i in 7: ball_huegel(i)
	for i in 3: var n: Node3D = teil("Feuerwerksrohr"); n.position = Vector3((i - 1) * X, 0, 0); _rohre.append(n)
	_marke = ring(0.105, 0.014, Color("ffc15e"), Vector3.ZERO)
	for i in 4: var p: CPUParticles3D = splitter(Color.WHITE, Vector3.ZERO, 70, 0.024); p.spread = 180.0; p.gravity = Vector3(0, -0.55, 0); p.initial_velocity_min = 0.25; p.initial_velocity_max = 0.75; p.lifetime = 0.95; _knall.append(p)

func ball_huegel(i: int) -> void: var h: MeshInstance3D = kugel(0.26, Color("24402f"), Vector3((i - 3) * 0.29, 0.08, -0.17)); h.scale = Vector3(1.0, 0.5 + 0.12 * (i % 3), 0.05)

func hoch(r: Dictionary, t: float) -> float: return UNTEN + float(r["v"]) * t - 0.5 * G * t * t

func _start() -> void:
	var frei: Array = range(3).filter(func(i): return raketen[i] == null)
	if frei.is_empty(): return
	var i: int = frei[zufall.randi_range(0, frei.size() - 1)]; _kommt += 1; var c := Color(FARBEN[_kommt % 5]); var r: Dictionary = {"t": 0.0, "v": zufall.randf_range(0.74, 0.86), "h": zufall.randf_range(0.58, 0.98), "c": c}
	r["n"] = teil("Rakete"); (r["n"] as Node3D).scale = Vector3.ONE * 0.62; r["ring"] = ring(0.115, 0.013, c, Vector3((i - 1) * X, r["h"], 0.0)); (r["ring"] as Node3D).rotation.x = PI * 0.5; raketen[i] = r; klang.emit("wind", 2.0); huepfer(_rohre[i], 1.15, 0.2)

func schritt(dt: float) -> void:
	_takt -= dt; _pause -= dt; wahl = feld(3); _marke.position = Vector3((wahl - 1) * X, 0.045, 0.0)
	if _kommt < anzahl and _takt <= 0.0: _takt = lerpf(1.75, 1.35, float(_kommt) / anzahl); _start()
	for i in 3:
		if raketen[i] == null: continue
		var r: Dictionary = raketen[i]; r["t"] += dt / leicht; var y: float = hoch(r, r["t"]); (r["n"] as Node3D).position = Vector3((i - 1) * X, y - 0.09, 0.0); (r["ring"] as Node3D).scale = Vector3.ONE * (1.12 if absf(y - float(r["h"])) < 0.05 else 1.0)
		if y > float(r["h"]) + 0.17: _wort = "Zu spät"; _weg(i, 0.0)
	if abschluss(dt, 1.0): return
	if gedrueckt and _pause <= 0.0:
		_pause = 0.18
		if raketen[wahl] == null: strafe(0.2); _wort = "Hier fliegt gerade keine"; return
		var e: float = absf(hoch(raketen[wahl], raketen[wahl]["t"]) - float(raketen[wahl]["h"])); var q: float = clampf(1.0 - (e - 0.055) / 0.11, 0.0, 1.0); _wort = "Ooooh!" if q > 0.8 else ("Aaah" if q > 0.3 else "Zu früh"); _weg(wahl, q)
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Was für ein Himmel!"

func _weg(i: int, q: float) -> void:
	var r: Dictionary = raketen[i]; raketen[i] = null; nr += 1; _punkte += q; (r["ring"] as Node).queue_free(); var n: Node3D = r["n"]
	if q <= 0.0: klang.emit("dook", 0.7); wegwerfen(n, Vector3(n.position.x + 0.12, 0.0, 0.25), 0.1, 0.6); return
	var p: CPUParticles3D = _knall[_k % 4]; _k += 1; ((p.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = r["c"]; ((p.mesh as BoxMesh).material as StandardMaterial3D).emission = r["c"]; ((p.mesh as BoxMesh).material as StandardMaterial3D).emission_energy_multiplier = 0.6
	p.initial_velocity_max = 0.35 + 0.55 * q; platzen(p, n.position + Vector3(0, 0.09, 0.02)); n.queue_free(); klang.emit("chop", 0.6); klang.emit("anvil", 1.6 + 0.1 * (nr % 5))

func zug() -> Array:
	var best: int = -1; var rest: float = 9.0
	for i in 3:
		if raketen[i] == null: continue
		var w: float = float(raketen[i]["h"]) - hoch(raketen[i], raketen[i]["t"])
		if w < rest: rest = w; best = i
	if best < 0: return [zeiger, false]
	return [Vector2(best - 1.0, 0), wahl == best and _pause <= 0.0 and absf(rest) < 0.03]
