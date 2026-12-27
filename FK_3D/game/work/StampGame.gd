extends WorkGame
## Rathaus: Bürgeranliegen. Jeder Antrag braucht den passenden Stempel. Fehlt das rote Siegel, geht er zurück.

const STEMPEL: int = 4                          # 0 Haus, 1 Beeren, 2 Wasser, 3 zurück
const B: float = 0.40
const WORUM: Array = ["Ein neues Haus", "Mehr Beeren", "Frisches Wasser"]
const PLATZ: Vector3 = Vector3(0.0, 0.0, 0.36)  # hier liegt der Antrag
const TON: Array = [1.0, 1.15, 1.3, 0.8]
var anzahl: int = 16
var richtig: int = 0
var gezaehlt: int = 0
var folge: int = 0
var wahl: int = 1
var bild_: int = 0
var gesiegelt: bool = true
var geduld: float = 1.0                         # 1 = gerade gekommen, 0 = der Bürger geht
var _liegt: float = -0.6                        # < 0 = noch kein Antrag auf dem Tisch
var _antrag: Node3D = null
var _stempel: Array = []
var _heim: Array = []
var _schlag: float = 0.0
var _x: float = 0.0
var _gast: Node3D = null
var _gast_anim: AnimationPlayer = null
var _balken: MeshInstance3D = null
var _marke: MeshInstance3D = null
var _staub: CPUParticles3D = null
var _wort: String = "Der Nächste, bitte!"

func _init() -> void:
	blickpunkt = Vector3(0.0, 0.20, 0.0); feld_kamera = Vector3(0.0, 1.02, 1.50)

func hilfe() -> String: return "Maus oder Pfeiltasten: Stempel wählen, [E] stempeln. Ohne rotes Siegel: zurück zum roten Kreuz"
func meldung() -> String: return _wort if folge < 4 else "%s   %d in Folge" % [_wort, folge]
func verlauf() -> float: return maxf(float(gezaehlt) / anzahl, zeit / dauer)
func guete() -> float: return clampf((float(richtig) / anzahl - 0.20) / 0.72, 0.0, 1.0)
func felder() -> Vector2i: return Vector2i(STEMPEL, 1)
func passend() -> int: return bild_ if gesiegelt else 3
func bereit() -> bool: return _antrag != null and _liegt >= 0.0 and _schlag <= 0.0
static func _px(i: int) -> float: return (i - (STEMPEL - 1) * 0.5) * B

func aufbauen() -> void:
	dauer = 39.0; anzahl = maxi(6, roundi(16.0 * kurz))
	for i in STEMPEL:
		var s: Node3D = teil("Staender_%d" % i); s.position = Vector3(_px(i), 0.0, -0.12)
		var t: Node3D = teil("Stempel_%d" % i); t.position = Vector3(_px(i), 0.035, -0.10); _stempel.append(t); _heim.append(t.position)
	var m := BoxMesh.new(); m.size = Vector3(0.42, 0.012, 0.022); _balken = form(m, stoff(Color("58b26a"), 0.7), PLATZ + Vector3(0, 0.012, 0.27)); _balken.visible = false
	_marke = ring(0.17, 0.018, Color(1.0, 0.93, 0.6, 0.9), Vector3.ZERO)
	_staub = funken(Color("fff0c0"), PLATZ + Vector3(0, 0.05, 0), 14, 0.016); _staub.one_shot = true; _staub.explosiveness = 0.9
	_gast = Node3D.new(); add_child(_gast)

func _neuer() -> void:
	var alt: int = passend()
	for v in 8:                                                          # nicht dreimal hintereinander derselbe Stempel
		bild_ = zufall.randi_range(0, 2); gesiegelt = zufall.randf() > 0.27 or gezaehlt < 2
		if passend() != alt or v > 0 and zufall.randf() < 0.3: break
	_antrag = Node3D.new(); add_child(_antrag); teil("Antrag", _antrag)
	var z: Node3D = teil("Anliegen_%d" % bild_, _antrag); z.position = Vector3(0, 0.014, -0.085)
	if gesiegelt: teil("Siegel", _antrag).position = Vector3(0.115, 0.012, 0.135)
	_antrag.position = PLATZ + Vector3(-0.95, 0.02, 0.05); _antrag.rotation.y = 0.5
	create_tween().tween_property(_antrag, "position", PLATZ, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); create_tween().tween_property(_antrag, "rotation:y", zufall.randf_range(-0.10, 0.10), 0.22)
	_liegt = 0.0; geduld = 1.0; _wort = str(WORUM[bild_]) + ", bitte!"; klang.emit("rustle", 1.4); _buerger()

## Der Bürger dazu steht hinter dem Tisch
func _buerger() -> void:
	for k in _gast.get_children(): k.queue_free()
	var f: Node3D = WorldRenderer3D.FERRET_SCENE.instantiate() as Node3D; f.scale = Vector3.ONE * WorldRenderer3D.FERRET_MODEL_SCALE; _gast.add_child(f)
	f.position = Vector3(0.0, -0.04, -1.34)
	FerretLook.anziehen(f, FerretLook.aus_zahl(zufall.randi())); ebene(f)
	_gast_anim = f.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _gast_anim != null and _gast_anim.has_animation("Idle"): FerretAnimUtil.ensure_loops(_gast_anim); _gast_anim.play("Idle")

func schritt(dt: float) -> void:
	if _schlag <= 0.0: wahl = clampi(roundi((zeiger.x * 0.5 + 0.5) * (STEMPEL - 1)), 0, STEMPEL - 1)
	_x = lerpf(_x, _px(wahl), minf(1.0, dt * 18.0)); _marke.position = Vector3(_x, 0.04, -0.10)
	for i in STEMPEL:
		var n: Node3D = _stempel[i]; var ziel: Vector3 = _heim[i] + (Vector3(0, 0.09, 0.02) if i == wahl else Vector3.ZERO)
		if i == wahl and _schlag > 0.0:                                  # hin zum Papier, drauf, zurück
			var q: float = 1.0 - _schlag / 0.34; var hin: float = smoothstep(0.0, 0.45, q) * (1.0 - smoothstep(0.62, 1.0, q))
			n.position = ziel.lerp(PLATZ + Vector3(-0.08, 0.015, 0.10), hin) + Vector3.UP * 0.14 * sin(minf(1.0, q / 0.45) * PI)
		else: n.position = n.position.lerp(ziel, minf(1.0, dt * 14.0))
	if _schlag > 0.0:
		var vor: float = _schlag; _schlag -= dt
		if vor > 0.19 and _schlag <= 0.19: _aufdruck()
		if _schlag <= 0.0: _weg_damit(); _naechster(0.12)
		return
	if _liegt < 0.0:
		_liegt += dt
		if _liegt >= 0.0:
			if gezaehlt >= anzahl: fertig = true
			else: _neuer()
		return
	_liegt += dt; geduld = 1.0 - _liegt / (lerpf(3.8, 1.9, float(gezaehlt) / anzahl) * leicht)
	_balken.visible = true; _balken.scale.x = maxf(0.02, geduld); (_balken.material_override as StandardMaterial3D).albedo_color = Color("d8382f").lerp(Color("58b26a"), clampf(geduld * 1.6, 0.0, 1.0)); (_balken.material_override as StandardMaterial3D).emission = (_balken.material_override as StandardMaterial3D).albedo_color
	if gedrueckt and _liegt > 0.12: _schlag = 0.34; return
	if geduld <= 0.0: gezaehlt += 1; folge = 0; _wort = "Zu langsam, der Bürger ist gegangen"; klang.emit("rustle", 0.6); _weg_damit(); _naechster(0.45)

func _naechster(pause: float) -> void: _liegt = -pause; _balken.visible = false

func _aufdruck() -> void:
	gezaehlt += 1; var gut: bool = wahl == passend()
	if gut: richtig += 1; folge += 1; _wort = "Genehmigt!" if gesiegelt else "Richtig, da fehlt das Siegel"
	else: folge = 0; _wort = "Da fehlte das Siegel!" if not gesiegelt else ("Das Siegel war da!" if wahl == 3 else "Falscher Stempel!")
	klang.emit("hammer" if gut else "rustle", float(TON[wahl]) if gut else 0.6)
	var c := CylinderMesh.new(); c.top_radius = 0.062; c.bottom_radius = 0.062; c.height = 0.003; c.radial_segments = 18
	form(c, stoff(Color("3f9a55") if gut else Color("d8382f"), 0.25), Vector3(-0.08, 0.0145, 0.10), _antrag)
	if gut: _staub.restart()
	if _gast_anim != null: _gast_anim.play("Jump_Joy" if gut and gesiegelt and _gast_anim.has_animation("Jump_Joy") else "Idle")

func _weg_damit() -> void:
	var a: Node3D = _antrag; _antrag = null
	if a == null: return
	create_tween().tween_property(a, "position", PLATZ + Vector3(1.05, 0.02, -0.05), 0.24); create_tween().tween_callback(a.queue_free).set_delay(0.26)
