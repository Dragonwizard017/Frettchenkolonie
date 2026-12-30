extends Fassung
## Eintopf ab Stufe 3: Würzen nach Wunsch. Über den Dosen steht, wie viele Prisen von jedem Gewürz hinein sollen. Genau so viele, nicht mehr!

const S: int = 4
const FARBEN: Array = ["f7f0dc", "c0392b", "4f8a3f", "e0a92e"]
const NAMEN: Array = ["Salz", "Paprika", "Kräuter", "Curry"]
var rest: Array = [0, 0, 0, 0]
var runde: int = 0
var runden: int = 7
var frist: float = 1.0
var _voll: float = 1.0
var _dosen: Array = []
var _zahlen: Array = []
var _uhr: MeshInstance3D = null
var _suppe: MeshInstance3D = null
var _prise: CPUParticles3D = null
var _schuett: Array = [0.0, 0.0, 0.0, 0.0]
var _fehler: int = 0

func _init() -> void: blickpunkt = Vector3(0.0, 0.16, 0.24)

func titel() -> String: return "Würzen nach Wunsch"
func felder() -> Vector2i: return Vector2i(S, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Gewürz wählen. [E]: eine Prise. So viele, wie über der Dose steht"
func meldung() -> String: return "%s   Topf %d von %d" % [_wort, mini(runde + 1, runden), runden]
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 13.0, "v": 9.0, "s": [
	["s", "Über den Dosen steht, wie viele Prisen der Eintopf noch braucht."],
	["m", "Nach links und rechts: Wähle eine Dose mit einer Zahl."],
	["e", "[E] drücken: eine Prise hinein. Bei Null ist es genug, sonst wird es scharf!"]]}

func aufbauen() -> void:
	dauer = 34.0; runden = menge(7, 2); anzahl = runden; var holz := Color("b07b4a"); quader(Vector3(1.55, 0.05, 0.44), holz, Vector3(0, -0.10, 0.76))
	for x in [-0.70, 0.70]: quader(Vector3(0.09, 0.93, 0.26), holz, Vector3(x, -0.58, 0.80))
	_suppe = walze(0.45, 0.01, Color("d98236"), Vector3(0, 0.005, 0)); teil("Loeffel").position = Vector3(-0.2, 0, -0.1)
	for i in S:
		var d := Node3D.new(); add_child(d); walze(0.062, 0.13, Color(FARBEN[i]), Vector3(0, 0.065, 0), d); walze(0.066, 0.035, Color("d9b25a"), Vector3(0, 0.145, 0), d, 0.0, 0.045); quader(Vector3(0.07, 0.05, 0.005), Color("f7ebcb"), Vector3(0, 0.065, 0.062), d); _dosen.append(d); d.position = _platz(i)
		_zahlen.append(schrift("", 0.20, Color("fff3d6"), _platz(i) + Vector3(0, 0.27, 0.02)))
		(_zahlen[i] as Label3D).billboard = BaseMaterial3D.BILLBOARD_ENABLED; (_zahlen[i] as Label3D).no_depth_test = true; (_zahlen[i] as Label3D).outline_size = 26; (_zahlen[i] as Label3D).outline_modulate = Color("3a2417")
	quader(Vector3(0.96, 0.02, 0.05), Color("5a3a26"), Vector3(0, -0.06, 0.60)); _uhr = quader(Vector3(0.92, 0.022, 0.036), Color("7ddc7a"), Vector3(0, -0.052, 0.60), null, 0.6)
	_prise = splitter(Color.WHITE, Vector3.ZERO, 16, 0.014); _rezept()

func _platz(i: int) -> Vector3: return Vector3((i - 1.5) * 0.34, -0.07, 0.78)

func _rezept() -> void:
	rest = [0, 0, 0, 0]; _fehler = 0; var arten: int = 2 if runde < 3 else 3
	while rest.filter(func(q): return q > 0).size() < arten: rest[zufall.randi_range(0, 3)] = zufall.randi_range(1, 3)
	_voll = (1.6 + 0.62 * float(rest.reduce(func(a, b): return a + b, 0))) * leicht; frist = _voll; _wort = "Der nächste Topf"

func schritt(dt: float) -> void:
	_pause -= dt; var w: int = feld(S)
	for i in S:
		_schuett[i] = move_toward(_schuett[i], 0.0, dt * 6.0); var d: Node3D = _dosen[i]; var hoch: float = 0.05 if i == w else 0.0
		d.position = d.position.lerp(_platz(i) + Vector3(0, hoch, 0) + Vector3(-_platz(i).x * 0.3, 0.26, -0.42) * sin(float(_schuett[i]) * PI), minf(1.0, dt * 20.0)); d.rotation.x = -2.0 * sin(float(_schuett[i]) * PI)
		var z: Label3D = _zahlen[i]; z.text = str(rest[i]) if int(rest[i]) > 0 else ""; z.modulate = Color("ffd76a") if i == w else Color("fff3d6")
	if _pause > 0.0 and rest.max() == 0: return
	if rest.max() == 0:
		if runde >= runden: fertig = true; return
		_rezept()
	frist -= dt; _uhr.scale.x = maxf(0.01, frist / _voll); farbe(_uhr, Color("7ddc7a") if frist > _voll * 0.35 else Color("ff8a4a"))
	if frist <= 0.0: rest = [0, 0, 0, 0]; _ende(0.0, "Zu langsam, der Topf ist schon weg"); return
	if gedrueckt and _pause <= 0.0: _wuerzen(w)

func _wuerzen(w: int) -> void:
	_pause = 0.10; _schuett[w] = 1.0; farbe_prise(w); klang.emit("rustle", 1.7)
	if int(rest[w]) <= 0: _fehler += 1; _wort = "Zu viel %s!" % NAMEN[w]; klang.emit("bubble", 0.6); return
	rest[w] = int(rest[w]) - 1; _wort = NAMEN[w]
	if rest.max() == 0: _ende(clampf(1.0 - 0.4 * _fehler, 0.0, 1.0), "Köstlich!" if _fehler == 0 else "Etwas scharf ...")

func farbe_prise(w: int) -> void: ((_prise.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color(FARBEN[w]); platzen(_prise, Vector3(_platz(w).x * 0.6, 0.28, 0.30))

func _ende(q: float, wort: String) -> void:
	_punkte += q; runde += 1; nr = runde; _wort = wort; _pause = 0.45; klang.emit("splash" if q > 0.5 else "rustle", 1.3)

func zug() -> Array:
	for i in S:
		if int(rest[i]) > 0: return [Vector2(feld_x(i, S), 0), feld(S) == i and _pause <= 0.0 and fmod(zeit, 0.26) < 0.05]
	return [zeiger, false]
