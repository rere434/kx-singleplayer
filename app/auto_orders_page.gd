extends ConfirmationDialog
## Draw the actual original Fight_AutoAttackBG skin (人物指令／幻兽指令).
## Its checkboxes/radio outlines have no labels in the texture. Categories
## remain unproven; an independent right-side chooser uses verified wild types.
signal applied(orders:Dictionary)
signal capture_applied(types:Array)
const AutoCap=preload("res://game/auto_capture_policy.gd")
var capture_draft=[]
var capture_checks={}
const Orders=preload("res://game/auto_orders.gd")
const Reader=preload("res://world/source_reader.gd")
const Choice=preload("res://app/source_skill_option.gd")
const Detail=preload("res://app/auto_order_detail.gd")
var command_art=preload("res://app/art/skill_command_art.gd").new()
var sim
var draft={}
var actor_pickers={}
var skill_pickers={}
var labels={}
var mode_btns={}
var heading={}
var original_skin=false
var background:TextureRect
func skin(src:String)->Texture2D:
	var r=Reader.new();r.open(src)
	var rel=r._ani("ani/Control.Ani").get("fight_autoattackbg","")
	if str(rel)!="data/interface/fight/autoattacksetupbg.dds":return null
	var b=r._bytes(rel,1048576);if b.size()<128 or b.slice(0,4).get_string_from_ascii()!="DDS " or b.decode_u32(12)>1024 or b.decode_u32(16)>1024:return null
	var im=Image.new()
	if im.load_dds_from_buffer(b)!=OK or (im.is_compressed() and im.decompress()!=OK) or not im.get_used_rect().has_area():return null
	return ImageTexture.create_from_image(im.get_region(im.get_used_rect()))
func text_at(parent:Control,t:String,at:Vector2,sz:=13,col:=Color.WHITE)->Label:
	var n=Label.new();n.text=t;n.add_theme_font_size_override("font_size",sz);n.add_theme_color_override("font_color",col);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(n);n.position=at;return n
func setup(source:String,combat,previous:Dictionary,capture_catalog:Dictionary={},previous_capture:Array=[]):
	sim=combat;draft=Orders.clean(sim,previous);command_art.setup(source);name="AutoOrdersDialog";title="自动攻击设置 · 本机";ok_button_text="确认指令";cancel_button_text="取消"
	var box=HBoxContainer.new();add_child(box)
	var left=Control.new();left.custom_minimum_size=Vector2(193,458);box.add_child(left)
	background=TextureRect.new();background.name="OriginalAutoAttackSetup";background.texture=skin(source);original_skin=background.texture!=null;background.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;background.mouse_filter=Control.MOUSE_FILTER_IGNORE;left.add_child(background);background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not original_skin:
		var panel=Panel.new();left.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		text_at(left,"自动攻击设置",Vector2(30,9),18);text_at(left,"人物指令",Vector2(55,39),16);text_at(left,"捕捉设置（未接）",Vector2(11,64));text_at(left,"攻击方式",Vector2(11,168));text_at(left,"幻兽指令",Vector2(55,285),16);text_at(left,"攻击方式",Vector2(11,314))
	for i in 4:text_at(left,["蛋宠","水晶","红宠","宝宝"][i]+" · 原分类待证",Vector2(42,83+i*20),12,Color("#e2e9cd"))
	for kind in ["hero","pet"]:
		mode_btns[kind]=[]
		var ys=[190,211,232,253] if kind=="hero" else [335,356,377,398]
		for i in Orders.MODES.size():
			var b=Button.new();b.flat=true;b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.text=["灵活指令","普通攻击","选择法术","防御"][i];b.position=Vector2(22,ys[i]);b.size=Vector2(160,20)
			b.add_theme_font_size_override("font_size",12);b.pressed.connect(_choose_mode.bind(kind,Orders.MODES[i]));left.add_child(b);mode_btns[kind].append(b)
	# Original 193×458 skin stays fixed. The independent preference side scrolls
	# when there are wrapped descriptions or many capture species; they must not
	# push the actual confirm/cancel controls below the user's viewport.
	var right_scroll=ScrollContainer.new();right_scroll.name="AutoOrderChoicesScroll";right_scroll.custom_minimum_size.x=300;right_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;right_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;right_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;box.add_child(right_scroll)
	var right=VBoxContainer.new();right.size_flags_horizontal=Control.SIZE_EXPAND_FILL;right_scroll.add_child(right)
	var note=Label.new();note.text=("原设置底板已载入。" if original_skin else "缺原设置底板，使用明确单机窗。")+"\n选择本场真实人物/幻兽和其指令；本次运行同档记住，原存档不变。";note.custom_minimum_size.x=270;note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(note)
	for kind in ["hero","pet"]:
		right.add_child(HSeparator.new());var h=Label.new();h.text="人物指令" if kind=="hero" else "幻兽指令";right.add_child(h)
		var pick=Choice.new();pick.fit_to_longest_item=false;pick.clip_text=true;pick.name="AutoActor_"+kind;right.add_child(pick);actor_pickers[kind]=pick
		for u in sim.units.values():
			if Orders.actor_key(u)!="" and str(u.id).begins_with(kind):
				pick.add_item(str(u.name));pick.set_item_metadata(pick.item_count-1,u.id);pick.bind_item_detail(pick.item_count-1,Detail.subject(u))
		if pick.item_count==0:pick.add_item("本场无此类实际单位");pick.bind_item_detail(0,Detail.subject({}));pick.disabled=true
		else:pick.select(0)
		pick.refresh_selected_detail()
		var sp=Choice.new();sp.fit_to_longest_item=false;sp.clip_text=true;sp.name="AutoSkill_"+kind;right.add_child(sp);skill_pickers[kind]=sp
		var lab=Label.new();lab.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(lab);labels[kind]=lab
		pick.item_selected.connect(func(_i):_refresh(kind))
		sp.item_selected.connect(func(_i):_choose_mode(kind,"skill"))
		_refresh(kind)
	right.add_child(HSeparator.new())
	if not capture_catalog.is_empty():
		var cap=Label.new();cap.text="本场已核野宠 · 选择才自动捕捉";right.add_child(cap)
		var cfg=AutoCap.settings()
		for id in capture_catalog:
			var cb=CheckBox.new();cb.name="AutoCatch_"+str(id);cb.text=str(capture_catalog[id]);cb.button_pressed=id in previous_capture;right.add_child(cb);capture_checks[id]=cb
			if cb.button_pressed:capture_draft.append(id)
			cb.toggled.connect(func(on):
				if on and not id in capture_draft:capture_draft.append(id)
				if not on:capture_draft.erase(id))
		var info=Label.new();info.text="主角优先尝试勾选种类；最低实际成功率 %.2f%%、每场最多 %d 次。只用已有捕捉权限，失败实际占回合，写档失败暂停。"%[float(cfg.get("min_chance_bp",4500))/100.,int(cfg.get("max_attempts",3))];info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(info)
	var hint=Label.new();hint.text="自定义指令以实际合法目标/法力执行，不能放则普攻。不自动消耗药品。选自定义后最多自动 "+str(Orders.rules().get("round_limit",25))+" 回合。";hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;right.add_child(hint)
	confirmed.connect(func():applied.emit(draft.duplicate(true));capture_applied.emit(capture_draft.duplicate()))
func current(kind:String)->Dictionary:
	var p=actor_pickers[kind]
	if p.selected<0 or p.disabled:return {}
	return sim.units.get(str(p.get_item_metadata(p.selected)),{})
func _refresh(kind:String):
	var u=current(kind);var sp=skill_pickers[kind];sp.clear_details();sp.clear()
	var rec=draft.get(Orders.actor_key(u),{"mode":"smart","skill":""});var display_rows={}
	var opts=Orders.options(sim,u,display_rows) if not u.is_empty() else []
	for o in opts:
		var pic=command_art.lookup(o.id,0)
		sp.add_item(o.name);var i=sp.item_count-1;sp.set_item_metadata(i,o.id);sp.bind_item_detail(i,Detail.skill(display_rows.get(o.id,{}),o.id,u,pic))
		if pic!=null:sp.set_item_icon(i,pic)
	if sp.item_count==0:sp.add_item("没有已学可选招式");sp.bind_item_detail(0,Detail.skill({},"",u));sp.disabled=true
	else:
		sp.disabled=false
		for i in sp.item_count:
			if sp.get_item_metadata(i)==rec.skill:sp.select(i);break
	sp.refresh_selected_detail()
	for i in mode_btns[kind].size():
		var b=mode_btns[kind][i];b.text=("● " if rec.mode==Orders.MODES[i] else "　 ")+["灵活指令","普通攻击","选择法术","防御"][i];b.disabled=u.is_empty() or (i==2 and sp.disabled)
	labels[kind].text="灵活指令：既有本机AI" if rec.mode=="smart" else ("选择法术：实际可用时施放" if rec.mode=="skill" else ("普通攻击" if rec.mode=="attack" else "守势防御"))
func _choose_mode(kind:String,mode:String):
	var u=current(kind);var k=Orders.actor_key(u)
	if k=="":return
	var sp=skill_pickers[kind];var skill=""
	if mode=="skill":
		if sp.disabled or sp.selected<0:return
		skill=str(sp.get_item_metadata(sp.selected))
	if mode=="smart":draft.erase(k)
	else:draft[k]={"mode":mode,"skill":skill}
	_refresh(kind)
