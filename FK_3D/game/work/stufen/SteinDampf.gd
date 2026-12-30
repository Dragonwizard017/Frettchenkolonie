extends Fassung
## Stein ab Stufe 4: Dampfbohrer statt Hammer. In jedem Block steckt wieder ein Kristall. Der schwere Wagen rollt auf Schienen über den Block und bremst nur langsam. Auf jede Marke gehört ein Loch.

const MARKEN: int = 5
var wagen: float = 0.0
var _v: float = 0.0
var marken: Array = []                          # {x, zu}
var _bohrt: float = 0.0
var _block: Node3D = null
var _kristall: Node3D = null
var _maschine: Node3D = null
var _bohrer: Node3D = null
var _staub: CPUParticles3D = null
var _dampf: CPUParticles3D = null
var _warten: float = 0.0
var _wechsel: float = 0.0

func titel() -> String: return "Dampfbohrer fahren"
func hilfe() -> String: return "Maus oder Pfeiltasten: Wagen rollen lassen, er bremst langsam. [E]: bohren, wenn er über einer Marke steht"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 3, "t": 18.0, "v": 9.0, "s": [
	["m", "Neu: Ein Dampfbohrer. Nach links und rechts rollt der Wagen los. In der Mitte bremst er ab, aber nur langsam."],
	["s", "Bring den Bohrer genau über eine helle Marke. Sie wird grün, wenn es passt."],
	["e", "[E] drücken: Der Bohrer stößt zu. Sind alle Löcher gebohrt, springt der Block auf und gibt seinen Kristall frei."]]}

func aufbauen() -> void:
	dauer = 37.0; anzahl = menge(3 * MARKEN, MARKEN); _wort = "Fahr zur ersten Marke"
	blick(Vector3(0.0, 1.42, 1.75), Vector3(0.0, 0.50, 0.0))
	for z in [-0.42, 0.42]:
		quader(Vector3(2.7, 0.05, 0.05), Color("6a7480"), Vector3(0, 0.56, z))
		for x in [-1.2, 1.2]: quader(Vector3(0.08, 0.54, 0.08), Color("8a5a38"), Vector3(x, 0.27, z))
	_maschine = teil("Bohrwagen"); _maschine.position = Vector3(0, 0.585, 0); _bohrer = teil("Bohrmeissel", _maschine)
	_staub = splitter(Color("d8d0c4"), Vector3.ZERO, 22, 0.028); _dampf = splitter(Color(0.97, 0.97, 0.95), Vector3.ZERO, 14, 0.07); _dampf.gravity = Vector3(0, 0.7, 0)
	helfer(Vector3(-1.75, 0.0, -0.5), 0.8, "Nod", 640)
	_neuer_block()

func _neuer_block() -> void:
	_block = Node3D.new(); add_child(_block); marken = []
	for s in [-1.0, 1.0]:
		var h: Node3D = teil("Blockhaelfte", _block); h.rotation.y = 0.0 if s > 0.0 else PI; h.scale = Vector3(1.95, 1.0, 1.0)
	for i in MARKEN:
		var x: float = -0.80 + 0.40 * i + zufall.randf_range(-0.11, 0.11)
		marken.append({"x": x, "zu": false, "n": walze(0.045, 0.012, Color("ffe08a"), Vector3(x, 0.425, 0.0), _block, 0.8)})
	var kr: Node3D = teil("Kristall_%d" % ((nr / MARKEN) % 3), _block); kr.position.y = 0.08; kr.scale = Vector3.ONE * 1.4; kr.visible = false; _kristall = kr
	_block.position.z = -1.6; bewegung().tween_property(_block, "position:z", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); _warten = 0.35

func naechste() -> int:
	var b: int = -1
	for i in marken.size():
		if not marken[i]["zu"] and (b < 0 or absf(float(marken[i]["x"]) - wagen) < absf(float(marken[b]["x"]) - wagen)): b = i
	return b

func schritt(dt: float) -> void:
	if _wechsel > 0.0:
		_wechsel -= dt
		if _wechsel <= 0.0: _naechster_block()
	_warten -= dt; _bohrt = move_toward(_bohrt, 0.0, dt * 2.9)
	if _bohrt <= 0.0: _v = lerpf(_v, zeiger.x * 1.5, 1.0 - exp(-dt * 3.0))
	else: _v = 0.0
	wagen += _v * dt
	if absf(wagen) > 1.05: wagen = clampf(wagen, -1.05, 1.05); _v *= -0.25
	_maschine.position.x = wagen; _maschine.rotation.z = -_v * 0.05
	_bohrer.position.y = -0.16 * sin(_bohrt * PI) + (0.012 * sin(zeit * 90.0) if _bohrt > 0.0 else 0.0)
	var i: int = naechste()
	for k in marken.size():
		if not marken[k]["zu"]: farbe(marken[k]["n"], Color("7ddc7a") if k == i and absf(float(marken[k]["x"]) - wagen) < 0.035 * leicht else Color("ffe08a"), 1.6 if k == i else 0.6)
	if gedrueckt and _bohrt <= 0.0 and _warten <= 0.0 and _block != null: _bohren(i)

func _bohren(i: int) -> void:
	_bohrt = 1.0; platzen(_staub, Vector3(wagen, 0.46, 0.05)); platzen(_dampf, Vector3(wagen - 0.15, 1.05, 0.0)); klang.emit("dig", 0.8)
	var d: float = absf(float(marken[i]["x"]) - wagen) if i >= 0 else 9.0; var q: float = clampf(1.0 - (d - 0.035 * leicht) / 0.07, 0.0, 1.0)
	walze(0.030, 0.014, Color("3b3638"), Vector3(wagen, 0.428, 0.0), _block)
	if q <= 0.0: strafe(0.35); _wort = "Daneben, dort war keine Marke"; return
	marken[i]["zu"] = true; (marken[i]["n"] as Node3D).visible = false; _punkte += q; nr += 1; _wort = "Genau auf der Marke!" if q > 0.9 else "Knapp daneben"; klang.emit("pick", 0.9)
	if naechste() >= 0: return
	var alt: Node3D = _block; _block = null; _wort = "Der Block springt auf!"
	var t: Tween = bewegung(); t.tween_interval(0.35); t.tween_callback(klang.emit.bind("chop", 0.55))
	t.tween_callback(_kristall.show)
	t.tween_property(alt.get_child(0), "position:z", 0.30, 0.25); t.parallel().tween_property(alt.get_child(1), "position:z", -0.30, 0.25)
	t.tween_property(_kristall, "position:y", 0.45, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(alt, "position:x", 2.9, 0.45); t.tween_callback(alt.queue_free)
	_wechsel = 1.1

func _naechster_block() -> void:
	if nr >= anzahl: fertig = true
	else: _neuer_block()

func zug() -> Array:
	if _block == null or naechste() < 0: return [Vector2.ZERO, false]
	var d: float = float(marken[naechste()]["x"]) - wagen
	return [Vector2(clampf(d * 2.6 - _v * 0.42, -1, 1), 0), _bohrt <= 0.0 and _warten <= 0.0 and absf(d) < 0.024 and absf(_v) < 0.16]
