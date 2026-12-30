extends "res://game/work/stufen/LagerBand.gd"
## Lager auf Stufe 5: Ein Dampfkran hebt die Waren. Am Haken pendeln sie hin und her, also loslassen, wenn sie über dem richtigen Platz sind.

var _pendel: float = 0.0
var _seil: MeshInstance3D = null
var _katze: MeshInstance3D = null
var _dampf: CPUParticles3D = null

func titel() -> String: return "Der Dampfkran im Lager"
func hilfe() -> String: return "Kran fahren. Die Ware pendelt am Haken: [E], wenn das Licht am richtigen Platz ist. Volle Reihen fahren ab"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 15.0, "s": [
	["m", "Packen wie bisher, volle Reihen fahren ab."],
	["s", "Neu: Ein Dampfkran hebt die Waren, und am Haken pendeln sie."],
	["e", "[E]: loslassen, wenn das Licht auf dem richtigen Platz liegt."]]}

func aufbauen() -> void:
	super.aufbauen(); quader(Vector3(1.9, 0.05, 0.05), Color("5b6670"), Vector3(0, 2.02, 0.0)); _katze = quader(Vector3(0.16, 0.08, 0.10), Color("c98a3f"), Vector3(0, 1.97, 0)); _seil = walze(0.008, 1.0, Color("3a3230"), Vector3.ZERO)
	_dampf = funken(Color("f4f6f7"), Vector3(0, 2.05, 0), 14, 0.04); _dampf.gravity = Vector3(0, 0.5, 0); _dampf.emitting = true

func geduld() -> float: return super.geduld() + 1.2
func stelle() -> float: return clampf((zeiger.x * 0.5 + 0.5) * (felder().x - 1) + 0.85 * sin(_pendel), 0.0, felder().x - 1.0)
func wahl() -> int: return roundi(stelle())

func schritt(dt: float) -> void:
	_pendel += dt * 2.6; super.schritt(dt); var kx: float = ((zeiger.x * 0.5 + 0.5) * (felder().x - 1) + breite() * 0.5 - SPALTEN * 0.5) * B
	if _jetzt != null and _faellt < 0.0: _jetzt.position.x = (stelle() + breite() * 0.5 - SPALTEN * 0.5) * B; _jetzt.rotation.z = 0.16 * cos(_pendel)
	elif _jetzt != null: _jetzt.rotation.z = 0.0
	_katze.position.x = lerpf(_katze.position.x, kx, minf(1.0, dt * 12.0)); _dampf.position.x = _katze.position.x; _seil.visible = _jetzt != null and _faellt < 0.0
	if _seil.visible: var a: Vector3 = _katze.position; var b: Vector3 = _jetzt.position + Vector3(0, 0.20, 0); _seil.position = (a + b) * 0.5; _seil.scale = Vector3(1, a.distance_to(b), 1); _seil.rotation.z = atan2(b.x - a.x, a.y - b.y)

func _absetzen(b: int) -> void: _jetzt.rotation.z = 0.0; super._absetzen(b)
