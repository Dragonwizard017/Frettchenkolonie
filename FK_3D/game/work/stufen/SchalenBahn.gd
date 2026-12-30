extends "res://game/work/stufen/SchalenMerken.gd"
## Essen ab Stufe 4: Die Küchenbahn. Die Schalen stehen auf kleinen Wagen. Ist eine voll, rollt der Zug weiter, und jede Schale steht woanders.

const FAHRT: float = 0.55
var platz: Array = [0, 1, 2]                     # platz[Schale]
var _alt: Array = [0, 1, 2]
var _fahrt: float = 1.0                          # 0..1 unterwegs, < 0 = wartet noch
var _wagen: Array = []
var _ort_alt: Array = []

func titel() -> String: return "Die Küchenbahn"
func hilfe() -> String: return "Wünsche merken und die Schalen im Auge behalten: Nach jeder vollen Schale rollt der Zug weiter. [E]: hineinschneiden"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 14.0, "s": [
	["s", "Merken wie bisher. Neu: Die Schalen stehen auf der Küchenbahn."],
	["m", "Ist eine Schale voll, rollt der Zug ein Stück. Behalte im Auge, welche Schale wohin fährt."],
	["e", "[E]: die Frucht in die richtige Schale schneiden."]]}

func aufbauen() -> void:
	super.aufbauen(); var pts := PackedVector3Array()
	for i in 41: pts.append(Vector3(cos(i * TAU / 40.0) * 0.66, 0.008, -0.29 + sin(i * TAU / 40.0) * 0.15))
	schlauch(pts, 0.010, Color("8f9aa3"))
	for i in 3:
		var w := Node3D.new(); add_child(w); quader(Vector3(0.40, 0.022, 0.30), Color(["b5533c", "4f8a8b", "c9922e"][i]), Vector3(0, 0.0, 0), w)
		for q in 4: walze(0.035, 0.02, Color("4a4f55"), Vector3((q % 2 - 0.5) * 0.28, 0.0, 0.16 if q < 2 else -0.16), w).rotation.x = PI * 0.5
		_wagen.append(w); _ort_alt.append(_ort(i))
	_stellen()

func schale_an(p: int) -> int: return platz.find(p)
func platz_von(i: int) -> int: return platz[i]
func _x(i: int) -> float: return (int(platz[i]) - 1) * 0.56
func _ort(i: int) -> Vector3:
	var q: float = smoothstep(0.0, 1.0, clampf(_fahrt, 0.0, 1.0)); var a: float = (int(_alt[i]) - 1) * 0.56; var b: float = _x(i)
	return Vector3(lerpf(a, b, q), 0.0, -0.16 - (0.30 if int(platz[i]) < int(_alt[i]) else 0.0) * sin(q * PI))

func _bestellen(i: int) -> void:
	super._bestellen(i)
	if _wagen.is_empty() or gezeigt >= anzahl: return
	_alt = platz.duplicate(); _fahrt = -0.8; _pause = 1.25                # erst wird die volle Schale geleert, dann rollt der Zug
	for k in 3: platz[k] = (int(platz[k]) + 1) % 3

func _stellen() -> void:
	for i in 3:
		var o: Vector3 = _ort(i); var weg: Vector3 = o - (_ort_alt[i] as Vector3); _ort_alt[i] = o; (_schalen[i] as Node3D).position = o; (_wagen[i] as Node3D).position = o
		for n in _voll[i]: (n as Node3D).position += weg
		for k in _wuensche[i].size(): var n: Node3D = _wuensche[i][k]; n.position.x = o.x + (k - (_wuensche[i].size() - 1) * 0.5) * 0.17; n.position.z = o.z - 0.02
		(_frage[i] as Node3D).position = o + Vector3(0, 0.30, -0.02)

func schritt(dt: float) -> void:
	if _fahrt < 1.0:
		var vor: float = _fahrt; _fahrt = minf(1.0, _fahrt + dt / FAHRT)
		if vor < 0.0 and _fahrt >= 0.0: klang.emit("rustle", 1.6); _wort = "Der Zug rollt weiter!"
	super.schritt(dt); _stellen()
