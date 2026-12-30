extends Fassung
## Pumpe auf Stufe 5: Die Dampfpumpe treibt ein Wasserriesenrad an. Mehr Wasser dreht es schneller. Halte jede Gondel genau am Steg an.
## Unter vollem Druck platzt manchmal wieder ein Rohr auf: [E], Flicken drauf, sonst fehlt dem Rad die Kraft.

const N: int = 6
const R: float = 0.52
const MITTE: Vector3 = Vector3(0.0, 0.98, 0.0)
const SCHRITT: float = TAU / 6.0
var weg: float = 0.0                            # so weit ist es bis zur nächsten Gondel
var v: float = 0.0
var _winkel: float = 0.0
var _halt: float = 0.0
var _rad: Node3D = null
var _gondeln: Array = []
var _drin: Array = []
var _wartet: Node3D = null
var _marke: MeshInstance3D = null
var _wasser: CPUParticles3D = null
var _laut: float = 0.0
var leck: bool = false
var _bis_leck: float = 5.0
var _spritz: CPUParticles3D = null
var _hebel: Node3D = null
const LECK: Vector3 = Vector3(0.98, 0.72, 0.12)

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.85, 0.0); feld_kamera = Vector3(0.0, 1.10, 2.30)

func titel() -> String: return "Wasserriesenrad"
func hilfe() -> String: return "Maus hoch oder Pfeil nach oben: mehr Wasser, das Rad dreht. Runter: bremsen. Jede Gondel genau am Steg anhalten. Spritzt das Rohr: [E]"
func anleitung() -> Dictionary: return {"x": false, "y": true, "e": true, "n": 1, "nach": 3.0, "t": 14.0, "v": 6.0, "s": [
	["s", "Neu: Die Dampfpumpe treibt ein Riesenrad an. Unten am Steg wartet ein Frettchenkind auf die nächste Gondel."],
	["m", "Nach oben: Das Wasser dreht das Rad. Nach unten: bremsen, sobald die Gondel am grünen Ring ist."],
	["e", "Spritzt das Rohr rechts, mit [E] schnell flicken. Sonst dreht sich das Rad nur halb so schnell."]]}

func aufbauen() -> void:
	dauer = 32.0; anzahl = menge(11, 3); _wort = "Bitte einsteigen!"; blick(Vector3(0.0, 1.05, 2.25), Vector3(0.0, 0.88, 0.0)); weg = SCHRITT
	_rad = teil("Riesenrad"); _rad.position = MITTE
	for s in [-1, 1]:
		var b: MeshInstance3D = quader(Vector3(0.05, 1.05, 0.05), Color("d9b25a"), Vector3(s * 0.20, 0.49, -0.10)); b.rotation.z = s * 0.38
	for i in N: _gondeln.append(teil("Gondel_%d" % (i % 3))); _drin.append(null)
	quader(Vector3(0.62, 0.16, 0.34), Color("b07b4a"), Vector3(-0.50, 0.08, 0.04)); quader(Vector3(0.66, 0.02, 0.36), Color("ddb27c"), Vector3(-0.50, 0.17, 0.04))
	_marke = ring(0.13, 0.012, Color("ffc15e"), MITTE + Vector3(0, -R - 0.21, 0.0))
	var rohr: MeshInstance3D = walze(0.05, 0.55, Color("b8794a"), MITTE + Vector3(0.86, 0.26, -0.05)); rohr.rotation.z = 1.2
	_wasser = funken(Color("8fd0f0"), MITTE + Vector3(0.60, 0.18, -0.03), 40, 0.024); _wasser.direction = Vector3(-0.6, -0.6, 0); _wasser.spread = 14.0; _wasser.emitting = true
	var p: Node3D = teil("Pumpe"); p.position = Vector3(1.12, 0.0, -0.15); p.scale = Vector3.ONE * 0.85; _hebel = teil("Schwengel"); _hebel.position = Vector3(1.12, 0.83, -0.15); _hebel.scale = Vector3.ONE * 0.85
	_spritz = funken(Color("a9dcf4"), LECK, 40, 0.028); _spritz.direction = Vector3(-0.3, 0.6, 1); _spritz.spread = 26.0
	_neu()

func _neu() -> void:
	_wartet = teil("Frettchenkind"); _wartet.position = Vector3(-0.80, 0.18, 0.06); _wartet.rotation.y = 0.9; aufploppen(_wartet, 0.25)

func schritt(dt: float) -> void:
	var nah: bool = absf(weg) < 0.30 * leicht and zeiger.y < -0.45                 # gebremst und fast am Steg: Die Gondel rastet weich ein
	if nah: weg = lerpf(weg, 0.0, minf(1.0, dt * 3.0))
	_bis_leck -= dt; _pause -= dt; _hebel.rotation.z = 0.4 * sin(zeit * (3.0 + 3.0 * v))
	if not leck and _bis_leck <= 0.0: leck = true; _spritz.emitting = true; _wort = "Das Rohr spritzt! [E]"; klang.emit("water", 1.9)
	if gedrueckt and _pause <= 0.0: _flicken()
	v = lerpf(v, (zeiger.y * 0.5 + 0.5) * 1.15 * (0.45 if leck else 1.0), minf(1.0, dt * 5.0)); _winkel += v * dt; weg -= v * dt; _rad.rotation.z = _winkel; _wasser.speed_scale = 0.3 + v
	for i in N:
		var a: float = _winkel - PI * 0.5 - i * SCHRITT; var g: Node3D = _gondeln[i]; g.position = MITTE + Vector3(cos(a), sin(a), 0) * R; g.rotation.z = -0.10 * v * sin(zeit * 3.0 + i)
	_laut -= dt * v
	if _laut <= 0.0 and v > 0.1: _laut = 0.8; klang.emit("water", 1.2)
	if _wartet != null: _wartet.position.y = 0.18 + 0.03 * absf(sin(zeit * 5.0))
	var gut: bool = absf(weg) < 0.13 * leicht; farbe(_marke, Color("7ddc7a") if gut else Color("ffc15e"))
	_halt = _halt + dt if absf(weg) < 0.30 * leicht and v < 0.25 else 0.0
	if _halt > 0.20: _einsteigen(clampf(1.0 - (absf(weg) - 0.13 * leicht) / 0.26, 0.3, 1.0))
	elif weg < -0.42: _wort = "Vorbei! Das Kind wartet weiter"; klang.emit("rustle", 0.8); _weiter()

func _flicken() -> void:
	_pause = 0.25
	if not leck: strafe(0.3); _wort = "Das Rohr ist dicht"; klang.emit("pick", 0.7); return
	leck = false; _spritz.emitting = false; _bis_leck = zufall.randf_range(4.5, 7.0) * leicht; _wort = "Dicht!"; klang.emit("anvil", 1.3); var n: Node3D = teil("Flicken"); n.position = LECK + Vector3(zufall.randf_range(-0.05, 0.05), zufall.randf_range(-0.06, 0.06), 0.0); aufploppen(n, 0.2)

func _weiter() -> void:
	weg += SCHRITT; nr += 1; _halt = 0.0
	if nr >= anzahl: fertig = true

func _einsteigen(q: float) -> void:
	var i: int = posmod(roundi((_winkel + weg) / SCHRITT), N); _punkte += q; _wort = "Juhu!" if q > 0.85 else "Mit einem großen Hüpfer"; klang.emit("bubble", 1.6 + 0.4 * q)
	if _drin[i] != null: wegwerfen(_drin[i], Vector3(0.75, -0.9, 0.25), 0.2, 0.5)
	var n: Node3D = _wartet; n.reparent(_gondeln[i]); n.scale = Vector3.ONE * 0.75; _drin[i] = n; werfen(n, Vector3(0, -0.17, 0), 0.10, 0.25); n.rotation = Vector3.ZERO
	_weiter()
	if not fertig: _neu()

func zug() -> Array: return [Vector2(0, -1.0 if weg < 0.05 else clampf(weg * 3.4, 0.12, 1.15) / 1.15 * 2.0 - 1.0), leck and _pause <= 0.0 and _bis_leck < -0.4]
