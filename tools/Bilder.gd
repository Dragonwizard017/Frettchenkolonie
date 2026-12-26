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
	if on.call("info"):
		for b in BuildingSys.buildings:
			if b.id == "SMELTER": gc.call("_select_tile", b.tile_x, b.tile_y)
		await snap("info", 6); GameState.building_deselected.emit(); gc.renderer.selected_building = null
	for p in ["TechTreePanel", "ColonyPanel", "DistrictPanel", "AchievementPanel", "ExpeditionPanel", "GraveyardPanel", "LinePanel", "WorldMapPanel", "NeighborPanel"]:
		if not on.call(p): continue
		ui.get_node(p).call("open"); await snap(p, 5); (ui.get_node(p) as Control).hide()
	if on.call("profil"):
		GameState.ferret_selected.emit(PopMgr.ferrets[1]); await snap("profil"); (ui.get_node("FerretProfilePanel") as Control).hide()
	if on.call("minispiel"):
		ui.get_node("MinigameOverlay").call("start_wood", 10.0); await snap("minispiel"); ui.get_node("MinigameOverlay").call("hide")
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
