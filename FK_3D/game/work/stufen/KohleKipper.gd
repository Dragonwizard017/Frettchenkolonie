extends "res://game/work/stufen/KohleKorb.gd"
## Kohle auf Stufe 5: Derselbe Förderkorb, aber oben fährt eine Lore am Schacht hin und her. [E] kippt alle Säcke auf einmal hinein,
## wenn sie genau davor steht. In manchen Säcken steckt ein Diamant, der zählt doppelt.

var _lore: Node3D = null
var _licht: MeshInstance3D = null
var _voll: int = 0
var _diamanten: int = 0
var _phase: float = 0.0

func titel() -> String: return "Kipplore und Diamanten"
func hilfe() -> String: return "Aufzug fahren und Säcke einladen. Oben [E]: alles auskippen, wenn die Lore direkt am Schacht steht"
func meldung() -> String: return super.meldung() + ("   Diamanten: %d" % _diamanten if _diamanten > 0 else "")
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": true, "n": 1, "nach": 3.0, "t": 17.0, "s": [
	["m", "Den Aufzug fährst du wie bisher. Säcke mit blauem Licht enthalten einen Diamanten."],
	["s", "Neu: Oben fährt eine Lore hin und her."],
	["e", "[E] drücken, wenn sie direkt am Schacht steht und die Lampe grün ist: Alle Säcke kippen auf einmal hinein."]]}

func aufbauen() -> void:
	super.aufbauen(); anzahl = menge(15, 3); var y: float = sohle_y(S - 1) - 0.092
	quader(Vector3(0.66, 0.012, 0.02), Color("8f9aa3"), Vector3(0.56, y, 0.40)); quader(Vector3(0.66, 0.012, 0.02), Color("8f9aa3"), Vector3(0.56, y, 0.26))
	_lore = teil("Lore3"); _lore.scale = Vector3.ONE * 0.34; _licht = kugel(0.032, Color("ffd76a"), Vector3(0.20, sohle_y(S - 1) + 0.16, 0.34), null, 1.0)

func lore_x(vor: float = 0.0) -> float: return 0.56 - 0.24 * cos((_phase + vor) * 2.3)
func passt() -> bool: return lore_x() < 0.40 + 0.03 * (leicht - 1.0)

func schritt(dt: float) -> void:
	_phase += dt; super.schritt(dt); _pause -= dt; _lore.position = Vector3(lore_x(), sohle_y(S - 1) - 0.09, 0.33); farbe(_licht, Color("7ddc7a") if passt() else Color("ffd76a"))
	if gedrueckt and _pause <= 0.0 and _schluss < 0.0: _kippen()

func _neu() -> void:
	super._neu(); var w: Dictionary = wartend[-1]; w["dia"] = zufall.randf() < 0.22
	if w["dia"]: (w["n"] as Node3D).set_meta("dia", true); kugel(0.030, Color("7fe0ff"), Vector3(0.0, 0.12, 0.07), w["n"], 1.4)

func _abliefern() -> void: _wort = "Warte auf die Lore, dann [E]"

func _kippen() -> void:
	_pause = 0.3
	if korb.is_empty() or absf(hoch - sohle_y(S - 1)) > 0.07: _wort = "Erst Säcke nach oben bringen"; klang.emit("rustle", 0.7); return
	var gut: bool = passt(); _halt = 0.3; _wort = "Volle Ladung!" if gut else "Daneben gekippt!"; klang.emit("dig" if gut else "pick", 0.9)
	for n in korb:
		nr += 1; (n as Node3D).reparent(self); wegwerfen(n, Vector3(lore_x() if gut else 0.30, sohle_y(S - 1) + (0.0 if gut else -0.9), 0.34 if gut else 0.7), 0.16, 0.4)
		if not gut: _punkte += 0.2; continue
		_punkte += 1.0
		if (n as Node3D).has_meta("dia"): _punkte += 1.0; _diamanten += 1; _wort = "Ein Diamant!"; klang.emit("anvil", 1.9)
	korb = []

func zug() -> Array:
	var oben: bool = absf(hoch - sohle_y(S - 1)) < 0.05
	if oben and not korb.is_empty(): return [Vector2(0, 1), lore_x() < 0.35 and _pause <= 0.0]
	if wartend.is_empty() and not korb.is_empty(): return [Vector2(0, 1), false]
	return super.zug()
