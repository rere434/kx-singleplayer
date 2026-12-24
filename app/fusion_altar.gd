extends PanelContainer
## Observable layout reference (official): /guide/pet/huanhua.shtml screenshot huanhua04.jpg.
## No downloaded reference image, source texture or private client table is embedded.
const Reader=preload("res://world/source_reader.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Role=preload("res://game/role_creation.gd")
const LocalStar=preload("res://game/local_star_assessment.gd")
const Journal=preload("res://game/pet_journal.gd")
const GOLD=Color("#ffdf94")
const METAL=Color("#938992")
const DARK=Color("#322634")
const LIGHT=Color("#e9dcc8")
const ROSE=Color("#ebbbbb")
const BLUE=Color("#82cbea")
var host
var reader=Reader.new()
var mains:Array=[]
var auxiliaries:Array=[]
var focus:String=""
var chosen:Array=[]
var armed:=false
var armed_individuals:Dictionary={}
var fee_review:Dictionary={}
var note:String=""
var visual:Dictionary={}
var faces:Dictionary={}
var appearance:Dictionary={}
var has_source_frame:=false
var sources_open:=false
var star_opt:=false
var stage_art
var confirmation
var chooser
var portrait:Control
var portrait_identity=[];var main_scroll:ScrollContainer;var aux_scroll:ScrollContainer;var layout_revision=0
var held_egg_source=null
var held_egg_faces={}
func setup(h)->void:
	host=h;reader.open(host.source);star_opt=LocalStar.mode_enabled(host.profile) and not host.training
	for u in host.book.encounter.get("units",[]):
		var t=str(u.get("source_type",""));var a=str(u.get("source_appearance",""))
		if a.begins_with("monster_"):appearance[t]=a
	var reserve=[]
	var owned=Journal.project(host.profile,host.growth.initials) if not host.training and Role.opening_mode(host.profile)=="adventure" else {}
	var roster={}
	if owned.get("intact",false):
		for row in owned.get("individuals",[]):
			if row.get("location")=="roster" and row.get("verified",false):roster[row.key]=row.uid
	if ResourceLoader.exists("res://game/egg_package.gd") and not host.training:
		var pack=load("res://game/egg_package.gd")
		held_egg_source=pack.source(host.source,host.growth.initials)
	for k in host.profile.get("pets",{}):
		var pet=host.profile.pets[k];var native=Role.unit_pet(pet);var checked=host.growth.initials.inspect(pet)
		if not native.is_empty():appearance[native.id]=native.avatar
		var proof=pet.get("birth6",{}).get("acquired",{}) if pet.get("birth6",{}) is Dictionary else {}
		if not proof is Dictionary:proof={}
		var held_ok=false
		if proof is Dictionary and proof.get("native_held",false) and held_egg_source!=null and checked.get("ok",false):
			var fact=held_egg_source.facts.get(str(proof.get("egg_item_id","")),{})
			held_ok=not fact.is_empty() and held_egg_source.receipt_valid(host.profile,{"id":k,"pet":pet,"fingerprint":proof.get("egg_binding","")})
			if held_ok:
				appearance[pet.type_id]=fact.avatar
				held_egg_faces[k]=str(proof.egg_item_id)
		if pet.get("deployed",false):mains.append(str(k))
		else:
			auxiliaries.append(str(k))
			if checked.get("ok",false) and roster.get(k)==checked.get("uid") and (not proof.get("native_held",false) or held_ok):reserve.append(str(k))
	mains.append_array(reserve)
	focus=str(mains[0]) if not mains.is_empty() else ""
	size_flags_horizontal=Control.SIZE_EXPAND_FILL;size_flags_vertical=Control.SIZE_EXPAND_FILL
	rebuild()
func box(bg:Color,border:Color,bevel:int=1)->StyleBoxFlat:
	var b=StyleBoxFlat.new();b.bg_color=bg;b.border_color=border;b.set_border_width_all(bevel);b.set_corner_radius_all(2)
	b.content_margin_left=6;b.content_margin_top=3;b.content_margin_right=6;b.content_margin_bottom=3;return b
func pad(node:Node,h:bool,sep:int=5):
	var v=HBoxContainer.new() if h else VBoxContainer.new();v.add_theme_constant_override("separation",sep);node.add_child(v);return v
func txt(node:Node,msg:String,sz:int=15,col:Color=LIGHT):
	var l=Label.new();l.text=msg;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",col)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;node.add_child(l);return l
func act(node:Node,title:String,cb:Callable,primary:=false)->Button:
	var b=Button.new();b.text=title;b.custom_minimum_size.y=30;b.add_theme_font_size_override("font_size",15)
	b.add_theme_color_override("font_color",GOLD if primary else LIGHT);b.add_theme_color_override("font_disabled_color",Color("#a59a9c"))
	b.add_theme_stylebox_override("normal",box(Color("#69483c") if primary else DARK,GOLD if primary else METAL))
	b.add_theme_stylebox_override("hover",box(Color("#62485a"),GOLD));b.add_theme_stylebox_override("disabled",box(Color("#2e2731"),Color("#59515a")))
	b.pressed.connect(cb);node.add_child(b);return b
func panel(node:Node,bg:Color=DARK):
	var p=PanelContainer.new();p.add_theme_stylebox_override("panel",box(bg,METAL));p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;node.add_child(p);return p
func src(ani:String,id:String,prefix:String)->Texture2D:
	if host.source.is_empty():return null
	var table:Dictionary=reader._ani(ani);var rel:String=str(table.get(id.to_lower(),""))
	if not rel.begins_with(prefix) or rel.get_extension()!="dds":return null
	return reader.texture(reader.locate(rel))
func face(id:String)->Texture2D:
	if held_egg_source!=null and held_egg_faces.has(id):
		var e=held_egg_faces[id]
		if not faces.has(e):faces[e]=held_egg_source.portrait(e)
		return faces[e]
	var a:String=appearance.get(str(host.profile.pets.get(id,{}).get("type_id","")),"")
	if not a.begins_with("monster_"):return null
	if not faces.has(a):faces[a]=src("ani/eudemonface.ani","face"+str(int(a.trim_prefix("monster_"))),"data/eudemonface/")
	return faces[a]
func skin(id:String)->Texture2D:
	if not visual.has(id):visual[id]=src("ani/control.ani","AttributeM_"+id,"data/interface/attributemetamorphosed/")
	return visual[id]
func frame(id:String)->StyleBox:
	var tex=skin(id)
	if tex==null:return box(Color("#302334"),METAL,2)
	var s=StyleBoxTexture.new();s.texture=tex;s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=6;s.content_margin_bottom=5
	has_source_frame=true;return s
func rebuild():
	var pet:Dictionary=host.profile.get("pets",{}).get(focus,{})
	var appearance_id=appearance.get(str(pet.get("type_id","")),"")
	var birth=pet.get("birth6",{});var uid=str(birth.get("uid","")) if birth is Dictionary else ""
	# Selection and confirmation can redraw prices without discarding the actual
	# original C3 model or animation state of the same visible individual.
	var identity=[focus,str(host.source),str(pet.get("type_id","")),str(pet.get("avatar","")),uid,appearance_id]
	var same=identity==portrait_identity
	var reuse=same and is_instance_valid(portrait) and not portrait.is_queued_for_deletion() and portrait.get_parent()!=null
	var vpos=int(main_scroll.scroll_vertical) if same and is_instance_valid(main_scroll) else 0
	var hpos=int(aux_scroll.scroll_horizontal) if same and is_instance_valid(aux_scroll) else 0
	if reuse:portrait.get_parent().remove_child(portrait)
	else:stage_art=null
	portrait_identity=identity;layout_revision+=1
	for c in get_children():remove_child(c);c.queue_free()
	add_theme_stylebox_override("panel",frame("BackGroundBG"))
	var sc=ScrollContainer.new();sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;add_child(sc);main_scroll=sc
	var col=pad(sc,false,5);col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;col.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var title=pad(col,true,5);txt(title,"◆  幻化炉　／　属性幻化",22,GOLD)
	act(title,"装备与战利品",show_bag)
	if not host.training:act(title,"捕兽与出征",func():host.capture_page())
	if not host.training and host.has_method("city_pet_keeper_page"):act(title,"公共幻兽仓库",host.city_pet_keeper_page.bind("menu"))
	if not host.training and host.has_method("pet_paradise_page"):
		var b=act(title,"幻兽乐园",host.pet_paradise_page);b.name="PetParadiseEntry"
		var icon=src("ani/control.ani","PetScenario_EnterBtn","data/interface/petscenario/")
		if icon!=null:b.icon=icon;b.expand_icon=true
	if not host.training and host.profile.has("local_pet_classroom_v1") and host.has_method("pet_classroom_page"):act(title,"家长管理",host.pet_classroom_page.bind("manage"))
	if not host.training and host.profile.has("local_pet_barracks_v1") and host.has_method("pet_barracks_page"):act(title,"兵营取回",host.pet_barracks_page.bind("manage"))
	if not host.training and host.profile.has("local_pet_expedition_v1") and host.has_method("pet_expedition_page"):act(title,"秘境领取",host.pet_expedition_page.bind("manage"))
	act(title,"返回探索",func():host.enter_world())
	var under=pad(col,true,6);under.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var lead=pad(panel(under,Color("#20253b")),false,4);lead.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var row=pad(lead,true);txt(row,"主幻兽",17,GOLD)
	chooser=OptionButton.new();chooser.custom_minimum_size.x=134;row.add_child(chooser)
	for k in mains:
		chooser.add_item(preload("res://game/pet_nickname.gd").display(host.profile.pets[k])+("（储备）" if not host.profile.pets[k].get("deployed",false) else ""));chooser.set_item_metadata(chooser.item_count-1,k)
		if k==focus:chooser.select(chooser.item_count-1)
	if not host.training and host.has_method("roster_bath_page"):act(row,"清洁 / 洗澡",host.roster_bath_page.bind("menu"))
	chooser.item_selected.connect(func(i):focus=str(chooser.get_item_metadata(i));chosen=[];armed=false;fee_review={};note="";rebuild())
	if reuse:lead.add_child(portrait)
	else:
		portrait=Control.new();portrait.clip_contents=true;portrait.custom_minimum_size=Vector2(170,154);portrait.size_flags_vertical=Control.SIZE_EXPAND_FILL;lead.add_child(portrait)
		var base_tex=skin("MainPetPreviewBG")
		if base_tex!=null:
			var backdrop=TextureRect.new();backdrop.texture=base_tex;backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE;portrait.add_child(backdrop);backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			var stand=Control.new();portrait.add_child(stand);stand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			stand.mouse_filter=Control.MOUSE_FILTER_IGNORE;stand.resized.connect(stand.queue_redraw)
			stand.draw.connect(func():
				var w=stand.size;var c=Vector2(w.x*.5,w.y*.75)
				for r in [1.0,.92,.72,.56]:
					var pts=PackedVector2Array()
					for j in 65:
						var a=TAU*j/64.;pts.append(c+Vector2(cos(a)*minf(116,w.x*.39)*r,sin(a)*23*r))
					stand.draw_polyline(pts,Color("#5687b2") if r==1. else Color("#508b9c"),2.,true))
		if appearance_id!="" and host.source!="":
			var avatar=Avatar.new();portrait.add_child(avatar)
			if avatar.configure(host.source,appearance_id):
				stage_art=avatar;avatar.set_height_px(148);avatar.set_facing(-1)
				var center=func():
					avatar.set_height_px(clampf(portrait.size.y*.65,16.,220.))
					avatar.position=Vector2(portrait.size.x*.5,portrait.size.y*.75)
				portrait.resized.connect(center);center.call()
			else:
				avatar.queue_free()
				var verified_native=Role.unit_pet(pet)
				var face_tex=Role.png_face(host.source,str(verified_native.look)) if not verified_native.is_empty() else face(focus)
				if face_tex!=null:
					var thumbnail=TextureRect.new();thumbnail.name="VerifiedNativePortrait";thumbnail.texture=face_tex;thumbnail.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;thumbnail.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					portrait.add_child(thumbnail);thumbnail.set_anchors_preset(Control.PRESET_CENTER);thumbnail.offset_left=-36;thumbnail.offset_top=-36;thumbnail.offset_right=36;thumbnail.offset_bottom=36;thumbnail.tooltip_text="已核真实幻兽头像；本机缺完整原模型，不画近似生物。"
					txt(portrait,"原头像 · 本体/动作未核实",14,ROSE)
				else:txt(portrait,"本机缺少匹配的模型或待机动作",14,ROSE)
		else:txt(portrait,"尚无可验证的本机模型",14,ROSE)
	txt(lead,"%s　Lv.%s　★ %s"%[preload("res://game/pet_nickname.gd").display(pet,str(pet.get("name","未选"))),pet.get("level","?"),pet.get("total_stars","?")],16,GOLD)
	if host.profile.has("local_pet_soul_pact_v1") and pet.get("birth6") is Dictionary:
		var pact=preload("res://game/pet_soul_pact.gd").ledger(host.profile)
		var actual=pact.get("states",{}).get(pet.birth6.get("uid",""),{})
		if actual.get("state","free")!="free":
			var pending=actual.state=="pending";var line=pad(lead,true,4)
			var mark=preload("res://app/breeder_art.gd").frame(host.source,"PetAnima_UnchainIcon" if pending else "PetAnima_lockedIcon",0,"data/interface/petanima/"+("unchainiconnormal.dds" if pending else "lockediconnormal.dds"))
			if mark:
				var icon=TextureRect.new();icon.texture=mark;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.custom_minimum_size=Vector2(12,12);line.add_child(icon)
			var badge=txt(line,("血契待解 · "+Time.get_datetime_string_from_unix_time(int(actual.due),true)+" UTC") if pending else "已签订血契 · 不能作为副宠",13,ROSE);badge.name="VerifiedPetPactStatus"
	var recorded=LocalStar.saved(pet)
	if not recorded.is_empty():
		txt(lead,"已确认本机初值 %d分 / %d★；本机门槛 %d★"%[recorded.score,recorded.stars,LocalStar.effective(pet)],13,BLUE)
	else:txt(lead,"原存普通星见上　／　原版综合评分：未接入",13)
	if not host.training and Role.opening_mode(host.profile)=="adventure" and not pet.is_empty():
		if host.profile.has(preload("res://game/crystal_donor.gd").KEY) and pet.get("type_id")!="109900":
			var cb=act(lead,"水晶儿修行（仅内丹）",func():
				if get_node_or_null("CrystalCultivationWindow")==null:
					var w=preload("res://app/crystal_cultivation_window.gd").new();add_child(w);w.setup(self,focus))
			cb.name="CrystalCultivationEntry"
		var rating=act(lead,"本机培养评估（试行）",open_cultivation);rating.name="CultivationEntry"
	if Role.opening_mode(host.profile)=="adventure" and not pet.is_empty():
		var level_note=host.growth.adventure_pet_xp_status(host.profile,pet)
		if level_note.get("valid",false):
			var learn="出战每胜最多%d经验 · 当前%d/%d"%[int(host.book.values.pet_xp),int(pet.get("xp",0)),preload("res://game/experience_progression.gd").threshold(host.profile,"pet",int(pet.get("level",1)),int(host.book.values.pet_level_xp))]
			if not level_note.eligible:learn+="；级差%d，本场经验0，人物需Lv.%d"%[int(level_note.lead),int(level_note.next_owner_level)]
			txt(lead,learn,13,BLUE if level_note.eligible else ROSE)
		if host.growth.fusion_policy.error.is_empty():
			var req=host.growth.fusion_policy.cfg
			txt(lead,"首幻化主宠 ≥Lv.%d；当前 Lv.%d"%[int(req.guide.main_min_level),int(pet.level)],13,GOLD)
	var side=pad(panel(under),false,4)
	var base:Dictionary=host.growth.fusion_preview(host.profile,focus,[])
	var cap:int=clampi(int(base.get("slots",0)),0,16);txt(side,"副幻兽　 %d / %d"%[chosen.size(),cap],17,GOLD)
	var grid=GridContainer.new();grid.columns=2;side.add_child(grid)
	for i in maxi(4,cap):
		var filled=i<chosen.size();var key:String=str(chosen[i]) if filled else ""
		var t:String=str(host.profile.pets[key].name) if filled else ("未放入" if i<cap else "星级未解锁")
		var slot=act(grid,"%d  %s"%[i+1,t],func():if key in chosen:chosen.erase(key);armed=false;fee_review={};note="";rebuild())
		slot.size_flags_horizontal=Control.SIZE_EXPAND_FILL;slot.custom_minimum_size=Vector2(117,37);slot.disabled=not filled
		if filled:slot.icon=face(key);slot.expand_icon=true
	txt(side,"本次幻化效果",16,GOLD)
	var r:Dictionary=host.growth.fusion_preview(host.profile,focus,chosen,"",star_opt)
	var direct:Dictionary={}
	if not host.training and Role.opening_mode(host.profile)=="adventure" and r.get("code")=="grass" and r.get("grass_cost")==1 and r.get("grass_available")==0:
		direct=host.growth.fusion_preview(host.profile,focus,chosen,"",star_opt,true)
	var physical=r
	if direct.get("ok",false):r=direct # show actual unified stat preview for the paid route, too.
	if r.get("ok",false):
		if r.get("basis")=="individual6":
			txt(side,"个体初始　　出生 / 当前 / 副宠最高 → 本次结果",14,BLUE)
			var grd=GridContainer.new();grd.columns=2;side.add_child(grd)
			for k in host.growth.initials.Keys:
				var lab=Label.new();lab.add_theme_font_size_override("font_size",13);lab.text="%s　%d / %d / %d → %d"%[host.growth.initials.Titles[k],int(r.born[k]),int(r.before[k]),int(r.best[k]),int(r.after[k])];grd.add_child(lab)
			act(side,"收起来源" if sources_open else "查看初值来源与折算",func():sources_open=not sources_open;rebuild())
			if sources_open:
				txt(side,r.authority+"。个体由本机在该范围独立抽取；不是把物种上限、成长率或战斗面板当成出生值。",13)
				var differences=[]
				for k in r.conflicts:differences.append("%s：客户端%s，宝典%s"%[host.growth.initials.Titles[k],str(r.conflicts[k].client),str(r.conflicts[k].codex)])
				if not differences.is_empty():txt(side,"范围冲突："+ "；".join(differences),12)
				txt(side,"历史资料只证同种生命例238/258→253；其它率与战斗折算是单机参数。敏捷不等于战斗速度，幸运不等于暴击。",12)
		else:txt(side,"旧式面板演练（无出生记录）　生命 +%s　攻击 +%s　防御 +%s　战斗速度 +%s"%[r.gains.get("hp",0),r.gains.get("atk",0),r.gains.get("def",0),r.gains.get("spd",0)],15,BLUE)
	else:
		txt(side,str(r.get("message","从下方选择副幻兽。")),14,ROSE)
		if host.profile.get("pet_individual_schema","")!="" and not pet.is_empty():
			var chk=host.growth.initials.inspect(pet)
			if chk.ok:
				var vs=[]
				for k in host.growth.initials.Keys:vs.append(host.growth.initials.Titles[k]+str(chk["values"][k]))
				txt(side,"当前个体初始："+"　".join(vs),13,BLUE)
			else:txt(side,"该宠无可核验的个体六维，不从战斗面板反推。",12)
		else:txt(side,"这份旧档没有个体出生记录，仅保留旧面板演练。",12)
	txt(side,"今日已用 %d 次　／　需草 %d（持有 %d）"%[int(r.get("daily_used",0)),int(r.get("grass_cost",0)),int(r.get("grass_available",0))],13)
	if not host.training and not pet.is_empty() and host.profile.get("fusion_mode","guide")=="guide":
		star_controls(lead,pet,r)
	var btn=act(side,"幻化",func():fee_review={};armed_individuals=host.growth.fusion_policy.confirmation_ids(host.profile,focus,chosen);armed=not armed_individuals.is_empty();note="" if armed else "个体身份未能核实，请重新选择。";rebuild(),true);btn.disabled=not physical.get("ok",false)
	if not direct.is_empty():
		var fees=pad(side,true,2)
		var merit=act(fees,"功德幻化 ·30",func():pass);merit.disabled=true;merit.tooltip_text="原图有此选项；本机未接真实功德账，不可支付。"
		var paid_button=act(fees,"灵石幻化 ·10",func():
			if direct.get("ok",false):
				fee_review=direct.altar_spirit.duplicate(true);armed_individuals=host.growth.fusion_policy.confirmation_ids(host.profile,focus,chosen);armed=not armed_individuals.is_empty();note="";rebuild(),true)
		paid_button.disabled=not direct.get("ok",false)
		paid_button.tooltip_text="直接扣已赚的普通灵石；不占库存、不购买商城草。" if not paid_button.disabled else str(direct.get("message",""))
		var gift=act(fees,"赠灵石幻化 ·10",func():pass);gift.disabled=true;gift.tooltip_text="原图是独立赠灵石；本机没有此账户，不用普通灵石抵扣。"
		if paid_button.disabled:txt(side,paid_button.tooltip_text,12,ROSE)
	if armed and r.get("ok",false):
		txt(side,"将消耗 "+str(chosen.size())+" 只副幻兽，主宠保留。",14,ROSE)
		if not fee_review.is_empty():txt(side,"普通灵石 %d → %d；不会发草、不会用功德或仙元。"%[fee_review.before,fee_review.after],14,GOLD)
		confirmation=act(side,"确认消耗副宠和10普通灵石" if not fee_review.is_empty() else "确认消耗副宠并幻化",perform,true);act(side,"取消",func():armed=false;fee_review={};rebuild())
	if not note.is_empty():txt(col,note,15,BLUE)
	var tray=pad(panel(col),false,2);txt(tray,"幻兽栏　｜　点头像放入，再点已放入的格子可撤下",14,GOLD)
	var scroll=ScrollContainer.new();scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.custom_minimum_size.y=48;tray.add_child(scroll);aux_scroll=scroll
	var strip=pad(scroll,true,4)
	var shown=0
	var adventure=Role.opening_mode(host.profile)=="adventure"
	for key in auxiliaries:
		if key==focus:continue
		if adventure and str(host.profile.pets[key].get("type_id",""))!=str(pet.get("type_id","")):continue
		shown+=1
		var k:String=str(key);var q=act(strip,"选择 "+str(host.profile.pets[k].name),func():
			if k in chosen:chosen.erase(k)
			elif chosen.size()<cap:chosen.append(k)
			else:note="副幻兽栏已满，先取下一只。"
			armed=false;fee_review={};rebuild())
		q.set_meta("pet_id",k);q.icon=face(k);q.expand_icon=true;q.custom_minimum_size.y=40;q.tooltip_text=str(host.profile.pets[k].name)+"  Lv."+str(host.profile.pets[k].level)
		var b=host.profile.pets[k].get("birth6",{});var shown_uid=str(b.get("uid","")) if b is Dictionary else ""
		q.tooltip_text+=" · "+(shown_uid.right(10) if shown_uid!="" else k);q.accessibility_name=q.tooltip_text
		if adventure and not host.growth.fusion_policy.error.is_empty():q.tooltip_text+=" · 幻化规则待核"
		elif adventure:
			var cfg=host.growth.fusion_policy.cfg;var floor_lv=int(cfg.guide.known_aux_level_floor) if LocalStar.effective(pet)>=int(cfg.guide.higher_star_threshold) else int(cfg.local.low_star_aux_floor)
			q.tooltip_text+=" · 同物种副宠需Lv.%d"%floor_lv
			if host.profile.pets[k].level<floor_lv:q.disabled=true
		var guard=host.growth.fusion_policy.donor_guard(host.profile,k,host.profile.pets[k])
		if not guard.is_empty():
			q.disabled=true;q.tooltip_text+=" · "+str(guard.message)
	if shown==0:
		txt(strip,"暂无同种储备副宠；同种出征宠可在出征页召回，或继续捕/孵。" if adventure else "未出阵的副幻兽为空。",15)
	var inv=pad(panel(col),true,5);var stock=preload("res://game/fusion_grass.gd").count(host.profile,host.growth.initials.root_path)
	txt(inv,"幻化草合计 ×%d（原实物%d / 旧教学%d）"%[stock.total,stock.real,stock.legacy],14)
	if Role.opening_mode(host.profile)=="adventure":
		var cfg=host.growth.fusion_policy.cfg
		if host.growth.fusion_policy.error.is_empty():
			txt(inv,"总星达到%d且当日已完成%d次后，每次需%d草；在本机免费范围内不耗草。"%[int(cfg.guide.higher_star_threshold),int(cfg.guide.free_per_day),int(cfg.local.grass_per_extra_confirmation)],13)
		txt(inv,"冒险：普通胜利不补教学副宠/草。可在仙元原价格目录真实兑换12仙元的幻化幸运草，超出免费次数才消耗；原草任务仍待原资料。",13,ROSE)
	txt(inv,"吸收比例 %d%%　／　按正差计算为单机公式"%roundi(100. * float(host.book.values.fusion_rate)),13,BLUE)
	_restore_scroll.call_deferred(layout_revision,vpos,hpos)
func _restore_scroll(epoch:int,vpos:int,hpos:int)->void:
	await get_tree().process_frame
	if epoch!=layout_revision or not is_inside_tree():return
	if is_instance_valid(main_scroll):main_scroll.scroll_vertical=vpos
	if is_instance_valid(aux_scroll):aux_scroll.scroll_horizontal=hpos
func star_controls(where:Node,pet:Dictionary,r:Dictionary)->void:
	var checked=host.growth.initials.inspect(pet)
	var preview:Dictionary=r.get("local_star",{})
	if preview.is_empty():preview=host.growth.star_policy.offer(host.profile,pet,checked,{},star_opt)
	if not preview.get("available",false):
		if pet.has(LocalStar.RECORD) or star_opt:txt(where,str(preview.get("message","本机评星来源暂不可用；已存记录不重算")),12,ROSE)
		return
	var q=act(where,"停用本次单机初值评星" if star_opt else "启用单机初值评星（可选）",func():star_opt=not star_opt;armed=false;fee_review={};note="";rebuild())
	q.tooltip_text="仅在实际正增益且确认保存时记档；取消、开关、无计分增益均不送星。停用不撤销已确认本机星。"
	txt(where,"单机五项初值 %d次方 / 上限%d分；不是原版综合评分。"%[preview.power,preview.cap],12,BLUE)
	var first=preview.previous.is_empty()
	txt(where,"原存 %d★ · 出生基线 %d分 · %s%d分；预计 %d分 (+%d)，%d本机★"%[preview.base,preview.born.score,"首次可评入 " if first else "目前估算 ",preview.current.score,preview.after.score,preview.delta,preview.after.stars],13,GOLD)
	txt(where,str(preview.message),12,BLUE if preview.write else ROSE)
	if not preview.previous.is_empty() or LocalStar.mode_enabled(host.profile):txt(where,"停用后不再更新，不撤销已确认本机星。",12)
func perform():
	if not armed or host.screen!="pets":return
	var paid=fee_review.duplicate(true);fee_review={}
	if host.training and not paid.is_empty():armed=false;return
	armed=false
	var actual=host.growth.fusion_policy.confirmation_ids(host.profile,focus,chosen)
	if actual.is_empty() or actual!=armed_individuals:
		armed_individuals={};note="主宠或副宠个体已变。请重新选择和确认，未消耗。";rebuild();return
	armed_individuals={}
	var candidate=host.profile.duplicate(true)
	var result=host.growth.fuse(candidate,focus,chosen,"",star_opt,paid)
	if result.get("ok",false):
		if host.training:
			host.profile.clear();host.profile.merge(candidate,true)
		else:
			var saved=host._commit_mode_candidate(candidate,"pets",str(host.source))
			if not saved.get("ok",false):note="未能保存；副宠、灵石、幻化草和属性全部保持原样。";rebuild();return
			host.profile.clear();host.profile.merge(candidate,true)
	host.tell(str(result.message));host.pet_page()
func show_bag():
	host.equipment_page()

func open_cultivation()->void:
	if host.training or host.screen!="pets" or focus=="" or get_node_or_null("PetCultivationWindow")!=null:return
	var w=preload("res://app/pet_cultivation_window.gd").new();add_child(w);w.setup(host,focus)
