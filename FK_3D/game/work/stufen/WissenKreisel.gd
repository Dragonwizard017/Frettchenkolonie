extends "res://game/work/stufen/WissenKarussell.gd"
## Wissen auf Stufe 5: Das große Experiment. Jeder Kristall aus dem Dampflabor wandert in die Funkenmaschine.
## Dort saust ein Funke im Kreis: im goldenen Tor zünden, dann lädt sie sich auf, bis es am Ende bunt knallt.

const RR: float = 0.21
const MITTE: Vector3 = Vector3(0.0, 0.70, -0.40)
var winkel: float = PI
var zuendet: bool = false
var _runden: float = 0.0
var _funke: MeshInstance3D = null
var _spur: Array = []
var _tor: Node3D = null
var _spulen: Array = []
var _blitz: CPUParticles3D = null
var _knall: CPUParticles3D = null

func titel() -> String: return "Das große Experiment"
func hilfe() -> String: return "Mischen, kochen und dann zünden: [E], genau wenn der Funke oben durch das goldene Tor saust"
func anleitung() -> Dictionary: return {"x": true, "y": false, "e": true, "n": 4, "t": 18.0, "s": [
	["m", "Mischen und kochen wie im Dampflabor."],
	["s", "Neu: Der fertige Kristall fliegt in die Funkenmaschine, und ein Funke saust im Kreis."],
	["e", "[E] drücken, wenn er oben im goldenen Tor ist. Mit jedem Kristall leuchtet sie heller, bis es bunt knallt!"]]}

func aufbauen() -> void:
	super.aufbauen(); anzahl = menge(6, 1); blick(Vector3(0.0, 0.88, 1.32), Vector3(0.0, 0.34, 0.0))
	for n in get_children():                                             # Karte rückt zur Seite, dort steht jetzt die Maschine
		if n is MeshInstance3D and (n as Node3D).position.distance_to(Vector3(0.0, 0.56, -0.40)) < 0.01: (n as Node3D).position = Vector3(-0.52, 0.56, -0.40)
	_karte.position = Vector3(-0.52, 0.56, -0.392)
	var r: MeshInstance3D = ring(RR + 0.03, 0.05, Color("5b6670"), MITTE); (r.material_override as StandardMaterial3D).emission_enabled = false; r.rotation.x = PI * 0.5; r.scale.y = 0.5
	for i in 8:
		var a: float = i * TAU / 8 + PI / 8; var s: MeshInstance3D = quader(Vector3(0.06, 0.09, 0.06), Color("8a4a2c"), MITTE + Vector3(cos(a), sin(a), 0) * RR, null, 0.05); s.rotation.z = a - PI * 0.5; _spulen.append(s)
	_tor = Node3D.new(); _tor.position = MITTE + Vector3(0, RR, 0.03); add_child(_tor)
	for q in [-1.0, 1.0]: quader(Vector3(0.016, 0.12, 0.04), Color("ffcf4d"), Vector3(q * 0.055, 0, 0), _tor, 0.4)
	quader(Vector3(0.126, 0.016, 0.04), Color("ffcf4d"), Vector3(0, 0.06, 0), _tor, 0.4)
	_funke = kugel(0.022, Color("fff2a0"), MITTE, null, 1.6); _funke.visible = false
	for i in 6: _spur.append(kugel(0.018 - 0.002 * i, Color("7fd6ff"), MITTE, null, 1.0))
	_blitz = splitter(Color("fff2a0"), _tor.position, 20, 0.016); _knall = splitter(Color("ffd76a"), MITTE + Vector3(0, 0, 0.1), 90, 0.03); _knall.initial_velocity_max = 2.4; _knall.spread = 180.0; _zeigen()

func _kristallplatz() -> Vector3: return MITTE + Vector3(0, -0.04, 0.02)
func bis() -> float: return wrapf(winkel - PI * 0.5, -PI, PI) / _tempo_f()
func _tempo_f() -> float: return 3.6 + 0.35 * nr
func _zeigen() -> void:
	_funke.visible = zuendet
	for s in _spur: (s as Node3D).visible = zuendet

func _fertig_gekocht(q: float) -> void:
	if q <= 0.0: super._fertig_gekocht(q); return
	_punkte += (0.35 + 0.35 * q) if _gut else 0.1 * q; zuendet = true; winkel = PI * 1.4; _runden = 0.0; _wort = "Der Kristall sitzt. Zünden!"; _zeigen()

func _danach(dt: float) -> void:
	if not zuendet: super._danach(dt); return
	winkel -= _tempo_f() * dt; _runden += _tempo_f() * dt; _funke.position = MITTE + Vector3(cos(winkel), sin(winkel), 0) * RR + Vector3(0, 0, 0.04)
	for i in _spur.size(): var a: float = winkel + (i + 1) * 0.13; (_spur[i] as Node3D).position = MITTE + Vector3(cos(a), sin(a), 0) * RR + Vector3(0, 0, 0.036)
	if gedrueckt and _runden > 0.6: _zuenden(clampf(1.0 - (absf(bis()) - 0.065 * leicht) / 0.10, 0.0, 1.0))
	elif _runden > TAU * 2.6: _zuenden(0.0)

func _zuenden(q: float) -> void:
	zuendet = false; _zeigen(); nr += 1; _pause = 0.35; _punkte += 0.3 * q * (1.0 if _gut else 0.3); _wort = "Die Maschine lädt!" if q > 0.7 else ("Ein schwacher Funke" if q > 0.0 else "Verpufft")
	klang.emit("anvil" if q > 0.3 else "chop", 0.9 + 0.12 * nr)
	if q > 0.3: platzen(_blitz, _blitz.position); huepfer(_tor, 1.3, 0.2)
	for i in _spulen.size(): toenen(_spulen[i], Color("8a4a2c").lerp(Color("ffb04a"), float(nr) / anzahl if q > 0.3 or nr > 1 else 0.0), 0.05 + 0.9 * nr / anzahl)
	if nr >= anzahl: _schluss = 0.0; _wort = "WUMM! So bunt war es noch nie"; platzen(_knall, _knall.position); klang.emit("hammer", 0.6)

func zug() -> Array:
	if not zuendet: return super.zug()
	return [zeiger, _runden > 0.7 and absf(bis()) < 0.025]
