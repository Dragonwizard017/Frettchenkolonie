extends Fassung
## Bauen ab Stufe 2: Zu zweit heben. Der Helfer hebt das linke Ende, du das rechte. Auf dem Balken steht ein Eimer Nägel, der nicht rutschen darf.

const TIEF: float = 0.44
const HUB: float = 0.62
var links: float = 0.0
var rechts: float = 0.0
var eimer: float = 0.0
var _ev: float = 0.0
var _t: float = 0.0
var _plan: Array = []                           # [Dauer, Höhe] des Helfers
var _summe: float = 0.0
var _mess: float = 0.0
var _runter: bool = false
var _balken: Node3D = null
var _kuebel: Node3D = null
var _helfer: Node3D = null
var _ich: Node3D = null
var _liegen: Array = []

func titel() -> String: return "Balken gemeinsam heben"
func hilfe() -> String: return "Maus oder Pfeiltasten nach oben und unten: Heb dein Ende immer genauso hoch wie dein Helfer"
func guete() -> float: return clampf(_punkte / maxf(1.0, anzahl), 0.0, 1.0)
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": false, "t": 10.0, "v": 6.0, "s": [
	["s", "Dein Helfer hebt links. Er macht zwischendurch Pausen und muss manchmal kurz absetzen."],
	["m", "Nach oben und unten: Heb dein Ende rechts genauso hoch. Der Balken soll waagerecht bleiben."],
	["s", "Wird er schief, rutscht der Eimer mit den Nägeln herunter."]]}

func aufbauen() -> void:
	dauer = 60.0; anzahl = menge(5, 2); blick(Vector3(0.0, 1.15, 2.05), Vector3(0.0, 0.72, 0.0)); teil("Rahmen").position.z = -0.45
	_helfer = helfer(Vector3(-0.92, 0.0, 0.12), 0.35, "Pump", 2207); _ich = helfer(Vector3(0.92, 0.0, 0.12), -0.35, "Pump", 51)
	_neuer()

func _neuer() -> void:
	_balken = Node3D.new(); add_child(_balken); var b: Node3D = teil("Balken", _balken); b.scale = Vector3(1.72 / 0.46, 1.0, 1.0)
	_kuebel = _eimer(_balken); _kuebel.position = Vector3(0, 0.055, 0); eimer = 0.0; _ev = 0.0; _runter = false; links = 0.0; rechts = 0.0; _t = 0.0; _summe = 0.0; _mess = 0.0
	var h: float = 0.0; _plan = [[0.5, 0.0]]
	while h < 1.0:
		var neu_: float = minf(1.0, h + zufall.randf_range(0.28, 0.48)); _plan.append([(neu_ - h) * zufall.randf_range(2.0, 3.0), neu_]); h = neu_
		if h < 0.95 and zufall.randf() < 0.55: h -= 0.16; _plan.append([0.42, h])
		_plan.append([zufall.randf_range(0.18, 0.45), h])
	_wort = "Hoch damit!"

func _eimer(eltern: Node3D) -> Node3D:
	var n := Node3D.new(); eltern.add_child(n); walze(0.075, 0.17, Color("4c79b8"), Vector3(0, 0.085, 0), n, 0.0, 0.10); walze(0.108, 0.02, Color("c9cdd0"), Vector3(0, 0.165, 0), n); walze(0.088, 0.02, Color("5a4a40"), Vector3(0, 0.170, 0), n)
	for i in 5: quader(Vector3(0.012, 0.07, 0.012), Color("a3adb5"), Vector3(0.05 * cos(i * 1.3), 0.20, 0.05 * sin(i * 1.3)), n).rotation = Vector3(0.3 * sin(i), 0, 0.4 * cos(i * 2.0))
	return n

func hoehe(t: float) -> float:
	var h: float = 0.0
	for p in _plan:
		if t < float(p[0]): return lerpf(h, float(p[1]), smoothstep(0.0, 1.0, t / float(p[0])))
		t -= float(p[0]); h = float(p[1])
	return h
func _lang() -> float:
	var s: float = 0.0
	for p in _plan: s += float(p[0])
	return s

func schritt(dt: float) -> void:
	_t += dt; links = hoehe(_t); rechts = lerpf(rechts, zeiger.y * 0.5 + 0.5, minf(1.0, dt * 7.0))
	if _balken != null:
		var a: float = TIEF + HUB * links; var b: float = TIEF + HUB * rechts; var kipp: float = atan2(b - a, 1.72)
		_balken.position = Vector3(0, (a + b) * 0.5, 0.12); _balken.rotation.z = kipp
		_helfer.position.y = 0.10 * links; _ich.position.y = 0.10 * rechts
		var d: float = absf(links - rechts)
		if _t > 0.5: _summe += dt * clampf(1.0 - (d - 0.07 * leicht) / 0.20, 0.0, 1.0); _mess += dt
		if not _runter:
			_ev += (-signf(kipp) * maxf(0.0, absf(kipp) - 0.055 * leicht) * 9.0 - _ev * 1.6) * dt; eimer += _ev * dt; _kuebel.position.x = eimer
			if absf(eimer) > 0.80:
				_runter = true; _wort = "Der Eimer ist weg!"; klang.emit("hammer", 0.6); var g: Vector3 = to_local(_kuebel.global_position); _kuebel.queue_free(); var n: Node3D = _eimer(self); n.position = g; wegwerfen(n, g + Vector3(signf(eimer) * 0.35, -0.9, 0.3), 0.1, 0.5)
			else: _wort = "Schön gerade!" if d < 0.08 else ("Höher!" if rechts < links else "Etwas tiefer!")
		if _t >= _lang() + 0.15: _absetzen()
	elif _t > 0.55:
		if nr >= anzahl: fertig = true
		else: _neuer()

func _absetzen() -> void:
	var q: float = _summe / maxf(0.01, _mess) * (0.45 if _runter else 1.0); _punkte += q; nr += 1; _wort = "Der Balken liegt!" if q > 0.7 else "Liegt, aber schief"; klang.emit("hammer", 0.8 + 0.1 * nr)
	var n: Node3D = _balken; _balken = null; _t = 0.0
	if is_instance_valid(_kuebel) and not _runter: _kuebel.queue_free()
	var t: Tween = bewegung(); t.tween_property(n, "position", Vector3(0, 0.12 + 0.115 * nr, -0.45), 0.4).set_trans(Tween.TRANS_QUAD); t.parallel().tween_property(n, "rotation:z", 0.0 if q > 0.7 else 0.03, 0.4)

func zug() -> Array: return [Vector2(0, clampf(hoehe(_t + 0.12) * 2.0 - 1.0, -1, 1)), false]
