class_name WorkLehrer
extends Control
## Tafel links unten im Minispiel (v16.41): zeigt mit einem bewegten Bild, was die Hand tut (Maus oder Finger, Pfeiltasten, E), dazu die Schritte.
## Beim Vormachen folgt das Bild dem Vormacher, in der ersten eigenen Runde den eigenen Eingaben.

const HAND := Vector2(150.0, 104.0)             # Feld, in dem sich Maus oder Finger bewegt
const BREIT: float = 390.0
const FOV: float = 80.0                         # etwas weiter weg als sonst (68), damit neben der Tafel alles Platz hat

var _box: PanelContainer = null
var _titel: Label = null
var _fuss: Label = null
var _bild: Control = null
var _liste: VBoxContainer = null
var _reihen: Array = []                         # [Art, Reihe, Text]
var _an: Dictionary = {}                        # Eintrag aus WorkAnleitung.ALLE
var _z: Vector2 = Vector2.ZERO                  # Zeiger wie im Spiel, -1..1
var _tempo: Vector2 = Vector2.ZERO
var _druck: float = 0.0                         # 1 = gerade gedrückt, klingt ab
var _jetzt: bool = false                        # die Zeit steht, gleich ist der richtige Moment
var _puls: float = 0.0

## So weit muss die Kamera nach links, damit die Arbeit in der Mitte des freien Platzes neben der Tafel steht (Meter)
static func versatz(spiel: WorkGame, bild: Vector2) -> float:
	var weit: float = spiel.kamera.origin.distance_to(spiel.blickpunkt) * spiel.global_basis.get_scale().x
	return weit * tan(deg_to_rad(FOV) * 0.5) * bild.aspect() * (BREIT + UITheme.U * 2) / bild.x

func _init() -> void:
	name = "WorkLehrer"; mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = UITheme.panel(); _box.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_box)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", UITheme.U / 2); _box.add_child(v)
	_titel = UITheme.lbl("", "PanelTitle"); v.add_child(_titel)
	_bild = Control.new(); _bild.custom_minimum_size = Vector2(BREIT - 30.0, HAND.y); _bild.mouse_filter = Control.MOUSE_FILTER_IGNORE; _bild.draw.connect(_malen); v.add_child(_bild)
	_liste = VBoxContainer.new(); _liste.add_theme_constant_override("separation", 4); v.add_child(_liste)
	_fuss = UITheme.lbl("", "Muted"); v.add_child(_fuss)

func zeigen(anleitung: Dictionary, vormachen: bool) -> void:
	_an = anleitung; _z = Vector2.ZERO; _tempo = Vector2.ZERO; _druck = 0.0; _jetzt = false
	for r in _reihen: (r[1] as Control).queue_free()
	_reihen = []
	for s in _an["s"]:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); _liste.add_child(h)
		var nr := UITheme.lbl("%d." % (_reihen.size() + 1)); nr.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(nr)
		var l := UITheme.lbl(TouchControlsSettings.text(str(s[1]))); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = BREIT - 60.0; h.add_child(l)
		l.add_theme_font_size_override("font_size", 14); nr.add_theme_font_size_override("font_size", 14)
		_reihen.append([str(s[0]), h, l])
	_titel.text = "So geht's  ·  Zeitlupe" if vormachen else "Jetzt du!"
	_fuss.text = TouchControlsSettings.text(("Bei „Jetzt!“ darfst du mitmachen  ·  [H] = selbst spielen" if _an["e"] else "[H] = selbst spielen") if vormachen else "[H] = noch einmal vormachen")
	stand(Vector2.ZERO, "" if not vormachen else "s", false, 0.016); show()

## hin = wohin gleich gesprungen wird (Tanzen, Rangieren): dieser Pfeil leuchtet schon vorher.
## Jedes Bild: Zeiger, Art des Schritts ("" = eigene Runde, nichts hervorheben), steht die Zeit vor dem Druck, wurde gedrückt
func stand(z: Vector2, art: String, jetzt: bool, dt: float, gedrueckt: bool = false, hin: Vector2 = Vector2.INF) -> void:
	var weg: Vector2 = z - _z
	if absf(weg.x) > 1.2: weg.x -= signf(weg.x) * 2.0                    # beim Drehen ohne Anschlag springt der Zeiger auf die andere Seite
	_tempo = _tempo.lerp(weg / maxf(dt, 0.001), minf(1.0, dt * 9.0)); _z = z; _puls += dt
	if jetzt and hin != Vector2.INF: _tempo = hin - z
	if gedrueckt or (_jetzt and not jetzt and _an["e"]): _druck = 1.0
	_jetzt = jetzt; _druck = move_toward(_druck, 0.0, dt * 2.5)
	for r in _reihen: (r[1] as Control).modulate.a = 1.0 if art == "" or r[0] == art else 0.45
	_box.reset_size()
	_box.position = Vector2(UITheme.U * 2, get_viewport_rect().size.y - _box.size.y - UITheme.U * 2)
	_bild.queue_redraw()

func _farbe(an: bool) -> Color: return UITheme.C_ACCENT if an else UITheme.C_BORDER

func _kappe(r: Rect2, text: String, an: bool, tief: float = 0.0) -> void:
	r.position.y += tief * 4.0
	_bild.draw_style_box(UITheme._sb(UITheme.C_ACCENT if an else UITheme.C_PANEL_HOVER, 7, UITheme.C_ACCENT_HI if an else UITheme.C_BORDER, 2), r)
	var f: Font = UITheme.font_icon(); var gr: int = 20 if r.size.x > 40.0 else 15
	var b: Vector2 = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr)
	_bild.draw_string(f, r.get_center() + Vector2(-b.x * 0.5, f.get_ascent(gr) - b.y * 0.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, UITheme.C_ON_ACCENT if an else UITheme.C_TEXT)

func _pfeil(von: Vector2, richtung: Vector2, an: bool) -> void:
	var q: Vector2 = richtung.orthogonal() * 7.0; var c: Color = _farbe(an)
	_bild.draw_line(von, von + richtung * 9.0, c, 4.0, true)
	_bild.draw_colored_polygon(PackedVector2Array([von + richtung * 20.0, von + richtung * 8.0 + q, von + richtung * 8.0 - q]), c)

func _malen() -> void:
	if _an.is_empty(): return
	var touch: bool = TouchControlsSettings.enabled; var x: bool = _an["x"]; var y: bool = _an["y"]; var e: bool = _an["e"]
	var m: Vector2 = HAND * 0.5; var links: float = 0.0
	if x or y:
		_bild.draw_style_box(UITheme._sb(UITheme.C_PANEL_DEEP, 10, UITheme.C_BORDER, 1), Rect2(Vector2.ZERO, HAND))
		if x: _pfeil(m + Vector2(50, 0), Vector2.RIGHT, _tempo.x > 0.1); _pfeil(m - Vector2(50, 0), Vector2.LEFT, _tempo.x < -0.1)
		if y: _pfeil(m - Vector2(0, 29), Vector2.UP, _tempo.y > 0.1); _pfeil(m + Vector2(0, 29), Vector2.DOWN, _tempo.y < -0.1)
		_hand(m + Vector2(_z.x * 28.0 if x else 0.0, -_z.y * 14.0 if y else 0.0), touch)
		links = HAND.x + 14.0
		if not touch:
			var k := Vector2(26, 26); var o := Vector2(links + 28.0, 26.0)
			for t in [["⬆", Vector2(0, 0), y, _tempo.y > 0.1], ["⬅", Vector2(-29, 29), x, _tempo.x < -0.1], ["⬇", Vector2(0, 29), y, _tempo.y < -0.1], ["➡", Vector2(29, 29), x, _tempo.x > 0.1]]:
				if t[2]: _kappe(Rect2(o + t[1], k), t[0], t[3])
			_bild.draw_string(UITheme.font_icon(), Vector2(links + 4.0, 100.0), "oder Pfeiltasten", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.C_TEXT_MUTED)
			links += 104.0
	if not e:
		if _jetzt: _blase(Vector2(links + 4.0, 40.0), "Jetzt!")
		return
	var r := Rect2(links + 14.0, 40.0, 52.0, 46.0)
	if _jetzt:
		var g: float = 5.0 + 4.0 * sin(_puls * 9.0); _bild.draw_style_box(UITheme._sb(Color(UITheme.C_ACCENT, 0.35), 12), r.grow(g)); _blase(Vector2(r.position.x - 6.0, 6.0), "Jetzt!")
	_kappe(r, "E", _jetzt or _druck > 0.05, _druck)
	if not touch: _bild.draw_string(UITheme.font_icon(), Vector2(r.position.x - 12.0, 101.0), "oder Klick", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.C_TEXT_MUTED)

func _blase(p: Vector2, text: String) -> void:
	_bild.draw_style_box(UITheme._sb(UITheme.C_GOOD, 8), Rect2(p, Vector2(64, 26)))
	_bild.draw_string(UITheme.font_icon(), p + Vector2(9, 19), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITheme.C_ON_ACCENT)

## Maus von oben, linke Taste leuchtet beim Druck. Bei Touch eine Fingerkuppe mit Druckkreis.
func _hand(p: Vector2, touch: bool) -> void:
	var an: bool = _druck > 0.05 or (_jetzt and bool(_an["e"]))
	if touch:
		_bild.draw_arc(p, 17.0, 0.0, TAU, 28, Color(UITheme.C_ACCENT, 0.9 if _tempo.length() > 0.25 else 0.35), 3.0, true)
		_bild.draw_circle(p, 11.0, UITheme.C_TEXT); return
	var r := Rect2(p - Vector2(13, 19), Vector2(26, 38))
	_bild.draw_style_box(UITheme._sb(UITheme.C_TEXT, 12, UITheme.C_ACCENT_LO, 1), r)
	if an: _bild.draw_style_box(UITheme._sb(UITheme.C_ACCENT, 5), Rect2(r.position + Vector2(2, 3), Vector2(10, 13)))
	_bild.draw_line(r.position + Vector2(13, 1), r.position + Vector2(13, 17), UITheme.C_BORDER, 1.5); _bild.draw_line(r.position + Vector2(1, 17), r.position + Vector2(25, 17), UITheme.C_BORDER, 1.5)
