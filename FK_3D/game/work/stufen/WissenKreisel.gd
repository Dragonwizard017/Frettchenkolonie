extends Fassung
## Wissen auf Stufe 5: Das große Experiment. Ein Funke saust im Kreis. Bei jeder Runde im goldenen Tor anschieben, dann wird er immer schneller.

const R: float = 0.36
const MY: float = 0.52
const TOR: float = PI * 0.5
var winkel: float = PI
var tempo_: float = 2.7
var _gedrueckt_hier: bool = false
var _q: float = 0.0
var _funke: MeshInstance3D = null
var _spur: Array = []
var _tor: Node3D = null
var _blitz: CPUParticles3D = null
var _spulen: Array = []
var _knall: CPUParticles3D = null

func _init() -> void: blickpunkt = Vector3(0.0, 0.48, 0.0)

func titel() -> String: return "Das große Experiment"
func hilfe() -> String: return "[E]: anschieben, genau wenn der Funke durch das goldene Tor oben saust. Er wird immer schneller"
func anleitung() -> Dictionary: return {"x": false, "y": false, "e": true, "n": 3, "t": 14.0, "s": [
	["s", "Der Funke saust im Kreis durch die große Maschine."],
	["e", "Ist er oben im goldenen Tor, [E] drücken: Das gibt ihm Schwung."],
	["s", "Runde für Runde schneller, bis es am Ende bunt knallt!"]]}

func aufbauen() -> void:
	dauer = 39.0; anzahl = menge(20, 4); _wort = "Maschine läuft"; blick(Vector3(0.0, 0.72, 1.44), Vector3(0.0, 0.50, 0.0))
	quader(Vector3(1.04, 0.96, 0.03), Color("26343c"), Vector3(0, MY, -0.09)); var r: MeshInstance3D = ring(R + 0.05, 0.10, Color("5b6670"), Vector3(0, MY, -0.04)); (r.material_override as StandardMaterial3D).emission_enabled = false; r.rotation.x = PI * 0.5; r.scale.y = 0.4
	for i in 8: var a: float = i * TAU / 8 + PI / 8; var s: MeshInstance3D = quader(Vector3(0.10, 0.14, 0.07), Color("b5673a"), Vector3(cos(a) * R, MY + sin(a) * R, -0.045), null, 0.1); s.rotation.z = a - PI * 0.5; _spulen.append(s)
	_tor = Node3D.new(); _tor.position = Vector3(0, MY + R, 0.0); add_child(_tor); for_tor()
	_funke = kugel(0.030, Color("fff2a0"), Vector3.ZERO, null, 1.6)
	for i in 9: _spur.append(kugel(0.024 - 0.002 * i, Color("7fd6ff"), Vector3.ZERO, null, 1.0))
	_blitz = splitter(Color("fff2a0"), Vector3(0, MY + R, 0.05), 20, 0.016); _knall = splitter(Color.WHITE, Vector3(0, MY, 0.1), 90, 0.03); _knall.initial_velocity_max = 2.6; _knall.spread = 180.0; var g := Gradient.new(); g.colors = PackedColorArray([Color("e2483a"), Color("f2c14b"), Color("4c8fe0"), Color("58b26a")]); g.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0]); _knall.color_initial_ramp = g; ((_knall.mesh as BoxMesh).material as StandardMaterial3D).vertex_color_use_as_albedo = true; ((_knall.mesh as BoxMesh).material as StandardMaterial3D).emission_enabled = false

func for_tor() -> void:
	for q in [-1.0, 1.0]: quader(Vector3(0.022, 0.20, 0.05), Color("ffcf4d"), Vector3(q * 0.075, 0, 0.0), _tor, 0.4)
	quader(Vector3(0.17, 0.022, 0.05), Color("ffcf4d"), Vector3(0, 0.10, 0), _tor, 0.4)

## Sekunden bis zum Tor, negativ = schon vorbei
func bis() -> float: return wrapf(winkel - TOR, -PI, PI) / tempo_

func schritt(dt: float) -> void:
	_pause -= dt; var vor: float = wrapf(winkel - TOR, -PI, PI); winkel -= tempo_ * dt; var nach: float = wrapf(winkel - TOR, -PI, PI)
	_funke.position = Vector3(cos(winkel) * R, MY + sin(winkel) * R, 0.0)
	for i in _spur.size(): var a: float = winkel + (i + 1) * 0.035 * tempo_ * 0.5; (_spur[i] as Node3D).position = Vector3(cos(a) * R, MY + sin(a) * R, -0.004)
	if abschluss(dt, 1.2): _funke.visible = false; return
	if gedrueckt and _pause <= 0.0:
		_pause = 0.10
		if _gedrueckt_hier: strafe(0.1)
		else:
			_gedrueckt_hier = true; var e: float = absf(bis()); _q = clampf(1.0 - (e - 0.065 * leicht) / 0.10, 0.0, 1.0); _wort = "Schwung!" if _q > 0.8 else ("Ein bisschen" if _q > 0.0 else "Zu früh oder zu spät"); klang.emit("anvil" if _q > 0.3 else "chop", 0.9 + 0.05 * nr)
			if _q > 0.3: platzen(_blitz, _blitz.position); huepfer(_tor, 1.3, 0.2)
	if vor > -PI * 0.98 and nach < -PI * 0.5 and vor >= -PI * 0.5:                 # ein Viertel hinter dem Tor wird abgerechnet
		nr += 1; _punkte += _q; tempo_ = clampf(tempo_ + (0.24 if _q > 0.3 else -0.30), 2.4, 6.6); _gedrueckt_hier = false; _q = 0.0
		if nr >= anzahl: _schluss = 0.0; _wort = "WUMM! So bunt war es noch nie"; platzen(_knall, _knall.position); klang.emit("hammer", 0.6); klang.emit("anvil", 1.8)

func zug() -> Array: return [Vector2.ZERO, not _gedrueckt_hier and _pause <= 0.0 and absf(bis()) < 0.025]
