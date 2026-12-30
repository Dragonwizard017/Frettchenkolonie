extends Fassung
## Essen ab Stufe 4: Die Küchenbahn. Ein kleiner Zug fährt um den Tisch. Jeder Wagen will eine andere Speise. Im richtigen Moment fallen lassen!

const R: float = 0.50
const W: int = 4
const TEMPO: float = 1.15
const SPEISEN: Array = ["Apfel", "Blaubeere", "Birne", "Karotte"]
const FARBEN: Array = ["e58a7a", "7fb7d8", "8ccf8a", "f0c35a"]
const VORNE: float = PI * 0.5
var winkel: float = 0.0
var speise: int = 0
var _lok: Node3D = null
var _wagen: Array = []
var _ding: Node3D = null
var _rutsche: Node3D = null
var _dampf: CPUParticles3D = null
var _ziel: MeshInstance3D = null
var _laut: float = 0.0
var _rest: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, 0.08, 0.0)

func titel() -> String: return "Die Küchenbahn"
func hilfe() -> String: return "[E]: Speise fallen lassen, wenn der Wagen mit derselben Farbe unter der Rutsche ist"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Die Küchenbahn fährt im Kreis. Jeder Wagen hat eine Farbe und will eine Speise."],
	["s", "An der Rutsche hängt die nächste Speise. Der Ring zeigt die Farbe des Wagens."],
	["e", "[E] drücken, wenn dieser Wagen vorn unter der Rutsche ankommt."]]}

func aufbauen() -> void:
	dauer = 42.0; anzahl = menge(13, 3); _wort = "Bitte einsteigen!"; blick(Vector3(0.0, 0.92, 1.42), Vector3(0.0, 0.10, 0.05))
	walze(R + 0.16, 0.02, Color("c4925c"), Vector3(0, 0.0, 0))
	for r in [R - 0.045, R + 0.045]: ring(r, 0.012, Color("8f9aa3"), Vector3(0, 0.016, 0))
	for i in 28: var s: MeshInstance3D = quader(Vector3(0.15, 0.010, 0.030), Color("8a5a38"), Vector3(cos(i * TAU / 28), 0.012, sin(i * TAU / 28)) * Vector3(R, 1, R)); s.rotation.y = -i * TAU / 28
	var k: Node3D = teil("Schale"); k.scale = Vector3.ONE * 1.4; k.position = Vector3(0, 0.01, 0)
	for i in 4: var n: Node3D = teil(SPEISEN[i], k); n.position = Vector3(0.05 * cos(i * 1.57), 0.04, 0.05 * sin(i * 1.57)); n.scale = Vector3.ONE * 0.6
	_lok = teil("Kuechenlok"); _lok.scale = Vector3.ONE * 0.85
	for i in W:
		var n: Node3D = teil("Kuechenwagen"); n.scale = Vector3.ONE * 0.85; _wagen.append({"n": n, "voll": null}); var f: MeshInstance3D = quader(Vector3(0.10, 0.07, 0.008), Color(FARBEN[i]), Vector3(-0.09, 0.27, 0), n, 0.3); f.rotation.y = 0.0; walze(0.006, 0.20, Color("8a5a38"), Vector3(-0.135, 0.20, 0), n)
	_rutsche = Node3D.new(); _rutsche.position = Vector3(0, 0.50, R); add_child(_rutsche); walze(0.10, 0.13, Color("c9cdd0"), Vector3(0, 0.06, 0), _rutsche, 0.0, 0.14); quader(Vector3(0.03, 0.50, 0.03), Color("7f8a93"), Vector3(0.17, -0.20, 0.0), _rutsche); quader(Vector3(0.20, 0.03, 0.03), Color("7f8a93"), Vector3(0.08, 0.05, 0.0), _rutsche)
	_ziel = ring(0.13, 0.014, Color.WHITE, Vector3(0, 0.36, R)); _dampf = funken(Color("f2f4f5"), Vector3.ZERO, 16, 0.03); _dampf.gravity = Vector3(0, 0.6, 0); _dampf.emitting = true; winkel = VORNE - 1.4; _naechste()

func _wa(i: int) -> float: return winkel - (i + 1) * 0.80 - (0.06 if i > 0 else 0.0)
## Weg des Wagens i bis unter die Rutsche, -PI..PI, positiv = kommt noch
func bis(i: int) -> float: return wrapf(VORNE - _wa(i), -PI, PI)

func _naechste() -> void:
	var a: Array = range(W).filter(func(i): return (_wagen[i]["voll"] == null) and wrapf(VORNE - _wa(i), 0.0, TAU) > 0.75); var best: int = -1; var weit: float = 99.0; var wahl: Array = []
	for i in a:
		var d: float = wrapf(VORNE - _wa(i), 0.0, TAU)
		if d < 3.2: wahl.append(i)
		if d < weit: weit = d; best = i
	speise = wahl[zufall.randi_range(0, wahl.size() - 1)] if not wahl.is_empty() else best; _rest = wrapf(VORNE - _wa(speise), 0.0, TAU) + 0.45
	_ding = teil(SPEISEN[speise], _rutsche); _ding.position = Vector3(0, -0.10, 0); _ding.scale = Vector3.ONE * 0.9; aufploppen(_ding, 0.2); farbe(_ziel, Color(FARBEN[speise]))

func schritt(dt: float) -> void:
	_pause -= dt; winkel += TEMPO * dt; _laut -= dt
	if _laut <= 0.0: _laut = 0.42; klang.emit("rustle", 2.0)
	_setzen(_lok, winkel); _dampf.position = _lok.position + Vector3(0, 0.30, 0)
	for i in W:
		_setzen(_wagen[i]["n"], _wa(i))
		if _wagen[i]["voll"] != null and cos(_wa(i)) < -0.8: (_wagen[i]["voll"] as Node).queue_free(); _wagen[i]["voll"] = null
	_ziel.scale = Vector3.ONE * (1.15 if speise >= 0 and absf(bis(speise)) < 0.16 else 1.0)
	if nr >= anzahl:
		if _schluss < 0.0: _schluss = 0.0; _wort = "Alles ausgeliefert, tut tut!"; klang.emit("wind", 1.8)
		abschluss(dt, 0.9); return
	if speise < 0:
		if _pause <= 0.0: _naechste()
		return
	_rest -= TEMPO * dt
	if _rest <= 0.0: _wort = "Der Wagen ist vorbei"; _ablegen(0.0, -1); return
	if gedrueckt and _pause <= 0.0:
		var e: float = absf(bis(speise)); var q: float = clampf(1.0 - (e - 0.11 * leicht) / 0.16, 0.0, 1.0); var w: int = -1
		for i in W:
			if absf(bis(i)) < 0.27: w = i
		_wort = "Sitzt!" if q > 0.8 else ("Gerade noch" if q > 0.0 else ("Falscher Wagen" if w >= 0 else "Auf die Schienen gefallen")); _ablegen(q, w)

func _setzen(n: Node3D, a: float) -> void: n.position = Vector3(cos(a) * R, 0.02, sin(a) * R); n.rotation.y = -a - PI * 0.5

func _ablegen(q: float, w: int) -> void:
	nr += 1; _punkte += q; _pause = 0.25; var n: Node3D = _ding; _ding = null; var war: int = speise; speise = -1; klang.emit("bubble" if q > 0.5 else "rustle", 1.6)
	if q > 0.0 and w == war: n.reparent(_wagen[w]["n"]); n.position = Vector3(0, 0.12, 0); n.scale = Vector3.ONE * 0.9; _wagen[w]["voll"] = n; huepfer(n, 1.3, 0.25)
	else: n.reparent(self); wegwerfen(n, Vector3(0.3, -0.4, R + 0.6), 0.2, 0.5)

func zug() -> Array: return [Vector2.ZERO, speise >= 0 and _pause <= 0.0 and absf(bis(speise)) < 0.05]
