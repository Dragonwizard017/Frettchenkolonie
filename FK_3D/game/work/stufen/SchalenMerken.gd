extends Fassung
## Essen ab Stufe 3: Gäste am Tisch. Jeder zeigt kurz, was er essen möchte. Merk es dir und bring jedem das Richtige.

const G: int = 3
const SPEISEN: Array = ["Apfel", "Laib", "Karotte", "Blaubeere", "Pilz", "Salat"]
var wunsch: Array = [0, 1, 2]
var satt: Array = [false, false, false]
var speise: int = -1
var phase: String = "zeigen"
var _uhr: float = 0.0
var _runde: int = 0
var _runden: int = 5
var _reihe: Array = []
var _gaeste: Array = []
var _blasen: Array = []
var _bilder: Array = [null, null, null]
var _haube: Node3D = null
var _teller: Node3D = null
var _essen: Node3D = null
var _marke: MeshInstance3D = null
var _rest: float = 0.0

func _init() -> void: blickpunkt = Vector3(0.0, 0.16, -0.05)

func titel() -> String: return "Was darf es sein?"
func felder() -> Vector2i: return Vector2i(G, 0)
func hilfe() -> String: return "Merk dir die Wünsche. Maus oder Pfeiltasten: Gast wählen. [E]: servieren"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 14.0, "v": 9.0, "s": [
	["s", "Drei Gäste zeigen in ihrer Sprechblase, was sie essen möchten. Merk es dir!"],
	["m", "Die Blasen verschwinden. Nach links und rechts: Wer hatte bestellt, was auf dem Teller liegt?"],
	["e", "[E] drücken: servieren. Der Gast freut sich, wenn es stimmt."]]}

func aufbauen() -> void:
	dauer = 38.0; _runden = menge(5, 1); anzahl = _runden * G
	for i in G:
		var n: Node3D = teil("Frettchenkind"); n.position = Vector3(_x(i), 0.03, -0.24); n.scale = Vector3.ONE * 1.25; _gaeste.append(n)
		var b := Node3D.new(); b.position = Vector3(_x(i), 0.51, -0.24); add_child(b); _blasen.append(b); var k: MeshInstance3D = kugel(0.125, Color("86bfdf"), Vector3(0, 0, -0.06), b, 0.12); k.scale.z = 0.25; kugel(0.022, Color("86bfdf"), Vector3(0.03, -0.135, -0.04), b, 0.12)
	_teller = Node3D.new(); _teller.position = Vector3(0, 0.02, 0.24); add_child(_teller); walze(0.13, 0.014, Color("f7f0e0"), Vector3.ZERO, _teller, 0.0, 0.15)
	_haube = teil("Servierhaube", _teller); _marke = ring(0.17, 0.014, Color("ffc15e"), Vector3.ZERO); _neue_runde()

func _x(i: int) -> float: return (i - 1) * 0.54

func _neue_runde() -> void:
	var a: Array = range(SPEISEN.size())
	for i in range(a.size() - 1, 0, -1): var j: int = zufall.randi_range(0, i); var h: int = a[i]; a[i] = a[j]; a[j] = h
	wunsch = a.slice(0, G); satt = [false, false, false]; _reihe = wunsch.duplicate(); var j2: int = zufall.randi_range(0, G - 1); _reihe.append(_reihe.pop_at(j2))
	if zufall.randf() < 0.5: _reihe.reverse()
	phase = "zeigen"; _uhr = lerpf(1.9, 1.4, float(_runde) / maxf(1.0, _runden)) * leicht; _wort = "Merk dir die Wünsche!"; speise = -1
	for i in G: _bild(i, wunsch[i])

func _bild(i: int, s: int) -> void:
	if _bilder[i] != null: (_bilder[i] as Node).queue_free(); _bilder[i] = null
	(_blasen[i] as Node3D).visible = s >= 0
	if s < 0: return
	var n: Node3D = teil(SPEISEN[s], _blasen[i]); n.scale = Vector3.ONE * _gr(s); n.position = Vector3(0, -0.04, 0.03); _bilder[i] = n

static func _gr(s: int) -> float: return 0.55 if SPEISEN[s] == "Laib" else 0.95

func schritt(dt: float) -> void:
	_pause -= dt; var w: int = feld(G); _marke.visible = phase == "servieren"; _marke.position = Vector3(_x(w), 0.02, -0.22)
	for i in G: (_gaeste[i] as Node3D).position.y = 0.03 + (0.05 * absf(sin(zeit * 7.0)) if satt[i] else 0.0)
	_haube.position = _haube.position.lerp(Vector3(0, 0.0, 0.0) if speise < 0 else Vector3(0.22, 0.10, 0.05), minf(1.0, dt * 14.0)); _haube.rotation.z = lerpf(_haube.rotation.z, 0.0 if speise < 0 else -0.7, minf(1.0, dt * 14.0))
	if phase == "zeigen":
		_uhr -= dt
		if _uhr > 0.0: return
		phase = "servieren"; _wort = "Wer hatte das bestellt?"
		for i in G: _bild(i, -1)
	if speise < 0:
		if _pause > 0.0: return
		if _reihe.is_empty():
			_runde += 1
			if _runde >= _runden: fertig = true
			else: _neue_runde()
			return
		speise = _reihe.pop_front(); _essen = teil(SPEISEN[speise], _teller); _essen.scale = Vector3.ONE * _gr(speise); _essen.position = Vector3(0, 0.012, 0); _rest = 3.0 * leicht; klang.emit("pick", 1.9)
	_rest -= dt
	if _rest <= 0.0: _fertig_(false, wunsch.find(speise), "Das ist kalt geworden"); return
	if gedrueckt and _pause <= 0.0 and not satt[w]: _fertig_(int(wunsch[w]) == speise, w, "Genau richtig!" if int(wunsch[w]) == speise else "Das wollte ich nicht ...")

func _fertig_(gut: bool, w: int, wort: String) -> void:
	_wort = wort; nr += 1; _pause = 0.30; speise = -1; klang.emit("bubble" if gut else "rustle", 1.6 if gut else 0.7); var n: Node3D = _essen; _essen = null; n.reparent(self)
	if gut: _punkte += 1.0; satt[w] = true; werfen(n, Vector3(_x(w), 0.06, -0.10), 0.18, 0.28, _aufessen.bind(n))
	else: strafe(0.25); wegwerfen(n, Vector3(0.6, -0.5, 0.5), 0.25, 0.5)

func _aufessen(n: Node3D) -> void:
	var t: Tween = bewegung(); t.tween_property(n, "scale", Vector3.ONE * 0.05, 0.4); t.tween_callback(n.queue_free)

func zug() -> Array:
	if speise < 0: return [zeiger, false]
	var i: int = wunsch.find(speise); return [Vector2(i - 1.0, 0), feld(G) == i and _pause <= 0.0 and _rest < 2.8 * leicht]
