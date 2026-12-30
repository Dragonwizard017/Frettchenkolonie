class_name WorkGame
extends Node3D
## Grundlage aller 3D-Minispiele am Arbeitsplatz (v16.26). Der Knoten steht im Anker Arbeit_<WARE> des Raums.
## Regeln stecken in schritt(), Eingaben kommen nur über spielen(). So läuft jedes Spiel auch ohne Bild im Test (tools/Arbeit.gd).

signal klang(name: String, hoehe: float)

const REQUISITEN: Array = ["res://assets/innen/requisiten.glb", "res://assets/innen/requisiten_dorf.glb", "res://assets/innen/requisiten_eisen.glb", "res://assets/innen/requisiten_abschluss.glb", "res://assets/innen/requisiten_stufen.glb", "res://assets/innen/requisiten_ernte.glb", "res://assets/innen/requisiten_metall.glb", "res://assets/innen/requisiten_fest.glb"]
const SPIELE: Dictionary = {
	"PLANKS": "res://game/work/SawGame.gd",
	"STEW": "res://game/work/StewGame.gd",
	"BREAD": "res://game/work/BreadGame.gd",
	"COOKED_MEAT": "res://game/work/RoastGame.gd",
	"FOOD": "res://game/work/BowlsGame.gd",
	"IRON": "res://game/work/OreGame.gd",
	"WOOD": "res://game/work/SplitGame.gd",
	"STONE": "res://game/work/WedgeGame.gd",
	"BERRIES": "res://game/work/BerryGame.gd",
	"WATER": "res://game/work/WellGame.gd",
	"TOOLS": "res://game/work/ForgeGame.gd",
	"SCIENCE": "res://game/work/LabGame.gd",
	"BUILD": "res://game/work/BeamGame.gd",
	"WHEAT": "res://game/work/WinnowGame.gd",
	"MEAT": "res://game/work/BowGame.gd",
	"PUMP": "res://game/work/PumpGame.gd",
	"PACK": "res://game/work/PackGame.gd",
	"DANCE": "res://game/work/DanceGame.gd",
	"BATH": "res://game/work/BathGame.gd",
	"STAMP": "res://game/work/StampGame.gd",
	"BEETE": "res://game/work/PlantGame.gd",
	"SCOUT": "res://game/work/ScoutGame.gd",
	"COAL": "res://game/work/CoalGame.gd",
	"IRON_BARS": "res://game/work/CastGame.gd",
	"STEEL": "res://game/work/BlastGame.gd",
	"MACHINES": "res://game/work/GearGame.gd",
	"DYNAMITE": "res://game/work/PowderGame.gd",
	"HIDE": "res://game/work/HideGame.gd",
	"SEED": "res://game/work/SeedGame.gd",
	"CRADLE": "res://game/work/CradleGame.gd",
	"SPOT": "res://game/work/SpotGame.gd",
	"STARS": "res://game/work/StarsGame.gd",
	"PLAN": "res://game/work/PlanGame.gd",
	"SHUNT": "res://game/work/ShuntGame.gd",
	"RINGS": "res://game/work/RingsGame.gd",
	"CANDLE": "res://game/work/CandleGame.gd",
	"POLISH": "res://game/work/PolishGame.gd",
	"SLUICE": "res://game/work/SluiceGame.gd",
}
## Spätere Fassungen je Ausbaustufe (v16.46): Ware -> Stufe -> Datei. Fehlt eine Stufe, gilt die nächstkleinere, sonst das Grundspiel.
const FASSUNGEN: Dictionary = {
	"WOOD": {2: "res://game/work/stufen/SplitKreis.gd", 3: "res://game/work/stufen/SplitAst.gd", 4: "res://game/work/stufen/SplitDampf.gd", 5: "res://game/work/stufen/SplitRiese.gd"},
	"STONE": {2: "res://game/work/stufen/SteinKlang.gd", 3: "res://game/work/stufen/SteinKristall.gd", 4: "res://game/work/stufen/SteinDampf.gd", 5: "res://game/work/stufen/SteinStatue.gd"},
	"PLANKS": {3: "res://game/work/stufen/SaegeNagel.gd", 4: "res://game/work/stufen/SaegeDoppel.gd", 5: "res://game/work/stufen/SaegeLaub.gd"},
	"TOOLS": {2: "res://game/work/stufen/SchmiedeWechsel.gd", 3: "res://game/work/stufen/SchmiedeForm.gd", 4: "res://game/work/stufen/SchmiedeDampf.gd", 5: "res://game/work/stufen/SchmiedeGold.gd"},
	"BUILD": {2: "res://game/work/stufen/BauNageln.gd", 4: "res://game/work/stufen/BauWind.gd"},
	"PLAN": {3: "res://game/work/stufen/PlanRost.gd", 5: "res://game/work/stufen/PlanTurm.gd"},
	"SEED": {3: "res://game/work/stufen/SamenTropfen.gd", 5: "res://game/work/stufen/SamenGeblaese.gd"},
	"WATER": {2: "res://game/work/stufen/WasserDoppel.gd", 3: "res://game/work/stufen/WasserFund.gd", 4: "res://game/work/stufen/WasserKette.gd", 5: "res://game/work/stufen/WasserKugel.gd"},
	"PUMP": {4: "res://game/work/stufen/PumpeLeck.gd", 5: "res://game/work/stufen/PumpeRad.gd"},
	"SLUICE": {3: "res://game/work/stufen/SchleuseBoot.gd", 5: "res://game/work/stufen/SchleuseRegatta.gd"},
	"BERRIES": {2: "res://game/work/stufen/BeerenWeiche.gd", 3: "res://game/work/stufen/BeerenSpritze.gd", 4: "res://game/work/stufen/BeerenSauger.gd", 5: "res://game/work/stufen/BeerenSortierer.gd"},
	"STEW": {3: "res://game/work/stufen/EintopfWuerze.gd"},
	"FOOD": {3: "res://game/work/stufen/SchalenMerken.gd", 4: "res://game/work/stufen/SchalenBahn.gd"},
	"BREAD": {5: "res://game/work/stufen/BrotTorte.gd"},
	"COOKED_MEAT": {4: "res://game/work/stufen/BratenLasur.gd"},
	"WHEAT": {3: "res://game/work/stufen/WeizenMuehle.gd", 4: "res://game/work/stufen/WeizenDresch.gd", 5: "res://game/work/stufen/WeizenStroh.gd"},
	"MEAT": {4: "res://game/work/stufen/JagdEnten.gd", 5: "res://game/work/stufen/JagdGold.gd"},
	"STAMP": {3: "res://game/work/stufen/RatZwei.gd", 4: "res://game/work/stufen/RatDampf.gd", 5: "res://game/work/stufen/RatFoto.gd"},
	"PACK": {3: "res://game/work/stufen/LagerBand.gd", 5: "res://game/work/stufen/LagerKran.gd"},
	"DANCE": {4: "res://game/work/stufen/TanzKlatsch.gd", 5: "res://game/work/stufen/TanzDisco.gd"},
	"BATH": {4: "res://game/work/stufen/BadSchaum.gd", 5: "res://game/work/stufen/BadRutsche.gd"},
	"HIDE": {3: "res://game/work/stufen/SockenZwei.gd", 5: "res://game/work/stufen/SockenLampe.gd"},
	"SPOT": {5: "res://game/work/stufen/BuehneSchatten.gd"},
	"CRADLE": {5: "res://game/work/stufen/WiegeZwillinge.gd"},
	"SCIENCE": {2: "res://game/work/stufen/WissenFarben.gd", 3: "res://game/work/stufen/WissenErhitzen.gd", 4: "res://game/work/stufen/WissenKarussell.gd", 5: "res://game/work/stufen/WissenKreisel.gd"},
	"STARS": {5: "res://game/work/stufen/SterneKomet.gd"},
	"RINGS": {3: "res://game/work/stufen/FestWandern.gd", 5: "res://game/work/stufen/FestKarussell.gd"},
	"IRON": {4: "res://game/work/stufen/ErzMaulwurf.gd", 5: "res://game/work/stufen/ErzKristall.gd"},
	"COAL": {4: "res://game/work/stufen/KohleKorb.gd", 5: "res://game/work/stufen/KohleKipper.gd"},
	"IRON_BARS": {4: "res://game/work/stufen/BarrenLoeschen.gd", 5: "res://game/work/stufen/BarrenGlocke.gd"},
	"STEEL": {5: "res://game/work/stufen/StahlAbstich.gd"},
	"DYNAMITE": {4: "res://game/work/stufen/PulverSchnur.gd", 5: "res://game/work/stufen/PulverRakete.gd"},
	"BEETE": {3: "res://game/work/stufen/BeetBienen.gd", 5: "res://game/work/stufen/BeetRegner.gd"},
}
const TAETIGKEIT: Dictionary = {"PLANKS": "Bretter sägen", "STEW": "Eintopf rühren", "BREAD": "Brot backen",
	"COOKED_MEAT": "Braten drehen", "FOOD": "Bunte Schalen füllen", "IRON": "Erzader erlauschen",
	"WOOD": "Holz spalten", "STONE": "Keile setzen", "BERRIES": "Reife Beeren fangen", "WATER": "Eimer hochkurbeln",
	"TOOLS": "Heiß schmieden", "SCIENCE": "Versuchsreihe mischen", "BUILD": "Balken einpassen",
	"WHEAT": "Weizen worfeln", "MEAT": "Ruhige Pfote am Bogen", "PUMP": "Im Takt pumpen", "PACK": "Kisten packen",
	"DANCE": "Im Takt tanzen", "BATH": "Badewasser mischen", "STAMP": "Anträge stempeln", "BEETE": "Beete pflegen", "SCOUT": "Ausschau halten",
	"COAL": "Loren beladen", "IRON_BARS": "Eisen gießen", "STEEL": "Blasebalg treten", "MACHINES": "Räderwerk bauen", "DYNAMITE": "Pulver abfüllen",
	"HIDE": "Sockenversteck spielen", "SEED": "Samen landen lassen", "CRADLE": "Wiege schaukeln", "SPOT": "Scheinwerfer führen", "STARS": "Sternbilder verbinden", "PLAN": "Rohrplan legen",
	"SHUNT": "Wagen rangieren", "RINGS": "Ringe werfen", "CANDLE": "Lichter hüten", "POLISH": "Tafel putzen", "SLUICE": "Schleuse regeln"}

var ware: String = ""
var fassung: int = 1                            # 1 = Grundspiel, sonst die Ausbaustufe, ab der es diese Fassung gibt
var dauer: float = 25.0
var zeit: float = 0.0
var fertig: bool = false
var zeiger: Vector2 = Vector2.ZERO              # -1..1, x nach rechts, y nach oben
var tempo: float = 0.0                          # wie schnell der Zeiger bewegt wird
var drehsumme: float = 0.0                       # Spiele mit rund(): so weit wurde insgesamt gedreht, ohne Anschlag (Bogenmaß)
var tasten_tempo: float = 1.0                   # < 1: der Zeiger gleitet mit den Tasten langsamer (Pulver tragen)
var gedrueckt: bool = false                     # nur in dem Bild, in dem gedrückt wurde
var leicht: float = 1.0                         # > 1 = großzügiger (Bandana)
var kurz: float = 1.0                           # < 1 = weniger zu tun (Augenklappe)
var zufall: RandomNumberGenerator = RandomNumberGenerator.new()
var kamera: Transform3D = Transform3D()         # gewünschte Kamera im Raum dieses Knotens; Spiele dürfen sie verschieben
var blickpunkt: Vector3 = Vector3.ZERO          # dorthin schaut die Kamera am Anfang
var im_freien: bool = false                      # am Baum, Fels, Busch, Ufer oder auf der Baustelle statt im Gebäude
var am_haus: bool = false                        # am echten Gebäude: Brunnenring und Pfosten stehen schon da
var feld_kamera: Vector3 = Vector3(0.0, 1.0, 1.15)      # Blick auf die Arbeit, wenn sie draußen steht
var feld_breite: float = 0.0                    # > 0: braucht draußen so viel ebenen Platz nach links und rechts
var feld_hoehe: float = 0.0                     # so hoch über dem Boden liegt der Ursprung draußen
var vorfuehrung: bool = false                   # das Spiel macht es gerade in Zeitlupe vor (Vormacher), es zählt nicht
static var _kits: Array = []                    # Gegenstände aller Spiele, einmal geladen und dann geteilt (sonst hakt es mitten im Spiel)

static var _ebene_jetzt: int = InteriorRoom.EBENE         # Räume und Kolonie liegen auf verschiedenen Darstellungsebenen

## stufe = Ausbaustufe des Gebäudes. Ohne Angabe und im Freien gibt es das Grundspiel.
static func neu(ware_: String, stufe: int = 1) -> WorkGame:
	var f: int = fassung_fuer(ware_, stufe)
	var g: WorkGame = (load(str(FASSUNGEN[ware_][f] if f > 1 else SPIELE[ware_])) as GDScript).new() as WorkGame
	g.ware = ware_; g.fassung = f
	return g

static func fassung_fuer(ware_: String, stufe: int) -> int:
	var f: int = 1
	for s in FASSUNGEN.get(ware_, {}):
		if int(s) <= stufe: f = maxi(f, int(s))
	return f

## Alle Fassungen, die man auf dieser Stufe spielen kann, die neueste zuerst
static func auswahl(ware_: String, stufe: int) -> Array:
	var a: Array = [1]
	for s in FASSUNGEN.get(ware_, {}):
		if int(s) <= stufe: a.append(int(s))
	a.sort(); a.reverse()
	return a

func titel() -> String: return str(TAETIGKEIT[ware])
func anleitung() -> Dictionary: return WorkAnleitung.ALLE[ware]
## Unter diesem Namen merkt sich das Spiel, dass die Anleitung schon gezeigt wurde.
func merkname() -> String: return ware if fassung == 1 else "%s_%d" % [ware, fassung]
## Was ein geübter Spieler jetzt tut: [Zeiger, Druck]. Leer = steht in Vormacher.zug()
func zug() -> Array: return []

func starten() -> void:
	_ebene_jetzt = 1 if im_freien else InteriorRoom.EBENE
	leicht = 1.0 / maxf(0.2, PlayerAccessories.get_boost_mult("minigame_ease_mult"))
	kurz = clampf(PlayerAccessories.get_boost_mult("minigame_duration_mult"), 0.4, 1.0)
	if vorfuehrung: kurz = 0.4
	var licht := OmniLight3D.new(); licht.position = kamera.origin * 0.65 + Vector3(0.25, 0.55, 0.0)      # Lampe über dem Arbeitsplatz
	licht.light_color = Color(1.0, 0.90, 0.74); licht.light_energy = 1.1; licht.omni_range = 3.2; licht.light_cull_mask = _ebene_jetzt
	if im_freien: licht.light_energy = 0.35
	add_child(licht)
	if im_freien and not am_haus: unterbau()
	aufbauen()

## Den nächsten Satz Gegenstände laden, true = alle da. Der InteriorManager ruft das beim Start Bild für Bild auf.
static func vorwaermen() -> bool:
	if _kits.size() < REQUISITEN.size(): _kits.append((load(REQUISITEN[_kits.size()]) as PackedScene).instantiate())
	return _kits.size() >= REQUISITEN.size()

static func kits_weg() -> void:
	for k in _kits:
		if is_instance_valid(k): (k as Node).free()
	_kits.clear()

func spielen(dt: float, z: Vector2, druck: bool) -> void:
	if fertig: return
	z = einfangen(z)
	var weg: Vector2 = zum(z); tempo = weg.length() / maxf(dt, 0.001); drehsumme += weg.x * PI
	zeiger = z; gedrueckt = druck; zeit += dt
	schritt(dt)
	if zeit >= dauer: fertig = true

# ── Das füllt jedes Spiel selbst ────────────────────────────────────────────
func aufbauen() -> void: pass
func unterbau() -> void: pass                    # was im Gebäude schon dasteht (Hackklotz, Brunnenring ...), draußen aber fehlt
func schritt(_dt: float) -> void: pass
func guete() -> float: return 0.0               # Können bisher, 0..1
## Auswahlspiele: so viele Felder gibt es nebeneinander und übereinander. Ein Tastendruck springt genau ein Feld weiter. 0 = Zeiger gleitet.
func felder() -> Vector2i: return Vector2i.ZERO
## Hier wird etwas im Kreis gedreht: Links und rechts läuft der Zeiger ohne Anschlag herum, einmal ganz herum ist eine volle Drehung.
func rund() -> bool: return false
## So viel vom Weg der Maus und der Tasten kommt beim Drehen an
func fein() -> float: return 0.6 if rund() else 1.0
func einfangen(z: Vector2) -> Vector2:
	return Vector2(wrapf(z.x, -1.0, 1.0) if rund() else clampf(z.x, -1.0, 1.0), clampf(z.y, -1.0, 1.0))
## Kürzester Weg vom Zeiger dorthin
func zum(z: Vector2) -> Vector2: return Vector2(wrapf(z.x - zeiger.x, -1.0, 1.0) if rund() else z.x - zeiger.x, z.y - zeiger.y)
## Zeigerstelle, die noch um diesen Winkel weiterdreht (für zug)
func dreh_ziel(rest: float, y: float = 0.0) -> Vector2: return Vector2(wrapf(zeiger.x + rest / PI, -1.0, 1.0), y)
## Runde vorbei oder abgebrochen: eigene Musik ausblenden
func ausklingen() -> void: pass
func verlauf() -> float: return clampf(zeit / dauer, 0.0, 1.0)      # 0 = Anfang, 1 = vorbei
func hilfe() -> String: return ""               # was man tun muss, kurz
func meldung() -> String: return ""             # was gerade los ist

# ── Werkzeuge für die Spiele ────────────────────────────────────────────────

func teil(name_: String, eltern: Node3D = null) -> Node3D:
	var vorlage: Node3D = null
	for i in REQUISITEN.size():
		if _kits.size() <= i: vorwaermen()
		vorlage = (_kits[i] as Node).get_node_or_null(name_) as Node3D
		if vorlage != null: break
	var n: Node3D = vorlage.duplicate() as Node3D
	n.transform = Transform3D(); (eltern if eltern != null else self).add_child(n)
	ebene(n)
	return n

static func ebene(n: Node) -> void:
	DoorPortal._nur_ebene(n, _ebene_jetzt)

static func stoff(c: Color, leuchten: float = 0.0, durchsichtig: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
	if leuchten > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = leuchten
	if durchsichtig: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func form(m: Mesh, stoff_: Material, ort: Vector3, eltern: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; n.material_override = stoff_; n.position = ort; n.layers = _ebene_jetzt
	(eltern if eltern != null else self).add_child(n)
	return n

func ring(r: float, dicke: float, c: Color, ort: Vector3) -> MeshInstance3D:
	var t := TorusMesh.new(); t.inner_radius = r - dicke; t.outer_radius = r; t.rings = 40; t.ring_segments = 8
	return form(t, stoff(c, 0.7, true), ort)

func funken(c: Color, ort: Vector3, menge: int = 24, groesse: float = 0.02) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var b := BoxMesh.new(); b.size = Vector3.ONE * groesse; b.material = stoff(c, 0.25)
	p.mesh = b; p.amount = menge; p.lifetime = 0.7; p.emitting = false; p.position = ort; p.layers = _ebene_jetzt
	p.direction = Vector3.UP; p.spread = 50.0; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.6; p.gravity = Vector3(0, -4.5, 0)
	if vorfuehrung: p.speed_scale = Vormacher.LUPE
	add_child(p)
	return p

## Wie create_tween(), aber im Tempo der Vorführung. Alle Minispiele benutzen das.
func bewegung() -> Tween:
	var t: Tween = create_tween()
	if vorfuehrung: t.set_speed_scale(Vormacher.LUPE)
	return t

## Ein Frettchen, das mitmacht. dreh = 0 schaut zum Betrachter.
func helfer(ort: Vector3, dreh: float, clip: String, aussehen: int = 5) -> Node3D:
	var n: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; n.position = ort; n.rotation.y = dreh; n.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE
	add_child(n); FerretLook.anziehen(n, FerretLook.aus_zahl(aussehen)); ebene(n); regung(n, clip)
	return n

## Bewegung eines Helfers, von vorn
func regung(n: Node3D, clip: String, tempo_: float = 1.0) -> void:
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null or not ap.has_animation(clip): return
	FerretAnimUtil.ensure_loops(ap); ap.stop(); ap.play(clip, -1, tempo_ * (Vormacher.LUPE if vorfuehrung else 1.0)); FerretTools.setzen(n, clip); ebene(n)

func blick(auge: Vector3, hin: Vector3) -> void:
	blickpunkt = hin; kamera = Transform3D(Basis(), auge).looking_at(hin, Vector3.UP)

func _flugbahn(q: float, wer: WeakRef, a: Vector3, b: Vector3, hoch: float) -> void:
	var n: Node3D = wer.get_ref() as Node3D                              # ist er schon weg (gespalten, gefangen), passiert nichts
	if n != null: n.position = a.lerp(b, q) + Vector3.UP * hoch * 4.0 * q * (1.0 - q)

## Kleiner Hüpfer von a nach b (Bogen), danach Aufruf von ende.
func werfen(n: Node3D, ziel: Vector3, hoch: float, sek: float, ende: Callable = Callable()) -> void:
	var a: Vector3 = n.position
	var tw: Tween = bewegung()
	tw.tween_method(_flugbahn.bind(weakref(n), a, ziel, hoch), 0.0, 1.0, sek)
	if ende.is_valid(): tw.tween_callback(ende)

# ── Bauhelfer für alle Fassungen (v16.48) ───────────────────────────────────

func quader(gr: Vector3, c: Color, ort: Vector3, eltern: Node3D = null, leuchten: float = 0.0) -> MeshInstance3D:
	var m := BoxMesh.new(); m.size = gr
	return form(m, stoff(c, leuchten), ort, eltern)

func walze(r: float, h: float, c: Color, ort: Vector3, eltern: Node3D = null, leuchten: float = 0.0, oben: float = -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new(); m.bottom_radius = r; m.top_radius = r if oben < 0.0 else oben; m.height = h; m.radial_segments = 20
	return form(m, stoff(c, leuchten), ort, eltern)

func kugel(r: float, c: Color, ort: Vector3, eltern: Node3D = null, leuchten: float = 0.0) -> MeshInstance3D:
	var m := SphereMesh.new(); m.radius = r; m.height = r * 2.0; m.radial_segments = 16; m.rings = 8
	return form(m, stoff(c, leuchten), ort, eltern)

## Rundes Seil oder Rohr durch die Punkte
func schlauch(pts: PackedVector3Array, r: float, c: Color, eltern: Node3D = null, leuchten: float = 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k: int = 8; var n: int = pts.size()
	for i in n:
		var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var a: Vector3 = t.cross(Vector3(0.31, 0.12, 0.94)).normalized(); var b: Vector3 = t.cross(a)
		for j in k: var d: Vector3 = a * cos(j * TAU / k) + b * sin(j * TAU / k); st.set_normal(d); st.add_vertex(pts[i] + d * r)
	for i in n - 1:
		for j in k:
			var q: int = (j + 1) % k
			for v in [i * k + j, (i + 1) * k + j, i * k + q, i * k + q, (i + 1) * k + j, (i + 1) * k + q]: st.add_index(v)
	var m: StandardMaterial3D = stoff(c, leuchten); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return form(st.commit(), m, Vector3.ZERO, eltern)

func schrift(text: String, gr: float, c: Color, ort: Vector3, eltern: Node3D = null) -> Label3D:
	var l := Label3D.new(); l.text = text; l.font = UITheme.font_icon(); l.font_size = 96; l.pixel_size = gr / 96.0; l.modulate = c; l.outline_size = 0; l.position = ort; l.layers = WorkGame._ebene_jetzt
	(eltern if eltern != null else self).add_child(l)
	return l

func splitter(c: Color, ort: Vector3 = Vector3.ZERO, anzahl_: int = 20, gr: float = 0.025) -> CPUParticles3D:
	var p: CPUParticles3D = funken(c, ort, anzahl_, gr); p.one_shot = true; p.explosiveness = 0.95
	return p

func platzen(p: CPUParticles3D, ort: Vector3) -> void: p.position = ort; p.restart()

## Kurz größer werden und zurückfedern
func huepfer(n: Node3D, um: float = 1.25, sek: float = 0.25) -> void:
	var s: Vector3 = n.scale; var t: Tween = bewegung(); n.scale = s * um
	t.tween_property(n, "scale", s, sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func aufploppen(n: Node3D, sek: float = 0.3) -> void:
	var s: Vector3 = n.scale; n.scale = s * 0.02
	bewegung().tween_property(n, "scale", s, sek).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func wegwerfen(n: Node3D, ziel: Vector3, hoch: float = 0.3, sek: float = 0.5) -> void: werfen(n, ziel, hoch, sek, n.queue_free)

func menge(n: int, mindestens: int = 2) -> int: return maxi(mindestens, roundi(n * kurz))

func feld(n: int) -> int: return clampi(roundi((zeiger.x + 1.0) * 0.5 * (n - 1)), 0, n - 1)

static func feld_x(i: int, n: int) -> float: return i * 2.0 / maxf(1.0, n - 1.0) - 1.0

## Farbe eines Bauteils ändern, leuchten < 0 lässt das Leuchten, wie es ist
func toenen(n: MeshInstance3D, c: Color, leuchten: float = -1.0) -> void:
	var m: StandardMaterial3D = n.material_override as StandardMaterial3D; m.albedo_color = c
	if m.emission_enabled or leuchten > 0.0: m.emission_enabled = true; m.emission = c
	if leuchten >= 0.0: m.emission_energy_multiplier = leuchten
