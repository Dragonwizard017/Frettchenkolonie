extends "res://game/work/stufen/JagdEnten.gd"
## Fleisch auf Stufe 5: Der Meisterschuss an derselben Bude. Vor den Enten pendeln jetzt Holzschilde, und zwei goldene Enten zählen doppelt.

const RS: float = 0.17
var _schilde: Array = []
var _seile: Array = []
var _geprueft: bool = false
var _zu: bool = false

func titel() -> String: return "Der Meisterschuss"
func hilfe() -> String: return "Maus oder Pfeiltasten: vor die Ente zielen. [E]: schießen, wenn kein Schild im Weg ist. Goldene Enten zählen doppelt"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 3, "t": 14.0, "v": 4.0, "s": [
	["m", "Zielen wie bisher, ein kleines Stück vor die Ente."],
	["s", "Neu: Vor den Enten pendeln Holzschilde. Und zwei Enten sind aus Gold, die zählen doppelt."],
	["e", "[E] drücken, wenn der Weg frei ist."]]}

func aufbauen() -> void:
	super.aufbauen(); anzahl = menge(15, 4); _wort = "Zeig, was du kannst!"; quader(Vector3(3.6, 0.06, 0.06), Color("8a5a38"), Vector3(0, 2.02, 0.55))
	for i in 2:
		var s := Node3D.new(); add_child(s); walze(RS, 0.035, Color("a8703f"), Vector3.ZERO, s).rotation.x = PI * 0.5
		for r in [0.13, 0.07]: walze(r, 0.04, Color("e8d9b4") if r > 0.1 else Color("cf4a3e"), Vector3(0, 0, 0.004), s).rotation.x = PI * 0.5
		_schilde.append(s); _seile.append(walze(0.008, 1.0, Color("d8bc86"), Vector3.ZERO))
	for k in [1, 7]:
		enten[k]["gold"] = true
		for m in (enten[k]["n"] as Node3D).find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(Color("ffcf4d"), 0.25)

func schild(i: int, vor: float = 0.0) -> Vector2: return Vector2(0.62 * sin((zeit + vor) * (1.15 + 0.35 * i) + 1.7 * i), float(REIHEN[i]) + 0.15)
func verdeckt(p: Vector2, t: float) -> bool: return range(2).any(func(i): return schild(i, t).distance_to(p) < RS + 0.03)

func schritt(dt: float) -> void:
	for i in 2:
		var p: Vector2 = schild(i); var a := Vector3(p.x * 0.4, 2.02, 0.55); var b := Vector3(p.x, p.y, 0.55); (_schilde[i] as Node3D).position = b; var s: Node3D = _seile[i]; var o: Vector3 = b + Vector3(0, RS, 0); s.position = (a + o) * 0.5; s.scale = Vector3(1, a.distance_to(o), 1); s.rotation.z = atan2(a.x - o.x, o.y - a.y) + PI
	if _pfeil.is_empty(): _geprueft = false; _zu = false
	elif not _geprueft and float(_pfeil["t"]) > 0.75: _geprueft = true; var z: Vector3 = _pfeil["nach"]; _zu = range(2).any(func(i): return schild(i).distance_to(Vector2(z.x, z.y)) < RS)
	super.schritt(dt)

func _treffer() -> void:
	if _zu:
		var p: Vector3 = _pfeil["nach"]; wegwerfen(_pfeil["n"], Vector3(p.x, 0.1, 0.9), 0.1, 0.5); _pfeil = {}; _laden = 0.85; nr += 1; _wort = "Tock! Ein Schild war im Weg"; klang.emit("chop", 1.1); return
	_getroffen_ = {}; super._treffer()
	if _getroffen_.get("gold", false): _punkte += 1.0; _wort = "Gold! Das zählt doppelt"; klang.emit("anvil", 2.0)
