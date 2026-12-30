extends "res://game/work/SpotGame.gd"
## Theater auf Stufe 5: Das Schattenspiel. Derselbe Scheinwerfer, derselbe Star. Zwischendurch geht das Bühnenlicht aus, dann sieht man
## nur noch den Schatten an der Rückwand und muss danach zielen.

var dunkel: float = 0.0                          # > 0: Schattenspiel läuft
var _bis: float = 4.0
var _schatten: Node3D = null
var _wand: MeshInstance3D = null
var _wer_alt: int = -1

func titel() -> String: return "Das Schattenspiel"
func hilfe() -> String: return "Licht auf den Star richten. Geht das Bühnenlicht aus, siehst du nur seinen Schatten hinten: Dort in der Mitte steht er. [E]: Konfetti"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 1, "nach": 3.0, "t": 16.0, "s": [
	["m", "Den Star im Licht halten, wie du es kennst."],
	["s", "Neu: Geht das Bühnenlicht aus, siehst du nur noch seinen Schatten an der Wand. Der verrät dir, wo er ist."],
	["e", "Leuchtet ein Stern über ihm: [E] für Konfetti."]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 30.0; _wand = quader(Vector3(WEIT * 2.3, 1.75, 0.02), Color("e8c27a"), Vector3(0, 0.90, -TIEF - 0.32), null, 0.35); _wand.visible = false

func _schatten_bauen() -> void:
	if _schatten != null: _schatten.queue_free()
	_wer_alt = _wer; _schatten = teil("Tanzpuppe_%d" % ((_wer - 1) % 3)); _schatten.scale = Vector3(1.7, 1.7, 0.04)
	for m in _schatten.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(Color("1a1420"))
	if _schatten is MeshInstance3D: (_schatten as MeshInstance3D).material_override = stoff(Color("1a1420"))

func schritt(dt: float) -> void:
	if dunkel > 0.0:
		dunkel -= dt; _hin.y = 0.0; ort.y = move_toward(ort.y, 0.0, dt * 0.8)
		if dunkel <= 0.0: _bis = zufall.randf_range(4.0, 5.5); _wort = "Licht an!"
	else:
		_bis -= dt
		if _bis <= 0.0 and kunst <= 0.0: dunkel = 4.0 / lerpf(1.0, leicht, 0.5); _wort = "Schattenspiel!"; klang.emit("wind", 0.9)
	super.schritt(dt)
	if _wer != _wer_alt: _schatten_bauen()
	var an: bool = dunkel > 0.0; _wand.visible = an; _schatten.visible = an; _schatten.position = Vector3(ort.x, _star.position.y, -TIEF - 0.28); _schatten.rotation.z = _star.rotation.z
	_star.visible = not an or licht.distance_to(ort) < KREIS * leicht
