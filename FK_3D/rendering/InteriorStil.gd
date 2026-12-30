class_name InteriorStil
## Innenräume je Ausbaustufe (v16.46): Wände, Boden, Dach und Balken wechseln den Stil (Rundholz, Fachwerk, Naturstein, Backstein, Marmor),
## dazu Schmuck unter der Decke, Schaustücke und Erinnerungen. Möbel und Arbeitsplatz bleiben, wo sie sind.
## Tauschbar sind nur Materialien mit Rolle im Namen (Hw_M_Wand ..., tools/gen_innen.py rolle()).

const KIT: String = "res://assets/innen/stil.glb"
## Stufe -> Rolle -> Material aus stufen/materialien.glb. Auf Stufe 2 und auf der ersten Stufe späterer Gebäude sieht der Raum aus wie entworfen.
const STOFF: Dictionary = {
	1: {"w": "M_Rund", "s": "M_Balken", "d": "M_Stroh", "b": "M_Balken", "f": "M_Erde", "r": "M_Balken"},
	3: {"w": "M_Mauer", "s": "M_Quader", "d": "M_Holz", "b": "M_Balken", "f": "M_Platte", "r": "M_Quader"},
	4: {"w": "M_Back", "s": "M_Quader", "d": "M_Blech", "b": "M_Eisen", "f": "M_FelsDunkel", "r": "M_Eisen"},
	5: {"w": "M_Marmor", "s": "M_Kupfer", "d": "M_Quader", "b": "M_Messing", "f": "M_Holz", "r": "M_Gold"},
}
const LAMPE: Dictionary = {1: Color(1.0, 0.70, 0.42), 2: Color(1.0, 0.82, 0.56), 3: Color(1.0, 0.80, 0.54), 4: Color(1.0, 0.86, 0.66), 5: Color(1.0, 0.92, 0.76)}

## Stollen haben keine glatten Wände. So groß ist der freie Raum darin (gen_innen.py stollen(), ohne die Felsbrocken).
const FELS: Dictionary = {"IRON_MINE": Vector3(10.3, 3.9, 8.2), "COAL_MINE": Vector3(11.1, 4.1, 8.6)}

static func anwenden(r: InteriorRoom, modell: Node3D, b: BuildingEntity) -> void:
	if b == null or not BuildingData.hat_stufen(b.id): stoffe(modell, 0); return
	var s: int = clampi(b.level, 1, 5)
	stoffe(modell, 0 if s == BuildingData.start_stufe(b.id) and s > 1 else s)
	if FELS.has(b.aussehen): r.anker["Huelle"] = Transform3D(Basis().scaled(FELS[b.aussehen]), Vector3(0.0, 3.4, -(float(FELS[b.aussehen].z) + 1.4) * 0.5))
	if not r.anker.has("Huelle"): return
	if FELS.has(b.aussehen):                                             # unter Tage hängt nichts an den Wänden, nur die Andenken stehen da
		nachstellen(r, b); return
	var kit: Node = (load(KIT) as PackedScene).instantiate()
	_rand(r, kit, s); _wandbild(r, kit, b, s); _prunk(r, kit, s); _andenken(r, kit, b)
	kit.free()
	for l in r._lampen:
		if not bool(l[2]) and (l[0] as Light3D).light_color.b < 0.7: (l[0] as Light3D).light_color = LAMPE[s]

static func stoffe(modell: Node3D, s: int) -> void:
	for mi in modell.find_children("*", "MeshInstance3D", true, false):
		var n: Mesh = (mi as MeshInstance3D).mesh
		for i in n.get_surface_count():
			var alt: Material = n.surface_get_material(i)
			if alt == null or not alt.resource_name.begins_with("H"): continue
			var rolle: String = alt.resource_name[1]
			if not STOFF.has(s): continue
			(mi as MeshInstance3D).set_surface_override_material(i, StufenModelle.material(str(STOFF[s][rolle])))

static func _teil(r: InteriorRoom, kit: Node, name_: String) -> Node3D:
	var n: Node3D = kit.get_node(name_).duplicate() as Node3D; n.transform = Transform3D(); r.add_child(n)
	var rad: Node3D = n.find_child("Rad", true, false) as Node3D
	if rad != null: r.raeder.append(rad)
	return n

## Maße des Raums: Breite, Wandhöhe, Tiefe und Mitte. Der Ursprung ist die Türschwelle.
static func masse(r: InteriorRoom) -> Array:
	var h: Transform3D = r.anker["Huelle"]; var g: Vector3 = h.basis.get_scale()
	return [g.x, h.origin.y, g.z, Vector3(h.origin.x, 0.0, h.origin.z)]

## Girlande, Rohre oder Goldleiste einmal rundherum unter der Decke
static func _rand(r: InteriorRoom, kit: Node, s: int) -> void:
	var m: Array = masse(r); var mitte: Vector3 = m[3]; var hoch: float = float(m[1]) - 0.10
	for w in [[0.0, m[0], -float(m[2]) * 0.5], [PI * 0.5, m[2], -float(m[0]) * 0.5], [-PI * 0.5, m[2], -float(m[0]) * 0.5]]:
		var n: int = maxi(1, floori((float(w[1]) - 0.5) / 1.0)); var dreh := Basis(Vector3.UP, float(w[0]))
		for i in n:
			var t: Node3D = _teil(r, kit, "Rand_%d" % s)
			t.transform = Transform3D(dreh, mitte + dreh * Vector3(i - (n - 1) * 0.5, 0.0, float(w[2]) + 0.14) + Vector3.UP * hoch)

## Neben der Tür hängt gerahmt, womit alles anfing: die erste Axt aus Holz und Stein.
static func _wandbild(r: InteriorRoom, kit: Node, b: BuildingEntity, s: int) -> void:
	if s <= BuildingData.start_stufe(b.id): return
	var m: Array = masse(r); var ort: Vector3 = (m[3] as Vector3) + Vector3(1.42, 1.62, float(m[2]) * 0.5 - 0.10)
	var t: Node3D = _teil(r, kit, "Bild_%d" % maxi(2, s)); t.transform = Transform3D(Basis(Vector3.UP, PI), ort)
	var stueck: Array = ERINNERUNG.get(b.id, [])
	if stueck.is_empty(): return
	var req: Node = (load(str(stueck[0])) as PackedScene).instantiate()
	var n: Node3D = req.get_node(str(stueck[1])).duplicate() as Node3D; t.add_child(n); req.free()
	n.transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.0, float(stueck[3]))).scaled(Vector3.ONE * float(stueck[2])), Vector3(0.0, float(stueck[4]), 0.075))

const STUFEN_KIT: String = "res://assets/innen/requisiten_stufen.glb"
const ERNTE_KIT: String = "res://assets/innen/requisiten_ernte.glb"
const METALL_KIT: String = "res://assets/innen/requisiten_metall.glb"
const EISEN_KIT: String = "res://assets/innen/requisiten_eisen.glb"
const FEST_KIT: String = "res://assets/innen/requisiten_fest.glb"
const ALT_KIT: String = "res://assets/innen/requisiten_abschluss.glb"
## Gebäude -> [Datei, Teil, Größe, Drehung, Höhe]
const ERINNERUNG: Dictionary = {
	"LUMBERJACK": [STUFEN_KIT, "Holzaxt", 0.9, 0.7, -0.02],
	"QUARRY": ["res://assets/innen/requisiten.glb", "Keil", 1.6, 0.4, -0.10],
	"SAWMILL": [STUFEN_KIT, "Handsaege", 0.8, 0.5, 0.0],
	"WORKSHOP": [STUFEN_KIT, "Steinhammer", 0.9, 0.7, -0.02],
	"FORESTER": ["res://assets/innen/requisiten_abschluss.glb", "Ahornsamen", 1.6, 0.4, 0.0],
	"CONSTRUCTION_YARD_1": [STUFEN_KIT, "Altplan", 0.85, 0.06, 0.0],
	"BERRY_GATHERER": ["res://assets/innen/requisiten.glb", "Zweig", 0.30, 0.2, 0.0],
	"COOKHOUSE": ["res://assets/innen/requisiten.glb", "Loeffel", 0.75, 0.6, -0.12],
	"FARMHOUSE": [ERNTE_KIT, "Garbe", 0.95, 0.25, -0.14],
	"HUNTER_HUT": ["res://assets/innen/requisiten_dorf.glb", "Pfeil", 0.8, 0.5, 0.0],
	"WATER_TOWER": ["res://assets/innen/requisiten.glb", "Eimer", 0.8, 0.1, 0.0],
	"FOOD_STORE": ["res://assets/innen/requisiten.glb", "Laib", 0.75, 0.1, -0.03],
	"HOUSE": [FEST_KIT, "Strumpf", 0.95, 0.15, 0.10],
	"STORAGE": [FEST_KIT, "Packkiste", 0.85, 0.0, -0.05],
	"TAVERN": ["res://assets/innen/requisiten.glb", "Schale", 1.1, 0.1, -0.03],
	"BATHHOUSE": [ERNTE_KIT, "Blechente", 0.7, 0.0, -0.09],
	"THEATER": [ALT_KIT, "Tanzpuppe_0", 0.45, 0.1, -0.10],
	"NURSERY": [ALT_KIT, "Socke", 0.9, 0.2, 0.0],
	"RESEARCH_HUT": ["res://assets/innen/requisiten.glb", "Kolben", 1.0, 0.1, -0.08],
	"IRON_MINE": ["res://assets/innen/requisiten.glb", "Hacke", 0.7, 0.5, 0.0],
	"COAL_MINE": [EISEN_KIT, "Kohlebrocken", 1.5, 0.2, 0.0],
	"SMELTER": [EISEN_KIT, "Tiegel", 0.6, 0.1, 0.0],
	"BLAST_FURNACE": [METALL_KIT, "Schmiedehammer_klein", 1.1, 0.6, -0.05],
	"DYNAMITE_WORKSHOP": [EISEN_KIT, "Pulverloeffel", 0.8, 0.4, 0.0],
	"GARDEN": ["res://assets/innen/requisiten_dorf.glb", "Giesskanne", 0.7, 0.1, -0.06],
}

## Schaustück der Stufe an einem freien Platz an der Wand, ohne etwas zu verstellen
static func _prunk(r: InteriorRoom, kit: Node, s: int) -> void:
	var p: Transform3D = freier_platz(r, Vector2(1.1, 0.9))
	if p.origin == Vector3.INF: return
	_hinstellen(r, _teil(r, kit, "Prunk_%d" % s), p, Vector3(1.0, 1.1, 0.75))
	if s == 1:
		var l := OmniLight3D.new(); l.position = p.origin + Vector3(0, 0.45, 0); l.light_color = Color(1.0, 0.6, 0.28); l.omni_range = 3.0; l.light_cull_mask = InteriorRoom.EBENE
		r.add_child(l); r._lampen.append([l, 0.9, true])

## Meisterstücke der Stufe 5 (BuildingEntity.andenken) stehen auf einem Marmorsockel.
static func _andenken(r: InteriorRoom, kit: Node, b: BuildingEntity) -> void:
	for ware in b.andenken:
		if not ANDENKEN.has(ware): continue
		if r.has_meta("andenken_" + str(ware)):
			(r.get_meta("andenken_" + str(ware)) as Label3D).text = "×%d" % int(b.andenken[ware]); continue
		var p: Transform3D = freier_platz(r, Vector2(0.6, 0.6))
		if p.origin == Vector3.INF: return
		var t: Node3D = _teil(r, kit, "Andenken"); _hinstellen(r, t, p, Vector3(0.45, 1.0, 0.45))
		var req: Node = (load(str(ANDENKEN[ware][0])) as PackedScene).instantiate()
		var n: Node3D = req.get_node(str(ANDENKEN[ware][1])).duplicate() as Node3D; t.add_child(n); req.free()
		n.transform = Transform3D(Basis().scaled(Vector3.ONE * float(ANDENKEN[ware][2])), Vector3(0.0, 0.48 + float(ANDENKEN[ware][3]), 0.0))
		var l := Label3D.new(); l.text = "×%d" % int(b.andenken[ware]); l.font = UITheme.font_icon(); l.font_size = 40; l.pixel_size = 0.0016; l.modulate = Color("5a3a1c"); l.outline_size = 0
		l.position = Vector3(0.0, 0.25, 0.178); t.add_child(l); r.set_meta("andenken_" + str(ware), l); r._ebene_setzen(t)
## Nach der Arbeit: Ein neues Meisterstück steht sofort auf seinem Sockel
static func nachstellen(r: InteriorRoom, b: BuildingEntity) -> void:
	if b.andenken.is_empty() or not r.anker.has("Huelle"): return
	var kit: Node = (load(KIT) as PackedScene).instantiate(); _andenken(r, kit, b); kit.free()

## Ware -> [Datei, Teil, Größe, Höhe über dem Sockel, Name]
const ANDENKEN: Dictionary = {
	"WOOD": [STUFEN_KIT, "Holzfigur", 1.0, 0.0, "Holzfrettchen"],
	"STONE": [STUFEN_KIT, "Statuette", 1.0, 0.0, "Marmorfrettchen"],
	"PLANKS": [STUFEN_KIT, "Laubsaegebild", 1.0, 0.0, "Laubsägebild"],
	"TOOLS": [STUFEN_KIT, "Goldhammer", 0.85, 0.22, "Goldener Hammer"],
	"PLAN": [STUFEN_KIT, "Turmmodell", 0.72, 0.0, "Turmmodell mit Wetterfrettchen"],
	"SEED": [STUFEN_KIT, "Goldbaum", 0.95, 0.0, "Kleiner Sonnenbaum"],
	"BERRIES": [ERNTE_KIT, "Goldbeere", 1.0, 0.13, "Goldene Beere"],
	"BREAD": [ERNTE_KIT, "Festtorte", 0.95, 0.0, "Festtagstorte"],
	"WHEAT": [ERNTE_KIT, "Strohfrettchen", 0.85, 0.0, "Strohfrettchen"],
	"MEAT": [ERNTE_KIT, "Goldscheibe", 0.95, 0.0, "Goldene Scheibe"],
	"PUMP": [ERNTE_KIT, "Riesenradmodell", 0.85, 0.0, "Kleines Wasserriesenrad"],
	"PACK": [FEST_KIT, "Goldkiste", 0.95, 0.0, "Goldene Kiste"],
	"DANCE": [FEST_KIT, "Discotisch", 0.95, 0.0, "Kleine Discokugel"],
	"BATH": [FEST_KIT, "Goldente", 0.95, 0.0, "Goldene Badeente"],
	"HIDE": [FEST_KIT, "Goldsocke", 0.95, 0.0, "Goldene Socke"],
	"SPOT": [FEST_KIT, "Schattenmaske", 0.95, 0.0, "Schattenbild"],
	"CRADLE": [FEST_KIT, "Goldschaf", 0.95, 0.0, "Goldenes Schäfchen"],
	"SCIENCE": [FEST_KIT, "Kreiselmodell", 0.95, 0.0, "Modell der Funkenmaschine"],
	"STARS": [FEST_KIT, "Kometglas", 0.95, 0.0, "Kleiner Komet"],
	"IRON": [METALL_KIT, "Leuchtdruse", 0.95, 0.0, "Leuchtende Kristalldruse"],
	"COAL": [METALL_KIT, "Grubendiamant", 0.95, 0.0, "Grubendiamant"],
	"IRON_BARS": [METALL_KIT, "Glockenstuhl", 0.9, 0.0, "Goldene Glocke"],
	"STEEL": [METALL_KIT, "Drahtfrettchen", 0.95, 0.0, "Drahtfrettchen"],
	"DYNAMITE": [METALL_KIT, "Goldrakete", 0.9, 0.0, "Goldene Rakete"],
	"BEETE": [ERNTE_KIT, "Heckenfrettchen", 0.95, 0.0, "Heckenfrettchen"],
}

static func _hinstellen(r: InteriorRoom, n: Node3D, p: Transform3D, groesse: Vector3) -> void:
	n.transform = p
	var k: StaticBody3D = r.get_node("Kollision") as StaticBody3D
	var form := BoxShape3D.new(); form.size = groesse; var cs := CollisionShape3D.new(); cs.shape = form
	cs.transform = Transform3D(p.basis, p.origin + Vector3(0, groesse.y * 0.5, 0)); k.add_child(cs)

## Freier Fleck an einer Wand: weg von Möbeln, Arbeitsplätzen, Arbeitern und dem Weg von der Tür. INF = keiner da
static func freier_platz(r: InteriorRoom, g: Vector2) -> Transform3D:
	var m: Array = masse(r); var mitte: Vector3 = m[3]; var kisten: Array = []
	for cs in r.get_node("Kollision").get_children():
		var c: CollisionShape3D = cs as CollisionShape3D; var h: Vector3 = (c.shape as BoxShape3D).size * 0.5
		if c.position.y + h.y < 0.06 or c.position.y - h.y > 1.3: continue           # Boden, Balken
		var q: Vector3 = c.basis.x.abs() * h.x + c.basis.z.abs() * h.z
		kisten.append(Rect2(c.position.x - q.x, c.position.z - q.z, q.x * 2.0, q.z * 2.0))
	var best: Transform3D = Transform3D(Basis(), Vector3.INF); var best_w: float = -1.0
	for w in [[0.0, m[0], m[2]], [PI * 0.5, m[2], m[0]], [-PI * 0.5, m[2], m[0]], [PI, m[0], m[2]]]:
		var b := Basis(Vector3.UP, float(w[0])); var halb: float = float(w[1]) * 0.5 - g.x * 0.5 - 0.22
		var x: float = -halb
		while x <= halb:
			var ort: Vector3 = mitte + b * Vector3(x, 0.0, -float(w[2]) * 0.5 + g.y * 0.5 + 0.12); x += 0.2
			var e: Vector3 = (b * Vector3(g.x, 0, g.y)).abs() * 0.5
			var f := Rect2(ort.x - e.x, ort.z - e.z, e.x * 2.0, e.z * 2.0); var frei: bool = true; var weit: float = 1.4
			for k in kisten:
				if (k as Rect2).intersects(f.grow(-0.02)) and not _ist_wand(k, m): frei = false; break
			if not frei or Vector2(ort.x, ort.z).length() < 1.9: continue                # vor der Tür bleibt frei
			for a in r.anker:
				var n: String = str(a)
				if n.begins_with("Arbeit_") or n.begins_with("Kamera_") or n.begins_with("Platz_"):
					weit = minf(weit, Vector2((r.anker[a] as Transform3D).origin.x - ort.x, (r.anker[a] as Transform3D).origin.z - ort.z).length())
			if weit < 1.0: continue
			if weit > best_w + 0.01: best_w = weit; best = Transform3D(b, ort)
	return best

## Wände reichen über den Raum hinaus oder stehen außerhalb: gegen die lehnt man sich an
static func _ist_wand(k: Rect2, m: Array) -> bool:
	var innen := Rect2((m[3] as Vector3).x - float(m[0]) * 0.5, (m[3] as Vector3).z - float(m[2]) * 0.5, m[0], m[2]).grow(-0.06)
	return not innen.intersects(k)
