extends WorkGame
## Expeditionslager: Ausschau halten. Im Tal taucht immer wieder etwas auf. Das Fernrohr darauf richten und stillhalten, bis es auf der Karte steht.

const WEIT: float = 1.25
const TIEF: float = 0.24
const HOCH: float = 1.62
const NAH: float = 0.20
const DAUER: float = 3.8                        # so lange bleibt etwas sichtbar
const NOTIEREN: float = 0.75
const SACHEN: Array = ["Turm", "Baumriese", "Felsnadel", "Boot", "Lagerfeuer"]
const RING_Z: float = 0.16
const HUEGELPLAETZE: int = 8                    # alles auf den Hügeln bekommt einen eigenen Platz, mindestens 0.3 m neben dem nächsten
var anzahl: int = 10
var funde: int = 0
var _nr: int = 0
var plaetze: Array = []                         # x-Plätze auf den Hügeln, noch frei
var boote: Array = [-0.75, 0.70]
var fuesse: Array = []                          # wo schon etwas steht (für den Test)
var ort: Vector2 = Vector2.ZERO                 # wo gerade etwas zu sehen ist
var sichtbar: bool = false
var halten: float = 0.0
var _rest: float = 0.0
var _gross: float = 1.0
var _pause: float = 0.6
var _bild: Node3D = null
var _ring: MeshInstance3D = null
var _glanz: MeshInstance3D = null
var _pos: Vector2 = Vector2(0, 1.0)
var _wort: String = "Wo blinkt etwas?"

func _init() -> void:
	blickpunkt = Vector3(0.0, 1.0, 0.0); feld_kamera = Vector3(0.0, 1.05, 2.7)

func hilfe() -> String: return "Maus oder Pfeiltasten: Fernrohr auf das Blinken richten und kurz stillhalten"
func meldung() -> String: return "%s   %d auf der Karte" % [_wort, funde]
func verlauf() -> float: return maxf(zeit / dauer, float(_nr) / anzahl if not sichtbar else float(_nr - 1) / anzahl)
func guete() -> float: return clampf(float(funde) / anzahl * 1.1, 0.0, 1.0)
func ziel() -> Vector2: return Vector2(zeiger.x * WEIT, lerpf(TIEF, HOCH, zeiger.y * 0.5 + 0.5))
func zeiger_fuer(p: Vector2) -> Vector2: return Vector2(p.x / WEIT, (p.y - TIEF) / (HOCH - TIEF) * 2.0 - 1.0)

func aufbauen() -> void:
	dauer = 36.0; anzahl = maxi(3, roundi(10.0 * kurz))
	teil("Tal")
	for i in HUEGELPLAETZE: plaetze.append((float(i) / (HUEGELPLAETZE - 1) * 2.0 - 1.0) * 1.22 + zufall.randf_range(-0.02, 0.02))
	_ring = ring(1.0, 0.14, Color("8a5a34"), Vector3.ZERO); (_ring.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL; _ring.rotation.x = PI * 0.5
	var k := SphereMesh.new(); k.radius = 0.03; k.height = 0.06; k.radial_segments = 8; k.rings = 4
	_glanz = form(k, stoff(Color("fff2a8"), 2.0, true), Vector3.ZERO); _glanz.visible = false

func _neuer() -> void:
	_nr += 1; var alt: Vector2 = ort
	var was: String = SACHEN[(_nr - 1) % SACHEN.size()]; var fuss := Vector3.ZERO; var s: float = 1.0
	var frei: Array = boote if was == "Boot" else plaetze; var wahl: int = 0
	for v in 12:                                                         # möglichst weit weg vom letzten Fund, damit man suchen muss
		wahl = zufall.randi_range(0, frei.size() - 1)
		if absf(float(frei[wahl]) - alt.x) > 0.6: break
	var x: float = float(frei[wahl]); frei.remove_at(wahl)
	match was:                                                           # steht immer auf seinem Hügel (Linien wie in tal(), tools/gen_innen_dorf.py)
		"Turm", "Felsnadel": fuss = Vector3(x, 0.98 + 0.34 * absf(sin(x * 2.3 + 0.6)) + 0.06 * sin(x * 9.0), -0.24); s = 0.8
		"Baumriese", "Lagerfeuer": fuss = Vector3(x, 0.79 + 0.16 * sin(x * 2.0 + 1.0) + 0.05 * sin(x * 5.0), -0.16)
		"Boot": fuss = Vector3(x, 0.22 + 0.05 * sin(x * 2.6), 0.02); s = 1.15
	fuesse.append([was, x])
	var auge: Vector3 = feld_kamera; var mitte: Vector3 = fuss + Vector3(0, 0.15 * s, 0); var p: Vector3 = auge + (mitte - auge) * ((auge.z - RING_Z) / (auge.z - mitte.z))      # wo man es in der Ebene des Rings sieht
	ort = Vector2(p.x, p.y)
	sichtbar = true; halten = 0.0; _rest = DAUER; _wort = "Da blinkt etwas!"; klang.emit("bubble", 2.0)
	_gross = s; _bild = teil(was); _bild.position = fuss; _bild.scale = Vector3.ONE * 0.01

func schritt(dt: float) -> void:
	var z: Vector2 = ziel(); _pos = _pos.lerp(z, minf(1.0, dt * 12.0))
	_ring.position = Vector3(_pos.x, _pos.y, RING_Z); _ring.scale = Vector3.ONE * (0.26 - 0.05 * clampf(halten / NOTIEREN, 0.0, 1.0))
	if not sichtbar:
		_pause -= dt; _glanz.visible = false
		if _pause <= 0.0:
			if _nr >= anzahl: fertig = true
			else: _neuer()
		return
	_rest -= dt; _bild.scale = _bild.scale.lerp(Vector3.ONE * _gross, minf(1.0, dt * 6.0))
	_glanz.visible = halten <= 0.0 and fmod(zeit, 0.5) < 0.28; _glanz.position = Vector3(ort.x, ort.y + 0.19, RING_Z)
	if _pos.distance_to(ort) < NAH * leicht:
		halten += dt * clampf(1.4 - tempo * 0.5, 0.0, 1.0); _wort = "Stillhalten ..."
		if halten >= NOTIEREN: funde += 1; _wort = "Eingezeichnet: %s" % str(SACHEN[(_nr - 1) % SACHEN.size()]); klang.emit("pick", 1.8); _weg_damit(true)
	else: halten = maxf(0.0, halten - dt)
	if sichtbar and _rest <= 0.0: _wort = "Schon wieder weg"; klang.emit("rustle", 0.7); _weg_damit(false)

func _weg_damit(gefunden: bool) -> void:
	sichtbar = false; _pause = 0.45; var b: Node3D = _bild; _bild = null
	if gefunden: return                                                  # bleibt im Tal stehen
	create_tween().tween_property(b, "scale", Vector3.ONE * 0.01, 0.25); create_tween().tween_callback(b.queue_free).set_delay(0.3)
