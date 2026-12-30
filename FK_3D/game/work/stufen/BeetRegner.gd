extends "res://game/work/stufen/BeetBienen.gd"
## Garten auf Stufe 5: Der Dampfregner. Er gießt immer zwei Beete hintereinander auf einmal. Dazu trägt eine Pflanze Goldbeeren, die zählen dreifach.

var gold: int = 0                                # dieses Beet trägt Goldbeeren
var _regen: CPUParticles3D = null
var _knospe: Node3D = null
var _regner: Node3D = null

func titel() -> String: return "Dampfregner und Goldbeeren"
func hilfe() -> String: return "Der Dampfregner gießt zwei Beete auf einmal. [E]: Unkraut ziehen und pflücken. Die goldene Pflanze zählt dreifach"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 2, "t": 16.0, "s": [
	["m", "Neu: Der Dampfregner gießt immer zwei Beete hintereinander auf einmal."],
	["s", "Eine Pflanze trägt eine goldene Knospe. Ihre Beeren zählen dreifach!"],
	["e", "[E]: Unkraut ziehen und reife Beeren pflücken. Die Bienen helfen wie bisher."]]}

func aufbauen() -> void:
	super.aufbauen(); ziel_ernte = roundi(ziel_ernte * 1.30); _kanne.visible = false; _regner = Node3D.new(); add_child(_regner); walze(0.022, 0.62, Color("c98a3f"), Vector3.ZERO, _regner).rotation.x = PI * 0.5
	for z in [-0.18, 0.18]: walze(0.05, 0.05, Color("5b6670"), Vector3(0, -0.03, z), _regner, 0.0, 0.025)
	quader(Vector3(1.6, 0.025, 0.025), Color("5b6670"), Vector3(0, 0.58, -0.34)); quader(Vector3(1.6, 0.025, 0.025), Color("5b6670"), Vector3(0, 0.58, 0.34))
	for x in [-0.80, 0.80]:
		for z in [-0.34, 0.34]: quader(Vector3(0.03, 0.56, 0.03), Color("5b6670"), Vector3(x, 0.30, z))
	_regen = _wasser.duplicate() as CPUParticles3D; add_child(_regen); _knospe = teil("Goldknospe"); _knospe.scale = Vector3.ONE * 0.6; gold = zufall.randi_range(0, N - 1)

func partner(i: int) -> int: return (i + SPALTEN) % N

func schritt(dt: float) -> void:
	super.schritt(dt); var p: int = partner(wahl); _regner.position = Vector3(_pos.x, 0.56, 0.0); _regen.position = Vector3(_pos.x, 0.47, ort(p).z); _regen.emitting = _wasser.emitting
	if _wasser.emitting: feuchte[p] = minf(NASS - 0.02, maxf(float(feuchte[p]), minf(NASS - 0.02, float(feuchte[p]) + dt * GIESSEN))) if float(feuchte[p]) < NASS - 0.02 else feuchte[p]
	_knospe.position = ort(gold) + Vector3(0, 0.10 + 0.20 * float(wuchs[gold]), 0); _knospe.rotation.y = zeit

func _greifen(i: int) -> void:
	var vor: int = ernte; super._greifen(i)
	if ernte > vor and i == gold: ernte += 2; _wort = "Goldbeeren! Dreifach!"; klang.emit("anvil", 1.7); gold = (gold + zufall.randi_range(1, N - 1)) % N
