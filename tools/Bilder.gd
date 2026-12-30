extends Node
## Sichtprüfung: viele Ansichten in EINEM Lauf (spart Startzeit). Unter xvfb:
##   ... --rendering-driver vulkan --resolution 1280x720 res://_t/Bilder.tscn -- /pfad/ordner [ansicht,ansicht]
var gc: Node
var main: Node
var dir: String
func snap(n: String, frames: int = 4) -> void:
	for i in frames: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("[BILD] ", n)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	var want: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray()
	GraphicsSettings.realistic = false
	main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 4: await get_tree().process_frame
	if main.get("_intro") != null: main.get("_intro").skip()
	for i in 4: await get_tree().process_frame
	gc = main.get("_game_ctrl")
	var ui: Node = gc.get_node("GameUI/UIRoot")
	var on := func(n: String) -> bool: return want.is_empty() or n in want
	if on.call("start"):
		gc.call("start_new_game", "SMALL", "qa-seed", "QA")
		await snap("start", 8)
		(ui.get_node("Tutorial") as TutorialManager).start("basic"); await snap("tutorial")
		(ui.get_node("Tutorial") as TutorialManager).call("_finish")
	gc.call("start_new_game", "SMALL", "qa-seed", "QA"); gc.call("bootstrap_test_colony")
	for i in 30: gc.call("_process", 0.1)
	if on.call("kolonie"): await snap("kolonie", 8)
	if on.call("leiste"):
		var bm: Node = ui.get_node("BuildMenu")
		for k in bm.KATEGORIEN:
			bm.open_category(k["id"]); await snap("leiste_" + str(k["id"]))
		bm._suchfeld.text = "wasser"; bm.refresh(); await snap("leiste_suche")
		bm.open_category("ROHSTOFFE"); await snap("leiste_vor_tipp", 2)
		bm._tip_btn = bm._container.get_child(0); bm._tip_bid = "LUMBERJACK"; bm.debug_mouse = bm._tip_btn.get_global_rect().get_center()
		bm._tip_show(); await snap("leiste_tipp"); bm._tip_hide(); bm.debug_mouse = Vector2(-1, -1)
		for b in BuildingSys.buildings:
			if b.id == "SMELTER": gc.call("_select_tile", b.tile_x, b.tile_y)
		await snap("leiste_info", 6); GameState.building_deselected.emit(); gc.renderer.selected_building = null
		bm.open_category("ESSEN"); GameState.set_placement("BUILDING", "WELL"); get_window().content_scale_factor = 1.15; await snap("leiste_gross", 6)
		get_window().content_scale_factor = 1.0; GameState.cancel_placement(); await get_tree().process_frame
		TouchControlsSettings.enabled = true; ui.get_node("TouchOverlay").show(); await snap("leiste_touch", 6)
		TouchControlsSettings.enabled = false; ui.get_node("TouchOverlay").hide(); bm.open_category("")
	if on.call("menues"):
		var hud: Node = ui.get_node("HUD"); var bi: Node = ui.get_node("BuildingInfo")
		await snap("m_zu"); GameState.dev_all_buildings = true
		for g in hud.GRUPPEN:
			hud.open_group(g["id"]); await snap("m_gruppe_" + str(g["id"]))
		hud.open_goods(true); await snap("m_waren"); hud.close_popups()
		for b in BuildingSys.buildings:
			if b.id == "SMELTER": gc.call("_select_tile", b.tile_x, b.tile_y)
		await snap("m_info", 6); bi._more_btn.button_pressed = true; await snap("m_info_mehr", 6)
		get_window().content_scale_factor = 1.15; hud.open_group("KOLONIE"); await snap("m_gross", 6); hud.open_goods(true); await snap("m_gross_waren", 6)
		get_window().content_scale_factor = 1.0; hud.close_popups(); bi._more_btn.button_pressed = false
		GameState.building_deselected.emit(); gc.renderer.selected_building = null
		TouchControlsSettings.enabled = true; ui.get_node("TouchOverlay").show(); hud.open_group("KOLONIE"); await snap("m_touch", 6)
		TouchControlsSettings.enabled = false; ui.get_node("TouchOverlay").hide()
		GameState.toggle_pause(); var pm: Node = ui.get_node("PauseMenu"); pm._show_page("NavSettings")
		for t in ["Ton", "Grafik", "Steuerung", "Spiel"]:
			pm._show_tab(t); await snap("m_set_" + t)
		GameState.toggle_pause(); GameState.dev_all_buildings = false
	if on.call("auftraege"):                                              # Freddys Aufträge je Kapitel und die Karte zur neuen Epoche
		for k in GoalSys.CHAPTERS.size():
			GoalSys.finished = false; GoalSys.completed = {}; GoalSys.chapter = k; ui.get_node("GoalPanel").call("_refresh"); await snap("auftraege_%d" % (k + 1), 4)
		TouchControlsSettings.enabled = true; ui.get_node("TouchOverlay").show(); await snap("auftraege_touch", 6)
		TouchControlsSettings.enabled = false; ui.get_node("TouchOverlay").hide()
		var karte: Control = null
		for c in ui.get_children(): if c.get_script() != null and str(c.get_script().resource_path).ends_with("UnlockExplainer.gd"): karte = c
		for e in ["EPOCH_2", "EPOCH_5"]: karte._queue = [e, "SAWMILL"]; karte._show_next(); await snap("karte_" + e, 4)
		karte._queue = []; karte.hide()
		var baum: BuildingEntity = BuildingSys.hauptbaum(); BuildingSys.ausbauen(baum)      # wächst gerade: Knopf, Auftrag und Infofenster nennen die Ware, die fehlt
		for r in baum.costs: baum.delivered_resources[r] = float(baum.costs[r]) * (0.3 if r == baum.costs.keys()[-1] else 1.0)
		gc.call("_select_tile", baum.tile_x, baum.tile_y); ui.get_node("BuildMenu").refresh(); ui.get_node("GoalPanel").call("_refresh"); await snap("baum_waechst", 6)
		GameState.building_deselected.emit(); gc.renderer.selected_building = null
	if on.call("info"):
		for b in BuildingSys.buildings:
			if b.id == "SMELTER": gc.call("_select_tile", b.tile_x, b.tile_y)
		await snap("info", 6); GameState.building_deselected.emit(); gc.renderer.selected_building = null
	for p in ["TechTreePanel", "ColonyPanel", "DistrictPanel", "AchievementPanel", "ExpeditionPanel", "GraveyardPanel", "LinePanel", "WorldMapPanel", "NeighborPanel"]:
		if not on.call(p): continue
		ui.get_node(p).call("open"); await snap(p, 5); (ui.get_node(p) as Control).hide()
	if on.call("profil"):
		GameState.ferret_selected.emit(PopMgr.ferrets[1]); await snap("profil"); (ui.get_node("FerretProfilePanel") as Control).hide()
	if on.call("leben"):
		var h: Vector2i = ColonySys.get_hall_tile(0)
		gc.set("_cam_zoom", 9.0); gc.set("_cam_target", gc.renderer.tile_to_world3d(h.x, h.y)); gc.call("_apply_camera")
		for i in PopMgr.ferrets.size():
			var fe: FerretEntity = PopMgr.ferrets[i]; fe.home = null; fe.is_sleeping = false
			fe.pos = Vector2(h) + Vector2(1.0, 1.0)
		DayNight.time = DayNight.day_length * 0.8
		for i in 90:
			gc.call("_process", 0.1); await get_tree().process_frame
		await snap("leben", 4)
	if on.call("kapitel"):
		(ui.get_node("StoryPanel")).call("_open_chapter", 1); await snap("kapitel", 6); (ui.get_node("StoryPanel/ChapterCard") as Control).hide()
	if on.call("finale"):
		(ui.get_node("StoryPanel")).call("_open_finale"); await snap("finale", 6)
	get_tree().quit()
