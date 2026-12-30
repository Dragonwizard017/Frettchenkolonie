extends Node
## Minispiele am Arbeitsplatz (v16.26): spielt jedes Spiel gut, planlos und gar nicht, prüft Ertrag, Verbrauch, volles Lager und Kolonie.
## Ohne Bild:  godot --headless ... res://_t/Arbeit.tscn
## Mit Bildern: godot ... res://_t/Arbeit.tscn -- <ordner/> <WARE> [film]
var fehler: int = 0
var ordner: String = ""
var film: bool = false
var nur_los: bool = false                       # _im_raum: nur hineingehen und anfangen
var nr: int = 0
var gc: Node = null
var _v: Vormacher = Vormacher.new("")

func ok(c: bool, was: String) -> void:
	print(("[ok]   " if c else "[FAIL] ") + was)
	if not c: fehler += 1

func bild(n: String) -> void:
	get_viewport().disable_3d = false                                    # zwischen den Bildern nicht zeichnen: viel schneller
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(ordner + n + ".jpg", 0.93)
	get_viewport().disable_3d = not film

## Ein geübter Spieler: derselbe, der im Spiel die Minispiele vormacht
func gut(g: WorkGame, ware: String) -> Array:
	_v.ware = ware; _v.reib = 0.045 if ordner == "" else 0.10
	return _v.zug(g)

func planlos(g: WorkGame) -> Array: return [Vector2(sin(g.zeit * 1.7), cos(g.zeit * 2.3)), randf() < 0.05]

func _ready() -> void:
	Vormacher.aus = true                                                 # _vormachen() prüft die Anleitungen einzeln
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: ordner = a[0]
	film = a.size() > 2 and a[2] == "film"
	await get_tree().process_frame
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 10: await get_tree().process_frame
	gc = main.get("_game_ctrl")
	if main.get("_intro") != null: main.get("_intro").skip()
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); gc.call("bootstrap_test_colony")
	for i in 5: await get_tree().process_frame
	DayNight.time = DayNight.day_length * 0.3
	if ordner == "" and (a.size() < 2 or a[1] == "regeln"): await _regeln()
	if a.size() > 1 and a[1] == "vormachen": await _vormachen(); await _anleitung_im_raum(); print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0); return
	if a.size() > 1 and a[1] == "fassungen": await _fassungen_im_raum(); print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0); return
	if ordner == "" and a.size() < 2: await _fassungen_im_raum()
	if ordner == "" and a.size() < 2: await _vormachen(); await _anleitung_im_raum()
	GameState.dev_unlimited_storage = true
	for r in ResourceSys.resources: ResourceSys.resources[r] = maxf(200.0, ResourceSys.resources[r])
	if WorkRewards.baustelle(BuildingSys.buildings[0]) == null: baugrube()
	var nr: int = -1                                                       # "2/4" = nur das zweite Viertel der Räume, so laufen mehrere nebeneinander
	for id in InteriorData.WAREN:
		for w in InteriorData.WAREN[id]:
			nr += 1
			if a.size() < 2 or str(w) in a[1].split(",") or ("/" in a[1] and not a[1].begins_with("h/") and nr % int(a[1].get_slice("/", 1)) == int(a[1].get_slice("/", 0)) - 1): await _im_raum(str(id), str(w))
	if a.size() < 2 or a[1].begins_with("WATER_brunnen"): await _am_brunnen(int(a[1].get_slice("@", 1)) if a.size() > 1 and "@" in a[1] else 0)
	var hr: int = -1
	for id in InteriorData.AM_HAUS:
		if id == "WELL": continue
		hr += 1
		if a.size() < 2 or ("haus_" + id) in a[1].get_slice("@", 0).split(",") or ("h/" in a[1] and hr % int(a[1].get_slice("/", 2)) == int(a[1].get_slice("/", 1)) - 1): await _am_haus(id, int(a[1].get_slice("@", 1)) if a.size() > 1 and "@" in a[1] else 0)
	for w in ["WOOD", "STONE", "BERRIES", "WATER", "IRON", "BUILD"]:
		if a.size() < 2 or (w + "_draussen") in a[1].split(","): await _draussen(w)
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

func haus(id: String) -> BuildingEntity:
	var im: InteriorManager = gc.innen
	for e in BuildingSys.buildings:
		if (e as BuildingEntity).aussehen == id and im.freie_seite(e) != Vector2i.ZERO: return e
	for x in range(3, gc.world_gen.w - 3):                                  # zugebaut: eines daneben stellen
		for y in range(3, gc.world_gen.h - 3):
			var k: Dictionary = gc.world[x][y]
			if k.get("building") != null or str(k.get("biome", "")) == "WATER" or k.get("resource_node") != null: continue
			var b: BuildingEntity = BuildingSys.build_free(id, x, y, gc.world)
			if b == null: continue
			gc.renderer.add_building(b); return b
	return null

# ── Regeln ohne Raum ────────────────────────────────────────────────────────
## Alle Spiele in allen Fassungen: [Ware, Stufe]. Zweites Wort auf der Befehlszeile: nur diese Waren
func fassungen() -> Array:
	var aus: Array = []; var a := OS.get_cmdline_user_args(); var nur: PackedStringArray = a[2].split(",") if a.size() > 2 and a[2] != "film" else PackedStringArray()
	for w in WorkGame.SPIELE:
		if not nur.is_empty() and not w in nur: continue
		aus.append([w, 1])
		for f in WorkGame.FASSUNGEN.get(w, {}): aus.append([w, int(f)])
	return aus

func _regeln() -> void:
	for id in InteriorData.RAUM: ok(InteriorData.WAREN.has(id), "%s hat mindestens ein Spiel" % id)
	for wf in fassungen():
		var w: String = wf[0]; var name_: String = "%s@%d" % wf
		var werte: Dictionary = {}
		for art in ["gut", "planlos", "nichts"]:
			var summe: float = 0.0
			for lauf in 3:
				var g: WorkGame = WorkGame.neu(w, wf[1]); g.zufall.seed = 100 + lauf; add_child(g); g.starten()
				_v = Vormacher.new(""); seed(lauf)
				var n: int = 0
				while not g.fertig and n < 4000:
					n += 1
					var e: Array = gut(g, w) if art == "gut" else (planlos(g) if art == "planlos" else [Vector2.ZERO, false])
					g.spielen(1.0 / 30.0, e[0], e[1])
				if lauf == 0: ok(g.fertig and g.zeit < 40.0, "%s (%s) endet nach %.0f s" % [name_, art, g.zeit])
				summe += g.guete() / 3.0; g.queue_free()
			werte[art] = summe
			await get_tree().process_frame
		ok(float(werte["gut"]) > 0.8, "%s: Könner schaffen %.2f" % [name_, werte["gut"]])
		ok(float(werte["planlos"]) < 0.6 and float(werte["nichts"]) < 0.45, "%s: planlos %.2f, nichts tun %.2f" % [name_, werte["planlos"], werte["nichts"]])
	_ertrag()

## Anleitungen (v16.41): Jedes Spiel macht sich vor. Es darf nur zeigen, was die Tafel ankündigt, und muss dabei selbst gut spielen.
func _vormachen() -> void:
	for wf in fassungen():
		var w: String = wf[0]; var name_: String = "%s@%d" % wf; var probe: WorkGame = WorkGame.neu(w, wf[1])
		ok(not probe.anleitung().is_empty() and (wf[1] == 1 or (probe.titel() != WorkGame.TAETIGKEIT[w] and probe.anleitung() != WorkAnleitung.ALLE[w])), "%s hat eine eigene Anleitung" % name_)
		var a: Dictionary = probe.anleitung(); probe.free(); var schlecht: Array = []; var lang: float = 0.0; var kurz_: float = 99.0; var arten: Dictionary = {}; var werte: Array = []
		for lauf in 4:
			var g: WorkGame = WorkGame.neu(w, wf[1]); g.zufall.seed = 500 + lauf; g.vorfuehrung = true; add_child(g); g.starten(); seed(lauf)
			var letzter: float = -9.0; var gezaehlt: int = 0; var leer: int = 0; var da: Vector2 = Vector2.INF
			var v := Vormacher.new(w); var t: float = 0.0; var vor: Vector2 = Vector2.ZERO; var wege: Vector2 = Vector2.ZERO
			while not v.fertig and t < 60.0:
				t += 1.0 / 60.0; v.schritt(g, 1.0 / 60.0); arten[v.art] = true
				wege += (v.zeiger - vor).abs(); vor = v.zeiger
				if v.druecke != gezaehlt:
					gezaehlt = v.druecke
					if g.zeit - letzter < 0.12 and v.zeiger.distance_to(da) < 0.05: leer += 1
					letzter = g.zeit; da = v.zeiger
			if leer > 0: schlecht.append("%d Drücke ins Leere" % leer)
			if not a["e"] and not a.has("sprung") and w != "COOKED_MEAT" and g.guete() < 0.45: schlecht.append("spielt selbst schlecht")
			if wege.x > 0.2 and not a["x"]: schlecht.append("bewegt nach links und rechts")
			if wege.y > 0.2 and not a["y"]: schlecht.append("bewegt auf und ab")
			if (a["x"] or a["y"]) and wege.length() < 0.2: schlecht.append("bewegt sich nicht")
			if a["e"] and v.druecke == 0 and w != "CANDLE": schlecht.append("drückt nie")
			if not v.fertig: schlecht.append("hört nicht auf")
			lang = maxf(lang, t); kurz_ = minf(kurz_, t); werte.append("%.2f/%d" % [g.guete(), v.druecke]); g.queue_free()
		for s in a["s"]:
			if s[0] == "e" and not a["e"]: schlecht.append("Schritt mit E, der nie kommt")
		ok(schlecht.is_empty() and kurz_ > 5.0 and lang < 40.0, "%s: Vormachen passt zur Tafel (%.0f bis %.0f s, Können/Drücke %s) %s" % [name_, kurz_, lang, " ".join(werte), ", ".join(schlecht)])
		await get_tree().process_frame

## Anleitung im echten Raum: kommt beim ersten Mal, [E] macht bei „Jetzt!“ mit, [H] überspringt und zeigt noch einmal, gebucht wird dabei nichts
func _anleitung_im_raum() -> void:
	TutorialManager.reset_spiele(); Vormacher.aus = false; GameState.dev_unlimited_storage = true
	var im: InteriorManager = gc.innen; var gebucht: Array = [0]; var zaehl: Callable = func(_a, _b, _c): gebucht[0] += 1
	im.fertig_gearbeitet.connect(zaehl)
	_auf_stufe(haus("LUMBERJACK"), 1)                                     # auf Stufe 5 schlägt der Dampfhammer von selbst, dort gibt es kein „Jetzt!“
	await _hin_und_los("LUMBERJACK", "WOOD")
	ok(im._vormacher != null and im._lehrer.visible and im.spiel.vorfuehrung, "Anleitung: kommt beim ersten Mal")
	for i in 1500:
		await get_tree().process_frame
		if im._vormacher != null and im._vormacher.halt > 0.3: break
	var vor: int = im._vormacher.druecke; taste(KEY_E); await get_tree().process_frame; await get_tree().process_frame
	ok(im._vormacher != null and im._vormacher.druecke == vor + 1, "Anleitung: E bei „Jetzt!“ macht mit und bricht nicht ab")
	var alt: WorkGame = im.spiel; taste(KEY_H); await get_tree().process_frame; await get_tree().process_frame
	ok(im._vormacher == null and im.spiel != alt and not im.spiel.vorfuehrung and im._lehrer.visible and TutorialManager.is_done("spiel_" + im.spiel.merkname()), "Anleitung: H überspringt, frisches Spiel, Tafel bleibt")
	ok(im.raum.find_children("*", "WorkGame", true, false).size() <= 1 and im.spiel.zeit < 0.2, "Anleitung: altes Spiel ist weg")
	taste(KEY_H); await get_tree().process_frame; ok(im._vormacher != null, "Anleitung: H zeigt sie noch einmal")
	for i in 4000:
		await get_tree().process_frame
		if im._vormacher == null: break
	ok(im._vormacher == null and im.arbeitet() and not im.spiel.vorfuehrung, "Anleitung: danach ist der Spieler dran")
	ok(gebucht[0] == 0, "Anleitung: Zusehen bringt nichts ein"); taste(KEY_ESCAPE)
	for i in 900:
		await get_tree().process_frame
		if not im.arbeitet(): break
	ok(not im.arbeitet() and not im._lehrer.visible and gc.player.camera.h_offset == 0.0, "Anleitung: Abbrechen räumt Tafel und Kamera auf")
	taste(KEY_E); await get_tree().process_frame
	ok(im.arbeitet() and im._vormacher == null and not im._lehrer.visible, "Anleitung: beim zweiten Mal geht es gleich los")
	im.abbrechen(true); im.fertig_gearbeitet.disconnect(zaehl); Vormacher.aus = true

## Ausbaustufe 5: Man bekommt das neueste Spiel, [G] geht reihum durch die älteren, der Ertrag bleibt. Ein sehr gutes Meisterstück bleibt im Raum.
func _fassungen_im_raum() -> void:
	GameState.dev_unlimited_storage = true; var im: InteriorManager = gc.innen
	for r in ResourceSys.resources: ResourceSys.resources[r] = maxf(200.0, ResourceSys.resources[r])
	for w in WorkGame.FASSUNGEN:
		var id: String = ""
		for k in InteriorData.WAREN:
			if w in InteriorData.WAREN[k]: id = str(k); break
		if id == "": await _fassungen_am_haus(w); continue
		var b: BuildingEntity = haus(id)
		if b == null: ok(false, "%s: kein Gebäude" % w); continue
		var st: int = 5
		while not w in InteriorData.WAREN[BuildingData.aussehen(b.id, st)]: st -= 1      # Bauhof: Räume mit Plänen und mit Balken wechseln sich ab
		b.level = st; b.werte_anwenden(); gc.renderer.add_building(b); await _hin_und_los(b.aussehen, w)
		if not im.arbeitet(): ok(false, "%s: Spiel startet auf Stufe %d nicht" % [w, st]); continue
		var alle: Array = WorkGame.auswahl(w, st); var weg: Array = [im.spiel.fassung]; var ertrag: float = im._grenze
		for i in 200:
			if im._gleiten >= 1.0: break
			await get_tree().process_frame
		for i in alle.size():
			taste(KEY_G); await get_tree().process_frame; await get_tree().process_frame; weg.append(im.spiel.fassung)
			ok(im._hud.visible and im._grenze == ertrag, "%s Fassung %d: gleicher Ertrag" % [w, im.spiel.fassung])
		ok(weg == alle + [alle[0]], "%s: G geht reihum %s" % [w, str(weg)])
		InteriorManager.FASSUNG_TITEL.clear(); var namen: Array = []          # der Hinweis am Arbeitsplatz muss auch eine ältere, mit [G] gewählte Fassung nennen
		for f in alle: InteriorManager.gewaehlt[w] = f; namen.append(im._titel(w))
		InteriorManager.gewaehlt.erase(w)
		ok(namen.size() == alle.size() and not namen.has("") and namen[-1] == WorkGame.TAETIGKEIT[w], "%s: jede gewählte Fassung hat ihren Namen %s" % [w, str(namen)])
		var vor: int = int(b.andenken.get(w, 0)); var g: WorkGame = im.spiel       # wirklich gut spielen: nur so steht fest, dass das Andenken erreichbar ist
		for i in 1800:
			if g.fertig: break
			var q: Array = gut(g, w); g.spielen(1.0 / 30.0, q[0], q[1])
		ok(g.fertig, "%s: Könner werden fertig (%.2f)" % [w, g.guete()])
		await _bis_ende(im)
		ok(not im.arbeitet(), "%s: Spiel endet" % w)
		if st < 5: im._wechseln(false); continue
		if InteriorStil.ANDENKEN.has(w):
			ok(int(b.andenken.get(w, 0)) == vor + 1, "%s: Meisterstück gemerkt" % w)
			var neu: BuildingEntity = BuildingEntity.deserialize(b.serialize()); ok(neu.andenken == b.andenken, "%s: Meisterstück wird gespeichert" % w)
		ok(im.raum.has_meta("andenken_" + w) or not InteriorStil.ANDENKEN.has(w), "%s: Meisterstück steht im Raum" % w)
		im._wechseln(false)
		for i in 5: await get_tree().process_frame

## Brunnen und Schleuse haben keinen Raum: dort dasselbe draußen am Gebäude
func _fassungen_am_haus(w: String) -> void:
	var im: InteriorManager = gc.innen; var b: BuildingEntity = haus(str(InteriorData.AM_HAUS.find_key(w))); _auf_stufe(b, 5)
	if im.drinnen: im._wechseln(false)
	ResourceSys.water = 0.0; im.hinlaufen(b)
	for i in 10: await get_tree().process_frame
	gc.call("_update_fp_interaction"); taste(KEY_E); ok(im.arbeitet() and im.spiel.fassung == 5, "%s am Haus: Fassung der Stufe 5 startet" % w)
	if not im.arbeitet(): return
	var alle: Array = WorkGame.auswahl(w, 5); var weg: Array = [im.spiel.fassung]
	for i in 300:
		if im._gleiten >= 1.0: break
		await get_tree().process_frame
	for i in alle.size(): taste(KEY_G); await get_tree().process_frame; await get_tree().process_frame; weg.append(im.spiel.fassung)
	ok(weg == alle + [alle[0]], "%s am Haus: G geht reihum %s" % [w, str(weg)])
	im.spiel.fertig = true
	await _bis_ende(im)
	ok(not im.arbeitet() and im._feld == null, "%s am Haus: Spiel endet und ist abgeräumt" % w)

func _hin_und_los(id: String, w: String) -> void:
	nur_los = true; await _im_raum(id, w); nur_los = false

func _ertrag() -> void:
	GameState.dev_unlimited_storage = false; ResourceSys.storage_capacity = 20000.0; ResourceSys.water_capacity = 900.0; ResourceSys._save_current()
	for f in [["SAWMILL", "PLANKS", 30.0], ["COOKHOUSE", "STEW", 27.0], ["COOKHOUSE", "BREAD", 24.0], ["COOKHOUSE", "COOKED_MEAT", 43.0], ["COOKHOUSE", "FOOD", 36.0], ["IRON_MINE", "IRON", 63.0],
			["LUMBERJACK", "WOOD", 54.6], ["QUARRY", "STONE", 46.2], ["WORKSHOP", "TOOLS", 12.0], ["RESEARCH_HUT", "SCIENCE", 42.0], ["WELL", "WATER", 50.4], ["FARMHOUSE", "WHEAT", 40.0], ["GARDEN", "BERRIES", 176.0],
			["COAL_MINE", "COAL", 63.0], ["SMELTER", "IRON_BARS", 8.0], ["BLAST_FURNACE", "STEEL", 5.0], ["MACHINE_FACTORY", "MACHINES", 3.0], ["DYNAMITE_WORKSHOP", "DYNAMITE", 15.0]]:
		var b: BuildingEntity = haus(f[0])
		var tempo: float = b.production_speed / float(BuildingData.werte(b.id, b.level)["production_speed"]) * b.max_workers / float(BuildingData.werte(b.id, b.level)["max_workers"])      # Forschung gibt Tempo und Plätze
		var m: float = WorkRewards.hoechstens(b, f[1])
		if WorkRewards.FEST.has(f[1]): tempo = 1.0
		ok(absf(m / tempo - float(f[2])) < 1.5, "%s: höchstens %.0f (ohne Forschung %.0f)" % [f[1], m, m / tempo])
		for r in WorkRewards.kosten(f[1], m): ResourceSys.resources[r] = 1000.0
		if f[1] in ["SCIENCE", "WATER"]: _pool(b, str(f[1]), m); continue
		ResourceSys.resources[f[1]] = 0.0
		var vor: Dictionary = ResourceSys.resources.duplicate()
		var e2: Dictionary = WorkRewards.abrechnen(b, f[1], 1.0, float(WorkRewards.moeglich(b, f[1])["menge"]))
		ok(absf(float(ResourceSys.resources[f[1]]) - roundf(m)) < 1.6 and is_equal_approx(float(e2["menge"]), float(ResourceSys.resources[f[1]])), "%s: %d eingelagert, gemeldet %d" % [f[1], ResourceSys.resources[f[1]], e2["menge"]])
		if BuildingData.PRODUCTION_CHAINS.has(f[1]):
			var k: Dictionary = BuildingData.PRODUCTION_CHAINS[f[1]]
			for r in k["inputs"]:
				var weg: float = float(vor[r]) - float(ResourceSys.resources[r])
				ok(absf(weg - roundf(m) * float(k["inputs"][r]) / float(k["output"]) * 0.5) < 0.6, "%s: verbraucht %.1f %s (halbe Menge)" % [f[1], weg, r])
	_baustelle()
	_draussen_regeln()
	_aufgaben()
	# Fehlender Rohstoff, volles Lager, fremde Kolonie
	var s: BuildingEntity = haus("SAWMILL")
	ResourceSys.resources["WOOD"] = 0.0
	ok(WorkRewards.moeglich(s, "PLANKS")["fehlt"] == ["Holz"], "Ohne Holz: sagt vorher, was fehlt")
	ResourceSys.resources["WOOD"] = 10.0
	ok(absf(float(WorkRewards.moeglich(s, "PLANKS")["menge"]) - 10.0) < 0.1, "Mit 10 Holz sind 10 Bretter drin")
	ResourceSys.resources["WOOD"] = 200.0; for r in ResourceSys.resources: ResourceSys.resources[r] = maxf(200.0, float(ResourceSys.resources[r]))      # über dem Platz, den jede Ware immer hat
	ResourceSys.storage_capacity = ResourceSys.get_total_stored() + 4.0
	var vor2: float = ResourceSys.resources["PLANKS"]
	var e3: Dictionary = WorkRewards.abrechnen(s, "PLANKS", 1.0, 30.0)
	ok(absf(float(e3["menge"]) - (float(ResourceSys.resources["PLANKS"]) - vor2)) < 0.01, "Fast volles Lager: meldet die echte Menge (%.1f)" % e3["menge"])
	ok(ResourceSys.get_total_stored() <= ResourceSys.storage_capacity + 0.01, "Lager läuft nicht über")
	ResourceSys.storage_capacity = ResourceSys.get_total_stored() - 300.0
	var vor5: Dictionary = ResourceSys.resources.duplicate()
	var e5: Dictionary = WorkRewards.abrechnen(s, "PLANKS", 1.0, 30.0)
	ok(is_zero_approx(float(e5["menge"])) and bool(e5["voll"]) and ResourceSys.resources == vor5, "Überfülltes Lager: verbraucht auch kein Material")
	var mine: BuildingEntity = haus("IRON_MINE")
	ResourceSys.storage_capacity = ResourceSys.get_total_stored()
	var e4: Dictionary = WorkRewards.abrechnen(mine, "IRON", 1.0, 30.0)
	ok(is_zero_approx(float(e4["menge"])) and bool(e4["voll"]), "Volles Lager: nichts eingelagert und so gemeldet")
	ResourceSys.storage_capacity = 30000.0; ResourceSys._save_current()
	ResourceSys.create_pool(77, {}, 0.0)
	var alt: int = mine.colony_id; mine.colony_id = 77
	var hier: float = ResourceSys.resources["IRON"]; var kol: int = ResourceSys.current_colony
	WorkRewards.abrechnen(mine, "IRON", 1.0, 10.0); mine.colony_id = alt
	ok(ResourceSys.current_colony == kol and is_equal_approx(hier, ResourceSys.resources["IRON"]), "Eigene Kolonie bleibt unberührt")
	ok(float(((ResourceSys.pools[77] as Dictionary)["resources"] as Dictionary)["IRON"]) >= 9.0, "Ertrag landet bei der Kolonie des Gebäudes")
	ResourceSys.pools.erase(77)
	for r in ResourceSys.resources: ResourceSys.resources[r] = 100.0

func _pool(b: BuildingEntity, w: String, m: float) -> void:
	ResourceSys.water = 0.0; ResourceSys.science = 0.0
	var e: Dictionary = WorkRewards.abrechnen(b, w, 1.0, m)
	var da: float = ResourceSys.water if w == "WATER" else ResourceSys.science
	ok(absf(da - roundf(m)) < 1.6 and is_equal_approx(da, float(e["menge"])), "%s: %.0f gutgeschrieben, gemeldet %.0f" % [w, da, e["menge"]])
	if w != "WATER": return
	ResourceSys.water = ResourceSys.water_capacity - 5.0
	ok(is_equal_approx(float(WorkRewards.abrechnen(b, w, 1.0, m)["menge"]), 5.0), "WATER: voller Speicher, nur 5 passen hinein und so gemeldet")
	ResourceSys.water = 0.0

func baugrube() -> BuildingEntity:
	for x in range(5, gc.world_gen.w - 5):
		for y in range(5, gc.world_gen.h - 5):
			var frei: bool = true
			for d in [Vector2i.ZERO, Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1)]:
				var k: Dictionary = gc.world[x + d.x][y + d.y]
				if k.get("building") != null or k.get("resource_node") != null or str(k.get("biome", "")) == "WATER": frei = false
			if not frei: continue
			var s: BuildingEntity = BuildingSys.build_free("HOUSE", x, y, gc.world)
			if s == null: continue
			s.is_under_construction = true; s.construction_progress = 0.0
			for r in s.costs: s.delivered_resources[r] = 9999.0
			return s
	return null

func _baustelle() -> void:
	var hof: BuildingEntity = haus("CONSTRUCTION_YARD_1")
	for alt: BuildingEntity in BuildingSys.get_construction_sites(): alt.colony_id = 88                 # vorhandene Baustellen zählen hier nicht
	ok(is_equal_approx(float(WorkRewards.moeglich(hof, "BUILD")["menge"]), WorkRewards.FERTIGTEILE_RUNDE), "BUILD: ohne Baustelle baut man Fertigteile")
	WorkRewards.abrechnen(hof, "BUILD", 1.0, 20.0)
	var teile: float = hof.fertigteile
	ok(teile >= 19.0 and is_equal_approx(BuildingEntity.deserialize(hof.serialize()).fertigteile, teile), "BUILD: %.0f Fertigteile, auch nach dem Laden" % teile)
	hof.fertigteile = WorkRewards.FERTIGTEILE_MAX
	ok(not (WorkRewards.moeglich(hof, "BUILD")["fehlt"] as Array).is_empty(), "BUILD: volles Fertigteillager sagt vorher Bescheid")
	hof.fertigteile = 5.0
	var s: BuildingEntity = baugrube(); s.colony_id = hof.colony_id; s.delivered_resources = {}
	ok(not s.is_fully_supplied() and WorkRewards.baustelle(hof) == s, "BUILD: auch ohne Material kann man vorarbeiten")
	gc.call("_process_construction", 0.0001)
	ok(is_zero_approx(hof.fertigteile) and absf(s.construction_progress - 5.0) < 0.01, "BUILD: Fertigteile gehen an die neue Baustelle")
	WorkRewards.bauen(s, 1.0, 999.0); gc.call("_process_construction", 0.1)
	ok(s.is_under_construction and not WorkRewards.zu_tun(s), "BUILD: ohne Material wird das Haus nicht fertig")
	s.construction_progress = 0.0
	for r in s.costs: s.delivered_resources[r] = 9999.0
	ok(s.is_fully_supplied() and WorkRewards.baustelle(hof) == s, "BUILD: findet die belieferte Baustelle")
	var m: float = float(WorkRewards.moeglich(hof, "BUILD")["menge"])
	ok(is_equal_approx(m, s.construction_work_needed * 0.5), "BUILD: höchstens die halbe Baustelle (%.0f von %.0f)" % [m, s.construction_work_needed])
	WorkRewards.abrechnen(hof, "BUILD", 1.0, m)
	ok(absf(s.construction_progress - m) < 1.1 and s.is_under_construction, "BUILD: Fortschritt %.0f" % s.construction_progress)
	WorkRewards.abrechnen(hof, "BUILD", 1.0, 999.0)
	ok(s.construction_progress <= s.construction_work_needed + 0.01, "BUILD: nie mehr als fertig")
	gc.call("_process_construction", 0.1)
	ok(not s.is_under_construction, "BUILD: das Haus wird fertig")
	for alt: BuildingEntity in BuildingSys.get_construction_sites(): alt.colony_id = hof.colony_id

func _aufgaben() -> void:
	ResourceSys.storage_capacity = 30000.0; ResourceSys.water = 0.0; ResourceSys.water_capacity = 900.0
	var jagd: float = WorkRewards.hoechstens(haus("HUNTER_HUT"), "MEAT")
	ok(jagd >= 8.0 and jagd <= 40.0, "MEAT: höchstens %.0f, mindestens 8" % jagd)
	for id in ["WATER_TOWER", "RESERVOIR", "WATER_PUMP"]:
		var b: BuildingEntity = haus(id); ResourceSys.water = 0.0
		var m: float = float(WorkRewards.moeglich(b, "PUMP")["menge"]); var e: Dictionary = WorkRewards.abrechnen(b, "PUMP", 1.0, m)
		ok(m >= 50.0 and absf(ResourceSys.water - roundf(m)) < 1.6 and is_equal_approx(float(e["menge"]), ResourceSys.water), "PUMP: %s bringt %.0f Wasser" % [id, ResourceSys.water])
	# Kisten packen: holt fertige Ware ab, sonst findet sich etwas
	var lager: BuildingEntity = haus("LARGE_STORAGE"); var saege: BuildingEntity = haus("SAWMILL")
	for b in BuildingSys.buildings: (b as BuildingEntity).local_storage = {}
	for r in ["WOOD", "STONE", "BERRIES"]: ResourceSys.resources[r] = 50.0
	ResourceSys.resources["STONE"] = 3.0; ResourceSys.resources["PLANKS"] = 0.0
	var e2: Dictionary = WorkRewards.abrechnen(lager, "PACK", 1.0, float(WorkRewards.moeglich(lager, "PACK")["menge"]))
	ok(float(e2["menge"]) >= 11.0 and is_equal_approx(float(ResourceSys.resources["STONE"]), 3.0 + float(e2["menge"])), "PACK: ohne Ware findet sich %.0f vom Knappsten" % e2["menge"])
	saege.local_storage = {"PLANKS": 25.0}
	var m3: float = float(WorkRewards.moeglich(lager, "PACK")["menge"])
	WorkRewards.abrechnen(lager, "PACK", 1.0, m3)
	ok(absf(m3 - 25.0) < 0.1 and absf(float(ResourceSys.resources["PLANKS"]) - 25.0) < 0.1 and saege.get_local_storage_total() < 0.1, "PACK: 25 Bretter aus dem Sägewerk geholt, nichts verdoppelt")
	saege.local_storage = {"PLANKS": 25.0}; ResourceSys.resources["PLANKS"] = 200.0; ResourceSys.storage_capacity = ResourceSys.get_total_stored() + 5.0; for r in ["WOOD", "STONE", "BERRIES", "FOOD"]: ResourceSys.resources[r] = 200.0; ResourceSys.storage_capacity = ResourceSys.get_total_stored() + 5.0
	var e3: Dictionary = WorkRewards.abrechnen(lager, "PACK", 1.0, 25.0)
	ok(bool(e3["voll"]) and absf(saege.get_local_storage_total() - 20.0) < 0.1, "PACK: volles Lager, der Rest bleibt im Sägewerk")
	saege.local_storage = {}; ResourceSys.storage_capacity = 30000.0
	# Eigene Spiele, dieselbe Wirkung: Rangieren holt Ware, Schleuse gibt Wasser, Plan bringt Baufortschritt, Sternbilder geben Wissen
	saege.local_storage = {"PLANKS": 9.0}; ResourceSys.resources["PLANKS"] = 0.0
	var bhf: BuildingEntity = haus("STATION"); WorkRewards.abrechnen(bhf, "SHUNT", 1.0, float(WorkRewards.moeglich(bhf, "SHUNT")["menge"]))
	ok(absf(float(ResourceSys.resources["PLANKS"]) - 9.0) < 0.1 and WorkRewards.platz(bhf, "SHUNT") > 1000.0, "SHUNT: 9 Bretter abgeholt"); saege.local_storage = {}
	var damm: BuildingEntity = haus("DAM"); ResourceSys.water = 0.0; var wm: float = float(WorkRewards.moeglich(damm, "SLUICE")["menge"])
	WorkRewards.abrechnen(damm, "SLUICE", 1.0, wm); ok(wm >= 50.0 and absf(ResourceSys.water - roundf(wm)) < 1.6, "SLUICE: %.0f Wasser" % ResourceSys.water)
	var gilde: BuildingEntity = haus("ENGINEERS_GUILD"); var grube: BuildingEntity = baugrube(); grube.colony_id = gilde.colony_id
	WorkRewards.abrechnen(gilde, "PLAN", 1.0, float(WorkRewards.moeglich(gilde, "PLAN")["menge"])); var bau: float = 0.0
	for q in BuildingSys.get_construction_sites(): bau += (q as BuildingEntity).construction_progress
	ok(bau > 1.0, "PLAN: Baustellen sind %.0f weiter" % bau)
	var warte: BuildingEntity = haus("OBSERVATORY"); ResourceSys.science = 0.0
	WorkRewards.abrechnen(warte, "STARS", 1.0, float(WorkRewards.moeglich(warte, "STARS")["menge"])); ok(ResourceSys.science >= 19.0, "STARS: ohne Nebel %.0f Wissen" % ResourceSys.science)
	# Försterei: pflanzt echte Bäume, nur auf freiem Waldboden
	var forst: BuildingEntity = haus("FORESTER"); var boden: Array = []
	for x in range(-3, 4):
		for y in range(-3, 4):
			var k: Dictionary = gc.world[forst.tile_x + x][forst.tile_y + y]
			if k.get("building") == null: k["biome"] = "FOREST"; k["resource_node"] = null
	boden = forst.freier_waldboden(gc.world, 0.6)
	var platz_: float = float(WorkRewards.moeglich(forst, "SEED")["menge"]); var se: Dictionary = WorkRewards.abrechnen(forst, "SEED", 1.0, platz_)
	var baeume: int = boden.size() - forst.freier_waldboden(gc.world, 0.6).size()
	ok(is_equal_approx(platz_, WorkRewards.BAEUME) and baeume == int(se["menge"]) and baeume >= 8, "SEED: %d Bäume gepflanzt" % baeume)
	for q in forst.freier_waldboden(gc.world, 2.0): (q as Dictionary)["resource_node"] = {"type": "WOOD", "amount": 100.0, "max_amount": 100.0, "regen_timer": 0.0, "depleted": false}
	ok(not (WorkRewards.moeglich(forst, "SEED")["fehlt"] as Array).is_empty(), "SEED: ist alles bewachsen, sagt das Spiel es vorher")
	for q in boden: (q as Dictionary)["resource_node"] = null       # wieder Platz schaffen, der Raumtest pflanzt auch noch
	var trost: BuildingEntity = haus("GRAVEYARD"); PopMgr.feste = {}
	ok(WorkRewards.fest_text(WorkRewards.abrechnen(trost, "CANDLE", 1.0, WorkRewards.LAUNE_RUNDE)).contains("Zuversicht"), "CANDLE: spendet Zuversicht, kein Fest"); PopMgr.feste = {}
	# Erfolge
	AchievementSys.init()
	for r in InteriorData.RAUM: AchievementSys.report_player_room(r)
	for w in WorkGame.SPIELE: AchievementSys.report_player_minigame(1.0, false, false, w)
	ok(["PLAYER_ROOM_FIRST", "PLAYER_ROOMS_20", "PLAYER_JOBS_12", "PLAYER_JOBS_ALL"].all(func(q): return q in AchievementSys.unlocked), "Erfolge fürs Hineingehen und Mitarbeiten")
	var ad: Dictionary = JSON.parse_string(JSON.stringify(AchievementSys.serialize())); AchievementSys.init(); AchievementSys.deserialize(ad)
	ok(AchievementSys.player_jobs.size() == WorkGame.SPIELE.size() and AchievementSys.player_rooms.size() == InteriorData.RAUM.size(), "Erfolge: Fortschritt auch nach dem Laden"); AchievementSys.init()
	# Laune und Feststimmung
	var frett: FerretEntity = PopMgr.ferrets[0]; var alt: float = float(frett.needs["happiness"])
	for f in PopMgr.ferrets: (f as FerretEntity).needs["happiness"] = 40.0
	var tav: BuildingEntity = haus("TAVERN"); PopMgr.feste = {}; saege.assigned_workers = [frett]; var tempo: float = saege.get_worker_efficiency()
	var fe: Dictionary = WorkRewards.abrechnen(tav, "DANCE", 1.0, WorkRewards.LAUNE_RUNDE)
	ok(float(frett.needs["happiness"]) >= 54.9 and WorkRewards.fest_text(fe).contains("40 % ➜ 55 %"), "Laune: %s" % WorkRewards.fest_text(fe))
	frett.needs["happiness"] = 40.0
	ok(is_equal_approx(saege.get_worker_efficiency(), tempo * 1.15), "Feststimmung: Sägewerk arbeitet 15 % schneller")
	for f in PopMgr.ferrets: (f as FerretEntity).needs["happiness"] = 100.0
	fe = WorkRewards.abrechnen(tav, "DANCE", 0.0, WorkRewards.LAUNE_RUNDE)
	ok(float(frett.needs["happiness"]) <= 100.0 and WorkRewards.fest_text(fe).contains("bleibt bei 100 %") and float(fe["tempo"]) > 0.05, "Laune schon voll: %s" % WorkRewards.fest_text(fe))
	ok(is_equal_approx(PopMgr.fest_tempo(tav.colony_id), 0.15), "Feststimmung: schlechtere Runde macht das Fest nicht kleiner")
	ok(PopMgr.fest_tempo(77) == 0.0, "Feststimmung: gilt nur für die eigene Kolonie")
	var ps: Dictionary = JSON.parse_string(JSON.stringify({"feste": PopMgr.serialize()["feste"]})); var merk: Array = PopMgr.ferrets
	PopMgr.deserialize(ps); PopMgr.ferrets = merk
	ok(is_equal_approx(PopMgr.fest_tempo(tav.colony_id), 0.15), "Feststimmung: auch nach dem Laden")
	PopMgr._feste_altern(WorkRewards.FEST_DAUER + 1.0); ok(PopMgr.fest_tempo(tav.colony_id) == 0.0, "Feststimmung: geht nach zwei Minuten vorbei")
	frett.needs["happiness"] = alt; saege.assigned_workers = []
	# Kundschaft: nichts steckt ineinander
	var eng: float = 9.0
	for lauf in 12:
		var sg: WorkGame = WorkGame.neu("SCOUT"); sg.zufall.seed = lauf; add_child(sg); sg.starten()
		for i in 1500:
			sg.spielen(0.04, sg.zeiger_fuer(sg.ort) if sg.sichtbar else sg.zeiger, false)
			if sg.fertig: break
		var land: Array = sg.fuesse.filter(func(q): return q[0] != "Boot").map(func(q): return q[1]); land.sort(); var see: Array = sg.fuesse.filter(func(q): return q[0] == "Boot").map(func(q): return q[1]); see.sort()
		for i in range(1, land.size()): eng = minf(eng, float(land[i]) - float(land[i - 1]))
		for i in range(1, see.size()): eng = minf(eng, float(see[i]) - float(see[i - 1]))
		sg.free()
	ok(eng >= 0.30, "SCOUT: überall mindestens %.2f m Abstand" % eng)
	# Kundschaft: ohne Nebel Wissen, mit Nebel neue Felder
	var camp: BuildingEntity = haus("EXPEDITION_CAMP"); ResourceSys.science = 0.0
	WorkRewards.abrechnen(camp, "SCOUT", 1.0, float(WorkRewards.moeglich(camp, "SCOUT")["menge"]))
	ok(ResourceSys.science >= 19.0, "SCOUT: ohne Nebel %.0f Wissen" % ResourceSys.science)
	ExploreSys.init_world(gc.world_gen.w, gc.world_gen.h, true, Vector2i(camp.tile_x, camp.tile_y), 6.0)
	var vor: int = ExploreSys.revealed_count
	var e4: Dictionary = WorkRewards.abrechnen(camp, "SCOUT", 1.0, float(WorkRewards.moeglich(camp, "SCOUT")["menge"]))
	ok(float(e4["menge"]) >= 20.0 and ExploreSys.revealed_count - vor == int(e4["menge"]), "SCOUT: %d Felder im Nebel aufgedeckt" % e4["menge"])
	ExploreSys.init_world(gc.world_gen.w, gc.world_gen.h, false)

func _draussen_regeln() -> void:
	ResourceSys.storage_capacity = 30000.0; ResourceSys.water = 0.0
	for w in WorkRewards.VORBILD:
		var voll: float = WorkRewards.draussen(w, {} if w == "WATER" else {"amount": 900.0})
		var b: BuildingEntity = haus(str(WorkRewards.VORBILD[w])); var tempo: float = b.production_speed / float(BuildingData.werte(b.id, b.level)["production_speed"]) * b.max_workers / float(BuildingData.werte(b.id, b.level)["max_workers"])
		ok(absf(voll - WorkRewards.hoechstens(b, w) / tempo * 0.5) < 1.0, "%s draußen: höchstens %.0f, halb so viel wie im Gebäude" % [w, voll])
	var knoten: Dictionary = {"type": "WOOD", "amount": 9.0, "max_amount": 50.0, "depleted": false}
	ResourceSys.resources["WOOD"] = 0.0
	var e: Dictionary = WorkRewards.abrechnen_draussen("WOOD", 1.0, WorkRewards.draussen("WOOD", knoten), knoten)
	ok(absf(float(ResourceSys.resources["WOOD"]) - float(e["menge"])) < 0.01 and float(e["menge"]) >= 9.0 and bool(e["leer"]) and bool(knoten["depleted"]), "Kleiner Baum: gibt nur her, was da ist, und ist dann leer")
	knoten = {"type": "WOOD", "amount": 50.0, "max_amount": 50.0, "depleted": false}
	for r in ["WOOD", "STONE", "BERRIES"]: ResourceSys.resources[r] = 300.0
	ResourceSys.storage_capacity = ResourceSys.get_total_stored() + 4.0
	e = WorkRewards.abrechnen_draussen("WOOD", 1.0, 20.0, knoten)
	ok(absf(float(e["menge"]) - 4.0) < 0.1 and bool(e["voll"]) and float(knoten["amount"]) > 45.0, "Fast volles Lager: der Baum behält den Rest (%.0f)" % knoten["amount"])
	ResourceSys.storage_capacity = 30000.0

# ── Draußen, mit echter Steuerung ───────────────────────────────────────────
var _meldung: String = ""
func _draussen(w: String) -> void:
	if _meldung == "": GameState.notification_requested.connect(func(m, _c): _meldung = str(m)); _meldung = "-"
	var im: InteriorManager = gc.innen; var p: PlayerController = gc.player
	if im.drinnen: im._wechseln(false)
	var ziel: Vector2i = Vector2i(-1, -1); var platz: Vector2i = Vector2i.ZERO; var grube: BuildingEntity = null
	if w == "BUILD": PopMgr.ferrets.clear(); grube = baugrube(); ziel = Vector2i(grube.tile_x, grube.tile_y)
	for x in range(4, gc.world_gen.w - 4):
		for y in range(4, gc.world_gen.h - 4):
			if w == "BUILD" and Vector2i(x, y) != ziel: continue
			if platz != Vector2i.ZERO: break
			var k: Dictionary = gc.world[x][y]
			var nd: Variant = k.get("resource_node")
			if w == "WATER" and str(k.get("biome", "")) != "WATER": continue
			if w not in ["WATER", "BUILD"] and (nd == null or str(nd["type"]) != w or float(nd["amount"]) < 5.0): continue
			for s in InteriorManager.SEITEN:
				var n: Dictionary = gc.world[x + s.x][y + s.y]
				if n.get("building") != null or n.get("resource_node") != null or str(n.get("biome", "")) == "WATER": continue
				if absf(gc.renderer.tile_to_world3d(x + s.x, y + s.y).y - gc.renderer.tile_to_world3d(x, y).y) > (2.0 if w == "WATER" else 0.7): continue
				ziel = Vector2i(x, y); platz = Vector2i(x, y) + s; break
	if platz == Vector2i.ZERO: print("[ok]   %s: auf dieser Karte kein Platz dafür" % w); return
	if not bool(gc._fp_mode): gc.call("_toggle_fp_mode")
	PopMgr.ferrets.clear()
	p.teleport_to(gc.renderer.tile_to_world3d(platz.x, platz.y), 0.0); p.global_position.y -= 1.0
	for i in 10: await get_tree().process_frame
	gc.call("_update_fp_interaction")
	gc._fp_target_kind = "WATER" if w == "WATER" else ("BUILD" if w == "BUILD" else "NODE")
	gc._fp_target_res = w; gc._fp_target_tile = ziel; gc._fp_target_site = grube
	if grube != null: grube.is_under_construction = true; grube.construction_progress = 0.0      # beim Durchlauf am Stück bauen sonst andere sie fertig
	taste(KEY_E)
	ok(im.arbeitet() and im._feld != null, "%s draußen: startet mit E" % w)
	if not im.arbeitet(): print("       Meldungen: ", _meldung, " Baustelle ", grube.is_under_construction if grube != null else "-", " ", grube.construction_progress if grube != null else 0.0); return
	var sicht: int = 0
	for m in im.spiel.find_children("*", "VisualInstance3D", true, false):
		if not (m is Light3D) and (m as VisualInstance3D).layers & p.camera.cull_mask == 0: sicht += 1
	ok(sicht == 0, "%s draußen: alles ist für das Frettchen sichtbar" % w)
	if w == "WATER":                                                       # Hochwasser während des Spiels
		var fk: Vector2i = gc.renderer.world3d_to_tile(im._feld.global_position); var kd: Dictionary = gc.world[fk.x][fk.y]
		var alt_w: float = float(kd.get("water_level", 0.0)); kd["water_level"] = 0.8
		for i in 3: await get_tree().process_frame
		var rand: float = im._feld.global_position.y + 0.42; var spiegel: float = gc.renderer.tile_to_world3d(fk.x, fk.y).y + float(kd["water_level"]) * WorldRenderer3D.HEIGHT_SCALE
		ok(rand > spiegel + 0.1, "WATER draußen: der Brunnenrand bleibt über Wasser (%.2f m)" % (rand - spiegel))
		if ordner == "": kd["water_level"] = alt_w
	if ordner == "": await _abbruch(im, p, w, false)
	else: await _vorspielen(im, w, w + "_draussen")
	ok(im._feld == null, "%s draußen: Arbeitsplatz abgeräumt" % w)

# ── Am Brunnen: direkt am Gebäude, ohne Raum ────────────────────────────────
## "haus_DAM@5" oder "WATER_brunnen@3": Gebäude vorher auf diese Stufe bringen
func _auf_stufe(b: BuildingEntity, s: int) -> void:
	if s < 1 or b == null: return
	b.level = s; b.werte_anwenden(); gc.renderer.add_building(b)

func _am_brunnen(stufe: int = 0) -> void:
	var im: InteriorManager = gc.innen; var p: PlayerController = gc.player; var b: BuildingEntity = haus("WELL"); _auf_stufe(b, stufe)
	if im.drinnen: im._wechseln(false)
	im.tueren_pruefen()
	ok(not InteriorData.betretbar(b) and not im._tueren.has(b), "Brunnen: hat keine Tür und keinen Raum")
	ResourceSys.water = 0.0
	while PopMgr.ferrets.size() > 1: PopMgr.ferrets.pop_back()
	im.hinlaufen(b)
	var knoten: Node3D = null                                            # ein Arbeiter steht genau neben dem Spieler
	for i in 3: await get_tree().process_frame
	if not PopMgr.ferrets.is_empty() and not gc.renderer._ferret_nodes.is_empty():
		knoten = gc.renderer._ferret_nodes[0]; b.assign_worker(PopMgr.ferrets[0]); _daneben(b)
	for i in 20: await get_tree().process_frame
	gc.call("_update_fp_interaction")
	ok(gc._fp_target_kind == "HAUS" and gc._fp_target_site == b, "Brunnen: vom Knopf aus steht man in Reichweite")
	taste(KEY_E)
	ok(im.arbeitet() and im._haus == b and im._versteckt != null and not im._versteckt.visible, "Brunnen: E startet das Kurbeln am echten Brunnen")
	if not im.arbeitet(): return
	ok(absf(im._grenze - float(WorkRewards.moeglich(b, "WATER")["menge"])) < 0.1, "Brunnen: voller Ertrag (%.0f)" % im._grenze)
	if is_instance_valid(knoten):
		_daneben(b)
		knoten.remove_meta("versatz")                                    # sonst gleitet er erst vom alten Arbeitsplatz herüber
		for i in 2: await get_tree().process_frame
		ok(not knoten.visible, "Brunnen: der Arbeiter daneben steht nicht im Bild")
	var winde: Node3D = im._versteckt
	if ordner == "": await _abbruch(im, p, "WATER", false)
	else: await _vorspielen(im, "WATER", "WATER_brunnen")
	ok(im._feld == null and (not is_instance_valid(winde) or winde.visible) and im._haus == null, "Brunnen: Winde ist wieder da")

## Garten, Pumpe, Reservoir, Wasserrad, Schleuse: Arbeitsplatz vor dem Gebäude
func _am_haus(id: String, stufe: int = 0) -> void:
	var im: InteriorManager = gc.innen; var p: PlayerController = gc.player; var b: BuildingEntity = haus(id); var w: String = InteriorData.AM_HAUS[id]
	if b == null: ok(false, "%s: kein Bauplatz" % id); return
	_auf_stufe(b, stufe)
	if im.drinnen: im._wechseln(false)
	ResourceSys.water = 0.0; ResourceSys.storage_capacity = 30000.0; ResourceSys.resources["BERRIES"] = 0.0
	im.tueren_pruefen(); ok(not im._tueren.has(b), "%s: keine Tür" % id)
	im.hinlaufen(b)
	for i in 10: await get_tree().process_frame
	gc.call("_update_fp_interaction")
	ok(gc._fp_target_kind == "HAUS" and gc._fp_target_site == b, "%s: in Reichweite" % id)
	for r in ResourceSys.resources: ResourceSys.resources[r] = minf(20.0, float(ResourceSys.resources[r]))      # das Lager darf hier nicht voll sein
	ResourceSys.storage_capacity = 30000.0; ResourceSys._save_current()
	taste(KEY_E); ok(im.arbeitet() and im._haus == b, "%s: E startet %s" % [id, w])
	if not im.arbeitet(): return
	var d: Vector3 = im._feld.global_position - gc.renderer.tile_to_world3d(b.tile_x, b.tile_y); d.y = 0.0
	ok(d.length() > 1.2, "%s: Arbeitsplatz steht vor dem Gebäude (%.1f m)" % [id, d.length()])
	var weg: Array = im._gewaechse.duplicate()
	if ordner == "": await _abbruch(im, p, w, false)
	else: await _vorspielen(im, w, "haus_" + id)
	ok(im._gewaechse.is_empty() and weg.all(func(n): return n.visible), "%s: %d Bäume und Büsche machten Platz und sind wieder da" % [id, weg.size()])
	ok(im._feld == null and im._haus == null, "%s: abgeräumt" % id)

func _daneben(b: BuildingEntity) -> void: (PopMgr.ferrets[0] as FerretEntity).pos = Vector2(b.tile_x + 0.2, b.tile_y + 0.6)

## Kurz angetippte Tasten: jeder Druck genau ein Feld, die zuletzt gedrückte Richtung gewinnt
func _tasten(im: InteriorManager, w: String) -> void:
	for i in 300:
		if im._gleiten >= 1.0: break
		await get_tree().process_frame
	var f: Vector2i = im.spiel.felder(); im._zeiger = Vector2.ZERO
	if f.x < 2:
		await _tipp("move_right"); ok(im._zeiger.x >= 0.02 and im._zeiger.x < 0.3, "%s: Antippen bewegt den Zeiger sofort (%.2f)" % [w, im._zeiger.x]); return
	im._zeiger.x = -1.0
	var gut_: bool = true
	for i in range(1, f.x):
		await _tipp("move_right"); gut_ = gut_ and is_equal_approx(im._zeiger.x, 2.0 * i / (f.x - 1.0) - 1.0)
	for i in range(f.x - 2, -1, -1):
		await _tipp("move_left"); gut_ = gut_ and is_equal_approx(im._zeiger.x, 2.0 * i / (f.x - 1.0) - 1.0)
	ok(gut_, "%s: jeder Tastendruck springt genau ein Feld (%d)" % [w, f.x])
	Input.action_press("move_right"); await get_tree().process_frame; await get_tree().process_frame
	var x: float = im._zeiger.x
	Input.action_press("move_left"); await get_tree().process_frame; await get_tree().process_frame
	ok(im._zeiger.x < x, "%s: zweite Taste gilt, auch wenn die erste noch unten ist" % w)
	Input.action_release("move_left"); Input.action_release("move_right"); await get_tree().process_frame

func _tipp(aktion: String) -> void:
	Input.action_press(aktion); await get_tree().process_frame
	Input.action_release(aktion); await get_tree().process_frame; await get_tree().process_frame

# ── Im Raum, mit echter Steuerung ───────────────────────────────────────────
func taste(k: int) -> void:
	var e := InputEventKey.new(); e.keycode = k as Key; e.pressed = true
	gc.call("_unhandled_input", e)

func _im_raum(id: String, w: String) -> void:
	var b: BuildingEntity = haus(id); var im: InteriorManager = gc.innen; var p: PlayerController = gc.player
	ResourceSys.resources["WOOD"] = maxf(60.0, float(ResourceSys.resources["WOOD"])); im.tueren_pruefen()      # die Kolonie heizt und baut während des Tests weiter
	if not im._tueren.has(b): 
		var r: WorldRenderer3D = gc.renderer
		for q in InteriorManager.SEITEN:
			var k0: Dictionary = gc.world[b.tile_x + q.x][b.tile_y + q.y]
			print("  Seite ", q, " Haus ", k0.get("building"), " Höhe ", r.tile_to_world3d(b.tile_x + q.x, b.tile_y + q.y).y - r.tile_to_world3d(b.tile_x, b.tile_y).y, " ", k0.get("biome"))
		ok(false, "%s: keine freie Seite für die Tür" % id); return
	if not bool(gc._fp_mode): gc.call("_toggle_fp_mode")
	var t: DoorPortal = im._tueren[b]
	if im.gebaeude != b or not im.drinnen:
		if im.drinnen: im._wechseln(false)
		p.teleport_to(t.global_transform * Vector3(0, 0, 0.5), t.rotation.y); p.global_position.y -= 1.0
		for i in 600:
			await get_tree().process_frame
			if im.gebaeude == b and im.raum != null: break
		im._wechseln(true)
	var k: Vector3 = (im.raum.anker["Kamera_" + w] as Transform3D).origin
	var ziel: Vector3 = (im.raum.anker["Arbeit_" + w] as Transform3D).origin
	var boden: float = floorf(k.y / BaumRaum.HOCH) * BaumRaum.HOCH if im.raum is BaumRaum else 0.0      # die Ratsstube liegt im ersten Stock
	p.global_position = im.raum.global_transform * Vector3(k.x, boden + 0.02, k.z)
	p.rotation.y = atan2(-(ziel.x - k.x), -(ziel.z - k.z))
	for i in 4: await get_tree().process_frame
	ok(im.ziel_ware() == w, "%s: Arbeitsplatz gefunden (%s)" % [w, im.hinweis()])
	taste(KEY_E)
	ok(im.arbeitet() and gc.call("_is_minigame_active"), "%s: startet mit E" % w)
	if not im.arbeitet() or nur_los: return
	_v = Vormacher.new("")
	if ordner == "":
		await _tasten(im, w); await _abbruch(im, p, w)
	else: await _vorspielen(im, w)

func bestand(w: String) -> float:
	if WorkRewards.ist_laune(w) or WorkRewards._echt(w) in ["PACK", "SCOUT", "BUILD", "SEED"]: return 0.0
	if w == "BEETE": w = "BERRIES"
	return ResourceSys.water if w in ["WATER", "PUMP", "SLUICE"] else (ResourceSys.science if w == "SCIENCE" else float(ResourceSys.resources.get(w, 0.0)))

func laeuft_dauerton(im: InteriorManager) -> bool:
	for t: AudioStreamPlayer in im._toene:
		if t.playing and t.stream != null and (t.stream as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED: return true
	return false

func _abbruch(im: InteriorManager, p: PlayerController, w: String, innen: bool = true) -> void:
	im._klang("water", 1.0); im._klang("wind", 1.0); im._klang("water", 1.2)
	ok(laeuft_dauerton(im), "%s: Wasser und Wind sind zu hören" % w)
	for i in 60: await get_tree().process_frame
	var gebucht: Array = [0]; var zaehl: Callable = func(_a, _b, _c): gebucht[0] += 1      # nicht das Lager vergleichen: Arbeiter liefern nebenbei weiter
	im.fertig_gearbeitet.connect(zaehl); taste(KEY_ESCAPE)
	for i in 900:
		await get_tree().process_frame
		if not im.arbeitet(): break
	ok(not laeuft_dauerton(im), "%s: danach ist es still" % w)
	ok(not im.arbeitet() and bool(gc._fp_mode) and p.movement_enabled and im.drinnen == innen, "%s: ESC bricht nur das Spiel ab" % w)
	im.fertig_gearbeitet.disconnect(zaehl); ok(gebucht[0] == 0, "%s: Abbruch bringt nichts" % w)
	ok(absf(p.camera.position.y - PlayerController.EYE_HEIGHT * p.duck) < 0.01 and absf(p.camera.position.x) < 0.01, "%s: Kamera wieder am Frettchen" % w)

func _vorspielen(im: InteriorManager, w: String, datei: String = "") -> void:
	if datei == "": datei = w
	var vor: float = bestand(w); var fertig_: bool = false; var bilder: int = 0
	get_viewport().disable_3d = not film
	for i in 3000:
		if im.spiel != null and im._gleiten >= 1.0 and im._nachlauf == 0.0:
			var g: Array = gut(im.spiel, w)
			im._zeiger = im._zeiger.lerp(g[0], 0.35) if w not in ["COOKED_MEAT", "WATER", "PUMP"] else g[0]; im._druck = bool(g[1])
		await get_tree().process_frame
		if film:
			nr += 1; await bild("%04d" % nr)
		elif i in [60, 200, 380]:
			bilder += 1; await bild("%s_%d" % [datei, bilder])
		if im._nachlauf > 0.0 and not fertig_:
			fertig_ = true; print("  Können %.2f, dazu %.0f %s" % [im.spiel.guete(), bestand(w) - vor, w])
			if not film:
				for q in 6: await get_tree().process_frame
				await bild("%s_9" % datei)
		if not im.arbeitet(): break
	ok(fertig_ and not im.arbeitet(), "%s: gespielt und beendet" % w)

## Nach Zeit warten, nicht nach Bildern: Ohne Fenster laufen die Bilder viel schneller als die Uhr.
func _bis_ende(im: InteriorManager) -> void:
	var bis: int = Time.get_ticks_msec() + 15000
	while im.arbeitet() and Time.get_ticks_msec() < bis: await get_tree().process_frame
