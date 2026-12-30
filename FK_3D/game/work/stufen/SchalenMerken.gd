extends "res://game/work/BowlsGame.gd"
## Essen ab Stufe 3: Dieselben Schalen, aber die Gäste sagen ihren Wunsch nur einmal. Nach kurzer Zeit verschwindet er, dann muss man ihn wissen.
## SchalenBahn (4) baut darauf auf.

const SEHEN: float = 2.4
var _seh: Array = [0.0, 0.0, 0.0]                # so lange ist der Wunsch noch zu sehen
var _frage: Array = []

func titel() -> String: return "Wünsche merken"
func hilfe() -> String: return "Wünsche merken, bevor sie verschwinden. Pfeiltasten: Schale wählen, [E]: Frucht hineinschneiden"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 13.0, "s": [
	["s", "Neu: Die Gäste zeigen ihren Wunsch nur kurz. Merk ihn dir, bevor er verschwindet."],
	["m", "Welche Schale wollte die Frucht auf dem Brett? Dorthin gehen."],
	["e", "[E]: hineinschneiden. Passt sie, siehst du den Rest noch einmal kurz."]]}

func aufbauen() -> void:
	super.aufbauen(); _wort = "Gut hinsehen und merken!"; _pause = 1.4 if not vorfuehrung else 0.6
	for i in 3:
		var f: Label3D = schrift("?", 0.15, Color("fff3d6"), Vector3(_x(i), 0.30, -0.18)); f.outline_size = 22; f.outline_modulate = Color("3a2417"); f.visible = false; _frage.append(f)

func _wunsch_zeigen(i: int) -> void: super._wunsch_zeigen(i); _seh[i] = SEHEN * leicht if (schalen[i] as Array).size() > 1 else 1.1 * leicht

func schritt(dt: float) -> void:
	super.schritt(dt)
	for i in 3:
		if frucht >= 0 or _pause > 0.3: _seh[i] = float(_seh[i]) - dt
		var offen: bool = float(_seh[i]) > 0.0; (_frage[i] as Node3D).visible = not offen
		for n in _wuensche[i]: (n as Node3D).visible = offen; (n as Node3D).scale = Vector3.ONE * 0.75 * clampf(float(_seh[i]) * 4.0, 0.05, 1.0)

func zug() -> Array:
	for i in 3:
		if frucht >= 0 and braucht(i, frucht): return [Vector2((platz_von(i) - 1) / 1.5, 0), wahl == i and fmod(zeit, 0.5) < 0.1]
	return [zeiger, false]
func platz_von(i: int) -> int: return i
