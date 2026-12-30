extends "res://game/work/HideGame.gd"
## Wohnhaus ab Stufe 3: Dieselben Becher, aber zwei Socken, eine rote und eine blaue. Erst nach dem Mischen erfährt man, welche gesucht ist.
## SockenLampe (5) baut darauf auf.

const BUNT: Array = ["d8463a", "3f7fd0"]
var unter2: int = 0                              # Becher mit der anderen Socke
var farbe_: int = 0                              # Farbe der gesuchten Socke
var _socke2: Node3D = null
var _zettel: Node3D = null

func titel() -> String: return "Rote oder blaue Socke?"
func hilfe() -> String: return "Beiden Socken folgen. Nach dem Mischen zeigt das Schild, welche gesucht ist. Becher wählen, [E] aufdecken"
## Raten lohnt nicht: Ein falscher Becher kostet die Hälfte eines richtigen
func guete() -> float: return clampf((richtig * 1.5 - (runde - (1 if phase != "warten" and phase != "zeigen2" else 0)) * 0.5) / runden, 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 17.0, "s": [
	["s", "Neu: Unter den Bechern liegen jetzt zwei Socken, eine rote und eine blaue. Merk dir beide!"],
	["s", "Nach dem Mischen zeigt das Schild, welche gesucht ist."],
	["e", "Den richtigen Becher wählen und mit [E] aufdecken."]]}

func aufbauen() -> void:
	super.aufbauen(); _socke2 = teil("Socke"); _socke2.scale = Vector3.ONE * 0.95; _socke2.visible = false; quader(Vector3(0.36, 0.30, 0.02), Color("f1e6cb"), Vector3(0, 0.52, -0.42)); _zettel = teil("Socke"); _zettel.position = Vector3(-0.02, 0.44, -0.39); _zettel.visible = false; _anziehen()

func _faerben(n: Node3D, c: int) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false): (m as MeshInstance3D).material_override = stoff(Color(BUNT[c]))
func _anziehen() -> void: _faerben(_socke, farbe_); _faerben(_socke2, 1 - farbe_); _faerben(_zettel, farbe_)

func schritt(dt: float) -> void:
	var vor: String = phase; super.schritt(dt); _socke2.position = Vector3(_x(platz[unter2]), 0.004, 0.02); _zettel.visible = phase == "raten" or phase == "zeigen2"
	if vor == "warten" and phase == "zeigen": unter2 = (unter + zufall.randi_range(1, N - 1)) % N; _socke2.visible = true; _wort = "Hier liegen sie, merk dir beide"
	elif phase == "zeigen": _hoch(unter2, 0.30 if _t > 0.28 else 0.0, dt)
	if vor == "zeigen" and phase == "mischen": _socke2.visible = false
	if vor == "mischen" and phase == "raten":
		if zufall.randf() < 0.5: var h: int = unter; unter = unter2; unter2 = h; farbe_ = 1 - farbe_; _anziehen()
		_wort = "Wo ist die %s Socke?" % ["rote", "blaue"][farbe_]
