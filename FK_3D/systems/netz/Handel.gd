class_name Handel
extends RefCounted
## Miteinander zwischen den Kolonien der Spieler (Mehrspieler, Stufe 5): schenken, tauschen, helfen.
## Rechnen tut nur der Gastgeber, aufgerufen von Auftraege (_a_schenken, _a_angebot ...). Gäste bekommen die Liste als Block "handel".
## Ein Angebot nimmt noch nichts aus dem Lager. Erst beim Annehmen wird geprüft, ob beide genug haben und Platz ist.

const HOECHSTENS: int = 6                        # offene Angebote je Kolonie
const MENGEN: Array = [5, 10, 20, 50, 100, 200]

static var angebote: Dictionary = {}             # Nummer -> {"von", "an", "gib", "gibt", "will", "wills"}: von gibt "gibt" x gib und möchte "wills" x will
static var naechste: int = 1

static func init() -> void: angebote = {}; naechste = 1

## Kolonien der anderen Spieler
static func freunde() -> Array: return ColonySys.ids().filter(func(id): return not ColonySys.is_npc(int(id)) and ColonySys.fremd(int(id)))

static func ware_ok(w: String) -> bool: return w in BuildingData.STORAGE_FILTER_OPTIONS
static func wort(menge: int, w: String) -> String: return "%d %s %s" % [menge, BuildingData.RESOURCE_ICONS.get(w, ""), BuildingData.res_name(w)]
static func bestand(kolonie: int, w: String) -> int: return int(WorkRewards._bestand(kolonie, w))

static func platz(kolonie: int) -> int:
	var i: Dictionary = ResourceSys.pool_info(kolonie)
	return maxi(0, floori(float(i["capacity"]) - float(i["stored"])))

static func _bewegen(von: int, an: int, w: String, menge: int) -> void:
	var vorher: int = ResourceSys.current_colony
	ResourceSys.use_colony(von); ResourceSys.remove(w, float(menge))
	ResourceSys.use_colony(an); ResourceSys.force_add(w, float(menge))
	ResourceSys.use_colony(vorher)

## Meldung an alle, die diese Kolonie führen, egal wer gerade etwas ausführt
static func melden(kolonie: int, text: String, farbe: Color = Color(0.45, 0.85, 0.5)) -> void:
	var t: int = ColonySys.team_von(kolonie)
	if t == 0: GameState.notification_requested.emit(text, farbe)
	if GameState.an_team.is_valid(): GameState.an_team.call(t, text, farbe)

static func _partner(von: int, an: int) -> bool:
	return ColonySys.has_colony(von) and ColonySys.has_colony(an) and not ColonySys.is_npc(von) and not ColonySys.is_npc(an) and ColonySys.team_von(von) != ColonySys.team_von(an)

## "" = geklappt, sonst der Grund
static func schenken(von: int, an: int, w: String, menge: int) -> String:
	if not _partner(von, an) or not ware_ok(w) or menge < 1 or menge > MENGEN[-1]: return "Das geht nicht."
	if bestand(von, w) < menge: return "So viel %s hast du nicht." % BuildingData.res_name(w)
	if platz(an) < menge: return "Im Lager von %s ist nur noch Platz für %d." % [ColonySys.get_name_of(an), platz(an)]
	_bewegen(von, an, w, menge)
	melden(an, "🎁 %s schenkt dir %s!" % [ColonySys.get_name_of(von), wort(menge, w)])
	return ""

static func anbieten(von: int, an: int, gib: String, gibt: int, will: String, wills: int) -> String:
	if not _partner(von, an) or not ware_ok(gib) or not ware_ok(will) or gib == will or mini(gibt, wills) < 1 or maxi(gibt, wills) > MENGEN[-1]: return "Bitte zwei verschiedene Waren wählen."
	if bestand(von, gib) < gibt: return "So viel %s hast du nicht." % BuildingData.res_name(gib)
	if angebote.values().filter(func(a): return a["von"] == von).size() >= HOECHSTENS: return "Du hast schon %d offene Angebote." % HOECHSTENS
	angebote[naechste] = {"von": von, "an": an, "gib": gib, "gibt": gibt, "will": will, "wills": wills}; naechste += 1
	melden(an, "🤝 %s bietet %s und möchte dafür %s." % [ColonySys.get_name_of(von), wort(gibt, gib), wort(wills, will)], UITheme.C_ACCENT_HI)
	return ""

## Warum das Angebot gerade nicht angenommen werden kann, "" = es geht
static func hindernis(nr: int) -> String:
	var a: Dictionary = angebote.get(nr, {})
	if a.is_empty() or not _partner(a["von"], a["an"]): return "Das Angebot gibt es nicht mehr."
	if bestand(a["an"], a["will"]) < a["wills"]: return "Dafür fehlt dir %s." % BuildingData.res_name(a["will"])
	if bestand(a["von"], a["gib"]) < a["gibt"]: return "%s hat gerade nicht genug %s." % [ColonySys.get_name_of(a["von"]), BuildingData.res_name(a["gib"])]
	if platz(a["an"]) + int(a["wills"]) < a["gibt"]: return "Dein Lager ist zu voll."
	if platz(a["von"]) + int(a["gibt"]) < a["wills"]: return "Das Lager von %s ist zu voll." % ColonySys.get_name_of(a["von"])
	return ""

static func annehmen(nr: int) -> String:
	var warum: String = hindernis(nr)
	if warum != "": return warum
	var a: Dictionary = angebote[nr]; angebote.erase(nr)
	_bewegen(a["von"], a["an"], a["gib"], a["gibt"]); _bewegen(a["an"], a["von"], a["will"], a["wills"])
	melden(a["von"], "🤝 %s hat getauscht: Du bekommst %s." % [ColonySys.get_name_of(a["an"]), wort(a["wills"], a["will"])])
	return ""

## Zurückziehen oder ablehnen
static func weg(nr: int, von_mir: bool) -> void:
	var a: Dictionary = angebote.get(nr, {}); angebote.erase(nr)
	if not a.is_empty() and not von_mir: melden(a["von"], "%s möchte gerade nicht tauschen: %s gegen %s." % [ColonySys.get_name_of(a["an"]), wort(a["gibt"], a["gib"]), wort(a["wills"], a["will"])], Color(0.85, 0.55, 0.15))

## Jemand hat in der Kolonie eines Freundes mitgearbeitet
static func geholfen(kolonie: int, wer: String, was: String, wo: String) -> void:
	melden(kolonie, "🐾 %s hat dir geholfen (%s): %s" % [wer, wo, was])

# ── Speichern und übertragen ────────────────────────────────────────────────

static func serialize() -> Dictionary: return {"angebote": angebote.duplicate(true), "naechste": naechste}

static func deserialize(d: Variant) -> void:
	init()
	if not d is Dictionary or not d.get("angebote") is Dictionary: return
	for k in d["angebote"]:
		var a: Variant = d["angebote"][k]
		if not a is Dictionary or angebote.size() >= 200: continue
		var neu: Dictionary = {}
		for f in ["von", "an", "gibt", "wills"]:
			if a.get(f) is int or a.get(f) is float: neu[f] = int(a[f])
		for f in ["gib", "will"]:
			if a.get(f) is String and ware_ok(a[f]): neu[f] = a[f]
		if neu.size() == 6 and int(str(k)) > 0 and neu["gibt"] > 0 and neu["wills"] > 0: angebote[int(str(k))] = neu; naechste = maxi(naechste, int(str(k)) + 1)
	if d.get("naechste") is int or d.get("naechste") is float: naechste = maxi(naechste, int(d["naechste"]))
