extends Control
## Homemade warm window following the original cooker layout; native icon only when its exact ANI entry resolves.
const Cook=preload("res://game/cooking.gd")
const Role=preload("res://game/role_creation.gd")
const Audit=preload("res://world/map_terrain_check.gd")
const Reader=preload("res://world/source_reader.gd")
var h;var w;var host
var logic
var proof
var map_id=""
var station:=Vector2i(-1,-1)
var station_key=""
var panel:PanelContainer
var sign:Button
var chooser:OptionButton
var rows:ItemList
var item_tex:TextureRect
var title:Label
var heading:Label
var header_art:TextureRect
var stats:Label
var details:Label
var status:Label
var spot_text:Label
var food:OptionButton
var go:Button
var learn:Button
var start:Button
var done:Button
var eat:Button
var drop:Button
var icon_table:Dictionary={}
var loaded=false
var selected=""
var preferred=""
var last_tick=-1
var message=""
var owner_slot=""
var owner_id:Dictionary={}
var opened=false
func context()->bool:
	return is_instance_valid(host) and is_instance_valid(w) and host.screen=="world" and host.world_view==w and not host.training and not host.block_save and host.scan_result.get("ok",false) and w.state().external and not w.state().tour and not w.state().engaged and not Role.get_role(host.profile).is_empty()
func style(bg:Color,edge:Color,r:int=7)->StyleBoxFlat:
	var s=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(2);s.set_corner_radius_all(r)
	for e in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:s.set_content_margin(e,6)
	return s
func txt(t:String,size_:int=14,dark:bool=true)->Label:
	var l=Label.new();l.text=t;l.add_theme_font_size_override("font_size",size_);l.add_theme_color_override("font_color",Color("#612921") if dark else Color("#ffefae"));return l
func button(t:String,act:Callable)->Button:
	var b=Button.new();b.text=t;b.add_theme_font_size_override("font_size",14);b.add_theme_color_override("font_color",Color("#6e281e"));b.add_theme_color_override("font_hover_color",Color("#6e281e"));b.add_theme_stylebox_override("normal",style(Color("#e8b779"),Color("#93523a")));b.add_theme_stylebox_override("hover",style(Color("#ffdf91"),Color("#94513d")));b.pressed.connect(act);b.focus_mode=FOCUS_NONE;return b
func setup(hud,world,app):
	name="CookingHost";h=hud;w=world;host=app;mouse_filter=MOUSE_FILTER_IGNORE;set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sign=h._button("◇ 灶 · 本机",_on_sign);sign.name="CookStoveSign";sign.tooltip_text="单机灶位标记；未核原灶台模型与地点。";sign.hide();add_child(sign)
	owner_slot=host.SLOT;owner_id=Role.get_role(host.profile).duplicate(true)
	h.resized.connect(_layout);w.map_changed.connect(func(_id):close());create_panel()
func create_panel():
	panel=PanelContainer.new();panel.name="CookingWindow";panel.z_index=30;panel.mouse_filter=MOUSE_FILTER_STOP;panel.add_theme_stylebox_override("panel",style(Color("#d2a475"),Color("#994d38"),10));add_child(panel);panel.hide()
	var col=VBoxContainer.new();panel.add_child(col)
	var sash=PanelContainer.new();sash.add_theme_stylebox_override("panel",style(Color("#995337"),Color("#8a382a"),6));col.add_child(sash);var head=HBoxContainer.new();sash.add_child(head);header_art=TextureRect.new();header_art.custom_minimum_size=Vector2(156,26);header_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;header_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;header_art.hide();head.add_child(header_art);heading=txt("副职业  /  烹饪",20,false);heading.size_flags_horizontal=SIZE_EXPAND_FILL;head.add_child(heading);head.add_child(button("原厨师大厅",_open_hall));head.add_child(button("×",close))
	spot_text=txt("准备中…",13);col.add_child(spot_text)
	var body=HBoxContainer.new();body.size_flags_vertical=SIZE_EXPAND_FILL;col.add_child(body)
	var left=VBoxContainer.new();left.custom_minimum_size.x=205;body.add_child(left)
	chooser=OptionButton.new();chooser.name="CookCuisine";chooser.add_theme_stylebox_override("normal",style(Color("#945236"),Color("#803726")));chooser.add_theme_color_override("font_color",Color("#fff0ca"))
	for i in range(1,9):chooser.add_item(Cook.CUISINES[i]);chooser.set_item_metadata(chooser.item_count-1,i)
	chooser.select(1);chooser.item_selected.connect(func(_i):_list());left.add_child(chooser)
	rows=ItemList.new();rows.name="CookRecipes";rows.size_flags_vertical=SIZE_EXPAND_FILL;rows.custom_minimum_size.y=180;rows.add_theme_stylebox_override("panel",style(Color("#a16043"),Color("#8a412f")));rows.add_theme_color_override("font_color",Color("#fff6db"));rows.add_theme_color_override("font_selected_color",Color("#68281a"));left.add_child(rows)
	rows.item_selected.connect(func(i):selected=str(rows.get_item_metadata(i));_recipe())
	var right=VBoxContainer.new();right.size_flags_horizontal=SIZE_EXPAND_FILL;body.add_child(right)
	var summary=HBoxContainer.new();right.add_child(summary)
	item_tex=TextureRect.new();item_tex.custom_minimum_size=Vector2(72,72);item_tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;item_tex.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;summary.add_child(item_tex)
	var texts=VBoxContainer.new();texts.size_flags_horizontal=SIZE_EXPAND_FILL;summary.add_child(texts)
	title=txt("请选择菜肴",20);texts.add_child(title);stats=txt("",13);texts.add_child(stats)
	var source_link=button("食材在哪买",_open_food_market);source_link.name="CookingMarketLink";texts.add_child(source_link)
	var paper=PanelContainer.new();paper.add_theme_stylebox_override("panel",style(Color("#e9bf8b"),Color("#b87650"),5));paper.size_flags_vertical=SIZE_EXPAND_FILL;right.add_child(paper)
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=SIZE_EXPAND_FILL;scroll.custom_minimum_size.y=116;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO;paper.add_child(scroll)
	details=txt("",14);details.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(details)
	status=txt("",13);status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.custom_minimum_size=Vector2(310,48);right.add_child(status)
	var acts=HBoxContainer.new();col.add_child(acts)
	go=button("走到灶位",_walk);acts.add_child(go)
	learn=button("学习菜谱",func():_operate("learn"));acts.add_child(learn)
	start=button("开始烹饪",func():_operate("start"));acts.add_child(start)
	done=button("出锅领取",func():_operate("finish"));acts.add_child(done)
	var meals=HBoxContainer.new();col.add_child(meals)
	meals.add_child(txt("食用人物：",14));food=OptionButton.new();food.name="CookMeal";food.custom_minimum_size.x=125;food.size_flags_horizontal=SIZE_EXPAND_FILL;food.add_theme_stylebox_override("normal",style(Color("#945236"),Color("#803726")));food.add_theme_color_override("font_color",Color("#ffffd9"));meals.add_child(food)
	food.item_selected.connect(func(_i):_buttons())
	eat=button("使用菜肴",func():_operate("eat"));meals.add_child(eat)
	drop=button("弃置过期",func():_operate("discard"));meals.add_child(drop)
	panel.resized.connect(_center);_layout()
func _center():
	if is_instance_valid(panel):panel.position=(size-panel.size)*.5
func _layout():
	if not is_instance_valid(panel):return
	panel.size=Vector2(minf(720.0,maxf(540.0,size.x-56)),minf(510.0,maxf(430.0,size.y-90)));_center()
func _point()->Vector2i:
	var st=w.state();var origin=Vector2i(st.spawn[0],st.spawn[1]);var q=[origin];var seen={origin:0};var candidates=[];var k=0
	while k<q.size():
		var pt:Vector2i=q[k];k+=1
		if seen[pt]>=4 and [pt.x,pt.y]!=st.portal and [pt.x,pt.y]!=st.quest_cell and [pt.x,pt.y]!=st.get("poi_cell",[]):candidates.append(pt)
		if seen[pt]>=8:continue
		for d in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var b=pt+d
			if not seen.has(b) and w.is_reachable_cell(b):seen[b]=seen[pt]+1;q.append(b)
	return candidates[0] if not candidates.is_empty() else Vector2i(-1,-1)
func _open_hall():
	close()
	var gate=h.get_node_or_null("CookingHallHost")
	if gate!=null:gate.show_hall()
func open_recipe(id:String):
	preferred=id
	if loaded and panel.visible:_list()
	else:toggle()
func toggle():
	if opened and panel.visible:close();return
	if not context():return
	opened=true;panel.show();_layout()
	if loaded and w.state().map==map_id and proof.unchanged():_list();return
	map_id=w.state().map;loaded=false;message="";sign.hide();station=Vector2i(-1,-1);station_key="";rows.clear();details.text="";stats.text="";item_tex.texture=null;spot_text.text="检查原地图底图及菜谱…"
	logic=Cook.new()
	if not logic.prepare(host.source):status.text=logic.reason;_buttons();return
	var title_rel=str(w._s._ani("ani/control.ani").get("cooking_cookingtitle",""))
	header_art.texture=w._s.texture(w._s.locate(title_rel)) if title_rel.begins_with("data/") else null
	header_art.visible=header_art.texture!=null
	var r=Reader.new();r.open(host.source,host.supplement);proof=Audit.new();proof.begin(r,map_id)
	if proof.phase=="failed":status.text=proof.why
	_buttons()
func close():
	opened=false;panel.hide();sign.hide()
func _arrived()->bool:
	var st=w.state();return context() and loaded and st.map==map_id and st.steps_left==0 and st.cell==[station.x,station.y]
func _walk():
	if not loaded or not context() or not w.move_to_cell(station,false,false):return
	panel.hide();opened=true;sign.show();host.tell("到单机灶位 (%d,%d)，再点灶位标记进入烹饪。"%[station.x,station.y])
func _on_sign():
	if not loaded or not context():return
	if not _arrived():_walk();return
	panel.show();opened=true;_list()
func _list():
	if not loaded:return
	var l=logic.ledger(host.profile)
	var prev=selected
	if preferred!="" and logic.recipes.has(preferred):
		prev=preferred;var picked=logic.current_recipe(host.profile,preferred)
		if not picked.is_empty():chooser.select(int(picked.cuisine)-1)
	preferred="";rows.clear();selected=""
	var c=int(chooser.get_item_metadata(chooser.selected));var g=logic.grade(host.profile,l,c)
	var ids=logic.recipes.keys();ids.sort_custom(func(a,b):return int(a)<int(b));var i=0;var restore=-1
	for id in ids:
		var r=logic.current_recipe(host.profile,id)
		if r.is_empty() or r.cuisine!=int(chooser.get_item_metadata(chooser.selected)) or (r.req>maxi(1,g) and not l.get("learned",{}).has(id)):continue
		rows.add_item(("✓ " if l.get("learned",{}).has(id) else "")+r.name+" L"+str(r.level));rows.set_item_metadata(i,id)
		if id==prev:restore=i
		i+=1
	if rows.item_count:
		rows.select(maxi(0,restore));selected=str(rows.get_item_metadata(rows.get_selected_items()[0]))
	_recipe();_foods();_buttons();_layout.call_deferred()
func _recipe():
	if not loaded:return
	var r=logic.current_recipe(host.profile,selected);var l=logic.ledger(host.profile)
	if r.is_empty():title.text="无可学菜谱";details.text="请检查厨师等级及源数据。";stats.text="";item_tex.texture=null;_buttons();return
	title.text=r.name+"  ·  "+Cook.CUISINES[r.cuisine]+" / "+str(r.level)+"级"
	var rel=str(icon_table.get("item"+r.product,""))
	item_tex.texture=w._s.texture(w._s.locate(rel)) if rel.begins_with("data/") else null
	item_tex.visible=item_tex.texture!=null
	var g=logic.grade(host.profile,l,int(r.cuisine));stats.text="%s厨师%d级　经验%d\n菜谱经验+%d，本菜系经验+%d\n原表耗时%d秒，评分尚未核实。"%[Cook.CUISINES[r.cuisine],g,logic.cuisine_xp(l,int(r.cuisine)),r.skill,r.profession,r.seconds]
	var stock=logic.material_offer(host.profile,r);var text_=["原料　　　需求 / 背包 / 原料仓 / 补购"]
	if stock.ok:
		for v in stock.lines:text_.append("%s　%d / %d / %d / %d"%[v[0],v[1],v[4],v[5],v[2]])
		text_.append("只补缺口：%d 本机银（原表价格折算）；开火后扣料。"%stock.cost)
	else:text_.append(stock.message)
	var bonus=Cook.ChefOfficer.capture(host.profile,host.book.pet_offices) if logic.settings.allow_office_chef else {}
	if not bonus.is_empty():text_.append(Cook.ChefOfficer.benefit_text(bonus))
	details.text="\n".join(text_)
	_buttons()
func _open_food_market():
	if not context() or not loaded or not panel.visible or not is_instance_valid(logic) or not logic.fresh(false) or is_instance_valid(get_node_or_null("CookingMarketGuide")):return
	var r=logic.current_recipe(host.profile,selected);if r.is_empty():return
	var guide=preload("res://app/cooking_market_guide.gd").new();add_child(guide);guide.visit_requested.connect(_offer_market_trip);guide.open_for(host.source,r)
func _foods():
	food.clear()
	var l=logic.ledger(host.profile)
	for i in l.get("plates",[]).size():
		var row=l.plates[i];var expired=int(row.expires)<=int(Time.get_unix_time_from_system())
		food.add_item(str(logic.items.get(row.item,{}).get("name",row.item))+("（过期）" if expired else "（新鲜）")+(" 评分增量+%d"%int(row.practice_score_bonus) if row.has("practice_score_bonus") else ""));food.set_item_metadata(food.item_count-1,i)
	if food.item_count:food.select(0)
func _buttons():
	var ready=loaded and context();var at=ready and _arrived()
	go.disabled=not ready or at
	var l=logic.ledger(host.profile) if ready else {}
	var r=logic.current_recipe(host.profile,selected) if ready else {}
	learn.disabled=not at or l.is_empty() or r.is_empty() or l.learned.has(selected) or not l.job.is_empty() or logic.grade(host.profile,l,int(r.cuisine))<r.req or host.profile.gold<logic.settings.learn_fee
	start.disabled=not at or selected.is_empty() or not logic.offer(host.profile,selected).ok
	var job=l.get("job",{})
	done.disabled=not at or job.is_empty() or job.get("site")!=station_key or int(Time.get_unix_time_from_system())<int(job.get("end",0))
	var i=food.selected
	eat.disabled=not ready or i<0 or i>=l.get("plates",[]).size()
	drop.disabled=eat.disabled
	if not eat.disabled:
		var expired=int(l.plates[int(food.get_item_metadata(i))].expires)<=int(Time.get_unix_time_from_system())
		eat.disabled=expired;drop.disabled=not expired
	if ready:
		spot_text.text=("原厨师大厅地图，灶位为本机标记" if map_id=="c-training" else "本机练习灶位，非原厨师大厅")+" (%d,%d) · "%[station.x,station.y]+("已到" if at else "请走近")+" · 银%d"%host.profile.gold
		var txt_="学费%d银；原版厨师30级开放，本机学徒可提前学。"%logic.settings.learn_fee
		if not job.is_empty():txt_="正在烹制 %s · "%logic.items.get(job.get("product"),{}).get("name","未知成品")+("请至原灶位领取。" if job.get("site")!=station_key else "剩余%d秒（退出继续计时）。"%maxi(int(job.get("end",0))-int(Time.get_unix_time_from_system()),0))
		status.text=txt_+("\n"+message if not message.is_empty() else "")
func _operate(op:String):
	if not context() or not loaded or not proof.unchanged() or host.SLOT!=owner_slot or host.source!=logic.source or Role.get_role(host.profile)!=owner_id or not host._wild_slot_current() or w.state().steps_left!=0:return
	if op in ["learn","start","finish"] and not _arrived():return
	var r={}
	match op:
		"learn":r=logic.learn(host.profile,selected)
		"start":r=logic.start(host.profile,selected,station_key,host.book.pet_offices)
		"finish":r=logic.finish(host.profile,station_key,host.book.pet_offices)
		"eat","discard":
			if food.selected<0:return
			r=logic.eat(host.profile,int(food.get_item_metadata(food.selected)),int(host.book.values.level_xp),op=="discard")
	if not r.get("ok",false):message=str(r.get("message","订单无效"));_buttons();return
	var saved=host._commit_world_shop(r.profile,w,host.profile,host.source,owner_slot)
	if not saved.get("ok",false):message="未写入，银、菜、经验保持。"+str(saved.get("message",""));_buttons();return
	host.profile.clear();host.profile.merge(r.profile,true);message=r.message;host.tell(message);_list()
func _process(_dt):
	if not opened:return
	if not context():close();return
	if not loaded and proof!=null and proof.phase=="failed":return
	if not loaded and probe_valid():
		proof.step(5,4000)
		if proof.phase=="failed":status.text=proof.why;return
		if proof.phase=="ready":
			station=_point()
			var job=logic.ledger(host.profile).get("job",{})
			var previous=str(job.get("site","")).split("/")
			if previous.size()==2 and previous[0]==map_id:
				var p=previous[1].split(",")
				if p.size()==2 and p[0].is_valid_int() and p[1].is_valid_int():
					var held=Vector2i(int(p[0]),int(p[1]))
					if w.is_reachable_cell(held):station=held
			if station.x<0:status.text="没有可达灶位。";return
			station_key=map_id+"/%d,%d"%[station.x,station.y]
			loaded=true;icon_table=w._s._ani("ani/itemminicon.ani");_list()
	if loaded:
		var point=w._plane.position+w._xy(station)*w._camera_scale()
		h._bounds(sign,point.x-48,point.y-40,96,26);sign.visible=not panel.visible
		var now=int(Time.get_unix_time_from_system())
		if now!=last_tick:last_tick=now;_buttons()
func probe_valid()->bool:return proof!=null and proof.phase not in ["failed","ready"]

func _offer_market_trip(shop:String):
	if not context() or not is_instance_valid(w) or not host._wild_slot_current() or host.get_node_or_null("FoodMarketTrip")!=null:return
	var role=Role.get_role(host.profile);var who=host.profile;var slot=host.SLOT;var src=host.source;var world=w
	var verify=func():return is_instance_valid(host) and not host.is_queued_for_deletion() and host.screen=="world" and not host.training and not host.block_save and host.world_view==world and is_same(host.profile,who) and host.SLOT==slot and host.source==src and Role.get_role(who)==role and not role.is_empty() and host.sparring_backup.is_empty() and host.hunt_session.is_empty() and host.field_previous.is_empty() and host.bamboo_trial_session.is_empty() and host.local_boss_session.is_empty() and not host.journey.summary().battle_bound and host._wild_slot_current()
	var dialog=preload("res://app/food_market_trip_window.gd").new();dialog.visible=false;host.add_child(dialog);dialog.show_for(world,who,src,shop,verify,host._commit_world_shop.bind(world,who,src,slot))
