extends Node
## Mehrspieler (v16.36): Vermittler mit Störern, dann Gastgeber (dieses Programm) und zwei Gäste (eigene Programme) auf diesem Rechner.
## Am Ende muss die Welt der Gäste der des Gastgebers gleichen. Ohne Bild lauffähig, benutzt nur 127.0.0.1.
var fehler: int = 0
var main: Node = null
var gc: Node = null
var netz: Mehrspieler = null
const PORT: int = 18070
const DATEI: String = "user://netztest_%d.bin"

func ok(c: bool, was: String) -> void:
	print(("[ok]   " if c else "[FAIL] ") + was)
	if not c: fehler += 1

func bis(f: Callable, sek: float) -> bool:
	var ende: int = Time.get_ticks_msec() + int(sek * 1000.0)
	while Time.get_ticks_msec() < ende:
		if f.call(): return true
		await get_tree().process_frame
	return f.call()

func ruhe(sek: float) -> void: await bis(func(): return false, sek)

func _ready() -> void:
	Vormacher.aus = true                                                 # Minispiele starten sofort, ohne Anleitung
	Engine.max_fps = 60
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() >= 3 and a[0] == "gast":
		if int(a[2]) == 5: await _gast_eigen(a[1])
		elif int(a[2]) == 6: await _gast_abgleich(a[1])
		elif int(a[2]) == 7: await _gast_gross(a[1])
		elif int(a[2]) == 8: await _gast_handel(a[1])
		elif int(a[2]) == 9: await _gast_arbeit(a[1])
		else: await _gast(a[1], int(a[2]))
		return
	var nur: String = a[1] if a.size() > 1 else ""                # "vermittler", "spiel", "wieder", "eigen", "abgleich", "gross", "handel" oder "arbeit", sonst alles
	if nur in ["", "vermittler"]: _fenster_pruefen(); await _vermittler_pruefen()
	if nur in ["", "spiel"]: await _spiel(); await _gastgeber()
	if nur in ["", "wieder"]:
		if main == null: await _spiel()
		await _wiederkommen()
	if nur in ["", "eigen"]:
		if main == null: await _spiel()
		await _eigen()
	if nur in ["", "abgleich"]:
		if main == null: await _spiel()
		await _version(); await _abgleich()
	if nur in ["", "gross"]:
		if main == null: await _spiel()
		await _gross()
	if nur in ["", "handel"]:
		if main == null: await _spiel()
		await _handel()
	if nur in ["", "arbeit"]:
		if main == null: await _spiel()
		await _arbeit()
	print("[TEST] FERTIG - %d Fehler" % fehler); get_tree().quit(1 if fehler > 0 else 0)

func _spiel() -> void:
	main = (load("res://scenes/Main.tscn") as PackedScene).instantiate(); add_child(main)
	await ruhe(0.3); main.get("_intro").skip(); await ruhe(0.3)
	gc = main.get("_game_ctrl"); netz = gc.netz

## Schalter "Server über Tailscale": einmal eingetippt, danach reicht der Schalter
func _fenster_pruefen() -> void:
	var c := ConfigFile.new(); c.set_value("netz", "name", "Mia"); c.set_value("netz", "adresse", "https://spiel.beispiel.ts.net/raum"); c.save(NetzPanel.DATEI)
	var netz_: Mehrspieler = Mehrspieler.new(); var p := NetzPanel.new(); add_child(p); p.beitritt_bauen(netz_)
	ok(p._server.button_pressed and p._server_text.text == "spiel.beispiel.ts.net" and not p._server_box.visible and not p._direkt.visible, "Früher eingetippte Adresse: Der Schalter ist an, nichts mehr abzutippen")
	p._server.button_pressed = false; ok(p._direkt.visible and not p._server_zeile.visible, "Schalter aus: Feld für das Heimnetz")
	p._merken(); var q := NetzPanel.new(); add_child(q); q.raum_bauen()
	ok(not q._server.button_pressed and q._heimnetz.visible, "Der Schalter merkt sich seine Stellung"); q._server.button_pressed = true
	ok(q._server_text.text == "spiel.beispiel.ts.net" and not q._heimnetz.visible, "Und die Adresse gilt auch beim Eröffnen")
	ok(Mehrspieler.adresse_bauen(q.kurz(q._server_feld.text)) == "wss://spiel.beispiel.ts.net/raum", "Verschlüsselte Adresse")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NetzPanel.DATEI)); q._server_feld.text = ""; q._server.button_pressed = false; q._server.button_pressed = true
	ok(q._server_box.visible, "Ohne Adresse fragt das Spiel einmal danach")
	p.queue_free(); q.queue_free(); netz_.queue_free()

# ── Vermittler allein ───────────────────────────────────────────────────────

func _verbinde(port: int) -> WebSocketPeer:
	var w := WebSocketPeer.new(); w.outbound_buffer_size = 4000000; w.inbound_buffer_size = 4000000
	w.connect_to_url("ws://127.0.0.1:%d" % port)
	await bis(func(): w.poll(); return w.get_ready_state() != WebSocketPeer.STATE_CONNECTING, 5.0)
	return w

func _lies(w: WebSocketPeer, sek: float = 3.0) -> PackedByteArray:
	await bis(func(): w.poll(); return w.get_available_packet_count() > 0 or w.get_ready_state() == WebSocketPeer.STATE_CLOSED, sek)
	return w.get_packet() if w.get_available_packet_count() > 0 else PackedByteArray()

func _zu(w: WebSocketPeer, sek: float = 4.0) -> int:
	await bis(func():
		w.poll()
		while w.get_available_packet_count() > 0: w.get_packet()
		return w.get_ready_state() == WebSocketPeer.STATE_CLOSED, sek)
	return w.get_close_code() if w.get_ready_state() == WebSocketPeer.STATE_CLOSED else 0

func _melde(w: WebSocketPeer, d: Dictionary) -> void: w.send_text(JSON.stringify(d))

func _vermittler_pruefen() -> void:
	var v := Vermittler.new(); add_child(v)
	ok(v.starten(PORT + 1), "Vermittler startet")
	var g: WebSocketPeer = await _verbinde(PORT + 1); _melde(g, {"v": 1, "rolle": "gastgeber"})
	var d: Dictionary = Vermittler._json(await _lies(g)); var code: String = str(d.get("code", ""))
	ok(code.length() == 8, "Gastgeber bekommt einen Raumcode mit 8 Zeichen")
	var x: WebSocketPeer = await _verbinde(PORT + 1); _melde(x, {"v": 1, "rolle": "gast", "raum": code, "name": "<b>Mia</b>\n"})
	ok(Vermittler._json(await _lies(x)).get("t") == "drin", "Gast kommt mit dem Code hinein")
	d = Vermittler._json(await _lies(g)); ok(d.get("t") == "kommt" and not str(d.get("name")).contains("\n"), "Gastgeber erfährt davon, Name ist gesäubert (%s)" % d.get("name"))
	x.send(PackedByteArray([9, 8])); ok(await _lies(g) == PackedByteArray([1, 9, 8]), "Gast -> Gastgeber, mit echter Nummer davor")
	g.send(PackedByteArray([0, 5, 6])); ok(await _lies(x) == PackedByteArray([5, 6]), "Gastgeber -> Gast")
	x.send_text("{\"t\":\"raus\",\"nr\":1}"); ok(await _zu(x) == 4000, "Gast darf keine Befehle an den Vermittler schicken")
	d = Vermittler._json(await _lies(g)); ok(d.get("t") == "geht", "Gastgeber erfährt, dass der Gast weg ist")
	x = await _verbinde(PORT + 1); x.send_text("kein json"); ok(await _zu(x) in [4000, 4004], "Unsinn statt Anmeldung: getrennt")
	x = await _verbinde(PORT + 1); x.send(PackedByteArray([1, 2, 3])); ok(await _zu(x) == 4000, "Bytes statt Anmeldung: getrennt")
	x = await _verbinde(PORT + 1); _melde(x, {"v": 99, "rolle": "gast", "raum": code}); ok(await _zu(x) == 4004, "Andere Fassung: abgelehnt")
	x = await _verbinde(PORT + 1); _melde(x, {"v": 1, "rolle": "gast", "raum": code}); await _lies(x)
	var riesig := PackedByteArray(); riesig.resize(200000); x.send(riesig)
	await _zu(x); ok(x.get_ready_state() == WebSocketPeer.STATE_CLOSED, "Zu große Nachricht: getrennt")
	x = await _verbinde(PORT + 1); _melde(x, {"v": 1, "rolle": "gast", "raum": code}); await _lies(x)
	for i in 400: x.send(PackedByteArray([6, 1]))
	ok(await _zu(x) == 4008, "Nachrichtenflut: getrennt")
	var gaeste: Array = []
	for i in 3: var y: WebSocketPeer = await _verbinde(PORT + 1); _melde(y, {"v": 1, "rolle": "gast", "raum": code}); await _lies(y); gaeste.append(y)
	x = await _verbinde(PORT + 1); _melde(x, {"v": 1, "rolle": "gast", "raum": code}); ok(await _zu(x) == 4006, "Vierter Gast: Raum ist voll")
	g.poll(); _melde(g, {"t": "raus", "nr": 2}); ok(await _zu(gaeste[1]) == 4007, "Gastgeber kann einen Gast entfernen")
	var stumm: WebSocketPeer = await _verbinde(PORT + 1); var t: int = Time.get_ticks_msec()
	ok(await _zu(stumm, 12.0) == 4002, "Wer sich nicht anmeldet, fliegt nach %d s" % ((Time.get_ticks_msec() - t) / 1000))
	for i in 5: x = await _verbinde(PORT + 1); _melde(x, {"v": 1, "rolle": "gast", "raum": "AAAAAAA%d" % (i + 2)}); await _zu(x)
	x = await _verbinde(PORT + 1); ok(x.get_ready_state() != WebSocketPeer.STATE_OPEN, "Nach 5 falschen Codes ist die Adresse gesperrt")
	g.poll(); ok(g.get_ready_state() == WebSocketPeer.STATE_OPEN and v._raeume.size() == 1, "Der Raum hat alles überstanden")
	g.close(); ok(await _zu(gaeste[0]) == 4010, "Gastgeber geht: Gäste werden verabschiedet")
	await bis(func(): gaeste[2].poll(); x.poll(); return v._raeume.is_empty() and v._leute.is_empty(), 10.0)
	ok(v._raeume.is_empty() and v._leute.is_empty(), "Danach ist nichts übrig")
	v.queue_free()

# ── Ganzes Spiel ────────────────────────────────────────────────────────────

## Was bei Gastgeber und Gast gleich sein muss
func abbild() -> Dictionary:
	var h: Dictionary = {}
	for b in BuildingSys.buildings: h["%d,%d" % [b.tile_x, b.tile_y]] = [b.id, b.level, b.is_under_construction, snappedf(b.construction_progress, 0.1), b.assigned_workers.size(), b.residents.size(), b.is_active, b.local_storage.duplicate()]
	var f: Dictionary = {}
	for e in PopMgr.ferrets: f[(e as FerretEntity).ferret_name + str((e as FerretEntity).look_seed)] = [e.pos, e.work_state, e.colony_id]
	var k: Array = []
	for x in gc.world.size():
		for y in (gc.world[x] as Array).size():
			var t: Dictionary = gc.world[x][y]; k.append([t.get("biome"), t.get("path"), t.get("resource_node") != null, snappedf(float(t["height"]), 0.01), (t["building"] as BuildingEntity).id if t.get("building") != null else ""])
	return {"haeuser": h, "frettchen": f, "kacheln": k, "lager": ResourceSys.serialize(), "tag": DayNight.day_count, "technik": TechTreeSys.unlocked.size(), "felder": FarmSys.fields.keys(), "zuege": RailSys.trains.size(), "gleise": RailSys.serialize().get("rails"), "jahr": SeasonSys.serialize(), "karte": ExploreSys.serialize().hash(), "betten": (main.find_child("BedsTextLabel", true, false) as Label).text}

func _gast(code: String, nummer: int) -> void:
	await _spiel()
	var vorher: int = AchievementSys.unlocked.size()
	netz.schluessel = "%032x" % (1000 + nummer); netz.wunsch = Mehrspieler.ZUSAMMEN if nummer == 1 else Mehrspieler.ZUSEHEN      # beide laufen auf demselben Gerät
	ok(netz.beitreten("Gast%d" % nummer, "ws://127.0.0.1:%d" % PORT, code), "beitreten")
	await bis(func(): return netz.stand == "drin" and GameState.is_playing(), 60.0)
	ok(GameState.gast and netz.stand == "drin", "Gast %d ist drin" % nummer)
	# Alles versuchen, was verboten ist
	GameState.set_placement("BUILD", "HOUSE"); GameState.set_game_speed(3.0); AchievementSys.debug_force_unlock(str(AchievementSys.ACHIEVEMENTS.keys()[0]))
	var bericht: Dictionary = {"platz": GameState.placement_mode, "gespeichert": SaveSys.save("netztest_gast", gc), "erfolge": AchievementSys.unlocked.size() - vorher}
	gc._toggle_fp_mode(); await ruhe(0.5)
	bericht["fp"] = gc._fp_mode
	await _tuer(bericht)
	var dauer: Array = []; var ab: int = Time.get_ticks_msec(); var bewegt: float = 0.0; var letzte: Dictionary = {}
	while Time.get_ticks_msec() - ab < 5000:
		var t: int = Time.get_ticks_usec(); await get_tree().process_frame; dauer.append((Time.get_ticks_usec() - t) / 1000.0)
		for e in PopMgr.ferrets:
			var i: int = e.get_instance_id()
			if letzte.has(i): bewegt += (letzte[i] as Vector2).distance_to(e.pos)
			letzte[i] = e.pos
	if nummer == 1: await _mitbauen(bericht)
	else:
		# Ohne Tastatur: über den Knopf ins Menü und zurück, die Kolonie läuft weiter
		if gc._fp_mode: gc._toggle_fp_mode()
		await ruhe(0.3); var knopf: Button = gc.find_child("GastMenueBtn", true, false); var da: bool = knopf.is_visible_in_tree()
		knopf.pressed.emit(); await ruhe(0.3); var uhr: float = DayNight.time; var auf: bool = GameState.current_state == GameState.State.PAUSED
		await ruhe(1.0); var lief: bool = DayNight.time != uhr
		GameState.toggle_pause(); bericht["menue"] = [da, auf, lief, GameState.is_playing()]
	dauer.sort(); bericht["bild_ms"] = dauer[dauer.size() * 95 / 100]; bericht["bewegt"] = bewegt
	bericht["farben"] = _alle_farben()
	bericht["mitspieler"] = netz.spieler.size(); bericht["figuren"] = netz._figuren.size()
	# Der Gastgeber hält jetzt an und ändert nichts mehr, siehe _gastgeber
	await bis(func(): return FileAccess.file_exists("user://netztest_jetzt"), 60.0)
	bericht["abbild"] = abbild(); bericht["fehler"] = fehler
	var d := FileAccess.open(DATEI % nummer, FileAccess.WRITE); d.store_var(bericht); d.close()
	await bis(func(): return netz.stand == "aus", 40.0)
	await ruhe(0.5)
	var leiste: Control = gc.get_node("GameUI/UIRoot/BuildMenu")
	d = FileAccess.open((DATEI % nummer) + "2", FileAccess.WRITE); d.store_var({"stand": netz.stand, "gast": GameState.gast, "zustand": GameState.current_state, "fenster": main._netz_fenster.visible, "meldung": main._netz_fenster._hinweis.text, "leiste": leiste.visible}); d.close()
	main._netz_fenster.hide(); gc.call("start_new_game", "SMALL", "eigene", "Eigene"); GameState.set_state(GameState.State.PLAYING); await ruhe(0.5)
	GameState.set_game_speed(2.0); var tag: float = DayNight.time; await ruhe(1.0)
	d = FileAccess.open((DATEI % nummer) + "3", FileAccess.WRITE); d.store_var({"frei": leiste.visible and GameState.game_speed == 2.0 and DayNight.time != tag and gc.innen.process_mode != Node.PROCESS_MODE_DISABLED}); d.close()
	get_tree().quit(0)

## Durch die Tür des Rathauses hinein und wieder hinaus, mit den Tasten
func _tuer(bericht: Dictionary) -> void:
	var haus: BuildingEntity = null
	for b in BuildingSys.buildings:
		if haus == null and InteriorData.betretbar(b) and not (b as BuildingEntity).is_under_construction and gc.innen.hat_tuer(b): haus = b
	gc.innen.hinlaufen(haus)
	await bis(func(): return gc.innen.raum != null, 20.0); await ruhe(0.3)
	Input.action_press("move_up"); await bis(func(): return gc.innen.drinnen, 8.0); await ruhe(0.4); Input.action_release("move_up")
	bericht["hinein"] = gc.innen.drinnen; bericht["hinweis"] = gc.innen.hinweis(); gc._try_start_fp_interaction(); bericht["arbeitet"] = gc.innen.arbeitet()
	# Der andere Gast steht im selben Haus und muss zu sehen sein
	var andere: Mitspieler = netz._figuren[3 - netz.nr]; var hier := Vector2i(haus.tile_x, haus.tile_y)
	await bis(func(): return netz.spieler[3 - netz.nr]["haus"] == hier, 25.0); await ruhe(0.6)
	var ort: Vector3 = andere.global_position - gc.innen.raum.global_position
	bericht["im_raum"] = andere.visible and ort.length() < 12.0 and (andere.find_child("Frettchen", true, false) as VisualInstance3D).layers == InteriorRoom.EBENE
	await ruhe(1.0)
	gc.player.rotation.y += PI; Input.action_press("move_up"); await bis(func(): return not gc.innen.drinnen, 8.0); await ruhe(0.4); Input.action_release("move_up")
	bericht["hinaus"] = not gc.innen.drinnen
	await bis(func(): return netz.spieler[3 - netz.nr]["haus"] == Mehrspieler.DRAUSSEN, 10.0); await ruhe(0.3)
	bericht["wieder_da"] = andere.visible and andere.global_position.y > -50.0 and (andere.find_child("Frettchen", true, false) as VisualInstance3D).layers == 1

## Erst ohne, dann mit Erlaubnis des Gastgebers: alles nur über die Wünsche
func _mitbauen(bericht: Dictionary) -> void:
	var leiste: Control = gc.get_node("GameUI/UIRoot/BuildMenu")
	if gc._fp_mode: gc._toggle_fp_mode()
	await ruhe(0.2); bericht["leiste_vorher"] = leiste.visible
	bericht["bittet"] = netz.spieler[netz.nr]["bittet"]
	await bis(func(): return GameState.gast_baut, 60.0)
	await ruhe(0.3); bericht["leiste"] = leiste.is_visible_in_tree() and leiste.process_mode == Node.PROCESS_MODE_INHERIT
	var texte: Array = []; var hoeren := func(t: String, _c: Color): texte.append(t)
	GameState.notification_requested.connect(hoeren)
	var h: Vector2i = ColonySys.get_hall_tile(ColonySys.active_id); var frei: Array = []
	for d in range(2, 9):
		for x in range(h.x - d, h.x + d + 1):
			for y in range(h.y - d, h.y + d + 1):
				if x < 1 or y < 1 or x >= gc.world.size() - 1 or y >= (gc.world[0] as Array).size() - 1: continue
				var t: Dictionary = gc.world[x][y]
				if maxi(absi(x - h.x), absi(y - h.y)) == d and t["building"] == null and t.get("path") == null and t["biome"] == "PLAINS" and t.get("resource_node") == null and ColonySys.colony_of_tile(x, y) == ColonySys.active_id and not FarmSys.has_field(x, y) and RailSys.can_place_rail(x, y) == "": frei.append(Vector2i(x, y))
	var a: Vector2i = frei[0]; var b: Vector2i = frei[1]; var c: Vector2i = frei[2]; var e: Vector2i = frei[3]
	var zeit: int = Time.get_ticks_msec()
	GameState.set_placement("BUILDING", "HOUSE"); Auftraege.tun("bauen", [a.x, a.y, "HOUSE"])
	await bis(func(): return gc.world[a.x][a.y]["building"] != null, 5.0)
	bericht["haus"] = gc.world[a.x][a.y]["building"] != null; bericht["haus_ms"] = Time.get_ticks_msec() - zeit
	await ruhe(0.3); bericht["werkzeug_weg"] = GameState.placement_mode == ""
	Auftraege.tun("weg", [b.x, b.y, str(BuildingData.PATH_TYPES.keys()[0]), true]); Auftraege.tun("gleis", [c.x, c.y, "PLACE", true]); Auftraege.tun("feld", [e.x, e.y, "SET", true])
	zeit = Time.get_ticks_msec()
	await bis(func(): return gc.world[b.x][b.y].get("path") != null and RailSys.has_rail(c.x, c.y) and FarmSys.has_field(e.x, e.y), 5.0)
	bericht["wege"] = [gc.world[b.x][b.y].get("path") != null, RailSys.has_rail(c.x, c.y), FarmSys.has_field(e.x, e.y)]; bericht["wege_ms"] = Time.get_ticks_msec() - zeit
	Auftraege.tun("linie_neu"); await bis(func(): return RailSys.lines.size() >= 2, 5.0)
	var linie: int = RailSys.lines.keys().max(); Auftraege.tun("linie_name", [linie, "Gästebahn"]); Auftraege.tun("kolonie_name", [0, "Zusammen"])
	await bis(func(): return ColonySys.get_name_of(0) == "Zusammen", 5.0); bericht["namen"] = [RailSys.lines[linie]["name"], ColonySys.get_name_of(0)]
	gc._select_tile(a.x, a.y); await ruhe(0.2); gc.sell_selected_building()
	await bis(func(): return gc.world[a.x][a.y]["building"] == null, 5.0)
	bericht["verkauft"] = gc.world[a.x][a.y]["building"] == null and gc.renderer.selected_building == null
	Auftraege.tun("verkaufen", [h.x, h.y]); await ruhe(1.0)
	bericht["texte"] = texte; GameState.notification_requested.disconnect(hoeren)
	var d := FileAccess.open("user://netztest_gebaut", FileAccess.WRITE); d.close()

func _starte(code: String, nummer: int) -> int:
	return OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://_t/Netz.tscn", "--", "gast", code, str(nummer)])

func _lade(datei: String) -> Dictionary:
	if not FileAccess.file_exists(datei): return {}
	var f := FileAccess.open(datei, FileAccess.READ); return f.get_var() if f.get_length() > 0 else {}

## Fell und Halstuch, wie sie wirklich an der Figur hängen
static func _farbe(figur: Node) -> String:
	var k: MeshInstance3D = figur.find_child("Frettchen", true, false); var t: MeshInstance3D = figur.find_child("Kleid_Halstuch", true, false); var ton: Array = []
	for m in [k, t]:
		for i in m.mesh.get_surface_count(): ton.append((m.get_active_material(i) as BaseMaterial3D).albedo_color.to_html())
	return "%s %s" % [k.mesh.get_faces().size(), ton]

func _alle_farben() -> Array:
	var aus: Array = []
	for n in 3: aus.append(_farbe(gc.player.ferret_visual if n == netz.nr else netz._figuren[n]))
	return aus

func _wunsch(gast: int, was: Variant) -> void:
	var b := PackedByteArray([gast, Mehrspieler.P_WUNSCH]); b.append_array(var_to_bytes(was)); netz._vom_gast(b)

## Ohne Raum gehen Aufträge sofort durch, mit denselben Regeln wie früher
func _auftraege_allein() -> void:
	var h: Vector2i = ColonySys.get_hall_tile(0); var p: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 2, 8); GameState.dev_all_buildings = false
	ResourceSys.storage_capacity = 5000.0; ResourceSys.force_add("WOOD", 300.0); ResourceSys.force_add("STONE", 300.0); ResourceSys.force_add("PLANKS", 300.0)
	ok(Auftraege.tun("bauen", [p.x, p.y, "HOUSE"]) and not Auftraege.tun("bauen", [p.x, p.y, "HOUSE"]), "Allein: bauen geht sofort, auf dieselbe Stelle nicht")
	var b: BuildingEntity = gc.world[p.x][p.y]["building"]
	ok(Auftraege.tun("vorrang", [p.x, p.y, 9]) and b.work_priority == 5, "Allein: Vorrang bleibt in den Grenzen")
	gc._select_tile(p.x, p.y); gc.sell_selected_building()
	ok(gc.world[p.x][p.y]["building"] == null and gc.renderer.selected_building == null, "Allein: verkaufen über das Gebäudefenster")
	ok(not Auftraege.tun("verkaufen", [h.x, h.y]) and gc.world[h.x][h.y]["building"] != null, "Allein: Frettchenbaum bleibt stehen")
	var vorher: float = ResourceSys.resources["STONE"]; var hoch: float = gc.world[p.x][p.y]["height"]
	ok(Auftraege.tun("gelaende", [p.x, p.y, "RAISE"]) and ResourceSys.resources["STONE"] == vorher - 2.0 and gc.world[p.x][p.y]["height"] > hoch, "Allein: aufschütten kostet 2 Stein")
	ResourceSys.add_science(1000.0); var frei: Array = TechTreeSys.NODES.keys().filter(func(n): return TechTreeSys.can_unlock_node(n))
	ok(Auftraege.tun("forschen", [frei[0]]) and frei[0] in TechTreeSys.unlocked, "Allein: forschen")
	var fehlt: Array = Auftraege.ARTEN.keys().filter(func(a): return not Auftraege.da.has_method("_a_" + a)); ok(fehlt.is_empty(), "Zu jeder Art gibt es eine Funktion %s" % [fehlt])
	var alt: int = RailSys.lines.size(); var lp: Control = gc.get_node("GameUI/UIRoot/LinePanel"); lp.open(); lp._neue_linie()
	ok(RailSys.lines.size() == alt + 1 and lp._selected == RailSys.lines.keys().max(), "Allein: neue Linie ist gleich ausgewählt")
	Auftraege.tun("linie_weg", [lp._selected]); lp.hide(); GameState.dev_all_buildings = true

## Wünsche, die nicht stimmen. Nichts davon darf etwas verändern.
func _boese_wuensche() -> void:
	var h: Vector2i = ColonySys.get_hall_tile(0); var p: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 2, 10)
	var stand := func() -> int: return [BuildingSys.serialize(), RailSys.lines, RailSys.rails, TechTreeSys.serialize(), ColonySys.serialize(), FarmSys.fields.keys()].hash()
	netz.spieler[2]["baut"] = true; GameState.set_game_speed(0.0); await ruhe(0.3); var vor: int = stand.call()
	for w in [null, 7, "x", [], [0], [0, 1], ["0", []], [0, [[]]], [0, [["quit"]]], [0, [["_exit_tree"]]], [0, [[5, 5]]], [0, [["bauen"]]], [0, [["bauen", p.x, p.y]]], [0, [["bauen", float(p.x), p.y, "HOUSE"]]],
			[0, [["bauen", -5, 3, "HOUSE"]]], [0, [["bauen", 99999999, 0, "HOUSE"]]], [0, [["bauen", p.x, p.y, "GIBTESNICHT"]]], [0, [["bauen", p.x, p.y, "X".repeat(500)]]], [99, [["bauen", p.x, p.y, "HOUSE"]]], [-1, [["bauen", p.x, p.y, "HOUSE"]]],
			[0, [["weg", p.x, p.y, "GOLD", true]]], [0, [["gleis", p.x, p.y, "ALLES", true]]], [0, [["linie_weg", 555]]], [0, [["halt_weg", 1, -1]]], [0, [["fracht_ware", 1, 999, "WOOD"]]], [0, [["zug_weg", 12345]]], [0, [["forschen", "NIX"]]], [0, [["verkaufen", h.x, h.y]]], [0, [["kolonie_name", 0, "  "]]]]:
		_wunsch(2, w)
	netz._vom_gast(PackedByteArray([2, 8, 255, 255, 255, 255, 1, 2, 3, 4, 5, 6]))
	var riesig := PackedByteArray([2, 8]); riesig.resize(20000); netz._vom_gast(riesig)
	ok(stand.call() == vor, "Falsche, kaputte und riesige Wünsche verändern nichts")
	netz.spieler[2]["guthaben"] = 120.0; var viele: Array = []
	for i in 30: viele.append(["kolonie_name", 0, "Flut%d" % i])
	for i in 20: _wunsch(2, [0, viele])
	ok(netz.spieler[2]["guthaben"] < 1.0, "Zu viele Wünsche auf einmal werden abgeschnitten"); ColonySys.rename(0, "Zusammen")
	netz.spieler[2]["baut"] = false; netz.spieler[2]["guthaben"] = 120.0; vor = stand.call()
	_wunsch(2, [0, [["bauen", p.x, p.y, "HOUSE"], ["kolonie_name", 0, "Meins"]]]); ok(stand.call() == vor, "Ohne Erlaubnis geht kein Wunsch durch")

# ── Wiederkommen ────────────────────────────────────────────────────────────

## Ein Gast ohne Spiel: nur die Leitung
func _leitung(key: String, bittet: int, port: int) -> WebSocketPeer:
	var w: WebSocketPeer = await _verbinde(port); var vorher: Array = netz.spieler.keys()
	_melde(w, {"v": 1, "rolle": "gast", "raum": netz.code, "name": "Mia"}); await bis(func(): w.poll(); return netz.spieler.keys() != vorher, 3.0)
	var b := PackedByteArray([Mehrspieler.P_ANMELDEN]); b.append_array(key.md5_buffer()); b.append(bittet); b.append_array(netz.version.to_ascii_buffer()); w.send(b)
	await bis(func(): w.poll(); return netz.spieler.has(netz.spieler.keys().max()) and netz.spieler[netz.spieler.keys().max()]["welt"], 3.0)
	return w

func _wiederkommen() -> void:
	var port: int = PORT + 5
	gc.call("start_new_game", "SMALL", "netz2", "Netz"); var tut: Node = gc.get_node_or_null("GameUI/UIRoot/Tutorial")
	if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); if gc._fp_mode: gc._toggle_fp_mode()
	ok(netz.bekannte.is_empty(), "Eine neue Welt kennt noch niemanden")
	ok(netz.eroeffnen("Leander", "", false, port), "Raum eröffnen"); await bis(func(): return netz.stand == "drin", 5.0)
	var a: WebSocketPeer = await _leitung("mia", 1, port); var s: Dictionary = netz.spieler[1]
	ok(s["bittet"] and not s["baut"] and netz._anfrage.visible, "Neuer Gast: darf noch nichts und fragt")
	netz.erlauben(1, false); a.send(PackedByteArray([Mehrspieler.P_BITTE, Mehrspieler.ZUSAMMEN])); await bis(func(): a.poll(); return s["bittet"], 1.0)
	ok(not s["bittet"], "Nach einem Nein darf man nicht sofort wieder fragen"); s["gebeten"] = -20000
	a.send(PackedByteArray([Mehrspieler.P_BITTE, Mehrspieler.ZUSAMMEN])); await bis(func(): a.poll(); return s["bittet"], 2.0); ok(s["bittet"], "Später schon")
	netz.erlauben(1, true); netz._vom_gast(PackedByteArray([1, Mehrspieler.P_BEREIT]))
	var o: Vector3 = gc.renderer.tile_to_world3d(20, 24); var p := PackedByteArray(); p.resize(Mehrspieler.POS_BYTES + 1); p[0] = 1; p[1] = Mehrspieler.P_POS
	p.encode_float(2, o.x); p.encode_float(6, o.y); p.encode_float(10, o.z); p[18] = 1; p.encode_s16(19, -1); p.encode_s16(21, -1); netz._vom_gast(p)
	# Dasselbe Gerät noch einmal, während das erste spielt
	var z: WebSocketPeer = await _leitung("mia", 0, port); ok(netz.spieler[2]["wer"] == "" and not netz.spieler[2]["baut"], "Zweites Spiel auf demselben Gerät bekommt keine fremden Rechte")
	ok(netz.spieler[2]["farbe"] != s["farbe"], "und eine andere Farbe"); z.close(); await bis(func(): z.poll(); a.poll(); return not netz.spieler.has(2), 3.0)
	# Leitung hängt, Gast kommt neu
	netz.spieler[1]["zuletzt"] -= 5000; var c: WebSocketPeer = await _leitung("mia", 1, port)
	await bis(func(): a.poll(); c.poll(); return not netz.spieler.has(1), 3.0)
	ok(not netz.spieler.has(1) and netz.spieler[2]["baut"] and not netz.spieler[2]["bittet"] and netz.spieler[2]["farbe"] == 1, "Nach einem Abbruch: gleiches Recht, gleiche Farbe, die alte Verbindung ist weg")
	c.close(); await bis(func(): c.poll(); return netz.spieler.size() == 1, 3.0)
	# Speichern, alles vergessen, laden
	ok(SaveSys.save("netztest_wieder", gc), "Speichern"); netz.verlassen(); netz.bekannte = {}
	ok(SaveSys.load_game("netztest_wieder", gc) and netz.bekannte.size() == 1, "Nach dem Laden kennt die Welt ihren Mitspieler")
	var roh: String = FileAccess.get_file_as_string(SaveSys.SAVE_DIR + "netztest_wieder.json"); ok(not roh.contains("mia".md5_text()), "Der Schlüssel selbst steht nicht im Spielstand")
	var datei: String = OS.get_user_data_dir() + "/netztest.fkw"
	ok(SaveSys.export_fkw_file("netztest_wieder", datei) == "" and not (FKWCodec.decode(FileAccess.get_file_as_bytes(datei)).get("save", {"mitspieler": 1}) as Dictionary).has("mitspieler"), "Export aus der Weltauswahl: keine Mitspieler darin")
	ok(SaveSys.export_current_fkw(gc, datei) == "" and not (FKWCodec.decode(FileAccess.get_file_as_bytes(datei)).get("save", {"mitspieler": 1}) as Dictionary).has("mitspieler"), "Export aus dem Pausenmenü: keine Mitspieler darin")
	DirAccess.remove_absolute(datei)
	GameState.set_state(GameState.State.PLAYING); netz.eroeffnen("Leander", "", false, port + 1); await bis(func(): return netz.stand == "drin", 5.0)
	var d: WebSocketPeer = await _leitung("mia", 1, port + 1); s = netz.spieler[1]
	ok(s["baut"] and not s["bittet"] and s["farbe"] == 1 and Vector2(s["platz"].x, s["platz"].z).distance_to(Vector2(o.x, o.z)) < 0.2, "Am nächsten Tag: Recht, Farbe und Platz sind wieder da")
	netz.entfernen(1); await bis(func(): d.poll(); return not netz.spieler.has(1), 3.0); var e: WebSocketPeer = await _leitung("mia", 1, port + 1)
	ok(not netz.spieler[1]["baut"] and netz.spieler[1]["bittet"], "Wer entfernt wurde, muss wieder fragen")
	netz._vom_gast(PackedByteArray([1, Mehrspieler.P_ANMELDEN, 1])); netz.verlassen()
	netz.deserialize({"kurz": {}, "a".repeat(64): 5, "b".repeat(64): {"baut": "ja"}, "c".repeat(64): {"baut": true, "farbe": 99, "x": "nix", "name": 7}})
	ok(netz.bekannte.size() == 1 and netz.bekannte["c".repeat(64)]["farbe"] == 3 and not netz.bekannte["c".repeat(64)].has("x"), "Kaputte Einträge im Spielstand schaden nicht"); e.close()
	# Der Gast steht wieder dort, wo er war
	netz._neben_rathaus(); netz._an_platz(Vector3(o.x, 0, o.z)); ok(Vector2(gc.player.global_position.x - o.x, gc.player.global_position.z - o.z).length() < 0.3, "Gast steht wieder an seinem Platz")
	netz._an_platz(Vector3(NAN, 0, 1e9)); ok(gc.player.global_position.is_finite(), "Unmöglicher Platz: verworfen")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSys.SAVE_DIR + "netztest_wieder.json"))

# ── Eigene Kolonie (Stufe 4) ────────────────────────────────────────────────

func _wiese(cid: int) -> Vector2i:
	var h: Vector2i = ColonySys.get_hall_tile(cid)
	for d in range(3, 11):
		for x in range(h.x - d, h.x + d + 1):
			for y in range(h.y - d, h.y + d + 1):
				if x < 1 or y < 1 or x >= gc.world.size() - 1 or y >= (gc.world[0] as Array).size() - 1: continue
				var t: Dictionary = gc.world[x][y]
				if t.get("building") == null and t.get("path") == null and t["biome"] == "PLAINS" and t.get("resource_node") == null and ColonySys.colony_of_tile(x, y) == cid and not FarmSys.has_field(x, y): return Vector2i(x, y)
	return Vector2i(-1, -1)

func _gast_eigen(code: String) -> void:
	await _spiel(); var b: Dictionary = {}; var texte: Array = []
	GameState.notification_requested.connect(func(t: String, _c: Color): texte.append(t))
	netz.schluessel = "eigen".md5_text(); netz.wunsch = Mehrspieler.EIGENE
	netz.beitreten("Mia", "ws://127.0.0.1:%d" % (PORT + 9), code)
	await bis(func(): return netz.stand == "drin" and GameState.is_playing(), 60.0)
	var leiste: Control = gc.get_node("GameUI/UIRoot/BuildMenu"); var ziele: Control = gc.get_node("GameUI/UIRoot/GoalPanel")
	await ruhe(0.4); b["zuerst"] = [leiste.visible, ziele.visible, netz._karte.visible]
	await bis(func(): return GameState.gast_gruendet, 30.0); await ruhe(0.3)
	b["karte"] = [netz._karte.visible, leiste.visible, (netz._karte.find_child("GruendenBtn", true, false) as Button).disabled]
	var fremd: Vector2i = _wiese(0); Auftraege.tun("bauen", [fremd.x, fremd.y, "HOUSE"])
	var h: Vector2i = ColonySys.get_hall_tile(0); netz._karte.waehlen(h + Vector2i(2, 2)); b["zu_nah"] = (netz._karte.find_child("GruendenBtn", true, false) as Button).disabled
	Auftraege.tun("gruenden", [h.x + 2, h.y + 2]); await ruhe(1.0); b["abgelehnt"] = ColonySys.team_ids(1).is_empty() and gc.world[fremd.x][fremd.y].get("building") == null
	(netz._karte.find_child("ZeigenBtn", true, false) as Button).pressed.emit(); b["platz"] = netz._karte._ort
	(netz._karte.find_child("GruendenBtn", true, false) as Button).pressed.emit()
	await bis(func(): return ColonySys.mein_team() == 1, 8.0); await ruhe(1.5)
	var ich: int = ColonySys.active_id
	b["da"] = [ColonySys.mein_team(), netz._karte.visible, leiste.is_visible_in_tree(), ziele.is_visible_in_tree(), ColonySys.player_ids() == [ich], ColonySys.get_name_of(ich)]
	b["start"] = [ResourceSys.resources.get("WOOD"), TechTreeSys.unlocked.size(), int(ResourceSys.science), GoalSys.team, GoalSys.get_completed_count(), PopMgr.ferrets.filter(func(f): return f.colony_id == ich).size()]
	var p: Vector2i = _wiese(ich); Auftraege.tun("bauen", [p.x, p.y, "HOUSE"]); await bis(func(): return gc.world[p.x][p.y].get("building") != null, 5.0)
	b["haus"] = gc.world[p.x][p.y].get("building") != null and gc.world[p.x][p.y]["building"].colony_id == ich
	Auftraege.tun("bauen", [fremd.x, fremd.y, "HOUSE"]); Auftraege.tun("weg", [fremd.x, fremd.y, str(BuildingData.PATH_TYPES.keys()[0]), false]); Auftraege.tun("gleis", [fremd.x, fremd.y, "PLACE", false]); Auftraege.tun("feld", [fremd.x, fremd.y, "SET", false])
	Auftraege.tun("kolonie_name", [0, "Geklaut"]); Auftraege.tun("verkaufen", [h.x + 1, h.y]); Auftraege.tun("linie_neu"); Auftraege.tun("kolonie_name", [ich, "Miahausen"])
	await bis(func(): return ColonySys.get_name_of(ich) == "Miahausen" and RailSys.meine_linien().size() == 1, 5.0); await ruhe(0.5)
	b["fremd"] = gc.world[fremd.x][fremd.y].get("building") == null and gc.world[fremd.x][fremd.y].get("path") == null and not RailSys.has_rail(fremd.x, fremd.y) and not FarmSys.has_field(fremd.x, fremd.y) and ColonySys.get_name_of(0) != "Geklaut"
	b["name"] = ColonySys.get_name_of(ich); b["linien"] = [RailSys.meine_linien().size(), RailSys.lines.size()]
	gc._select_tile(h.x, h.y); await ruhe(0.3); var info: Control = gc.get_node("GameUI/UIRoot").find_child("BuildingInfo", true, false)
	b["fenster"] = [info.visible, info._sell_btn.visible, ColonySys.active_id == ich]
	gc._select_tile(p.x, p.y); await ruhe(0.3); b["eigenes_fenster"] = info._sell_btn.visible and info._more_btn.visible
	await bis(func(): return ResourceSys.science >= 400.0, 8.0); var frei: Array = TechTreeSys.NODES.keys().filter(func(n): return TechTreeSys.can_unlock_node(n))
	b["technik"] = frei[0]; Auftraege.tun("forschen", [frei[0]]); await bis(func(): return frei[0] in TechTreeSys.unlocked, 5.0); b["erforscht"] = TechTreeSys.unlocked.duplicate()
	b["texte"] = texte; b["fehler"] = fehler
	var d := FileAccess.open(DATEI % 5, FileAccess.WRITE); d.store_var(b); d.close(); await ruhe(0.5); netz.verlassen(); get_tree().quit(0)

func _eigen() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 5)); GameState.dev_all_buildings = false; GameState.dev_unlimited_storage = false
	gc.call("start_new_game", "MEDIUM", "netz3", "Netz"); var tut: Node = gc.get_node_or_null("GameUI/UIRoot/Tutorial")
	if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); if gc._fp_mode: gc._toggle_fp_mode()
	ResourceSys.add_science(500.0); var frei: Array = TechTreeSys.NODES.keys().filter(func(n): return TechTreeSys.can_unlock_node(n)); Auftraege.tun("forschen", [frei[0]]); Auftraege.tun("linie_neu")
	var wissen: float = ResourceSys.science; var technik: Array = TechTreeSys.unlocked.duplicate(); GoalSys.completed["probe"] = true
	var meldungen: Array = []; var hoeren := func(t: String, _c: Color): meldungen.append(t)
	GameState.notification_requested.connect(hoeren)
	netz.eroeffnen("Leander", "", false, PORT + 9); await bis(func(): return netz.stand == "drin", 5.0); var pid: int = _starte(netz.code, 5)
	await bis(func(): return netz.spieler.has(1) and netz.spieler[1]["bereit"], 60.0); await ruhe(2.0); var s: Dictionary = netz.spieler[1]
	ok(s["bittet"] and s["eigen"] and netz._anfrage.visible and "eigene Kolonie" in netz._anfrage._text.text, "Gast fragt nach einer eigenen Kolonie")
	(netz._anfrage.find_child("Ja", true, false) as Button).pressed.emit(); ok(s["team"] == 1 and s["baut"], "Erlaubt: Der Gast bekommt ein eigenes Team")
	await bis(func(): return not ColonySys.team_ids(1).is_empty(), 30.0); var cid: int = ColonySys.team_ids(1)[0] if not ColonySys.team_ids(1).is_empty() else -1
	ok(cid > 0 and ColonySys.wach.has(1) and ColonySys.active_id == 0 and ResourceSys.current_colony == 0, "Die Kolonie steht, beim Gastgeber bleibt seine eigene ausgewählt")
	if cid < 0: return
	ok(TechTreeSys.unlocked == technik and absf(ResourceSys.science - wissen) < 50.0 and ColonySys.player_ids() == [0], "Forschung und Wissen des Gastgebers sind unberührt")
	await ruhe(3.0); ResourceSys.use_colony(cid); ResourceSys.add_science(500.0); ResourceSys.use_colony(0)
	var hh: Vector2i = ColonySys.get_hall_tile(cid); var w: Vector2i = _wiese(cid); ResourceSys.force_add("WOOD", 40.0)
	Auftraege.tun("bauen", [w.x, w.y, "HOUSE"]); Auftraege.tun("weg", [w.x, w.y, str(BuildingData.PATH_TYPES.keys()[0]), false]); Auftraege.tun("feld", [w.x, w.y, "SET", false]); Auftraege.tun("kolonie_name", [cid, "Meins"])
	ok(gc.world[w.x][w.y].get("building") == null and gc.world[w.x][w.y].get("path") == null and not FarmSys.has_field(w.x, w.y) and ColonySys.get_name_of(cid) != "Meins", "Der Gastgeber baut und benennt dort nichts")
	gc._select_tile(hh.x, hh.y); ok(ColonySys.active_id == 0, "Ansehen wechselt nicht in die fremde Kolonie"); GameState.building_deselected.emit()
	await bis(func(): return not _lade(DATEI % 5).is_empty(), 60.0); var g: Dictionary = _lade(DATEI % 5)
	if g.is_empty(): ok(false, "Gast hat keinen Bericht geschickt")
	else:
		print("       ", g)
		ok(g["zuerst"] == [false, false, false] and g["karte"] == [true, false, true] and g["zu_nah"], "Erst nichts, nach der Erlaubnis die Karte zum Platzwählen, noch keine Bauleiste")
		ok(g["abgelehnt"], "Zu nah am Nachbarn gründen oder vorher bauen geht nicht")
		ok(g["da"] == [1, false, true, true, true, "Dorf von Mia"], "Gast ist in seiner Kolonie, mit Bauleiste und Aufträgen")
		ok(g["start"][0] >= 40.0 and g["start"][1] == 0 and g["start"][3] == 1 and g["start"][5] == 5, "Eigener Startvorrat, eigene leere Forschung, eigene Aufträge, 5 Frettchen %s" % [g["start"]])
		ok(g["haus"] and g["name"] == "Miahausen", "Zu Hause baut und benennt er"); ok(g["fremd"], "Beim Gastgeber verändert er nichts")
		ok(g["linien"] == [1, 2], "Jeder sieht nur seine Linien"); ok(g["fenster"] == [true, false, true] and g["eigenes_fenster"], "Fremde Gebäude nur ansehen, eigene bedienen")
		ok(g["erforscht"] == [g["technik"]] and TechTreeSys.unlocked == technik and TechTreeSys.erforscht_von(1) == g["erforscht"], "Geforscht wird nur für die eigene Kolonie"); ok(g["fehler"] == 0, "Keine Fehler beim Gast")
	var falsch: Array = meldungen.filter(func(t): return not "Hier wohnt" in t and "Miahausen" in t or "Hier wohnt 'Netz'" in t or "Erforscht" in t and not t == meldungen[0]); print("       ", meldungen)
	ok(falsch.is_empty(), "Meldungen des Gastes landen nicht beim Gastgeber")
	GoalSys._fuer_andere(func(): GoalSys.completed["nur_gast"] = true); ok(not GoalSys.completed.has("nur_gast") or not ColonySys.wach.is_empty() and not GoalSys.completed.has("nur_gast"), "Aufträge getrennt")
	# Gast ist weg: seine Kolonie ruht
	await bis(func(): return netz.spieler.size() == 1, 8.0); await ruhe(0.3); ok(ColonySys.ruht(cid), "Ohne den Gast ruht seine Kolonie")
	var bild := func() -> Array: return [ResourceSys.pools[cid].duplicate(true), PopMgr.ferrets.filter(func(f): return f.colony_id == cid).map(func(f): return [f.pos, f.needs.duplicate(), f.health])]
	GameState.set_game_speed(3.0); var vor: Array = bild.call(); await ruhe(4.0); ok(bild.call() == vor, "Drei Mal schnell vorgespult: Dort isst, trinkt und altert niemand")
	netz.verlassen(); await ruhe(1.0); ok(ColonySys.ruht(cid) and bild.call() == vor, "Auch ohne Raum")
	# Speichern, laden, wiederkommen
	ok(SaveSys.save("netztest_eigen", gc), "Speichern"); ok(SaveSys.load_game("netztest_eigen", gc), "Laden"); GameState.set_state(GameState.State.PLAYING)
	ok(ColonySys.team_von(cid) == 1 and TechTreeSys.unlocked == technik and TechTreeSys.erforscht_von(1).size() == 1 and int(ResourceSys.wissen.get(1, 0.0)) > 0 and GoalSys.team == 0, "Beide Stände sind nach dem Laden getrennt")
	netz.eroeffnen("Leander", "", false, PORT + 10); await bis(func(): return netz.stand == "drin", 5.0)
	var a: WebSocketPeer = await _leitung("eigen", 1, PORT + 10); s = netz.spieler[1]; ok(s["team"] == 1 and s["baut"] and not s["bittet"], "Der Gast kommt wieder und hat seine Kolonie, ohne neue Frage")
	netz._vom_gast(PackedByteArray([1, Mehrspieler.P_BEREIT])); await bis(func(): a.poll(); return ColonySys.wach.has(1), 2.0); ok(not ColonySys.ruht(cid), "Sie ist wieder wach")
	vor = [ColonySys.ids().size()]; _wunsch(1, [0, [["gruenden", 5, 5]]]); _wunsch(1, [cid, [["gruenden", "a", 5]]]); _wunsch(1, [0, [["kolonie_name", 0, "Geklaut"], ["forschen", str(TechTreeSys.NODES.keys()[0])]]]); _wunsch(1, [cid, [["verkaufen", hh.x, hh.y]]])
	ok(ColonySys.ids().size() == vor[0] and ColonySys.get_name_of(0) != "Geklaut" and TechTreeSys.unlocked == technik and gc.world[hh.x][hh.y]["building"] != null, "Zweite Gründung und Wünsche für fremde Kolonien: verworfen")
	var z: WebSocketPeer = await _leitung("anna", 2, PORT + 10); netz.erlauben(2, true); ok(netz.spieler[2]["team"] == 2, "Der nächste Gast bekommt ein eigenes Team"); z.close(); a.close(); netz.verlassen()
	# Weitergeben und alte Spielstände
	var datei: String = OS.get_user_data_dir() + "/netztest.fkw"; SaveSys.export_fkw_file("netztest_eigen", datei); var weiter: Dictionary = FKWCodec.decode(FileAccess.get_file_as_bytes(datei))["save"]
	ok(not weiter.has("mitspieler") and not JSON.stringify(weiter["colonies"]).contains("\"team\"") and not weiter["tech"].has("teams"), "Exportierte Welt gehört nur noch einem"); DirAccess.remove_absolute(datei)
	var pfad: String = SaveSys.SAVE_DIR + "netztest_eigen.json"; var alt: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pfad)); SaveSys._nur_einer(alt)
	var fw := FileAccess.open(pfad, FileAccess.WRITE); fw.store_string(JSON.stringify(alt)); fw.close()
	ok(SaveSys.load_game("netztest_eigen", gc) and ColonySys.team_von(cid) == 0 and ColonySys.teams() == [0] and not ColonySys.ruht(cid) and TechTreeSys.unlocked == technik and ColonySys.player_ids().size() == 2, "Alter Spielstand ohne Teams: Alles gehört dem Gastgeber")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pfad)); DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 5)); GameState.notification_requested.disconnect(hoeren)
	if OS.is_process_running(pid): OS.kill(pid)

# ── Spielversion und Weltenabgleich ─────────────────────────────────────────

func _neue_welt(name_: String) -> void:
	gc.call("start_new_game", "MEDIUM", name_, "Netz"); var tut: Node = gc.get_node_or_null("GameUI/UIRoot/Tutorial")
	if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); if gc._fp_mode: gc._toggle_fp_mode()

func _version() -> void:
	ok(Mehrspieler.aelter("16.9", "16.10") and not Mehrspieler.aelter("16.10", "16.9") and not Mehrspieler.aelter("16.39", "16.39") and Mehrspieler.aelter("16.39", "17"), "Versionen richtig sortiert")
	var echt: String = netz.version; netz.version = "16.40"
	ok("Dein Spiel ist zu alt" in netz.versions_text("16.41") and "Dein Freund hat noch Version 16.9" in netz.versions_text("16.9") and "ältere" in netz.versions_text(""), "Der Text sagt, wer aktualisieren muss")
	ok(Mehrspieler.version_saeubern("16.4\n<b>[x]".to_ascii_buffer()) == "16.4", "Unsinn in der Version wird entfernt")
	_neue_welt("netz4"); var meldungen: Array = []; var hoeren := func(t: String, _c: Color): meldungen.append(t)
	GameState.notification_requested.connect(hoeren); netz.eroeffnen("Leander", "", false, PORT + 12); await bis(func(): return netz.stand == "drin", 5.0)
	for v in ["16.39", "16.41", ""]:
		var w: WebSocketPeer = await _verbinde(PORT + 12); _melde(w, {"v": 1, "rolle": "gast", "raum": netz.code, "name": "Mia"}); await bis(func(): w.poll(); return netz.spieler.size() == 2, 3.0)
		var n: int = netz.spieler.keys().max(); var b := PackedByteArray([Mehrspieler.P_ANMELDEN]); b.append_array("mia".md5_buffer()); b.append(1); b.append_array(v.to_ascii_buffer()); w.send(b)
		var p := PackedByteArray(); await bis(func(): w.poll(); return netz.spieler[n].has("raus_um"), 3.0)
		while p.is_empty() or p[0] != Mehrspieler.P_WELT:
			p = await _lies(w)
			if p.is_empty(): break
		var d: Dictionary = Mehrspieler.auspacken(p.decode_u32(5), p.slice(9), 10000) if p.size() > 9 else {}
		ok(d == {"fassung": Mehrspieler.STAND, "version": "16.40"} and not netz.spieler[n]["bittet"] and not netz.spieler[n]["bereit"], "Gast mit Version \"%s\": bekommt keine Welt, nur die richtige Version" % v)
		ok(await _zu(w, 6.0) == 4007 and await bis(func(): return netz.spieler.size() == 1, 2.0), "und wird nach 3 s verabschiedet")
	print("       ", meldungen); ok(meldungen.size() == 3 and meldungen[0].ends_with("bei Mia.") and meldungen[1].ends_with("bei dir.") and meldungen[2].ends_with("bei Mia."), "Der Gastgeber liest, wer aktualisieren muss")
	GameState.notification_requested.disconnect(hoeren); netz.verlassen(); netz.version = echt

func _gast_abgleich(code: String) -> void:
	await _spiel(); var b: Dictionary = {}; var echt: String = netz.version; var texte: Array = []; netz.schluessel = "abgleich".md5_text()
	# Alte Änderungen von vor der Weltkopie dürfen nicht nachträglich gelten
	var kopf := PackedByteArray(); kopf.resize(12); kopf[0] = Mehrspieler.P_WELT; kopf.encode_u16(3, 5); netz.stand = "laedt"; netz._wartend = [{"alt": {}}]; netz._vom_gastgeber(kopf)
	b["alt_weg"] = netz._wartend.is_empty(); netz.stand = "aus"; netz._stuecke = []
	netz.beendet.connect(func(g: String): texte.append(g)); netz.version = "1.0"; netz.beitreten("Mia", "ws://127.0.0.1:%d" % (PORT + 13), code)
	await bis(func(): return not texte.is_empty(), 15.0); b["zu_alt"] = str(texte); b["fenster"] = netz.stand; await ruhe(4.0)
	netz.version = echt; netz.beitreten("Mia", "ws://127.0.0.1:%d" % (PORT + 13), code)
	await bis(func(): return netz.stand == "drin" and GameState.is_playing(), 60.0); await bis(func(): return netz.spieler.has(netz.nr) and netz.spieler[netz.nr]["baut"], 20.0)
	# Eine Weile wächst und arbeitet die Kolonie. Dabei darf nie etwas abweichen
	netz.abweichungen = 0; await ruhe(18.0); b["falscher_alarm"] = netz.abweichungen; b["anzeige"] = netz.abgleich
	# Jetzt absichtlich kaputt machen
	var h: Vector2i = ColonySys.get_hall_tile(0); var haus: BuildingEntity = null; var weg: BuildingEntity = null; var f: FerretEntity = netz._frettchen.values()[0]; var name_: String = f.ferret_name
	for e in BuildingSys.buildings:
		if e.id == "HOUSE" and haus == null: haus = e
		elif e.id == "HOUSE" and weg == null: weg = e
	var stufe: int = haus.level; haus.level = 7; var wo := Vector2i(weg.tile_x, weg.tile_y); BuildingSys.buildings.erase(weg); gc.world[wo.x][wo.y]["building"] = null
	var geist: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 5, 12); BuildingSys.build_free("HOUSE", geist.x, geist.y, gc.world)
	var k: Dictionary = gc.world[h.x + 6][h.y + 6]; var hoch: float = k["height"]; k["height"] = hoch + 3.0; k["ruin"] = true
	f.ferret_name = "Falsch"; TechTreeSys.unlocked.append("QUATSCH"); ColonySys.rename(0, "Falsch"); ResourceSys.pools[ColonySys.team_ids(3)[0]]["resources"]["WOOD"] = 7777.0
	await ruhe(11.0); haus = gc.world[haus.tile_x][haus.tile_y]["building"]
	b["geheilt"] = {"stufe": haus.level == stufe, "fehlendes_haus": gc.world[wo.x][wo.y].get("building") != null, "geisterhaus": gc.world[geist.x][geist.y].get("building") == null, "boden": gc.world[h.x + 6][h.y + 6]["height"] == hoch and not gc.world[h.x + 6][h.y + 6]["ruin"],
		"name": f.ferret_name == name_, "forschung": not "QUATSCH" in TechTreeSys.unlocked, "kolonie": ColonySys.get_name_of(0) != "Falsch", "lager": float(ResourceSys.pools[ColonySys.team_ids(3)[0]]["resources"].get("WOOD", 0.0)) < 7000.0, "ohne_laden": netz.stand == "drin"}
	b["gesehen"] = netz.abweichungen; await ruhe(6.0); b["danach"] = [netz.abgleich, netz._daneben.size()]
	# Wenn Ausbessern nicht hilft: ganze Welt neu
	netz._daneben[1] = 2; var opfer: BuildingEntity = gc.world[wo.x][wo.y]["building"]; opfer.level = 9
	await bis(func(): return netz.stand == "laedt", 10.0); b["neu"] = netz.stand; await bis(func(): return netz.stand == "drin" and GameState.is_playing(), 30.0); await ruhe(1.0)
	b["neu_da"] = [netz.stand, GameState.gast_baut, gc.world[wo.x][wo.y]["building"].level != 9, netz._frettchen.size() == PopMgr.ferrets.size()]
	await ruhe(11.0); b["neu_danach"] = [netz.abgleich, netz._daneben.size()]; b["fehler"] = fehler
	var d := FileAccess.open(DATEI % 6, FileAccess.WRITE); d.store_var(b); d.close(); await ruhe(0.5); netz.verlassen(); get_tree().quit(0)

func _abgleich() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 6)); GameState.dev_all_buildings = true; _neue_welt("netz5")
	gc.dev_unlock_all_epochs(5); gc.dev_unlock_all_tech(); gc.dev_spawn_ferrets(25); gc.dev_rail_test_line(); var h: Vector2i = ColonySys.get_hall_tile(0)
	for art in ["HOUSE", "HOUSE", "HOUSE", "LUMBERJACK", "BERRY_GATHERER", "FARMHOUSE", "SAWMILL", "KITCHEN"]:
		if not BuildingData.BUILDINGS.has(art): continue
		var p: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 3, 12); var b: BuildingEntity = BuildingSys.build_free(art, p.x, p.y, gc.world)
		if b != null: gc.renderer.add_building(b)
	var platz: Vector2i = gc.guter_platz([]); gc.gruenden_fuer(3, "Dorf von Tom", platz.x, platz.y)
	netz.runde = 5.0; netz.eroeffnen("Leander", "", false, PORT + 13); await bis(func(): return netz.stand == "drin", 5.0); var pid: int = _starte(netz.code, 6)
	await bis(func(): return netz.spieler.size() == 2 and netz.spieler.values()[-1]["bereit"], 60.0); var g1: int = netz.spieler.keys().max(); netz.erlauben(g1, true); GameState.set_game_speed(3.0)
	# Während verglichen wird, baut der Gastgeber aus: Baustelle, Stufe und Werte müssen beim Gast genauso ankommen
	var hf: BuildingEntity = BuildingSys.buildings.filter(func(q): return q.id == "LUMBERJACK" and q.colony_id == 0)[0]
	ok(Auftraege.tun("ausbauen", [hf.tile_x, hf.tile_y]) and hf.is_rebuild, "Gastgeber beginnt einen Ausbau")
	# Kaputte Bitten um Ausbesserung
	var vor: int = BuildingSys.buildings.size()
	for w in [[], [99, [1]], [1, "x"], [1, [{}, null, -5, 99999999]], [2, ["x"]], [7, [-1, 9999, "a"]], "quatsch", [0, ["gibtesnicht"]]]:
		var x := PackedByteArray([g1, Mehrspieler.P_FEHLT]); x.append_array(var_to_bytes(w)); netz._vom_gast(x)
	var gross := PackedByteArray([g1, Mehrspieler.P_FEHLT]); gross.resize(20000); netz._vom_gast(gross); ok(BuildingSys.buildings.size() == vor and netz.stand == "drin", "Kaputte Bitten um Ausbesserung schaden nicht")
	await bis(func(): return not _lade(DATEI % 6).is_empty(), 100.0); var g: Dictionary = _lade(DATEI % 6)
	ok(hf.level == 2 and not hf.is_rebuild, "Der Ausbau ist unterwegs fertig geworden")
	if g.is_empty(): ok(false, "Gast hat keinen Bericht geschickt")
	else:
		print("       ", g)
		ok(g["alt_weg"], "Änderungen von vor der Weltkopie werden verworfen"); ok("Dein Spiel ist zu alt" in g["zu_alt"] and g["fenster"] == "aus", "Zu alter Gast liest, dass er aktualisieren muss"); ok(g["falscher_alarm"] == 0 and g["anzeige"] == "gleich", "Während alles läuft: nie falscher Alarm")
		for k in g["geheilt"]: ok(g["geheilt"][k], "Ausgebessert: " + k)
		ok(g["gesehen"] > 0 and g["danach"] == ["gleich", 0], "Danach sind die Welten gleich"); ok(g["neu"] == "laedt" and g["neu_da"] == ["drin", true, true, true] and g["neu_danach"] == ["gleich", 0], "Letztes Mittel: ganze Welt neu geladen, danach geht es weiter"); ok(g["fehler"] == 0, "Keine Fehler beim Gast")
	netz.verlassen(); DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 6))
	if OS.is_process_running(pid): OS.kill(pid)

## Große Entdeckerkarte mit Nachbarn, Expedition, Dürre und Bahn: Auch dabei darf der Abgleich nichts zu meckern haben
func _gast_gross(code: String) -> void:
	await _spiel(); netz.schluessel = "gross".md5_text(); netz.beitreten("Mia", "ws://127.0.0.1:%d" % (PORT + 14), code)
	await bis(func(): return netz.stand == "drin" and GameState.is_playing(), 80.0); await ruhe(22.0); var ms: Array = []
	for i in Mehrspieler.SCHRITTE: var t: int = Time.get_ticks_usec(); netz._summen(i); ms.append(snappedf((Time.get_ticks_usec() - t) / 1000.0, 0.1))
	var d := FileAccess.open(DATEI % 7, FileAccess.WRITE); d.store_var({"alarm": netz.abweichungen, "anzeige": netz.abgleich, "nachbarn": NeighborSys.neighbors.size(), "reisen": ExpeditionSys.active_expeditions.size(), "ms": ms}); d.close(); await ruhe(0.5); netz.verlassen(); get_tree().quit(0)

func _gross() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 7)); GameState.dev_all_buildings = true
	gc.call("start_new_game", "HUGE", "qa-seed", "Netz"); var tut: Node = gc.get_node_or_null("GameUI/UIRoot/Tutorial")
	if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); gc.dev_unlock_all_epochs(5); gc.dev_unlock_all_tech(); gc.dev_spawn_ferrets(60); gc.dev_neighbors_reveal(); gc.dev_neighbor_line(); gc.dev_neighbors_request(); var h: Vector2i = ColonySys.get_hall_tile(0)
	for art in ["EXPEDITION_CAMP", "EXPEDITION", "OBSERVATORY", "FARMHOUSE", "WELL", "LUMBERJACK"]:
		if not BuildingData.BUILDINGS.has(art): continue
		var p: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 3, 12); var b: BuildingEntity = BuildingSys.build_free(art, p.x, p.y, gc.world)
		if b != null: gc.renderer.add_building(b)
	ResourceSys.force_add("TOOLS", 5.0); print("       Expedition: ", ExpeditionSys.send(3, 2.0)); netz.runde = 5.0; netz.eroeffnen("Leander", "", false, PORT + 14); await bis(func(): return netz.stand == "drin", 5.0); var pid: int = _starte(netz.code, 7)
	await bis(func(): return netz.spieler.size() == 2 and netz.spieler.values()[-1]["bereit"], 90.0); GameState.set_game_speed(3.0); await ruhe(8.0); gc.dev_start_drought(); gc.dev_next_season(); await ruhe(5.0); gc.dev_annex_first()
	await bis(func(): return not _lade(DATEI % 7).is_empty(), 60.0); var g: Dictionary = _lade(DATEI % 7); print("       ", g)
	ok(g.get("alarm") == 0 and g.get("anzeige") == "gleich" and g.get("nachbarn", 0) > 0, "Große Karte mit Nachbarn, Expedition, Dürre und Bahn: kein falscher Alarm"); netz.verlassen()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 7))
	if OS.is_process_running(pid): OS.kill(pid)

# ── Stufe 5: schenken, tauschen, Bahn zum Freund, helfen ─────────────────────

func _lager(kolonie: int, w: String) -> int: return Handel.bestand(kolonie, w)
func _knopf(n: String) -> Button: return gc.get_node("GameUI/UIRoot").find_child(n, true, false) as Button

func _gast_handel(code: String) -> void:
	await _spiel(); var b: Dictionary = {}; var texte: Array = []; GameState.notification_requested.connect(func(t: String, _c: Color): texte.append(t)); netz.schluessel = "handel".md5_text()
	netz.beitreten("Mia", "ws://127.0.0.1:%d" % (PORT + 15), code); await bis(func(): return netz.stand == "drin" and GameState.is_playing() and ColonySys.mein_team() == 1, 60.0); await ruhe(0.5)
	var ich: int = ColonySys.active_id; var fenster: Control = gc.get_node("GameUI/UIRoot/HandelPanel"); b["freunde"] = Handel.freunde(); b["ich"] = ich
	# Über das echte Fenster schenken
	fenster.oeffnen(0); await ruhe(0.2); b["fenster"] = [fenster.visible, fenster._wer.item_count]; b["holz"] = [_lager(ich, "WOOD"), _lager(0, "WOOD")]
	_knopf("SchenkenBtn").pressed.emit(); await bis(func(): return _lager(0, "WOOD") >= b["holz"][1] + 5, 6.0); b["danach"] = [_lager(ich, "WOOD"), _lager(0, "WOOD")]; fenster.hide()
	# Angebot des Gastgebers: Karte, annehmen
	await bis(func(): return not Handel.angebote.is_empty(), 15.0); await ruhe(1.2); b["karte"] = [fenster._karte.visible, fenster._karte_text.text, fenster._karte_ja.disabled]
	var vorher: Array = [_lager(ich, "STONE"), _lager(ich, "BERRIES")]; fenster._karte_ja.pressed.emit(); await bis(func(): return Handel.angebote.is_empty(), 6.0); await ruhe(0.6)
	b["tausch"] = [_lager(ich, "STONE") - vorher[0], _lager(ich, "BERRIES") - vorher[1], fenster._karte.visible]
	# Eigenes Angebot, der Gastgeber lehnt ab
	Auftraege.tun("angebot", [0, "WOOD", 5, "TOOLS", 5]); await bis(func(): return Handel.angebote.size() == 1, 6.0); await bis(func(): return Handel.angebote.is_empty(), 10.0); await ruhe(0.5)
	await bis(func(): return texte.any(func(t): return "Zug von" in t) and texte.any(func(t): return "geholfen" in t), 60.0); await ruhe(6.0)
	b["alarm"] = netz.abweichungen; b["texte"] = texte; b["fehler"] = fehler
	var d := FileAccess.open(DATEI % 8, FileAccess.WRITE); d.store_var(b); d.close(); await ruhe(0.5); netz.verlassen(); get_tree().quit(0)

func _handel() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 8)); _neue_welt("netz6"); GameState.dev_unlimited_storage = false; netz.runde = 5.0
	var platz: Vector2i = gc.guter_platz([]); var dort: int = gc.gruenden_fuer(1, "Dorf von Mia", platz.x, platz.y); netz.bekannte["handel".md5_text().sha256_text()] = {"name": "Mia", "baut": true, "farbe": 1, "team": 1}
	for id in [0, dort]:
		ResourceSys.use_colony(id)
		for w in ["WOOD", "STONE", "BERRIES"]: ResourceSys.resources[w] = 30.0
	ResourceSys.use_colony(0); var meldungen: Array = []; var hoeren := func(t: String, _c: Color): meldungen.append(t)
	GameState.notification_requested.connect(hoeren)
	# Regeln
	ok(Handel.freunde() == [dort], "Das Dorf des Freundes steht zur Wahl")
	ok(not Auftraege.tun("schenken", [dort, "WOOD", 50]) and not Auftraege.tun("schenken", [0, "WOOD", 5]) and not Auftraege.tun("schenken", [dort, "WOOD", -5]) and not Auftraege.tun("schenken", [dort, "WATER", 5]) and _lager(0, "WOOD") == 30 and _lager(dort, "WOOD") == 30, "Zu viel, an sich selbst, negativ oder falsche Ware: nichts passiert")
	ok(Auftraege.tun("schenken", [dort, "WOOD", 10]) and _lager(0, "WOOD") == 20 and _lager(dort, "WOOD") == 40, "Geschenk kommt an"); Auftraege.tun("schenken", [dort, "WOOD", 10])
	ResourceSys.use_colony(dort); var frei: float = ResourceSys.get_free_space(); ResourceSys.force_add("IRON", frei - 3.0); ResourceSys.use_colony(0)
	ok(not Auftraege.tun("schenken", [dort, "WOOD", 5]) and _lager(0, "WOOD") == 10, "Volles Lager beim Freund: Das Geschenk bleibt hier"); ResourceSys.use_colony(dort); ResourceSys.resources["IRON"] = 0.0; ResourceSys.use_colony(0)
	ok(Auftraege.tun("angebot", [dort, "WOOD", 10, "STONE", 5]) and not Auftraege.tun("angebot_ja", [Handel.naechste - 1]) and _lager(0, "WOOD") == 10, "Das eigene Angebot kann man nicht selbst annehmen")
	ResourceSys.resources["WOOD"] = 3.0; ok("nicht genug" in Handel.annehmen(Handel.naechste - 1) and _lager(dort, "STONE") == 30, "Ware inzwischen verbraucht: Es wird nicht getauscht"); ResourceSys.resources["WOOD"] = 30.0
	var stand: Dictionary = JSON.parse_string(JSON.stringify(Handel.serialize())); var war: Dictionary = Handel.angebote.duplicate(true); Handel.deserialize(stand); ok(Handel.angebote == war, "Angebote überstehen Speichern und Laden")
	Handel.deserialize({"angebote": {"x": 5, "7": {"von": 0}, "8": {"von": 0, "an": 1, "gib": "QUATSCH", "gibt": 1, "will": "WOOD", "wills": 1}}}); ok(Handel.angebote.is_empty(), "Kaputte Angebote im Spielstand werden verworfen")
	for i in 9: Auftraege.tun("angebot", [dort, "WOOD", 5, "STONE", 5])
	ok(Handel.angebote.size() == Handel.HOECHSTENS, "Höchstens %d offene Angebote" % Handel.HOECHSTENS); Handel.init()
	# Mit echtem Gast
	netz.eroeffnen("Leander", "", false, PORT + 15); await bis(func(): return netz.stand == "drin", 5.0); var pid: int = _starte(netz.code, 8); meldungen.clear()
	await bis(func(): return meldungen.any(func(t): return "schenkt dir" in t), 60.0); ok(meldungen.any(func(t): return "Dorf von Mia schenkt dir 10" in t), "Der Gastgeber liest vom Geschenk"); var g1: int = netz.spieler.keys().max()
	var alles: Array = [_lager(0, "WOOD"), _lager(dort, "WOOD")]
	_wunsch(g1, [dort, [["schenken", 0, "WOOD", 999999], ["schenken", 0, "WOOD", -50], ["schenken", dort, "WOOD", 5], ["angebot", 0, "WOOD", 0, "STONE", 5], ["angebot_ja", 999], ["schenken", "a", 1, 1]]]); _wunsch(g1, [0, [["schenken", dort, "WOOD", 20]]])
	ok([_lager(0, "WOOD"), _lager(dort, "WOOD")] == alles and Handel.angebote.is_empty(), "Unsinnige Wünsche und Geschenke aus fremdem Lager: verworfen")
	await ruhe(1.0); Auftraege.tun("angebot", [dort, "STONE", 20, "BERRIES", 10]); _wunsch(g1, [0, [["angebot_ja", Handel.naechste - 1]]]); ok(Handel.angebote.size() == 1, "Niemand nimmt im Namen eines anderen an")
	await bis(func(): return Handel.angebote.is_empty(), 15.0); ok(meldungen.any(func(t): return "hat getauscht" in t), "Der Gastgeber liest vom Tausch")
	await bis(func(): return Handel.angebote.size() == 1, 10.0); await ruhe(1.2); var fenster: Control = gc.get_node("GameUI/UIRoot/HandelPanel")
	ok(fenster._karte.visible and fenster._karte_ja.disabled and "fehlt dir" in fenster._karte_text.text, "Karte beim Gastgeber: Was fehlt, steht da"); (fenster._karte.find_child("Nein", true, false) as Button).pressed.emit(); ok(Handel.angebote.is_empty() and not fenster._karte.visible, "Abgelehnt")
	# Bahn
	GameState.dev_unlimited_storage = true; ResourceSys.force_add("STEEL", 50.0); ResourceSys.force_add("MACHINES", 20.0); print("       ", gc.dev_rail_test_line(dort)); var linie: int = RailSys.meine_linien()[0] if not RailSys.meine_linien().is_empty() else -1
	ok(linie >= 0 and RailSys.halt_bei_freund(int(RailSys.lines[linie]["stops"][1])), "Linie zum Bahnhof des Freundes"); ok(not Auftraege.tun("fracht_halte", [linie, 0, 1, 0]), "Beim Freund laden geht nicht")
	var bretter: int = _lager(dort, "PLANKS"); var holz: int = _lager(dort, "WOOD"); GameState.set_game_speed(3.0); await bis(func(): return _lager(dort, "PLANKS") > bretter + 5, 60.0)
	ok(_lager(dort, "PLANKS") > bretter + 5 and RailSys.trains.all(func(t): return float(t.cargo.get("WOOD", 0.0)) == 0.0) and _lager(dort, "WOOD") >= holz - 1, "Der Zug bringt Bretter und nimmt kein Holz mit")
	# Helfen
	GameState.set_game_speed(1.0); GameState.dev_unlimited_storage = false; var h: Vector2i = ColonySys.get_hall_tile(dort); var p: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 3, 12); var bau: BuildingEntity = BuildingSys.build_free("SAWMILL", p.x, p.y, gc.world, dort)
	bau.is_under_construction = true; bau.construction_progress = 0.0; gc.renderer.add_building(bau); gc._toggle_fp_mode(); await ruhe(0.5); var geht: bool = gc.innen.arbeit_draussen("BUILD", p, bau); ok(geht, "Mitbauen beim Freund beginnt")
	if geht: gc.innen._abrechnen(); await ruhe(0.3); gc.innen._arbeit_ende(); ok(bau.construction_progress > 0.0, "Die Baustelle des Freundes kommt voran")
	if gc._fp_mode: gc._toggle_fp_mode()
	await bis(func(): return not _lade(DATEI % 8).is_empty(), 60.0); var g: Dictionary = _lade(DATEI % 8)
	if g.is_empty(): ok(false, "Gast hat keinen Bericht geschickt")
	else:
		print("       ", g)
		ok(g["freunde"] == [0] and g["fenster"] == [true, 1], "Gast: Handelsfenster offen"); ok(g["danach"] == [g["holz"][0] - 10, g["holz"][1] + 10], "Gast: Geschenk über das Fenster, beide Lager stimmen")
		ok(g["karte"][0] and "20" in g["karte"][1] and not g["karte"][2], "Gast: Karte mit dem Angebot"); ok(absi(g["tausch"][0] - 20) <= 1 and g["tausch"][1] <= -10 and g["tausch"][1] >= -16 and not g["tausch"][2], "Gast: getauscht %s" % [g["tausch"]])
		for t in ["möchte gerade nicht tauschen", "Zug von", "Leander hat dir geholfen"]: ok(g["texte"].any(func(x): return t in x), "Gast liest: " + t)
		ok(g["alarm"] == 0 and g["fehler"] == 0, "Gast: keine Abweichung, keine Fehler")
	ok(not meldungen.any(func(t): return "Zug von" in t or "geholfen" in t), "Was nur den Gast angeht, liest der Gastgeber nicht")
	netz.verlassen(); GameState.notification_requested.disconnect(hoeren); DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 8))
	if OS.is_process_running(pid): OS.kill(pid)

## Stufe 6: Gäste arbeiten, streicheln und fahren mit
func _hin(k: Vector2i) -> void:
	gc.player.teleport_to(gc.renderer.tile_to_world3d(k.x, k.y) + Vector3(1.6, 0.4, 0.0)); gc._player_pos_valid = true
	if not gc._fp_mode: gc._toggle_fp_mode()

## Runde bis zum Ergebnis. gibt [Zeile am Ende, während des Wartens]
func _runde(sek: float) -> Array:
	await ruhe(sek); gc.innen._abrechnen(); var warten: String = gc.innen._hud._meldung.text
	await bis(func(): return gc.innen._hud._meldung.text != warten, 4.0); return [gc.innen._hud._meldung.text, warten]

func _gast_arbeit(code: String) -> void:
	await _spiel(); var b: Dictionary = {}; var texte: Array = []; GameState.notification_requested.connect(func(t: String, _c: Color): texte.append(t)); netz.schluessel = "arbeit".md5_text()
	netz.beitreten("Mia", "ws://127.0.0.1:%d" % (PORT + 16), code); await bis(func(): return netz.stand == "drin" and GameState.is_playing() and ColonySys.mein_team() == 1, 60.0); await ruhe(0.5)
	var ich: int = ColonySys.active_id; var h: Vector2i = ColonySys.get_hall_tile(ich); var baum := Vector2i(-1, -1); var bau: BuildingEntity = null; var saege: BuildingEntity = null
	for x in gc.world.size():
		for y in gc.world[x].size():
			var n: Variant = gc.world[x][y].get("resource_node")
			if n is Dictionary and float(n.get("amount", 0.0)) == 175.0: baum = Vector2i(x, y)
	for e in BuildingSys.buildings:
		if e.is_under_construction and e.colony_id == 0: bau = e
		if e.id == "SAWMILL" and not e.is_under_construction and e.colony_id == 0: saege = e
	# Draußen: zu kurz gearbeitet, dann richtig
	_hin(baum); await ruhe(0.6); gc._update_fp_interaction(); b["ziel"] = [gc._fp_target_kind, gc._fp_target_res]
	b["los"] = gc.innen.arbeit_draussen("WOOD", baum); b["kurz"] = await _runde(0.5); gc.innen._arbeit_ende(); await ruhe(0.5); b["holz"] = _lager(ich, "WOOD")
	gc.innen.arbeit_draussen("WOOD", baum); b["lang"] = await _runde(4.6); await bis(func(): return _lager(ich, "WOOD") > b["holz"], 4.0); b["holz2"] = _lager(ich, "WOOD"); gc.innen._arbeit_ende()
	# Streicheln
	var f: FerretEntity = PopMgr.ferrets.filter(func(e): return e.colony_id == ich)[0]; gc._fp_target_ferret = f; gc._pet_ferret(); await ruhe(0.8); gc._fp_target_ferret = f; gc._pet_ferret(); await ruhe(0.8)
	# Mitbauen beim Gastgeber
	_hin(Vector2i(bau.tile_x, bau.tile_y)); await ruhe(0.4); b["bau_los"] = gc.innen.arbeit_draussen("BUILD", Vector2i(bau.tile_x, bau.tile_y), bau); b["bau"] = await _runde(4.6); gc.innen._arbeit_ende()
	# Im Sägewerk des Gastgebers, zusammen mit ihm
	gc.innen.hinlaufen(saege); await bis(func(): return gc.innen.raum != null, 20.0); await ruhe(0.3); Input.action_press("move_up"); await bis(func(): return gc.innen.drinnen, 8.0); await ruhe(0.3); Input.action_release("move_up")
	b["drin"] = gc.innen.drinnen; _an_die_arbeit(); b["hinweis"] = gc.innen.hinweis(); b["saege_los"] = gc.innen.arbeit_starten()
	await bis(func(): return netz.spieler[0]["tut"] == "PLANKS", 30.0); await ruhe(0.5); var m: Mitspieler = netz._figuren[0]; b["sieht"] = [m.visible, m._tut.text, m._anim.current_animation]
	b["saege"] = await _runde(4.0); gc.innen._arbeit_ende(); await ruhe(2.5)
	# Bahn
	await bis(func(): return not RailSys.trains.is_empty() and RailSys.trains[0].state == "DWELL" and RailSys.trains[0].line_id >= 0, 40.0)
	if gc.innen.drinnen: gc.innen._hinausstellen()
	var z: TrainEntity = RailSys.trains[0]; gc._board_train(z); b["steigt_ein"] = RailSys.riding == z; await ruhe(1.0); b["sitzt"] = gc.player.global_position.distance_to(gc._rail_renderer().get_loco_node(z).global_position) < 2.5
	await bis(func(): return RailSys.riding != null and z.state == "MOVING", 45.0); var von: Vector3 = gc.player.global_position; await ruhe(2.0); b["faehrt"] = [RailSys.riding == z, von.distance_to(gc.player.global_position)]
	await bis(func(): return z.state == "DWELL", 60.0); await ruhe(0.3); b["halt"] = gc._fp_target_kind; gc._try_start_fp_interaction(); b["raus"] = RailSys.riding == null; await ruhe(6.0)
	b["alarm"] = netz.abweichungen; b["texte"] = texte; b["fehler"] = fehler
	var d := FileAccess.open(DATEI % 9, FileAccess.WRITE); d.store_var(b); d.close(); await ruhe(0.5); netz.verlassen(); get_tree().quit(0)

func _an_die_arbeit() -> void:
	var r: InteriorRoom = gc.innen.raum; var k: Transform3D = r.global_transform * (r.anker["Kamera_PLANKS"] as Transform3D)
	gc.player.global_position = Vector3(k.origin.x, gc.player.global_position.y, k.origin.z)

func _arbeit() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 9)); _neue_welt("netz6"); GameState.dev_unlimited_storage = false; netz.runde = 5.0
	var platz: Vector2i = gc.guter_platz([]); var dort: int = gc.gruenden_fuer(1, "Dorf von Mia", platz.x, platz.y); netz.bekannte["arbeit".md5_text().sha256_text()] = {"name": "Mia", "baut": true, "farbe": 1, "team": 1}
	GameState.dev_unlimited_storage = true; print("       ", gc.dev_rail_test_line(dort)); GameState.dev_unlimited_storage = false
	for id in [0, dort]:
		ResourceSys.use_colony(id)
		for w in ResourceSys.resources: ResourceSys.resources[w] = 0.0
		ResourceSys.resources["WOOD"] = 90.0 if id == 0 else 20.0; ResourceSys.resources["BERRIES"] = 30.0
	ResourceSys.use_colony(0); var h0: Vector2i = ColonySys.get_hall_tile(0)
	var p: Vector2i = gc._find_free_tile_ring(platz.x, platz.y, gc.world, 4, 12); gc.world[p.x][p.y]["resource_node"] = {"type": "WOOD", "amount": 175.0, "max": 175.0, "depleted": false}
	var q: Vector2i = gc._find_free_tile_ring(h0.x, h0.y, gc.world, 5, 14); var saege: BuildingEntity = BuildingSys.build_free("SAWMILL", q.x, q.y, gc.world, 0); gc.renderer.add_building(saege)
	q = gc._find_free_tile_ring(h0.x, h0.y, gc.world, 7, 16); var bau: BuildingEntity = BuildingSys.build_free("HOUSE", q.x, q.y, gc.world, 0); bau.is_under_construction = true; bau.construction_progress = 0.0; gc.renderer.add_building(bau)
	var meldungen: Array = []; var hoeren := func(t: String, _c: Color): meldungen.append(t)
	GameState.notification_requested.connect(hoeren)
	ok(not Auftraege.tun("arbeit", [p.x, p.y, "WOOD", 100]), "Der Auftrag ist nur für Gäste da")
	for w in WorkGame.SPIELE: ok(Mehrspieler.arbeit_name(Mehrspieler.arbeit_zahl(w)) == w and Mitspieler.BEWEGUNG.has(w) and WorkGame.TAETIGKEIT.has(w), "Arbeit unterwegs und sichtbar: " + w)
	netz.eroeffnen("Leander", "", false, PORT + 16); await bis(func(): return netz.stand == "drin", 5.0); var pid: int = _starte(netz.code, 9)
	await bis(func(): return netz.spieler.keys().any(func(n): return n > 0 and netz.spieler[n]["bereit"]), 60.0); var g1: int = netz.spieler.keys().max(); var holz: int = _lager(dort, "WOOD")
	_wunsch(g1, [dort, [["arbeit", p.x, p.y, "WOOD", 100], ["arbeit", -5, 99999, "WOOD", 100], ["arbeit", p.x, p.y, "QUATSCH", 100], ["streicheln", -7]]])
	netz.spieler[g1]["tut"] = "WOOD"; netz.spieler[g1]["tut_seit"] = -99999; _wunsch(g1, [dort, [["arbeit", h0.x, h0.y, "WOOD", 100], ["arbeit", -5, 99999, "WOOD", 100]]]); netz.spieler[g1]["tut"] = ""
	ok(_lager(dort, "WOOD") <= holz, "Ohne Arbeit, aus der Ferne oder Unsinn: kein Ertrag")
	# Der Gastgeber arbeitet im selben Sägewerk
	await bis(func(): return netz._figuren.has(g1), 20.0); var fig: Mitspieler = netz._figuren[g1]; ok(await bis(func(): return fig._anim.current_animation == "Chop" and fig._tut.text == "Holz spalten", 30.0), "Der Gastgeber sieht, was Mia tut")
	await bis(func(): return netz.spieler[g1]["tut"] == "PLANKS", 60.0); ok(bau.construction_progress > 0.0, "Der Gast hat mitgebaut")
	gc.innen.hinlaufen(saege); await bis(func(): return gc.innen.raum != null, 20.0); await ruhe(0.3); Input.action_press("move_up"); await bis(func(): return gc.innen.drinnen, 8.0); await ruhe(0.3); Input.action_release("move_up"); _an_die_arbeit()
	ok(gc.innen.arbeit_starten(), "Beide arbeiten im selben Raum"); await ruhe(1.0); gc.innen._abrechnen(); ok("Zusammen" in gc.innen._hud._meldung.text, "Gastgeber: %s" % gc.innen._hud._meldung.text)
	gc.innen._nachlauf = 60.0; await bis(func(): return meldungen.any(func(x): return "Mia hat dir geholfen" in x and "Bretter" in x), 20.0); ok(meldungen.any(func(x): return "Mia hat dir geholfen" in x and "Bretter" in x), "Der Gastgeber bekommt die Bretter des Gastes")
	gc.innen._arbeit_ende(); gc.innen._hinausstellen()
	if gc._fp_mode: gc._toggle_fp_mode()
	GameState.set_game_speed(3.0); var t: TrainEntity = RailSys.trains[0]; await bis(func(): return t.state == "DWELL", 60.0); t.timer = 30.0
	await bis(func(): return netz.spieler.has(g1) and netz.spieler[g1]["zug"] == t.id, 60.0); await ruhe(0.5); var lok: Node3D = gc._rail_renderer().get_loco_node(t); ok(fig.visible and fig.global_position.distance_to(lok.global_position) < 2.0, "Mia sitzt sichtbar im Führerhaus"); t.timer = minf(t.timer, 1.5)
	RailSys.riding = t; await ruhe(0.2); ok(fig.global_position.distance_to(lok.global_position) > 1.0 or not fig.visible, "Fahre ich selbst mit, sitzt Mia auf dem Wagen"); RailSys.riding = null
	await bis(func(): return not _lade(DATEI % 9).is_empty(), 100.0); var g: Dictionary = _lade(DATEI % 9)
	if g.is_empty(): ok(false, "Gast hat keinen Bericht geschickt")
	else:
		print("       ", g)
		ok(g["los"] and "nicht" in g["kurz"][0], "Zu kurz gearbeitet: kein Ertrag"); ok(g["lang"][0].begins_with("+") and g["holz2"] > g["holz"], "Gast fällt Holz: %s" % g["lang"][0])
		ok(g["bau_los"] and g["bau"][0].begins_with("+"), "Gast baut mit: %s" % g["bau"][0]); ok(g["drin"] and "[E]" in g["hinweis"] and g["saege_los"] and "Zusammen" in g["saege"][0], "Gast sägt mit: %s" % g["saege"][0])
		ok(g["sieht"][0] and "Bretter" in g["sieht"][1] and g["sieht"][2] == "Saw", "Gast sieht den Gastgeber sägen"); ok(g["texte"].any(func(x): return "Pause" in x) and g["texte"].any(func(x): return "🐹" in x), "Gast streichelt, beim zweiten Mal braucht es eine Pause")
		ok(g["steigt_ein"] and g["sitzt"] and g["faehrt"][0] and g["faehrt"][1] > 0.5 and g["halt"] == "TRAIN_EXIT" and g["raus"], "Gast fährt mit und steigt aus"); ok(g["alarm"] == 0 and g["fehler"] == 0, "Gast: keine Abweichung, keine Fehler")
	ok(meldungen.any(func(x): return "Mia hat dir geholfen" in x), "Der Gastgeber liest von der Hilfe")
	netz.verlassen(); GameState.notification_requested.disconnect(hoeren); DirAccess.remove_absolute(ProjectSettings.globalize_path(DATEI % 9))
	if OS.is_process_running(pid): OS.kill(pid)

func _gastgeber() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://netztest_gebaut"))
	for n in ["user://netztest_jetzt", DATEI % 1, DATEI % 2, (DATEI % 1) + "2", (DATEI % 2) + "2", (DATEI % 1) + "3", (DATEI % 2) + "3"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(n))
	gc.call("start_new_game", "SMALL", "netz", "Netz"); var tut: Node = gc.get_node_or_null("GameUI/UIRoot/Tutorial")
	if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); GameState.dev_all_buildings = true
	_auftraege_allein()
	gc.dev_unlock_all_epochs(5); gc.dev_unlock_all_tech(); gc.dev_spawn_ferrets(25); gc.dev_rail_test_line(); await ruhe(0.5)
	ok(not netz.beitreten("x", "", "ABCDEFGH") and not netz.beitreten("x", "127.0.0.1", "zu kurz"), "Ohne Adresse oder mit falschem Code geht es gar nicht erst los")
	ok(netz.eroeffnen("Leander", "", false, PORT), "Raum eröffnen")
	await bis(func(): return netz.stand == "drin", 5.0); ok(netz.code.length() == 8, "Raumcode ist da")
	var pids: Array = [_starte(netz.code, 1), _starte(netz.code, 2)]
	await bis(func(): return netz.spieler.size() == 3 and netz.spieler[1]["bereit"] and netz.spieler[2]["bereit"], 60.0)
	ok(netz.spieler.size() == 3, "Zwei Gäste sind beigetreten"); await ruhe(2.0)
	# Nicht nach der Uhr: Auf einem beschäftigten Rechner ist Gast 1 sonst gerade in einem Haus und deshalb zu Recht nicht zu sehen
	var beide: Callable = func(): return netz._figuren.size() == 2 and netz._figuren.values().all(func(m): return (m as Node3D).visible)
	ok(await bis(beide, 15.0), "Der Gastgeber sieht beide Frettchen")
	ok((netz._figuren[1] as Node3D).find_child("Name", true, false).text.begins_with("Gast"), "Mit Namen darüber")
	# Störer in der Rolle eines Gastes: nichts davon darf etwas bewirken
	var vor: int = BuildingSys.buildings.size(); var alt: Dictionary = netz.spieler[1].duplicate()
	for b in [PackedByteArray([1]), PackedByteArray([1, 1, 2, 3]), PackedByteArray([1, 6, 0]), PackedByteArray([9, 7]), Mehrspieler.packen(3, {"haeuser": {}})]: netz._vom_gast(b)
	var boese := PackedByteArray(); boese.resize(Mehrspieler.POS_BYTES + 1); boese.encode_s16(19, -1); boese.encode_s16(21, -1); boese[0] = 1; boese[1] = 6; boese.encode_float(2, NAN); boese.encode_float(6, INF); netz._vom_gast(boese)
	ok((netz.spieler[1]["pos"] as Vector3).is_finite() and netz.spieler[1]["name"] == alt["name"] and BuildingSys.buildings.size() == vor, "Kaputte Nachrichten eines Gastes bleiben ohne Wirkung")
	boese.encode_float(2, 1.0e9); boese.encode_float(6, 0.0); netz._vom_gast(boese); ok(netz.spieler[1]["pos"].x <= gc.renderer.world_w * WorldRenderer3D.TILE_SIZE, "Eine Position außerhalb der Karte wird begrenzt")
	boese.encode_s16(19, 9999); boese.encode_s16(21, -7); netz._vom_gast(boese); ok(netz.spieler[1]["haus"] == Mehrspieler.DRAUSSEN, "Ein Haus, das es nicht gibt: verworfen")
	ok(Mehrspieler.auspacken(2000000000, PackedByteArray([1, 2, 3, 4]), Mehrspieler.MAX_WELT).is_empty(), "Paket, das sich riesig macht: verworfen")
	ok(not Mehrspieler.welt_gueltig({"world": {"size_w": 99999, "size_h": 99999, "tiles": []}}), "Unmögliche Welt: verworfen")
	# Welt verändern, während die Gäste da sind
	var h: Vector2i = ColonySys.get_hall_tile(0); var p1: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 2, 10)
	var neu: BuildingEntity = BuildingSys.build_free("HOUSE", p1.x, p1.y, gc.world); gc.renderer.add_building(neu)
	var p2: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 3, 10); gc._place_path(p2.x, p2.y, "DIRT" if BuildingData.PATH_TYPES.has("DIRT") else str(BuildingData.PATH_TYPES.keys()[0]))
	gc.dev_spawn_ferrets(3); GameState.set_game_speed(3.0); await ruhe(9.0)
	var weg: BuildingEntity = BuildingSys.build_free("HOUSE", h.x + 4, h.y + 4, gc.world) if gc.world[h.x + 4][h.y + 4].get("building") == null else null
	if weg != null: await ruhe(2.0); BuildingSys.buildings.erase(weg); gc.world[weg.tile_x][weg.tile_y]["building"] = null
	# Mitbauen
	for r in ["WOOD", "STONE", "PLANKS", "IRON", "TOOLS"]: ResourceSys.force_add(r, 500.0)
	var meldungen: Array = []; var hoeren := func(t: String, _c: Color): meldungen.append(t)
	GameState.notification_requested.connect(hoeren); GameState.set_placement("BUILDING", "SAWMILL")
	var aktiv: int = ColonySys.active_id; var g1: int = 1 if netz.spieler[1]["name"] == "Gast1" else 2
	ok(netz.spieler[g1]["bittet"] and not netz.spieler[3 - g1]["bittet"] and netz._anfrage.visible, "Nur wer mitspielen will, fragt, und der Gastgeber sieht die Karte")
	(netz._anfrage.find_child("Ja", true, false) as Button).pressed.emit(); ok(netz.spieler[g1]["baut"] and not netz.spieler[3 - g1]["baut"] and not netz._anfrage.visible, "Erlaubt ist es nur für diesen einen")
	await bis(func(): return FileAccess.file_exists("user://netztest_gebaut"), 45.0)
	ok(GameState.placement_mode == "BUILDING", "Der Gastgeber behält sein Bauwerkzeug, während der Gast baut"); GameState.cancel_placement()
	ok(meldungen.filter(func(t): return "verkauft" in t or "Frettchenbaum" in t).is_empty(), "Meldungen zu Wünschen sieht nur der Gast")
	ok(GameState.dev_all_buildings and ColonySys.active_id == aktiv and ResourceSys.current_colony == aktiv and not Auftraege.fuer_gast and not GameState.umleiten.is_valid(), "Danach ist beim Gastgeber alles wie vorher")
	GameState.notification_requested.disconnect(hoeren)
	await _boese_wuensche()
	# Anhalten, alles ankommen lassen, vergleichen
	GameState.set_game_speed(0.0); await ruhe(9.5); GameState.hud_update_requested.emit(); await ruhe(0.5)
	var ich: Dictionary = abbild(); FileAccess.open("user://netztest_jetzt", FileAccess.WRITE).close()
	await bis(func(): return not _lade(DATEI % 1).is_empty() and not _lade(DATEI % 2).is_empty(), 30.0)
	var farben: Array = _alle_farben(); ok(farben[0] != farben[1] and farben[1] != farben[2] and farben[0] != farben[2], "Jeder Spieler hat eine eigene Farbe %s" % [farben])
	for n in [1, 2]:
		var g: Dictionary = _lade(DATEI % n)
		if g.is_empty(): ok(false, "Gast %d hat keinen Bericht geschickt" % n); continue
		ok(g["fehler"] == 0 and g["mitspieler"] == 3 and g["figuren"] == 2, "Gast %d sieht die beiden anderen" % n)
		ok(g["farben"] == farben, "Gast %d sieht alle, auch sich selbst, in denselben Farben wie der Gastgeber" % n)
		ok(g["platz"] == "" and not g["gespeichert"] and g["erfolge"] == 0, "Gast %d kann nicht bauen, speichern oder Erfolge holen" % n)
		if n == 1:
			print("       ", g.get("texte")); ok(g["bittet"] and not g["leiste_vorher"] and g["leiste"], "Bauleiste erst nach der Erlaubnis")
			ok(g["haus"] and g["werkzeug_weg"], "Gast baut ein Haus (nach %d ms zu sehen)" % g["haus_ms"])
			ok(g["wege"] == [true, true, true], "Gast legt Weg, Gleis und Feld %s (%d ms)" % [g["wege"], g["wege_ms"]])
			ok(g["namen"] == ["Gästebahn", "Zusammen"], "Gast legt eine Linie an und benennt um %s" % [g["namen"]])
			ok(g["verkauft"] and (g["texte"] as Array).any(func(t): return "verkauft" in t), "Gast verkauft und bekommt die Meldung dazu")
			ok((g["texte"] as Array).any(func(t): return "Frettchenbaum" in t), "Den Frettchenbaum kann er nicht verkaufen")
		if n == 2: ok(g["menue"] == [true, true, true, true], "Gast kommt mit dem Knopf ins Menü und zurück, die Zeit läuft weiter %s" % [g["menue"]])
		ok(g["hinein"] and g["hinaus"], "Gast %d geht durch die Tür hinein und wieder hinaus" % n)
		ok(g["im_raum"] and g["wieder_da"], "Gast %d sieht den anderen im Raum und danach wieder draußen" % n)
		ok(g["hinweis"] == "" and not g["arbeitet"], "Gast %d kann drinnen noch nicht arbeiten" % n)
		ok(g["fp"] and g["bewegt"] > 1.0, "Gast %d läuft als Frettchen, die Kolonie bewegt sich (%.0f Kacheln, Bild %.1f ms)" % [n, g["bewegt"], g["bild_ms"]])
		for k in ich:
			var gleich: bool = g["abbild"][k] == ich[k] if k != "frettchen" else _nah(ich[k], g["abbild"][k])
			ok(gleich, "Gast %d: %s wie beim Gastgeber" % [n, k])
			if not gleich: _unterschied(ich[k], g["abbild"][k])
	netz.entfernen(1); await bis(func(): return netz.spieler.size() == 2, 5.0); ok(netz.spieler.size() == 2 and not netz.spieler.has(1), "Gast entfernen")
	netz.verlassen(); ok(not netz.aktiv() and netz._figuren.is_empty() and GameState.is_playing(), "Raum schließen, das Spiel läuft allein weiter")
	await bis(func(): return not _lade((DATEI % 1) + "2").is_empty() and not _lade((DATEI % 2) + "2").is_empty(), 15.0)
	for n in [1, 2]:
		var g: Dictionary = _lade((DATEI % n) + "2")
		ok(g.get("stand") == "aus" and g.get("gast") == false and g.get("zustand") == GameState.State.MAIN_MENU and g.get("fenster") and str(g.get("meldung")) != "", "Gast %d landet im Hauptmenü: \"%s\"" % [n, g.get("meldung")])
		ok(g.get("leiste") == false, "Gast %d: keine Bauleiste über dem Hauptmenü" % n)
	await bis(func(): return not _lade((DATEI % 1) + "3").is_empty() and not _lade((DATEI % 2) + "3").is_empty(), 20.0)
	for n in [1, 2]: ok(_lade((DATEI % n) + "3").get("frei") == true, "Gast %d spielt danach normal in einer eigenen Welt" % n)
	ok(absf(netz._ich()["pos"].y - gc.renderer.tile_to_world3d(gc.renderer.world3d_to_tile(gc.player.global_position).x, gc.renderer.world3d_to_tile(gc.player.global_position).y).y) < 0.1, "Das eigene Frettchen steht auf dem Boden")
	for p in pids:
		if OS.is_process_running(p): await ruhe(2.0)
		if OS.is_process_running(p): OS.kill(p)
	for n in ["user://netztest_jetzt", DATEI % 1, DATEI % 2, (DATEI % 1) + "2", (DATEI % 2) + "2", (DATEI % 1) + "3", (DATEI % 2) + "3"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(n))

## Orte kommen gerundet an, 5 Hundertstel Kachel Spielraum
func _nah(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.keys().all(func(k): return b.has(k) and (a[k][0] as Vector2).distance_to(b[k][0]) < 0.05 and a[k].slice(1) == b[k].slice(1))

func _unterschied(a: Variant, b: Variant) -> void:
	if a is Dictionary and b is Dictionary:
		var n: int = 0
		for k in a:
			if b.get(k) != a[k] and n < 4: n += 1; print("       ", k, ": ", a[k], " / ", b.get(k))
		print("       Anzahl ", a.size(), " / ", b.size())
	elif a is Array and b is Array and a.size() == b.size():
		var n: int = 0
		for i in a.size():
			if a[i] != b[i] and n < 4: n += 1; print("       ", i, ": ", a[i], " / ", b[i])
	else: print("       ", str(a).left(200), " / ", str(b).left(200))
