extends Fassung
## Taverne ab Stufe 4: Stopptanz! Solange die Musik spielt, wird gezappelt. Verstummt sie, steht jeder still wie eine Statue.

var spielt: bool = true
var _bis: float = 2.6
var _t: float = 0.0
var _getanzt: float = 0.0
var _erwischt: bool = false
var _musik: AudioStreamPlayer = null
var _taenzer: Array = []
var _ich: Node3D = null
var _x: float = 0.0
var _licht: MeshInstance3D = null
var _konfetti: CPUParticles3D = null

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.52, 0.0); feld_kamera = Vector3(0.0, 1.25, 2.35)

func titel() -> String: return "Stopptanz"
func hilfe() -> String: return "Musik an: mit Maus oder Pfeiltasten hin und her tanzen. Musik aus: sofort stillhalten!"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": false, "t": 12.0, "s": [
	["m", "Solange die Musik spielt: hin und her, hin und her!"],
	["s", "Geht die Musik aus und die Lampe wird rot: loslassen und stillhalten."],
	["m", "Musik an, weiter geht es."]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(8, 3); _wort = "Tanzen!"; blick(Vector3(0.0, 1.22, 2.50), Vector3(0.0, 0.55, 0.0)); zeiger = Vector2.ZERO
	walze(0.95, 0.03, Color("8a4a5c"), Vector3(0, 0.015, 0.0)); walze(0.80, 0.034, Color("e8c98a"), Vector3(0, 0.018, 0.0)); walze(0.45, 0.038, Color("8a4a5c"), Vector3(0, 0.020, 0.0))
	for i in 2: _taenzer.append(helfer(Vector3(-0.62 + 1.24 * i, 0.04, -0.22), 0.4 - 0.8 * i, "Dance", 700 + i * 37))
	_ich = helfer(Vector3(0, 0.04, 0.15), 0.0, "Dance", 4711); _licht = kugel(0.085, Color("5fd06a"), Vector3(0, 1.36, -0.45), null, 1.0); walze(0.02, 0.5, Color("4a3a33"), Vector3(0, 1.67, -0.45)); _konfetti = splitter(Color("ffd76a"), Vector3.ZERO, 26, 0.026)
	_musik = AudioStreamPlayer.new(); _musik.stream = load("res://assets/sfx/tanz_polka.wav") as AudioStream; add_child(_musik); _musik.volume_db = linear_to_db(maxf(0.0001, 0.8 * SoundSys.master_vol * maxf(SoundSys.sfx_vol, SoundSys.music_vol))); _musik.play()

func ausklingen() -> void: _musik.stop()

func _halt(an: bool) -> void:
	spielt = not an; _t = 0.0; _bis = zufall.randf_range(1.2, 1.8) if an else zufall.randf_range(2.0, 3.6); _musik.stream_paused = an; farbe(_licht, Color("e2483a") if an else Color("5fd06a"))
	for n in _taenzer + [_ich]:
		var ap: AnimationPlayer = (n as Node).find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null: ap.speed_scale = 0.0 if an else 1.0

func schritt(dt: float) -> void:
	_t += dt; _x = lerpf(_x, zeiger.x * 0.34, minf(1.0, dt * 14.0)); _ich.position.x = _x; _ich.rotation.z = (zeiger.x * 0.34 - _x) * -0.8
	if abschluss(dt, 0.9): return
	if spielt:
		if tempo > 0.45: _getanzt += dt
		_wort = "Tanzen!" if tempo > 0.45 or _t < 0.6 else "Nicht stehen bleiben!"
		if _t >= _bis: _halt(true); _wort = "STOPP!"
		return
	if _t > 0.42 * leicht and tempo > 0.12 and not _erwischt: _erwischt = true; _wort = "Erwischt! Du hast gewackelt"; klang.emit("dook", 1.3); huepfer(_ich, 1.12, 0.3)
	if _t < _bis: return
	var q: float = clampf(_getanzt / 1.2, 0.0, 1.0) * (0.0 if _erwischt else 1.0); nr += 1; _punkte += q
	if q > 0.8: platzen(_konfetti, Vector3(_x, 1.0, 0.3)); klang.emit("anvil", 1.5)
	_getanzt = 0.0; _erwischt = false
	if nr >= anzahl: _schluss = 0.0; _wort = "Die beste Statue des Abends!"; _musik.stop(); return
	_halt(false)

func zug() -> Array: return [Vector2(0.8 * sin(zeit * 4.0), 0), false] if spielt and _t < _bis - 0.02 else [zeiger, false]
