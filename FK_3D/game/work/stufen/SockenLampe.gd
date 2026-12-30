extends "res://game/work/stufen/SockenZwei.gd"
## Wohnhaus auf Stufe 5: Sockensuche auf dem dunklen Dachboden. Beim Mischen sieht man nur, was die Lampe beleuchtet.
## Man muss also schon beim Mischen mitgehen.

const LICHT: float = 0.36
var _lampe: Node3D = null
var _schein: MeshInstance3D = null
var _lx: float = 0.0
var _nacht: MeshInstance3D = null

func titel() -> String: return "Mit der Lampe auf dem Dachboden"
func hilfe() -> String: return "Beim Mischen ist es dunkel: Lampe mit Maus oder Pfeiltasten mitführen. Danach Becher wählen, [E] aufdecken"
func felder() -> Vector2i: return super.felder() if phase == "raten" else Vector2i.ZERO
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 17.0, "s": [
	["s", "Rote und blaue Socke wie bisher. Neu: Beim Mischen geht das Licht aus."],
	["m", "Führ die Lampe mit, dann siehst du, wohin die Becher wandern."],
	["e", "Am Ende den richtigen Becher wählen und mit [E] aufdecken."]]}

func aufbauen() -> void:
	super.aufbauen(); _lampe = teil("Grubenlampe"); _lampe.scale = Vector3.ONE * 0.8; _schein = walze(LICHT, 0.004, Color("ffe08a"), Vector3.ZERO); _schein.material_override = stoff(Color(1.0, 0.88, 0.54, 0.35), 0.3, true); _nacht = quader(Vector3(7.0, 4.0, 0.01), Color("0d1020"), Vector3(0, 0.9, -0.62)); _nacht.material_override = stoff(Color(0.05, 0.06, 0.13, 0.0), 0.0, true)

func schritt(dt: float) -> void:
	super.schritt(dt); _lx = lerpf(_lx, zeiger.x * B, minf(1.0, dt * 14.0)); var dunkel: bool = phase == "mischen"
	var m: StandardMaterial3D = _nacht.material_override as StandardMaterial3D; m.albedo_color.a = move_toward(m.albedo_color.a, 0.86 if dunkel else 0.0, dt * 3.0); _nacht.visible = m.albedo_color.a > 0.01; _lampe.visible = dunkel; _schein.visible = dunkel; _lampe.position = Vector3(_lx, 0.55, 0.18); _schein.position = Vector3(_lx, 0.006, 0.0)
	for b in _becher: (b as Node3D).visible = not dunkel or absf((b as Node3D).position.x - _lx) < LICHT * leicht

func zug() -> Array: return [Vector2(clampf((_becher[unter] as Node3D).position.x / B, -1, 1), 0), false] if phase == "mischen" else []
