extends Control
const Model=preload("res://game/person_achievements.gd")
const Role=preload("res://game/role_creation.gd")
const PAGE=7
var app;var w;var h
var entry:BaseButton
var view:Control
var panel:Control
var left:VBoxContainer
var body:VBoxContainer
var head:Label
var foot:Label
var msg:Label
var prev:Button
var next:Button
var opened=false
var group="overview"
var page=0
var source_art={}
var names={}
var claim_buttons={}
var identity=[]
var model
func _ready():mouse_filter=MOUSE_FILTER_IGNORE
func setup(hud,world,host):
	name="PersonAchievementsHost";h=hud;w=world;app=host;identity=[app.source,app.SLOT,Model.Rest.owner(app.profile)];set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var ref=texture("Effort_FruitionBtn", "data/interface/effort/fruitionbtnnormal.dds")
	if ref!=null:
		entry=TextureButton.new();entry.texture_normal=ref;entry.ignore_texture_size=true;entry.stretch_mode=TextureButton.STRETCH_KEEP_ASPECT_CENTERED;entry.focus_mode=FOCUS_NONE;entry.pressed.connect(toggle)
	else:entry=h._button("成就",toggle)
	entry.name="OpenPersonAchievements";entry.tooltip_text="查看本机原人物成就；达成后本人领取。";add_child(entry)
	h.resized.connect(layout);layout()
func texture(key:String,expect:String="")->Texture2D:
	var ref=str(w._s._ani("ani/control.ani").get(key.to_lower(),""))
	if not ref.begins_with("data/") or not ref.ends_with(".dds") or (expect!="" and ref!=expect):return null
	return w._s.texture(w._s.locate(ref))
func layout():
	if not is_instance_valid(h):return
	h._bounds(entry,5,h.size.y-102,65,28)
	if is_instance_valid(panel):
		var sz=Vector2(minf(850,size.x-28),minf(600,size.y-30))
		panel.size=sz;panel.position=(size-sz)*.5
func context()->bool:
	return is_instance_valid(w) and app.world_view==w and app.screen=="world" and not app.training and not app.block_save and app.scan_result.get("ok",false) and [app.source,app.SLOT,Model.Rest.owner(app.profile)]==identity and identity[-1]!="" and w.state().external and not w.state().tour and not w.state().engaged and not w.is_jumping() and w.state().steps_left==0
func textlabel(t:String,size_px:=15,c:=Color("#642e1a"))->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",size_px);l.add_theme_color_override("font_color",c);l.mouse_filter=MOUSE_FILTER_IGNORE;return l
func btn(s:String,f:Callable)->Button:
	var b=h._button(s,f);b.add_theme_stylebox_override("normal",h._style(Color("#d59b67"),Color("#a36239"),5));b.add_theme_stylebox_override("hover",h._style(Color("#eaba85"),Color("#92552d"),5));b.add_theme_color_override("font_color",Color("#5b2c23"));b.add_theme_color_override("font_hover_color",Color("#5b2c23"));return b
func toggle():
	if opened:close();return
	if not context():return
	model=app._achievement_model()
	if model==null or not model.fresh():app.tell("人物成就原表未核或本机功能关闭。");return
	# An unsaved entry on an actual source map may itself complete an original discovery.
	app._record_achievements_here()
	opened=true;group="overview";page=0;claim_buttons={}
	view=Control.new();view.name="PersonAchievementsWindow";view.mouse_filter=MOUSE_FILTER_STOP;view.z_index=104;add_child(view);view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade=ColorRect.new();shade.color=Color(.16,.08,.03,.24);shade.mouse_filter=MOUSE_FILTER_IGNORE;view.add_child(shade);shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",h._style(Color("#d8a06bfa"),Color("#f0c99c"),8));view.add_child(panel)
	var outer=VBoxContainer.new();outer.add_theme_constant_override("separation",4);panel.add_child(outer)
	var title=HBoxContainer.new();outer.add_child(title)
	var pic=texture("Effort_HumanEffortTitle","data/interface/effort/humanefforttitle.dds")
	if pic!=null:
		var t=TextureRect.new();t.texture=pic;t.custom_minimum_size=Vector2(80,26);t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;title.add_child(t)
	head=textlabel("人物成就",24);head.size_flags_horizontal=SIZE_EXPAND_FILL;title.add_child(head);title.add_child(btn("×",close))
	var box=HBoxContainer.new();box.size_flags_vertical=SIZE_EXPAND_FILL;outer.add_child(box)
	var nav=PanelContainer.new();nav.custom_minimum_size=Vector2(150,0);nav.add_theme_stylebox_override("panel",h._style(Color("#f6d29a"),Color("#a66a42"),3));box.add_child(nav)
	var sc=ScrollContainer.new();sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;nav.add_child(sc)
	left=VBoxContainer.new();left.size_flags_horizontal=SIZE_EXPAND_FILL;sc.add_child(left)
	var listpanel=PanelContainer.new();listpanel.size_flags_horizontal=SIZE_EXPAND_FILL;listpanel.add_theme_stylebox_override("panel",h._style(Color("#f8d8a7"),Color("#a66a42"),3));box.add_child(listpanel)
	var ls=ScrollContainer.new();ls.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;listpanel.add_child(ls)
	body=VBoxContainer.new();body.size_flags_horizontal=SIZE_EXPAND_FILL;ls.add_child(body)
	var bar=HBoxContainer.new();bar.alignment=BoxContainer.ALIGNMENT_CENTER;outer.add_child(bar)
	prev=btn("◀",func():page-=1;render(false));bar.add_child(prev)
	foot=textlabel("1 / 1",15);bar.add_child(foot)
	next=btn("▶",func():page+=1;render(false));bar.add_child(next)
	msg=textlabel("达成后手工领奖；未接入口或礼包不会假领。",13);msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;outer.add_child(msg)
	layout();render(true)
func selected(key:String):
	group=key;page=0;render(false)
func wipe(n:Node):
	for c in n.get_children():n.remove_child(c);c.queue_free()
func render(refresh_nav:bool):
	if not opened:return
	var data=Model.ledger(app.profile,int(model.settings.reward_milli_per_ball))
	if data.is_empty():msg.text="人物成就收据与此档不符，不重新领取。";return
	var records=data.records;var rows=[];var done=0;var ready=0
	for id in model.rows:
		var r=model.rows[id];var rec=records.get(id,{})
		if rec.get("state")=="claimed":done+=1
		elif model.can_claim(r,data):ready+=1
		if r.hidden and rec.is_empty():continue
		if group=="overview":
			if model.can_claim(r,data):rows.append(r)
		elif group=="claimed":
			if rec.get("state")=="claimed":rows.append(r)
		elif group==r.group:rows.append(r)
	if refresh_nav:
		wipe(left)
		left.add_child(btn("总览 · 可领取 (%d)"%ready,selected.bind("overview")))
		left.add_child(btn("已领奖 (%d)"%done,selected.bind("claimed")))
		for g in model.groups:
			var total=0;var got=0
			for r in model.rows.values():
				if r.group==g.id:
					total+=1
					if records.has(r.id):got+=1
			left.add_child(btn("%s (%d/%d)"%[g.name,got,total],selected.bind(g.id)))
		var eligible_pet=false
		for pet in app.profile.pets.values():
			if int(pet.get("level",0))>=100:eligible_pet=true;break
		if eligible_pet:
			var locked=btn("幻兽成就（待核）",func():pass);locked.disabled=true;locked.tooltip_text="原说明要求主动接受；本机未核，不复用人物奖励。";left.add_child(locked)
	head.text="人物成就   已领 %d   待领 %d"%[done,ready]
	var pages=maxi(1,ceili(float(rows.size())/PAGE));page=clampi(page,0,pages-1);prev.disabled=page<=0;next.disabled=page>=pages-1;foot.text="%d / %d"%( [page+1,pages] )
	wipe(body);claim_buttons={}
	if rows.is_empty():body.add_child(textlabel("当前没有此类成就。"))
	for i in range(page*PAGE,mini(rows.size(),(page+1)*PAGE)):
		item(rows[i],data)
func item(r:Dictionary,d:Dictionary):
	var rec=d.records.get(r.id,{})
	var card=PanelContainer.new();card.add_theme_stylebox_override("panel",h._style(Color("#e8b77e"),Color("#ad744a"),3));body.add_child(card)
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",8);card.add_child(row)
	var ico=TextureRect.new();ico.custom_minimum_size=Vector2(34,34);ico.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;ico.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(ico)
	if not source_art.has(r.image):source_art[r.image]=texture(r.image)
	ico.texture=source_art[r.image]
	if ico.texture==null:
		var stub=textlabel("◇",22,Color("#9a643f"));stub.tooltip_text="原成就图标未随样本提供。";ico.add_child(stub)
	var middle=VBoxContainer.new();middle.size_flags_horizontal=SIZE_EXPAND_FILL;row.add_child(middle)
	middle.add_child(textlabel(r.name,17));var info=textlabel(r.description,12);info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;middle.add_child(info)
	var reward=textlabel(model.reward_text(r,d),12,Color("#714221"));reward.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;middle.add_child(reward)
	var ready=model.can_claim(r,d)
	var caption="领奖" if ready else ("已领奖" if rec.get("state")=="claimed" else ("源资料变动" if not rec.is_empty() and rec.fp!=r.fp else ("待领取功能" if not rec.is_empty() else ("未完成" if r.predicate!="" else "待核"))))
	var b=btn(caption,claim.bind(r.id));b.name="ClaimAchievement_"+r.id;b.custom_minimum_size=Vector2(95,32);b.disabled=not ready;row.add_child(b);claim_buttons[r.id]=b
	if rec.get("state")=="claimed":reward.text="此前实领："+("%d自由点"%int(rec.points) if rec.kind==0 else "%d人物经验"%int(rec.xp))
	elif r.predicate=="quality" and r.b>8:b.tooltip_text="原全身10件，当前单机缺未核槽位；不谎称达成。"
func claim(id:String):
	if not opened or not context() or not app._wild_slot_current():msg.text="人物档位或状态已变，不领取。";return
	var r=model.claim(app.profile,id,app.book)
	if not r.ok:msg.text=r.message;return
	var saved=app._commit_world_shop(r.profile,w,app.profile,app.source,app.SLOT)
	if not saved.get("ok",false):msg.text="写档失败，成就仍可领取。";return
	app.profile.clear();app.profile.merge(r.profile,true)
	msg.text=r.message;app.tell(r.message);render(true)
func close():
	opened=false
	if is_instance_valid(view):view.hide();view.queue_free()
	view=null;panel=null
func _input(ev:InputEvent):
	if not opened:return
	if ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.keycode==KEY_ESCAPE:close()
		get_viewport().set_input_as_handled()
func _process(_dt):
	if opened and not context():close()
