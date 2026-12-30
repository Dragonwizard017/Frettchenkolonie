extends "res://game/work/stufen/SchleuseBoot.gd"
## Schleuse auf Stufe 5: Regatta durch die Schleuse. Dasselbe Tor, aber eine Dampfpumpe hebt das Wasser doppelt so schnell,
## und die Boote kommen abwechselnd von beiden Seiten. Goldene Boote fahren um den Sieg.

var _heim: bool = false                          # dieses Boot kommt von rechts
var _flott: float = 0.0                          # Zeit, die das Boot schon wartet
var _dampf: CPUParticles3D = null

func titel() -> String: return "Regatta durch die Schleuse"
func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten: Dampfpumpe. [E]: Tor auf, wenn beide Seiten gleich hoch stehen. Boote kommen von links und rechts"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": true, "n": 3, "t": 15.0, "v": 7.0, "s": [
	["s", "Neu: Die Boote kommen jetzt von beiden Seiten. Goldene fahren um den Sieg."],
	["m", "Neu: Die Dampfpumpe hebt und senkt das Wasser viel schneller. Bring rechts und links auf eine Höhe."],
	["e", "[E] drücken, wenn der Strich grün ist. Je schneller, desto besser."]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 38.0; anzahl = menge(14, 3); _wort = "Leinen los!"
	walze(0.13, 0.55, Color("c98a3f"), Vector3(1.16, 0.90, -0.12)); walze(0.14, 0.04, Color("5b6670"), Vector3(1.16, 1.18, -0.12)); walze(0.04, 0.22, Color("5b6670"), Vector3(1.16, 1.30, -0.12)); schlauch(PackedVector3Array([Vector3(1.05, 0.75, -0.10), Vector3(0.93, 0.74, -0.08), Vector3(0.90, 0.60, -0.06), Vector3(0.90, 0.30, -0.05)]), 0.04, Color("8f9aa3"))
	_dampf = funken(Color("f4f6f7"), Vector3(1.16, 1.44, -0.12), 16, 0.045); _dampf.gravity = Vector3(0, 0.5, 0); _dampf.emitting = true

func _neu() -> void:
	super._neu(); _heim = nr % 2 == 1; _flott = 0.0
	if nr % 3 == 2:
		for n in _boot.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).material_override = stoff(Color("ffcf4d"), 0.12)

func schritt(dt: float) -> void:
	if _fahrt < 0.0: rechts = clampf(rechts + zeiger.y * 0.34 * dt, 0.10, 0.62); _flott += dt          # zusammen mit dem Grundspiel doppelt so schnell
	var vor: float = _punkte; var alt: int = nr; super.schritt(dt); _dampf.speed_scale = 0.4 + 1.6 * absf(zeiger.y)
	if nr > alt: _punkte = vor + (_punkte - vor) * clampf(1.25 - _flott / (12.0 * leicht), 0.4, 1.0)
	elif _heim and is_instance_valid(_boot):
		var p: Vector3 = _boot.position; _boot.position = Vector3(-p.x + 0.10, (rechts if _fahrt < 0.0 else links) + 0.004 * sin(zeit * 4.0), p.z); _boot.scale.x = -absf(_boot.scale.x)

func zug() -> Array: return [Vector2(0, clampf((links - rechts) * 8.0, -1, 1)), _fahrt < 0.0 and absf(links - _ziel) < 0.005 and absf(links - rechts) < 0.014 and _pause <= 0.0]
