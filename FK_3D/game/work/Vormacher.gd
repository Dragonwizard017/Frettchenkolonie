class_name Vormacher
extends RefCounted
## Macht jedes Minispiel in Zeitlupe vor (v16.41). Gespielt wird das echte Spiel mit einem geübten Spieler (zug), derselbe prüft
## in tools/Arbeit.gd, ob jedes Spiel zu schaffen ist. Vor jedem wichtigen Druck bleibt die Zeit stehen, damit man den Moment sieht.
## Beim ersten Mal von selbst, danach jederzeit mit [H]. Gemerkt wird das in user://tutorial.cfg (TutorialManager).

const LUPE: float = 0.5                         # so schnell läuft die Vorführung
const HALT: float = 0.9                         # so lange steht die Zeit vor dem Druck
const NACH: float = 0.9                         # Spielzeit nach dem letzten Druck, damit man sieht, was passiert ist ("nach" in der Anleitung: länger)

static var aus: bool = false                    # Tests spielen ohne Vorführung

var ware: String = ""
var reib: float = 0.10                          # Polieren: so weit hin und her
var zeiger: Vector2 = Vector2.ZERO
var fertig: bool = false
var art: String = "s"                           # was gerade zu sehen ist: s = schauen, m = bewegen, e = drücken
var halt: float = 0.0                           # > 0: Zeit steht, gleich wird gedrückt
var druecke: int = 0
var sprung: Vector2 = Vector2.INF              # Tanzen, Rangieren: wohin zuletzt gezielt wurde
var _nach: float = -1.0
var _ruhig: float = 0.0
var _kandidaten: Array = []
var _kl: int = 0

func _init(w: String) -> void: ware = w

## Muss diese Ware noch gezeigt werden?
static func noetig(w: String) -> bool:
	if aus: return false
	return not TutorialManager.is_done("spiel_" + w)

static func gesehen(w: String) -> void: TutorialManager.mark_done("spiel_" + w)

## Der Spieler drückt bei „Jetzt!“ mit: gleich weiter, statt die Pause abzuwarten
func mitmachen() -> void:
	if halt > 0.0: halt = 0.0001

## Ein Bild weiter. Das Spiel bekommt nur Zeiger und Druck, genau wie von einem Menschen.
func schritt(g: WorkGame, dt: float) -> void:
	if fertig: return
	var a: Dictionary = g.anleitung()
	if halt > 0.0:
		halt -= dt
		if halt > 0.0: return
		druecke += 1; g.spielen(dt * LUPE, zeiger, bool(a["e"]))
		if sprung != Vector2.INF: zeiger = sprung; g.spielen(dt * LUPE, zeiger, false)
	else:
		var z: Array = zug(g); var hin: Vector2 = g.einfangen(z[0]); g.zeiger = zeiger
		if bool(a.get("sprung", false)):                                 # hier zählt der Moment der Bewegung: erst anhalten, dann hüpfen
			if hin.distance_to(zeiger) > 0.05: sprung = hin; halt = HALT; art = "m"; return
		var weg: Vector2 = g.zum(hin).limit_length(float(a.get("v", 4.0)) * dt * LUPE); zeiger = g.einfangen(zeiger + weg)
		_ruhig = 0.0 if weg.length() > 0.002 else _ruhig + dt
		art = "m" if _ruhig < 0.15 else "s"
		if bool(z[1]) and bool(a["e"]) and g.zum(hin).length() - weg.length() < 0.12: halt = HALT if druecke < 4 else HALT * 0.4; art = "e"; return
		g.spielen(dt * LUPE, zeiger, false)
	if g.fertig or g.zeit >= float(a.get("t", 14.0)): fertig = true
	elif druecke >= int(a.get("n", 3)) and (bool(a["e"]) or bool(a.get("sprung", false))):
		if _nach < 0.0: _nach = g.zeit
		elif g.zeit - _nach >= float(a.get("nach", NACH)): fertig = true

## Was ein geübter Spieler jetzt tut: [Zeiger, Druck]
func zug(g: WorkGame) -> Array:
	var eigen: Array = g.zug()
	if not eigen.is_empty(): return eigen
	match ware:
		"PLANKS": return [Vector2(-g.linie(g._s + 0.05) / g.WEG, 0), false]
		"STEW":
			if g.ruehren < 1.0 or g.hitze > 0.55: return [Vector2(cos(g.zeit * 7.0), 0.4 + 0.5 * sin(g.zeit * 7.0)), false]
			return [Vector2(g.gesucht / 2.0 - 1.0, -0.8), g.wahl == g.gesucht]
		"BREAD":
			if g.phase == 0: return [Vector2.ZERO, g._t >= g.TAKT and not g._getroffen]
			var b: int = 0
			var m: float = -1.0
			for i in 3:
				if not g.draussen[i] and float(g.braeune[i]) > m:
					m = g.braeune[i]; b = i
			return [Vector2((b - 1) / 1.5, 0), g.wahl == b and m >= 1.0]
		"COOKED_MEAT": return [Vector2(clampf((2.5 - g.drehung) * 0.7, -1, 1), 0), false]
		"FOOD":
			for i in 3:
				if g.frucht >= 0 and g.braucht(i, g.frucht): return [Vector2((i - 1) / 1.5, 0), g.wahl == i and fmod(g.zeit, 0.5) < 0.1]
			return [Vector2.ZERO, false]
		"IRON":
			if g.klopfer != _kl:                                         # aus dem Klang schließen, wo es noch sein kann
				_kl = g.klopfer
				if g._wort == "Erz gefunden!": _kandidaten = []
				else: _kandidaten = _kandidaten.filter(func(q): return absf((Vector2(q) - Vector2(g.wahl)).length() - g.letzte) < 0.45)
			if _kandidaten.is_empty():
				for x in 5:
					for y in 3: _kandidaten.append(Vector2i(x, y))
			var z: Vector2i = _kandidaten[_kandidaten.size() / 2]
			return [Vector2(z.x / 2.0 - 1.0, 1.0 - z.y), g.wahl == z and fmod(g.zeit, 0.7) < 0.05]
		"WOOD": return [g.dreh_ziel(wrapf(-g._riss - g.drehsumme, -PI * 0.5, PI * 0.5)), g._klotz != null and g._pause <= 0.0 and g.abweichung() < 0.05]
		"STONE":
			var hoch: int = 0
			for i in g.KEILE:
				if g.tiefe[i] < g.tiefe[hoch] - 0.01: hoch = i
			return [Vector2(hoch / 1.5 - 1.0, 0), g.wahl == hoch and g.kraft() > 0.8]
		"BERRIES":
			var naechste: float = 9.0; var x: float = 0.0
			for b in g.fallend:
				if b["reif"] and float(b["y"]) + float(b["warten"]) < naechste: naechste = float(b["y"]) + float(b["warten"]); x = b["x"]
			return [Vector2(x / g.WEIT, 0), false]
		"WATER": return [Vector2(0, 0.33 if g.naechster() < 0.16 else 1.0), false]
		"TOOLS": return [Vector2(g.heiss / 2.0 - 1.0 if g.heiss >= 0 else 0.0, 0), g.wahl == g.heiss and g.hitze < 0.8]
		"SCIENCE": return [Vector2(g.folge[g.stelle] / 1.5 - 1.0, 0) if not g.zeigt and g.stelle < g.folge.size() else Vector2.ZERO,
			not g.zeigt and g.stelle < g.folge.size() and g.wahl == g.folge[g.stelle] and fmod(g.zeit, 0.5) < 0.05]
		"BUILD": return [Vector2(g.luecke / 0.62, 0), g._balken != null and g._faellt < 0.0 and absf(g.balken_x() - g.luecke) < 0.015 and absf(g._pv) < 0.25]
		"WHEAT":
			var w: float = g._mittel()
			return [Vector2((g.landet if g.fliegt() else 0.0) / g.WEIT, 0), g.bereit() and w > g.GUT_VON + 0.02 and w < g.GUT_BIS - 0.03]
		"MEAT":
			var s: Dictionary = g.scheiben[(g.geschossen * 2) % 3]; var z: Vector2 = Vector2(float(s["x"]), g.wo(s, 0.0).y)      # in der Mitte abwarten, bis sie vorbeischwingt
			return [Vector2(z.x / g.WEIT, (z.y - g.TIEF) / (g.HOCH - g.TIEF) * 2.0 - 1.0), g.bereit() and g.unruhe < 0.12 and g.wo(s, g.FLUG).distance_to(g.ziel()) < 0.09]
		"PUMP": return [Vector2(0, clampf(sin(g.zeit * 4.0) * 1.15, -1, 1)), false]
		"PACK":
			if g.waren.is_empty(): return [Vector2.ZERO, false]
			var best: int = 0; var wert: int = 999
			for s in g.felder().x:
				var l: Vector2i = g.lage(s, g.breite()); var q: int = l.y * 6 + l.x * 4 + (100 if l.x >= g.REIHEN else 0)
				if q < wert: wert = q; best = s
			return [Vector2(best * 2.0 / maxf(1.0, g.felder().x - 1) - 1.0, 0), g._faellt < 0.0 and g.wahl() == best]
		"DANCE":
			var n: Array = g.dran()
			return [Vector2(int(n[1]) / 1.5 - 1.0, 0) if not n.is_empty() and g.zeit >= float(n[0]) - 0.05 else g.zeiger, false]
		"BATH": return [Vector2(clampf((g.wunsch + (g.wunsch - g.warm) * 1.5) * 2.0 - 1.0, -1, 1), 0), false]
		"STAMP": return [Vector2(g.passend() / 1.5 - 1.0, 0) if g._antrag != null else g.zeiger, g.bereit() and g._liegt > 0.14 and g.wahl == g.passend() and absf(g._px(g.wahl) - g._x) < 0.03]
		"BEETE":
			var hin: int = g.wahl; var best: float = -1.0
			for i in g.N:
				var not_: float = (4.0 if g.reif(i) else 0.0) + (3.0 if g.kraut[i] else 0.0) + maxf(0.0, 0.5 - float(g.feuchte[i])) * 4.0 + (1.0 - float(g.feuchte[i])) * 0.3 + (2.5 if i == g.wahl and float(g.feuchte[i]) < 0.65 else 0.0)      # erst fertig gießen, dann weiter
				if not_ > best: best = not_; hin = i
			return [g.zeiger_fuer(hin), g.wahl == hin and (g.reif(hin) or g.kraut[hin])]
		"SCOUT": return [g.zeiger_fuer(g.ort) if g.sichtbar else g.zeiger, false]
		"COAL":
			var hin: float = 0.0; var eilig: float = -9.0
			for l in g.loren:
				for i in 3:
					var drin: int = l["f"][i]
					for k in g.fallend:
						if absf(float(l["x"]) + (i - 1) * g.FACH + float(l["v"]) * float(k["t"]) - float(k["x"])) < 0.12: drin += 1
					var v: float = g.vorhalt(l, i)
					if drin < g.VOLL and absf(v) < g.WEIT and v > eilig: eilig = v; hin = v      # was am weitesten rechts ist, muss zuerst voll werden
			return [Vector2(hin / g.WEIT, 0), eilig > -9.0 and g.bereit() and absf(g.rutsche_x() - hin) < 0.035]
		"IRON_BARS":
			var rest: float = g.strich - g.stand
			return [Vector2(clampf(0.22 + rest * 6.0, 0.0, 1.0) if rest > 0.012 and g.bereit() else -1.0, 0), false]
		"STEEL":
			var i: int = 0
			for k in g.N:
				if float(g.hitze[k]) - float(g.mitte[k]) < float(g.hitze[i]) - float(g.mitte[i]): i = k
			return [Vector2(i - 1.0, 0), g.wahl == i and float(g.hitze[i]) < float(g.mitte[i]) - 0.07]
		"MACHINES": return [Vector2(g.passend() / 1.5 - 1.0, 0) if g.passend() >= 0 else g.zeiger, g.bereit() and g.wahl == g.passend() and fmod(g.zeit, 0.8) < 0.05]
		"DYNAMITE":
			if g.ladung <= 0.0: return [g.zeiger_fuer(Vector2(g.FASS_X, 0.55 if g.ort.x < -0.7 else 0.86)), false]
			var x: float = float(g.HUELSEN[g.huelse])
			var z: Vector2 = Vector2(x, 0.40) if g.ort.x > 0.30 else Vector2(0.35, 0.74) if g.ort.y > 0.69 else Vector2(g.ort.x + 0.12, 0.74)
			return [g.zeiger_fuer(g.ort + (z - g.ort).limit_length(0.075)), false]      # nie schneller als 0,8 m/s
		"HIDE": return [Vector2(g.stelle() - 1.0, 0), g.phase == "raten" and g.wahl == g.stelle()]
		"SEED":                                                          # vorausrechnen, wo der Samen landet, und gegenhalten
			if not g.fliegt: return [Vector2.ZERO, false]
			return [Vector2(clampf(((g.topf_x(g.ziel) - g.x) * 4.0 - g._vx * 0.6 - g.wind) / g.SCHUB, -1, 1), 0), false]
		"CRADLE": return [Vector2.ZERO, g.moment() and g.weite < 0.29]
		"SPOT": return [g.zeiger_fuer(g.ort), g.kunst > 0.0 and g.kunst < 0.9 and not g._geworfen]
		"STARS": return [g.zeiger_fuer(g.sterne[g.weg]) if g.weg < g.laenge else g.zeiger, g.bereit() and g.nah == g.weg and fmod(g.zeit, 0.7) < 0.05]
		"PLAN":
			for i in g.loesung:
				if not (g.loesung[i] as Array).has(g.dreh[i]): return [g.zeiger_fuer(i), g.bereit() and g.wahl == i and fmod(g.zeit, 0.45) < 0.05]
			return [g.zeiger, false]
		"SHUNT": return [Vector2(0, 1.0 - g.naechster()) if g.naechster() >= 0 else g.zeiger, false]
		"RINGS": return [Vector2(float(g.PFLOECKE[g.ziel].x) / g.WEIT, 0), g.bereit() and g.fall().distance_to(g.PFLOECKE[g.ziel]) < 0.06]
		"CANDLE":
			if g.ziel >= 0: return [Vector2(g.ziel / 2.0 - 1.0, 0), false]
			var aus: int = g.brennt.find(false)
			return [Vector2(aus / 2.0 - 1.0, 0) if aus >= 0 else g.zeiger, aus >= 0 and g.wahl == aus]
		"POLISH":
			if g.flecken.is_empty(): return [g.zeiger, false]
			var f: Dictionary = g.flecken[0]
			for k in g.flecken:
				if float(k["rest"]) < float(f["rest"]): f = k
			return [g.zeiger_fuer((f["p"] as Vector2) + Vector2(reib * sin(g.zeit * 14.0), 0.0)), false]
		"SLUICE":
			var h: float = g.soll
			var t: float = sqrt(clampf(0.36 * g.bedarf * h / (1.7 * (g.OBERWASSER - h)) + (h - g.stand) * 3.0, 0.0, 1.0))
			return [Vector2(0, t * 2.0 - 1.0), false]
	return [Vector2.ZERO, false]
