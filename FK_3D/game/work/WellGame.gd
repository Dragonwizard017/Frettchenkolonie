extends WorkGame
## Wasser: Eimer kurbeln. Je höher der Zeiger, desto schneller. Läuft ein Knoten über die Winde, ruckt es: dann langsam, sonst schwappt es über.

const WINDE: float = 1.16                       # Höhe der Winde
const SEIL: float = 2.7
const LANGSAM: float = 0.34                     # so schnell darf ein Knoten über die Winde
var anzahl: int = 5
var eimer: float = 0.0                          # Seil, das noch unten ist
var fuell: float = 1.0
var geliefert: float = 0.0
var tempo_jetzt: float = 0.0
var knoten: Array = []                          # Abstand zum Eimer
var _nr: int = 0
var _pause: float = 0.0
var _trommel: Node3D = null
var _eimer: Node3D = null
var _wasser: MeshInstance3D = null
var _seil: MeshInstance3D = null
var _perlen: Array = []
var _spritzer: CPUParticles3D = null
var _schwung: float = 0.0
var _laut: float = 0.0
var _wort: String = "Kurbeln!"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.74, 0.0); feld_kamera = Vector3(0.0, 1.30, 1.55)

func hilfe() -> String: return "Maus hoch oder Pfeil nach oben: schneller kurbeln. Bei jedem roten Knoten an der Winde langsam werden"
func meldung() -> String: return "%s   Eimer %d von %d, %d %% voll" % [_wort, mini(_nr + 1, anzahl), anzahl, roundi(fuell * 100.0)]
func verlauf() -> float: return maxf(zeit / dauer, float(_nr) / anzahl)
func guete() -> float: return clampf(geliefert / anzahl, 0.0, 1.0)

## Weg bis zum nächsten Knoten an der Winde
func naechster() -> float:
	var best: float = 9.0
	for k in knoten:
		var d: float = eimer - float(k)
		if d > 0.0: best = minf(best, d)
	return best

func unterbau() -> void: teil("Brunnenring")

func aufbauen() -> void:
	dauer = 30.0; anzahl = maxi(2, roundi(5.0 * kurz))
	if not am_haus: teil("Gestell")
	_trommel = teil("Trommel"); _trommel.position.y = WINDE
	_eimer = teil("Eimer")
	var d := CylinderMesh.new(); d.top_radius = 0.098; d.bottom_radius = 0.085; d.height = 0.012
	_wasser = form(d, stoff(Color("4faedc"), 0.15), Vector3.ZERO, _eimer)
	var s := CylinderMesh.new(); s.top_radius = 0.011; s.bottom_radius = 0.011; s.height = 1.0; s.radial_segments = 6
	_seil = form(s, stoff(Color("d8bc86")), Vector3.ZERO)
	_spritzer = funken(Color("8fd0f0"), Vector3.ZERO, 20, 0.024); _spritzer.one_shot = true; _spritzer.explosiveness = 0.9
	_neuer_eimer()

func _neuer_eimer() -> void:
	eimer = SEIL; fuell = 1.0; knoten = []
	for p in _perlen: (p as Node).queue_free()
	_perlen = []
	var k: float = zufall.randf_range(0.35, 0.55)
	while k < SEIL - 0.45:
		knoten.append(k); k += zufall.randf_range(0.6, 0.95)
		var b := SphereMesh.new(); b.radius = 0.036; b.height = 0.06; b.radial_segments = 10; b.rings = 5
		_perlen.append(form(b, stoff(Color("cf4a3e"), 0.25), Vector3.ZERO))

func schritt(dt: float) -> void:
	tempo_jetzt = lerpf(tempo_jetzt, maxf(0.0, zeiger.y) * 0.9, minf(1.0, dt * 9.0))
	_schwung = move_toward(_schwung, 0.0, dt * 0.9)
	if _pause > 0.0:
		_pause -= dt
		if _pause <= 0.0:
			if _nr >= anzahl: fertig = true
			else: _neuer_eimer()
		return
	var vor: float = eimer
	eimer -= tempo_jetzt * dt; _trommel.rotation.x -= tempo_jetzt * dt / 0.075
	_laut -= dt * tempo_jetzt
	if _laut <= 0.0 and tempo_jetzt > 0.05: _laut = 0.30; klang.emit("dig", 1.7)
	for k in knoten:
		if vor > float(k) and eimer <= float(k): _ruck()
	_zeigen()
	if eimer <= 0.34:
		_nr += 1; geliefert += fuell; _pause = 0.55; klang.emit("splash", 1.0)
		_wort = "Randvoll!" if fuell > 0.95 else "Ausgeleert"
		create_tween().tween_property(_eimer, "rotation:x", 1.9, 0.35)
		_spritzer.position = _eimer.position + Vector3(0, 0.05, 0.15); _spritzer.restart()

func _ruck() -> void:
	var zu_schnell: float = maxf(0.0, tempo_jetzt - LANGSAM * leicht)
	if zu_schnell <= 0.0:
		_wort = "Schön ruhig"; klang.emit("rustle", 1.2); return
	fuell = maxf(0.0, fuell - 0.12 - zu_schnell * 0.9); _schwung = minf(1.0, 0.4 + zu_schnell); _wort = "Es schwappt über!"
	klang.emit("splash", 1.4); _spritzer.position = Vector3(0, maxf(0.5, WINDE - eimer), 0.1); _spritzer.restart()

func _zeigen() -> void:
	var s: float = 0.16 * _schwung * sin(zeit * 9.0)
	_eimer.position = Vector3(s, WINDE - eimer, 0.0); _eimer.rotation = Vector3(0.0, 0.0, -s * 1.6)
	_wasser.position.y = lerpf(-0.17, -0.03, fuell); _wasser.visible = fuell > 0.02
	var unten: float = maxf(0.02, WINDE - eimer)
	_seil.position = Vector3(s * 0.5, (WINDE + unten) * 0.5, 0.0); _seil.scale = Vector3(1.0, WINDE - unten, 1.0)
	for i in _perlen.size():
		var y: float = WINDE - eimer + float(knoten[i])
		(_perlen[i] as Node3D).position = Vector3(s * (WINDE - y), y, 0.0); (_perlen[i] as Node3D).visible = y < WINDE and y > 0.02
