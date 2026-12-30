extends Fassung
## Ratsstube ab Stufe 5: Familienfoto. Fünf Frettchen sollen gleichzeitig in die Kamera schauen. Mit der Quietscheente lockt man die, die träumen.

const N: int = 5
const X: float = 0.46
const FERN: float = -1.36
const LOCK: float = 0.28                          # so lange quietschen, bis eines herschaut
var schaut: Array = [true, true, true, true, true]
var _weg: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
var _lock: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
var wahl: int = 2
var _zeit: float = -0.6
var _stoer: float = 0.0
var _frettchen: Array = []
var _blasen: Array = []
var _ente: Node3D = null
var _blitz: MeshInstance3D = null
var _rest: MeshInstance3D = null
var _bilder: int = 0

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.25, -1.0); feld_kamera = Vector3(0.0, 0.85, 1.35)

func felder() -> Vector2i: return Vector2i(N, 1)
func titel() -> String: return "Familienfoto"
func hilfe() -> String: return "Links und rechts: Quietscheente zu dem halten, der wegschaut. [E]: Foto, wenn alle fünf herschauen"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 2, "t": 16.0, "s": [
	["m", "Halte die Ente vor jedes Frettchen, das träumt. Es dreht sich zu dir."],
	["e", "Schauen alle fünf her, macht [E] das Foto."],
	["s", "Nicht trödeln: Gleich schaut wieder jemand weg!"]]}

static func _px(i: int) -> float: return (i - (N - 1) * 0.5) * X

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(11, 4); _wort = "Alle mal hersehen!"; blick(Vector3(0.0, 0.72, 1.05), Vector3(0.0, 0.30, -1.2))
	for i in N:
		var f: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; f.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE * (0.86 if i % 2 == 0 else 0.94); add_child(f)
		f.position = Vector3(_px(i), -0.04, FERN - 0.10 * (i % 2)); FerretLook.anziehen(f, FerretLook.aus_zahl(zufall.randi())); ebene(f); _frettchen.append(f)
		var ap: AnimationPlayer = f.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null and ap.has_animation("Idle"): FerretAnimUtil.ensure_loops(ap); ap.play("Idle"); ap.seek(zufall.randf() * 1.5)
		var b: Label3D = schrift("💤", 0.19, Color("3f5f8a"), Vector3(_px(i) + 0.10, 0.98, FERN + 0.1)); b.visible = false; _blasen.append(b)
	_ente = teil("Blechente"); _ente.scale = Vector3.ONE * 0.9; _ente.position = Vector3(0, 0.12, -0.35)
	# Kamera auf dem Tisch, Rückseite zum Spieler
	quader(Vector3(0.26, 0.17, 0.14), Color("5a3a28"), Vector3(0, 0.13, 0.12)); walze(0.055, 0.12, Color("c99a3f"), Vector3(0, 0.14, 0.01)).rotation.x = PI * 0.5; quader(Vector3(0.28, 0.02, 0.16), Color("c99a3f"), Vector3(0, 0.22, 0.12))
	_rest = quader(Vector3(0.42, 0.014, 0.022), Color("58b26a"), Vector3(0, 0.012, 0.30), null, 0.5)
	_blitz = quader(Vector3(6.0, 4.0, 0.01), Color(1.0, 0.98, 0.9, 0.0), Vector3(0, 0.6, 0.55), null, 0.0); (_blitz.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; (_blitz.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

## Drehung, mit der ein Frettchen genau in die Kamera schaut
static func _her(i: int) -> float: return atan2(-_px(i), 1.7) * 1.15

func alle() -> bool: return not schaut.has(false)
func frist() -> float: return lerpf(6.2, 4.4, float(nr) / anzahl) * leicht

func _wegsehen(i: int) -> void:
	if schaut[i]: schaut[i] = false; _weg[i] = (1.0 if zufall.randf() < 0.5 else -1.0) * zufall.randf_range(1.5, 2.4); _lock[i] = 0.0

func _runde() -> void:
	_zeit = 0.0; _stoer = 1.6; _wort = "Wer träumt da noch?"
	for q in mini(4, 2 + nr / 3): var i: int = zufall.randi_range(0, N - 1); _wegsehen(i if schaut[i] else (i + 2) % N)

func schritt(dt: float) -> void:
	wahl = feld(N); var bl: StandardMaterial3D = _blitz.material_override; bl.albedo_color.a = maxf(0.0, bl.albedo_color.a - dt * 3.2); _blitz.visible = bl.albedo_color.a > 0.0
	_ente.position = _ente.position.lerp(Vector3(_px(wahl) * 0.86, 0.10 + 0.03 * absf(sin(zeit * 9.0)), -0.45), minf(1.0, dt * 16.0)); _ente.rotation.y = PI + sin(zeit * 7.0) * 0.4
	for i in N:
		var f: Node3D = _frettchen[i]; f.rotation.y = lerpf(f.rotation.y, _her(i) + (0.0 if schaut[i] else float(_weg[i])), minf(1.0, dt * 9.0)); (_blasen[i] as Node3D).visible = not schaut[i]; (_blasen[i] as Node3D).position.y = 0.98 + 0.03 * sin(zeit * 3.0 + i)
	if abschluss(dt, 0.9): return
	if _zeit < 0.0:
		_zeit += dt; _rest.visible = false
		if _zeit >= 0.0:
			if nr >= anzahl: _schluss = 0.0; _wort = "Ein Album voller Bilder!"; return
			_runde()
		return
	_zeit += dt; _stoer -= dt; var r: float = 1.0 - _zeit / frist(); _rest.visible = true; _rest.scale.x = maxf(0.02, r); farbe(_rest, Color("d8382f").lerp(Color("58b26a"), clampf(r * 1.6, 0.0, 1.0)))
	if not schaut[wahl]:
		_lock[wahl] = float(_lock[wahl]) + dt / leicht
		if float(_lock[wahl]) > LOCK: schaut[wahl] = true; klang.emit("dook", 1.8); huepfer(_frettchen[wahl], 1.05, 0.2); _wort = "Alle schauen her: jetzt!" if alle() else "Gut, weiter!"
	if _stoer <= 0.0:                                                    # wer trödelt, verliert wieder einen
		_stoer = lerpf(1.7, 1.2, float(nr) / anzahl) * leicht; var i: int = zufall.randi_range(0, N - 1)
		if i != wahl: _wegsehen(i)
	if gedrueckt: _foto()
	elif r <= 0.0: _wort = "Zu lange gewartet, alle sind weggelaufen"; klang.emit("rustle", 0.6); _weiter()

func _foto() -> void:
	(_blitz.material_override as StandardMaterial3D).albedo_color.a = 0.62; klang.emit("pick", 0.7); var fehlt: int = schaut.count(false)
	if fehlt == 0: _punkte += 1.0; _wort = "Perfektes Bild!"; _aufhaengen(Color("f7ecd0"))
	else: _wort = "%s weggeschaut" % ("Einer hat" if fehlt == 1 else "%d haben" % fehlt)
	_weiter()

func _weiter() -> void: nr += 1; _zeit = -0.55

## Gelungene Bilder hängen an der Leine über der Gruppe
func _aufhaengen(c: Color) -> void:
	var o := Vector3(-0.98 + 0.20 * (_bilder % 11), 1.32, FERN - 0.1); _bilder += 1
	var n: MeshInstance3D = quader(Vector3(0.18, 0.21, 0.012), c, o); quader(Vector3(0.15, 0.13, 0.013), Color("6f9fb8"), Vector3(0, 0.025, 0.002), n); n.rotation.z = zufall.randf_range(-0.12, 0.12)
	for i in N: kugel(0.016, Color("9a6a44"), Vector3(-0.06 + 0.03 * i, -0.02, 0.010), n)
	aufploppen(n)

func zug() -> Array:
	if _zeit < 0.0: return [zeiger, false]
	if alle(): return [zeiger, _zeit > 0.4]
	var best: int = -1
	for i in N:
		if not schaut[i] and (best < 0 or absi(i - wahl) < absi(best - wahl)): best = i
	return [Vector2(feld_x(best, N), 0.0), false]
