extends Node
## Bilder aus dem Spiel rund um den Frettchenbaum: -- <ordner/>   (zeichnet selbst, geht auch bei ausgeschaltetem Bildschirm)
func _init() -> void: RenderingServer.render_loop_enabled = false
var gc: Node
func snap(n: String, k: int = 8) -> void:
	for i in k:
		await get_tree().process_frame
		if i >= k - 3: RenderingServer.force_draw(false, 0.05)
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], n], 0.9); print("[BILD] ", n)
func lauf(s: float) -> void:
	for i in int(s * 10.0):
		gc.call("_process", 0.1)
		if i % 20 == 0: await get_tree().process_frame
func zu(b: BuildingEntity, zoom: float) -> void:
	var o: Vector3 = (gc.renderer as WorldRenderer3D).tile_to_world3d(b.tile_x, b.tile_y); gc.set("_cam_target", Vector3(o.x, 0, o.z)); gc.set("_cam_zoom", zoom); gc.call("_apply_camera")
func _ready() -> void:
	GraphicsSettings.realistic = false; get_window().size = Vector2i(1600, 900)
	var main = load("res://scenes/Main.tscn").instantiate(); add_child(main)
	for i in 4: await get_tree().process_frame
	if main.get("_intro") != null: main.get("_intro").skip()
	gc = main.get("_game_ctrl")
	gc.call("start_new_game", "SMALL", "qa-seed", "Bild"); var ui: Node = gc.get_node("GameUI/UIRoot"); (ui.get_node("Tutorial")).call("_finish")
	GameState.current_state = GameState.State.PLAYING
	var b: BuildingEntity = BuildingSys.hauptbaum(); await lauf(3.0); zu(b, 16.0); await snap("1_start")
	var p: Probe = Probe.alle().filter(func(q): return q.id == "frettchenbaum")[0]
	for s in p.schritte(gc): (s["fn"] as Callable).call()
	(ui.get_node("Tutorial")).call("_finish"); GameState.current_state = GameState.State.PLAYING
	b = BuildingSys.hauptbaum(); await lauf(3.0); zu(b, 18.0); await snap("2_eisenzeit")
	gc.call("_select_tile", b.tile_x, b.tile_y); await snap("3_fenster")
	Auftraege.tun("ausbauen", [b.tile_x, b.tile_y]); await lauf(60.0); await snap("4_material")
	for i in 40:
		if not b.is_rebuild: break
		await lauf(20.0)
		if b.is_fully_supplied(): b.construction_progress = maxf(b.construction_progress, b.construction_work_needed - 3.0)
	print("Stufe ", b.level, " Rebuild ", b.is_rebuild, " ", b.delivered_resources)
	GameState.building_deselected.emit(); await lauf(12.0); zu(b, 13.0)
	for i in 30: await get_tree().process_frame
	await snap("5_fest")
	await lauf(45.0); zu(b, 13.0); await snap("6_danach")
	gc.innen.hinlaufen(b)
	for i in 30: await get_tree().process_frame
	await snap("7_tuer", 20)
	get_tree().quit()
