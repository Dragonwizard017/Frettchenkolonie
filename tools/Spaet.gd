extends Node
## Rechenzeit einer großen, späten Kolonie (150 Frettchen, rund 100 Betriebe) je Teil. Bild und Grafikkarte zählen hier nicht mit.
var gc: Node
func _ready() -> void:
	await get_tree().process_frame
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 6: await get_tree().process_frame
	if main.get("_intro") != null: main.get("_intro").skip()
	gc = main.get("_game_ctrl"); GraphicsSettings.set_realistic(false)
	gc.call("start_new_game", "MEDIUM", "qa-seed", "QA"); gc.call("bootstrap_test_colony"); GameState.dev_unlimited_storage = true
	gc.set_process(false)
	var h: Vector2i = ColonySys.get_hall_tile(0); var liste: Array = []
	for q in [["LUMBERJACK", 12], ["STORAGE", 16], ["SAWMILL", 10], ["QUARRY", 4], ["SMELTER", 4], ["IRON_MINE", 3], ["COAL_MINE", 2], ["BLAST_FURNACE", 3], ["HOUSE", 14], ["GARDEN", 8], ["WATER_PUMP", 6], ["RESEARCH_HUT", 3], ["WORKSHOP", 2]]:
		for i in q[1]: liste.append(q[0])
	for ring in range(2, 24):
		for x in range(h.x - ring, h.x + ring + 1):
			for y in range(h.y - ring, h.y + ring + 1):
				if liste.is_empty() or maxi(absi(x - h.x), absi(y - h.y)) != ring or (x + y * 2) % 3 == 0 or x < 1 or y < 1 or x >= gc.world_gen.w - 1 or y >= gc.world_gen.h - 1: continue
				var k: Dictionary = gc.world[x][y]
				if k.get("building") != null or str(k["biome"]) == "WATER" or k.get("resource_node") != null: continue
				var b: BuildingEntity = BuildingSys.build_free(liste[0], x, y, gc.world)
				if b != null: liste.pop_front(); gc.renderer.add_building(b)
	while PopMgr.ferrets.size() < 150:
		var f := FerretEntity.create_random(); f.pos = Vector2(h) + Vector2(randf_range(-4, 4), randf_range(-4, 4)); PopMgr.ferrets.append(f)
	for r in ResourceSys.resources: ResourceSys.resources[r] = 500.0
	ResourceSys.update_capacity(BuildingSys.buildings)
	for i in 600: DayNight.time = DayNight.day_length * 0.3; satt(); gc.call("_process", 0.1)
	print("[SPAET] Gebäude ", BuildingSys.buildings.size(), " Frettchen ", PopMgr.ferrets.size(), " ohne Arbeit ", PopMgr.ferrets.filter(func(f): return f.assigned_building == null).size())
	var dt: float = 1.0 / 60.0
	var gruppe: Array = PopMgr.ferrets
	mess("  Laune", func(): PopMgr._apply_happiness_bonuses(0, gruppe, dt), 100)
	mess("  Betten", func(): PopMgr._assign_homes(0, gruppe), 100)
	mess("  Versorgung alles", func(): PopMgr._update_colony(0, gruppe, dt, true), 100)
	mess("  Quellen wachsen", func(): WorldGenerator.tick_resource_nodes(gc.world, dt), 100)
	mess("  Frettchen denken", func(): denken(dt), 100)
	mess("  _balance_staff", func(): PopMgr._balance_staff(0, gruppe), 30)
	var je: Dictionary = {}
	for i in 100:
		for f in gruppe:
			var k: String = "%s %s" % [f.assigned_building.id if f.assigned_building != null else "-", f.work_state]; var t0: int = Time.get_ticks_usec(); f.update(dt, gc.world, true)
			var e: Array = je.get(k, [0, 0]); e[0] += Time.get_ticks_usec() - t0; e[1] += 1; je[k] = e
	var ks: Array = je.keys(); ks.sort_custom(func(a, b): return je[a][0] > je[b][0])
	for k in ks.slice(0, 12): print("[SPAET]     %-36s %.2f ms je Bild, %.3f ms je Frettchen" % [k, je[k][0] / 100000.0, je[k][0] / 1000.0 / je[k][1]])
	var art: Dictionary = {}
	for i in 100:
		for b in BuildingSys.buildings:
			var t1: int = Time.get_ticks_usec(); b.update(dt, true, gc.world); var e1: Array = art.get(b.id, [0, 0]); e1[0] += Time.get_ticks_usec() - t1; e1[1] += 1; art[b.id] = e1
	var as_: Array = art.keys(); as_.sort_custom(func(a, b): return art[a][0] > art[b][0])
	for k in as_.slice(0, 8): print("[SPAET]     %-24s %.2f ms je Bild, %d Stück" % [k, art[k][0] / 100000.0, art[k][1] / 100])
	mess("  Platz und Tank", func(): ResourceSys.update_capacity(BuildingSys.buildings); ResourceSys.update_water_capacity(BuildingSys.buildings), 100)
	mess("  Arbeitsort", func(): orte(), 100)
	mess("  Erdhügel", func(): huegel(), 100)
	for lauf in 1:
		mess("gesamt", func(): gc.call("_process", dt), 300)
		mess("BuildingSys", func(): BuildingSys.update(dt, true, gc.world), 300)
		mess("PopMgr", func(): PopMgr.update(dt, true, gc.world), 300)
		mess("Frettchen zeichnen", func(): gc.renderer.update_ferrets(PopMgr.ferrets, dt), 300)
		mess("Bau", func(): gc.call("_process_construction", dt), 300)
		mess("Licht", func(): gc.call("_update_day_night_visuals"), 300)
		mess("Felder", func(): FarmSys.update(dt), 300)
		mess("Wasser", func(): WaterSys.update(0.1, gc.world), 60)
		mess("Wasser zeichnen", func(): gc.renderer.refresh_water(gc.world), 30)
		mess("Pflanzen", func(): gc.renderer.refresh_vegetation(false), 30)
		mess("Lagerschilder", func(): gc.renderer.refresh_storage_labels(BuildingSys.buildings), 30)
		mess("Gebäude bewegen", func(): gc.renderer.refresh_building_anims(BuildingSys.buildings), 30)
	get_tree().quit()
func denken(dt: float) -> void:
	for f in PopMgr.ferrets: f.update(dt, gc.world, true)
func orte() -> void:
	for i in PopMgr.ferrets.size(): gc.renderer._arbeitsort_gemerkt(gc.renderer._ferret_nodes[i], PopMgr.ferrets[i])
func huegel() -> void:
	for i in PopMgr.ferrets.size(): gc.renderer._update_mound(gc.renderer._ferret_nodes[i], PopMgr.ferrets[i], Vector3.ZERO)
func satt() -> void:
	for f in PopMgr.ferrets: for q in f.needs: f.needs[q] = 100.0
func mess(n: String, f: Callable, wie_oft: int) -> void:
	var summe: int = 0; var max_: int = 0
	for i in wie_oft:
		var t: int = Time.get_ticks_usec(); f.call(); var d: int = Time.get_ticks_usec() - t; summe += d; max_ = maxi(max_, d)
	print("[SPAET] %-20s %.2f ms, höchstens %.1f ms" % [n, summe / 1000.0 / wie_oft, max_ / 1000.0])
