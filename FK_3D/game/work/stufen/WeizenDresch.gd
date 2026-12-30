extends Fassung
## Weizen ab Stufe 4: Die Dreschmaschine. Garben auf dem Band dreschen, aber die Walze hoch lassen, wenn ein Stein kommt.

const Y: float = 0.52
var sachen: Array = []                          # {n, x, garbe, weg}
var tempo_band: float = 0.62
var _walze: Node3D = null
var _hieb: float = 0.0
var _korn: CPUParticles3D = null
var _funk: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _haufen: Node3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.72, 0.0); feld_kamera = Vector3(0.0, 1.10, 1.95)

func titel() -> String: return "Die Dreschmaschine"
func hilfe() -> String: return "[E]: Walze senken, wenn eine Garbe genau darunter liegt. Steine durchlassen"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Das Band bringt Garben zur Dreschmaschine. Manchmal liegt ein Stein dabei."],
	["e", "[E] drücken, wenn eine Garbe genau unter der Walze liegt: Das Korn rieselt heraus."],
	["s", "Bei einem Stein nicht drücken, sonst klemmt die Maschine."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(23, 5); _wort = "Dampf ist da!"; blick(Vector3(0.0, 1.10, 1.95), Vector3(0.0, 0.70, 0.0))
	teil("Laufband").position = Vector3(0, Y, 0); teil("Dreschmaschine").position = Vector3(0, 0.10, -0.12); _walze = teil("Dreschwalze"); _walze.scale = Vector3(0.62, 1.0, 1.0)
	for x in [-1.1, 1.1]: quader(Vector3(0.09, Y - 0.06, 0.34), Color("6f5a48"), Vector3(x, (Y - 0.06) * 0.5, 0))
	_haufen = teil("Kornhaufen"); _haufen.position = Vector3(0.45, 0.0, 0.50); _haufen.scale = Vector3.ONE * 0.05; _korn = splitter(Color("f0c24a"), Vector3.ZERO, 36, 0.016); _funk = splitter(Color("ffb060"), Vector3.ZERO, 18, 0.02); _dampf = funken(Color("eceff1"), Vector3(0.28, 1.55, -0.17), 16, 0.05); _dampf.gravity = Vector3(0, 0.5, 0); _dampf.emitting = true
	var x: float = -1.0; var stein: bool = false
	for i in anzahl:
		stein = i > 1 and not stein and zufall.randf() < 0.36; var n: Node3D = teil("Garbe" if not stein else "Fels_%d" % (1 + i % 3))
		if stein: n.scale = Vector3.ONE * 0.62
		else: n.rotation = Vector3(0, 0, -PI * 0.5)
		sachen.append({"n": n, "x": x, "garbe": not stein, "weg": false}); x -= zufall.randf_range(0.46, 0.78)

func schritt(dt: float) -> void:
	_pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 4.5); tempo_band = lerpf(0.62, 0.80, float(nr) / anzahl); _walze.position = Vector3(0, Y + 0.44 - 0.24 * sin(_hieb * PI), 0.0); _walze.rotation.x += dt * 9.0
	for s in sachen:
		if s["weg"]: continue
		var alt: float = s["x"]; s["x"] = alt + tempo_band * dt; var n: Node3D = s["n"]; n.visible = float(s["x"]) > -1.25; n.position = Vector3(float(s["x"]) - (0.15 if s["garbe"] else 0.0), Y + (0.085 if s["garbe"] else 0.01), 0)
		if float(s["x"]) > 0.17 * leicht and not s.has("durch"):
			s["durch"] = true; nr += 1
			if s["garbe"]: _wort = "Die Garbe ist durchgerutscht"
			else: _punkte += 1.0; _wort = "Stein durchgelassen, gut!"
		if float(s["x"]) > 1.12: s["weg"] = true; wegwerfen(n, Vector3(1.45, 0.1, 0.1), 0.08, 0.35)
	if gedrueckt and _pause <= 0.0: _dreschen()
	_haufen.scale = Vector3.ONE * lerpf(0.05, 0.75, sqrt(clampf(_punkte / anzahl, 0.0, 1.0)))
	if nr >= anzahl and _schluss < 0.0: _schluss = 0.0; _wort = "Alles gedroschen!"
	abschluss(dt, 0.9)

func _dreschen() -> void:
	_hieb = 1.0; _pause = 0.26; klang.emit("hammer", 0.8)
	for s in sachen:
		if s["weg"] or s.has("durch") or absf(float(s["x"])) > 0.17 * leicht: continue
		s["durch"] = true; nr += 1
		if not s["garbe"]: strafe(0.7); _wort = "Krach! Das war ein Stein"; platzen(_funk, Vector3(0, Y + 0.12, 0.1)); klang.emit("anvil", 0.7); return
		var q: float = clampf(1.0 - (absf(float(s["x"])) - 0.055 * leicht) / 0.14, 0.3, 1.0); _punkte += q; _wort = "Es rieselt!" if q > 0.8 else "Nur halb getroffen"; platzen(_korn, Vector3(0, Y + 0.12, 0.12)); klang.emit("bubble", 1.3); s["weg"] = true; var n: Node3D = s["n"]; n.scale = Vector3(1.0, 1.0, 0.25); wegwerfen(n, Vector3(1.2, Y, 0.0), 0.05, 0.6); return
	strafe(0.3); _wort = "Leerer Schlag"

func zug() -> Array:
	for s in sachen:
		if not s["weg"] and not s.has("durch") and s["garbe"] and absf(float(s["x"])) < 0.03: return [Vector2.ZERO, _pause <= 0.0]
	return [Vector2.ZERO, false]
