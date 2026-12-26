extends Node
# Spielt eine echte Kolonie ohne Dev-Hilfen: baut der Reihe nach, forscht, 40 Spieltage.
func _ready():
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 5: await get_tree().process_frame
	main.get("_intro").skip()
	for i in 5: await get_tree().process_frame
	var gc = main.get("_game_ctrl")
	seed(11); gc.start_new_game("MEDIUM", "qa-seed", "J")
	gc.set_process(false)
	var plan = ["LUMBERJACK","BERRY_GATHERER","WELL","HOUSE","QUARRY","RESEARCH_HUT","HOUSE","LUMBERJACK","SAWMILL","HOUSE","GATHERING_PLACE","STORAGE","BERRY_GATHERER","WELL","HOUSE","RESEARCH_HUT","WORKSHOP","FARMHOUSE","COOKHOUSE","HOUSE","LARGE_STORAGE","HOUSE","WATER_TOWER","TAVERN","HOUSE","RESERVOIR","IRON_MINE","SMELTER","HOUSE","HOUSE"]
	var pi := 0; var cx = gc.world_gen.w/2; var last = -1; var fields := 0
	var t := 0.0; var n := 0
	while DayNight.day_count < int(OS.get_cmdline_user_args()[0]):
		step(gc, 0.2); t += 0.2; n += 1
		if n % 8 == 0: await get_tree().process_frame
		if n % 40 == 0:
			if pi < plan.size():
				var bid = plan[pi]
				if bid in TechTreeSys.get_unlocked_buildings() and BuildingSys.can_build(bid) and BuildingSys.get_construction_sites().size() < 2:
					var p = gc._find_free_tile_ring(cx, cx, gc.world, 2, 14)
					if bid in ["WELL","WATER_TOWER"]:
						var w = gc._bootstrap_find_free_tiles(cx, cx, gc.world, 1, true)
						if w.size() > 0: p = w[0]
					var ok = BuildingSys.build(bid, p.x, p.y, gc.world)
					if ok: pi += 1
			for nid in TechTreeSys.NODES: if TechTreeSys.can_unlock_node(nid): TechTreeSys.unlock_node(nid)
			var ne = TechTreeSys.get_next_epoch_id()
			if ne != "" and TechTreeSys.can_unlock_epoch(ne): TechTreeSys.unlock_epoch(ne); print("[J] Tag ", DayNight.day_count, " -> ", ne)
			if fields < 8 and TechTreeSys.get_epoch() >= 2:
				var q = gc._find_free_tile_ring(cx+8, cx, gc.world, 0, 8)
				if q.x >= 0: FarmSys.register_field(q.x, q.y, 0); fields += 1
		if DayNight.day_count != last:
			last = DayNight.day_count
			if last % 2 == 0: print("[J] Tag %d %s Bev %d tot %d Beeren %d Essen %d Wasser %d/%d Laune %d Kap %d %d/%d Bau %d Forsch %d" % [last, SeasonSys.get_season_name(), PopMgr.get_count(), PopMgr.dead_ferrets.size(), ResourceSys.resources["BERRIES"], ResourceSys.resources["FOOD"]+ResourceSys.resources["BREAD"], ResourceSys.water, ResourceSys.water_capacity, PopMgr.total_happiness, GoalSys.chapter+1, GoalSys.get_completed_count(), GoalSys.get_total_count(), pi, ResourceSys.science])
			if false:
				for b in BuildingSys.buildings: print("[D]    ", b.id, " bau=", b.is_under_construction, " ", b.delivered_resources, " arb=", b.assigned_workers.size(), " lager=", b.local_storage, " ", b.assigned_workers.map(func(w): return w.work_state))
				print("[D]    ", ResourceSys.resources["WOOD"], " Holz ", ResourceSys.resources["STONE"], " Stein, ruhig=", PopMgr.ferrets.filter(func(f): return f.assigned_building == null).size())
			await get_tree().process_frame
	get_tree().quit()

var dprev := -1
func step(gc, dt):
	DayNight.update(dt); DroughtSys.update(dt); FarmSys.update(dt); WaterSys.update(dt, gc.world)
	if dprev != DayNight.day_count: dprev = DayNight.day_count; SeasonSys.update(dprev)
	if DroughtSys.is_drought:
		ResourceSys.remove_water(PopMgr.get_count(0) * 0.03 * dt)
		if ResourceSys.water < 1.0:
			for f in PopMgr.ferrets: f.needs["water"] = maxf(0.0, f.needs["water"] - 2.0 * dt)
	BuildingSys.update(dt, DayNight.is_day, gc.world); PopMgr.update(dt, DayNight.is_day, gc.world); gc._process_construction(dt)
