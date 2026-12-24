extends Control
const Model=preload("res://game/role_emote_shortcuts.gd")
const Art=preload("res://app/breeder_art.gd")
const Pet=preload("res://game/individual_stroll_shortcut.gd")
const Skill=preload("res://game/learned_skill_shortcut.gd")
const SKILL_OPTION=20000
const PET_OPTION=10000 # picker-only tag, never stored as an original action ID
var hud;var host;var w;var launch
var win=PanelContainer.new();var bar=HBoxContainer.new();var choice=OptionButton.new();var advice=Label.new();var apply=Button.new();var undo=Button.new();var reset=Button.new();var cancel=Button.new()
var n=1;var slot_icons={};var buttons={};var pending={};var origin="";var busy=false
func setup(h,world,app):
	hud=h;w=world;host=app;name="FieldActionKeys";mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	launch=Art.control(w._root,"Main_ShortcutBtn","data/interface/main/shortcutbtn","快捷");add_child(launch);launch.size=Vector2(32,29);launch.tooltip_text="设置人物动作、遛宠与已学法术 F1–F8";launch.pressed.connect(toggle)
	win.mouse_filter=MOUSE_FILTER_STOP;add_child(win);win.add_theme_stylebox_override("panel",hud._style(Color("#3c2926f7"),Color("#d8aa65"),7))
	var box=VBoxContainer.new();win.add_child(box);var title=Label.new();title.text="人物快捷栏   ·   F1–F8";box.add_child(title);box.add_child(bar)
	for i in range(1,9):
		var b=Button.new();bar.add_child(b);b.text="F"+str(i);b.focus_mode=FOCUS_NONE;b.toggle_mode=true;b.custom_minimum_size=Vector2(42,30)
		var tex=hud.emotes.tex0("chat_F"+str(i)+"Pic","data/interface/chat/chataction/f"+str(i)+"pic.dds")
		if tex:b.icon=tex;b.text="";b.expand_icon=true;b.accessibility_name="F"+str(i);slot_icons[i]=true
		b.pressed.connect(select.bind(i));buttons[i]=b
	box.add_child(choice);choice.item_selected.connect(func(_i):pending.clear();redraw_state())
	box.add_child(advice);advice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;advice.custom_minimum_size=Vector2(345,62);advice.add_theme_font_size_override("font_size",13)
	var foot=HBoxContainer.new();box.add_child(foot)
	for r in [[apply,"绑定",act.bind("bind")],[undo,"清除此格",act.bind("clear")],[reset,"全部默认",act.bind("reset")],[cancel,"关闭",shut]]:
		foot.add_child(r[0]);r[0].text=r[1];r[0].pressed.connect(r[2])
	win.hide();place();mark_keys()
func place():
	if not is_instance_valid(launch):return
	launch.position=Vector2(maxf(4,hud.dock_width+3),maxf(1,hud.size.y-88))
	win.position=Vector2(clampf(launch.position.x,2,maxf(2,hud.size.x-405)),maxf(2,launch.position.y-win.size.y-5))
func toggle():
	if win.visible:shut();return
	if host.screen!="world" or host.world_view!=w or w._occupied or w.is_jumping() or w._merchant_open() or w._tour:return
	if hud.emotes.win.visible:hud.emotes.win.hide()
	pending={};origin=host.source;fill();win.show();select(n);place.call_deferred()
func shut():
	win.hide();pending.clear()
func fill():
	choice.clear()
	for r in w.emote_catalog.rows:
		var proof=w.emote_catalog.proof(w,int(r.code))
		choice.add_item(r.label if proof.ok else r.label+" · 不可用",r.code)
		choice.set_item_disabled(choice.item_count-1,not proof.ok)
		choice.set_item_tooltip(choice.item_count-1,r.label+" · "+(proof.src if proof.ok else proof.why))
	var pet=Pet.current(host,hud.get_node_or_null("StrollControl"))
	choice.add_item(("遛宠："+pet.name+" · "+pet.ref.id) if pet.ok else "遛宠 · 先放出指定个体",PET_OPTION);choice.set_item_disabled(choice.item_count-1,not pet.ok)
	choice.set_item_metadata(choice.item_count-1,pet.get("ref",{}).duplicate(true))
	for a in Skill.list(host):
		choice.add_item("战斗："+a.name+" · "+str(a.rank)+"阶",SKILL_OPTION+choice.item_count);choice.set_item_metadata(choice.item_count-1,a.ref)
	for i in choice.item_count:
		if not choice.is_item_disabled(i):choice.select(i);return
	choice.select(-1)
func select(slot:int):
	n=slot;pending.clear()
	for i in buttons:buttons[i].set_pressed_no_signal(i==slot)
	redraw_state()
func label_for(s:Dictionary,i:int)->String:
	if Model.reserved(host.profile,i):return "蜀山御剑飞行原位（保留）"
	if not s.has(str(i)):return "默认 · "+str(hud.bottom[i-1][2].text)
	if s[str(i)] is Dictionary:
		var ref=s[str(i)]
		if Skill.canonical(ref):return "战斗·"+Skill.label(host,ref)
		var pet=host.profile.get("pets",{}).get(ref.id,{})
		var known=pet is Dictionary and pet.get("birth6",{}).get("uid")==ref.uid
		return "遛宠·"+(str(pet.get("name",ref.id)) if known else ref.id+"（未随身）")
	var code=int(s[str(i)]);return str(w.emote_catalog.by_code.get(code,{}).get("label","缺原表 #"+str(code)))
func mark_keys():
	var d=Model.state(host.profile)
	for i in range(1,mini(8,hud.bottom.size())+1):
		var b=hud.bottom[i-1][0];var l=b.get_node_or_null("KeyMarker");if l==null:continue
		var bound=d.ok and d.slots.has(str(i));var title=label_for(d.slots,i) if d.ok else "存档快捷位无效"
		l.text="F%d%s"%[i,"·"+title if bound else ""]
		b.tooltip_text=str(b.get_meta("base_tip",""))+"\n鼠标："+str(hud.bottom[i-1][2].text)+"；F%d：%s"%[i,title]
func redraw_state():
	var d=Model.state(host.profile);var valid=d.ok
	apply.disabled=not valid or choice.selected<0 or Model.reserved(host.profile,n)
	undo.disabled=not valid or not d.get("slots",{}).has(str(n));reset.disabled=not valid or d.get("slots",{}).is_empty()
	advice.text=("F%d：%s。场外动作/遛宠，战斗法术只选招，另点目标。"%[n,label_for(d.slots,n)]) if valid else "快捷记录不完整，未覆盖或改写；仅可关闭。"
	for btn in [apply,undo,reset]:btn.text={apply:"绑定",undo:"清除此格",reset:"全部默认"}[btn]
	if not pending.is_empty():
		var btn={"bind":apply,"clear":undo,"reset":reset}[pending.kind];btn.text="确认";advice.text="再按确认："+pending.text+"。关闭即取消。"
func act(kind:String):
	if not win.visible or busy or host.screen!="world" or host.world_view!=w or origin!=host.source or host.training or host.block_save:return
	var code=0 if kind=="clear" else (-1 if kind=="reset" else choice.get_selected_id())
	var pet_slot=kind=="bind" and code==PET_OPTION;var spell_slot=kind=="bind" and code>=SKILL_OPTION
	if pet_slot:
		var ref=choice.get_item_metadata(choice.selected)
		if not ref is Dictionary:return
		var proof=Pet.resolve(host,hud.get_node_or_null("StrollControl"),ref,true)
		if not proof.ok:pending.clear();redraw_state();advice.text=proof.why;return
		code=ref
	elif spell_slot:
		var ref=choice.get_item_metadata(choice.selected)
		if not ref is Dictionary or Skill.row(host,ref).is_empty():pending.clear();redraw_state();advice.text="此法术尚未核实已学，未绑定。";return
		code=ref
	elif kind=="bind":
		var proof=w.emote_catalog.proof(w,code)
		if not proof.ok:pending.clear();redraw_state();advice.text=proof.why;return
	var q=Model.propose(host.profile,n,code)
	if not q.ok:pending.clear();redraw_state();advice.text=q.message;return
	if pending.get("kind")!=kind or pending.get("slot")!=n or pending.get("code")!=code:
		pending={"kind":kind,"slot":n,"code":code,"sha":host._wild_slot_sha(),"owner":Model.owner(host.profile),"body":str(w._actor.unit_id),"text":"全部八格恢复默认" if kind=="reset" else ("F%d → %s"%[n,("战斗·"+Skill.label(host,code) if spell_slot else "遛宠 "+str(code.id) if pet_slot else ("恢复原菜单" if code==0 else w.emote_catalog.by_code[code].label))])};redraw_state();return
	if pending.sha=="" or pending.sha!=host._wild_slot_sha() or pending.sha!=host.slot_revision or pending.owner!=Model.owner(host.profile) or pending.body!=str(w._actor.unit_id):
		pending.clear();redraw_state();advice.text="角色或存档已改变，没有写入；请重新选择。";return
	busy=true;host.capture_world();var r=host._commit_mode_candidate(q.candidate,"world",origin);busy=false
	pending.clear()
	if r.ok:host.profile.assign(q.candidate)
	redraw_state();mark_keys();advice.text="已保存。F%d：%s"%[n,label_for(Model.state(host.profile).slots,n)] if r.ok else r.message
func consume(e:InputEventKey)->bool:
	if host.screen!="world" or host.world_view!=w or not is_visible_in_tree() or not e.pressed or e.echo:return false
	if e.keycode<KEY_F1 or e.keycode>KEY_F8:return false
	if win.visible:return true
	if e.ctrl_pressed or e.alt_pressed or e.meta_pressed or e.shift_pressed:return false
	var i=int(e.keycode)-int(KEY_F1)+1;var d=Model.state(host.profile)
	if not d.ok:hud._notice("动作键记录损坏；未调用其他功能。");return true
	if not d.slots.has(str(i)):return false
	var target=d.slots[str(i)]
	if Skill.canonical(target):hud._notice("F%d：%s 仅在战斗本人回合选择招式，不会在地图上释放。"%[i,Skill.label(host,target)]);return true
	if target is Dictionary:
		var p=Pet.fire(host,hud.get_node_or_null("StrollControl"),target);hud._notice(p.why);return true
	var r=w.do_emote(int(target))
	if not r.ok:hud._notice(r.why)
	return true
