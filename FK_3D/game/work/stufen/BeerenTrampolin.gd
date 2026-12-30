extends Fassung
## Beeren ab Stufe 5: Das Beerentrampolin. Zwei Frettchenkinder halten das Sprungtuch. Jede Beere muss dreimal hüpfen, dann landet sie im Korb.

const TICK: float = 0.50
const FLUG: float = 1.50                        # drei Ticks von Hüpfer zu Hüpfer
const HOCH: float = 0.72
const X: Array = [-0.46, 0.0, 0.46]
const Y: float = 0.16
var beeren: Array = []                          # {n, t0, k, gold, weg}
var _tuch: Node3D = null
var _x: float = 0.0
var _federn: float = 0.0
var _saft: CPUParticles3D = null
var _korb: Node3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.52, 0.0)

func titel() -> String: return "Beerentrampolin"
func felder() -> Vector2i: return Vector2i(3, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Sprungtuch unter jede Beere bringen. Dreimal hüpfen, dann ist sie im Korb"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 13.0, "v": 9.0, "s": [
	["s", "Von links kommen Beeren geflogen. Sie wollen zum Korb rechts."],
	["m", "Nach links und rechts: Lauf mit dem Sprungtuch unter die nächste Beere. Sie hüpft links, in der Mitte und rechts."]]}

func aufbauen() -> void:
	dauer = 60.0; var m: int = menge(12, 2); anzahl = m * 3; _wort = "Hopp!"; blick(Vector3(0.0, 0.76, 1.55), Vector3(0.0, 0.50, 0.0))
	_tuch = Node3D.new(); add_child(_tuch); var t: Node3D = teil("Sprungtuch", _tuch); t.position.y = Y - 0.02
	for s in [-1, 1]: var k: Node3D = teil("Frettchenkind", _tuch); k.position = Vector3(s * 0.235, 0.02, 0.0); k.rotation.y = -s * 1.0; k.scale = Vector3.ONE * 0.95
	_korb = teil("Korb"); _korb.position = Vector3(0.96, 0.0, 0.0); _saft = splitter(Color("d8382f"), Vector3.ZERO, 18, 0.022)
	var busch: Node3D = teil("Zweig"); busch.position = Vector3(-0.92, 0.80, -0.05); busch.scale = Vector3.ONE * 0.55
	for i in m:
		var gold: bool = i == m - 1; var n: Node3D = teil("Goldbeere") if gold else kugel(0.048, Color("d8382f") if i % 2 else Color("3f5fc4"), Vector3.ZERO, null, 0.1)
		if gold: n.scale = Vector3.ONE * 0.45
		beeren.append({"n": n, "t0": 1.4 + i * TICK * 4.0, "k": 0, "weg": false}); n.visible = false

func schritt(dt: float) -> void:
	var w: int = feld(3); _x = lerpf(_x, X[w], minf(1.0, dt * 17.0)); _federn = move_toward(_federn, 0.0, dt * 4.0); _tuch.position = Vector3(_x, 0.0, 0.05 * sin(_federn * PI)); (_tuch.get_child(0) as Node3D).position.y = Y - 0.02 - 0.06 * sin(_federn * PI)
	for b in beeren:
		if b["weg"]: continue
		var n: Node3D = b["n"]; var k: int = b["k"]; var t: float = zeit - (float(b["t0"]) + k * FLUG)      # t = 0: berührt das Tuch zum k-ten Mal
		var q: float = 1.0 + t / FLUG; n.visible = q > 0.0
		if q <= 0.0: continue
		var von: float = -0.92 if k == 0 else X[k - 1]; var hin: float = 0.96 if k == 3 else X[k]; var y0: float = 0.86 if k == 0 else Y; var y1: float = 0.10 if k == 3 else Y
		n.position = Vector3(lerpf(von, hin, minf(q, 1.0)), lerpf(y0, y1, q) + 4.0 * (HOCH if k > 0 else 0.22) * q * (1.0 - q), 0.02); n.rotation.z = -zeit * 3.0
		if t < 0.0: continue
		if k == 3: b["weg"] = true; n.reparent(_korb); n.position = Vector3(zufall.randf_range(-0.06, 0.06), 0.13, zufall.randf_range(-0.05, 0.05)); klang.emit("bubble", 1.9); huepfer(_korb, 1.1, 0.2); continue
		nr += 1
		if absf(_x - float(X[k])) < 0.19 * leicht: b["k"] = k + 1; _punkte += 1.0; _federn = 1.0; _wort = ["Hopp!", "Noch einmal!", "Ab in den Korb!"][k]; klang.emit("rustle", 1.5 + 0.2 * k)
		else: b["weg"] = true; nr += 2 - k; _wort = "Platsch!"; platzen(_saft, Vector3(X[k], 0.03, 0.02)); klang.emit("splash", 1.7); n.queue_free()
	if beeren.all(func(q): return q["weg"]) and _schluss < 0.0: _schluss = 0.0; _wort = "Der Korb ist voll!"
	abschluss(dt, 0.9)

func zug() -> Array:
	var best: float = 99.0; var hin: int = 1
	for b in beeren:
		if b["weg"] or int(b["k"]) > 2: continue
		var t: float = float(b["t0"]) + int(b["k"]) * FLUG
		if t < best: best = t; hin = b["k"]
	return [Vector2(hin - 1.0, 0), false]
