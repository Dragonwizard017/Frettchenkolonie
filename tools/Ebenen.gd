extends Node
## Absturz-Test (v16.43): Minispiel draußen neben einem Haus mit Tür. Das Haus wechselt die Darstellungsebene, die Lampe des Spiels verschwindet,
## der Raum schließt. Mit Forward+ stürzte Godot dabei ab. Nur im FENSTERMODUS sinnvoll, headless zeichnet Godot nicht und merkt nichts.
## Danach im Protokoll nach "did not unpair" suchen: Es darf nicht vorkommen.
var gc: Node = null

func bilder(n: int) -> void:
	for i in n: await get_tree().process_frame; RenderingServer.force_draw()

func taste(k: Key) -> void:
	for an in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = an; get_viewport().push_input(e)

func _ready() -> void:
	Vormacher.aus = true; await get_tree().process_frame
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate(); add_child(main)
	await get_tree().process_frame; main.get("_intro").skip(); await get_tree().process_frame
	gc = main.get("_game_ctrl")
	var p := EbenenWelt.new(); p.id = "ebenen"; main.call("_on_probe", p)
	for i in 3000:
		if Probe.aktiv != null and not (main.get("_loading") as Control).visible: break
		await get_tree().process_frame
	var im: InteriorManager = gc.innen; var pl: PlayerController = gc.player; var r: WorldRenderer3D = gc.renderer
	gc.call("_toggle_fp_mode"); MenuManager.close_all(); GameState.set_state(GameState.State.PLAYING); await bilder(3); im.tueren_pruefen()
	var haus: BuildingEntity = p.orte["haus"]; var tuer: DoorPortal = im._tueren[haus]
	var fern: Vector3 = r.tile_to_world3d(p.mitte.x + 11, p.mitte.y + 11); var erwischt: int = 0
	for runde in 6:
		pl.teleport_to(fern, 0.0); await bilder(4)                                    # weit weg: Raum ist zu
		pl.teleport_to(tuer.global_transform * Vector3(0, 0, 1.2), tuer.rotation.y); pl.global_position.y -= 1.0
		gc._fp_target_kind = "NODE"; gc._fp_target_res = "WOOD"; gc._fp_target_tile = p.orte["baum"]; gc._fp_target_site = null
		im.arbeit_draussen("WOOD", p.orte["baum"])
		RenderingServer.force_draw()                                                   # Lampe und Haus sind jetzt verknüpft
		var los: bool = im.arbeitet()
		for i in 400:
			await bilder(1)
			if im.raum != null: break
		if los and im.raum != null: erwischt += 1
		im.abbrechen(true); await bilder(3)
	pl.teleport_to(fern, 0.0); await bilder(4)
	print("[TEST] Lage %d-mal hergestellt" % erwischt); print("[TEST] FERTIG - %d Fehler" % (0 if erwischt > 2 else 1)); get_tree().quit(0 if erwischt > 2 else 1)

class EbenenWelt extends Probe:
	func titel() -> String: return "Ebenen"
	func neues() -> Array: return ["Test"]
	func liste() -> Array: return [{"text": "Test"}]
	func welt() -> void:
		technik(5, 5); baue("LUMBERJACK", -5, 0, "haus", 1)
		for x in [-7, -3]: vorkommen("WOOD", x, 2)
		orte["baum"] = mitte + Vector2i(-7, 2)
