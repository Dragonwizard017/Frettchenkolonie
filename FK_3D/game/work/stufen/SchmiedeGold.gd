extends Fassung
## Werkzeuge auf Stufe 5: Der goldene Hammer. Der Dampfhammer aus Stufe 4 prägt jetzt Buchstaben ins Gold. Schieb die Stempelleiste so, dass der richtige unter ihm liegt.

const N: int = 5
const FELD: float = 0.165
const NAMEN: Array = ["GOLDPFOTE", "FLINKNASE", "EISENBART", "FEUERFELL", "HAMMERHERZ", "FUNKENTANZ"]
const ALPHABET: String = "ABCDEFGHIKLMNOPRSTUWZ"
var tasten: Array = []
var bis: float = 2.2                            # bis zum nächsten Schlag
var _runde: float = 1.7
var _x: float = 0.0
var _fall: float = 0.0
var _zeichen: Array = []
var _platz: Array = []
var _leiste: Node3D = null
var _stempel: Array = []
var _kopf: Node3D = null
var _licht: MeshInstance3D = null
var _funken: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _pracht: Node3D = null

func titel() -> String: return "Der goldene Hammer"
func hilfe() -> String: return "Maus oder Pfeiltasten: Stempelleiste schieben, bis der leuchtende Buchstabe unter dem Dampfhammer liegt. Er schlägt von selbst"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 11.0, "v": 9.0, "s": [
	["s", "Neu: Der Dampfhammer prägt einen Namen ins Gold. Oben leuchtet der nächste Buchstabe."],
	["m", "Nach links und rechts: Schieb die Leiste, bis der Stempel mit diesem Buchstaben unter dem Hammer liegt."],
	["s", "Der Hammer schlägt wie bisher von selbst. Die Lampe wird grün, kurz bevor er fällt."]]}

func aufbauen() -> void:
	dauer = 38.0; blick(Vector3(0.0, 0.98, 1.42), Vector3(0.0, 0.34, 0.0)); var wort: String = NAMEN[zufall.randi_range(0, NAMEN.size() - 1)]
	if not vorfuehrung: wort += " " + ["MEISTER", "KOLONIE", "WERKSTATT"][zufall.randi_range(0, 2)]
	if kurz < 0.9: wort = wort.substr(0, maxi(6, roundi(wort.length() * kurz))).strip_edges()
	teil("Hammergestell"); _kopf = teil("Hammerkopf"); _licht = kugel(0.035, Color("cf4a3e"), Vector3(0.47, 0.62, 0.12), null, 0.2)
	quader(Vector3(1.02, 0.30, 0.02), Color("4a3a33"), Vector3(0, 0.86, 0.16)); quader(Vector3(1.08, 0.35, 0.015), Color("d9a441"), Vector3(0, 0.86, 0.148))
	var zeilen: PackedStringArray = wort.split(" ")
	for z in zeilen.size():
		var w: String = zeilen[z]
		for i in w.length(): _zeichen.append(w[i]); _platz.append(schrift(w[i], 0.10, Color("8f7a5a"), Vector3((i - (w.length() - 1) * 0.5) * 0.092, 0.86 if zeilen.size() == 1 else 0.925 - 0.13 * z, 0.18)))
	anzahl = _zeichen.size()
	_leiste = Node3D.new(); add_child(_leiste); quader(Vector3(N * FELD + 0.08, 0.035, 0.17), Color("f2b632"), Vector3(0, 0.02, 0), _leiste, 0.4)
	for i in N:
		var s := Node3D.new(); s.position = Vector3(_fx(i), 0.06, 0); _leiste.add_child(s); quader(Vector3(0.135, 0.05, 0.135), Color("8b98a3"), Vector3.ZERO, s, 0.05); quader(Vector3(0.12, 0.012, 0.12), Color("fff6df"), Vector3(0, 0.030, 0), s, 0.2)
		var l: Label3D = schrift("", 0.12, Color("3b2a20"), Vector3(0, 0.039, 0), s); l.rotation.x = -PI * 0.5; var v: Label3D = schrift("", 0.10, Color("fff6df"), Vector3(0, -0.02, 0.10), s); _stempel.append([s, l, v])
	_funken = splitter(Color("ffd36b"), Vector3(0, 0.12, 0.05), 30, 0.015); _dampf = splitter(Color(0.97, 0.97, 0.95), Vector3(0.0, 1.22, 0.1), 12, 0.06); _dampf.gravity = Vector3(0, 0.7, 0)
	helfer(Vector3(-1.05, -0.50, -0.30), 0.8, "Shovel", 3310); _wort = "Den leuchtenden Buchstaben suchen"; _mischen()

func _fx(i: int) -> float: return (i - (N - 1) * 0.5) * FELD
func unter() -> int:
	for i in N:
		if absf(_fx(i) + _x) < 0.066 * leicht: return i
	return -1

func _mischen() -> void:
	tasten = [_zeichen[nr]]
	while tasten.size() < N:
		var c: String = ALPHABET[zufall.randi_range(0, ALPHABET.length() - 1)]
		if not c in tasten: tasten.append(c)
	for i in range(N - 1, 0, -1):
		var j: int = zufall.randi_range(0, i); var t = tasten[i]; tasten[i] = tasten[j]; tasten[j] = t
	for i in N: (_stempel[i][1] as Label3D).text = tasten[i]; (_stempel[i][2] as Label3D).text = tasten[i]

func schritt(dt: float) -> void:
	_x = lerpf(_x, -zeiger.x * N * FELD * 0.42, minf(1.0, dt * 9.0)); _leiste.position.x = _x; _fall = move_toward(_fall, 0.0, dt * 4.5)
	if _schluss >= 0.0: _leiste.visible = false; _kopf.position.y = 0.40; _pracht.rotation.y += dt * 2.4; _pracht.position.y = lerpf(_pracht.position.y, 0.30, minf(1.0, dt * 3.0)); abschluss(dt, 2.6); return
	bis -= dt; var nah: bool = bis < _runde * 0.30
	_kopf.position.y = minf(0.40 * minf(1.0, bis / (_runde * 0.18)), 0.40 * (1.0 - _fall)); farbe(_licht, Color("7ddc7a") if nah else Color("cf4a3e"), 1.6 if nah else 0.2)
	for i in _platz.size():
		var l: Label3D = _platz[i]; l.modulate = Color("ffe08a") if i == nr else (Color("f2b632") if i < nr else Color("8f7a5a")); l.scale = Vector3.ONE * (1.18 + 0.08 * sin(zeit * 9.0) if i == nr else 1.0)
	if bis <= 0.0: _praegen()

func _praegen() -> void:
	bis += _runde; _runde = maxf(1.35, _runde - 0.02); _fall = 1.0; _dampf.restart(); klang.emit("anvil", 0.6); var u: int = unter()
	if u < 0: _wort = "Zwischen zwei Stempeln"; return
	if tasten[u] != _zeichen[nr]: strafe(0.5); _wort = "Das ist ein %s, gesucht ist %s" % [tasten[u], _zeichen[nr]]; return
	_punkte += 1.0; platzen(_funken, Vector3(0, 0.12, 0.05)); klang.emit("anvil", 1.0 + 0.03 * nr); huepfer(_platz[nr], 1.5); _wort = "Sitzt!"; nr += 1
	if nr < anzahl: _mischen(); return
	_schluss = 0.0; _pracht = teil("Goldhammer"); _pracht.scale = Vector3.ONE * 1.4; _pracht.position = Vector3(0, 0.1, 0.25); klang.emit("anvil", 1.6); platzen(_funken, Vector3(0, 0.4, 0.2))
	_wort = "Der goldene Hammer kommt auf den Sockel!" if guete() >= 0.85 else "Der goldene Hammer ist fertig!"

func zug() -> Array:
	if nr >= anzahl: return [zeiger, false]
	return [Vector2(clampf(_fx(tasten.find(_zeichen[nr])) / (N * FELD * 0.42), -1, 1), 0), false]
