extends "res://game/work/stufen/FestWandern.gd"
## Fest auf Stufe 5: Das Ringkarussell. Eine Dampfmaschine dreht alle Pflöcke im Kreis. Jeder dritte Ring ist golden und zählt doppelt.

const RAD: float = 0.44
const MITTE: Vector2 = Vector2(0.0, 0.06)
var _scheibe: Node3D = null
var _gold: bool = false
var _gold_da: int = 0

func titel() -> String: return "Das Ringkarussell"
func hilfe() -> String: return "Alle Pflöcke drehen sich. [E]: werfen, wenn der Kreis auf dem grünen Kreuz liegt. Goldene Ringe zählen doppelt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Neu: Ein Dampfkarussell dreht alle Pflöcke im Kreis."],
	["m", "Ziel wieder auf das grüne Kreuz. Dort ist der helle Pflock, wenn der Ring landet."],
	["e", "[E]: werfen. Jeder dritte Ring ist golden und zählt doppelt!"]]}
func guete() -> float: return clampf(punkte / maxf(1.0, anzahl + anzahl / 3), 0.0, 1.0)

func _bahnen() -> void:
	_scheibe = Node3D.new(); _scheibe.position = Vector3(MITTE.x, 0.0, MITTE.y); add_child(_scheibe); walze(RAD + 0.17, 0.03, Color("8a5a38"), Vector3(0, 0.012, 0), _scheibe); walze(RAD + 0.10, 0.032, Color("c9a06a"), Vector3(0, 0.013, 0), _scheibe)
	for i in 6: quader(Vector3(RAD * 2.1, 0.034, 0.02), Color("a8703f"), Vector3(0, 0.0135, 0), _scheibe).rotation.y = i * PI / 6
	walze(0.11, 0.34, Color("c98a3f"), Vector3(-0.98, 0.17, -0.35)); walze(0.035, 0.20, Color("5b6670"), Vector3(-0.98, 0.44, -0.35)); var d: CPUParticles3D = funken(Color("f4f6f7"), Vector3(-0.98, 0.56, -0.35), 14, 0.04); d.gravity = Vector3(0, 0.5, 0); d.emitting = true

func pflock(i: int, vor: float = 0.0) -> Vector2: return MITTE + Vector2.from_angle((zeit + vor) * 0.62 + i * TAU / PFLOECKE.size()) * RAD

func schritt(dt: float) -> void:
	_scheibe.rotation.y = -zeit * 0.62; super.schritt(dt)
	var g: bool = geworfen % 3 == 2
	if g != _gold:
		_gold = g
		for m in _hand.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(Color("ffcf4d"), 0.4) if g else null
	if _hand is MeshInstance3D: (_hand as MeshInstance3D).material_override = stoff(Color("ffcf4d"), 0.4) if g else null

func _werfen(f: Vector2) -> void: _gold_da = geworfen % 3; super._werfen(f)
func _gelandet(d: float, wo: Vector3) -> void:
	var vor: float = punkte; super._gelandet(d, wo)
	if _gold_da == 2 and punkte > vor: punkte += punkte - vor; _wort = "Gold! Doppelt gezählt"; klang.emit("anvil", 2.0)
