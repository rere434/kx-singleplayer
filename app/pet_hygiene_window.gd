extends Window
## Separate local care transaction. Uses original Grade labels and verified native item rows.
signal updated(message:String)
const Hygiene=preload("res://game/pet_hygiene.gd")
var service=Hygiene.new()
var p:Dictionary={}
var key=""
var writer:Callable
var quote={}
var state:Label
var mode_note:Label
var hint:Label
var approve:Button
var cancel_btn:Button
var buttons={}
var counts={}
func label_(parent:Node,s:String,pt:int=14)->Label:
	var n=Label.new();n.text=s;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.add_theme_font_size_override("font_size",pt);parent.add_child(n);return n
func button_(parent:Node,s:String,cb:Callable)->Button:
	var b=Button.new();b.text=s;b.custom_minimum_size.y=30;b.pressed.connect(cb);parent.add_child(b);return b
func open(profile:Dictionary,id:String,root:String,birth,save:Callable,face:Texture2D)->void:
	name="PetHygieneWindow";title="幻兽清洁 · 原丹药";size=Vector2i(540,388);min_size=Vector2i(520,365);unresizable=true;transient=true;exclusive=true
	p=profile;key=id;writer=save;service.load_source(root,birth)
	var pane=PanelContainer.new();pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(pane)
	var skin=StyleBoxFlat.new();skin.bg_color=Color("#453229");skin.border_color=Color("#b49162");skin.set_border_width_all(2)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:skin.set_content_margin(side,12)
	pane.add_theme_stylebox_override("panel",skin)
	var col=VBoxContainer.new();col.add_theme_constant_override("separation",8);pane.add_child(col)
	var header=HBoxContainer.new();col.add_child(header)
	var tex=TextureRect.new();tex.custom_minimum_size=Vector2(60,60);tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;tex.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;tex.texture=face;header.add_child(tex)
	var head=VBoxContainer.new();head.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(head)
	label_(head,str(p.get("pets",{}).get(key,{}).get("name","未选择")),20)
	state=label_(head,"",16);mode_note=label_(col,"",13)
	for item in Hygiene.IDS:
		var row=HBoxContainer.new();col.add_child(row)
		var info=VBoxContainer.new();info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(info)
		label_(info,str(Hygiene.FACTS[item][0])+"　"+item)
		counts[item]=label_(info,"",13)
		buttons[item]=button_(row,"服用",preview.bind(item))
	hint=label_(col,"只用真实背包丹药；缺丹药可炼制现已核对的两种。",13);hint.custom_minimum_size.y=42
	var ops=HBoxContainer.new();col.add_child(ops);approve=button_(ops,"确认服用",commit);cancel_btn=button_(ops,"取消核对",discard)
	var gap=Control.new();gap.size_flags_horizontal=Control.SIZE_EXPAND_FILL;ops.add_child(gap);button_(ops,"返回",close)
	close_requested.connect(close);refresh();popup_centered()
func refresh()->void:
	var r=Hygiene.observe(p.get("pets",{}).get(key,{}))
	state.text="清洁："+r.text if r.ok else r.message
	mode_note.text="旧官网三丹统一1000（本机可选）" if service.cfg.get("historical_guide_dose",false) else "5670原表：1000 / 2000 / 3000；数值表示脏度扣减。"
	for id in Hygiene.IDS:
		counts[id].text=("扣减%d · "%int(service.items[id].amount) if service.items.has(id) else "原物品未核 · ")+"背包 ×"+str(p.get("inventory",{}).get(id,0))
		var q=service.check(p,key,id);buttons[id].disabled=not q.ok or not quote.is_empty();buttons[id].tooltip_text=q.message
	approve.disabled=quote.is_empty();cancel_btn.disabled=quote.is_empty()
	if service.why!="":hint.text=service.why
func preview(id:String)->void:
	var q=service.quote(p,key,id);hint.text=q.message
	quote=q if q.ok else {};refresh()
func discard()->void:
	service.cancel();quote={};hint.text="已取消，未消耗任何丹药。";refresh()
func commit()->void:
	if quote.is_empty():return
	var t=quote.token;quote={};var q=service.commit(p,t,writer);hint.text=q.message;refresh()
	if q.ok:updated.emit(q.message)
func close()->void:
	service.cancel();quote={};hide();queue_free()
