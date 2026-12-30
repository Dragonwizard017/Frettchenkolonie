extends Fassung
## Wissen ab Stufe 3: Der Schneekristall. Links wächst ein Muster, rechts fehlt es noch. Leg es so, dass beide Hälften spiegelgleich sind.

const W: int = 3
const H: int = 4
const A: float = 0.135
var links: Dictionary = {}
var rechts: Dictionary = {}
var wahl: Vector2i = Vector2i(0, 1)
var _steine: Dictionary = {}
var _felder: Dictionary = {}
var _marke: MeshInstance3D = null
var _glanz: CPUParticles3D = null
var _fertig: bool = false

func _init() -> void: blickpunkt = Vector3(0.0, 0.40, 0.0)

func felder() -> Vector2i: return Vector2i(W, H)
func titel() -> String: return "Der Schneekristall"
func hilfe() -> String: return "Maus oder Pfeiltasten: Feld rechts wählen, [E]: Eis legen oder wegnehmen. Rechts muss das Spiegelbild von links entstehen"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Links liegt ein halber Kristall. Rechts fehlt sein Spiegelbild."],
	["m", "Ein Feld auf der rechten Seite wählen."],
	["e", "[E] legt ein Stück Eis hin. Noch einmal [E] nimmt es wieder weg."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(5, 2); _wort = "Wie im Spiegel"; blick(Vector3(0.0, 0.70, 1.28), Vector3(0.0, 0.42, 0.0))
	quader(Vector3(1.08, 0.70, 0.03), Color("8a5a38"), Vector3(0, 0.43, -0.03)); quader(Vector3(1.02, 0.64, 0.03), Color("2c4660"), Vector3(0, 0.43, -0.02)); quader(Vector3(0.012, 0.62, 0.02), Color("ffd76a"), Vector3(0, 0.43, 0.0), null, 0.5)
	for x in W:
		for y in H: _felder[Vector2i(x, y)] = quader(Vector3(A - 0.012, A - 0.012, 0.008), Color("3b5a78"), _ort(Vector2i(x, y), true)); quader(Vector3(A - 0.012, A - 0.012, 0.008), Color("3b5a78"), _ort(Vector2i(x, y), false))
	_marke = ring(0.085, 0.010, Color("ffc15e"), Vector3.ZERO); _marke.rotation.x = PI * 0.5; _glanz = splitter(Color("e8f8ff"), Vector3(0, 0.45, 0.1), 40, 0.022); _neu()

static func _ort(p: Vector2i, r: bool) -> Vector3: return Vector3((0.10 + p.x * (A + 0.015)) * (1.0 if r else -1.0), 0.43 + (1.5 - p.y) * (A + 0.012), 0.0)

func _neu() -> void:
	for k in _steine: (_steine[k] as Node).queue_free()
	_steine = {}; links = {}; rechts = {}; _fertig = false; var viele: int = 4 + mini(nr / 2, 2)
	while links.size() < viele: links[Vector2i(zufall.randi_range(0, W - 1), zufall.randi_range(0, H - 1))] = true
	for p in links: _stein(p, false)

func _stein(p: Vector2i, r: bool) -> void: var n: Node3D = teil("Eisstein"); n.position = _ort(p, r) + Vector3(0, 0, 0.02); aufploppen(n, 0.15); _steine[[p, r]] = n

func schritt(dt: float) -> void:
	_pause -= dt; wahl = Vector2i(feld(W), clampi(roundi((1.0 - zeiger.y) * 0.5 * (H - 1)), 0, H - 1)); _marke.position = _ort(wahl, true) + Vector3(0, 0, 0.05)
	if abschluss(dt, 0.9): return
	if _fertig:
		if _pause <= 0.0: _neu()
		return
	if gedrueckt and _pause <= 0.0:
		_pause = 0.12
		if rechts.has(wahl): rechts.erase(wahl); (_steine[[wahl, true]] as Node).queue_free(); _steine.erase([wahl, true]); klang.emit("rustle", 1.4)
		else: rechts[wahl] = true; _stein(wahl, true); klang.emit("pick", 1.8)
		if rechts.size() == links.size() and rechts.has_all(links.keys()): nr += 1; _punkte += 1.0; _fertig = true; _pause = 0.6; _wort = "Spiegelgleich!"; klang.emit("anvil", 1.4 + 0.1 * nr); platzen(_glanz, _glanz.position)
		else: _wort = "Wie im Spiegel"
		if nr >= anzahl: _schluss = 0.0; _wort = "Fünf perfekte Kristalle!"

func zug() -> Array:
	if _fertig: return [zeiger, false]
	for p in links:
		if not rechts.has(p): return [Vector2(feld_x(p.x, W), -feld_x(p.y, H)), wahl == p and _pause <= 0.0]
	for p in rechts:
		if not links.has(p): return [Vector2(feld_x(p.x, W), -feld_x(p.y, H)), wahl == p and _pause <= 0.0]
	return [zeiger, false]
