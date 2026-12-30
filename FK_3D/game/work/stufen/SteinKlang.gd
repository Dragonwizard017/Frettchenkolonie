extends Fassung
## Stein ab Stufe 2: Klingende Steine. Der Helfer schlägt eine kleine Melodie, du antwortest im selben Takt. Der Block dahinter reißt dabei auf.

const TAKT: float = 0.56
const TON: Array = [0.70, 0.84, 1.0, 1.26]
const FARBEN: Array = ["7fb7d8", "8ccf8a", "f0c35a", "e58a7a"]
const FENSTER: float = 0.24
var folge: Array = []                           # {t, stein, ich}
var stelle: int = 0
var _steine: Array = []
var _platten: Array = []
var _lampen: Array = []
var _hammer: Array = []
var _hieb: Array = [0.0, 0.0]
var _wo: Array = [1, 2]
var _haelften: Array = []
var _staub: CPUParticles3D = null
var _spalt: float = 0.0

func titel() -> String: return "Klingende Steine"
func felder() -> Vector2i: return Vector2i(4, 0)
func hilfe() -> String: return "Hör zu, dann bist du dran. Maus oder Pfeiltasten: Stein wählen. [E]: im selben Takt nachschlagen"
func meldung() -> String: return _wort if _schluss >= 0.0 else ("Hör zu ..." if not _dran() else "Jetzt du!   (%d von %d)" % [mini(nr + 1, anzahl), anzahl])
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 16.0, "v": 9.0, "s": [
	["s", "Dein Helfer schlägt auf drei Steine. Merk dir, welche leuchten und wie schnell."],
	["m", "Dann bist du dran. Nach links und rechts: Wähle den nächsten Stein der Melodie."],
	["e", "[E] drücken: Schlag im selben Takt. Die Lampen vorn zeigen dir jeden Schlag."]]}

func aufbauen() -> void:
	dauer = 60.0; blick(Vector3(0.0, 1.32, 1.45), Vector3(0.0, 0.42, -0.10))
	teil("Klanggestell")
	for i in 4:
		var s: Node3D = teil("Klangstein"); s.position = Vector3(_x(i), 0.40, 0.0); s.scale = Vector3(1.0, 1.0, 1.18 - 0.14 * i); _steine.append(s)
		_platten.append(quader(Vector3(0.10, 0.012, 0.10), Color(FARBEN[i]), Vector3(0.0, 0.082, 0.0), s, 0.15))
	for i in 3: _lampen.append(kugel(0.028, Color("8a7a66"), Vector3(-0.09 + 0.09 * i, 0.44, 0.33), null, 0.1))
	for i in 2:
		var h: Node3D = teil("Blockhaelfte"); h.scale = Vector3.ONE * 1.55; h.rotation.y = PI * 0.5 if i == 0 else -PI * 0.5; h.position = Vector3(0, 0, -0.95); _haelften.append(h)
		_hammer.append(teil("Faeustel"))
	helfer(Vector3(-1.12, 0.0, -0.15), 1.0, "Hammer", 9120)
	_staub = splitter(Color("d8d0c4"), Vector3.ZERO, 14, 0.022)
	var t: float = 0.9; var alt: int = -1
	for p in menge(6, 2):
		var ton: Array = []
		for i in 3:
			var s: int = zufall.randi_range(0, 3)
			if s == alt: s = (s + zufall.randi_range(1, 3)) % 4
			alt = s; ton.append(s)
		var tk: float = TAKT * (1.0 - 0.035 * p)
		for ich in 2:
			for i in 3: folge.append({"t": t, "stein": ton[i], "ich": ich == 1}); t += tk
			t += tk * (0.35 if ich == 0 else 0.9)
	anzahl = folge.size() / 2

func _x(i: int) -> float: return (i - 1.5) * 0.29
func _dran() -> bool: return stelle < folge.size() and bool(folge[stelle]["ich"])

func _klingen(i: int, wer: int, laut: float = 1.0) -> void:
	_hieb[wer] = 1.0; _wo[wer] = i; klang.emit("pick", TON[i]); platzen(_staub, Vector3(_x(i), 0.50, 0.0))
	var p: MeshInstance3D = _platten[i]; farbe(p, Color(FARBEN[i]), 2.2 * laut); bewegung().tween_property(p.material_override, "emission_energy_multiplier", 0.15, 0.45)
	var s: Node3D = _steine[i]; s.position.y = 0.375; bewegung().tween_property(s, "position:y", 0.40, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func schritt(dt: float) -> void:
	_pause -= dt
	for k in 2:
		_hieb[k] = move_toward(_hieb[k], 0.0, dt * 4.5); var i: int = feld(4) if k == 1 else int(_wo[0]); var h: Node3D = _hammer[k]; var s: float = sin(float(_hieb[k]) * PI)
		h.visible = (k == 1) == _dran() or s > 0.0
		h.position = h.position.lerp(Vector3(_x(i) + 0.02, 0.86 - 0.27 * s, 0.03 if k == 1 else -0.12), minf(1.0, dt * 18.0)); h.rotation = Vector3(0, -0.5 if k == 1 else 2.6, 0.45 - 0.45 * s)
	_spalt = lerpf(_spalt, 0.42 if _schluss >= 0.0 else 0.08 * _punkte / anzahl, minf(1.0, dt * 4.0))
	for i in 2: (_haelften[i] as Node3D).position.x = (_spalt if i == 0 else -_spalt)
	if abschluss(dt, 1.4): return
	if stelle >= folge.size(): _schluss = 0.0; _wort = "Der große Block ist offen!"; klang.emit("chop", 0.6); return
	var f: Dictionary = folge[stelle]; var bis: float = float(f["t"]) - zeit
	for i in 3: farbe(_lampen[i], Color("ffd36b") if i <= stelle % 3 and absf(bis) < 0.14 else Color("8a7a66"), 1.6 if i <= stelle % 3 and absf(bis) < 0.14 else 0.1)
	if not f["ich"]:
		if bis <= 0.0: _klingen(f["stein"], 0); stelle += 1
		return
	if gedrueckt and _pause <= 0.0:
		_pause = 0.16; var w: int = feld(4); _klingen(w, 1, 0.7)
		if absf(bis) > FENSTER * 1.25: strafe(0.3); return
		if w == int(f["stein"]): _punkte += clampf(1.0 - (absf(bis) - 0.11 * leicht) / 0.20, 0.3, 1.0)
		stelle += 1; nr += 1
	elif bis < -FENSTER * leicht: stelle += 1; nr += 1

func zug() -> Array:
	for i in range(stelle, folge.size()):
		if folge[i]["ich"]: return [Vector2(feld_x(folge[i]["stein"], 4), 0), i == stelle and feld(4) == int(folge[i]["stein"]) and absf(zeit - float(folge[i]["t"])) < 0.05]
	return [zeiger, false]
