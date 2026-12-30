class_name Auftraege
extends Node
## Zentrale Stelle für alles, was ein Spieler an der Welt verändert (Mehrspieler, Stufe 2, v16.37). Hängt am GameController.
##
## Klicks und Fenster rufen nur tun(art, angaben) auf, nie direkt die Systeme.
##   allein oder als Gastgeber   wird sofort ausgeführt
##   als Gast                    geht als Wunsch an den Gastgeber (Mehrspieler.wuenschen), der ihn prüft und ausführt
## Neue Aktion: Eintrag in ARTEN (Typ jeder Angabe) und eine Funktion _a_<art>, die true zurückgibt, wenn es geklappt hat.
## Die Funktionen dürfen den Angaben nicht trauen, sie können von einem fremden Gerät kommen: Kachel, Kennung und Besitz immer prüfen.

const I: int = TYPE_INT
const S: int = TYPE_STRING
const B: int = TYPE_BOOL
const ARTEN: Dictionary = {
	"bauen": [I, I, S], "weg": [I, I, S, B], "gleis": [I, I, S, B], "feld": [I, I, S, B], "gelaende": [I, I, S], "ruine": [I, I],
	"verkaufen": [I, I], "ausbauen": [I, I], "stellen": [I, I, I], "vorrang": [I, I, I], "filter": [I, I, S],
	"forschen": [S], "epoche": [S], "kolonie_name": [I, S], "bezirk_name": [I, S], "expedition": [I, I], "annektieren": [I],
	"linie_neu": [], "linie_weg": [I], "linie_name": [I, S], "halt_dazu": [I, I], "halt_weg": [I, I], "halt_tauschen": [I, I, I],
	"fracht_dazu": [I], "fracht_weg": [I, I], "fracht_ware": [I, I, S], "fracht_halte": [I, I, I, I],
	"gruenden": [I, I],                              # nur für Gäste, führt Mehrspieler._wunsch_pruefen aus
	"schenken": [I, S, I], "angebot": [I, S, I, S, I], "angebot_ja": [I], "angebot_weg": [I],      # Handel.gd
	"arbeit": [I, I, S, I], "streicheln": [I],      # nur für Gäste: Minispiel fertig (Kachel, Ware, Können 0 bis 100), Frettchen streicheln (Nummer)
	"zug_kaufen": [I, I, I], "zug_linie": [I, I], "zug_weg": [I],
}
const MAX_TEXT: int = 40                          # Namen und Kennungen
const MAX_LINIEN: int = 40                        # Grenzen nur für Gäste
const MAX_HALTE: int = 30

static var da: Auftraege = null
static var fuer_gast: bool = false                # gerade wird der Wunsch eines Gastes ausgeführt: keine Töne, kein Kameraschwenk beim Gastgeber

static var ergebnis: Dictionary = {}              # was die letzte Arbeit eines Gastes eingebracht hat
static var wer: String = ""                       # Name dieses Gastes

var gc: Node = null

func _init() -> void: name = "Auftraege"
func _enter_tree() -> void: da = self; gc = get_parent()
func _exit_tree() -> void: if da == self: da = null

## true = hat geklappt. Als Gast immer false, die Antwort kommt erst später vom Gastgeber.
static func tun(art: String, angaben: Array = []) -> bool:
	if da == null: return false
	if GameState.gast: (da.gc.get("netz") as Mehrspieler).wuenschen(art, angaben); return false
	if not gueltig(art, angaben): push_error("Auftrag %s: falsche Angaben %s" % [art, angaben]); return false
	return da._ausfuehren(art, angaben)

static func gueltig(art: Variant, angaben: Variant) -> bool:
	if not art is String or not ARTEN.has(art) or not angaben is Array: return false
	var typen: Array = ARTEN[art]
	if (angaben as Array).size() != typen.size(): return false
	for i in typen.size():
		if typeof(angaben[i]) != typen[i]: return false
		if typen[i] == S and (angaben[i] as String).length() > MAX_TEXT: return false
	return true

## Wunsch eines Gastes für die Kolonie, die er gerade ansieht. meldungen sammelt, was sonst beim Gastgeber eingeblendet würde.
func fuer(kolonie: int, art: Variant, angaben: Variant, meldungen: Array) -> bool:
	if not gueltig(art, angaben) or not ColonySys.has_colony(kolonie) or ColonySys.is_npc(kolonie): return false
	var vorher: int = ColonySys.active_id; var frei: bool = GameState.dev_all_buildings; var viel: bool = GameState.dev_unlimited_storage
	ColonySys.active_id = kolonie; ResourceSys.use_colony(kolonie)
	GameState.dev_all_buildings = false; GameState.dev_unlimited_storage = false      # Entwickler-Werkzeuge gelten nur für den Gastgeber selbst
	GameState.umleiten = _sammeln.bind(meldungen)
	fuer_gast = true
	var ok: bool = _ausfuehren(art, angaben)
	fuer_gast = false
	GameState.umleiten = Callable()
	GameState.dev_all_buildings = frei; GameState.dev_unlimited_storage = viel
	if ColonySys.has_colony(vorher): ColonySys.active_id = vorher
	ResourceSys.use_colony(ColonySys.active_id)
	return ok

static func _sammeln(t: String, c: Color, meldungen: Array) -> void:
	if meldungen.size() < 8: meldungen.append([t, c])

func _ausfuehren(art: String, angaben: Array) -> bool:
	var ok: bool = bool(callv("_a_" + art, angaben))
	var netz: Mehrspieler = gc.get("netz")
	if ok and netz != null: netz.eilig(Vector2i(angaben[0], angaben[1]) if art in ["weg", "gleis", "feld", "gelaende", "ruine", "arbeit"] else Vector2i(-1, -1))
	return ok

# ── Prüfen ──────────────────────────────────────────────────────────────────

func _kachel(x: int, y: int) -> Dictionary:
	var w: Array = gc.get("world")
	return (w[x] as Array)[y] if x >= 0 and y >= 0 and x < w.size() and y < (w[x] as Array).size() else {}

## Gebäude auf der Kachel, wenn es einer Spieler-Kolonie gehört, sonst null. Das Lager seiner Kolonie zahlt.
func _haus(x: int, y: int) -> BuildingEntity:
	var b: BuildingEntity = _kachel(x, y).get("building")
	if b == null: return null
	if ColonySys.is_npc(b.colony_id): GameState.notify("Das gehört einer fremden Kolonie.", Color(0.8, 0.3, 0.1)); return null
	if ColonySys.fremd(b.colony_id): GameState.notify("Das gehört zu '%s'." % ColonySys.get_name_of(b.colony_id), Color(0.8, 0.3, 0.1)); return null
	if b.colony_id != ColonySys.active_id and fuer_gast: GameState.notify("Das gehört zu einer anderen Kolonie."); return null
	return b

## Gebiet eines anderen Spielers: Dort baut nur er.
func _fremdes_gebiet(x: int, y: int, still: bool = false) -> bool:
	var c: int = ColonySys.colony_of_tile(x, y)
	if c < 0 or not ColonySys.fremd(c): return false
	if not still: GameState.notify("Hier wohnt '%s'. Bauen darf da nur, wem die Kolonie gehört." % ColonySys.get_name_of(c), Color(0.85, 0.55, 0.15))
	return true

static func _text(t: String) -> String:
	var aus: String = ""
	for z in t:
		if z.unicode_at(0) >= 32 and not z in ["[", "]"]: aus += z
	return aus.strip_edges().left(MAX_TEXT)

func _zug(id: int) -> TrainEntity:
	for t in RailSys.trains:
		if (t as TrainEntity).id == id: return null if ColonySys.fremd((t as TrainEntity).colony_id) else t
	return null

func _linie(id: int, liste: String, i: int) -> bool:
	return RailSys.meine_linie(id) and i >= 0 and i < ((RailSys.lines[id] as Dictionary)[liste] as Array).size()

# ── Bauen ───────────────────────────────────────────────────────────────────

func _a_bauen(x: int, y: int, id: String) -> bool:
	var k: Dictionary = _kachel(x, y)
	var was: Array = BuildingData.aufloesen(id)               # "HOUSE@3" = gleich auf Stufe 3
	if k.is_empty() or was[0] == "": return false
	if fuer_gast and not was[0] in TechTreeSys.get_unlocked_buildings(): return false
	if was[1] > maxi(TechTreeSys.get_epoch(), BuildingData.start_stufe(was[0])) and not GameState.dev_all_buildings: return false
	var vorher: Variant = k.get("building")
	gc.call("_place_building", x, y, id)
	return k.get("building") != null and vorher == null

func _a_gruenden(_x: int, _y: int) -> bool: return false

## Ein Gast hat ein Minispiel beendet. Gespielt wird bei ihm, gerechnet nur hier. Ob er wirklich dort war, prüft Mehrspieler._hat_gearbeitet.
func _a_arbeit(x: int, y: int, w: String, koennen: int) -> bool:
	ergebnis = {}
	var k: Dictionary = _kachel(x, y)
	if not fuer_gast or k.is_empty() or not WorkGame.SPIELE.has(w): return false
	var g: float = clampf(koennen / 100.0, 0.0, 1.0); var e: Dictionary = {}
	var b: BuildingEntity = k.get("building")
	if b != null and b.is_under_construction:
		if w != "BUILD" or not WorkRewards.zu_tun(b): return false
		e = WorkRewards.bauen(b, g, WorkRewards.bau_menge(b))
	elif b != null:
		if not w in InteriorData.WAREN.get(b.aussehen, []) and str(InteriorData.AM_HAUS.get(b.aussehen, "")) != w: return false
		var m: Dictionary = WorkRewards.moeglich(b, w)
		if not (m["fehlt"] as Array).is_empty(): GameState.notify("Dafür fehlt %s" % " und ".join(m["fehlt"]), Color(0.8, 0.6, 0.2)); return false
		e = WorkRewards.abrechnen(b, w, g, float(m["menge"]))
	else:
		var knoten: Dictionary = {}
		if w == "WATER":
			if str(k.get("biome", "")) != "WATER": return false
		else:
			if not k.get("resource_node") is Dictionary: return false
			knoten = k["resource_node"]
			if str(knoten.get("type", "")) != w or not WorkRewards.VORBILD.has(w) or bool(knoten.get("depleted", false)): return false
		e = WorkRewards.abrechnen_draussen(w, g, WorkRewards.draussen(w, knoten), knoten)
	e["ware"] = w; ergebnis = e
	if b != null and ColonySys.fremd(b.colony_id) and float(e["menge"]) >= 0.5:
		Handel.geholfen(b.colony_id, wer, "+%d %s" % [roundi(float(e["menge"])), WorkRewards.name_von(w)], b.name)
	return true

func _a_streicheln(nummer: int) -> bool:
	var f: FerretEntity = (gc.get("netz") as Mehrspieler).frettchen_nummer(nummer)
	return f != null and bool(gc.call("streicheln", f))

func _a_weg(x: int, y: int, art: String, still: bool) -> bool:
	if _kachel(x, y).is_empty() or not BuildingData.PATH_TYPES.has(art) or _fremdes_gebiet(x, y, still): return false
	var vorher: Variant = _kachel(x, y).get("path")
	gc.call("_place_path", x, y, art, still); return _kachel(x, y).get("path") != vorher

func _a_gleis(x: int, y: int, art: String, still: bool) -> bool:
	if _kachel(x, y).is_empty() or not art in ["PLACE", "REMOVE"] or _fremdes_gebiet(x, y, still): return false
	var vorher: bool = RailSys.has_rail(x, y)
	gc.call("_place_rail", x, y, art, still); return RailSys.has_rail(x, y) != vorher

func _a_feld(x: int, y: int, art: String, still: bool) -> bool:
	if _kachel(x, y).is_empty() or not art in ["SET", "CLEAR"] or _fremdes_gebiet(x, y, still): return false
	var vorher: bool = FarmSys.has_field(x, y)
	gc.call("_place_field", x, y, art, still); return FarmSys.has_field(x, y) != vorher

func _a_gelaende(x: int, y: int, art: String) -> bool:
	if _kachel(x, y).is_empty() or not art in ["RAISE", "DYNAMITE"] or _fremdes_gebiet(x, y): return false
	return bool(gc.call("_place_terrain", x, y, art))

func _a_ruine(x: int, y: int) -> bool:
	var k: Dictionary = _kachel(x, y)
	if not bool(k.get("ruin", false)) or _fremdes_gebiet(x, y) or not ResourceSys.has("TOOLS", 5): return false
	ResourceSys.remove("TOOLS", 5); k["ruin"] = false
	ResourceSys.force_add("WOOD", float(randi_range(10, 30)))
	ResourceSys.force_add("STONE", float(randi_range(5, 20)))
	ResourceSys.add_science(20.0)
	GameState.notify("🏛️ Ruine erkundet: Baustoffe und altes Wissen (+20 🔬) gefunden!"); gc.call("_on_hud_update")
	return true

# ── Gebäude ─────────────────────────────────────────────────────────────────

func _a_verkaufen(x: int, y: int) -> bool:
	var b: BuildingEntity = _haus(x, y)
	if b == null: return false
	if b.btype == "TOWN_HALL": GameState.notify("Der Frettchenbaum kann nicht verkauft werden.", Color(0.8, 0.3, 0.1)); return false
	var r: WorldRenderer3D = gc.get("renderer")
	if b.is_rebuild:                                        # während des Ausbaus heißt der Knopf "Ausbau abbrechen"
		BuildingSys.ausbau_abbrechen(b); r.add_building(b)
		GameState.notify("Ausbau abgebrochen, das Material liegt wieder im Lager.")
		return true
	BuildingSys.sell(b, gc.get("world")); r.remove_building(x, y)
	if r.selected_building == b: r.selected_building = null; r.clear_selection(); GameState.building_deselected.emit()
	GameState.notify(b.name + " verkauft!")
	return true

func _a_ausbauen(x: int, y: int) -> bool:
	var b: BuildingEntity = _haus(x, y)
	if b == null: return false
	var grund: String = BuildingSys.ausbauen(b)
	if grund != "": GameState.notify(grund); return false
	(gc.get("renderer") as WorldRenderer3D).add_building(b)
	if b.btype == "TOWN_HALL": GameState.notify("🌳 Der Frettchenbaum soll wachsen! Alle bringen Material zum Platz.", Color(0.9, 0.66, 0.25))
	else: GameState.notify("Ausbau auf Stufe %d beginnt: %s" % [b.ziel_stufe, b.name])
	gc.call("_on_hud_update")
	return true

## Eine Stelle mehr (1) oder weniger (-1)
func _a_stellen(x: int, y: int, um: int) -> bool:
	var b: BuildingEntity = _haus(x, y)
	if b == null: return false
	b.set_worker_cap(b.get_effective_worker_cap() + signi(um))
	if um > 0: PopMgr.try_fill_building(b)
	return true

func _a_vorrang(x: int, y: int, n: int) -> bool:
	var b: BuildingEntity = _haus(x, y)
	if b == null: return false
	b.work_priority = clampi(n, 1, 5); return true

func _a_filter(x: int, y: int, ware: String) -> bool:
	var b: BuildingEntity = _haus(x, y)
	if b == null or b.btype != "STORAGE" or not (ware == "" or ware in BuildingData.STORAGE_FILTER_OPTIONS): return false
	b.storage_filter = ware; return true

# ── Forschung und Namen ─────────────────────────────────────────────────────

func _a_forschen(id: String) -> bool: return TechTreeSys.NODES.has(id) and TechTreeSys.unlock_node(id)

func _a_epoche(id: String) -> bool:
	var b: BuildingEntity = BuildingSys.hauptbaum()              # der Knopf in der Bauleiste: lässt den Baum wachsen (id: für ältere Aufrufe)
	return b != null and not b.is_under_construction and _a_ausbauen(b.tile_x, b.tile_y)

func _a_kolonie_name(id: int, n: String) -> bool:
	if not ColonySys.has_colony(id) or ColonySys.is_npc(id) or ColonySys.fremd(id) or _text(n) == "": return false
	ColonySys.rename(id, _text(n)); return true

func _a_bezirk_name(id: int, n: String) -> bool:
	if not DistrictSys.districts.has(id) or ColonySys.is_npc(DistrictSys.district_colony(id)) or ColonySys.fremd(DistrictSys.district_colony(id)) or _text(n) == "": return false
	DistrictSys.rename_district(id, _text(n)); return true

func _a_expedition(wieviele: int, tage: int) -> bool:
	return ExpeditionSys.send(clampi(wieviele, 1, 4), float(clampi(tage, ExpeditionSys.MIN_DAYS, ExpeditionSys.MAX_DAYS)))

func _a_annektieren(id: int) -> bool:
	var warum: String = NeighborSys.annex(id, gc)
	if warum != "": GameState.notify(warum, UITheme.C_ACCENT)
	return warum == ""

# ── Schenken und tauschen ───────────────────────────────────────────────────

func _handel(warum: String, gut: String) -> bool:
	if warum != "": GameState.notify(warum, Color(0.85, 0.55, 0.15))
	else: GameState.notify(gut, Color(0.45, 0.85, 0.5)); gc.call("_on_hud_update")
	return warum == ""

func _a_schenken(an: int, ware: String, menge: int) -> bool:
	return _handel(Handel.schenken(ColonySys.active_id, an, ware, menge), "🎁 Geschenk an %s ist angekommen." % ColonySys.get_name_of(an))

func _a_angebot(an: int, gib: String, gibt: int, will: String, wills: int) -> bool:
	return _handel(Handel.anbieten(ColonySys.active_id, an, gib, gibt, will, wills), "🤝 Dein Angebot liegt jetzt bei %s." % ColonySys.get_name_of(an))

func _a_angebot_ja(nr: int) -> bool:
	var a: Dictionary = Handel.angebote.get(nr, {})
	if a.is_empty() or not ColonySys.has_colony(a["an"]) or ColonySys.is_npc(a["an"]) or ColonySys.fremd(a["an"]): return false
	return _handel(Handel.annehmen(nr), "🤝 Getauscht! Du bekommst %s." % Handel.wort(a["gibt"], a["gib"]))

func _a_angebot_weg(nr: int) -> bool:
	var a: Dictionary = Handel.angebote.get(nr, {})
	if a.is_empty() or (ColonySys.fremd(a["an"]) and ColonySys.fremd(a["von"])): return false
	Handel.weg(nr, not ColonySys.fremd(a["von"])); gc.call("_on_hud_update"); return true

# ── Bahn ────────────────────────────────────────────────────────────────────

func _a_linie_neu() -> bool:
	if fuer_gast and RailSys.lines.size() >= MAX_LINIEN: return false
	RailSys.create_line(); return true

func _a_linie_weg(id: int) -> bool:
	if not RailSys.meine_linie(id): return false
	RailSys.delete_line(id); return true

func _a_linie_name(id: int, n: String) -> bool:
	if not RailSys.meine_linie(id) or _text(n) == "": return false
	(RailSys.lines[id] as Dictionary)["name"] = _text(n); return true

func _a_halt_dazu(id: int, bahnhof: int) -> bool:
	var st: BuildingEntity = RailSys.station_at_key(bahnhof)
	if not RailSys.meine_linie(id) or st == null: return false                       # auch der Bahnhof eines Freundes, dort wird nur abgeladen
	if fuer_gast and _linie(id, "stops", MAX_HALTE): return false
	RailSys.add_stop(id, bahnhof); return true

func _a_halt_weg(id: int, i: int) -> bool:
	if not _linie(id, "stops", i): return false
	RailSys.remove_stop(id, i); return true

## Frachten behalten ihre Haltestellen
func _a_halt_tauschen(id: int, a: int, b: int) -> bool:
	if not _linie(id, "stops", a) or not _linie(id, "stops", b): return false
	var halte: Array = (RailSys.lines[id] as Dictionary)["stops"]
	var t: Variant = halte[a]; halte[a] = halte[b]; halte[b] = t
	for f in ((RailSys.lines[id] as Dictionary)["shipments"] as Array):
		for feld in ["from", "to"]:
			if int(f[feld]) == a: f[feld] = b
			elif int(f[feld]) == b: f[feld] = a
	return true

func _a_fracht_dazu(id: int) -> bool:
	if not _linie(id, "stops", 1) or (fuer_gast and _linie(id, "shipments", MAX_HALTE)): return false
	var halte: Array = (RailSys.lines[id] as Dictionary)["stops"]; var von: int = 0
	while von < halte.size() - 1 and RailSys.halt_bei_freund(int(halte[von])): von += 1
	RailSys.add_shipment(id, "PLANKS", von, 0 if von > 0 else 1); return true

func _a_fracht_weg(id: int, i: int) -> bool:
	if not _linie(id, "shipments", i): return false
	RailSys.remove_shipment(id, i); return true

func _a_fracht_ware(id: int, i: int, ware: String) -> bool:
	if not _linie(id, "shipments", i) or not ware in BuildingData.STORAGE_FILTER_OPTIONS: return false
	((RailSys.lines[id] as Dictionary)["shipments"] as Array)[i]["res"] = ware; return true

func _a_fracht_halte(id: int, i: int, von: int, nach: int) -> bool:
	if not _linie(id, "shipments", i) or not _linie(id, "stops", von) or not _linie(id, "stops", nach): return false
	if RailSys.halt_bei_freund(int((RailSys.lines[id] as Dictionary)["stops"][von])): GameState.notify("Beim Freund lädt dein Zug nur ab. Was er dir gibt, schickt er mit seinem eigenen Zug oder tauscht es.", UITheme.C_ACCENT); return false
	var f: Dictionary = ((RailSys.lines[id] as Dictionary)["shipments"] as Array)[i]
	f["from"] = von; f["to"] = nach; return true

func _a_zug_kaufen(x: int, y: int, linie: int) -> bool:
	var b: BuildingEntity = _haus(x, y)
	if b == null or b.btype != "DEPOT" or b.is_under_construction: return false
	var warum: String = RailSys.buy_train(b, linie if RailSys.meine_linie(linie) else -1)
	if warum != "": GameState.notify(warum, UITheme.C_ACCENT)
	return warum == ""

func _a_zug_linie(zug: int, linie: int) -> bool:
	var t: TrainEntity = _zug(zug)
	if t == null or (linie >= 0 and not RailSys.meine_linie(linie)): return false
	RailSys.assign_train(t, maxi(-1, linie)); return true

func _a_zug_weg(zug: int) -> bool:
	var t: TrainEntity = _zug(zug)
	if t == null or t.line_id >= 0 or t == RailSys.riding: return false
	RailSys.remove_train(t); return true
