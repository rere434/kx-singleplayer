extends "res://app/school_training_page.gd"
## Reuses the checked character/confirmation widgets but never assumes an original node
## position when local table coordinates are absent/outside the visible background.
const Extra=preload("res://game/martial_school.gd")
const Birth=preload("res://game/role_creation.gd")
var faction=0
var illustrations:Dictionary={}
var prerequisite_line:Label
var auxiliary_line:Label
func setup(profile:Dictionary,asset_root:String)->Dictionary:
	p=profile;var a=Birth.get_role(p);faction=int(a.get("school_id",0))
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);var head=label(top,"门 派 心 法　/　"+str(Extra.SCHOOL_NAMES.get(faction,"未接入")),23,Color("#ffddad"));head.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button(top,return_caption,func():model.cancel();back_requested.emit())
	if not faction in Extra.COURSES:label(self,"没有可用的本门课程。",18);return {"ok":false,"message":"门派不符"}
	model=Extra.new().setup_school(faction);var ok=model.load_source(asset_root)
	if not ok.ok:label(self,ok.message,18);return ok
	var ids=model.course_ids();pick=ids[0];var key="Skill_%d-%dBG"%[faction,model.rows[pick].page]
	for d in [["Control.Ani",[key]],["Magic.Ani",ids]]:
		var fp=model.db._safe_file(["ani",d[0]]);var f=FileAccess.open(fp,FileAccess.READ) if fp!="" else null
		if f and f.get_length()<3*1024*1024:ini_layers.merge(model.sections(f.get_buffer(f.get_length()).get_string_from_ascii(),d[1]))
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc)
	var stack=VBoxContainer.new();stack.size_flags_horizontal=SIZE_EXPAND_FILL;sc.add_child(stack)
	who=label(stack,"",16,Color("#deceb1"))
	var body=HBoxContainer.new();body.add_theme_constant_override("separation",12);stack.add_child(body)
	var left=panel(body,"#26384a");var center=CenterContainer.new();left.add_child(center)
	var frame=Control.new();frame.custom_minimum_size=Vector2(228,262);center.add_child(frame)
	board=TextureRect.new();board.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;board.stretch_mode=TextureRect.STRETCH_SCALE;board.size=frame.custom_minimum_size;board.texture=skin_for(key);board.mouse_filter=Control.MOUSE_FILTER_IGNORE;frame.add_child(board)
	if faction in [3,4,5] and board.texture!=null:
		var q=tree_point(model.rows[pick],key)
		if q!=Vector2(-1,-1):
			skill_node=button(frame,"",lesson.bind(pick));skill_node.name="SourceSlot";skill_node.icon=skin_for(pick);skill_node.expand_icon=true;skill_node.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;skill_node.size=Vector2(32,32);skill_node.position=q*frame.custom_minimum_size;skill_node.tooltip_text=model.rows[pick].name
			if skill_node.icon==null:skill_node.text=model.rows[pick].name.left(1)
	label(left,"原术树底板　·　入门课程另列",12,Color("#d7c9ad"))
	if not board.texture:label(left,"本机缺本门底板，不借用别派图。",12)
	for i in ids:
		var b=button(left,model.rows[i].name,lesson.bind(i));b.icon=skin_for(i);b.add_theme_constant_override("icon_max_width",32);tabs[i]=b
	var right=panel(body,"#38303a");right.get_parent().size_flags_horizontal=SIZE_EXPAND_FILL
	title=label(right,"",24,Color("#ffe6ab"));desc=label(right,"",17);prerequisite_line=label(right,"",15,Color("#f6d589"));auxiliary_line=label(right,"",14,Color("#d0c7b3"));source_line=label(right,"",13,Color("#c6c7bd"));status=label(right,"",15,Color("#c1e4ec"))
	var actions=HBoxContainer.new();right.add_child(actions);btn=button(actions,"预览修习",preview);yes=button(actions,"确认修习",commit);no=button(actions,"取消",cancel)
	label(stack,"本机开放%d项本门术法。只开放有连续原表证据的阶数；其他格不代表可学。"%ids.size(),12)
	lesson(pick);return ok
func refresh():
	var r=model.rows[pick];var v=model.read(p);var known=v.ok and v.known.has(pick)
	who.text="%s　·　%s门人　｜　Lv.%d　｜　银两 %d"%[p.created_role.name,Extra.SCHOOL_NAMES[faction],p.level,p.gold]
	title.text=r.name+"　Ⅰ　"+("已习得" if known else "未习得")
	desc.text="学习等级 %d　·　耗法 %d\n%s"%[r.level,r.cost,r.description]
	prerequisite_line.text="无前置课程" if r.prerequisite=="" else "前置："+str(model.rows[r.prerequisite].name)+" I"+("（已学）" if v.ok and v.known.has(r.prerequisite) else "（未学）")
	auxiliary_line.text="" if pick!="600008" else "本机算法：扣%s生命的10%%；休整时所受直接伤害额外+%d%%。"%["当前" if model.cfg.life_basis=="current" else "最大",model.cfg.fatigue_extra_pct]
	source_line.text="传习费：本机银两 %d（非原价）。\n原树记录 Money %d / EMoney %d / NeedExp %d，不据此扣费。"%[model.cfg.fees[pick],r.source_costs[0],r.source_costs[1],r.source_costs[2]]
	if faction in [1,3,4,6] and known:
		var tier=int(v.known[pick]);var now=model.rank_row(pick,tier);var nxt=model.rank_row(pick,tier+1)
		title.text=r.name+"　当前%d阶"%tier
		desc.text="当前%d阶：%s"%[tier,now.get("description","本版资料不全，不能施放。")]
		if not nxt.is_empty():
			desc.text+="\n下一阶：人物%d级，耗法%d。%s"%[nxt.level,nxt.cost,nxt.description]
			var fee=model.rank_catalog.fee(pick,tier+1)
			source_line.text="下一阶：%s；原树 Money %d / EMoney %d / NeedExp %d，不折算为银两。"%[("%d两本机传习银"%fee) if fee>=0 else "升级费用关闭",nxt.source_costs[0],nxt.source_costs[1],nxt.source_costs[2]]
		else:
			source_line.text="本机已核实最高%d阶。"%model.rank_catalog.limit.get(pick,1)
			if faction in [3,4]:source_line.text+=str(model.rank_catalog.gap.get(pick,""))
		btn.text="预览升阶";yes.text="确认升阶"
	else:btn.text="预览修习";yes.text="确认修习"
	btn.visible=token==0;yes.visible=token!=0;no.visible=token!=0
	var q=model.check(p,pick);btn.disabled=not q.ok
	if not q.ok:status.text=q.message

## Match just the original slot read from the confirmed school/page. Unresolved slots get no clickable overlay.
func tree_point(row:Dictionary,key:String)->Vector2:
	var fn=model.db._safe_file(["ini","SkillTreeUI.ini"])
	var source=model.text(fn) if fn!="" else ""
	var expected="[%d-%d]"%[faction,row.page];var on=false;var pic=false;var bg=false;var entries=[]
	for l in source.split("\n",false):
		var s=l.strip_edges()
		if s=="Pic=73,90,423,489":pic=true
		if s.begins_with("["):
			if on:break
			on=(s==expected);continue
		if not on:continue
		if s=="Bk=423,484,"+key:bg=true
		if not s.begins_with("("):continue
		for pair in s.split(" ",false):
			if not pair.begins_with("(") or not pair.ends_with(")"):return Vector2(-1,-1)
			var vals=pair.substr(1,pair.length()-2).split(",")
			if vals.size()!=2 or not vals[0].is_valid_int() or not vals[1].is_valid_int():return Vector2(-1,-1)
			entries.append(Vector2i(int(vals[0]),int(vals[1])))
	if not pic or not bg or row.pos<0 or row.pos>=entries.size():return Vector2(-1,-1)
	var pos=Vector2(entries[row.pos])-Vector2(73,90)
	if pos.x<0 or pos.y<0 or pos.x>363 or pos.y>429:return Vector2(-1,-1)
	return pos/Vector2(423,489)
