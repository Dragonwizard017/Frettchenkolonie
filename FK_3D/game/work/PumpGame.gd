extends WorkGame
## Wasser an Pumpe, Turm, Reservoir, Wasserrad und Schleuse: im Takt pumpen. Volle, gleichmäßige Züge füllen die Eimer.

const GUT_VON: float = 0.50                     # so lange darf ein Zug dauern, damit der Druck hält
const GUT_BIS: float = 1.15
const RAND: float = 0.70
var zuege: int = 24
var gezogen: int = 0
var druck: float = 0.0
var geliefert: float = 0.0
var richtung: int = -1                          # dorthin muss der Schwengel als Nächstes: -1 unten, 1 oben
var _seit: float = 0.0
var _hebel: Node3D = null
var _strahl: MeshInstance3D = null
var _wasser: MeshInstance3D = null
var _nadel: Node3D = null
var _pfeil: MeshInstance3D = null
var _spritzer: CPUParticles3D = null
var _stand: float = 0.0
var _y: float = 0.0
var _wort: String = "Ganz hinunterdrücken"

func _init() -> void:
	blickpunkt = Vector3(0.05, 0.60, 0.0); feld_kamera = Vector3(0.0, 1.05, 1.95)

func hilfe() -> String: return "Maus auf und ab oder Pfeiltasten im Wechsel: ganz hinunter, ganz hinauf, nicht hetzen"
func meldung() -> String: return "%s   Druck %d %%" % [_wort, roundi(druck * 100.0)]
func verlauf() -> float: return maxf(zeit / dauer, float(gezogen) / zuege)
func guete() -> float: return clampf(geliefert / (zuege * 0.88), 0.0, 1.0)

func aufbauen() -> void:
	dauer = 30.0; zuege = maxi(8, roundi(24.0 * kurz))
	teil("Pumpe"); _hebel = teil("Schwengel"); _hebel.position = Vector3(0.0, 0.98, 0.0)
	var e: Node3D = teil("Zuber"); e.position = Vector3(0.42, 0.0, 0.10)
	var c := CylinderMesh.new(); c.top_radius = 0.175; c.bottom_radius = 0.165; c.height = 0.012
	_wasser = form(c, stoff(Color("4faedc"), 0.15), Vector3(0.42, 0.05, 0.10))
	var z := CylinderMesh.new(); z.top_radius = 0.026; z.bottom_radius = 0.034; z.height = 1.0; z.radial_segments = 10
	_strahl = form(z, stoff(Color("7ccbee"), 0.2), Vector3.ZERO)
	_nadel = Node3D.new(); _nadel.position = Vector3(0.0, 0.66, 0.155); add_child(_nadel)
	var n := BoxMesh.new(); n.size = Vector3(0.012, 0.075, 0.006); form(n, stoff(Color("cf4a3e"), 0.3), Vector3(0, 0.03, 0), _nadel)
	var k := PrismMesh.new(); k.size = Vector3(0.12, 0.10, 0.02); _pfeil = form(k, stoff(Color("ffd76a"), 0.9, true), Vector3.ZERO)
	_spritzer = funken(Color("8fd0f0"), Vector3(0.42, 0.24, 0.10), 16, 0.02); _spritzer.initial_velocity_max = 0.9

func schritt(dt: float) -> void:
	_seit += dt; _y = lerpf(_y, zeiger.y, minf(1.0, dt * 18.0))
	_hebel.rotation.z = -_y * 0.48                                       # der Griff liegt links: Zeiger hoch, Griff hoch
	druck = maxf(0.0, druck - dt * 0.22)
	if (richtung < 0 and zeiger.y <= -RAND) or (richtung > 0 and zeiger.y >= RAND): _zug()
	var fliesst: float = clampf(druck * 1.6, 0.0, 1.0)
	_strahl.visible = fliesst > 0.08; var y0: float = 0.70; var y1: float = 0.06 + 0.20 * _stand
	_strahl.position = Vector3(0.42, (y0 + y1) * 0.5, 0.10); _strahl.scale = Vector3(fliesst, y0 - y1, fliesst); _spritzer.emitting = fliesst > 0.3
	_wasser.position.y = 0.05 + 0.21 * _stand; _nadel.rotation.z = lerpf(1.9, -1.9, druck)
	_pfeil.position = Vector3(-0.62, 0.98 + 0.30 * richtung + 0.03 * sin(zeit * 8.0), 0.0); _pfeil.rotation.z = 0.0 if richtung > 0 else PI
	if gezogen >= zuege: fertig = true

func _zug() -> void:
	var t: float = _seit; _seit = 0.0; richtung = -richtung; gezogen += 1
	var weit: float = 0.12 * (leicht - 1.0)
	var q: float = clampf(1.0 - maxf(maxf(0.0, GUT_VON - weit - t) / 0.16, maxf(0.0, t - GUT_BIS - weit) / 0.35), 0.0, 1.0)
	if gezogen == 1: q = 1.0
	geliefert += q; druck = clampf(druck + 0.30 * q - 0.10 * (1.0 - q), 0.0, 1.0); _stand = fmod(geliefert / 6.0, 1.0)
	_wort = "Schöner Zug" if q > 0.8 else ("Zu hastig, sie zieht Luft" if t < GUT_VON else "Zu langsam, der Druck fällt")
	klang.emit("water" if q > 0.6 else "rustle", 1.4 if richtung > 0 else 1.1)
	if fmod(geliefert, 6.0) < 1.0 and geliefert >= 6.0 and q > 0.0: klang.emit("splash", 1.0)
