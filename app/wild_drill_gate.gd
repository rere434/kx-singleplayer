extends PanelContainer
## Modeless map side panel. Opting in sets a walk target, never teleports or automatically starts a fight.
const Drill=preload("res://game/wild_drill.gd")
const Role=preload("res://game/role_creation.gd")
var host;var world;var plan
var id:String;var role:Dictionary;var slot_sha:String
var is_herb:=false
var ingredient:OptionButton
var order_walk:=false
var ready_caption:=""
var formation:=OptionButton.new()
var status:=Label.new();var where:=Label.new();var walk:=Button.new();var fight:=Button.new()
func setup(h,w,gather:bool=false):
	is_herb=gather
	name="WildDrillGate";host=h;world=w;id=w.state().map;role=Role.get_role(h.profile).duplicate(true);slot_sha=h._wild_slot_sha()
	w.map_changed.connect(func(next_id):
		if next_id!=id:close()
	)
	z_index=25;mouse_filter=MOUSE_FILTER_STOP
	var bg=StyleBoxFlat.new();bg.bg_color=Color("#51342cf2");bg.border_color=Color("#d9a36b");bg.set_border_width_all(2);bg.set_corner_radius_all(5)
	for edge in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:bg.set_content_margin(edge,8)
	add_theme_stylebox_override("panel",bg)
	var box=VBoxContainer.new();add_child(box)
	var top=HBoxContainer.new();box.add_child(top)
	var title=Label.new();title.text="山河图 · 采药外勤" if is_herb else "山河图 · 本图练功";title.add_theme_color_override("font_color",Color("#f6d98c"));title.size_flags_horizontal=SIZE_EXPAND_FILL;top.add_child(title)
	var x=Button.new();x.text="×";x.tooltip_text="收起练功地点";x.pressed.connect(close);top.add_child(x)
	where.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;where.custom_minimum_size.x=218;box.add_child(where)
	if not is_herb:
		formation.add_item("普通练功 · 双敌",2);formation.add_item("进阶挑战 · 三敌",3);box.add_child(formation)
		formation.tooltip_text="三种不同原身体，沿用普通战单份奖励。并非原服刷怪配置。"
		formation.set_item_disabled(1,not Drill.rules().get("allow_three_enemies",false));formation.item_selected.connect(_select_formation)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_font_size_override("font_size",13);box.add_child(status)
	if is_herb:
		formation.free();formation=null
		ingredient=OptionButton.new();box.add_child(ingredient);ingredient.name="ForageMaterial"
		for item in preload("res://game/alchemy.gd").HERBS:
			ingredient.add_item("%s (%s)"%[preload("res://game/alchemy.gd").herb_name(item),item]);ingredient.set_item_metadata(ingredient.item_count-1,item)
		ingredient.item_selected.connect(func(_i):_begin_plan())
	walk.text="走到采药点" if is_herb else "走到练功点";walk.pressed.connect(_go);box.add_child(walk)
	fight.text="开始采药战" if is_herb else "开始本图斗法";fight.pressed.connect(_fight);box.add_child(fight)
	position=Vector2(maxf(4,w.size.x-245),maxf(12,w.size.y*.32));custom_minimum_size.x=234
	if is_herb:
		resized.connect(_place_herb);w.resized.connect(_place_herb);_place_herb.call_deferred()
	walk.disabled=true;fight.disabled=true;where.text="查找本图可达地点…";status.text="正在读取本机资源。"
	_begin_plan()
func _place_herb():
	if not is_instance_valid(world):return
	var good=world.size.y-65.0-size.y>=278.0
	position=Vector2(maxf(4.0,world.size.x-maxf(234.0,size.x)-(12.0 if good else 204.0)),278.0 if good else maxf(6.0,world.size.y-67.0-size.y))
func _select_formation(i:int):
	if is_herb or plan==null or not _alive() or i<0 or i>=formation.item_count or formation.is_item_disabled(i):return
	_begin_plan()
func _begin_plan():
	set_process(true);order_walk=false;ready_caption="";walk.disabled=true;fight.disabled=true
	if is_herb:
		plan=preload("res://game/herb_forage.gd").new()
		if not plan.begin_harvest(host.source,host.supplement,world,host.profile,str(ingredient.get_item_metadata(ingredient.selected))):_failed();return
	else:
		plan=Drill.new()
		if not plan.begin_walk(host.source,host.supplement,world,int(host.profile.get("level",1)),int(host.profile.get("wins",0)),formation.get_selected_id()):_failed();return
	var p:Dictionary=plan.site;var c:Vector2i=p.cell
	where.text="%s　(%d, %d)"%[p.name,c.x,c.y]
	status.text="正在核对原图与可出场的幻兽。"
func _alive()->bool:
	if not is_instance_valid(host) or host.screen!="world" or host.training or host.block_save or not host.scan_result.get("ok",false) or host.world_view!=world or not is_instance_valid(world):return false
	var st=world.state()
	return st.external and not st.tour and not st.engaged and st.map==id and st.known_travel_domain==plan.bound_domain and host.source==plan.root_path and host.supplement==plan.extra_path and not role.is_empty() and Role.get_role(host.profile)==role
func can_start()->bool:
	if plan==null or not _alive() or not is_visible_in_tree() or not order_walk or plan.phase!="ready":return false
	var st=world.state();var cell:Vector2i=plan.site.cell
	return st.steps_left==0 and st.cell==[cell.x,cell.y] and (not is_herb or plan.check_harvest(host.profile).ok)
func _process(_dt):
	if plan==null:return
	if not _alive():close();return
	if plan.phase=="failed":_failed();return
	if plan.phase!="ready":plan.step()
	if plan.phase=="failed":_failed();return
	if plan.phase!="ready":return
	walk.disabled=false;fight.disabled=not can_start()
	if ready_caption.is_empty():
		var row=plan.site
		var origin="原路标；推荐 %s–%s 级"%[row.low,row.high] if row.has("low") else "单机地点，非原服刷怪点"
		var names=[];for k in plan.ids:names.append(plan.pool.rows[k].name)
		ready_caption="%s\n本机对手：%s\n"%[origin,"、".join(names)] if not is_herb else "对手：%s\n"%"、".join(names)
	var note="到点后可主动开战。" if order_walk else "先步行到地点。"
	if not fight.disabled:note="已到达，可开战。"
	if is_herb:
		var offer=plan.check_harvest(host.profile)
		status.text=("原区原草药怪" if plan.native_site else "单机练习点，非原服产地")+"\n"+ready_caption+note+"\n"+str(offer.message)+" 仅发药材，无普通战奖励。"
	else:status.text=ready_caption+note+" 每胜按普通战结算。"
func _go():
	if not _alive() or plan.phase!="ready":return
	order_walk=world.move_to_cell(plan.site.cell,false,false)
	if not order_walk:status.text="现在不能步行到此处。"
func _fight():
	if not can_start():return
	if not host.start_wild_drill(plan) and is_instance_valid(self):_failed()
func _failed():
	walk.disabled=true;fight.disabled=true;status.text=plan.why if plan.why!="" else "当前不能开战。";set_process(false)
func close():
	hide();queue_free()
