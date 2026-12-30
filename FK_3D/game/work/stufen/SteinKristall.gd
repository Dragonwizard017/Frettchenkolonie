extends Fassung
## Stein ab Stufe 3: Der Block ist offen, und in der Naht stecken Kristalle. Derselbe Ring wie bei den Keilen, nur zählt jetzt auch sanft. Außen darf es krachen, innen zählt eine sanfte Pfote. Der Ring zeigt, wie stark der nächste Schlag wird.

const N: int = 4
const BRAUCHT: Array = [0.92, 0.56, 0.20]       # so stark muss der Schlag sein: erste, zweite, dritte Schicht
const RUNDE: float = 1.45
var schicht: Array = [0, 0, 0, 0]
var heil: Array = [true, true, true, true]
var _rolle: float = 0.0
var _kappen: Array = [[], [], [], []]
var _kristalle: Array = []
var _soll: MeshInstance3D = null
var _ist: MeshInstance3D = null
var _hammer: Node3D = null
var _hieb: float = 0.0
var _staub: CPUParticles3D = null
var _glitzer: CPUParticles3D = null

func titel() -> String: return "Kristalle freilegen"
func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Kristall wählen. [E]: schlagen, wenn der goldene Ring genau auf dem weißen liegt"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 18.0, "s": [
	["m", "Nach links und rechts: Wähle einen Stein, in dem noch ein Kristall steckt."],
	["s", "Neu: Im Block stecken Kristalle. Der goldene Ring zeigt die Kraft, groß heißt stark, klein heißt sanft. Der weiße Ring zeigt, was der Stein braucht."],
	["e", "[E] drücken, wenn beide Ringe gleich groß sind. Je näher am Kristall, desto sanfter."]]}

func aufbauen() -> void:
	dauer = 36.0; anzahl = menge(N * 6, 3); _wort = "Außen kräftig, innen sanft"
	blick(Vector3(0.0, 1.22, 1.30), Vector3(0.0, 0.32, 0.0))
	for s in 2: var h: Node3D = teil("Blockhaelfte"); h.rotation.y = s * PI; h.scale = Vector3(1.75, 0.60, 1.05); h.position.z = 0.035 * (1 - 2 * s)
	quader(Vector3(1.50, 0.02, 0.10), Color("6a6258"), Vector3(0, 0.235, 0.0)); helfer(Vector3(-1.32, 0.0, -0.15), 1.0, "Dig", 9120)
	_neue()
	_soll = ring(0.10, 0.012, Color("fffdf2"), Vector3.ZERO); _ist = ring(0.10, 0.014, Color("ffc15e"), Vector3.ZERO)
	_hammer = teil("Faeustel"); _staub = splitter(Color("b8ad9d"), Vector3.ZERO, 26, 0.035); _glitzer = splitter(Color("aef0ff"), Vector3.ZERO, 24, 0.018)

## Vier neue Steine auf den Tisch
func _neue() -> void:
	for i in _kristalle.size(): wegwerfen(_kristalle[i], Vector3(_x(i) * 0.6, 0.3, -1.1), 0.35, 0.5)
	_kristalle = []; _kappen = [[], [], [], []]; schicht = [0, 0, 0, 0]; heil = [true, true, true, true]
	for i in N:
		var k: Node3D = teil("Kristall_%d" % ((i + nr) % 3)); k.position = Vector3(_x(i), 0.25, 0.0); k.rotation.y = i * 1.3; _kristalle.append(k)
		for s in 3:
			var f: Node3D = teil("Felskappe"); f.position = Vector3(_x(i), 0.25, 0.0); f.scale = Vector3.ONE * (1.0 - 0.16 * s); f.rotation.y = i + s * 1.9; f.visible = s == 0; _kappen[i].append(f)

func _x(i: int) -> float: return (i - (N - 1) * 0.5) * 0.37
func kraft() -> float: return 0.5 - 0.5 * cos(zeit * TAU / RUNDE)
func braucht(i: int) -> float: return float(BRAUCHT[mini(2, int(schicht[i]))])
static func _gross(k: float) -> float: return 0.75 + 1.05 * k

func schritt(dt: float) -> void:
	var w: int = feld(N); _pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 4.2); var s: float = sin(_hieb * PI)
	var offen: bool = int(schicht[w]) < 3
	var ort := Vector3(_x(w), 0.60 - 0.06 * minf(2.0, float(schicht[w])), 0.0)
	_soll.visible = offen and _schluss < 0.0; _ist.visible = _soll.visible; _soll.position = ort; _ist.position = ort + Vector3(0, 0.004, 0)
	_soll.scale = Vector3.ONE * _gross(braucht(w)); _ist.scale = Vector3.ONE * _gross(kraft())
	farbe(_ist, Color("7ddc7a") if absf(kraft() - braucht(w)) < 0.12 * leicht else Color("ffc15e"))
	_hammer.position = _hammer.position.lerp(Vector3(_x(w) + 0.03, 0.80 + 0.25 * kraft() - 0.38 * s, 0.02), minf(1.0, dt * 16.0)); _hammer.rotation = Vector3(0, -0.5, 0.45 - 0.45 * s)
	for i in N:
		if int(schicht[i]) >= 3: (_kristalle[i] as Node3D).rotation.y += dt * 0.9
	if abschluss(dt, 1.2): return
	if nr >= anzahl: _schluss = 0.0; _wort = "Was für ein Funkeln!"; klang.emit("anvil", 1.5); return
	if gedrueckt and _pause <= 0.0: _schlagen(w)

func _schlagen(i: int) -> void:
	_hieb = 1.0; _pause = 0.26
	if int(schicht[i]) >= 3: strafe(0.4); _wort = "Der ist schon frei, Vorsicht!"; klang.emit("pick", 1.6); return
	var d: float = kraft() - braucht(i); var tol: float = 0.13 * leicht
	if d < -tol - 0.05: strafe(0.12); _wort = "Zu sanft, da bröckelt nichts"; klang.emit("pick", 1.3); return
	var q: float = clampf(1.0 - (absf(d) - tol) / 0.20, 0.0, 1.0)
	platzen(_staub, Vector3(_x(i), 0.52, 0.05)); (_kappen[i][schicht[i]] as Node3D).visible = false; schicht[i] += 1; nr += 1
	if q < 0.35: heil[i] = false; (_kristalle[i] as Node3D).scale *= 0.86; _wort = "Zu fest, ein Splitter ist ab"; klang.emit("chop", 1.5)
	else: _punkte += q; _wort = "Genau richtig!"; klang.emit("pick", 0.8 + 0.25 * int(schicht[i]))
	if int(schicht[i]) < 3: (_kappen[i][schicht[i]] as Node3D).visible = true
	else:
		platzen(_glitzer, Vector3(_x(i), 0.50, 0.05)); huepfer(_kristalle[i], 1.3); klang.emit("anvil", 1.35 if heil[i] else 0.9); _wort = "Ein makelloser Kristall!" if heil[i] else "Frei, aber angeschlagen"
		if nr < anzahl and schicht.all(func(s): return int(s) >= 3): _neue(); _pause = 0.5

func zug() -> Array:
	for i in N:
		if int(schicht[i]) < 3: return [Vector2(feld_x(i, N), 0), feld(N) == i and _pause <= -0.15 and absf(kraft() - braucht(i)) < 0.06]
	return [zeiger, false]
