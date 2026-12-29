extends Node
## Touch-Bedienung (v16.33): echte Finger-Ereignisse in der Kolonie und als Frettchen. Ohne Bild lauffähig.
var fehler: int = 0
var gc: Node; var ov: Control; var ui: Node

func ok(c: bool, was: String) -> void:
	print(("[ok]   " if c else "[FAIL] ") + was)
	if not c: fehler += 1

func warte(n: int = 2) -> void:
	for i in n: await get_tree().process_frame

func tipp(nr: int, p: Vector2, unten: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = nr; e.position = get_viewport().get_final_transform() * p; e.pressed = unten
	Input.parse_input_event(e); Input.flush_buffered_events()

func zieh(nr: int, von: Vector2, nach: Vector2, schritte: int = 6) -> void:
	var letzte: Vector2 = von; var x: Transform2D = get_viewport().get_final_transform()
	for i in schritte:
		var p: Vector2 = von.lerp(nach, float(i + 1) / schritte)
		var e := InputEventScreenDrag.new(); e.index = nr; e.position = x * p; e.relative = x.basis_xform(p - letzte); letzte = p
		Input.parse_input_event(e); Input.flush_buffered_events()

func mitte(n: String) -> Vector2: return (ov._knoepfe[n]["box"] as Control).get_global_rect().get_center()

func _ready() -> void:
	Vormacher.aus = true                                                 # Minispiele starten sofort, ohne Anleitung
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate(); add_child(main)
	await warte(5); main.get("_intro").skip(); await warte(5)
	gc = main.get("_game_ctrl"); gc.call("start_new_game", "SMALL", "finger", "Finger")
	ui = gc.get_node("GameUI/UIRoot"); ov = ui.get_node("TouchOverlay")
	var tut: Node = ui.get_node_or_null("Tutorial"); if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); GameState.dev_all_buildings = true
	TouchControlsSettings.enabled = true; TouchControlsSettings.changed.emit(true); await warte(6)
	var hud: Control = ui.get_node("HUD")
	var tempo: Control = hud.find_child("SpeedButtons", true, false)
	ok(tempo.is_visible_in_tree() and tempo.size.y >= 40.0, "Tempo-Knöpfe im HUD sind da und groß genug für Finger (%d)" % int(tempo.size.y))
	ok(ov.visible and ov._knoepfe["ZoomRein"]["box"].visible and not ov._knoepfe["Hoch"]["box"].visible, "Kolonie: Zoom ja, Steuerkreuz nein")
	await warte(90); ok((ui.get_node("GoalPanel").get("_box") as Control).is_visible_in_tree(), "Freddys Aufträge sind auch mit Touch-Knöpfen da")
	var leiste: Control = ui.get_node("BuildMenu"); var bild: Rect2 = get_viewport().get_visible_rect()
	for weit in [Vector2i(1560, 720), Vector2i(1280, 720), Vector2i(1280, 960)]:
		get_window().size = weit; await warte(4)
		for kat in ["", "WOHNEN"]:
			leiste.open_category(kat); await warte(4); bild = get_viewport().get_visible_rect()
			var r: Rect2 = leiste.get_global_rect(); var wo: String = "%dx%d, Karten %s: " % [int(bild.size.x), int(bild.size.y), "auf" if kat != "" else "zu"]
			ok(r.position.y < 50.0 and r.end.y < bild.size.y * 0.45 and bild.encloses(r), wo + "Bauleiste liegt oben (%s)" % r)
			ok(not r.intersects(hud.get_node("TopBar").get_global_rect()) and not r.intersects(hud.get_node("RightColumn").get_global_rect()), wo + "Bauleiste verdeckt weder Waren noch rechte Spalte")
			ok(not (ui.get_node("GoalPanel").get("_box") as Control).get_global_rect().intersects(r), wo + "Auftragstafel frei")
			_frei(wo.trim_suffix(": "))
	leiste.open_category("")
	get_window().size = Vector2i(1280, 720); await warte(4)
	_frei("Kolonie"); get_window().content_scale_factor = 1.15; await warte(4); _frei("Kolonie, große Schrift")
	ui.get_node("BuildMenu").open_category("WOHNEN"); await warte(4); _frei("Baumenü offen, große Schrift"); get_window().content_scale_factor = 1.0; await warte(4); _frei("Baumenü offen"); ui.get_node("BuildMenu").open_category(""); await warte(3)

	var vp: Vector2 = get_viewport().get_visible_rect().size; var m: Vector2 = vp * Vector2(0.4, 0.45)
	var ziel: Vector3 = gc._cam_target
	tipp(0, m, true); zieh(0, m, m + Vector2(120, 0)); tipp(0, m + Vector2(120, 0), false)
	ok(gc._cam_target.distance_to(ziel) > 1.0, "ein Finger verschiebt die Karte")
	var zoom: float = gc._cam_zoom
	tipp(0, m, true); tipp(1, m + Vector2(80, 0), true); zieh(1, m + Vector2(80, 0), m + Vector2(160, 0)); tipp(1, m + Vector2(160, 0), false); tipp(0, m, false)
	ok(gc._cam_zoom < zoom * 0.7, "zwei Finger auseinander: näher heran (%.1f statt %.1f)" % [gc._cam_zoom, zoom])
	zoom = gc._cam_zoom; tipp(0, mitte("ZoomRaus"), true); tipp(0, mitte("ZoomRaus"), false)
	ok(gc._cam_zoom > zoom, "Zoom-Knopf wirkt")

	var b: BuildingEntity = BuildingSys.buildings[0]
	gc._cam_target = gc.renderer.tile_to_world3d(b.tile_x, b.tile_y); gc._cam_zoom = 28.0; gc.call("_apply_camera"); await warte(3)
	var klicks: Array = [0]; var zaehl := func(_b): klicks[0] += 1
	GameState.building_selected.connect(zaehl)
	var p: Vector2 = gc.camera.unproject_position(gc.renderer.tile_to_world3d(b.tile_x, b.tile_y))
	var alle: Array = PopMgr.ferrets; PopMgr.ferrets = []               # sonst trifft der Tipp ein Frettchen vor dem Haus
	tipp(0, p, true); tipp(0, p + Vector2(2, 1), false); PopMgr.ferrets = alle; await warte(3); GameState.building_selected.disconnect(zaehl)
	ok(klicks[0] == 1, "ein Tipp auf ein Gebäude zählt genau einmal (%d)" % klicks[0])
	ok(ui.get_node("BuildingInfo").visible and ov.visible, "Gebäude-Tafel offen, Touch-Knöpfe bleiben")

	gc.call("_toggle_fp_mode"); await warte(3)
	ok(not ui.get_node("BuildingInfo").visible and ov.visible and ov._knoepfe["Benutzen"]["box"].visible, "Frettchen-Modus: Tafel zu, Knöpfe da")
	var blick: float = gc.player.rotation.y
	tipp(0, mitte("Hoch"), true); tipp(1, m, true); zieh(1, m, m + Vector2(90, 0))
	ok(Input.is_action_pressed("move_up") and absf(gc.player.rotation.y - blick) > 0.01, "gleichzeitig laufen und umsehen")
	tipp(2, mitte("Springen"), true); ok(Input.is_action_pressed("fp_jump") and Input.is_action_pressed("move_up"), "dazu springen"); tipp(2, mitte("Springen"), false)
	tipp(0, mitte("Hoch"), false); tipp(1, m, false)
	ok(not Input.is_action_pressed("move_up") and not Input.is_action_pressed("fp_jump"), "losgelassen heißt losgelassen")
	tipp(0, mitte("Hoch"), true); GameState.set_state(GameState.State.PAUSED); await warte(2)
	ok(not Input.is_action_pressed("move_up") and not ov.visible, "Pause lässt gehaltene Knöpfe los"); GameState.set_state(GameState.State.PLAYING); tipp(0, m, false); await warte(3)
	await _spiel(m); _texte()
	tipp(0, mitte("Verlassen"), true); tipp(0, m, false); await warte(3)
	ok(not bool(gc._fp_mode), "✖ führt zurück zur Kolonie")

	var f: Vector2i = gc.renderer.world3d_to_tile(gc._cam_target); ziel = gc._cam_target
	for x in range(-4, 5): for y in range(-4, 5):
		var k: Dictionary = gc.world[f.x + x][f.y + y]; if k.get("building") == null: k["biome"] = "PLAINS"
	GameState.set_placement("FIELD", "SET"); await warte(2)
	ok(ov._knoepfe["Abbrechen"]["box"].visible, "beim Malen gibt es ✖")
	tipp(0, m, true); zieh(0, m, m + Vector2(140, 60), 14); tipp(0, m + Vector2(140, 60), false)
	ok(FarmSys.fields.size() >= 2 and gc._cam_target.is_equal_approx(ziel), "ein Finger malt Felder (%d), die Karte steht still" % FarmSys.fields.size())
	tipp(0, mitte("Abbrechen"), true); tipp(0, m, false); await warte(2)
	ok(GameState.placement_mode.is_empty(), "✖ beendet das Malen")
	TouchControlsSettings.enabled = false; TouchControlsSettings.changed.emit(false); await warte(4)
	ok(not ov.visible and tempo.size.y < 40.0, "ohne Touch: Knöpfe weg, HUD wieder normal")
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

## Minispiel mit Fingern: wischen bewegt nur, kurz tippen und der E-Knopf lösen aus. Eingabe direkt geprüft, ohne ganzes Spiel.
func _spiel(m: Vector2) -> void:
	var im: InteriorManager = gc.get("innen"); im.spiel = WorkGame.neu("WOOD"); im.set_process(false); im.set_physics_process(false); await warte(2)
	ok(not ov._knoepfe["Hoch"]["box"].visible and not ov._knoepfe["Springen"]["box"].visible and ov._knoepfe["Benutzen"]["box"].visible and ov._knoepfe["Verlassen"]["box"].visible, "Minispiel: nur E und ✖ als Knöpfe")
	im._druck = false; im._zeiger = Vector2.ZERO
	tipp(0, m, true); zieh(0, m, m + Vector2(90, 0)); tipp(0, m + Vector2(90, 0), false)
	ok(im._zeiger.x > 0.2 and not im._druck, "Minispiel: wischen bewegt den Zeiger und löst nichts aus")
	tipp(0, m, true); tipp(0, m, false); ok(im._druck, "Minispiel: kurz tippen löst aus"); im._druck = false
	tipp(0, mitte("Benutzen"), true); ok(im._druck, "Minispiel: der E-Knopf löst sofort aus"); tipp(0, mitte("Benutzen"), false); im._druck = false
	im.spiel.free(); im.spiel = null; im.set_process(true); im.set_physics_process(true); await warte(2)
	ok(ov._knoepfe["Hoch"]["box"].visible, "danach ist das Steuerkreuz wieder da")

## Kein Hinweis darf bei Touch noch Maus oder Tasten nennen
func _texte() -> void:
	var tasten := RegEx.create_from_string("Maus|Pfeil(e|tasten)\\b|WASD|\\[[A-Z]+\\]|ESC|[Kk]lick|\\bTaste"); var n: int = 0; var schlecht: Array = []
	var alle: Array = []
	for w in WorkAnleitung.ALLE:
		for s in WorkAnleitung.ALLE[w]["s"]: alle.append(str(s[1]))
	for d in DirAccess.get_files_at("res://game/work"):
		if not d.trim_suffix(".remap").ends_with("Game.gd") or d.begins_with("WorkGame"): continue
		var sp: WorkGame = load("res://game/work/" + d.trim_suffix(".remap")).new()
		alle.append(sp.hilfe()); if "phase" in sp: sp.set("phase", 1); alle.append(sp.hilfe())
		sp.free(); n += 1
	for t in alle: print("       ", TouchControlsSettings.text(t))
	for spur in TutorialManager.TRACKS.values(): for s in spur["steps"]: alle.append(s["text"])
	for t in alle: if tasten.search(TouchControlsSettings.text(t)) != null: schlecht.append(TouchControlsSettings.text(t))
	ok(n >= 38 and schlecht.is_empty(), "%d Minispiele und die Einführung nennen bei Touch nur Finger und Knöpfe %s" % [n, schlecht])

## Kein runder Knopf liegt auf HUD-Spalte, Bauleiste oder Auftragstafel, und alle sind im Bild
func _frei(wo: String) -> void:
	var gut := true
	for n in ov._knoepfe:
		var box: Control = ov._knoepfe[n]["box"]
		if not box.visible: continue
		var r: Rect2 = box.get_global_rect()
		if r.end.y > get_viewport().get_visible_rect().size.y - 28.0: gut = false; print("       zu nah am unteren Rand: ", n, r)
		if not get_viewport().get_visible_rect().encloses(r): gut = false; print("       außerhalb: ", n, r)
		for pfad in ["HUD/RightColumn", "BuildMenu", "GoalPanel"]:
			var c: Control = ui.get_node(pfad); if pfad == "GoalPanel": c = c.get("_box")
			if c != null and c.is_visible_in_tree() and c.get_global_rect().intersects(r): gut = false; print("       liegt auf ", pfad, ": ", n, r, c.get_global_rect())
	ok(gut, wo + ": kein Knopf verdeckt etwas")
