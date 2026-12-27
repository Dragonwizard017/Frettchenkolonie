extends WorkGame
## Eisen: Ader erlauschen. Hinter einem Stein steckt Erz. Abklopfen: je heller Klang und Leuchten, desto näher ist es.

const SPALTEN: int = 5
const REIHEN: int = 3
var ziel_anzahl: int = 5
var ader: Vector2i = Vector2i.ZERO
var wahl: Vector2i = Vector2i(2, 1)
var gefunden: int = 0
var klopfer: int = 0
var letzte: float = -1.0                        # Abstand beim letzten Klopfen
var _steine: Dictionary = {}
var _ringe: Dictionary = {}
var _pause: float = 0.0
var _hacke: Node3D = null
var _schwung: float = 0.0
var _marke: MeshInstance3D = null
var _splitter: CPUParticles3D = null
var _wort: String = "Klopf die Steine ab"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.20, 0.0); feld_kamera = Vector3(0.0, 0.25, 1.95); feld_hoehe = 0.62

func felder() -> Vector2i: return Vector2i(SPALTEN, REIHEN)
func hilfe() -> String: return "Maus oder Pfeile: Stein wählen, [E]: klopfen. Heller Klang = nah am Erz"
func meldung() -> String: return _wort
func guete() -> float:
	var sparsam: float = clampf(1.0 - (float(klopfer) / maxf(1.0, gefunden) - 3.5) / 5.0, 0.0, 1.0)
	return clampf(float(gefunden) / ziel_anzahl * (0.8 + 0.2 * sparsam), 0.0, 1.0)

func _ort(p: Vector2i) -> Vector3: return Vector3((p.x - 2) * 0.43, (1 - p.y) * 0.42, 0.0)

func aufbauen() -> void:
	dauer = 30.0; ziel_anzahl = maxi(2, roundi(5.0 * kurz))
	for x in SPALTEN:
		for y in REIHEN: _stein(Vector2i(x, y))
	_marke = ring(0.23, 0.016, Color("ffc15e"), Vector3.ZERO); _marke.rotation.x = PI * 0.5
	_hacke = teil("Hacke")
	_splitter = funken(Color("d8d0c4"), Vector3.ZERO, 20, 0.03); _splitter.one_shot = true; _splitter.explosiveness = 0.95; _splitter.direction = Vector3(0, 0.4, 1)
	_verstecken()

func _stein(p: Vector2i) -> void:
	var n: Node3D = teil("Fels_%d" % zufall.randi_range(1, 3)); n.position = _ort(p)
	n.rotation = Vector3(zufall.randf_range(-0.3, 0.3), zufall.randf_range(-0.4, 0.4), zufall.randi_range(0, 3) * PI * 0.5); n.scale = Vector3(1.0, 1.0, 0.8)
	_steine[p] = n

func _verstecken() -> void:
	var alt: Vector2i = ader
	for i in 30:
		ader = Vector2i(zufall.randi_range(0, SPALTEN - 1), zufall.randi_range(0, REIHEN - 1))
		if (ader - alt).length() >= 2.0: break

func schritt(dt: float) -> void:
	wahl = Vector2i(clampi(roundi((zeiger.x + 1.0) * 0.5 * (SPALTEN - 1)), 0, SPALTEN - 1), clampi(roundi((1.0 - zeiger.y) * 0.5 * (REIHEN - 1)), 0, REIHEN - 1))
	_marke.position = _ort(wahl) + Vector3(0, 0, 0.23)
	_pause -= dt; _schwung = move_toward(_schwung, 0.0, dt * 4.5)
	_hacke.position = _hacke.position.lerp(_ort(wahl) + Vector3(0.20, 0.02, 0.46), minf(1.0, dt * 16.0))
	_hacke.rotation = Vector3(-0.35 - 0.9 * sin(_schwung * PI), -0.9, 0.35)
	for p in _ringe.keys():                                              # Leuchten verblasst
		var m: StandardMaterial3D = (_ringe[p] as MeshInstance3D).material_override
		m.albedo_color.a -= dt * 0.28
		if m.albedo_color.a <= 0.0: (_ringe[p] as Node).queue_free(); _ringe.erase(p)
	if gedrueckt and _pause <= 0.0: _klopfen()

func _klopfen() -> void:
	_pause = 0.26; _schwung = 1.0; klopfer += 1
	letzte = (Vector2(wahl) - Vector2(ader)).length()
	_splitter.position = _ort(wahl) + Vector3(0, 0, 0.22); _splitter.restart()
	if wahl == ader:
		_wort = "Erz gefunden!"; gefunden += 1; klang.emit("anvil", 1.35)
		var s: Node3D = _steine[wahl]; s.queue_free()
		var e: Node3D = teil("Erz"); e.position = _ort(wahl); e.scale = Vector3.ONE * 1.3
		var tw: Tween = create_tween(); tw.tween_interval(0.35)
		tw.tween_callback(func(): werfen(e, Vector3(e.position.x * 0.6, -1.05, 0.75), 0.35, 0.6))
		_stein(wahl); (_steine[wahl] as Node3D).scale = Vector3.ONE * 0.05
		create_tween().tween_property(_steine[wahl], "scale", Vector3(1, 1, 0.8), 0.5).set_delay(0.9)
		for p in _ringe: (_ringe[p] as Node).queue_free()
		_ringe.clear()
		if gefunden >= ziel_anzahl: fertig = true
		else: _verstecken()
		return
	var nah: float = clampf(1.0 - (letzte - 1.0) / 3.2, 0.0, 1.0)
	_wort = "Ganz nah!" if letzte < 1.2 else ("Warm" if letzte < 2.1 else ("Lauwarm" if letzte < 3.0 else "Kalt, dumpfer Klang"))
	klang.emit("pick", 0.65 + 0.75 * nah)
	if _ringe.has(wahl): (_ringe[wahl] as Node).queue_free()
	var r: MeshInstance3D = ring(0.17, 0.03, Color("71b6e8").lerp(Color("ff7a2a"), nah), _ort(wahl) + Vector3(0, 0, 0.22)); r.rotation.x = PI * 0.5
	_ringe[wahl] = r
