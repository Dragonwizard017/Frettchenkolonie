extends Fassung
## Stahl ab Stufe 5: Der heiße Draht. Den Ring über den gebogenen Stahldraht führen, ohne ihn zu berühren. Sonst sprühen die Funken.

const R: float = 0.082
const X: float = 0.86
const MY: float = 0.80
const TEMPO: float = 0.50
const Z: float = 0.36
var bogen: Array = []                            # [Höhe, Frequenz, Phase]
var ort: Vector2 = Vector2(-X, 0.0)
var _beruehrt: int = 0
var _stock: float = 0.0
var _draht: MeshInstance3D = null
var _ring: MeshInstance3D = null
var _griff: Node3D = null
var _spritzer: CPUParticles3D = null
var _heiss: MeshInstance3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.78, Z)

func titel() -> String: return "Der heiße Draht"
func hilfe() -> String: return "Maus oder Pfeiltasten: Ring führen. Von links nach rechts über den Draht, ohne ihn zu berühren"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 14.0, "s": [
	["s", "Der neue Stahldraht glüht noch. Der Ring prüft, ob er sauber gebogen ist."],
	["m", "Führ den Ring von links nach rechts, immer der Biegung nach."],
	["s", "Berührt er den Draht, sprühen Funken und er stockt kurz."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(4, 1); _wort = "Ganz ruhig"; tasten_tempo = 0.55; blick(Vector3(0.0, 1.02, 2.25), Vector3(0.0, 0.76, Z))
	quader(Vector3(2.08, 0.92, 0.04), Color("6b4a35"), Vector3(0, MY, Z - 0.16)); quader(Vector3(2.0, 0.84, 0.04), Color("2b3138"), Vector3(0, MY, Z - 0.15))
	for q in [-1.0, 1.0]: quader(Vector3(0.10, 0.44, 0.16), Color("6b4a35"), Vector3(q * 0.80, 0.20, Z - 0.12))
	_ring = ring(R, 0.014, Color("ffcf4d"), Vector3.ZERO); _griff = Node3D.new(); add_child(_griff); walze(0.016, 0.20, Color("a03c30"), Vector3(0, -0.18, 0), _griff); _spritzer = splitter(Color("ffd070"), Vector3.ZERO, 30, 0.016); _heiss = kugel(0.03, Color("ff8a2c"), Vector3.ZERO, null, 1.0); _neu()

func hoehe(x: float) -> float:
	var y: float = 0.0
	for b in bogen: y += float(b[0]) * sin(x * float(b[1]) + float(b[2]))
	return y * smoothstep(0.0, 0.18, X - absf(x))

func _neu() -> void:
	bogen = [[0.13 + 0.02 * nr, zufall.randf_range(2.6, 3.8), zufall.randf() * TAU], [0.05 + 0.012 * nr, zufall.randf_range(6.0, 8.0), zufall.randf() * TAU]]
	if _draht != null: _draht.queue_free()
	var p := PackedVector3Array()
	for i in 73: var x: float = -X - 0.06 + i * (X * 2 + 0.12) / 72.0; p.append(Vector3(x, MY + hoehe(x), Z))
	_draht = schlauch(p, 0.013, Color("e8743a"), null, 0.55); ort = Vector2(-X, hoehe(-X)); _beruehrt = 0; _pause = 0.35; _heiss.position = Vector3(X + 0.05, MY, Z)

func schritt(dt: float) -> void:
	_pause -= dt; _stock = maxf(0.0, _stock - dt); var w: float = atan2(hoehe(ort.x + 0.02) - hoehe(ort.x - 0.02), 0.04)
	_ring.position = Vector3(ort.x, MY + ort.y, Z); _ring.basis = Basis(Vector3.BACK, w) * Basis(Vector3.UP, 0.65) * Basis(Vector3.BACK, PI * 0.5); _griff.position = _ring.position; _griff.rotation.z = w * 0.4
	farbe(_ring, Color("ff5a40") if _stock > 0.0 else Color("ffcf4d"))
	if abschluss(dt, 0.8): return
	if _pause > 0.0 or _stock > 0.0: return
	if ort.x >= X - 0.02:
		nr += 1; var q: float = clampf(1.0 - 0.16 * _beruehrt, 0.15, 1.0); _punkte += q; _wort = "Ohne einen Funken!" if _beruehrt == 0 else "Geschafft"; klang.emit("anvil", 1.3 + 0.1 * nr)
		if nr >= anzahl: _schluss = 0.0; _wort = "Bester Stahl!"
		else: _neu()
		return
	var hin := Vector2(zeiger.x * X, zeiger.y * 0.36); ort += (hin - ort).limit_length(TEMPO * dt); ort.x = clampf(ort.x, -X, X)
	var ab: float = absf(ort.y - hoehe(ort.x)) * cos(w)
	if ab > (R - 0.022) * leicht: _beruehrt += 1; _stock = 0.45; _wort = "Zisch! Berührt"; klang.emit("hammer", 1.8); platzen(_spritzer, Vector3(ort.x, MY + hoehe(ort.x), Z + 0.02)); ort.y = hoehe(ort.x)

func zug() -> Array: var x: float = minf(X, ort.x + 0.035); return [Vector2(x / X, hoehe(x) / 0.36), false]
