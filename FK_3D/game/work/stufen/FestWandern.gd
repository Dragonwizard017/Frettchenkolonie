extends "res://game/work/RingsGame.gd"
## Fest ab Stufe 3: Ringe werfen wie bisher, aber die Pflöcke stehen auf Schlitten und gleiten langsam hin und her.
## Der Ring braucht einen Moment, also ein bisschen vorausdenken. FestKarussell (5) baut darauf auf.

func titel() -> String: return "Wandernde Pflöcke"
func hilfe() -> String: return "Zielen und [E]: werfen. Die Pflöcke wandern: Das kleine Kreuz zeigt, wo der helle Pflock steht, wenn der Ring landet"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Neu: Die Pflöcke gleiten hin und her."],
	["m", "Ziel nicht auf den Pflock, sondern auf das kleine Kreuz. Dort ist er, wenn der Ring ankommt."],
	["e", "[E]: werfen, wenn der wandernde Kreis auf dem Kreuz liegt."]]}

var _kreuz: Node3D = null
func aufbauen() -> void:
	super.aufbauen(); _kreuz = Node3D.new(); add_child(_kreuz); quader(Vector3(0.16, 0.012, 0.03), Color("7ddc7a"), Vector3.ZERO, _kreuz, 0.5); quader(Vector3(0.03, 0.012, 0.16), Color("7ddc7a"), Vector3.ZERO, _kreuz, 0.5); _bahnen()

func _bahnen() -> void:
	for p in PFLOECKE: quader(Vector3(0.52, 0.02, 0.06), Color("8a5a38"), Vector3(p.x, 0.012, p.y))

func pflock(i: int, vor: float = 0.0) -> Vector2: return PFLOECKE[i] + Vector2(0.15 * sin((zeit + vor) * 1.3 + i * 1.9), 0.0)

func schritt(dt: float) -> void:
	for i in _pfosten.size(): var p: Vector2 = pflock(i); (_pfosten[i] as Node3D).position = Vector3(p.x, 0.0, p.y)
	for r in _ringe:
		r["t"] = float(r["t"]) - dt
		if float(r["t"]) <= 0.0: var p: Vector2 = pflock(r["i"]); var n: Node3D = r["n"]; n.position.x = p.x; n.position.z = p.y
	super.schritt(dt); var z: Vector2 = pflock(ziel, FLUG); _kreuz.position = Vector3(z.x, 0.055, z.y); _kreuz.visible = geworfen < anzahl

func zug() -> Array:
	var z: Vector2 = pflock(ziel, FLUG); return [Vector2(z.x / WEIT, 0), bereit() and fall().distance_to(z) < 0.06]
