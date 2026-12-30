extends "res://game/work/stufen/RatDampf.gd"
## Rathaus auf Stufe 5: Stempeln mit Rohrpost und Dampfarm wie bisher. Dazu bekommen Bürger ein Foto fürs Familienbuch:
## Sie wippen hinter dem Tisch hin und her, und man löst aus, wenn sie genau im Rahmen sind.

const ORT: Vector3 = Vector3(0.0, 0.42, -1.05)
var foto: float = -1.0                           # >= 0: gerade wird fotografiert
var fotos: int = 0
var _bis: int = 3
var _rahmen: Node3D = null
var _blitz: MeshInstance3D = null
var _hell: float = 0.0
var _phase: float = 0.0

func titel() -> String: return "Stempel und Familienfoto"
func hilfe() -> String: return "Stempeln wie bisher. Erscheint der goldene Rahmen: [E], wenn der Bürger genau in der Mitte ist"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 18.0, "s": [
	["m", "Anträge stempeln wie bisher, mit Rohrpost und Eilbriefen."],
	["s", "Neu: Zwischendurch möchte ein Bürger ein Foto. Dann erscheint ein goldener Rahmen."],
	["e", "[E]: auslösen, wenn er genau in der Mitte steht."]]}

func aufbauen() -> void:
	super.aufbauen(); _bis = 3 if not vorfuehrung else 2; _rahmen = Node3D.new(); _rahmen.position = ORT; add_child(_rahmen)
	for q in [-1.0, 1.0]: quader(Vector3(0.03, 0.86, 0.03), Color("ffcf4d"), Vector3(0.34 * q, 0, 0), _rahmen, 0.3); quader(Vector3(0.71, 0.03, 0.03), Color("ffcf4d"), Vector3(0, 0.43 * q, 0), _rahmen, 0.3)
	_blitz = quader(Vector3(0.66, 0.84, 0.01), Color.WHITE, ORT); _blitz.material_override = stoff(Color(1, 1, 1, 0.0), 0.0, true); _rahmen.visible = false; _blitz.visible = false

func _naechster(pause: float) -> void:
	super._naechster(pause)
	if _bleibt: return
	_bis -= 1
	if _bis <= 0 and gezaehlt < anzahl: _bis = 4; foto = 0.0; _phase = zufall.randf_range(0.8, 1.6) * (1.0 if zufall.randf() < 0.5 else -1.0); _rahmen.visible = true; _wort = "Bitte lächeln!"

func versatz(vor: float = 0.0) -> float: return 0.62 * sin(_phase + signf(_phase) * (foto + vor) * 2.6)

func schritt(dt: float) -> void:
	_hell = maxf(0.0, _hell - dt * 3.0); _blitz.visible = _hell > 0.0; (_blitz.material_override as StandardMaterial3D).albedo_color.a = _hell * 0.7
	if foto < 0.0: _gast.position.x = lerpf(_gast.position.x, 0.0, minf(1.0, dt * 6.0)); super.schritt(dt); return
	foto += dt; _gast.position.x = versatz()
	if gedrueckt and foto > 0.3: _klick(absf(versatz()) < 0.15 * leicht)
	elif foto > 3.4: _klick(false)

func _klick(gut: bool) -> void:
	foto = -1.0; _rahmen.visible = false; _hell = 1.0; gezaehlt += 1; klang.emit("pick", 2.0); _wort = "Ein schönes Bild!" if gut else "Da ist nur ein Ohr drauf"
	if gut: richtig += 1; fotos += 1; folge += 1
	var n: Node3D = Node3D.new(); add_child(n); n.position = ORT; quader(Vector3(0.15, 0.18, 0.008), Color("fffaf0"), Vector3.ZERO, n); quader(Vector3(0.12, 0.12, 0.010), Color("6fa8c8") if gut else Color("4a4446"), Vector3(0, 0.015, 0.002), n); werfen(n, Vector3(0.98, 0.10 + 0.012 * fotos, 0.10), 0.3, 0.5)

func zug() -> Array: return [zeiger, foto > 0.45 and absf(versatz()) < 0.06] if foto >= 0.0 else []
