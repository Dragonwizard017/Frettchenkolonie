extends "res://game/work/stufen/WasserDoppel.gd"
## Brunnen ab Stufe 3: Dieselben zwei Eimer, aber jetzt kommt manchmal etwas mit hoch. Verlorene Schätze gibst du mit aus, Frösche lässt du wieder hinunter.

const SACHEN: Array = [["Goldkrone", 0.50], ["Gloeckchen", 0.75], ["Apfel", 0.9], ["Birne", 0.9]]
var frosch: bool = false
var _drin: Node3D = null
var _oben: bool = false
var _reihe: Array = []

func titel() -> String: return "Fundsachen im Eimer"
func hilfe() -> String: return "Maus oder Pfeiltasten: Eimer hoch und runter. [E]: am grünen Ring ausgießen. Sitzt ein Frosch darin, nicht gießen, sondern wieder hinunterlassen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 16.0, "v": 9.0, "s": [
	["m", "Nach rechts kommt der rechte Eimer hoch, nach links der linke. Das kennst du schon."],
	["e", "[E] drücken, wenn der volle Eimer im grünen Ring hängt. Manchmal liegt ein verlorener Schatz darin."],
	["s", "Neu: Sitzt ein Frosch im Eimer, nicht ausgießen! Zieh gleich die andere Seite hoch, dann hüpft er unten hinaus."]]}

func aufbauen() -> void:
	anzahl = menge(13, 4)
	for i in anzahl: _reihe.append("frosch" if i % 4 == 2 else ("fund" if i % 2 else ""))
	super.aufbauen(); anzahl = _reihe.size(); dauer = 38.0; _fuellen()

func _fuellen() -> void:
	if _drin != null: _drin.queue_free(); _drin = null
	_oben = false; frosch = nr < _reihe.size() and _reihe[nr] == "frosch"
	if nr >= _reihe.size() or _reihe[nr] == "": return
	var w: Array = ["Frosch", 0.95] if frosch else SACHEN[nr % SACHEN.size()]
	_drin = teil(w[0], _eimer[1 if soll > 0 else 0]); _drin.scale = Vector3.ONE * float(w[1]); _drin.position = Vector3(0, 0.02, 0)

func schritt(dt: float) -> void:
	super.schritt(dt)
	if _drin != null: _drin.position.y = (0.05 if frosch else 0.03) + 0.012 * sin(zeit * 5.0); _drin.rotation.y += dt * (0.4 if frosch else 1.2)
	if not frosch or fertig: return
	if absf(p - soll) < 0.35 and not _oben: _oben = true; _wort = "Ein Frosch! Lass ihn wieder hinunter"; klang.emit("bubble", 0.8)
	if _oben and p * soll < -0.25: _punkte += 1.0; _wort = "Platsch, da hüpft er davon!"; platzen(_guss, Vector3(soll * X, 0.52, 0.1)); klang.emit("splash", 1.7); _weiter()

func _ausgiessen(q: float) -> void:
	if frosch: strafe(0.5); _wort = "Quak! Der wollte wieder hinunter"; klang.emit("bubble", 0.7)
	else: super._ausgiessen(q)
	if not frosch and _drin != null: _wort = "Das hat jemand vermisst!"; klang.emit("anvil", 1.6); var d: Node3D = _drin; _drin = null; d.reparent(self); wegwerfen(d, Vector3(0.75, 0.55, 0.45), 0.35, 0.5)

func _weiter() -> void: super._weiter(); _fuellen()

func zug() -> Array:
	if frosch and _oben: return [Vector2(-soll, 0), false]
	return super.zug() if not frosch else [super.zug()[0], false]
