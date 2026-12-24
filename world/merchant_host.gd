extends Node
## Optional existing-world merchant controller. Owns no save path, never replaces the world.
const Proof=preload("res://world/shop_proof.gd")
const WORK="res://world/workshop_counter.gd"
const ATTACH="res://app/equipment_attach_page.gd"
const SHOPS={"blessing_site":"res://world/blessing_counter.gd","temper_site":"res://app/equipment_refine_page.gd","stone_xp":"res://app/stone_xp_counter.gd","fish_goods":"res://app/city_fish_counter.gd","city_eggs":"res://app/city_egg_counter.gd","forge_depot":"res://app/forge_district_shop_page.gd","gem_worker":WORK,"nimbus_smith":"res://app/equipment_nimbus_page.gd","weapon_holes":"res://world/native_weapon_punch.gd","crystal_refinery":"res://app/crystal_refinery_page.gd","level_smith":WORK,"quality_smith":WORK,"addition_smith":WORK,"mender":"res://app/repair_page.gd","armor":"res://app/armor_shop_page.gd","robe":"res://app/robe_shop_page.gd","grocery":"res://app/grocery_shop_page.gd","jewelry":"res://app/jewelry_shop_page.gd","weapon":"res://app/iron_counter.gd"}
var world
var profile:Dictionary
var source:=""
var writer:Callable
var proof=Proof.new()
var loaded:=false
var looked:=false
var current:Dictionary={}
var serial:=0
var at:=Vector2i(-1,-1)
var picker:Window
var counter:Window
var page
var shop:Button
var chat:Button
var help:Label
var source_book
var weapon
var weapon_repair
var native_food
var weapon_prev:Array[Control]=[]
func setup(w,p:Dictionary,s:String,write:Callable,book=null)->void:
	source_book=book
	world=w;profile=p;source=s;writer=write;name="LocalMerchantHost"
	w.set_merchant_host(self)
	w.map_changed.connect(_changed_map)
	w.visibility_changed.connect(_visibility)
func _changed_map(_id:String)->void:
	if blocked():close()
func _visibility()->void:
	if blocked() and not world.is_visible_in_tree():close()
func _exit_tree()->void:serial+=1;writer=Callable()
func blocked()->bool:return (is_instance_valid(picker) and picker.visible) or (is_instance_valid(counter) and counter.visible)
func _here(r:Dictionary)->bool:
	if not is_instance_valid(world) or world._merchant!=self or r.is_empty() or not proof.installed or not proof.extra_files.has("map/map/"+proof.physical+".dmap"):return false
	var s:Dictionary=world.state()
	if world.is_queued_for_deletion() or not world.is_visible_in_tree() or not s.get("external",false) or s.get("tour",false) or s.map!=r.physical or s.get("source","")!=source or s.engaged or s.steps_left!=0:return false
	var domain=str(s.get("known_travel_domain",""))
	if r.get("kind") in ["blessing_site","temper_site","forge_depot","city_eggs","fish_goods","stone_xp"] and (domain!=r.domain or (world.has_method("market_visitor_domain") and world.market_visitor_domain()!="")):return false
	if domain!="" and domain!=r.domain:return false
	if s.poi_domain!="" and (s.poi_domain!=r.domain or (s.poi_npc_id!="" and s.poi_npc_id!=r.id)):return false
	if domain=="" and s.poi_domain=="" and proof.domains.size()!=1:return false
	var target=Vector2i(r.cell[0],r.cell[1]);var foot=Vector2i(s.cell[0],s.cell[1]);var gap=(foot-target).abs()
	if r.get("kind") in ["blessing_site","temper_site"] and foot!=target:return false
	return gap.x<=1 and gap.y<=1 and world.is_reachable_cell(target) and (foot==target or world._can_step(foot,target))
func verified_marker(domain:String,id:String,cell:Vector2i)->bool:
	# Standing in a shared terrain domain is not enough. Only bind a questless pin when its actual
	# position and independently verified local service source identify the exact NPC.
	if id not in ["1688","8298","2910","4860"] or domain!=Proof.DOMAIN or not is_instance_valid(world):return false
	var st=world.state()
	if not st.get("external",false) or st.get("tour",false) or st.get("source","")!=source:return false
	var kind="city_eggs" if id=="4860" else ("forge_depot" if id=="2910" else Proof.ARTISANS[id][4])
	if not loaded or not proof.current(false,kind):proof.load_facts(source);loaded=true
	var r=proof.records.get(id,{})
	return proof.installed and r.get("physical","")==st.get("map") and r.get("cell",[])==[cell.x,cell.y] and r.get("kind")==kind
func offer()->bool:
	if blocked():return true
	if not writer.is_valid() or not is_instance_valid(world):return false
	var st:Dictionary=world.state()
	if not st.external or st.tour or st.source!=source or st.engaged or st.steps_left!=0:return false
	# The original food sellers have source navigation records, not the main city's quest pins.
	# Require exact known logical arrival. An identically skinned instance never authorizes sale.
	if preload("res://game/cooking_market_sale.gd").candidate_map(st):
		if native_food==null:native_food=preload("res://game/cooking_market_sale.gd").new()
		var food_row=native_food.merchant_at(world,source)
		if not food_row.is_empty():
			var food_window=preload("res://app/cooking_market_counter.gd").new()
			counter=food_window;add_child(counter);food_window.setup(native_food,profile,world,source,food_row,writer);return true
	if not looked:proof.source_map(source);looked=true
	if proof.physical=="" or st.map!=proof.physical:return false
	var kind="mender" if st.poi_npc_id=="10800" or (proof.records.has("10800") and _here(proof.records["10800"])) else "shop"
	if st.poi_npc_id=="2910" or (proof.records.has("2910") and _here(proof.records["2910"])):kind="forge_depot"
	if st.poi_npc_id=="4860" or (proof.records.has("4860") and _here(proof.records["4860"])):kind="city_eggs"
	if proof.records.has("1693") and _here(proof.records["1693"]):kind="blessing_site"
	if proof.records.has("11964") and _here(proof.records["11964"]):kind="temper_site"
	if proof.records.has("2912") and _here(proof.records["2912"]):kind="fish_goods"
	if st.poi_npc_id=="4187" or (proof.records.has("4187") and _here(proof.records["4187"])):kind="stone_xp"
	for id in Proof.ARTISANS:
		if st.poi_npc_id==id or (proof.records.has(id) and _here(proof.records[id])):
			kind=Proof.ARTISANS[id][4];break
	if not loaded or not proof.current(false,kind):proof.load_facts(source);loaded=true
	var matches=[]
	for r in proof.records.values():
		if _here(r):matches.append(r)
	if matches.size()!=1:
		var e=proof.records.get("4860",{})
		if matches.is_empty() and not e.is_empty() and st.get("known_travel_domain")=="1000" and Vector2i(st.cell[0]-e.map_pin[0],st.cell[1]-e.map_pin[1]).abs().length_squared()<=2:
			world.notice.emit("这里是王老五的地图图标。请到原导航点（%d,%d）再按 F。"%[e.cell[0],e.cell[1]]);return true
		var near=proof.records.get("2910",{})
		if matches.is_empty() and not near.is_empty() and st.get("known_travel_domain")=="1000" and Vector2i(st.cell[0]-near.map_pin[0],st.cell[1]-near.map_pin[1]).abs().length_squared()<=2:
			world.notice.emit("这里是锻造区修理的地图图标。请走到原导航点（%d,%d），再按 F。"%[near.cell[0],near.cell[1]]);return true
		if matches.is_empty() and st.poi_domain=="" and st.get("known_travel_domain","")=="" and proof.domains.size()>1:
			for r in proof.records.values():
				if (Vector2i(st.cell[0],st.cell[1])-Vector2i(r.cell[0],r.cell[1])).abs().length_squared()<=2:
					if r.kind=="fish_goods":world.notice.emit("此处多个原图域共用同一地形，未确认进入原仙隐城；鱼商没有已核原导航标记。");return true
					world.notice.emit("此地形供多个原地图域共用。请按 O 选原图 ID 1000 的商人路标后再交谈，不按外观猜商店。");return true
		return false
	serial+=1;current=matches[0].duplicate(true);at=Vector2i(st.cell[0],st.cell[1])
	_show_choice();return true
func _window(title_:String,size_:Vector2i)->Window:
	var w=Window.new();w.title=title_;w.transient=true;w.exclusive=true;w.min_size=Vector2i(280,170)
	add_child(w);w.size=size_;w.close_requested.connect(_close_window.bind(w));return w
func _close_window(w:Window)->void:
	if w==picker or w==counter:close()
func _content(w:Window)->VBoxContainer:
	var margin=MarginContainer.new();w.add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]:margin.add_theme_constant_override("margin_"+side,10)
	var body=VBoxContainer.new();body.add_theme_constant_override("separation",6);margin.add_child(body);return body
func _button(p:Control,text_:String,fn:Callable)->Button:
	var b=Button.new();b.text=text_;p.add_child(b);b.pressed.connect(fn);return b
func _line(p:Control,text_:String)->Label:
	var l=Label.new();l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.text=text_;p.add_child(l);return l
func _has_counter()->bool:
	if not SHOPS.has(current.get("kind","")):return false
	if current.kind=="temper_site" and not ResourceLoader.exists(ATTACH):return false
	if current.kind=="city_eggs" and (source_book==null or source_book.egg_catalog==null or source_book.egg_catalog.ledger==null):return false
	if current.kind in Proof.SERVICE_KINDS and current.kind not in ["blessing_site","mender"] and source_book==null:return false
	var path=str(SHOPS[current.kind])
	return ResourceLoader.exists(path) and (current.kind!="weapon" or ResourceLoader.exists("res://game/iron_weapon.gd"))
func _show_choice()->void:
	if current.get("kind")=="temper_site":
		picker=_window(str(current.nickname)+" · 千锤百炼",Vector2i(490,210));var panel=_content(picker)
		_line(panel,"仙器灵光仙 · 仙隐城（231,274）")
		help=_line(panel,"带已持有的装备与材料来办理。这里只加工，不卖石。")
		var buttons=HBoxContainer.new();panel.add_child(buttons)
		shop=_button(buttons,"装备精炼",open_counter.bind(serial,"refine"));shop.name="RefineEquipment"
		chat=_button(buttons,"装备附灵",open_counter.bind(serial,"attach"));chat.name="AttachEquipment"
		shop.disabled=not _has_counter();chat.disabled=shop.disabled;_button(buttons,"离开",close)
		picker.popup_centered_clamped(Vector2i(490,210),.9);return
	if current.get("kind")=="city_eggs":
		picker=_window(str(current.nickname),Vector2i(550,225))
		var art=preload("res://app/npc_dialog_art.gd").new();art.setup(source);var tex=art.tex("bg")
		if tex!=null:
			var bg=TextureRect.new();picker.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);bg.texture=tex;bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var speech=_content(picker);var nm=_line(speech,str(current.nickname));nm.add_theme_color_override("font_color",Color("#783e35"))
		help=_line(speech,"我这里出售幻兽蛋宠礼包。两个已核实的原礼包各 50000 金币。");help.add_theme_color_override("font_color",Color("#6a412e"))
		shop=_button(speech,"金币购买幻兽。",open_counter.bind(serial));shop.name="InspectStock";shop.disabled=not _has_counter()
		shop.add_theme_color_override("font_color",Color("#f199be"));chat=_button(speech,"不和陌生人打交道。",close);chat.name="LeaveMerchant"
		picker.popup_centered_clamped(Vector2i(550,225),.92);return
	picker=_window(str(current.role)+" · "+str(current.nickname),Vector2i(490,210));var v=_content(picker)
	_line(v,"%s · %s　｜　原地图域 %s（%d,%d）"%[current.nickname,current.role,current.domain,current.cell[0],current.cell[1]])
	help=_line(v,"附近有这家店，也有原任务对话。购买只用本机银两；定位路标本身不会购买。")
	var row=HBoxContainer.new();v.add_child(row)
	shop=_button(row,"看货 · "+str(current.label),open_counter.bind(serial));shop.name="InspectStock";shop.disabled=not _has_counter()
	if current.get("kind","")=="mender":
		shop.text="请求特修";help.text="归零装备可请求特修；不是一般修理或售矿。与神匠对话不会支付工钱。"
	if current.kind=="crystal_refinery":
		shop.text="我要提炼圣兽魔晶";help.text="普通良品/上品/精品可提炼；可接受的强化/仙品须另外显示并按实物确认。穿戴、绑定或来源不明不收。";
	if current.kind in ["weapon_holes","nimbus_smith"]:
		shop.text=str(current.label);help.text="需另备血脂石，只有实际佩戴的主手可办理；此处不出售材料。" if current.kind=="weapon_holes" else "用同类品质装备作副件，确认融合会消耗副件；此处不是武器开洞。"
	if current.kind=="gem_worker":
		shop.text="宝石镶嵌／替换／融合";help.text="鲁广智只办理已有孔与宝石。替换会销毁旧石，融合会消耗同种同阶材料；这里不开孔、不卖宝石。"
	if current.kind in ["quality_smith","level_smith","addition_smith"]:
		shop.text=str(current.label);help.text="交谈和使用锻造服务分开；先核对实物与材料，确认后才交易。本柜不售石。"
	chat=_button(row,"原对话",open_dialogue.bind(serial));chat.name="VisitDialogue";_button(row,"离开",close)
	if current.kind=="blessing_site":
		shop.text="领取祝福双倍";help.text="通宝仙为已持有有效祝福的本人办理，与经验入口共用今日额度，不卖祝福。地图图标(303,260)与办理导航点(306,260)不同。";chat.disabled=true;chat.tooltip_text="没有核实原任务受理或交付。"
	if current.kind=="forge_depot":
		shop.text="买药／修理";help.text="鲁师傅的原货架有七件。零耐久装备不能在普通柜台修。地图图标和此导航点并非同一格。"
	if current.kind=="stone_xp":
		shop.text="易气大法";help.text="血脂石、白碧石可兑换经验；人物和元婴分开。先看本次消耗及实际可获经验，再确认。"
	if current.kind=="fish_goods":
		shop.text="购买鱼货";help.text="原委托给出的于掌柜位置；并非原导航标记。买鱼不会自动接受或交付委托。";chat.disabled=true;chat.tooltip_text="此处只办买卖。"
	if current.id in ["8298","2910"]:
		chat.disabled=true;chat.tooltip_text="原资料未核实本NPC有可接或可交任务。"
	if current.id=="1688":
		chat.disabled=true;chat.tooltip_text="原任务只把此人列为途中对象；未核实这里可接取或交付任务。"
	if shop.disabled:help.text="这位商人的原图点已核对，但当前没有对应货架页面；不会换用另一家店。"
	picker.popup_centered_clamped(Vector2i(490,210),.9)
func _still(visit:int,deep:bool)->bool:
	if visit!=serial or not _here(current) or not proof.current(deep,str(current.get("kind","shop"))):return false
	var s=world.state();return s.cell==[at.x,at.y]
func open_dialogue(visit:int)->void:
	if not is_instance_valid(picker) or not picker.visible or not _still(visit,true):close();return
	if current.id in ["8298","1688","2910","4860","2912","11964","1693"]:return
	var r=current.duplicate(true);close()
	world.source_shop_dialogue(str(r.domain),str(r.id),Vector2i(r.cell[0],r.cell[1]))
func open_counter(visit:int,service_mode:="")->void:
	if not is_instance_valid(picker) or not picker.visible or not _still(visit,true) or not _has_counter():close();return
	var r=current;var k=str(r.kind)
	if (k=="temper_site" and service_mode not in ["refine","attach"]) or (k!="temper_site" and service_mode!=""):return
	var sc=load(ATTACH if service_mode=="attach" else str(SHOPS[k]))
	if sc==null or not sc.can_instantiate():help.text="当前版本没有可用的对应货架。";return
	var service
	if k=="weapon":
		var iron=load("res://game/iron_weapon.gd");if iron==null or not iron.can_instantiate():return
		service=iron.new()
		var school=preload("res://game/school_weapon.gd")
		if school.eligible(profile):service=school.new();service.load_catalog(source,profile)
		else:
			var look:int=service.candidate_look(profile)
			service.load_catalog(source,look if look>0 else 1)
		if service.entries.is_empty():help.text=service.why;return
	picker.hide();picker.queue_free();picker=null
	var frame_size=Vector2i(610,330) if k=="stone_xp" else Vector2i(840,610)
	counter=_window(str(r.nickname)+" · "+str(r.label),frame_size);var v=_content(counter)
	_line(v,"%s · %s　｜　人物停在原格（%d, %d）；关窗返回探索。"%[r.nickname,r.role,at.x,at.y])
	page=sc.new();v.add_child(page);page.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page.size_flags_vertical=Control.SIZE_EXPAND_FILL
	if k=="stone_xp":
		page.back_requested.connect(close);page.setup(profile,source,source_book,proof,_still.bind(visit,false),_commit.bind(visit))
	elif k=="blessing_site":
		page.back_requested.connect(close);page.setup(profile,source,_still.bind(visit,false),_commit.bind(visit))
	elif k=="fish_goods":
		page.back_requested.connect(close);page.setup(profile,source,proof,_still.bind(visit,false),_commit.bind(visit))
	elif k=="city_eggs":
		page.back_requested.connect(close);page.setup(profile,source,source_book.egg_catalog.ledger,_still.bind(visit,false),_commit.bind(visit))
	elif k=="weapon":
		weapon=service;page.setup(profile,weapon,_commit.bind(visit));page.change.hide();_button(v,"返回原地",close);_button(v,"修理",_mend_weapon.bind(visit,v))
	elif k in ["level_smith","quality_smith","addition_smith","gem_worker"]:
		page.back_requested.connect(close);page.setup(k,profile,source,source_book,_still.bind(visit,true),_commit.bind(visit))
	elif k in ["temper_site","crystal_refinery","nimbus_smith","weapon_holes"]:
		page.onsite=true;page.back_requested.connect(close);page.persist_profile=_commit.bind(visit);page.setup(profile,source,source_book)
	elif k=="mender":
		page.special_site=true;page.counter_name=str(current.nickname);page.persist_profile=_commit.bind(visit);page.back_requested.connect(close)
		page.setup(profile,source)
	else:
		page.site_note="已当面拜访%s（原图点 %d,%d）；普通商店与本机行囊的交易为离线适配。"%[r.nickname,r.cell[0],r.cell[1]]
		if k=="forge_depot":page.system.witness=_still.bind(visit,false)
		if k=="grocery":page.system.tool_site=_still.bind(visit,false)
		page.persist_profile=_commit.bind(visit);page.back_requested.connect(close)
		var result=page.setup(profile,source)
		if not result.get("ok",false):
			var reason=str(result.get("message","货架明文或物品表未通过核验。"));close();world.notice.emit(reason);return
	counter.popup_centered_clamped(frame_size,.94)
# After a face-to-face visit, a distinct button (not the handler for clearing invalid hand records).
func _mend_weapon(visit:int,wrap:Control)->void:
	if not is_instance_valid(counter) or not counter.visible or not _still(visit,true) or not is_instance_valid(page) or not is_instance_valid(wrap) or str(current.get("kind",""))!="weapon" or is_instance_valid(weapon_repair):return
	weapon.quoted={};page.confirm.hide();weapon_prev.clear()
	for c in wrap.get_children():
		if c is Control and c.visible:weapon_prev.append(c);c.hide()
	var repair=load("res://app/repair_page.gd").new();weapon_repair=repair
	repair.ordinary_shop=true;repair.counter_name="武器商";wrap.add_child(repair)
	repair.persist_profile=_write_mend.bind(visit,repair);repair.back_requested.connect(_return_to_weapon.bind(visit,repair));repair.setup(profile,source)
func _write_mend(candidate:Dictionary,visit:int,repair)->Dictionary:
	if not is_instance_valid(repair) or not is_same(repair,weapon_repair) or not repair.is_visible_in_tree():return {"ok":false,"message":"武器铺普通修理已关闭。"}
	return _commit(candidate,visit)
func _return_to_weapon(visit:int,repair)->void:
	if not is_instance_valid(repair) or not is_same(repair,weapon_repair):return
	repair.system.cancel();repair.persist_profile=Callable();repair.hide();repair.queue_free();weapon_repair=null
	if not _still(visit,true):close();return
	for c in weapon_prev:
		if is_instance_valid(c):c.show()
	weapon_prev.clear();page.update_view()
func _commit(candidate:Dictionary,visit:int)->Dictionary:
	if not is_inside_tree() or not writer.is_valid() or not is_instance_valid(counter) or not counter.visible or not _still(visit,true):
		return {"ok":false,"message":"柜台已关闭、地点或资料有变；没有写入。"}
	return writer.call(candidate)
func close()->void:
	serial+=1;current={};at=Vector2i(-1,-1)
	if is_instance_valid(weapon_repair):
		weapon_repair.system.cancel();weapon_repair.persist_profile=Callable();weapon_repair.hide()
	weapon_repair=null;weapon_prev.clear()
	if is_instance_valid(page):
		if page.has_method("revoke"):page.revoke()
		if "persist_profile" in page:page.persist_profile=Callable()
		if "save_to" in page:page.save_to=Callable()
		if page.has_method("drop_quote"):page.drop_quote()
	if weapon!=null:weapon.quoted={};weapon=null
	for w in [picker,counter]:
		if is_instance_valid(w):w.hide();w.queue_free()
	page=null;picker=null;counter=null
