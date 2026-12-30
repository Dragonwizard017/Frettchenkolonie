extends "res://game/work/stufen/SamenTropfen.gd"
## Försterei auf Stufe 5: Das Dampfgebläse. Es pustet stärker als der Fächer, dafür fallen die Samen schneller und durch zwei Tautropfen.
## Jeder dritte Samen ist golden: Daraus wächst ein kleiner Sonnenbaum.

var golden: bool = false
var _rohr: Node3D = null
var _dampf: CPUParticles3D = null
var _gold: StandardMaterial3D = null

func titel() -> String: return "Das Dampfgebläse"
func hilfe() -> String: return "Maus oder Pfeiltasten: Gebläse links oder rechts aufdrehen. Durch beide Tautropfen und in den hellen Topf"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 13.0, "s": [
	["s", "Neu: Das Dampfgebläse pustet viel stärker als der Fächer."],
	["m", "Lenk den Samen durch beide Tautropfen, einen nach dem anderen."],
	["s", "Goldene Samen fallen schneller. Daraus wächst ein kleiner Sonnenbaum."]]}

func viele() -> int: return 2

func aufbauen() -> void:
	super.aufbauen(); anzahl = maxi(4, roundi(11.0 * kurz)); _gold = stoff(Color("ffcf4d"), 0.5); _rohr = Node3D.new(); add_child(_rohr)
	for s in [-1.0, 1.0]:
		walze(0.10, 0.50, Color("c98a3f"), Vector3(1.42 * s, 0.25, -0.05), _rohr); walze(0.11, 0.03, Color("5b6670"), Vector3(1.42 * s, 0.50, -0.05), _rohr)
		schlauch(PackedVector3Array([Vector3(1.42 * s, 0.50, -0.05), Vector3(1.42 * s, 0.85, -0.05), Vector3(1.36 * s, 0.98, -0.03), Vector3(1.24 * s, 1.0, 0.0)]), 0.045, Color("8f9aa3"), _rohr); walze(0.05, 0.12, Color("d9b25a"), Vector3(1.20 * s, 1.0, 0.0), _rohr, 0.0, 0.085).rotation.z = PI * 0.5 * s
	_dampf = funken(Color("f4f6f7"), Vector3.ZERO, 34, 0.035); _dampf.gravity = Vector3.ZERO; _dampf.spread = 7.0; _dampf.lifetime = 0.55; _dampf.initial_velocity_min = 1.8; _dampf.initial_velocity_max = 2.4

func _neuer() -> void:
	super._neuer(); golden = nr % 3 == 0
	for m in _same.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = _gold if golden else null

func schritt(dt: float) -> void:
	if fliegt: _vx = lerpf(_vx, zeiger.x * SCHUB * 1.5, minf(1.0, dt * 3.0)); hoch -= dt * (0.22 if golden else 0.06)
	var vor: int = gelandet; super.schritt(dt); _luft.emitting = false
	var s: float = signf(zeiger.x); _dampf.emitting = fliegt and absf(zeiger.x) > 0.15; _dampf.position = Vector3(-1.12 * s, 1.0, 0.0); _dampf.direction = Vector3(s, clampf((hoch - 1.0) * 0.8, -0.8, 0.4), 0)
	if gelandet > vor and golden:
		var k: Node3D = _keime.pop_back(); k.queue_free(); var b: Node3D = teil("Goldbaum"); b.position = Vector3(topf_x(ziel), 0.215, 0.0); b.scale = Vector3.ONE * 0.45; _keime.append(b); aufploppen(b, 0.5); klang.emit("anvil", 1.5); _wort = "Ein Sonnenbaum!"

func _lenken(hin: float, _staerke: float = 1.05) -> Array: return super._lenken(hin, 1.35)
