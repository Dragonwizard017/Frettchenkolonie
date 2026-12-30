extends "res://game/work/stufen/WeizenMuehle.gd"
## Weizen ab Stufe 4: Die Mühle treibt jetzt eine Dreschmaschine. Je besser sie im Wind steht, desto schneller läuft das Band.
## Garben unter der Walze dreschen, Steine durchlassen. WeizenStroh (5) baut darauf auf.

const Y: float = 0.20
const Z: float = 0.78
var sachen: Array = []                          # {n, x, garbe}
var _naechste_x: float = 0.0
var _walze: Node3D = null
var _hieb: float = 0.0
var _korn: CPUParticles3D = null
var _funken_: CPUParticles3D = null
var _rollen: Array = []
var _stein: bool = false

func titel() -> String: return "Mühle und Dreschmaschine"
func hilfe() -> String: return "Mühle in den Wind drehen, dann läuft das Band. [E]: Walze senken, wenn eine Garbe darunter liegt. Steine durchlassen"
func meldung() -> String: return "%s   %d von %d" % [_wort, mini(nr, anzahl), anzahl]
func verlauf() -> float: return clampf(maxf(zeit / dauer, float(nr) / anzahl), 0.0, 1.0)
func guete() -> float: return clampf(_punkte / maxf(1.0, anzahl), 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 15.0, "v": 4.0, "s": [
	["m", "Dreh die Mühle in den Wind wie bisher. Neu: Sie treibt jetzt das Band an. Je mehr Wind, desto schneller."],
	["e", "[E] drücken, wenn eine Garbe genau unter der Walze liegt: Das Korn rieselt heraus."],
	["s", "Bei einem Stein nicht drücken, sonst klemmt die Maschine."]]}

func aufbauen() -> void:
	super.aufbauen(); dauer = 36.0; anzahl = menge(17, 3); _wort = "Erst Wind, dann läuft das Band"; blick(Vector3(0.0, 1.50, 2.15), Vector3(0.0, 0.52, 0.10)); _sack.position = Vector3(0.95, 0.0, 0.40)
	quader(Vector3(2.5, 0.03, 0.30), Color("6b4a34"), Vector3(0, Y - 0.02, Z)); quader(Vector3(2.5, 0.05, 0.03), Color("b07b4a"), Vector3(0, Y - 0.02, Z + 0.17)); quader(Vector3(2.5, 0.05, 0.03), Color("b07b4a"), Vector3(0, Y - 0.02, Z - 0.17))
	for i in 9: _rollen.append(quader(Vector3(0.02, 0.006, 0.28), Color("8a6548"), Vector3((i - 4) * 0.28, Y - 0.003, Z)))
	for x in [-0.16, 0.16]: quader(Vector3(0.035, 0.50, 0.035), Color("8a5a38"), Vector3(x, Y + 0.22, Z - 0.19))
	quader(Vector3(0.40, 0.045, 0.05), Color("8a5a38"), Vector3(0, Y + 0.47, Z - 0.19)); schlauch(PackedVector3Array([Vector3(0, 0.62, -0.02), Vector3(0, 0.64, 0.30), Vector3(0, Y + 0.49, Z - 0.21)]), 0.012, Color("4a3a33"))
	_walze = Node3D.new(); add_child(_walze); walze(0.075, 0.28, Color("8f9aa3"), Vector3.ZERO, _walze).rotation.x = PI * 0.5
	for i in 6: quader(Vector3(0.03, 0.03, 0.28), Color("5b6670"), Vector3(cos(i * TAU / 6), sin(i * TAU / 6), 0) * 0.078, _walze)
	_korn = splitter(Color("f0c24a"), Vector3.ZERO, 36, 0.016); _funken_ = splitter(Color("ffb060"), Vector3.ZERO, 18, 0.02); _naechste_x = -0.35
	for i in 5: _nachlegen()

func _nachlegen() -> void:
	_stein = sachen.size() > 1 and not _stein and zufall.randf() < 0.32; var n: Node3D = teil("Garbe" if not _stein else "Fels_%d" % zufall.randi_range(1, 3)); n.scale = Vector3.ONE * (0.72 if not _stein else 0.55)
	if not _stein: n.rotation = Vector3(0, 0, -PI * 0.5)
	sachen.append({"n": n, "x": _naechste_x, "garbe": not _stein}); _naechste_x -= zufall.randf_range(0.40, 0.62)

func _band() -> float: return 0.10 + 0.62 * _v
func _schlag_erlaubt() -> bool: return _pause <= 0.0

func _arbeiten(dt: float, _kraft: float) -> void:
	if abschluss(dt, 0.9): return
	_hieb = move_toward(_hieb, 0.0, dt * 4.5); _walze.position = Vector3(0, Y + 0.33 - 0.19 * sin(_hieb * PI), Z); _walze.rotation.z -= dt * (1.0 + 9.0 * _v); var weg: float = _band() * dt; _naechste_x += weg
	for r in _rollen: (r as Node3D).position.x = wrapf((r as Node3D).position.x + weg, -1.24, 1.24)
	if _naechste_x > -1.35: _nachlegen()
	for s in sachen.duplicate():
		s["x"] = float(s["x"]) + weg; var n: Node3D = s["n"]; n.visible = float(s["x"]) > -1.25; n.position = Vector3(float(s["x"]) - (0.11 if s["garbe"] else 0.0), Y + (0.062 if s["garbe"] else 0.01), Z)
		if float(s["x"]) > 0.16 * leicht and not s.has("durch"):
			s["durch"] = true
			if s["garbe"]: nr += 1; _wort = "Die Garbe ist durchgerutscht"
			else: _wort = "Stein durchgelassen, gut!"
		if float(s["x"]) > 1.2: sachen.erase(s); wegwerfen(n, Vector3(1.5, 0.0, Z), 0.08, 0.35)
	if gedrueckt and _schlag_erlaubt(): _dreschen()
	sack = clampf(_punkte / anzahl, 0.0, 1.0); _sack.scale = Vector3(lerpf(0.55, 1.0, sack), lerpf(0.35, 1.0, sack), lerpf(0.55, 1.0, sack))
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Alles gedroschen!"

func _dreschen() -> void:
	_hieb = 1.0; _pause = 0.26; klang.emit("hammer", 0.8)
	for s in sachen:
		if s.has("durch") or absf(float(s["x"])) > 0.16 * leicht: continue
		s["durch"] = true
		if not s["garbe"]: strafe(0.7); _wort = "Krach! Das war ein Stein"; platzen(_funken_, Vector3(0, Y + 0.1, Z)); klang.emit("anvil", 0.7); return
		var q: float = clampf(1.0 - (absf(float(s["x"])) - 0.055 * leicht) / 0.13, 0.3, 1.0); nr += 1; _punkte += q; _wort = "Es rieselt!" if q > 0.8 else "Nur halb getroffen"; platzen(_korn, Vector3(0, Y + 0.1, Z)); klang.emit("bubble", 1.3); (s["n"] as Node3D).scale = Vector3(0.72, 0.72, 0.25); _gedroschen(); return
	strafe(0.3); _wort = "Leerer Schlag"

func _gedroschen() -> void: pass

func zug() -> Array:
	var druck: bool = _schluss < 0.0 and _pause <= 0.0 and sachen.any(func(s): return s["garbe"] and not s.has("durch") and absf(float(s["x"])) < 0.03)
	return [dreh_ziel(wrapf(wind - drehsumme, -PI, PI)), druck]
