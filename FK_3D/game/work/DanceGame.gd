extends WorkGame
## Taverne: Im Takt tanzen. Zur Polka fallen Noten auf vier Platten. Genau dann hinüberhüpfen, wenn die Note landet.
## Musik und Schritte kommen aus tools/gen_tanzmusik.py, sie passen also immer zusammen.

const PLATTEN: int = 4
const B: float = 0.62
const FARBEN: Array = [Color("e0574a"), Color("f0b93c"), Color("58b26a"), Color("4c8fd0")]
const FENSTER: float = 0.21                     # Sekunden vor und nach dem Schlag, in denen ein Hüpfer zählt
const GENAU: float = 0.11
const FALL: float = 2.0                         # so viele Schläge vorher taucht die Note oben auf
const HOCH: float = 1.30
var schritte: Array = []                        # [Zeit, Platte]
var punkte: float = 0.0
var gezaehlt: int = 0
var folge: int = 0
var wahl: int = 1
var versatz: float = 0.0                        # letzter Hüpfer: so viel zu früh (-) oder zu spät (+)
var _seit: float = -9.0                         # seit wann das Frettchen auf dieser Platte steht
var _noten: Array = []
var _platten: Array = []
var _blitz: Array = [0.0, 0.0, 0.0, 0.0]
var _tanz: Node3D = null
var _musik: AudioStreamPlayer = null
var _aus: float = -1.0
var _konfetti: CPUParticles3D = null
var _licht: OmniLight3D = null
var _x: float = 0.0
var _hopp: float = 0.0
var _wort: String = "Und eins, zwei ..."

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.52, 0.0); feld_kamera = Vector3(0.0, 1.25, 2.35)

func hilfe() -> String: return "Maus oder Pfeiltasten: Hüpfe im Takt auf die Platte, genau wenn die Note landet"
func meldung() -> String: return _wort if folge < 4 else "%s   %d in Folge" % [_wort, folge]
func verlauf() -> float: return clampf(zeit / dauer, 0.0, 1.0)
func guete() -> float: return clampf((punkte / maxf(1.0, schritte.size()) - 0.15) / 0.70, 0.0, 1.0)
func felder() -> Vector2i: return Vector2i(PLATTEN, 1)
static func _px(i: int) -> float: return (i - (PLATTEN - 1) * 0.5) * B
## Nächste Note: [Zeit, Platte] oder []
func dran() -> Array: return schritte[gezaehlt] if gezaehlt < schritte.size() else []

func aufbauen() -> void:
	var bis: float = lerpf(DanceTakt.VORLAUF, DanceTakt.ENDE, maxf(0.5, kurz))        # Augenklappe: kürzeres Stück
	for s in DanceTakt.SCHRITTE:
		if float(s[0]) <= bis: schritte.append([float(s[0]) * DanceTakt.SCHLAG, int(s[1])])
	dauer = float(schritte[-1][0]) + 2.2 * DanceTakt.SCHLAG
	for i in PLATTEN:
		var p: Node3D = teil("Platte"); p.position = Vector3(_px(i), 0.0, 0.0)
		var m := CylinderMesh.new(); m.top_radius = 0.225; m.bottom_radius = 0.225; m.height = 0.02; m.radial_segments = 24
		_platten.append(form(m, stoff(FARBEN[i], 0.05), Vector3(_px(i), 0.062, 0.0)))
	for s in schritte: _noten.append(_note(int(s[1])))
	_tanz = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; _tanz.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE; add_child(_tanz)
	FerretLook.anziehen(_tanz, FerretLook.aus_zahl(4711)); ebene(_tanz)
	var ap: AnimationPlayer = _tanz.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null and ap.has_animation("Dance"): FerretAnimUtil.ensure_loops(ap); ap.play("Dance", -1.0, 1.0 / (2.0 * DanceTakt.SCHLAG))      # ein Durchgang = zwei Schläge
	_konfetti = funken(Color("ffd76a"), Vector3.ZERO, 18, 0.028); _konfetti.one_shot = true; _konfetti.explosiveness = 0.9
	_licht = OmniLight3D.new(); _licht.position = Vector3(0, 1.1, 0.5); _licht.omni_range = 3.0; _licht.light_energy = 0.0; _licht.light_cull_mask = _ebene_jetzt; add_child(_licht)
	_musik = AudioStreamPlayer.new(); _musik.stream = load("res://assets/sfx/tanz_polka.wav") as AudioStream; add_child(_musik)
	_musik.volume_db = linear_to_db(maxf(0.0001, SoundSys.master_vol * maxf(SoundSys.sfx_vol, SoundSys.music_vol)))

## Note: runder Kopf mit Hals und Fähnchen in der Farbe ihrer Platte
func _note(platte: int) -> Node3D:
	var n := Node3D.new(); n.visible = false; add_child(n); var st: StandardMaterial3D = stoff(FARBEN[platte], 0.55)
	var k := SphereMesh.new(); k.radius = 0.085; k.height = 0.13; k.radial_segments = 14; k.rings = 7; form(k, st, Vector3.ZERO, n).rotation.z = 0.35
	var h := BoxMesh.new(); h.size = Vector3(0.022, 0.25, 0.022); form(h, st, Vector3(0.075, 0.13, 0), n)
	var f := BoxMesh.new(); f.size = Vector3(0.10, 0.045, 0.022); form(f, st, Vector3(0.115, 0.235, 0), n).rotation.z = -0.5
	return n

func ausklingen() -> void:
	if _aus < 0.0: _aus = 0.7

func _exit_tree() -> void:
	super._exit_tree(); SoundSys.resume_music()

func _process(dt: float) -> void:
	if _musik == null or vorfuehrung: return      # beim Vormachen in Zeitlupe passt die Musik nicht
	_musik.stream_paused = not GameState.is_playing()
	if _aus < 0.0: SoundSys.pause_music(); return
	_aus = maxf(0.0, _aus - dt); _musik.volume_db -= dt * 45.0
	if _aus <= 0.0: _musik.stop()

## Die Musik gibt den Takt vor: Läuft das Bild kurz schwer, rückt die Spielzeit sanft nach.
func _abgleich() -> void:
	if not _musik.playing:
		if zeit < 0.5 and _aus < 0.0: _musik.play(zeit)
		return
	var p: float = _musik.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	if absf(p - zeit) < 0.3: zeit = maxf(zeit, lerpf(zeit, p, 0.12))
	elif zeit < dauer - 1.0 and fmod(zeit, 1.0) < 0.05: _musik.seek(zeit)

func schritt(dt: float) -> void:
	if not vorfuehrung: _abgleich()
	var neu: int = clampi(roundi((zeiger.x * 0.5 + 0.5) * (PLATTEN - 1)), 0, PLATTEN - 1)
	if neu != wahl: wahl = neu; _hopp = 1.0; _seit = zeit
	_hopp = move_toward(_hopp, 0.0, dt * 4.5); _x = lerpf(_x, _px(wahl), minf(1.0, dt * 16.0))
	var schlag: float = zeit / DanceTakt.SCHLAG; var wippe: float = pow(1.0 - fmod(schlag, 1.0), 3.0)
	_tanz.position = Vector3(_x, 0.075 + 0.18 * sin(_hopp * PI), 0.0); _tanz.scale = Vector3(1.0 + 0.04 * wippe, 1.0 - 0.05 * wippe, 1.0 + 0.04 * wippe) * WorldRenderer3D.FERRET_MODEL_SCALE
	for i in PLATTEN:
		_blitz[i] = move_toward(float(_blitz[i]), 0.0, dt * 3.0)
		((_platten[i] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 0.05 + 0.18 * wippe + 1.6 * float(_blitz[i])
	_licht.light_energy = move_toward(_licht.light_energy, 0.0, dt * 3.0)
	for i in range(gezaehlt, mini(schritte.size(), gezaehlt + 6)):
		var s: Array = schritte[i]; var q: float = (float(s[0]) - zeit) / (FALL * DanceTakt.SCHLAG); var n: Node3D = _noten[i]
		n.visible = q < 1.0
		n.position = Vector3(_px(int(s[1])), 0.12 + HOCH * maxf(q, 0.0), 0.16); n.scale = Vector3.ONE * (1.0 if q > 0.12 else 1.25)
	if gezaehlt < schritte.size(): _werten(schritte[gezaehlt])
	if zeit >= dauer: fertig = true

func _werten(s: Array) -> void:
	var um: float = float(s[0]); var platte: int = int(s[1]); var w: float = FENSTER * minf(leicht, 1.6)
	if wahl == platte and absf(_seit - um) <= w:
		versatz = _seit - um; var genau: bool = absf(versatz) <= GENAU * minf(leicht, 1.6)
		punkte += 1.0 if genau else 0.75; folge += 1
		_wort = ("Schwungvoll!" if folge >= 8 else "Genau im Takt!") if genau else ("Etwas früh" if versatz < 0.0 else "Etwas spät")
		_blitz[platte] = 1.0; _licht.light_color = FARBEN[platte]; _licht.light_energy = 0.9 if genau else 0.4
		_konfetti.position = Vector3(_px(platte), 0.2, 0.1)
		if genau: _konfetti.restart()
	elif zeit < um + (0.0 if wahl == platte else w): return
	elif wahl == platte: punkte += 0.35; folge = 0; _wort = "Erst hüpfen, wenn die Note landet"      # stand schon länger da
	else: folge = 0; _wort = "Verpasst"
	(_noten[gezaehlt] as Node3D).visible = false; gezaehlt += 1
