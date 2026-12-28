class_name FeatureGate
extends RefCounted
## Welche Fenster-Knöpfe schon einen Sinn haben (v16.21). Eine neue Welt startet dadurch mit wenigen
## Knöpfen statt mit zehn; der Rest erscheint, sobald man ihn braucht. Genutzt von HUD und TouchOverlay.
## Während der Rundgänge "Systeme" und "Kolonien & Schiene" ist alles sichtbar (dort wird darauf gezeigt).

static func is_open(panel: String) -> bool:
	if GameState.dev_all_buildings or GameState.tutorial_shows_all: return true
	var epoch: int = TechTreeSys.get_epoch()
	match panel:
		"ExpeditionPanel": return epoch >= 2
		"DistrictPanel":   return epoch >= 2 or DistrictSys.districts.keys().filter(func(d): return not ColonySys.fremd(DistrictSys.district_colony(int(d)))).size() > 1 + NeighborSys.neighbors.size()
		"ColonyPanel":     return epoch >= 2 or ColonySys.player_count() > 1 or not Handel.freunde().is_empty()
		"WorldMapPanel":   return epoch >= 2 or ExploreSys.enabled
		"LinePanel":       return epoch >= 4 or not RailSys.meine_linien().is_empty()
		"NeighborPanel":   return _any_neighbor_known()
		"GraveyardPanel":  return not PopMgr.dead_ferrets.is_empty()
	return true

static func _any_neighbor_known() -> bool:
	for cid in NeighborSys.cids():
		if NeighborSys.is_discovered(int(cid)): return true
	return false
