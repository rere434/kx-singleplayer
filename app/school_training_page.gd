extends VBoxContainer
## Original board backgrounds and icons read only from the player's attached client material.
signal back_requested
signal changed
const Model=preload("res://game/penglai_ranks.gd")
var model=Model.new()
var persist_profile=Callable()
var return_caption="返回背包"
var p:Dictionary={}
var pick="200022"
var token=0
var status:Label
var title:Label
var desc:Label
var source_line:Label
var who:Label
var btn:Button
var confirmation:ConfirmationDialog
var shown_quote:Dictionary={}
var shown_before:Dictionary={}
var committing=false
const Interaction=preload("res://app/interaction_policy.gd")
const CourseSlot=preload("res://app/source_slot_button.gd")
var board:TextureRect
var board_note:Label
var skill_node:Button
var tabs={}
var fallback={}
var course_search:LineEdit
var course_filter:OptionButton
var filter_info:Label
var tex_cache={}
var ini_layers={}
func label(parent:Control,value:String,sz:int,ink:Color=Color("#eadfc7"))->Label:
	var q=Label.new();q.text=value;q.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;q.add_theme_font_size_override("font_size",sz);q.add_theme_color_override("font_color",ink);parent.add_child(q);return q
func button(parent:Control,value:String,cb:Callable)->Button:
	var q=Button.new();q.text=value;q.pressed.connect(cb);q.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;parent.add_child(q);return q
func course_button(parent:Control,value:String,cb:Callable)->Button:
	var q=CourseSlot.new();q.text=value;q.pressed.connect(cb);q.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;parent.add_child(q);return q
func panel(parent:Control,bg:String)->VBoxContainer:
	var n=PanelContainer.new();var skin=StyleBoxFlat.new();skin.bg_color=Color(bg);skin.border_color=Color("#a18865");skin.set_border_width_all(1);skin.set_corner_radius_all(8);skin.set_content_margin_all(13);n.add_theme_stylebox_override("panel",skin);parent.add_child(n);var list=VBoxContainer.new();list.add_theme_constant_override("separation",9);n.add_child(list);return list
func skin_for(k:String)->Texture2D:
	if tex_cache.has(k):return tex_cache[k]
	var map=ini_layers.get(k,{});var rel=str(map.get("Frame0","")).to_lower().replace("\\","/")
	if not (rel.begins_with("data/magic/") or rel.begins_with("data/interface/skill/")) or not rel.ends_with(".dds") or ".." in rel or ":" in rel:return null
	var fp=model.db._safe_file(Array(rel.split("/")));var f=FileAccess.open(fp,FileAccess.READ) if fp!="" else null
	if not f or f.get_length()<128 or f.get_length()>2097152:return null
	var bytes=f.get_buffer(f.get_length())
	if bytes.slice(0,4).get_string_from_ascii()!="DDS " or bytes.decode_u32(12)>1024 or bytes.decode_u32(16)>1024:return null
	var img=Image.new()
	if img.load_dds_from_buffer(bytes)!=OK or (img.is_compressed() and img.decompress()!=OK):return null
	var bounds=img.get_used_rect()
	if bounds.size.x==0 or bounds.size.y==0:return null
	var t=ImageTexture.create_from_image(img.get_region(bounds));tex_cache[k]=t;return t
func setup(profile:Dictionary,asset_root:String)->Dictionary:
	p=profile;var approved=model.load_source(asset_root);token=0;shown_quote={};shown_before={};committing=false
	for n in get_children():remove_child(n);n.queue_free()
	pick="200022";tex_cache={};ini_layers={};tabs={};fallback={};add_theme_constant_override("separation",7)
	var top=HBoxContainer.new();add_child(top);var headline=label(top,"门 派 法 术　/　蓬莱",23,Color("#ffdb9f"));headline.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button(top,return_caption,func():model.cancel();back_requested.emit())
	if not approved.ok:label(self,approved.message,18);return approved
	var keys=["Skill_2-1BG","Skill_2-2BG","Skill_AssistantDepBtn","Skill_CureDepBtn"]
	var paths=[["ani","Control.Ani"],["ani","Magic.Ani"]]
	for i in 2:
		var file=model.db._safe_file(paths[i])
		# The ANI files may include comments in GBK: only section IDs and whitelisted ASCII paths are used.
		var h=FileAccess.open(file,FileAccess.READ) if file!="" else null
		if h and h.get_length()<3*1024*1024:
			var ascii_lines=h.get_buffer(h.get_length()).get_string_from_ascii()
			ini_layers.merge(model.sections(ascii_lines,keys if i==0 else model.visible_ids()))
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc)
	var body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(body);who=label(body,"",15,Color("#deceb1"))
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",14);body.add_child(row)
	var l=panel(row,"#26384a");var frame=CenterContainer.new();l.add_child(frame)
	var viewport=Control.new();viewport.custom_minimum_size=Vector2(268,306);frame.add_child(viewport)
	board=TextureRect.new();board.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;board.stretch_mode=TextureRect.STRETCH_SCALE;board.mouse_filter=Control.MOUSE_FILTER_IGNORE;board.size=viewport.custom_minimum_size;viewport.add_child(board)
	skill_node=course_button(viewport,"",func():lesson(pick));skill_node.expand_icon=true;skill_node.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;skill_node.size=Vector2(40,40)
	var tabs_row=HBoxContainer.new();l.add_child(tabs_row)
	for key in ["200005","200022"]:
		var b=course_button(tabs_row,"辅助系" if key=="200005" else "治疗系",lesson.bind(key));b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tabs[key]=b
		var texture=skin_for("Skill_AssistantDepBtn" if key=="200005" else "Skill_CureDepBtn")
		if texture:
			b.add_theme_stylebox_override("normal",_style_tex(texture));b.add_theme_color_override("font_color",Color.TRANSPARENT)
	board_note=label(l,"",12,Color("#d7c9ad"))
	_build_course_filter(l)
	for id in model.visible_ids():
		if id in Model.IDS:continue
		var b=course_button(l,str(model.rows[id].name),lesson.bind(id));b.icon=skin_for(id);b.add_theme_constant_override("icon_max_width",32);tabs[id]=b;fallback[id]=b
	if not model.support.error.is_empty():label(l,model.support.error,12)
	if not model.recovery.error.is_empty():label(l,model.recovery.error,12)
	if not model.offense.error.is_empty():label(l,model.offense.error,12)
	if not model.family.error.is_empty():label(l,model.family.error,12)
	if not model.limits.error.is_empty():label(l,model.limits.error,12)
	var rr=panel(row,"#393039");rr.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title=label(rr,"",25,Color("#ffe1a0"));desc=label(rr,"",18);source_line=label(rr,"",14,Color("#c2bda9"))
	status=label(rr,"选择法术即可核对实际下一阶。",15,Color("#c1e4ec"))
	var buttons=HBoxContainer.new();rr.add_child(buttons);build_learning_action(buttons)
	label(body,"每阶独立核对原门槛、耗法和效果。来源不齐就在前一阶停止，不借用低阶演出。树底板为本机原图，其他格只是原背景，不代表已开放整棵技能树。",13)
	lesson(pick);return approved
func tree_position(row:Dictionary,key:String)->Vector2:
	var pth=model.db._safe_file(["ini","SkillTreeUI.ini"])
	var source=model.text(pth) if pth!="" else ""
	var expected="[2-%d]"%int(row.page);var on=false;var pic=false;var bg=false;var entries=[]
	for l in source.split("\n",false):
		var s=l.strip_edges()
		if s=="Pic=73,90,423,489":pic=true
		if s.begins_with("["):
			if on:break
			on=s==expected;continue
		if not on:continue
		if s=="Bk=423,484,"+key:bg=true
		if not s.begins_with("("):continue
		for pair in s.split(" ",false):
			if not pair.begins_with("(") or not pair.ends_with(")"):return Vector2(-1,-1)
			var vals=pair.substr(1,pair.length()-2).split(",")
			if vals.size()!=2 or not vals[0].is_valid_int() or not vals[1].is_valid_int():return Vector2(-1,-1)
			entries.append(Vector2i(int(vals[0]),int(vals[1])))
	if not pic or not bg or int(row.pos)<0 or int(row.pos)>=entries.size():return Vector2(-1,-1)
	var q=Vector2(entries[int(row.pos)])
	if q.x<73 or q.y<90 or q.x>436 or q.y>519:return Vector2(-1,-1)
	return q
func _style_tex(texture:Texture2D)->StyleBoxTexture:
	var st=StyleBoxTexture.new();st.texture=texture;st.set_content_margin_all(2);return st
func lesson(id:String):
	if committing:return
	model.cancel();token=0
	if is_instance_valid(confirmation):confirmation.hide()
	pick=id;status.text="选择了"+str(model.rows[pick].name);refresh()
func refresh():
	var r:Dictionary=model.rows[pick];var known=model.read(p);var got:bool=known.ok and known.known.has(pick)
	var ident=model.identity(p)
	who.text=("蓬莱门人" if ident=="penglai" else ("旧档 · 本机旁听，不改门派" if ident=="auditor" else "其他门派 · 仅可查看"))+"　│　第一主角 Lv.%d　│　银两 %d"%[p.get("level",0),p.get("gold",0)]
	var board_key="Skill_2-%dBG"%int(r.page);board.texture=skin_for(board_key)
	skill_node.icon=skin_for(pick);skill_node.text=r.name.left(1) if skill_node.icon==null else "";skill_node.tooltip_text=r.name;# SkillTreeUI Pic=(73,90,423,489); original 0-based Pos16/26 -> (93,306)/(295,509).
	var screen_pos=Vector2(93,306) if pick=="200005" else Vector2(295,509) if pick=="200022" else tree_position(r,board_key)
	skill_node.visible=screen_pos!=Vector2(-1,-1) and board.texture!=null
	if skill_node.visible:skill_node.position=(screen_pos-Vector2(73,90))*Vector2(268./423.,306./489.)
	board_note.text="本机原法术树第%d页"%int(r.page) if skill_node.visible else "本术原槽未标定或底图缺失；从下方真实技能图标选取"

	var tier=int(known.known.get(pick,0)) if known.ok else 0
	var want=1 if not got else tier+1
	var current=model.rank_row(pick,tier) if got else {}
	var next=model.rank_row(pick,want) if ident=="penglai" or not got else {}
	var shown=next if not next.is_empty() else current
	title.text="%s　%s"%[r.name,("已会 %d 阶"%tier) if got else "未习得"]
	desc.text=("当前 %d 阶　%s\n"%[tier,current.get("description","当前源缺资料，不能施放。")] if got else "")
	if not next.is_empty():desc.text+="%s%d阶：人物%d级，耗法%d。\n%s"%["下一阶 " if got else "可习 ",want,next.level,next.cost,next.description]

	var fee=model.tuition(pick,want)
	source_line.text=""
	if not shown.is_empty():source_line.text="原树：Money %d / EMoney %d / NeedExp %d；不折算为银两。"%[shown.source_costs[0],shown.source_costs[1],shown.source_costs[2]]
	if pick in ["200113","200114"] and not shown.is_empty():source_line.text+="\n原地仙6阶/内部16，当前%s：原表%dMP/%dGP；现行采用%dMP/%dGP，%d名友方+%d%%。原I贡献180。"%[shown.source_mode,shown.source_mp,shown.source_gp,shown.cost,shown.gp_cost,shown.targets,shown.percent]
	if pick=="200115" and not shown.is_empty():source_line.text+="\n原表施法耗神力500，一级原表72MP、历史指南140MP；本阶原上限+%d%%，官网+%d%%；当前采用+%d%%。地仙1阶。"%[shown.source_percent,shown.guide_percent,shown.percent]
	if not next.is_empty():
		source_line.text+="\n"+("本机传习费 %d 两。"%fee if fee>=0 else "本机升阶费未启用。")
		if got:source_line.text+=" 须已会%d阶。"%tier
	source_line.text+="\n已核可用最高 %d 阶。"%model.rank_limit(pick)
	if next.is_empty() and pick in ["200020","200024","200032","200007","200083","200640","200082","200009","200010","200011","200041","200113","200114"] and model.rank_limit(pick)<12:source_line.text+=" "+model.rank_problem(pick)
	if shown.get("passive",false):source_line.text+=" 被动：只核实际出征相应种族；不作主动施法，不播放原状态占位。"
	elif not next.is_empty() and int(next.rank)>=3:source_line.text+=" 演出只认本阶；无素材则只结算数值。"
	_set_learning_action(model.check(p,pick),known)

## The only payable control. Selection, hovering, and rendering a quote are pure reads.
func build_learning_action(parent:Control)->void:
	btn=button(parent,"修习",_learn_current);btn.name="LearnNextGrade";btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	confirmation=ConfirmationDialog.new();confirmation.name="SchoolLessonRiskConfirm";confirmation.title="修习确认"
	confirmation.ok_button_text="确认修习";confirmation.cancel_button_text="取消";add_child(confirmation)
	confirmation.confirmed.connect(commit);confirmation.canceled.connect(cancel)
func next_fee(id:String,grade:int)->int:return model.tuition(id,grade)
func _displayed_terms(chk:Dictionary,known:Dictionary)->Dictionary:
	var current=int(known.get("known",{}).get(pick,0))
	var grade=current+1
	var row:Dictionary=model.rank_row(pick,grade)
	var fee=next_fee(pick,grade)
	var contribution=int(row.get("source_contribution",0))
	var tags:Array=[]
	if contribution>0:tags.append("special_contribution")
	# Hidden special course still subject to explicit review even if its local silver is configured low.
	if pick=="400050":tags.append("irreversible")
	var risk=Interaction.review("silver",fee,tags) if fee>=0 else {"confirm":true,"reason":"金额未核实"}
	var valid:bool=chk.get("ok",false) and known.get("ok",false) and fee>=0 and not row.is_empty() and risk.get("valid",false)
	return {"ok":valid,"id":pick,"current":current,"grade":grade,"fee":fee,"contribution":contribution,
		"rank_row":row.duplicate(true),"message":str(chk.get("message","无法核实实际修习条件。")),"risk":risk}
func _set_learning_action(chk:Dictionary,known:Dictionary)->void:
	shown_quote=_displayed_terms(chk,known);shown_before=p.duplicate(true)
	var q=shown_quote
	btn.disabled=not q.ok or token!=0 or committing
	btn.text=("修习 I 阶" if q.current==0 else "升至 %d 阶"%q.grade)
	if q.fee>=0 and not q.rank_row.is_empty():btn.text+=" · %d银"%q.fee
	if q.contribution>0:btn.text+=" · 原贡献%d"%q.contribution
	btn.tooltip_text=q.message
	_refresh_course_details(known)
	if not q.ok:
		status.text=q.message if not chk.get("ok",false) else "实际价格或本阶资料未核实，不扣费。"
	elif token==0:
		status.text=q.message+"
"+("本次另需一次明确确认。" if q.risk.get("confirm",true) else "上方按钮即确认本阶支付；只修习下一阶。")
## Tooltip payload only contains already-loaded facts; no hover code calls quote, changes selection, or pays.
func _bind_course_detail(b,id:String,known:Dictionary)->void:
	if not is_instance_valid(b) or not b.has_method("bind_slot") or not model.rows.has(id):return
	var rank_=int(known.get("known",{}).get(id,0))
	var is_selected:bool=id==pick and shown_quote.get("id","")==id
	var r:Dictionary=shown_quote.get("rank_row",{}) if is_selected else model.rows[id]
	if r.is_empty():r=model.rows[id]
	var lines:Array=[{"label":"已习","value":str(rank_)+"阶" if rank_>0 else "未习","tone":"good" if rank_>0 else "muted"},
		{"label":("下一阶" if is_selected and not shown_quote.rank_row.is_empty() else "原初阶资料"),"value":"Lv.%d · 法力%d"%[int(r.get("level",0)),int(r.get("cost",0))]}]
	var why="选择课程，核对真实下一阶条件。"
	if is_selected:
		if shown_quote.get("ok",false):lines.append({"label":"本机下一阶费","value":"%d银"%shown_quote.fee})
		why=str(shown_quote.get("message",""))
	b.bind_slot({"title":str(model.rows[id].name),"icon":b.icon,"subtitle":"门派课程","rows":lines,"description":str(r.get("description","")),"reason":why,"right_hint":"左键仅选择；学习通过明确价格按钮。"},{"skill_id":id,"learned_rank":rank_})
## This filters only the auxiliary long list; source tree coordinates, actual
## selected lesson and eligibility/quote controls are deliberately untouched.
func _build_course_filter(parent:Control)->void:
	course_search=LineEdit.new();course_search.name="FallbackSkillSearch";course_search.placeholder_text="名称 / 技能ID";course_search.max_length=80;parent.add_child(course_search)
	course_filter=OptionButton.new();course_filter.name="FallbackSkillFilter"
	for text in ["全部列表","已学","未学"]:course_filter.add_item(text)
	parent.add_child(course_filter)
	filter_info=label(parent,"",12,Color("#d7c9ad"))
	course_search.text_changed.connect(func(_s):_apply_course_filter(model.read(p)))
	course_filter.item_selected.connect(func(_i):_apply_course_filter(model.read(p)))
func _apply_course_filter(known:Dictionary)->void:
	if not is_instance_valid(course_search) or not is_instance_valid(course_filter):return
	var query=course_search.text.strip_edges().to_lower();var mode=course_filter.selected;var count=0
	var valid=bool(known.get("ok",false));var learned=known.get("known",{})
	for id in fallback:
		var name_=str(model.rows.get(id,{}).get("name","")).to_lower()
		var text_match=query=="" or str(id).to_lower().contains(query) or name_.contains(query)
		var state_match=mode<=0 or (valid and (learned.has(id) if mode==1 else not learned.has(id)))
		fallback[id].visible=text_match and state_match
		if fallback[id].visible:count+=1
	filter_info.text="列表 %d/%d · 不代表可学；原树不受筛选。"%[count,fallback.size()] if valid or mode<=0 else "当前已学账不可核；不能按已学状态筛选。"
func _refresh_course_details(known:Dictionary)->void:
	_apply_course_filter(known)
	for id in tabs:_bind_course_detail(tabs[id],id,known)
	_bind_course_detail(skill_node,pick,known)
func _fresh_display()->bool:
	if shown_quote.is_empty() or not shown_quote.get("ok",false) or p!=shown_before:return false
	return _displayed_terms(model.check(p,pick),model.read(p))==shown_quote
func _learn_current()->void:
	if committing or token!=0 or btn.disabled:return
	if not _fresh_display():
		model.cancel();token=0;refresh();status.text="实际人物、费用或原资料已变化；请核对新的报价，未扣费。";return
	var q=model.quote(p,pick)
	token=int(q.get("token",0))
	if not q.get("ok",false) or token<=0:
		model.cancel();token=0;refresh();status.text=str(q.get("message","报价失效，未扣费。"));return
	if str(q.get("message",""))!=shown_quote.message:
		model.cancel();token=0;refresh();status.text="实际报价变化，请重新核对；未扣费。";return
	if shown_quote.risk.get("confirm",true):
		btn.disabled=true
		confirmation.dialog_text=q.message+"
"+str(shown_quote.risk.get("reason","本次须明确确认。"))
		confirmation.ok_button_text="确认修习" if shown_quote.current==0 else "确认升阶"
		confirmation.popup_centered(Vector2i(430,180))
		return
	commit()
func cancel()->void:
	model.cancel();token=0
	if is_instance_valid(confirmation):confirmation.hide()
	refresh();status.text="已取消，未扣费。"
func commit()->void:
	if committing or token<=0:return
	if not _fresh_display():
		model.cancel();token=0;refresh();status.text="确认已过期，人物、费用或原资料有变，未扣费。";return
	committing=true
	var confirmed_token=token;token=0
	var r=model.commit(p,confirmed_token,persist_profile)
	committing=false
	refresh();status.text=r.message
	if r.ok:changed.emit()
