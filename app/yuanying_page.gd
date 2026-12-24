extends CenterContainer
signal back_requested
signal ascension_requested
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const Gear=preload("res://game/accessory_catalog.gd")
var profile:Dictionary
var source:String
var writer:Callable
var panel:Control
var status_label:Label
var detail:Label
var values:Label
var awaken:Button
var confirm:ConfirmationDialog
var offer:Dictionary={}
var native_skin=false
var points:Dictionary={}
var increments=[]
var decrements=[]
var fills=[]
var point_offer:Dictionary={}
var point_before:Dictionary={}
var clear_draft:Button
var gear_offer:Dictionary={}
var gear_before:Dictionary={}
var points_labels=[]
var stats_labels=[]
var remain:Label
var pay_points:Button
var slots={}
var facts={}
var gear_choice:ConfirmationDialog
var gear_picker:OptionButton
var gear_hint:Label
var selected_slot=""
var icon_index=""
func put(c:Control,p:Vector2,s:Vector2)->Control:
	panel.add_child(c);c.position=p;c.size=s;return c
func text_(txt:String,p:Vector2,s:Vector2,fs:int=15,dark:bool=false)->Label:
	var l=Label.new();l.text=txt;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",Color("#6c3c20") if dark else Color("#fff0bd"));l.mouse_filter=Control.MOUSE_FILTER_IGNORE;put(l,p,s);return l
func btn(txt:String,p:Vector2,s:Vector2,fn:Callable)->Button:
	var b=Button.new();b.text=txt;put(b,p,s);b.pressed.connect(fn);return b
func art(rel:String,p:Vector2,s:Vector2)->TextureRect:
	var r=TextureRect.new();r.texture=Yuan.texture(source,rel,true);r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;r.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;r.mouse_filter=Control.MOUSE_FILTER_IGNORE;put(r,p,s);return r
func skin_button(b:Button,stem:String):
	var t=Yuan.texture(source,"data/interface/equip/"+stem+"normal.dds",true)
	if t==null:return
	for f in [["normal","normal"],["disabled","unclick"],["hover","emboss"],["pressed","click"]]:
		var k=Yuan.texture(source,"data/interface/equip/"+stem+f[1]+".dds",true)
		var sb=StyleBoxTexture.new();sb.texture=k if k!=null else t;b.add_theme_stylebox_override(f[0],sb)
	for n in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_disabled_color"]:b.add_theme_color_override(n,Color.TRANSPARENT)
func zero():
	points={}
	for k in Dev.FIELDS:points[k]=0
func setup(p:Dictionary,root_path:String,save:Callable):
	profile=p;source=root_path;writer=save;zero()
	facts=Dev.source_facts(source)
	icon_index=Yuan.read(source,"ani/ItemMinIcon.Ani",12*1024*1024).get_string_from_ascii().replace("\r","").to_lower()
	panel=Control.new();panel.custom_minimum_size=Vector2(434,502);add_child(panel)
	var bg=art("data/interface/equip/infantequipbg.dds",Vector2(28,0),Vector2(399,500));native_skin=bg.texture!=null
	art("data/interface/equip/newbornequiptitle.dds",Vector2(166,6),Vector2(124,30))
	btn("人物",Vector2(0,48),Vector2(36,54),func():back_requested.emit())
	var tab=btn("元婴",Vector2(0,109),Vector2(36,54),func():pass);tab.disabled=true
	# Official guide places the circular 渡劫 icon above the lower HUD; use
	# its actual icon for direct access to the qualification page, not an
	# automatic or chance-consuming action. Independent read-only report remains.
	var disaster=btn("晋升挑战",Vector2(0,174),Vector2(42,62),func():ascension_requested.emit())
	disaster.name="OpenFormalAscension";disaster.tooltip_text="直接查看当前真实本机晋升资格与下一步；不自动开始挑战、不扣道具。"
	var preparation=btn("天劫准备",Vector2(0,239),Vector2(42,48),open_disaster)
	preparation.name="OpenDisasterPreparation";preparation.tooltip_text="原件准备详情（独立只读核验）";preparation.add_theme_font_size_override("font_size",11)
	disaster.add_theme_font_size_override("font_size",11)
	var across=Yuan.texture(source,"data/interface/main/acrossbtnnormal.dds",true)
	if across!=null:
		disaster.icon=across;disaster.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;disaster.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		disaster.add_theme_constant_override("icon_max_width",30)
	art("data/playerface/92.dds",Vector2(113,90),Vector2(121,121))
	text_("原元婴头像\n3D体型待取证",Vector2(109,201),Vector2(132,38),12,true)
	# Four existing ordinary jewelry slots are bound; other native template cells stay locked.
	var indices={"charm":Vector2(313,52),"wrist":Vector2(269,152),"ring":Vector2(313,152),"ear":Vector2(269,52)}
	for slot in indices:
		var b=btn(Gear.SLOTS[slot],indices[slot],Vector2(40,40),open_gear.bind(slot));b.name="YuanSlot_"+slot;b.add_theme_font_size_override("font_size",11);b.expand_icon=true;slots[slot]=b
	detail=text_("",Vector2(74,243),Vector2(315,42),13,true)
	status_label=text_("",Vector2(72,284),Vector2(318,24),13,true)
	values=text_("",Vector2(150,306),Vector2(227,112),15,true);values.hide() # actual five individual rows below
	for i in 5:
		var k=Dev.FIELDS[i];var y=306.+i*20.
		stats_labels.append(text_("—",Vector2(149,y),Vector2(104,20),14,true))
		points_labels.append(text_("",Vector2(254,y),Vector2(64,20),13,true))
		var plus=btn("+",Vector2(339,y),Vector2(18,18),change_point.bind(k,1));plus.name="YuanPlus_"+k;plus.tooltip_text=Dev.LABEL[k]+"待加一点";increments.append(plus);skin_button(plus,"addbtn")
		var minus=btn("−",Vector2(361,y),Vector2(18,18),change_point.bind(k,-1));minus.name="YuanMinus_"+k;minus.tooltip_text=Dev.LABEL[k]+"撤回一个尚未确认的点";decrements.append(minus);skin_button(minus,"decreasebtn")
		var full=btn("全",Vector2(382,y),Vector2(23,18),fill_point.bind(k));full.name="YuanFill_"+k;full.tooltip_text="把余下全部点预填此项，仍需确认。";full.add_theme_font_size_override("font_size",11);fills.append(full)
	remain=text_("",Vector2(187,407),Vector2(194,23),13,true)
	awaken=btn("凝结元婴",Vector2(260,442),Vector2(136,35),preview)
	pay_points=btn("确认配点",Vector2(260,442),Vector2(136,35),commit_points);pay_points.name="ConfirmYuanDraft"
	clear_draft=btn("撤回草案",Vector2(176,442),Vector2(81,35),func():zero();refresh());clear_draft.name="ClearYuanDraft"
	btn("返回人物",Vector2(70,442),Vector2(100,35),func():back_requested.emit())
	confirm=ConfirmationDialog.new();confirm.title="凝结元婴";confirm.ok_button_text="确认凝结";confirm.cancel_button_text="取消";add_child(confirm);confirm.confirmed.connect(commit);confirm.canceled.connect(func():offer={})
	gear_choice=ConfirmationDialog.new();gear_choice.title="元婴独立饰品";gear_choice.ok_button_text="确认转移";gear_choice.cancel_button_text="取消"
	var box=VBoxContainer.new();gear_choice.add_child(box);gear_picker=OptionButton.new();gear_picker.custom_minimum_size=Vector2(360,30);box.add_child(gear_picker)
	gear_hint=Label.new();gear_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;gear_hint.custom_minimum_size=Vector2(360,85);box.add_child(gear_hint);gear_picker.item_selected.connect(func(_i):preview_gear_text());add_child(gear_choice);gear_choice.confirmed.connect(commit_gear);gear_choice.canceled.connect(func():gear_offer={};gear_before={})
	refresh()

func icon(id:String)->Texture2D:
	if id.is_empty():return null
	var needle="[item"+id+"]\n";if icon_index.count(needle)!=1:return null
	var tail=icon_index.substr(icon_index.find(needle)+needle.length(),512)
	for l in tail.split("\n"):
		if l.begins_with("["):break
		if l.begins_with("frame0="):
			var rel=l.trim_prefix("frame0=")
			if rel.begins_with("data/itemminicon/") and rel.ends_with(".dds") and not rel.contains("..") and not rel.contains(":"):return Yuan.texture(source,rel)
			break
	return null
func refresh():
	var st=Yuan.status(profile);var cfg=Yuan.policy();var q=Yuan.quote(profile,source);var ready=st.ok and st.get("exists",false) and not cfg.is_empty() and cfg.enabled and Yuan.source_ok(source)
	awaken.disabled=not q.ok;awaken.visible=not st.get("exists",false);pay_points.visible=st.get("exists",false);clear_draft.visible=pay_points.visible
	var dv=Dev.view(st.data) if ready else {"ok":false}
	for s in slots:
		var b=slots[s];var id=str(dv.get("data",{}).get("slots",{}).get(s,""))
		b.icon=icon(id);b.text=Gear.SLOTS[s] if id=="" else (str(facts.get(id,{}).get("szName",id)) if b.icon==null else "")
		b.tooltip_text=("元婴独占："+str(facts.get(id,{}).get("szName",id))) if id!="" else "空槽 · "+Gear.SLOTS[s]
		b.disabled=not ready or not dv.ok
	for i in 5:
		increments[i].disabled=true;decrements[i].disabled=true;fills[i].disabled=true;points_labels[i].text="";stats_labels[i].text="—"
	pay_points.disabled=true;clear_draft.disabled=Dev.sum(points)<=0;remain.text="";point_offer={};point_before={}
	if st.ok and st.get("exists",false):
		var r=st.data;var hero_cap=Yuan.HeroLimit.limit()
		var hero_levels="%d/%d"%[int(profile.level),hero_cap] if hero_cap>0 else "%d（规则无效）"%int(profile.level)
		status_label.text="人物%s级　元婴%d/%d级　经验%d/%d"%[hero_levels,r.level,Yuan.level_cap(profile,source),r.xp,r.basis]
		status_label.tooltip_text=Yuan.HeroLimit.caption()+"；与元婴下一原仙阶成长界限独立。旧超限人物保留原等级。"
		detail.text="辅助→元婴参战。点击装备槽转移饰品；已分配属性点不可洗回。"
		if not ready:detail.text="本机规则或原件暂不可用；原记录保存。";return
		var stat=Yuan.stats(r,cfg,facts);var projected=stat.duplicate()
		if dv.ok and Dev.sum(points)>0 and Dev.sum(points)<=dv.remaining:
			var next=r.duplicate(true);next[Dev.KEY]=dv.data.duplicate(true)
			for k in Dev.FIELDS:next[Dev.KEY].points[k]+=int(points[k])
			projected=Yuan.stats(next,cfg,facts)
		if dv.ok and not dv.data.slots.is_empty() and facts.is_empty():detail.text="本机饰品原表暂缺，装备保留但暂不加成；已分配点不可洗回。"
		if not dv.ok:detail.text=dv.get("message","养成参数不可用。")
		for i in 5:
			var k=Dev.FIELDS[i];var delta=int(projected[k])-int(stat[k]);stats_labels[i].text="%d +%d"%[stat[k],delta] if delta else str(stat[k]);stats_labels[i].tooltip_text="确认后的独立%s：%d"%[Dev.LABEL[k],projected[k]]
			if not dv.ok:continue
			var pending=int(points[k]);var added=int(dv.data.points[k])
			points_labels[i].text="%d（+%d）"%[added,pending] if pending>0 else str(added)
			increments[i].disabled=(Dev.sum(points)>=dv.remaining or Dev.settings().is_empty())
			decrements[i].disabled=pending<=0;fills[i].disabled=increments[i].disabled
		if dv.ok:
			remain.text="可分配 %d 点"%maxi(0,dv.remaining-Dev.sum(points))
			var gifts=dv.data.get(preload("res://game/attribute_draught_facts.gd").KEY,{}).get("used",[]).size()
			remain.tooltip_text="永久属性丹自由点 +%d（自身一次性收据）"%gifts
			var used=Dev.sum(points)
			pay_points.text="确认分配%d点"%used if used>0 else "确认配点"
			pay_points.tooltip_text="确认后写入实际元婴属性；已投入点不可退回。"
			if used>0 and used<=dv.remaining:
				var qpoints=Dev.allocate_preview(r,points)
				if qpoints.get("ok",false):
					point_offer=qpoints;point_before=profile.duplicate(true);pay_points.disabled=false
					detail.text=qpoints.message+" 草案中，未保存。"
	else:
		var cap=Yuan.HeroLimit.limit()
		status_label.text="人物%d/%d级 ｜ 元婴尚未形成"%[int(profile.level),cap] if cap>0 else "人物%d级 ｜ 成长规则无效"%int(profile.level)
		status_label.tooltip_text=Yuan.HeroLimit.caption();detail.text=q.message
func change_point(k:String,amount:int):
	var st=Yuan.status(profile)
	if not st.ok or not st.get("exists",false) or not points.has(k):return
	var dv=Dev.view(st.data)
	if not dv.ok:return
	if amount==1 and Dev.sum(points)<dv.remaining:points[k]+=1
	elif amount==-1 and int(points[k])>0:points[k]-=1
	refresh()
func fill_point(k:String)->void:
	var st=Yuan.status(profile)
	if not st.ok or not st.get("exists",false) or not points.has(k):return
	var dv=Dev.view(st.data)
	if not dv.ok:return
	points[k]+=maxi(0,int(dv.remaining)-Dev.sum(points));refresh()
func preview():
	offer=Yuan.quote(profile,source);if not offer.ok:return
	confirm.title="凝结元婴";confirm.ok_button_text="确认凝结"
	confirm.dialog_text=offer.message+"\n只授予独立等级和原头像，不绑定尚未证实的3D形态。"
	confirm.popup_centered(Vector2i(430,160))
func commit_points()->void:
	if pay_points.disabled or point_offer.is_empty():return
	var current=Yuan.development_request(profile,source,"points",points)
	if profile!=point_before or not current.get("ok",false) or current!=point_offer:
		refresh();detail.text="草案或原资料已变化，请核对最新数值再确认；未写档。";return
	offer=point_offer.duplicate(true);commit()
func open_gear(slot:String):
	var st=Yuan.status(profile);if not st.ok or not st.get("exists",false):return
	var dv=Dev.view(st.data);if not dv.ok:return
	gear_offer={};gear_before={};selected_slot=slot;gear_choice.title="元婴 · "+Gear.SLOTS[slot];gear_picker.clear()
	var old=str(dv.data.slots.get(slot,""))
	gear_picker.add_item("卸下（返还一件）" if old!="" else "未装备");gear_picker.set_item_metadata(0,"")
	for id in profile.get("inventory",{}):
		if Gear.slot_for(str(id))!=slot or not facts.has(id) or int(profile.inventory[id])<=0:continue
		var j=gear_picker.item_count;gear_picker.add_item("%s · 元婴需Lv.%s · 背包%d"%[facts[id].szName,str(facts[id].usRequiredLevel),int(profile.inventory[id])]);gear_picker.set_item_metadata(j,id)
	gear_picker.select(0);preview_gear_text()
	gear_choice.popup_centered(Vector2i(425,190))
func gear_selection()->String:
	return str(gear_picker.get_item_metadata(gear_picker.selected)) if gear_picker.selected>=0 else ""
func preview_gear_text():
	var st=Yuan.status(profile);if not st.ok or not st.get("exists",false):return
	var q=Dev.transfer_preview(profile,st.data,selected_slot,gear_selection(),facts)
	gear_offer=q.duplicate(true);gear_before=profile.duplicate(true);gear_hint.text=q.message
	var chosen=gear_selection()
	if facts.has(chosen):gear_hint.text+="\n原物品： "+Gear.statline(facts[chosen])+"；转移不收费。"
	gear_choice.get_ok_button().disabled=not q.ok
func commit_gear()->void:
	if gear_offer.is_empty() or not gear_offer.get("ok",false):return
	var current=Yuan.development_request(profile,source,"gear",{"slot":selected_slot,"id":gear_selection()})
	var shown=gear_offer;gear_offer={}
	if profile!=gear_before or not current.get("ok",false) or current!=shown:
		refresh();detail.text="实物或原报价已经改变；未转移，重新选择。";return
	offer=shown;commit()
func commit():
	var q=offer;offer={}
	var result=Yuan.development_commit(profile,source,q,writer) if q.has("kind") else Yuan.commit(profile,source,q,writer)
	if result.ok:zero();facts=Dev.source_facts(source)
	refresh()
	if not result.ok:detail.text=result.message


func open_disaster():
	var panel_=preload("res://app/disaster_readiness_page.gd").new()
	add_child(panel_);panel_.setup(profile,source)
	panel_.confirmed.connect(panel_.queue_free);panel_.canceled.connect(panel_.queue_free)
	panel_.add_button("本机晋升挑战",true,"ascend");panel_.custom_action.connect(func(key):
		if key=="ascend":panel_.queue_free();ascension_requested.emit())
	panel_.popup_centered(Vector2i(685,525))
