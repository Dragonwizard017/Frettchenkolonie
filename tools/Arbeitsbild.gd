extends Node
## Sichtpruefung der Frettchen bei der Arbeit: kleines Dorf, je Gebaeude zwei Arbeiter, dazu Baum, Busch, Fels, Baustelle, Traeger.
## godot --path FK_3D --resolution 1280x720 res://_t/Arbeitsbild.tscn -- <ordner/> [alles|a|b|c|d] [film]
const HAEUSER := [["SAWMILL",-3,-2],["WORKSHOP",-1,-2],["COOKHOUSE",1,-2],["SMELTER",3,-2],["LARGE_STORAGE",-3,0],["WELL",-1,0],["FARMHOUSE",1,0],["GARDEN",3,0],
	["FORESTER",-3,2],["RESEARCH_HUT",-1,2],["OBSERVATORY",1,2],["TAVERN",3,2],["COAL_MINE",-3,4],["THEATER",-1,4],["LUMBERJACK",5,0],["BERRY_GATHERER",5,2],["QUARRY",5,-2]]
const KAMERAS := {"alles": [11.0, 0.5, 1.0], "a": [4.6, -2.0, -1.6], "b": [4.6, 2.2, -1.6], "c": [4.6, -2.0, 1.8], "d": [4.6, 2.2, 1.8], "e": [4.0, 0.2, 5.6], "f": [4.6, 4.8, 4.6], "g": [4.4, -1.4, 4.4]}
func _ready():
	var a := OS.get_cmdline_user_args(); var out: String = a[0]; var welche: String = a[1] if a.size() > 1 else "alles"
	seed(7); RenderingServer.render_loop_enabled = false
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 5: await get_tree().process_frame
	main.get("_intro").skip()
	var gc = main.get("_game_ctrl"); gc.start_new_game("MEDIUM", "qa-seed", "T")
	for i in 5: await get_tree().process_frame
	var best := Vector2i(20, 20); var bs := -1.0e9
	for x in range(12, gc.world.size() - 12):
		for y in range(12, gc.world[x].size() - 12):
			var s := 0.0
			for dx in range(-7, 8):
				for dy in range(-7, 8):
					var t: Dictionary = gc.world[x + dx][y + dy]
					if t["building"] != null: s -= 100.0
					if t["biome"] in ["WATER", "BEACH", "MOUNTAIN"]: s -= 10.0
			if s > bs: bs = s; best = Vector2i(x, y)
	var h: float = gc.world[best.x][best.y]["height"]
	for dx in range(-7, 8):
		for dy in range(-7, 8):
			var t: Dictionary = gc.world[best.x + dx][best.y + dy]
			t["height"] = h; t["resource_node"] = null; t["biome"] = "PLAINS"
	var quellen := {"LUMBERJACK": [Vector2i(4, 4), "WOOD"], "BERRY_GATHERER": [Vector2i(6, 4), "BERRIES"], "QUARRY": [Vector2i(4, 6), "STONE"]}
	for q in quellen.values(): gc.world[best.x + q[0].x][best.y + q[0].y]["resource_node"] = {"type": q[1], "amount": 100.0, "max_amount": 100.0}
	var leute: Array = PopMgr.ferrets; leute.clear()
	for e in HAEUSER:
		var b: BuildingEntity = BuildingSys.build_free(e[0], best.x + e[1], best.y + e[2], gc.world)
		if b == null: print("[S] FEHLT ", e); continue
		b.is_active = true; b.needs_input = false
		for k in 2: leute.append(_neu(leute.size(), b, Vector2(b.tile_x + 0.5, b.tile_y + 0.5), "WORKING"))
		if quellen.has(e[0]):
			for k in 2:
				var f: FerretEntity = leute[-1 - k]; f.harvest_tile = best + quellen[e[0]][0]
				f.pos = Vector2(f.harvest_tile) + Vector2(0.5, 0.5); f.target_pos = f.pos; f.work_state = "HARVESTING"
	var bau: BuildingEntity = BuildingSys.build_free("HOUSE", best.x + 6, best.y + 6, gc.world)
	bau.is_under_construction = true; bau.construction_progress = 0.6 * bau.construction_work_needed
	for k in 2:
		var f := _neu(3 * k, null, Vector2(bau.tile_x + 0.5, bau.tile_y + 0.5), "BUILDING"); f.construction_site = bau; leute.append(f)
	var i := 0
	for w in ["WOOD", "STONE", "BERRIES", "PLANKS", "WATER"]:
		var f := _neu(60 + i, null, Vector2(best) + Vector2(-2.6 + i * 1.3, 3.5), "HAUL_TO_WAREHOUSE")
		f.carry_inventory = {w: 5.0}; f.target_pos = f.pos + Vector2(3, 0); leute.append(f); i += 1
	for x in 2:                                               # zwei Geschwächte
		var f := _neu(70 + x, null, Vector2(best) + Vector2(-2.4 + x * 1.2, 5.6), "IDLE")
		f.health = 20.0; f.target_pos = f.pos + Vector2(3, 0); leute.append(f)
	i = 0
	for c in ["Look", "Groom", "Eat"]:
		var f := _neu(80 + i, null, Vector2(best) + Vector2(1.3 + i * 0.7, 5.4), "IDLE")
		if "play_clip" in f: f.set("play_state", "REST"); f.set("play_clip", c)
		leute.append(f); i += 1
	gc.set_process(false); gc.renderer.build_world()
	for k in 4: await get_tree().process_frame
	for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
	for c in main.get_children(): if c is Control: c.visible = false
	for l in main.find_children("*", "Label3D", true, false): l.visible = false
	DayNight.time = DayNight.day_length * 0.35
	for q in 3: gc._update_day_night_visuals()
	for k in 60: _bild(gc, leute, 0.05)
	var z := {}
	for k in leute.size(): z[k] = str(gc.renderer._ferret_nodes[k].get_meta("cur_clip", "?"))
	print("[S] ", z.values())
	var film: bool = a.size() > 2
	for name in (KAMERAS.keys() if welche == "alle" else Array(welche.split(","))):
		var c: Array = KAMERAS[name]
		gc._cam_zoom = c[0]; gc._cam_target = gc.renderer.tile_to_world3d(best.x, best.y) + Vector3(c[1] * 2.0, 0, c[2] * 2.0); gc._apply_camera()
		RenderingServer.render_loop_enabled = true
		for n in (16 if film else 1):
			if film: _bild(gc, leute, 0.1)
			for q in (1 if film else 3): await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + name + ("_%02d" % n if film else "") + ".png")
		RenderingServer.render_loop_enabled = false
	get_tree().quit()

func _neu(nr: int, b: BuildingEntity, p: Vector2, st: String) -> FerretEntity:
	var f: FerretEntity = FerretEntity.create_random(); f.look_seed = nr * 7919 + 13
	f.pos = p; f.target_pos = p
	if b != null: b.assign_worker(f)
	f.work_state = st
	return f

func _bild(gc, leute: Array, dt: float) -> void:
	if gc.renderer.get_method_argument_count("update_ferrets") > 1: gc.renderer.update_ferrets(leute, dt)
	else: gc.renderer.update_ferrets(leute)
	for n in gc.renderer._ferret_nodes:
		var ap: AnimationPlayer = n.get_meta("anim_player")
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.advance(dt)
