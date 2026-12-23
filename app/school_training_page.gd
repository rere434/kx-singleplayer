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
var yes:Button
var no:Button
var board:TextureRect
var skill_node:Button
var tabs={}
var tex_cache={}
var ini_layers={}
func label(parent:Control,value:String,sz:int,ink:Color=Color("#eadfc7"))->Label:
	var q=Label.new();q.text=value;q.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;q.add_theme_font_size_override("font_size",sz);q.add_theme_color_override("font_color",ink);parent.add_child(q);return q
func button(parent:Control,value:String,cb:Callable)->Button:
	var q=Button.new();q.text=value;q.pressed.connect(cb);q.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;parent.add_child(q);return q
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
	p=profile;var approved=model.load_source(asset_root);token=0
	for n in get_children():remove_child(n);n.queue_free()
	pick="200022";tex_cache={};ini_layers={};tabs={};add_theme_constant_override("separation",7)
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
			ini_layers.merge(model.sections(ascii_lines,keys if i==0 else Model.IDS))
	var sc=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc)
	var body=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sc.add_child(body);who=label(body,"",15,Color("#deceb1"))
	var row=HBoxContainer.new();row.add_theme_constant_override("separation",14);body.add_child(row)
	var l=panel(row,"#26384a");var frame=CenterContainer.new();l.add_child(frame)
	var viewport=Control.new();viewport.custom_minimum_size=Vector2(268,306);frame.add_child(viewport)
	board=TextureRect.new();board.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;board.stretch_mode=TextureRect.STRETCH_SCALE;board.mouse_filter=Control.MOUSE_FILTER_IGNORE;board.size=viewport.custom_minimum_size;viewport.add_child(board)
	skill_node=button(viewport,"",func():lesson(pick));skill_node.expand_icon=true;skill_node.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;skill_node.size=Vector2(40,40)
	var tabs_row=HBoxContainer.new();l.add_child(tabs_row)
	for key in ["200005","200022"]:
		var b=button(tabs_row,"辅助系" if key=="200005" else "治疗系",lesson.bind(key));b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tabs[key]=b
		var texture=skin_for("Skill_AssistantDepBtn" if key=="200005" else "Skill_CureDepBtn")
		if texture:
			b.add_theme_stylebox_override("normal",_style_tex(texture));b.add_theme_color_override("font_color",Color.TRANSPARENT)
	var rr=panel(row,"#393039");rr.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title=label(rr,"",25,Color("#ffe1a0"));desc=label(rr,"",18);source_line=label(rr,"",14,Color("#c2bda9"))
	status=label(rr,"先选择法术，再确认学习。",15,Color("#c1e4ec"))
	var buttons=HBoxContainer.new();rr.add_child(buttons);btn=button(buttons,"预览修习",preview);yes=button(buttons,"确认修习",commit);no=button(buttons,"取消",cancel)
	label(body,"两项心法开放到二阶；其他格和更高阶未实装。树底板为本机原图，其他格只是原背景，不代表已开放整棵技能树。",13)
	lesson(pick);return approved
func _style_tex(texture:Texture2D)->StyleBoxTexture:
	var st=StyleBoxTexture.new();st.texture=texture;st.set_content_margin_all(2);return st
func lesson(id:String):
	model.cancel();token=0;pick=id;status.text="选择了"+str(model.rows[pick].name);refresh()
func refresh():
	var r:Dictionary=model.rows[pick];var known=model.read(p);var got:bool=known.ok and known.known.has(pick)
	var ident=model.identity(p)
	who.text=("蓬莱门人" if ident=="penglai" else ("旧档 · 本机旁听，不改门派" if ident=="auditor" else "其他门派 · 仅可查看"))+"　│　第一主角 Lv.%d　│　银两 %d"%[p.get("level",0),p.get("gold",0)]
	board.texture=skin_for("Skill_2-1BG" if pick=="200005" else "Skill_2-2BG")
	skill_node.icon=skin_for(pick);skill_node.text=r.name.left(1) if skill_node.icon==null else "";skill_node.tooltip_text=r.name;# SkillTreeUI Pic=(73,90,423,489); original 0-based Pos16/26 -> (93,306)/(295,509).
	var screen_pos=Vector2(93,306) if pick=="200005" else Vector2(295,509)
	skill_node.position=(screen_pos-Vector2(73,90))*Vector2(268./423.,306./489.)
	var tier=int(known.known.get(pick,0)) if known.ok else 0
	var can_show=got and model.second.has(pick) and ident=="penglai"
	var current=r if tier<2 else model.second.get(pick,{})
	if can_show:r=model.second[pick]
	title.text="%s　%s"%[r.name,["Ⅰ　未习得","Ⅰ　已习得","Ⅱ　已习得"][clampi(tier,0,2)]]
	desc.text=("现在：%s\n"%current.get("description","对应资料缺失；不以一级代替。") if got else "")+("下一阶：" if tier==1 and can_show else "")+"人物 %d 级　·　耗法 %d\n%s"%[r.level,r.cost,r.description]
	btn.text="预览升阶" if got else "预览修习";yes.text="确认升阶" if got else "确认修习"
	source_line.text="原树记录：Money %d / EMoney %d / NeedExp %d。字段不折算为银两。\n本机传习费：%d 两；确认后写入人物存档。"%[r.source_costs[0],r.source_costs[1],r.source_costs[2],(model.fees2.get(pick,0) if can_show else model.cfg.fees[pick])]
	if can_show:source_line.text+=("\n前置：%s一级。"%r.name if tier==1 else "\n本次已学；三级暂未开放。")
	if can_show and model.fees2.is_empty():source_line.text="原树的需求字段不折算为银两；本机升阶已关闭或费用无效。"
	if got and ident=="penglai" and not model.second.has(pick):
		source_line.text=model.second_status
		if tier==2:desc.text="档内已学二阶；当前缺配套原资料，暂不可施放。不会用一级替代。"
	btn.visible=token==0;yes.visible=token!=0;no.visible=token!=0
	var chk=model.check(p,pick);btn.disabled=not chk.ok
	if not chk.ok:status.text=chk.message
func preview():
	var r=model.quote(p,pick);token=int(r.get("token",0));status.text=r.message;refresh()
func cancel():
	model.cancel();token=0;refresh();status.text="已取消，未扣费。"
func commit():
	var r=model.commit(p,token,persist_profile);token=0;refresh();status.text=r.message
	if r.ok:changed.emit()
