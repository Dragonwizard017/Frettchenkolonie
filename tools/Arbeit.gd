extends Node
## Minispiele am Arbeitsplatz (v16.26): spielt jedes Spiel gut, planlos und gar nicht, prüft Ertrag, Verbrauch, volles Lager und Kolonie.
## Ohne Bild:  godot --headless ... res://_t/Arbeit.tscn
## Mit Bildern: godot ... res://_t/Arbeit.tscn -- <ordner/> <WARE> [film]
var fehler: int = 0
var ordner: String = ""
var film: bool = false
var nr: int = 0
var gc: Node = null
var _kandidaten: Array = []
var _kl: int = 0

func ok(c: bool, was: String) -> void:
	print(("[ok]   " if c else "[FAIL] ") + was)
	if not c: fehler += 1

func bild(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(ordner + n + ".jpg", 0.93)

## Ein geübter Spieler: [Zeiger, Druck]
func gut(g: WorkGame, ware: String) -> Array:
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
	return [Vector2.ZERO, false]

func planlos(g: WorkGame) -> Array: return [Vector2(sin(g.zeit * 1.7), cos(g.zeit * 2.3)), randf() < 0.05]

func _ready() -> void:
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
	if ordner == "": await _regeln()
	GameState.dev_unlimited_storage = true
	for r in ResourceSys.resources: ResourceSys.resources[r] = maxf(200.0, ResourceSys.resources[r])
	for id in InteriorData.WAREN:
		for w in InteriorData.WAREN[id]:
			if a.size() < 2 or a[1] == w: await _im_raum(str(id), str(w))
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

func haus(id: String) -> BuildingEntity:
	var im: InteriorManager = gc.innen
	for e in BuildingSys.buildings:
		if (e as BuildingEntity).id == id and im.freie_seite(e) != Vector2i.ZERO: return e
	for x in range(3, gc.world_gen.w - 3):                                  # zugebaut: eines daneben stellen
		for y in range(3, gc.world_gen.h - 3):
			var k: Dictionary = gc.world[x][y]
			if k.get("building") != null or str(k.get("biome", "")) == "WATER" or k.get("resource_node") != null: continue
			var b: BuildingEntity = BuildingSys.build_free(id, x, y, gc.world)
			if b == null: continue
			gc.renderer.add_building(b); return b
	return null

# ── Regeln ohne Raum ────────────────────────────────────────────────────────
func _regeln() -> void:
	for id in InteriorData.RAUM: ok(InteriorData.WAREN.has(id), "%s hat mindestens ein Spiel" % id)
	for w in WorkGame.SPIELE:
		var werte: Dictionary = {}
		for art in ["gut", "planlos", "nichts"]:
			var summe: float = 0.0
			for lauf in 3:
				var g: WorkGame = WorkGame.neu(w); g.zufall.seed = 100 + lauf; add_child(g); g.starten()
				_kandidaten = []; _kl = 0; seed(lauf)
				var n: int = 0
				while not g.fertig and n < 4000:
					n += 1
					var e: Array = gut(g, w) if art == "gut" else (planlos(g) if art == "planlos" else [Vector2.ZERO, false])
					g.spielen(1.0 / 30.0, e[0], e[1])
				if lauf == 0: ok(g.fertig and g.zeit < 40.0, "%s (%s) endet nach %.0f s" % [w, art, g.zeit])
				summe += g.guete() / 3.0; g.queue_free()
			werte[art] = summe
			await get_tree().process_frame
		ok(float(werte["gut"]) > 0.8, "%s: Könner schaffen %.2f" % [w, werte["gut"]])
		ok(float(werte["planlos"]) < 0.6 and float(werte["nichts"]) < 0.45, "%s: planlos %.2f, nichts tun %.2f" % [w, werte["planlos"], werte["nichts"]])
	_ertrag()

func _ertrag() -> void:
	GameState.dev_unlimited_storage = false; ResourceSys.storage_capacity = 5000.0; ResourceSys._save_current()
	for f in [["SAWMILL", "PLANKS", 30.0], ["COOKHOUSE", "STEW", 27.0], ["COOKHOUSE", "BREAD", 24.0], ["COOKHOUSE", "COOKED_MEAT", 43.0], ["COOKHOUSE", "FOOD", 36.0], ["IRON_MINE", "IRON", 63.0]]:
		var b: BuildingEntity = haus(f[0])
		var tempo: float = b.production_speed / float(BuildingData.get_building(f[0])["production_speed"])
		var m: float = WorkRewards.hoechstens(b, f[1])
		ok(absf(m / tempo - float(f[2])) < 1.5, "%s: höchstens %.0f (ohne Forschung %.0f)" % [f[1], m, m / tempo])
		for r in WorkRewards.kosten(f[1], m): ResourceSys.resources[r] = 1000.0
		ResourceSys.resources[f[1]] = 0.0
		var vor: Dictionary = ResourceSys.resources.duplicate()
		var e2: Dictionary = WorkRewards.abrechnen(b, f[1], 1.0, float(WorkRewards.moeglich(b, f[1])["menge"]))
		ok(absf(float(ResourceSys.resources[f[1]]) - roundf(m)) < 1.6 and is_equal_approx(float(e2["menge"]), float(ResourceSys.resources[f[1]])), "%s: %d eingelagert, gemeldet %d" % [f[1], ResourceSys.resources[f[1]], e2["menge"]])
		if BuildingData.PRODUCTION_CHAINS.has(f[1]):
			var k: Dictionary = BuildingData.PRODUCTION_CHAINS[f[1]]
			for r in k["inputs"]:
				var weg: float = float(vor[r]) - float(ResourceSys.resources[r])
				ok(absf(weg - roundf(m) * float(k["inputs"][r]) / float(k["output"]) * 0.5) < 0.6, "%s: verbraucht %.1f %s (halbe Menge)" % [f[1], weg, r])
	# Fehlender Rohstoff, volles Lager, fremde Kolonie
	var s: BuildingEntity = haus("SAWMILL")
	ResourceSys.resources["WOOD"] = 0.0
	ok(WorkRewards.moeglich(s, "PLANKS")["fehlt"] == ["Holz"], "Ohne Holz: sagt vorher, was fehlt")
	ResourceSys.resources["WOOD"] = 10.0
	ok(absf(float(WorkRewards.moeglich(s, "PLANKS")["menge"]) - 10.0) < 0.1, "Mit 10 Holz sind 10 Bretter drin")
	ResourceSys.resources["WOOD"] = 200.0
	ResourceSys.storage_capacity = ResourceSys.get_total_stored() + 4.0
	var vor2: float = ResourceSys.resources["PLANKS"]
	var e3: Dictionary = WorkRewards.abrechnen(s, "PLANKS", 1.0, 30.0)
	ok(absf(float(e3["menge"]) - (float(ResourceSys.resources["PLANKS"]) - vor2)) < 0.01, "Fast volles Lager: meldet die echte Menge (%.1f)" % e3["menge"])
	ok(ResourceSys.get_total_stored() <= ResourceSys.storage_capacity + 0.01, "Lager läuft nicht über")
	var mine: BuildingEntity = haus("IRON_MINE")
	ResourceSys.storage_capacity = ResourceSys.get_total_stored()
	var e4: Dictionary = WorkRewards.abrechnen(mine, "IRON", 1.0, 30.0)
	ok(is_zero_approx(float(e4["menge"])) and bool(e4["voll"]), "Volles Lager: nichts eingelagert und so gemeldet")
	ResourceSys.storage_capacity = 5000.0; ResourceSys._save_current()
	ResourceSys.create_pool(77, {}, 0.0)
	var alt: int = mine.colony_id; mine.colony_id = 77
	var hier: float = ResourceSys.resources["IRON"]; var kol: int = ResourceSys.current_colony
	WorkRewards.abrechnen(mine, "IRON", 1.0, 10.0); mine.colony_id = alt
	ok(ResourceSys.current_colony == kol and is_equal_approx(hier, ResourceSys.resources["IRON"]), "Eigene Kolonie bleibt unberührt")
	ok(float(((ResourceSys.pools[77] as Dictionary)["resources"] as Dictionary)["IRON"]) >= 9.0, "Ertrag landet bei der Kolonie des Gebäudes")
	ResourceSys.pools.erase(77)
	for r in ResourceSys.resources: ResourceSys.resources[r] = 100.0

# ── Im Raum, mit echter Steuerung ───────────────────────────────────────────
func taste(k: int) -> void:
	var e := InputEventKey.new(); e.keycode = k as Key; e.pressed = true
	gc.call("_unhandled_input", e)

func _im_raum(id: String, w: String) -> void:
	var b: BuildingEntity = haus(id); var im: InteriorManager = gc.innen; var p: PlayerController = gc.player
	im.tueren_pruefen()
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
	p.global_position = im.raum.global_transform * Vector3(k.x, 0.02, k.z)
	p.rotation.y = atan2(-(ziel.x - k.x), -(ziel.z - k.z))
	for i in 4: await get_tree().process_frame
	ok(im.ziel_ware() == w, "%s: Arbeitsplatz gefunden (%s)" % [w, im.hinweis()])
	taste(KEY_E)
	ok(im.arbeitet() and gc.call("_is_minigame_active"), "%s: startet mit E" % w)
	if not im.arbeitet(): return
	_kandidaten = []; _kl = 0
	if ordner == "": await _abbruch(im, p, w)
	else: await _vorspielen(im, w)

func _abbruch(im: InteriorManager, p: PlayerController, w: String) -> void:
	for i in 60: await get_tree().process_frame
	var lager: float = ResourceSys.resources[w]
	taste(KEY_ESCAPE)
	for i in 900:
		await get_tree().process_frame
		if not im.arbeitet(): break
	ok(not im.arbeitet() and bool(gc._fp_mode) and p.movement_enabled and im.drinnen, "%s: ESC bricht nur das Spiel ab" % w)
	ok(float(ResourceSys.resources[w]) - lager < 3.0, "%s: Abbruch bringt nichts" % w)
	ok(absf(p.camera.position.y - PlayerController.EYE_HEIGHT) < 0.01 and absf(p.camera.position.x) < 0.01, "%s: Kamera wieder am Frettchen" % w)

func _vorspielen(im: InteriorManager, w: String) -> void:
	var vor: float = ResourceSys.resources[w]; var fertig_: bool = false; var bilder: int = 0
	for i in 1400:
		if im.spiel != null and im._gleiten >= 1.0 and im._nachlauf == 0.0:
			var g: Array = gut(im.spiel, w)
			im._zeiger = im._zeiger.lerp(g[0], 0.35) if w != "COOKED_MEAT" else g[0]; im._druck = bool(g[1])
		await get_tree().process_frame
		if film:
			nr += 1; await bild("%04d" % nr)
		elif i in [60, 200, 380]:
			bilder += 1; await bild("%s_%d" % [w, bilder])
		if im._nachlauf > 0.0 and not fertig_:
			fertig_ = true; print("  Können %.2f, dazu %.0f %s" % [im.spiel.guete(), float(ResourceSys.resources[w]) - vor, w])
			if not film:
				for q in 6: await get_tree().process_frame
				await bild("%s_9" % w)
		if not im.arbeitet(): break
	ok(fertig_ and not im.arbeitet(), "%s: gespielt und beendet" % w)
