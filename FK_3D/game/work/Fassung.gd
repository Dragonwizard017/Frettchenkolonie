class_name Fassung
extends WorkGame
## Grundlage der Spielfassungen je Ausbaustufe (v16.47): Punkte, Fortschritt, Meldung und kleine Bauhelfer.

var anzahl: int = 10                            # so viel gibt es zu tun
var nr: int = 0                                 # so viel ist erledigt
var _punkte: float = 0.0
var _wort: String = ""
var _pause: float = 0.0                         # Sperre nach einem Druck
var _schluss: float = -1.0                      # >= 0: Schlussbild läuft

func meldung() -> String: return "%s   (%d von %d)" % [_wort, mini(nr + 1, anzahl), anzahl] if _schluss < 0.0 else _wort
func guete() -> float: return clampf(_punkte / maxf(1.0, anzahl), 0.0, 1.0)
func verlauf() -> float: return clampf(maxf(zeit / dauer, float(nr) / maxf(1.0, anzahl)), 0.0, 1.0)

func strafe(q: float = 0.25) -> void: _punkte = maxf(0.0, _punkte - q)

## Schlussbild: true, solange es läuft. Danach ist die Runde vorbei.
func abschluss(dt: float, sek: float) -> bool:
	if _schluss < 0.0: return false
	_schluss += dt
	if _schluss >= sek: fertig = true
	return true

func farbe(n: MeshInstance3D, c: Color, leuchten: float = -1.0) -> void: toenen(n, c, leuchten)

## Zeitring: zieht sich zusammen und wird im richtigen Moment grün
func zeitring(r: MeshInstance3D, bis: float, vorlauf: float, gut: float) -> void:
	r.visible = bis < vorlauf and bis > -gut * 1.6; r.scale = Vector3.ONE * (1.0 + 1.6 * maxf(0.0, bis) / vorlauf)
	farbe(r, Color("7ddc7a") if absf(bis) < gut else Color("ffc15e"))
