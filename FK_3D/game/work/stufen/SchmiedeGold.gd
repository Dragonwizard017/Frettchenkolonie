extends Fassung
## Werkzeuge auf Stufe 5: Der goldene Hammer. Buchstabe für Buchstabe wird ein Name eingeschlagen, solange das Gold weich ist.

const N: int = 5
const NAMEN: Array = ["GOLDPFOTE", "FLINKNASE", "EISENBART", "FEUERFELL", "HAMMERHERZ", "FUNKENTANZ"]
const ALPHABET: String = "ABCDEFGHIKLMNOPRSTUWZ"
const WEICH: float = 1.9
var wort: String = ""
var tasten: Array = []
var weich: float = 1.0
var richtig: int = 0
var _stempel: Array = []
var _zeichen: Array = []
var _platz: Array = []
var _hammer: Node3D = null
var _hieb: float = 0.0
var _funken: CPUParticles3D = null
var _platte: MeshInstance3D = null
var _pracht: Node3D = null
var _dt_seit: float = 0.0

func titel() -> String: return "Der goldene Hammer"
func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: nächsten Buchstaben wählen. [E]: einschlagen, solange das Gold hell leuchtet"
func meldung() -> String: return _wort
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 16.0, "v": 9.0, "s": [
	["s", "Oben steht der Name. Der nächste Buchstabe leuchtet."],
	["m", "Nach links und rechts: Such unten den Stempel mit diesem Buchstaben."],
	["e", "[E] drücken: Er wird ins Gold geschlagen. Sei flink, das Gold wird langsam hart."]]}

func aufbauen() -> void:
	dauer = 38.0; blick(Vector3(0.0, 0.86, 1.22), Vector3(0.0, 0.20, 0.0)); wort = NAMEN[zufall.randi_range(0, NAMEN.size() - 1)]
	if not vorfuehrung: wort += " " + ["MEISTER", "KOLONIE", "WERKSTATT"][zufall.randi_range(0, 2)]
	if kurz < 0.9: wort = wort.substr(0, maxi(6, roundi(wort.length() * kurz))).strip_edges()
	_platte = quader(Vector3(0.86, 0.05, 0.16), Color("f2b632"), Vector3(0, 0.027, -0.06), null, 0.4); quader(Vector3(1.0, 0.30, 0.02), Color("4a3a33"), Vector3(0, 0.60, -0.42)); quader(Vector3(1.05, 0.35, 0.015), Color("d9a441"), Vector3(0, 0.60, -0.435))
	var zeilen: PackedStringArray = wort.split(" ")
	for z in zeilen.size():
		var w: String = zeilen[z]
		for i in w.length():
			_zeichen.append(w[i]); var y: float = 0.60 if zeilen.size() == 1 else 0.665 - 0.13 * z
			_platz.append([schrift(w[i], 0.10, Color("8f7a5a"), Vector3((i - (w.length() - 1) * 0.5) * 0.092, y, -0.40)), Vector3((i - (w.length() - 1) * 0.5) * 0.088, 0.054, -0.095 + (0.075 * z if zeilen.size() > 1 else 0.035))])
	anzahl = _zeichen.size()
	for i in N:
		var s := Node3D.new(); s.position = Vector3(_x(i), 0.035, 0.20); add_child(s); quader(Vector3(0.115, 0.07, 0.115), Color("8b98a3"), Vector3.ZERO, s, 0.05); quader(Vector3(0.10, 0.012, 0.10), Color("fff6df"), Vector3(0, 0.040, 0), s, 0.2)
		var l: Label3D = schrift("", 0.10, Color("3b2a20"), Vector3(0, 0.049, 0), s); l.rotation.x = -PI * 0.5; _stempel.append([s, l])
	_hammer = teil("Goldhammer"); _hammer.scale = Vector3.ONE * 0.9; _funken = splitter(Color("ffd36b"), Vector3.ZERO, 26, 0.014); _wort = "Den leuchtenden Buchstaben suchen"
	_mischen()

func _x(i: int) -> float: return (i - 2) * 0.165

func _mischen() -> void:
	tasten = [_zeichen[nr]]
	while tasten.size() < N:
		var c: String = ALPHABET[zufall.randi_range(0, ALPHABET.length() - 1)]
		if not c in tasten: tasten.append(c)
	for i in range(N - 1, 0, -1):
		var j: int = zufall.randi_range(0, i); var t = tasten[i]; tasten[i] = tasten[j]; tasten[j] = t
	for i in N: (_stempel[i][1] as Label3D).text = tasten[i]
	weich = 1.0; _dt_seit = 0.0

func schritt(dt: float) -> void:
	_pause -= dt; _dt_seit += dt; _hieb = move_toward(_hieb, 0.0, dt * 5.0); var w: int = feld(N); var s: float = sin(_hieb * PI)
	for i in N: (_stempel[i][0] as Node3D).position.y = lerpf((_stempel[i][0] as Node3D).position.y, 0.075 if i == w and _schluss < 0.0 else 0.035, minf(1.0, dt * 16.0))
	_hammer.position = _hammer.position.lerp(Vector3(_x(w) + 0.02, 0.50 - 0.30 * s, 0.20), minf(1.0, dt * 20.0)); _hammer.rotation = Vector3(0, -0.55, 0.5 - 0.5 * s)
	if _schluss >= 0.0: _hammer.visible = false; _pracht.rotation.y += dt * 2.4; _pracht.position.y = lerpf(_pracht.position.y, 0.38, minf(1.0, dt * 3.0)); abschluss(dt, 2.6); return
	weich = maxf(0.0, weich - dt / (WEICH * leicht)); farbe(_platte, Color("c98f1e").lerp(Color("ffe48a"), weich), 0.15 + 0.8 * weich)
	for i in _platz.size():
		var l: Label3D = _platz[i][0]; l.modulate = Color("ffe08a") if i == nr else (Color("f2b632") if i < nr else Color("8f7a5a")); l.scale = Vector3.ONE * (1.18 + 0.08 * sin(zeit * 9.0) if i == nr else 1.0)
	if gedrueckt and _pause <= 0.0: _schlagen(w)

func _schlagen(i: int) -> void:
	_hieb = 1.0; _pause = 0.24
	if tasten[i] != _zeichen[nr]: strafe(0.5); _wort = "Das ist ein %s, gesucht ist %s" % [tasten[i], _zeichen[nr]]; klang.emit("anvil", 0.55); return
	_punkte += lerpf(0.45, 1.0, smoothstep(0.0, 0.35, weich)); klang.emit("anvil", 1.0 + 0.03 * nr); platzen(_funken, (_platz[nr][1] as Vector3) + Vector3(0, 0.03, 0))
	var l: Label3D = schrift(_zeichen[nr], 0.075, Color("6b3f12"), _platz[nr][1]); l.rotation.x = -PI * 0.5; huepfer(l, 1.6); _wort = "Sitzt!"; nr += 1
	if nr < anzahl: _mischen(); return
	_schluss = 0.0; _pracht = teil("Goldhammer"); _pracht.scale = Vector3.ONE * 1.5; _pracht.position = Vector3(0, 0.1, 0.05); klang.emit("anvil", 1.6); _funken.amount = 60; platzen(_funken, Vector3(0, 0.4, 0))
	_wort = "Der goldene Hammer kommt auf den Sockel!" if guete() >= 0.85 else "Der goldene Hammer ist fertig!"

func zug() -> Array:
	if nr >= anzahl: return [zeiger, false]
	var i: int = tasten.find(_zeichen[nr]); return [Vector2(feld_x(i, N), 0), feld(N) == i and _dt_seit > 0.40 and _pause <= 0.0]
