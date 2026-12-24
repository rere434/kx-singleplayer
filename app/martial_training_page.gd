extends "res://app/school_training_page.gd"
## Reuses the checked character/confirmation widgets but never assumes an original node
## position when local table coordinates are absent/outside the visible background.
const Extra=preload("res://game/martial_school.gd")
const Birth=preload("res://game/role_creation.gd")
var faction=0
var illustrations:Dictionary={}
var prerequisite_line:Label
var auxiliary_line:Label
var board_nodes={}
var board_frame:Control
var board_caption:Label
func setup(profile:Dictionary,asset_root:String)->Dictionary:
	p=profile;var a=Birth.get_role(p);faction=int(a.get("school_id",0))
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	var top=HBoxContainer.new();add_child(top);var head=label(top,"门 派 心 法　/　"+str(Extra.SCHOOL_NAMES.get(faction,"未接入")),23,Color("#ffddad"));head.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button(top,return_caption,func():model.cancel();back_requested.emit())
	if not faction in Extra.COURSES:label(self,"没有可用的本门课程。",18);return {"ok":false,"message":"门派不符"}
	model=Extra.new().setup_school(faction);var ok=model.load_source(asset_root)
	if not ok.ok:label(self,ok.message,18);return ok
	var ids=model.visible_ids();pick=ids[0];var key="Skill_%d-%dBG"%[faction,model.rows[pick].page]
	var page_keys=[]
	for id in ids:
		if id in ["300078","400050"]:continue
		var page_key="Skill_%d-%dBG"%[faction,model.rows[id].page]
		if not page_key in page_keys:page_keys.append(page_key)
	for d in [["Control.Ani",page_keys],["Magic.Ani",ids]]:
		var fp=model.db._safe_file(["ani",d[0]]);var f=FileAccess.open(fp,FileAccess.READ) if fp!="" else null
		if f and f.get_length()<3*1024*1024:ini_layers.merge(model.sections(f.get_buffer(f.get_length()).get_string_from_ascii(),d[1]))
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc)
	var stack=VBoxContainer.new();stack.size_flags_horizontal=SIZE_EXPAND_FILL;sc.add_child(stack)
	who=label(stack,"",16,Color("#deceb1"))
	if faction==5 and model.immortal_damage.frozen.get("rainbow_mode")=="strict" and str(model.immortal_damage.gap.get("500056","")).contains("strict"):
		label(stack,"长虹贯日：原明确两版效果冲突，严格模式未开放。可在本机参数选「官网直接三目标」；不混入旧五位燃烧。",13,Color("#f6d589"))
	if faction==6 and model.immortal_demon.frozen.get("source_mode")=="strict":
		label(stack,"天魔附体：原地仙8阶/固定4回合与历史官网及原说明冲突。严格未开放；可明确选实机原状态、现行说明或历史口径，不赋闪躲或改变原身体。",13,Color("#f6d589"))
	var body=HBoxContainer.new();body.add_theme_constant_override("separation",12);stack.add_child(body)
	var left=panel(body,"#26384a");var center=CenterContainer.new();left.add_child(center)
	var frame=Control.new();board_frame=frame;frame.custom_minimum_size=Vector2(228,262);center.add_child(frame)
	board=TextureRect.new();board.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;board.stretch_mode=TextureRect.STRETCH_SCALE;board.size=frame.custom_minimum_size;board.texture=skin_for(key);board.mouse_filter=Control.MOUSE_FILTER_IGNORE;frame.add_child(board)
	if faction in [1,3,4,5,6]:
		for id in ids:
			if id in ["300078","400050"]:continue
			var page_key="Skill_%d-%dBG"%[faction,model.rows[id].page]
			if skin_for(page_key)==null:continue
			var q=tree_point(model.rows[id],page_key)
			if q==Vector2(-1,-1):continue
			var n=course_button(frame,"",lesson.bind(id));n.name="SourceSlot_"+id;n.icon=skin_for(id);n.expand_icon=true;n.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;n.size=Vector2(32,32);n.position=q*frame.custom_minimum_size;n.tooltip_text=model.rows[id].name
			if n.icon==null:n.text=model.rows[id].name.left(1)
			board_nodes[id]=n
	board_caption=label(left,"原术树底板 · 本机核实课程",12,Color("#d7c9ad"))
	_build_course_filter(left)
	for i in ids:
		var b=course_button(left,model.rows[i].name,lesson.bind(i));b.icon=skin_for(i);b.add_theme_constant_override("icon_max_width",32);tabs[i]=b;fallback[i]=b
	var right=panel(body,"#38303a");right.get_parent().size_flags_horizontal=SIZE_EXPAND_FILL
	title=label(right,"",24,Color("#ffe6ab"));desc=label(right,"",17);prerequisite_line=label(right,"",15,Color("#f6d589"));auxiliary_line=label(right,"",14,Color("#d0c7b3"));source_line=label(right,"",13,Color("#c6c7bd"));status=label(right,"",15,Color("#c1e4ec"))
	var actions=HBoxContainer.new();right.add_child(actions);build_learning_action(actions)
	label(stack,"本机开放%d项本门术法。只开放有连续原表证据的阶数；其他格不代表可学。"%ids.size(),12)
	if faction in [3,4,5] and not model.branches.error.is_empty():label(stack,model.branches.error,12)
	if faction in [3,4] and not model.followup.error.is_empty():label(stack,model.followup.error,12)
	if faction==5 and not model.opening.error.is_empty():label(stack,model.opening.error,12)
	if faction==3 and not model.support.error.is_empty():label(stack,model.support.error,12)
	if faction==3 and not model.control.error.is_empty():label(stack,model.control.error,12)
	if faction==3 and not model.family.error.is_empty():label(stack,model.family.error,12)
	if faction==3 and not model.poison.error.is_empty():label(stack,model.poison.error,12)
	if faction==3 and not model.limits.error.is_empty():label(stack,model.limits.error,12)
	if faction in [1,5,6] and not model.assistance.error.is_empty():label(stack,model.assistance.error,12)
	if faction in [4,6] and not model.injury.error.is_empty():label(stack,model.injury.error,12)
	if faction==6 and not model.ghoststep.error.is_empty():label(stack,model.ghoststep.error,12)
	lesson(pick);return ok
func refresh():
	var r=model.rows[pick];var v=model.read(p);var known=v.ok and v.known.has(pick)
	var page_key="Skill_%d-%dBG"%[faction,r.page]
	board.texture=skin_for(page_key);board_caption.text="原术树 · 第%d页"%r.page if board.texture!=null else "本机缺本页原底板；不借其他页"
	for id in board_nodes:board_nodes[id].visible=board.texture!=null and model.rows[id].page==r.page
	skill_node=board_nodes.get(pick)
	if faction in [1,3,4,5,6] and skill_node==null:board_caption.text+="；本术原槽未标定，使用左侧真实图标课程。"
	who.text="%s　·　%s门人　｜　Lv.%d　｜　银两 %d"%[p.created_role.name,Extra.SCHOOL_NAMES[faction],p.level,p.gold]
	title.text=r.name+"　Ⅰ　"+("已习得" if known else "未习得")
	desc.text="学习等级 %d　·　耗法 %d\n%s"%[r.level,r.cost,r.description]
	prerequisite_line.text="无前置课程" if r.prerequisite=="" else "前置："+str(model.rows[r.prerequisite].name)+" I"+("（已学）" if v.ok and v.known.has(r.prerequisite) else "（未学）")
	auxiliary_line.text="" if pick!="600008" else "本机算法：扣%s生命的10%%；休整时所受直接伤害额外+%d%%。"%["当前" if model.cfg.life_basis=="current" else "最大",model.cfg.fatigue_extra_pct]
	if pick=="500011":
		var opening=preload("res://game/wangyue_opening.gd")
		var stars=opening.starter_stars(p)
		var actual=model.rank_row(pick,int(v.known.get(pick,1))) if v.ok else {}
		auxiliary_line.text=("原生宠%d星 · 本机至多%d个目标 · 每名最多%d点" %[stars,opening.target_count(r.opening_targets,stars),int(actual.get("opening_cap",r.opening_cap))] if stars>=0 else "无可核原生宠，战前不触发")+"；每场仅一次，不在主动技能栏。"
		if v.ok and v.known.has(pick) and actual.is_empty():auxiliary_line.text="当前保存阶位缺原版核实，记录保留，本场不触发。"
	if pick=="400020":auxiliary_line.text="原蓄气证据；次回合%s，%s。"%["普攻+130额外点" if r.charge_mode=="extra" else "130基础合计","受控取消" if r.charge_cancel_on_control else "受控延至下一次行动"]
	if pick=="300067":auxiliary_line.text="本机伤害范围：%s；与火云易伤取较高者，不相乘。"%("物理直接攻击" if r.scope=="physical" else "全直接攻击")
	if pick=="300526":auxiliary_line.text="本机：每次行动前%d%%可挣脱；%s；%s。"%[r.sleep_escape_pct,"重施刷新" if r.sleep_refresh else "重施不刷新","有效直接受伤惊醒" if r.sleep_wake_on_damage else "受伤不立即惊醒"]
	if pick=="400050":board.texture=null;board_caption.text="原隐藏槽0/0，无原可见术树位置；独立本机课程，不伪造原格。";auxiliary_line.text="默认严锁。明确本机配置才开放；原默认触发未证。本机费和防御动作倍率抵消百分比可调。";source_line.text="原树 Money=2,000,000（未证原可见修习路径）；当前本机传习费 %d 银。"%model.cfg.fees[pick]
	elif pick=="300078":source_line.text="本机增设独立操练，原练招动作有据，原学习条件未知；首次 %d 银。"%model.cfg.fees[pick];board.texture=null;board_caption.text="不伪造原术树槽位；从左边回魂术进入。"
	else:source_line.text="传习费：本机银两 %d（非原价）。\n原树记录 Money %d / EMoney %d / NeedExp %d，不据此扣费。"%[model.cfg.fees[pick],r.source_costs[0],r.source_costs[1],r.source_costs[2]]
	if model.supports_rank(pick) and known:
		var tier=int(v.known[pick]);var now=model.rank_row(pick,tier);var nxt=model.rank_row(pick,tier+1)
		title.text=r.name+"　当前%d阶"%tier
		desc.text="当前%d阶：%s"%[tier,now.get("description","本版资料不全，不能施放。")]
		if not nxt.is_empty():
			desc.text+="\n下一阶：人物%d级，耗法%d。%s"%[nxt.level,nxt.cost,nxt.description]
			var fee=model.rank_for(pick).fee(pick,tier+1)
			if pick=="300078":source_line.text="下一阶本机独立操练费用 %d 银，非原树定价。"%fee
			else:source_line.text="下一阶：%s；原树 Money %d / EMoney %d / NeedExp %d，不折算为银两。"%[("%d两本机传习银"%fee) if fee>=0 else "升级费用关闭",nxt.source_costs[0],nxt.source_costs[1],nxt.source_costs[2]]
		else:
			source_line.text="本机已核实最高%d阶。"%model.rank_for(pick).limit.get(pick,1)
			if faction in [3,4,5] or pick in ["100007","600007","600003","100003","100708","600001","600006","600004"]:source_line.text+=str(model.rank_for(pick).gap.get(pick,""))
	if pick=="300078":auxiliary_line.text="单机补充的学习等级与银价可调。原收魂将军20星起影响回魂，具体比例原表未给；本机另配，默认不加。不会消耗魂魄或复活第二个单位。"
	if pick in ["600006","400040","500055","300101","300102","300103","400041","500056","600004","100027"]:
		var GP=preload("res://game/god_power.gd");var Credit=preload("res://game/equipment_seal_credit.gd")
		var cfg=GP.settings();var a=GP.authority(p,model.root_dir);var l=GP.ledger(p,a)
		auxiliary_line.text="原需%d法力、%d神力，NeedGod=%d；当前本机仙阶门槛%d。"%[int(r.cost),int(r.gp_cost),int(r.source_needgod),int(r.required_god_rank)]
		auxiliary_line.text+="\n当前实际神力账：%s。"%("%d/%d"%[int(l.gp),int(a.cap)] if not l.is_empty() else "未真实飞升或账未核")
		var c=Credit.ledger(p);source_line.text+="\n原I阶 ClanProffer=180；当前本机共用师门贡献%s，%s。"%[str(Credit.balance(c)) if not c.is_empty() else "异常","默认实际扣除" if not cfg.is_empty() and cfg.consume_contribution else "只验门槛"]
	_set_learning_action(model.check(p,pick),v)

func _refresh_course_details(known:Dictionary)->void:
	super._refresh_course_details(known)
	for id in board_nodes:_bind_course_detail(board_nodes[id],id,known)
func next_fee(id:String,grade:int)->int:
	if grade==1:return int(model.cfg.fees.get(id,-1))
	return model.rank_for(id).fee(id,grade) if model.supports_rank(id) else -1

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
