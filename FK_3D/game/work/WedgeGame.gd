extends WorkGame
## Stein: Keile setzen. Vier Keile stecken in der Naht. Immer den schlagen, der am weitesten heraussteht, und erst, wenn der Ring klein ist.

const KEILE: int = 4
const OBEN: float = 0.42
const TAKT: float = 0.95                        # so lange braucht der Ring für eine Runde
var bloecke: int = 2
var tiefe: Array = [0.0, 0.0, 0.0, 0.0]         # 1 = ganz im Stein
var wahl: int = 0
var geschafft: float = 0.0                      # fertige Blöcke
var spruenge: int = 0
var _block: Node3D = null
var _keile: Array = []
var _ring: MeshInstance3D = null
var _hammer: Node3D = null
var _hieb: float = 0.0
var _pause: float = 0.0
var _staub: CPUParticles3D = null
var _risse: Array = []
var _wort: String = "Alle Keile gleich tief"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.36, 0.0); feld_kamera = Vector3(0.0, 1.20, 1.15)

func felder() -> Vector2i: return Vector2i(KEILE, 0)
func hilfe() -> String: return "Maus oder Pfeiltasten: Keil wählen. [E]: schlagen, wenn der Ring klein ist. Den höchsten Keil zuerst"
func meldung() -> String: return _wort
func verlauf() -> float: return maxf(zeit / dauer, _fortschritt())
func guete() -> float: return clampf(_fortschritt() - 0.10 * spruenge, 0.0, 1.0)

func _fortschritt() -> float:
	var t: float = 0.0
	for d in tiefe: t += float(d) / KEILE
	return minf(1.0, (geschafft + t) / bloecke)

func kraft() -> float: return 1.0 - absf(sin(zeit * PI / TAKT))
func _x(i: int) -> float: return (i - 1.5) * 0.22

func aufbauen() -> void:
	dauer = 28.0; bloecke = maxi(1, roundi(2.0 * kurz))
	_ring = ring(0.09, 0.012, Color("ffc15e"), Vector3.ZERO)
	_hammer = teil("Faeustel")
	_staub = funken(Color("d8d0c4"), Vector3.ZERO, 18, 0.025); _staub.one_shot = true; _staub.explosiveness = 0.95
	_neuer_block()

func _neuer_block() -> void:
	tiefe = [0.0, 0.0, 0.0, 0.0]
	_block = Node3D.new(); add_child(_block)
	for s in [-1.0, 1.0]:
		var h: Node3D = teil("Blockhaelfte", _block); h.rotation.y = 0.0 if s > 0.0 else PI
	_keile = []; _risse = []
	for i in KEILE:
		var k: Node3D = teil("Keil", _block); _keile.append(k)
	_block.position.x = -1.5
	create_tween().tween_property(_block, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pause = 0.4

func schritt(dt: float) -> void:
	wahl = clampi(roundi((zeiger.x + 1.0) * 0.5 * (KEILE - 1)), 0, KEILE - 1)
	_pause -= dt; _hieb = move_toward(_hieb, 0.0, dt * 4.0)
	for i in _keile.size(): (_keile[i] as Node3D).position = Vector3(_x(i), _hoehe(i), 0.0)
	var k: float = kraft()
	_ring.visible = _block != null
	_ring.position = Vector3(_x(wahl), _hoehe(wahl) + 0.13, 0.0); _ring.scale = Vector3.ONE * lerpf(2.0, 0.65, k)
	((_ring.material_override) as StandardMaterial3D).albedo_color = Color("71b6e8").lerp(Color("ffc15e"), smoothstep(0.55, 0.8, k))
	_hammer.position = _hammer.position.lerp(Vector3(_x(wahl) + 0.02, _hoehe(wahl) + 0.42 - 0.27 * sin(_hieb * PI), 0.0), minf(1.0, dt * 18.0))
	_hammer.rotation = Vector3(0.0, -0.5, 0.45 - 0.45 * sin(_hieb * PI))
	if gedrueckt and _pause <= 0.0 and _block != null: _schlagen(k)

func _hoehe(i: int) -> float: return OBEN + 0.02 - 0.115 * float(tiefe[i])

func _schlagen(k: float) -> void:
	_hieb = 1.0; _pause = 0.3
	var hoch: float = 1.0
	for d in tiefe: hoch = minf(hoch, float(d))
	var stark: float = clampf((k - 0.15) / 0.55 * leicht, 0.0, 1.0)
	_staub.position = Vector3(_x(wahl), OBEN + 0.06, 0.0); _staub.restart()
	if float(tiefe[wahl]) - hoch > 0.30:                                # zu ungleich: der Stein reißt falsch
		spruenge += 1; _wort = "Zu ungleich, der Stein reißt!"; klang.emit("pick", 0.55); _sprung(); return
	tiefe[wahl] = minf(1.0, float(tiefe[wahl]) + 0.34 * stark)
	klang.emit("pick", 0.75 + 0.12 * wahl + 0.35 * float(tiefe[wahl]))
	_wort = "Voller Schlag!" if stark > 0.85 else ("Etwas zu früh oder zu spät" if stark > 0.3 else "Kaum getroffen, warte auf den kleinen Ring")
	for d in tiefe:
		if float(d) < 0.995: return
	geschafft += 1.0; tiefe = [0.0, 0.0, 0.0, 0.0]; _wort = "Sauber gespalten!"; klang.emit("chop", 0.6); _teilen()

func _sprung() -> void:
	var b := BoxMesh.new(); b.size = Vector3(0.012, 0.006, zufall.randf_range(0.14, 0.2))
	var n: MeshInstance3D = form(b, stoff(Color("3b3638")), Vector3(_x(wahl) + 0.06, OBEN + 0.003, 0.12 * (1.0 if _risse.size() % 2 == 0 else -1.0)), _block)
	n.rotation.y = zufall.randf_range(-0.7, 0.7); _risse.append(n)

func _teilen() -> void:
	var alt: Node3D = _block; _block = null; _keile = []
	var tw: Tween = create_tween()
	tw.tween_property(alt.get_child(0), "position:z", 0.22, 0.3); tw.parallel().tween_property(alt.get_child(1), "position:z", -0.22, 0.3)
	tw.tween_property(alt, "position:x", 1.9, 0.45); tw.tween_callback(alt.queue_free)
	if geschafft >= bloecke: fertig = true
	else: _neuer_block()
