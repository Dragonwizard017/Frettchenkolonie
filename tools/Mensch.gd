extends "res://_t/Arbeit.gd"
## Spielt jede Fassung wie ein normaler Mensch: sieht alles verspätet, zielt ungenau, drückt manchmal zu früh oder zu spät.
## Zeigt, was zu schwer oder zu leicht ist und wie viel Rechenzeit ein Bild kostet. Aufruf: Mensch.tscn -- "" mensch [WARE ...]
## Menschen ahnen voraus, was kommt: Die Hand folgt deshalb nur wenig verspätet, der Druck streut um den richtigen Moment.
const ARTEN: Array = [["geübt", 0.08, 0.03, 0.05], ["normal", 0.15, 0.07, 0.11], ["neu", 0.25, 0.13, 0.20]]      # Name, Verzögerung der Hand in s, Zielfehler, Druck höchstens so viel zu spät

func _ready() -> void:
	Vormacher.aus = true; var dt: float = 1.0 / 60.0
	for i in 20:                                                         # wie im Spiel: Gegenstände vorher laden
		var t0: int = Time.get_ticks_usec(); var alle: bool = WorkGame.vorwaermen(); print("LADEN %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		if alle: break
	for wf in fassungen():
		var w: String = wf[0]
		var zeile: String = "%-14s" % ("%s@%d" % wf); var teuer: int = 0; var bilder: int = 0; var summe: int = 0; var wann: float = 0.0
		for a in ARTEN:
			var werte: Array = []; var lang: float = 0.0
			for lauf in 6:
				var g: WorkGame = WorkGame.neu(w, wf[1]); g.zufall.seed = 300 + lauf; add_child(g); g.starten(); _v = Vormacher.new(""); seed(lauf)
				var warte: Array = []; var z := Vector2.ZERO; var fehler_: Vector2 = Vector2.ZERO; var n: int = 0; var ruhe: float = 0.0; var gleich: float = -1.0
				while not g.fertig and n < 4000:
					n += 1; ruhe -= dt
					if n % 20 == 0: fehler_ = Vector2(randfn(0.0, a[2]), randfn(0.0, a[2])) * 0.6
					var tut: Array = gut(g, w)
					if w == "WATER" and wf[1] == 1: tut = [Vector2(0, 0.33 if g.naechster() < 0.16 + 0.9 * float(a[1]) else 1.0), false]      # sieht den Knoten kommen und bremst so viel früher, wie die Hand braucht
					warte.append(tut)
					var e: Array = [Vector2.ZERO, false]
					if warte.size() > int(float(a[1]) * (0.5 if w == "DANCE" else 1.0) / dt): e = warte.pop_front()
					var ziel: Vector2 = e[0] + (fehler_ if g.felder().x < 2 else Vector2.ZERO)
					z = g.einfangen(z + g.zum(g.einfangen(ziel)).limit_length(6.0 * dt)) if g.rund() else z.move_toward(ziel.clamp(-Vector2.ONE, Vector2.ONE), 6.0 * dt)
					if bool(warte[-1][1] if not warte.is_empty() else e[1]) and gleich < 0.0 and ruhe <= 0.0: gleich = randf() * float(a[3])
					var druck: bool = gleich >= 0.0 and gleich <= dt
					gleich = -1.0 if druck or gleich < 0.0 else gleich - dt
					if druck: ruhe = 0.16
					var t: int = Time.get_ticks_usec(); g.spielen(dt, z, druck); t = Time.get_ticks_usec() - t
					summe += t; bilder += 1
					if t > teuer: teuer = t; wann = g.zeit
				werte.append(g.guete()); lang = maxf(lang, g.zeit); g.free()
			var m: float = 0.0
			for x in werte: m += x / werte.size()
			zeile += "  %s %.2f (%.2f, %.0f s)" % [a[0], m, werte.min(), lang]
		print("MENSCH ", zeile, "  Bild %.2f ms, höchstens %.1f bei %.1f s" % [summe / 1000.0 / maxf(1.0, bilder), teuer / 1000.0, wann])
		await get_tree().process_frame
	WorkGame.kits_weg(); get_tree().quit()
