class_name WebTastatur
extends Node
## Tippen in der Browser-Fassung auf Handy und Tablet (v16.34). Als App zeigt Godot die Bildschirmtastatur selbst.
##
## iPhones öffnen die Tastatur nur, wenn ein echtes Eingabefeld der Webseite noch während der Berührung den Fokus bekommt.
## Deshalb legt sich oben ein eigenes Feld über das Spiel, sobald man ein Eingabefeld antippt. Oben, weil die Tastatur unten alles verdeckt.
## Der Text wandert laufend ins Spiel. "Fertig" oder Enter wirkt wie Enter im Spielfeld, Tastatur zuklappen schließt nur.

const SEITE: String = """
(function(){ if(window.fkTastatur) return;
 const d=document, box=d.createElement('div'), knopf=d.createElement('button'); let feld=null;
 box.style.cssText='position:fixed;left:0;right:0;top:0;z-index:99;display:none;gap:8px;padding:10px max(12px,env(safe-area-inset-right)) 10px max(12px,env(safe-area-inset-left));background:#2b241d;box-sizing:border-box';
 knopf.textContent='Fertig'; knopf.type='button';
 knopf.style.cssText='font:600 17px sans-serif;padding:8px 18px;border:0;border-radius:10px;background:#d98a3d;color:#1d1712';
 d.body.appendChild(box);
 // Godot holt sich den Fokus sonst sofort zurück (Zeichenfläche und eigenes Eingabefeld für Sonderzeichen)
 const echt=HTMLElement.prototype.focus;
 HTMLElement.prototype.focus=function(o){ if(!t.offen||this===feld) echt.call(this,o); };
 const t=window.fkTastatur={wert:'',fertig:false,offen:false,
  zeigen(wert,hinweis,art){
   box.textContent=''; feld=d.createElement(art=='lang'?'textarea':'input'); if(art!='lang') feld.type=art=='geheim'?'password':'text';
   feld.value=wert; feld.placeholder=hinweis; feld.autocomplete='off'; feld.autocapitalize='off'; feld.spellcheck=false; feld.enterKeyHint='done';
   feld.style.cssText='flex:1;min-width:0;font:17px sans-serif;padding:8px 12px;border:0;border-radius:10px;background:#f6ecd9;color:#1d1712';
   if(art=='lang') feld.rows=3;
   feld.addEventListener('input',()=>{t.wert=feld.value;});
   for(const n of ['keydown','keyup','keypress']) feld.addEventListener(n,e=>{e.stopPropagation(); if(n=='keydown'&&e.key=='Enter'&&art!='lang'){e.preventDefault();t.fertig=true;}});
   feld.addEventListener('blur',()=>{ if(t.offen&&t.war) t.zugeklappt=true; }); feld.addEventListener('focus',()=>{t.war=true;t.zugeklappt=false;});
   box.append(feld,knopf); box.style.display='flex'; t.wert=wert; t.fertig=t.war=t.zugeklappt=false; t.offen=true; feld.focus({preventScroll:true});},
  zu(){ if(!t.offen) return; t.offen=false; box.style.display='none'; if(feld) feld.blur(); const c=d.getElementById('canvas'); if(c) c.focus({preventScroll:true});}};
 for(const n of ['touchstart','touchend','mousedown','pointerdown']) box.addEventListener(n,e=>e.stopPropagation());
 knopf.addEventListener('click',()=>{t.fertig=true;});
 // Erst das Loslassen gilt auf dem iPhone als Berührung, die die Tastatur öffnen darf
 d.addEventListener('touchend',()=>{ if(t.offen&&feld&&d.activeElement!==feld) feld.focus({preventScroll:true}); },true);
})();"""

var _ziel: Control = null              # LineEdit oder TextEdit, in das gerade getippt wird
var _finger_zeit: int = -10000         # zuletzt mit dem Finger getippt (msec). Mit Maus und echter Tastatur bleibt alles wie immer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	JavaScriptBridge.eval(SEITE, true)
	get_viewport().gui_focus_changed.connect(_fokus)

func _input(e: InputEvent) -> void:
	# Die aus dem Finger gemachte Maus kommt vor dem Finger selbst an und setzt den Fokus
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.device == InputEvent.DEVICE_ID_EMULATION): _finger_zeit = Time.get_ticks_msec()

func _fokus(c: Control) -> void:
	if c == _ziel: return
	if _ziel != null: _schliessen()
	if Time.get_ticks_msec() - _finger_zeit > 700: return
	if not ((c is LineEdit and (c as LineEdit).editable) or (c is TextEdit and (c as TextEdit).editable)): return
	_ziel = c
	var art: String = "lang" if c is TextEdit else ("geheim" if (c as LineEdit).secret else "kurz")
	JavaScriptBridge.eval("fkTastatur.zeigen(%s,%s,'%s')" % [JSON.stringify(str(c.get("text"))), JSON.stringify(str(c.get("placeholder_text"))), art], true)

func _process(_dt: float) -> void:
	if _ziel == null: return
	if not is_instance_valid(_ziel) or not _ziel.is_visible_in_tree() or not _ziel.has_focus(): _schliessen(); return
	uebernehmen(_ziel, str(JavaScriptBridge.eval("fkTastatur.wert", true)))
	var fertig: bool = bool(JavaScriptBridge.eval("fkTastatur.fertig", true))
	if not fertig and not bool(JavaScriptBridge.eval("fkTastatur.zugeklappt", true)): return
	var z: Control = _ziel; _schliessen()
	if fertig and z is LineEdit: (z as LineEdit).text_submitted.emit((z as LineEdit).text)
	if is_instance_valid(z) and z.has_focus(): z.release_focus()

## Text ins Spielfeld schreiben und melden wie beim echten Tippen
static func uebernehmen(ziel: Control, wert: String) -> void:
	if ziel is LineEdit:
		var l := ziel as LineEdit
		if l.max_length > 0: wert = wert.left(l.max_length)
		if l.text == wert: return
		l.text = wert; l.caret_column = wert.length(); l.text_changed.emit(wert)
	elif ziel is TextEdit and (ziel as TextEdit).text != wert:
		(ziel as TextEdit).text = wert; (ziel as TextEdit).text_changed.emit()

func _schliessen() -> void:
	_ziel = null
	JavaScriptBridge.eval("fkTastatur.zu()", true)
