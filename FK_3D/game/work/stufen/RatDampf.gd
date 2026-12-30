extends "res://game/work/stufen/RatZwei.gd"
## Rathaus ab Stufe 4: Die Rohrpost. Anträge kommen durch das Rohr geschossen, ein Dampfarm führt die Stempel.
## Eilbriefe leuchten golden: Dafür ist nur halb so viel Zeit, sie zählen aber doppelt.

var eilig: bool = false
var _dampf: CPUParticles3D = null
var _arm: Node3D = null

func titel() -> String: return "Rohrpost und Eilbriefe"
func hilfe() -> String: return "Stempeln wie bisher. Goldene Eilbriefe aus der Rohrpost haben nur wenig Zeit, zählen aber doppelt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 14.0, "s": [
	["s", "Neu: Die Anträge kommen jetzt mit der Rohrpost, und ein Dampfarm stempelt mit."],
	["m", "Den passenden Stempel wählen, bei zwei Bildern nacheinander."],
	["e", "[E]: stempeln. Goldene Eilbriefe zuerst im Kopf haben: wenig Zeit, doppelt gezählt!"]]}

func aufbauen() -> void:
	super.aufbauen(); schlauch(PackedVector3Array([Vector3(-1.25, 0.95, -0.45), Vector3(-1.05, 0.93, -0.35), Vector3(-0.98, 0.70, -0.05), Vector3(-0.95, 0.35, 0.28), Vector3(-0.86, 0.10, 0.36)]), 0.065, Color("c98a3f"))
	for p in [Vector3(-0.98, 0.70, -0.05), Vector3(-0.90, 0.17, 0.35)]: kugel(0.078, Color("5b6670"), p)
	_dampf = splitter(Color("f4f6f7"), Vector3(-0.80, 0.10, 0.38), 12, 0.016); _dampf.gravity = Vector3(0, 0.5, 0)
	quader(Vector3(1.75, 0.035, 0.035), Color("5b6670"), Vector3(0, 0.56, -0.20)); _arm = Node3D.new(); add_child(_arm); walze(0.020, 0.34, Color("8f9aa3"), Vector3(0, 0.37, -0.12), _arm); walze(0.045, 0.09, Color("c98a3f"), Vector3(0, 0.54, -0.17), _arm)

func _neuer() -> void:
	var neu: bool = not _bleibt; super._neuer()
	if not neu: return
	platzen(_dampf, _dampf.position); klang.emit("wind", 2.2); eilig = gezaehlt > 1 and zufall.randf() < 0.30
	if eilig: quader(Vector3(0.40, 0.006, 0.50), Color("ffcf4d"), Vector3(0, -0.004, 0), _antrag, 0.35); _wort = "Eilbrief! " + _wort

func schritt(dt: float) -> void:
	if eilig and _liegt >= 0.0 and _schlag <= 0.0 and _antrag != null: _liegt += dt * 0.7
	_arm.position.x = _x; super.schritt(dt)

func _aufdruck() -> void:
	super._aufdruck()
	if eilig: gezaehlt += 1; richtig += 1 if _gut else 0
