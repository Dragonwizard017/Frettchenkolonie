extends Fassung
## Werkzeuge ab Stufe 3: Weiter im Wechsel mit dem Helfer, jetzt nach Vorlage. Nach jedem deiner Schläge schlägt er auch einmal. Das Eisen ist überall gleich dick. Schlag es nur dort flach, wo es die Zeichnung verlangt.

const N: int = 5
const STUFE: float = 0.034
const DICK: int = 4
const HEISS: float = 8.5                        # so lange bleibt ein Stück warm
const VORLAGEN: Array = [["Axt", [1, 2, 4, 3, 2]], ["Schaufel", [1, 1, 3, 3, 4]], ["Hammer", [4, 4, 2, 2, 2]], ["Hacke", [1, 3, 4, 2, 3]], ["Zange", [2, 1, 4, 1, 2]], ["Meißel", [1, 2, 3, 4, 4]]]
var hoch: Array = []
var ziel: Array = []
var hitze: float = 1.0
var verdorben: int = 0
var _vorlage: int = -1
var _teile: Array = []
var _soll: Array = []
var _hammer: Node3D = null
var _hieb: float = 0.0
var _hammer2: Node3D = null
var _hieb2: float = 0.0
var _bald: float = -1.0                         # so lange noch, bis der Helfer schlägt
var _wo2: int = 4
var _funken: CPUParticles3D = null
var _marke: MeshInstance3D = null
var _tafel: Label3D = null
var _bild: Array = []

func titel() -> String: return "Nach Vorlage schmieden"
func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Stelle wählen. [E]: eine Stufe flacher schlagen, bis alles zur hellen Linie passt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 5, "t": 18.0, "v": 9.0, "s": [
	["s", "Neu: Ihr schmiedet nach einer Zeichnung. Die hellen Striche zeigen, wie dick jede Stelle am Ende sein soll."],
	["m", "Nach links und rechts: Wähle eine Stelle, die noch zu dick ist."],
	["e", "[E] drücken: Sie wird eine Stufe flacher. Dann schlägt dein Helfer an einer anderen Stelle. Zu flach ist verdorben, also schau hin."]]}

func aufbauen() -> void:
	dauer = 36.0; anzahl = menge(8, 3); blick(Vector3(0.0, 0.66, 1.22), Vector3(0.0, 0.16, 0.0))
	for i in N:
		_teile.append(quader(Vector3(0.142, 1.0, 0.14), Color("ff9a2c"), Vector3(_x(i), 0, 0), null, 0.6))
		_soll.append(quader(Vector3(0.150, 0.008, 0.012), Color("eafcff"), Vector3(_x(i), 0, 0.078), null, 1.6))
		_bild.append(quader(Vector3(0.09, 1.0, 0.012), Color("fff6df"), Vector3(-0.72 + 0.095 * i, 0.5, -0.22), null, 0.25))
	quader(Vector3(0.62, 0.50, 0.03), Color("3d6186"), Vector3(-0.53, 0.52, -0.25)); quader(Vector3(0.68, 0.56, 0.02), Color("b07b4a"), Vector3(-0.53, 0.52, -0.265)); _tafel = schrift("", 0.075, Color("fff6df"), Vector3(-0.53, 0.70, -0.21))
	helfer(Vector3(0.80, -0.50, -0.42), -0.95, "Forge", 3310); _hammer2 = teil("Faeustel"); _hammer2.position = Vector3(0.4, 0.6, -0.1)
	_hammer = teil("Faeustel"); _funken = splitter(Color("ffc24a"), Vector3.ZERO, 26, 0.014); _marke = ring(0.08, 0.010, Color("ffc15e"), Vector3.ZERO)
	_neues()

func _x(i: int) -> float: return (i - 2) * 0.145

func _neues() -> void:
	_vorlage = (_vorlage + zufall.randi_range(1, VORLAGEN.size() - 1)) % VORLAGEN.size() if _vorlage >= 0 else zufall.randi_range(0, VORLAGEN.size() - 1)
	ziel = VORLAGEN[_vorlage][1]; hoch = [DICK, DICK, DICK, DICK, DICK]; hitze = 1.0; _bald = -1.0; verdorben = 0; _pause = 0.45; _tafel.text = VORLAGEN[_vorlage][0]; _wort = "Wird: %s" % VORLAGEN[_vorlage][0]
	for i in N:
		_soll[i].position.y = 0.002 + int(ziel[i]) * STUFE; _bild[i].scale.y = int(ziel[i]) * 0.055; _bild[i].position.y = 0.34 + int(ziel[i]) * 0.0275

func schritt(dt: float) -> void:
	_pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 5.0); var w: int = feld(N); var s: float = sin(_hieb * PI)
	_hieb2 = move_toward(_hieb2, 0.0, dt * 5.0); var s2: float = sin(_hieb2 * PI)
	_hammer2.position = _hammer2.position.lerp(Vector3(_x(_wo2) - 0.01, 0.50 + int(hoch[_wo2]) * STUFE - 0.37 * s2, -0.10), minf(1.0, dt * 20.0)); _hammer2.rotation = Vector3(0, 2.7, 0.5 - 0.5 * s2)
	if _bald > 0.0:
		_bald -= dt
		if _bald <= 0.0 and nr < anzahl: _helfer_schlaegt()
	var oben: float = int(hoch[w]) * STUFE
	_hammer.position = _hammer.position.lerp(Vector3(_x(w) + 0.01, 0.44 + oben - 0.33 * s, 0), minf(1.0, dt * 20.0)); _hammer.rotation = Vector3(0, -0.55, 0.5 - 0.5 * s)
	_marke.position = Vector3(_x(w), oben + 0.008, 0)
	hitze -= dt / (HEISS * leicht)
	var c: Color = Color("8a3a2a").lerp(Color("ffb347"), clampf(hitze * 1.3, 0.0, 1.0))
	for i in N:
		var h: float = maxf(0.4, float(hoch[i])) * STUFE; var t: MeshInstance3D = _teile[i]; t.scale.y = lerpf(t.scale.y, h, minf(1.0, dt * 22.0)); t.position.y = t.scale.y * 0.5 + 0.002
		farbe(t, c, 0.1 + 0.9 * maxf(0.0, hitze))
	if nr >= anzahl:
		if _pause <= 0.0: fertig = true
		return
	if hitze <= 0.0: _wort = "Zu kalt geworden"; _fertig(); return
	if gedrueckt and _pause <= 0.0: _schlagen(w)

func _schlagen(i: int) -> void:
	_hieb = 1.0; _pause = 0.22; platzen(_funken, Vector3(_x(i), 0.09, 0)); hoch[i] -= 1
	if int(hoch[i]) < int(ziel[i]):
		verdorben += 1; klang.emit("anvil", 0.55); _wort = "Zu flach!"
		if verdorben >= 2 or int(hoch[i]) <= 0: _wort = "Verdorben, das nächste Stück"; _fertig()
		return
	_bald = 0.26; klang.emit("anvil", 0.85 + 0.12 * int(hoch[i])); _wort = "Passt genau" if int(hoch[i]) == int(ziel[i]) else "Noch etwas flacher"
	_pruefen()

## Der Helfer nimmt immer die Stelle, die am dicksten übersteht, aber nie deine
func _helfer_schlaegt() -> void:
	var b: int = -1
	for k in N:
		if k != feld(N) and int(hoch[k]) > int(ziel[k]) and (b < 0 or int(hoch[k]) - int(ziel[k]) > int(hoch[b]) - int(ziel[b])): b = k
	if b < 0: return
	_wo2 = b; _hieb2 = 1.0; hoch[b] -= 1; platzen(_funken, Vector3(_x(b), 0.09, 0)); klang.emit("anvil", 0.72); _pruefen()

func _pruefen() -> void:
	for k in N:
		if int(hoch[k]) > int(ziel[k]): return
	_wort = "%s fertig!" % VORLAGEN[_vorlage][0]; _fertig()

func _fertig() -> void:
	var da: float = 0.0
	for k in N: da += 1.0 if int(hoch[k]) == int(ziel[k]) else 0.0
	_punkte += maxf(0.0, (da / N if da == N else da / N * 0.4) - 0.3 * verdorben); nr += 1
	if da == N:
		klang.emit("anvil", 1.5); var n: Node3D = teil(["Axt", "Schaufel", "Faeustel", "Hacke", "Faeustel", "Axt"][_vorlage]); n.scale = Vector3.ONE * 0.7; n.position = Vector3(0, 0.15, 0)
		werfen(n, Vector3(0.62, 0.02 + 0.05 * nr, -0.12), 0.3, 0.5); bewegung().tween_property(n, "rotation:z", 1.5, 0.5)
	if nr < anzahl: _neues()
	else: _pause = 0.8

func zug() -> Array:
	for i in N:
		if nr < anzahl and int(hoch[i]) > int(ziel[i]): return [Vector2(feld_x(i, N), 0), feld(N) == i and _pause <= -0.12 and _bald <= 0.0]
	return [zeiger, false]
