extends Fassung
## Taverne ab Stufe 5: Discoboden. Die Kugel an der Decke zeigt eine Farbe. Schnell auf eine Platte dieser Farbe hüpfen, bevor die anderen ausgehen!

const N: int = 3
const A: float = 0.42
const FARBEN: Array = [Color("e0574a"), Color("f0b93c"), Color("58b26a"), Color("4c8fd0")]
const NAMEN: Array = ["Rot", "Gelb", "Grün", "Blau"]
var bunt: Array = []
var ziel: int = 0
var wahl: Vector2i = Vector2i(1, 1)
var _rest: float = 2.6
var _dunkel: float = -1.0
var _platten: Array = []
var _kugel: Node3D = null
var _schein: MeshInstance3D = null
var _tanz: Node3D = null
var _uhr: MeshInstance3D = null
var _musik: AudioStreamPlayer = null
var _konfetti: CPUParticles3D = null
var _hopp: float = 0.0
var _alt: Vector2i = Vector2i(1, 1)

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.45, 0.0); feld_kamera = Vector3(0.0, 1.5, 2.2)

func felder() -> Vector2i: return Vector2i(N, N)
func titel() -> String: return "Der Discoboden"
func hilfe() -> String: return "Maus oder Pfeiltasten: auf eine Platte hüpfen, die so leuchtet wie der Ring unter der Discokugel"
func anleitung() -> Dictionary: return {"x": true, "y": true, "e": false, "t": 11.0, "s": [
	["s", "Der Ring unter der Discokugel zeigt eine Farbe."],
	["m", "Hüpf auf eine Platte in dieser Farbe."],
	["s", "Ist die Zeit um, gehen alle anderen aus."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(13, 4); blick(Vector3(0.0, 1.72, 1.95), Vector3(0.0, 0.42, -0.05)); zeiger = Vector2.ZERO
	quader(Vector3(N * A + 0.10, 0.05, N * A + 0.10), Color("332b3a"), Vector3(0, 0.02, 0))
	for i in N * N: bunt.append(0); _platten.append(quader(Vector3(A - 0.03, 0.03, A - 0.03), Color.WHITE, _ort(Vector2i(i % N, i / N)) + Vector3(0, 0.05, 0), null, 0.35))
	_kugel = teil("Discokugel"); _kugel.position = Vector3(-0.98, 1.28, -0.30); walze(0.008, 0.6, Color("4a3a33"), Vector3(-0.98, 1.70, -0.30)); _schein = ring(0.23, 0.045, Color.WHITE, Vector3(-0.98, 1.00, -0.30)); _schein.rotation.x = PI * 0.4
	_tanz = helfer(Vector3(0, 0.07, 0), 0.0, "Dance", 4711); _tanz.scale *= 0.85; _uhr = quader(Vector3(1.0, 0.03, 0.02), Color("ffd76a"), Vector3(0, 0.05, 0.72), null, 0.6); _konfetti = splitter(Color("ffd76a"), Vector3.ZERO, 16, 0.024)
	_musik = AudioStreamPlayer.new(); _musik.stream = load("res://assets/sfx/tanz_polka.wav") as AudioStream; add_child(_musik); _musik.volume_db = linear_to_db(maxf(0.0001, 0.7 * SoundSys.master_vol * maxf(SoundSys.sfx_vol, SoundSys.music_vol))); _musik.pitch_scale = 1.12; _musik.play(); _neu()

func ausklingen() -> void: _musik.stop()
static func _ort(p: Vector2i) -> Vector3: return Vector3((p.x - 1) * A, 0.0, (p.y - 1) * A)
func frist() -> float: return lerpf(2.5, 1.65, float(nr) / anzahl) * leicht

func _neu() -> void:
	ziel = (ziel + zufall.randi_range(1, 3)) % 4; var plaetze: Array = range(N * N); plaetze.erase(wahl.y * N + wahl.x)
	for i in N * N: bunt[i] = (ziel + zufall.randi_range(1, 3)) % 4
	for k in 2: var p: int = plaetze[zufall.randi_range(0, plaetze.size() - 1)]; plaetze.erase(p); bunt[p] = ziel
	for i in N * N: farbe(_platten[i], FARBEN[bunt[i]], 0.35)
	farbe(_schein, FARBEN[ziel], 1.0); _rest = frist(); _dunkel = -1.0; _wort = "%s!" % NAMEN[ziel]

func schritt(dt: float) -> void:
	_kugel.rotation.y += dt * 1.4; wahl = Vector2i(feld(N), clampi(roundi((1.0 - zeiger.y) * 0.5 * (N - 1)), 0, N - 1)); _hopp = maxf(0.0, _hopp - dt * 4.5)
	if wahl != _alt: _alt = wahl; _hopp = 1.0; klang.emit("rustle", 1.9)
	_tanz.position = _tanz.position.lerp(_ort(wahl) + Vector3(0, 0.07, 0), minf(1.0, dt * 15.0)); _tanz.position.y = 0.07 + 0.16 * sin(_hopp * PI)
	if abschluss(dt, 0.9): return
	if _dunkel >= 0.0:
		_dunkel += dt
		if _dunkel > 0.5: _neu()
		return
	_rest -= dt; _uhr.scale.x = maxf(0.01, _rest / frist())
	if _rest > 0.0: return
	nr += 1; _dunkel = 0.0; var gut: bool = bunt[wahl.y * N + wahl.x] == ziel
	for i in N * N:
		if bunt[i] != ziel: farbe(_platten[i], Color("2a2430"), 0.0)
	if gut: _punkte += 1.0; _wort = "Genau!"; klang.emit("anvil", 1.4); platzen(_konfetti, _tanz.position + Vector3(0, 0.5, 0.1))
	else: _wort = "Huch, dunkel!"; klang.emit("dook", 0.8)
	if nr >= anzahl: _schluss = 0.0; _wort = "Tanzkönigin und Tanzkönig!"

func zug() -> Array:
	if _dunkel >= 0.0 or _rest > frist() - 0.25: return [zeiger, false]
	var best := wahl; var w: float = 99.0
	for i in N * N:
		var p := Vector2i(i % N, i / N)
		if bunt[i] == ziel and (p - wahl).length() < w: w = (p - wahl).length(); best = p
	return [Vector2(feld_x(best.x, N), -feld_x(best.y, N)), false]
