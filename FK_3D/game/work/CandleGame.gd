extends WorkGame
## Gedenkstätte: Lichter hüten. Der Wind kündigt sich mit wehenden Blättern an. Den Schirm rechtzeitig vor die flackernde Kerze stellen.

const N: int = 5
const B: float = 0.40
var stoesse: int = 15
var nr: int = 0
var gerettet: int = 0
var brennt: Array = [true, true, true, true, true]
var ziel: int = -1                              # diese Kerze flackert gleich, -1 = still
var wahl: int = 2
var bis: float = 1.2                            # Sekunden bis zum Windstoß oder zur nächsten Warnung
var _x: float = 0.0
var _warn: float = 1.2
var _angezuendet: int = 0
var _schirm: Node3D = null
var _flammen: Array = []
var _hoch: Array = []
var _blaetter: CPUParticles3D = null
var _rauch: CPUParticles3D = null
var _wort: String = "Die Lichter brennen für die, die fehlen"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.14, 0.0); feld_kamera = Vector3(0.0, 0.62, 1.55); feld_breite = 0.9; feld_hoehe = 0.52

func felder() -> Vector2i: return Vector2i(N, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Schirm zur flackernden Kerze. [E]: erloschene Kerze wieder anzünden"
func meldung() -> String: return "%s   %d Lichter brennen" % [_wort, brennt.count(true)]
func verlauf() -> float: return maxf(zeit / dauer, float(nr) / stoesse if ziel < 0 else float(nr - 1) / stoesse)
func guete() -> float: return clampf(0.75 * (float(gerettet) / stoesse - 0.15) / 0.80 + 0.25 * float(brennt.count(true)) / N * float(nr) / stoesse, 0.0, 1.0)
static func _px(i: int) -> float: return (i - (N - 1) * 0.5) * B

func aufbauen() -> void:
	dauer = 34.0; stoesse = maxi(6, roundi(15.0 * kurz))
	if im_freien: teil("Kerzenbank")
	for i in N:
		var k: Node3D = teil("Grablicht_%d" % (i % 3)); k.position = Vector3(_px(i), 0.0, 0.0); var h: float = [0.24, 0.30, 0.27][i % 3]; _hoch.append(h)
		var f := SphereMesh.new(); f.radius = 0.024; f.height = 0.085; var m: MeshInstance3D = form(f, stoff(Color("ffb347"), 2.2), Vector3(_px(i), h + 0.035, 0.0)); _flammen.append(m)
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.72, 0.38); l.light_energy = 0.45; l.omni_range = 0.8; l.light_cull_mask = _ebene_jetzt; m.add_child(l)
	_schirm = teil("Windschirm")
	_blaetter = funken(Color("c9853f"), Vector3.ZERO, 18, 0.03); _blaetter.gravity = Vector3.ZERO; _blaetter.direction = Vector3(1, 0.05, 0.2); _blaetter.spread = 10.0; _blaetter.initial_velocity_min = 1.0; _blaetter.initial_velocity_max = 1.6; _blaetter.lifetime = 0.55
	_blaetter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _blaetter.emission_box_extents = Vector3(0.04, 0.10, 0.06)
	_rauch = funken(Color("d8d4cc"), Vector3.ZERO, 14, 0.02); _rauch.one_shot = true; _rauch.explosiveness = 0.8; _rauch.gravity = Vector3(0, 0.6, 0); _rauch.initial_velocity_max = 0.4

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 0.5 * (N - 1)), 0, N - 1); _x = lerpf(_x, _px(wahl), minf(1.0, dt * 17.0)); _schirm.position = Vector3(_x, 0.0, 0.0)
	bis -= dt
	for i in N:
		var f: MeshInstance3D = _flammen[i]; var zug: float = 1.0 if i == ziel else 0.12
		f.visible = brennt[i]; f.rotation.z = -zug * (0.55 + 0.25 * sin(zeit * 21.0 + i)); f.scale = Vector3.ONE * (1.0 + 0.10 * sin(zeit * 13.0 + i * 2.0) - 0.25 * (zug if i == ziel else 0.0))
	_blaetter.emitting = ziel >= 0
	if ziel >= 0: _blaetter.position = Vector3(_px(ziel) - 0.42, float(_hoch[ziel]), 0.06)
	if gedrueckt and not brennt[wahl] and wahl != ziel: brennt[wahl] = true; _angezuendet += 1; _wort = "Brennt wieder"; klang.emit("bubble", 1.6)
	if bis > 0.0: return
	if ziel < 0:
		if nr >= stoesse: fertig = true; return
		nr += 1; var alt: int = wahl
		for v in 12:
			ziel = zufall.randi_range(0, N - 1)
			if ziel != alt or v > 0 and zufall.randf() < 0.15: break
		_warn = lerpf(1.25, 0.80, float(nr) / stoesse) * lerpf(1.0, leicht, 0.6); bis = _warn; _wort = "Da kommt Wind!"; klang.emit("rustle", 0.9); return
	if absf(_x - _px(ziel)) < 0.14:
		gerettet += 1; _wort = "Beschützt"; klang.emit("rustle", 1.5)
		if not brennt[ziel]: gerettet -= 1                               # vor einer kalten Kerze nützt der Schirm nichts
	elif brennt[ziel]: brennt[ziel] = false; _wort = "Eine ist aus"; klang.emit("pick", 0.5); _rauch.position = Vector3(_px(ziel), float(_hoch[ziel]) + 0.03, 0.0); _rauch.restart()
	ziel = -1; bis = lerpf(0.85, 0.40, float(nr) / stoesse)
