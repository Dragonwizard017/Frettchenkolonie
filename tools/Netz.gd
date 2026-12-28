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
	Engine.max_fps = 60
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() >= 3 and a[0] == "gast": await _gast(a[1], int(a[2])); return
	var nur: String = a[1] if a.size() > 1 else ""                # "vermittler" oder "spiel", sonst beides
	if nur != "spiel": _fenster_pruefen(); await _vermittler_pruefen()
	if nur != "vermittler": await _spiel(); await _gastgeber()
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
	dauer.sort(); bericht["bild_ms"] = dauer[dauer.size() * 95 / 100]; bericht["bewegt"] = bewegt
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
	gc.player.rotation.y += PI; Input.action_press("move_up"); await bis(func(): return not gc.innen.drinnen, 8.0); await ruhe(0.4); Input.action_release("move_up")
	bericht["hinaus"] = not gc.innen.drinnen

func _starte(code: String, nummer: int) -> int:
	return OS.create_process(OS.get_executable_path(), ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://_t/Netz.tscn", "--", "gast", code, str(nummer)])

func _lade(datei: String) -> Dictionary:
	if not FileAccess.file_exists(datei): return {}
	var f := FileAccess.open(datei, FileAccess.READ); return f.get_var() if f.get_length() > 0 else {}

func _gastgeber() -> void:
	for n in ["user://netztest_jetzt", DATEI % 1, DATEI % 2, (DATEI % 1) + "2", (DATEI % 2) + "2", (DATEI % 1) + "3", (DATEI % 2) + "3"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(n))
	gc.call("start_new_game", "SMALL", "netz", "Netz"); var tut: Node = gc.get_node_or_null("GameUI/UIRoot/Tutorial")
	if tut != null: tut.call("_finish")
	GameState.set_state(GameState.State.PLAYING); GameState.dev_all_buildings = true
	gc.dev_unlock_all_epochs(5); gc.dev_unlock_all_tech(); gc.dev_spawn_ferrets(25); gc.dev_rail_test_line(); await ruhe(0.5)
	ok(not netz.beitreten("x", "", "ABCDEFGH") and not netz.beitreten("x", "127.0.0.1", "zu kurz"), "Ohne Adresse oder mit falschem Code geht es gar nicht erst los")
	ok(netz.eroeffnen("Leander", "", false, PORT), "Raum eröffnen")
	await bis(func(): return netz.stand == "drin", 5.0); ok(netz.code.length() == 8, "Raumcode ist da")
	var pids: Array = [_starte(netz.code, 1), _starte(netz.code, 2)]
	await bis(func(): return netz.spieler.size() == 3 and netz.spieler[1]["bereit"] and netz.spieler[2]["bereit"], 60.0)
	ok(netz.spieler.size() == 3, "Zwei Gäste sind beigetreten"); await ruhe(2.0)
	ok(netz._figuren.size() == 2 and (netz._figuren[1] as Node3D).visible, "Der Gastgeber sieht beide Frettchen")
	ok((netz._figuren[1] as Node3D).find_child("Name", true, false).text.begins_with("Gast"), "Mit Namen darüber")
	# Störer in der Rolle eines Gastes: nichts davon darf etwas bewirken
	var vor: int = BuildingSys.buildings.size(); var alt: Dictionary = netz.spieler[1].duplicate()
	for b in [PackedByteArray([1]), PackedByteArray([1, 1, 2, 3]), PackedByteArray([1, 6, 0]), PackedByteArray([9, 7]), Mehrspieler.packen(3, {"haeuser": {}})]: netz._vom_gast(b)
	var boese := PackedByteArray(); boese.resize(19); boese[0] = 1; boese[1] = 6; boese.encode_float(2, NAN); boese.encode_float(6, INF); netz._vom_gast(boese)
	ok((netz.spieler[1]["pos"] as Vector3).is_finite() and netz.spieler[1]["name"] == alt["name"] and BuildingSys.buildings.size() == vor, "Kaputte Nachrichten eines Gastes bleiben ohne Wirkung")
	boese.encode_float(2, 1.0e9); boese.encode_float(6, 0.0); netz._vom_gast(boese); ok(netz.spieler[1]["pos"].x <= gc.renderer.world_w * WorldRenderer3D.TILE_SIZE, "Eine Position außerhalb der Karte wird begrenzt")
	ok(Mehrspieler.auspacken(2000000000, PackedByteArray([1, 2, 3, 4]), Mehrspieler.MAX_WELT).is_empty(), "Paket, das sich riesig macht: verworfen")
	ok(not Mehrspieler.welt_gueltig({"world": {"size_w": 99999, "size_h": 99999, "tiles": []}}), "Unmögliche Welt: verworfen")
	# Welt verändern, während die Gäste da sind
	var h: Vector2i = ColonySys.get_hall_tile(0); var p1: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 2, 10)
	var neu: BuildingEntity = BuildingSys.build_free("HOUSE", p1.x, p1.y, gc.world); gc.renderer.add_building(neu)
	var p2: Vector2i = gc._find_free_tile_ring(h.x, h.y, gc.world, 3, 10); gc._place_path(p2.x, p2.y, "DIRT" if BuildingData.PATH_TYPES.has("DIRT") else str(BuildingData.PATH_TYPES.keys()[0]))
	gc.dev_spawn_ferrets(3); GameState.set_game_speed(3.0); await ruhe(9.0)
	var weg: BuildingEntity = BuildingSys.build_free("HOUSE", h.x + 4, h.y + 4, gc.world) if gc.world[h.x + 4][h.y + 4].get("building") == null else null
	if weg != null: await ruhe(2.0); BuildingSys.buildings.erase(weg); gc.world[weg.tile_x][weg.tile_y]["building"] = null
	# Anhalten, alles ankommen lassen, vergleichen
	GameState.set_game_speed(0.0); await ruhe(9.5); GameState.hud_update_requested.emit(); await ruhe(0.5)
	var ich: Dictionary = abbild(); FileAccess.open("user://netztest_jetzt", FileAccess.WRITE).close()
	await bis(func(): return not _lade(DATEI % 1).is_empty() and not _lade(DATEI % 2).is_empty(), 30.0)
	for n in [1, 2]:
		var g: Dictionary = _lade(DATEI % n)
		if g.is_empty(): ok(false, "Gast %d hat keinen Bericht geschickt" % n); continue
		ok(g["fehler"] == 0 and g["mitspieler"] == 3 and g["figuren"] == 2, "Gast %d sieht die beiden anderen" % n)
		ok(g["platz"] == "" and not g["gespeichert"] and g["erfolge"] == 0, "Gast %d kann nicht bauen, speichern oder Erfolge holen" % n)
		ok(g["hinein"] and g["hinaus"], "Gast %d geht durch die Tür hinein und wieder hinaus" % n)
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
