extends "res://game/work/SawGame.gd"
## Bretter ab Stufe 3: Altes Holz mit Nägeln. Man folgt der Linie, weicht aber rechtzeitig jedem Nagel aus.

const NAH: float = 0.30                         # so weit vor und nach dem Nagel zählt nur das Ausweichen
const FREI: float = 0.045
var naegel: Array = []                          # {s, z, n, vorbei}
var getroffen: int = 0
var ausgewichen: int = 0

func titel() -> String: return "Um die Nägel sägen"
func hilfe() -> String: return "Maus oder Pfeiltasten: Brett schieben. Folge der Linie, aber säge außen um jeden Nagel herum"
func guete() -> float: return clampf(super.guete() - 0.14 * getroffen * 3.0 / anzahl, 0.0, 1.0)
func meldung() -> String:
	var n: Dictionary = naechster()
	return "Nagel! Ausweichen!" if not n.is_empty() and _abstand > FREI and absf(float(n["s"]) - _s) < NAH else super.meldung()
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 9.0, "v": 9.0, "s": [
	["m", "Nach links und rechts bewegen: So schiebst du das Brett unter dem Blatt."],
	["s", "Folge der Kreidelinie. Steckt ein Nagel darin, säge in einem kleinen Bogen daran vorbei."],
	["s", "Der blaue Bogen zeigt die freie Seite. Danach geht es zurück auf die Linie."]]}

func _neues_brett() -> void:
	super._neues_brett(); naegel = []
	for s in nagelstellen():
		var seite: float = 1.0 if linie(s) < 0.0 else -1.0
		var n: Node3D = teil("Nagel", _brett); n.position = Vector3(LANG * 0.5 - s, 0.055, linie(s)); naegel.append({"s": s, "z": linie(s), "seite": seite, "vorbei": false, "n": n})
	_band(0.006, Color("6fb8ee"), bogen, _brett, 0.0570)

func nagelstellen() -> Array: return [0.55 + zufall.randf_range(-0.12, 0.16), 1.50 + zufall.randf_range(-0.12, 0.16)]

## Wunschweg: die Linie, neben Nägeln im Bogen
func bogen(s: float) -> float:
	var z: float = linie(s)
	for n in naegel: z = lerpf(z, float(n["z"]) + float(n["seite"]) * 0.085, smoothstep(NAH, 0.07, absf(s - float(n["s"]))))
	return z

func soll(s: float) -> float: return bogen(s)

func naechster() -> Dictionary:
	for n in naegel:
		if not n["vorbei"]: return n
	return {}

func schritt(dt: float) -> void:
	var vor: int = _nr; super.schritt(dt)
	if _nr != vor: return
	for n in naegel:
		if n["vorbei"] or _s < float(n["s"]): continue
		n["vorbei"] = true
		if absf(-_z - float(n["z"])) < FREI / leicht:
			getroffen += 1; klang.emit("anvil", 1.7); _abstand = 1.0; wegwerfen_(n["n"])
			_spaene.color = Color("ffd36b")
		else: ausgewichen += 1; _spaene.color = Color.WHITE; klang.emit("pick", 1.5)

func wegwerfen_(n: Node3D) -> void:
	var g: Vector3 = to_local(n.global_position); n.get_parent().remove_child(n); add_child(n); n.position = g; werfen(n, g + Vector3(-0.5, 0.0, 0.5), 0.4, 0.5, n.queue_free)

func zug() -> Array: return [Vector2(-bogen(_s + 0.05) / WEG, 0), false]
