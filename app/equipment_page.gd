extends VBoxContainer
## Standalone runtime view of the actual local profile. UI textures are read only from external data.
signal profile_changed
signal back_requested
signal breeder_requested
signal binding_requested(id)
const PetBook=preload("res://game/pet_book_study.gd")
var bag_pet_book_window:Window
const EggPacks=preload("res://game/egg_package.gd")
var egg_popup:Window
var school_heart_popup:Window
var family_egg_popup:Window
const Medicine=preload("res://game/battle_medicine.gd")
const Vital=preload("res://game/vital_draughts.gd")
const Permanent=preload("res://game/permanent_draughts.gd")
const ExperienceDraught=preload("res://game/experience_draughts.gd")
var experience_model=ExperienceDraught.new()
var experience_popup:Window
var experience_status_button:Button
var permanent_model=Permanent.new()
var permanent_popup:Window
var vital_rows:Dictionary={}
var vital_popup:Window
var medicine_rows:Dictionary={}
var care_rows:Dictionary={}
var feed_row:Dictionary={}
var ball_row:Dictionary={}
var body_ball_popup:Window
var raw_facts:Dictionary={}
const Purse=preload("res://game/golden_purse.gd")
var purse_popup:ConfirmationDialog
const Pact=preload("res://game/pet_soul_pact.gd")
var pact_window
var binding_rows:Dictionary={}
const Gear=preload("res://game/accessory_catalog.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Sim=preload("res://game/battle_sim.gd")
const PER_PAGE=40
var profile:Dictionary
var growth
var source:=""
var selected:=""
var leader:=0
var page:=0
var owned:Array=[]
var cells:Array=[]
var quantities:Array=[]
var flags:Array=[]
var backgrounds:Dictionary={}
var icon_cache:Dictionary={}
var item_index:=""
var avatar
var equip_view:Control
var bag_view:Control
var slots:Dictionary={}
var worn:Button
var control_info:Label
var power_info:Button
var stat_values:Array=[]
var compare_button:Button
var compare_panel:AcceptDialog
var last_comparison:Dictionary={}
var silver:Label
var spirit:Label
var detail:Label
var state_note:Label
var receipt_note:Label
var receipt_item:=""
var armor_slots:Dictionary={}
var model_hint:Label
var appearance_note:Label
var page_info:Label
var prev:Button
var next:Button
var wear:Button
var clear_wear:Button
var back:Button
var names_switch:Button
var model_evidence:Dictionary={}
const Iron=preload("res://game/iron_weapon.gd")
const School=preload("res://game/school_weapon.gd")
const Addition=preload("res://game/addition_state.gd")
const SlotButton=preload("res://app/source_slot_button.gd")
const Detail=preload("res://app/backpack_slot_detail.gd")
var bag_revision=0
var training_preview=false
var material_open:Callable
var bag_addition_policy:Dictionary={}
var iron=Iron.new()
var iron_save:Callable
var return_scroll_open:Callable
var incense_open:Callable
var potion_open:Callable
var bless_open:Callable
var vessel_open:Callable
var cook_bun_open:Callable
const Immortal=preload("res://game/immortal_vessel.gd")
const Practice=preload("res://game/online_practice.gd")
const DoublePotion=preload("res://game/double_experience_potion.gd")
const Incense=preload("res://game/avoid_incense.gd")
const Scroll=preload("res://game/return_scroll.gd")
var iron_counter
var weapon_slot:Button
var breeder_allowed:=false
var breeder_button:BaseButton
var paired_layout=preload("res://game/paired_slot_layout.gd").new()
var secondary_sites:Dictionary={}
var paired_popup:AcceptDialog
var equip_native:=false
var bag_native:=false

func setup(p:Dictionary,system,root_path:String="",world_lead:int=0)->void:
	profile=p;growth=system;source=root_path;leader=clampi(world_lead,0,1)
	vital_rows=growth.book.vital_effects.items.duplicate(true)
	if School.eligible(profile):
		iron=School.new();growth.book.iron_weapon_facts={}
		if not source.is_empty():iron.load_catalog(source,profile,growth.book.socket_source.weapon_source.grade_source)
		if iron.equipped_state(profile).ok:growth.book.iron_weapon_facts=iron.facts_for(School.hand(profile)).duplicate(true)
	elif Iron.eligible(profile):
		growth.book.iron_weapon_facts={}
		if not source.is_empty():iron.load_catalog(source,Iron.candidate_look(profile),growth.book.socket_source.weapon_source.grade_source,profile)
		if iron.equipped_state(profile).ok:growth.book.iron_weapon_facts=iron.facts_for(Iron.hand(profile)).duplicate(true)
	size_flags_horizontal=SIZE_EXPAND_FILL;size_flags_vertical=SIZE_EXPAND_FILL
	var content:=_read("ani/Control.Ani")
	var pattern_map={"equip":"Equip_BG","bag":"Pack_BG","title":"Equip_CharEquipTitle"}
	for key in pattern_map:
		var rel:=_frame0(content,pattern_map[key], "data/interface/")
		backgrounds[key]=_texture(rel,true)
	item_index=_read("ani/ItemMinIcon.Ani")
	equip_native=backgrounds.equip!=null;bag_native=backgrounds.bag!=null
	if equip_native:paired_layout.read(source)
	owned=_inventory()
	if owned.any(func(k):return Permanent.FACTS.has(k)) and not source.is_empty():permanent_model.load_source(source,growth.book.hero_training)
	if (profile.has(ExperienceDraught.KEY) or owned.any(func(k):return ExperienceDraught.FACTS.has(k))) and not source.is_empty():experience_model.load_source(source,growth.initials,profile.has(ExperienceDraught.KEY))
	if profile.has("singleplayer_raw_collection") and not source.is_empty():
		var model=preload("res://game/raw_collection.gd").new()
		if model.prepare(source,true):
			raw_facts=model.items.duplicate(true);raw_facts.merge(model.tools,true)
			if model.production_ready:raw_facts.merge(model.production.rows,true)
	for k in owned:
		if Medicine.FACTS.has(k) and not source.is_empty():
			var medicine=Medicine.new()
			if medicine.load_source(source):medicine_rows=medicine.items.duplicate(true)
			break
	for k in owned:
		if preload("res://game/grocery_catalog.gd").POTIONS.has(k) and not source.is_empty():
			var med=preload("res://game/grocery_medicine.gd").new()
			if med.load_source(source):medicine_rows.merge(med.items,true)
			break
	for k in owned:
		var care=preload("res://game/pet_care.gd")
		if care.FACTS.has(k) and not source.is_empty():
			var model=care.new()
			if model.load_source(source):care_rows=model.items.duplicate(true)
			break
	if (preload("res://game/pet_feed.gd").ITEM in owned or preload("res://game/pet_feed.gd").BALL in owned) and not source.is_empty():
		var feeder=preload("res://game/pet_feed.gd").new()
		if feeder.setup(source,growth.book.values,growth.initials):
			feed_row=feeder.row.duplicate(true);ball_row=feeder.ball_row.duplicate(true)
	for id in ["8003040","8003041"]:
		if id in owned and not source.is_empty():
			var goods=preload("res://game/grocery_catalog.gd").new()
			if goods.read(source):
				for k in goods.BIND_SYMBOLS:
					if goods.rows.get(k,{}).get("kind")=="binding_symbol":binding_rows[k]=goods.rows[k]
			break
	selected=str(owned[0]) if not owned.is_empty() else ""
	_build()
	if Iron.eligible(profile) or School.eligible(profile):
		iron_counter=preload("res://app/iron_counter.gd").new();add_child(iron_counter);iron_counter.setup(profile,iron,iron_save)
		iron_counter.committed.connect(_iron_changed)
	refresh();_set_model()
func open_pair(kind:String)->void:
	if kind not in ["ring","ear"] or not iron_save.is_valid() or is_instance_valid(paired_popup) or not secondary_sites.has(kind+"_2") or secondary_sites[kind+"_2"].disabled:return
	paired_popup=preload("res://app/paired_accessory_dialog.gd").new();add_child(paired_popup);paired_popup.changed.connect(refresh);paired_popup.setup(profile,growth.book,iron_save,kind);paired_popup.popup_centered()
func _iron_changed():
	growth.book.iron_weapon_facts=iron.facts_for(Iron.hand(profile)).duplicate(true) if iron.equipped_state(profile).ok else {}
	receipt_item="";selected=iron.item_id;_set_model();refresh()


func _read(rel:String)->String:
	if source.is_empty() or not FileAccess.file_exists(source.path_join(rel)):return ""
	var f:=FileAccess.open(source.path_join(rel),FileAccess.READ)
	if f==null or f.get_length()>12*1024*1024:return ""
	return f.get_buffer(f.get_length()).get_string_from_ascii()

func _frame0(txt:String,section:String,prefix:String)->String:
	var needle:="["+section+"]"
	var start:=txt.find(needle)
	if start<0 or (start>0 and txt.unicode_at(start-1)!=10):return ""
	for ln in txt.substr(start+needle.length(),330).split("\n"):
		ln=ln.strip_edges()
		if ln.begins_with("["):break
		if ln.begins_with("Frame0="):
			var rel:=ln.trim_prefix("Frame0=").strip_edges().replace("\\","/").to_lower()
			if rel.begins_with(prefix) and rel.ends_with(".dds") and not rel.contains("..") and not rel.contains(":"):return rel
			break
	return ""

func _texture(rel:String,crop:bool=false)->Texture2D:
	if rel.is_empty() or source.is_empty():return null
	var path:=source.path_join(rel)
	if not FileAccess.file_exists(path):return null
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>8*1024*1024:return null
	var data:=f.get_buffer(f.get_length())
	if data.size()<128 or data.slice(0,4).get_string_from_ascii()!="DDS " or data.decode_u32(12)>1536 or data.decode_u32(16)>1536:return null
	var img:=Image.new()
	if img.load_dds_from_buffer(data)!=OK or img.is_empty():return null
	if img.is_compressed() and img.decompress()!=OK:return null
	if crop:
		var r:=img.get_used_rect()
		if r.size.x==0 or r.size.y==0:return null
		img=img.get_region(r)
	return ImageTexture.create_from_image(img)

func _icon(id:String)->Texture2D:
	if not icon_cache.has(id):
		icon_cache[id]=_texture(_frame0(item_index,"Item"+id,"data/itemminicon/")) if id.is_valid_int() and id.length()<=12 else null
	return icon_cache[id]

func _inventory()->Array:
	var a:Array=[]
	if profile.get("inventory") is Dictionary:
		for k in profile.inventory:
			var count=profile.inventory[k]
			if k is String and (count is int or count is float) and count>0 and floor(float(count))==float(count):a.append(k)
	a.sort();return a

func _place(n:Control,host:Control,pos:Vector2,dim:Vector2)->void:
	host.add_child(n);n.position=pos;n.size=dim
func _label(host:Control,s:String,pos:Vector2,dim:Vector2,fs:int=15,ink:Color=Color("#382417"))->Label:
	var l:=Label.new();_place(l,host,pos,dim);l.text=s;l.add_theme_font_size_override("font_size",fs);l.add_theme_color_override("font_color",ink);l.mouse_filter=MOUSE_FILTER_IGNORE
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;return l
func _button(s:String,host:Node,cb:Callable)->Button:
	var b:=Button.new();b.text=s;host.add_child(b);b.pressed.connect(cb);return b
func _skin(n:Control,tex:Texture2D,dim:Vector2,fallback:String)->void:
	n.custom_minimum_size=dim;n.size=dim
	if tex!=null:
		var t:=TextureRect.new();_place(t,n,Vector2.ZERO,dim);t.texture=tex;t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.mouse_filter=MOUSE_FILTER_IGNORE
	else:
		var r:=ColorRect.new();_place(r,n,Vector2.ZERO,dim);r.color=Color("#d4ae7e");r.mouse_filter=MOUSE_FILTER_IGNORE
		_label(n,fallback,Vector2(16,4),Vector2(dim.x-32,30),20)
func _box(bg:Color,edge:Color,width:int)->StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(width);s.set_corner_radius_all(3);s.set_content_margin_all(2);return s
func _slot(n:Button,active:bool,native:bool)->void:
	var fill:=Color(0,0,0,0) if native else Color("#704c37");var edge:=Color("#e1b785")
	n.add_theme_stylebox_override("normal",_box(fill,Color("#ffe181") if active else edge,2 if active else (0 if native else 1)))
	n.add_theme_stylebox_override("disabled",_box(fill,edge,0 if native else 1))
	n.add_theme_stylebox_override("hover",_box(Color(1,.83,.47,.13),Color("#fff0ad"),2))
	n.add_theme_stylebox_override("pressed",_box(Color(1,.8,.5,.24),Color("#fff0ad"),2));n.expand_icon=true
func _build()->void:
	var sc:=ScrollContainer.new();add_child(sc);sc.size_flags_vertical=SIZE_EXPAND_FILL;sc.size_flags_horizontal=SIZE_EXPAND_FILL
	var mid:=CenterContainer.new();sc.add_child(mid);mid.size_flags_horizontal=SIZE_EXPAND_FILL;mid.size_flags_vertical=SIZE_EXPAND_FILL
	var row:=HBoxContainer.new();mid.add_child(row);row.add_theme_constant_override("separation",16)
	equip_view=Control.new();equip_view.name="CharacterEquipment";row.add_child(equip_view);_skin(equip_view,backgrounds.equip,Vector2(399,499),"人物装备")
	bag_view=Control.new();bag_view.name="PlayerPack";row.add_child(bag_view);bag_view.custom_minimum_size=Vector2(345,499)
	var bg:=Control.new();bag_view.add_child(bg);_skin(bg,backgrounds.bag,Vector2(344,312),"背包")
	if equip_native:
		if backgrounds.title!=null:
			var t:=TextureRect.new();_place(t,equip_view,Vector2(137,7),Vector2(124,30));t.texture=backgrounds.title;t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;t.mouse_filter=MOUSE_FILTER_IGNORE
		else:_label(equip_view,"人物装备",Vector2(162,6),Vector2(130,28),18)
	# Readable locked slots do not imply that undocumented paper-doll slots are functional.
	var native_slots=paired_layout.slots.size()==8
	var logical_sites={6:"charm",7:"wrist",8:"ring",9:"ear"}
	var armors={1:"robe",2:"belt",3:"boots"}
	if native_slots:
		logical_sites={4:"ear",6:"ring",12:"ear_2",14:"ring_2"};armors={9:"robe",10:"belt",15:"boots"}
		# The paper doll has one generic accessory icon, not two labelled charm and wrist icons.
		# Retain both already-playable categories outside the original 395x499 graphic.
		equip_view.custom_minimum_size.y=553
		_label(equip_view,"单机饰品栏",Vector2(46,507),Vector2(100,35),15)
		for kind in ["charm","wrist"]:
			var a=SlotButton.new();_place(a,equip_view,Vector2(158 if kind=="charm" else 223,505),Vector2(46,39))
			if kind=="charm":a.name="CharmSlot";worn=a
			else:a.name="wristSlot"
			slots[kind]=a;a.pressed.connect(_show_slot.bind(kind));_slot(a,true,false)
	for i in 16:
		var c:int=i/4;var r:=i%4
		var x:float=[40.,242.,289.,335.][c]
		var b:=SlotButton.new();_place(b,equip_view,Vector2(x,51.+r*46),Vector2(39,39))
		var site: String=logical_sites.get(i,"")
		var kind=str(armors.get(i,"weapon" if i==5 else site))
		if native_slots and paired_layout.slots.has(kind):
			var box:Rect2i=paired_layout.slots[kind];b.position=Vector2(box.position);b.size=Vector2(box.size)
		if site in ["ear_2","ring_2"]:
			secondary_sites[site]=b;b.name=site+"Slot";b.disabled=true;b.focus_mode=FOCUS_NONE
			b.tooltip_text=("耳环2" if site=="ear_2" else "指环2")+" · 选择独立实物";b.pressed.connect(open_pair.bind(site.trim_suffix("_2")));_slot(b,false,equip_native);continue
		if i==5 and (Iron.eligible(profile) or School.eligible(profile)):
			# First inner column, second cell: native sword silhouette on Equip_BG.
			weapon_slot=b;b.name="RightHandWeaponSlot";b.expand_icon=true
			b.pressed.connect(func():
				var id=Iron.hand(profile)
				if Iron.available_item(profile,id):selected=id;page=maxi(0,owned.find(id)/PER_PAGE);refresh()
			)
		elif armors.has(i):
			var a_slot=armors[i];armor_slots[a_slot]=b;b.name="ArmorSlot_"+a_slot
			b.pressed.connect(func():
				var ix=owned.find(growth.book.armor.worn(profile,a_slot))
				if ix>=0:page=floori(ix/float(PER_PAGE));selected=owned[ix];receipt_item="";refresh()
			)
		elif site!="":
			if site=="charm":worn=b;b.name="CharmSlot"
			else:b.name=str(site)+"Slot"
			slots[site]=b;b.pressed.connect(_show_slot.bind(site));_slot(b,true,equip_native)
		else:
			b.disabled=true;b.tooltip_text="此槽尚未接入";b.focus_mode=FOCUS_NONE;_slot(b,false,equip_native)
	avatar=Avatar.new();avatar.name="RealPaperDoll";equip_view.add_child(avatar);avatar.position=Vector2(158,230);avatar.set_height_px(155)
	model_hint=_label(equip_view,"人物模型未载入",Vector2(88,126),Vector2(149,45),13);model_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	control_info=_label(equip_view,"",Vector2(46,231),Vector2(312,47),14)
	var labels=["生命","法力","攻击","防御","敏捷","幸运"]
	for i in 6:
		if not equip_native:_label(equip_view,labels[i]+"：",Vector2(62.,306.+i*20),Vector2(87,19),15)
		stat_values.append(_label(equip_view,"",Vector2(120.,306.+i*20),Vector2(95,19),15))
	power_info=Button.new();power_info.name="LocalBattlePower";_place(power_info,equip_view,Vector2(47,411),Vector2(207,28))
	power_info.pressed.connect(func():
		var d=AcceptDialog.new();d.title="本机战斗力 · 非原服公式";d.dialog_text=power_info.tooltip_text;d.min_size=Vector2i(520,180);add_child(d);d.confirmed.connect(d.queue_free);d.canceled.connect(d.queue_free);d.popup_centered()
	)
	appearance_note=_label(equip_view,"",Vector2(48,445),Vector2(318,37),13)
	appearance_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if breeder_allowed:
		breeder_button=preload("res://app/breeder_art.gd").control(source,"Equip_CultivationBtn","data/interface/equip/cultivationbtn","修行 · 保育员")
		breeder_button.name="BreederOpen";breeder_button.pressed.connect(func():breeder_requested.emit());_place(breeder_button,equip_view,Vector2(273,411),Vector2(111,28))

	for i in PER_PAGE:
		var x:=32.+(i%8)*35.;var y:=43.+floori(i/8.)*35.
		var b:=SlotButton.new();b.name="Cell%02d"%i;_place(b,bg,Vector2(x,y),Vector2(33,33));b.pressed.connect(_tap.bind(i))
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;cells.append(b)
		var q:=_label(b,"",Vector2(1,14),Vector2(30,17),11,Color.WHITE);q.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT;q.add_theme_color_override("font_outline_color",Color.BLACK);q.add_theme_constant_override("outline_size",4);quantities.append(q)
		var flag:=_label(b,"",Vector2.ZERO,Vector2(18,14),10,Color("#8cf7aa"));flag.add_theme_constant_override("outline_size",3);flags.append(flag)
	silver=_label(bg,"",Vector2(52,224),Vector2(81,19),13)
	spirit=_label(bg,"",Vector2(53,242),Vector2(85,16),12,Color("#9a0a73"))
	for i in [1,2]:_label(bg,"—",Vector2(53,242+i*17),Vector2(64,16),12)
	var info:=VBoxContainer.new();_place(info,bag_view,Vector2(8,315),Vector2(328,176));info.add_theme_constant_override("separation",4)
	var nav:=HBoxContainer.new();info.add_child(nav);nav.alignment=BoxContainer.ALIGNMENT_CENTER
	prev=_button("‹",nav,_change.bind(-1));page_info=Label.new();nav.add_child(page_info);next=_button("›",nav,_change.bind(1))
	experience_status_button=_button("经验药效",nav,func():open_experience_draughts());experience_status_button.name="ExperienceDraughtStatus"
	detail=Label.new();info.add_child(detail);detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.custom_minimum_size=Vector2(321,66);detail.add_theme_font_size_override("font_size",15)
	compare_button=_button("穿脱对比",nav,show_wear_comparison);compare_button.tooltip_text="只读比较实际穿脱前后的五维"
	receipt_note=Label.new();receipt_note.name="PurchaseMarker";nav.add_child(receipt_note)
	receipt_note.visible=false;receipt_note.custom_minimum_size.x=177;receipt_note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;receipt_note.mouse_filter=MOUSE_FILTER_IGNORE
	receipt_note.add_theme_color_override("font_color",Color("#f9dc90"));receipt_note.add_theme_font_size_override("font_size",15)
	var acts:=HBoxContainer.new();info.add_child(acts);acts.alignment=BoxContainer.ALIGNMENT_CENTER
	wear=_button("佩戴",acts,apply_wear);clear_wear=_button("卸下",acts,unwear);names_switch=_button("另一位角色",acts,_switch_model);back=_button("返回",acts,func():back_requested.emit())
	state_note=Label.new();info.add_child(state_note);state_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;state_note.add_theme_font_size_override("font_size",13);state_note.add_theme_color_override("font_color",Color("#ead3a0"))
# Local convenience only: do not save or infer recency from IDs or timestamps.
func show_purchase(id:String)->void:
	owned=_inventory()
	var i:=owned.find(id)
	if id.is_empty() or i<0:return
	receipt_item=id;selected=id;page=floori(i/float(PER_PAGE));refresh()
func _change(delta:int)->void:
	receipt_item=""
	page=clampi(page+delta,0,maxi(0,ceili(owned.size()/float(PER_PAGE))-1))
	selected=str(owned[page*PER_PAGE]) if page*PER_PAGE<owned.size() else "";refresh()
func _tap(i:int)->void:
	var idx:=page*PER_PAGE+i
	if idx>=0 and idx<owned.size():
		selected=str(owned[idx]);receipt_item="";refresh()
func view_active()->bool:
	if not is_inside_tree() or not is_visible_in_tree() or is_queued_for_deletion():return false
	for child in get_children():
		if child is Window and child.visible:return false
	return true
func current_owner()->bool:
	var role=Iron.Role.get_role(profile)
	return leader==int(role.get("leader",0))
func bag_binding(id:String,i:int)->Dictionary:return {"id":id,"i":i,"page":page,"revision":bag_revision,"leader":leader,"uid":int(Addition.record(profile,id).get("uid",0)),"quantity":int(profile.inventory.get(id,0))}
func quick_bag(binding:Dictionary)->void:
	if not view_active() or binding.get("revision")!=bag_revision or binding.get("page")!=page or binding.get("leader")!=leader:return
	var i=int(binding.get("i",-1));var id=str(binding.get("id",""));var ix=page*PER_PAGE+i
	if i<0 or i>=cells.size() or ix>=owned.size() or owned[ix]!=id or id not in _inventory() or cells[i].binding_snapshot()!=binding or binding!=bag_binding(id,i):return
	selected=id;receipt_item=""
	# Existing use routes continue to own the actual item/individual quote and
	# confirmation. This selects the exact clicked item; never the old selection.
	if binding_rows.has(id):
		binding_requested.emit(id);return
	if id==preload("res://game/pet_feed.gd").BALL:
		open_body_expball();return
	apply_wear()
# Backward-compatible single complete event helper for older QA scripts.
# The production slots use SourceSlotButton's own GUI event path, not this.
func _right_click(e:InputEvent,i:int)->void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and i>=0 and i<cells.size():
		var vp=get_viewport();cells[i].dispatch_right(e)
		var up=InputEventMouseButton.new();up.button_index=MOUSE_BUTTON_RIGHT;up.pressed=false
		if is_instance_valid(vp) and vp.has_meta(&"kx_bound_slot_right_press"):
			var gate=vp.get_meta(&"kx_bound_slot_right_press")
			if is_instance_valid(gate):gate._input(up)
func worn_binding(kind:String,slot:String,id:String,uid:int)->Dictionary:return {"kind":kind,"slot":slot,"id":id,"uid":uid,"revision":bag_revision,"leader":leader}
func quick_worn(binding:Dictionary)->void:
	if not view_active() or not current_owner() or Addition.inspect(profile).is_empty() or binding.get("revision")!=bag_revision or binding.get("leader")!=leader:return
	var kind=str(binding.get("kind",""));var slot=str(binding.get("slot",""));var id=str(binding.get("id",""));var b
	if kind=="secondary":
		b=secondary_sites.get(slot)
		if b==null or b.binding_snapshot()!=binding:return
		var q=preload("res://game/paired_reserve.gd").inspect(profile)
		var which=slot.trim_suffix("_2")
		var uid=str(q.get("slots",{}).get(which,""))
		if (uid=="" and int(binding.uid)!=0) or (uid!="" and (uid!=str(binding.uid) or q.get("pieces",{}).get(uid,{}).get("id")!=id)):return
		open_pair(which);return
	var actual=""
	if kind=="accessory":b=slots.get(slot);actual=Gear.worn(profile,slot)
	elif kind=="armor":b=armor_slots.get(slot);actual=growth.book.armor.worn(profile,slot)
	elif kind=="weapon":b=weapon_slot;actual=Iron.hand(profile)
	if b==null or b.binding_snapshot()!=binding or id=="" or actual!=id or int(Addition.record(profile,id).get("uid",0))!=int(binding.uid) or id not in _inventory():return
	selected=id;receipt_item="";unwear()
func bind_worn(b,kind:String,slot:String,id:String,label:String)->void:
	if id=="":b.clear_slot();b.tooltip_text=label+" · 未佩戴";return
	var mark=Addition.record(profile,id)
	b.bind_slot(Detail.tooltip(self,id,_name(id),b.icon,int(profile.inventory.get(id,0)),{},false,true),worn_binding(kind,slot,id,int(mark.get("uid",0))),quick_worn)
func open_vital_draughts(item:String="")->void:
	if not iron_save.is_valid() or is_instance_valid(vital_popup) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var popup=preload("res://app/vital_draughts_window.gd").new();vital_popup=popup;add_child(popup)
	popup.updated.connect(func(msg):
		receipt_item="";refresh();state_note.text=msg
	)
	popup.open(profile,source,growth.initials,iron_save,item)
func open_experience_draughts(item:String="")->void:
	if not iron_save.is_valid() or is_instance_valid(experience_popup) or experience_model.target(profile,"hero").is_empty():return
	experience_model.load_source(source,growth.initials,profile.has(ExperienceDraught.KEY))
	var popup=preload("res://app/experience_draughts_window.gd").new();experience_popup=popup;add_child(popup)
	popup.updated.connect(func(msg):receipt_item="";refresh();state_note.text=msg)
	popup.open(profile,experience_model,iron_save,item)
func open_permanent_draughts(item:String="")->void:
	if not iron_save.is_valid() or is_instance_valid(permanent_popup) or not Permanent.FACTS.has(item) or not permanent_model.available_item(item):return
	var popup=preload("res://app/permanent_draughts_window.gd").new();permanent_popup=popup;add_child(popup)
	popup.updated.connect(func(msg):receipt_item="";refresh();state_note.text=msg)
	popup.open(profile,permanent_model,iron_save,item)
func open_body_expball()->void:
	if not iron_save.is_valid() or is_instance_valid(body_ball_popup) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var popup=preload("res://app/body_expball_window.gd").new();body_ball_popup=popup;add_child(popup)
	popup.updated.connect(func(msg,kind):
		ball_row=popup.model.source_model.ball_row.duplicate(true)
		if kind=="buy" and int(profile.inventory.get(preload("res://game/pet_feed.gd").BALL,0))>0:show_purchase(preload("res://game/pet_feed.gd").BALL)
		else:
			receipt_item="";refresh()
		state_note.text=msg
	)
	popup.open(profile,source,growth.book.values,iron_save)
func _show_worn()->void:_show_slot("charm")
func _show_slot(slot:String)->void:
	var idx:=owned.find(Gear.worn(profile,slot))
	if idx>=0:page=floori(idx/float(PER_PAGE));selected=owned[idx];refresh()
func _switch_model()->void:
	leader=1-leader;_set_model();refresh()
func _set_model()->void:
	var id:="player_0001" if leader==0 else "player_0003"
	var ok:bool=not source.is_empty() and avatar.configure(source,id,"idle",Iron.actor_visual(profile,growth.book.iron_weapon_facts,id))
	avatar.visible=ok;model_hint.visible=not ok
	model_evidence=avatar.info() if ok else {"native":false}
func _held_egg_name(id:String)->String:
	if id==EggPacks.Crystal.EGG and profile.has(EggPacks.Crystal.KEY) and int(profile.get("inventory",{}).get(id,0))>0 and growth!=null and growth.initials!=null:
		var verified=EggPacks.source(source,growth.initials)
		return EggPacks.Crystal.NAME if not verified.crystal_binding.is_empty() and not verified.ledger(profile).is_empty() else ""
	for box in EggPacks.City.ROUTES:
		if EggPacks.City.ROUTES[box][1]==id and profile.has(EggPacks.GoldEgg.KEY) and growth!=null and growth.initials!=null and source!="" and int(profile.get("inventory",{}).get(id,0))>0:
			var svc=EggPacks.source(source,growth.initials);return str(svc.facts.get(id,{}).get("name","")) if not svc.ledger(profile).is_empty() else ""
	if EggPacks.EGGS.has(id):return str(EggPacks.EGGS[id].name)
	if growth==null or growth.initials==null or source=="" or not profile.has(EggPacks.DIRECT_KEY) or not profile.get("inventory",{}).has(id):return ""
	var direct=profile[EggPacks.DIRECT_KEY]
	if not direct is Dictionary:return ""
	var purchased=direct.get("receipts",{})
	if not purchased is Dictionary or not purchased.values().any(func(r):return r is Dictionary and r.get("id")==id):return ""
	return str(EggPacks.source(source,growth.initials).facts.get(id,{}).get("name",""))
func _name(id:String)->String:
	if id==Purse.ID:return Purse.NAME
	if id==EggPacks.Heart.PACK:return "五行蛋宠之心礼包"
	if id==EggPacks.Heart.HEART:return "蛋宠之心"
	if Pact.NAMES.has(id):return Pact.NAMES[id]
	if PetBook.S.REF.has(id):
		var c=PetBook.source(source)
		if c!=null and c.facts.has(id):return str(c.facts[id].name)
	if preload("res://game/city_fish_source.gd").EXPECTED.has(id):return preload("res://game/city_fish_source.gd").EXPECTED[id][0]
	if id==preload("res://game/distilled_crystal.gd").ITEM and not preload("res://game/distilled_crystal.gd").inspect(profile).get("pieces",{}).is_empty():return "圣兽魔晶（提炼记录见幻兽喂食）"
	if id==Immortal.GRASS:return "幻化幸运草"
	if vital_rows.has(id):return str(vital_rows[id].name)
	if Permanent.FACTS.has(id):return str(Permanent.FACTS[id][0])
	if ExperienceDraught.FACTS.has(id):return str(ExperienceDraught.FACTS[id][0])
	if Permanent.PAUSED_PET.has(id):return str(Permanent.PAUSED_PET[id])+"（原暂停）"
	if EggPacks.is_pack(id):return EggPacks.pack_info(id).name
	var held_label=_held_egg_name(id);if held_label!="":return held_label+"蛋"
	if id==Immortal.COOK_BUN:return "厨神包点"
	if id in [Immortal.BOTTLE,Immortal.CRYSTAL]:return Immortal.NAMES[id]
	if Practice.FACTS.has(id):return str(Practice.FACTS[id][0])+"（在线练功）"
	if id==DoublePotion.ID:return "小瓶双倍经验药水（待源核）"
	if id==DoublePotion.LARGE_ID:return "双倍经验药水（待源核）"
	if id==Incense.ID:return "避魔香（待源核）"
	if id in Scroll.IDS:return "回城卷（待源核）"
	if feed_row.get("id","")==id and id!="":return str(feed_row.name)
	if ball_row.get("id","")==id and id!="":return str(ball_row.name)
	if care_rows.has(id):return str(care_rows[id].name)
	if raw_facts.has(id):return str(raw_facts[id].name)
	if Addition.dragon_rank(id)>0:return str(Addition.dragon_rank(id))+"阶龙魂"
	if id==Addition.SOUL_BASIC:return "斑斓石"
	if id==Addition.REFINE_STONE:return "精炼石"
	if binding_rows.has(id):return str(binding_rows[id].name)
	if id=="8003003":return "强化斑斓石"
	if Addition.pack_rank(id)>0:return "+%d补天石礼包"%Addition.pack_rank(id)
	if id==Addition.STONE:return "补天石（追加材料）"
	if id==Addition.DRILL:return "开天宝锥"
	if id==Addition.DRILL2:return "辟地宝钻"
	if Addition.gem_id(id):return Addition.gem_name(id)
	if id==Addition.GOLD_ORE:return "品质10的金矿"
	if id==Addition.BLOOD:return "血脂石"
	if id==Addition.BLOOD3:return "三宝血脂石礼包"
	if id==Addition.BLOOD10:return "至尊血脂石包"
	if growth.book.quality_source!=null and growth.book.quality_source.gem.get("id")==id:return "白碧石"
	if growth.book.catalog.items.get(id,{}).has("quality_rank"):return growth.book.quality_source.label(id)+Addition.display(profile,id)
	if growth.book.catalog.items.has(id) and not Addition.record(profile,id).is_empty():return str(growth.book.catalog.items[id].szName)+Addition.display(profile,id)
	if growth.book.armor.rows.has(id):
		var row=growth.book.armor.rows[id]
		return str(row.name)+("〔品质%d〕"%int(row.quality_rank) if int(row.get("quality_rank",0))>0 else "")+Addition.display(profile,id)
	if iron.entries.has(id):
		var r=iron.entries[id]
		return str(r.name)+("〔品质%d〕"%int(r.quality_rank) if int(r.get("quality_rank",0))>0 else "")+Addition.display(profile,id)
	return str(growth.book.catalog.items.get(id,{}).get("szName",medicine_rows.get(id,{}).get("name","物品 "+id)))
func _eligible(id:String)->String:
	if not id in owned:return "请选择已获得的物品。"
	if preload("res://game/city_fish_source.gd").EXPECTED.has(id):return "鱼商货品，可放在行囊；不用它直接治疗或自动交任务。"
	if id==Immortal.GRASS:return "超出免费幻化次数时真实消耗，不能佩戴或手动加次数。"
	if Iron.recognized(profile,id) and iron_counter!=null:
		if leader!=int(Iron.Role.get_role(profile).get("leader",-1)):return "武器只配置所建主角，请切回本人。"
		if not iron_save.is_valid():return "当前不可修改武器。"
		var svc=iron.members.get(id)
		if svc==null:return "原剑资料缺失；不更改背包。"
		# Checking a candidate should not replace the selected catalogue or active hand facts.
		var ready=iron_mode_check(id,"wear");return "" if ready.ok else str(ready.message)
	if growth.book.armor.rows.has(id):
		if not _armor_owner():return "防具属于第一主角，请切回本人。"
		if not iron_save.is_valid():return "当前不可改动防具。"
		return growth.book.armor.can_wear(profile,id)
	if id=="8003003":return "高等等级锻造材料，不可佩戴。"
	if id==Addition.STONE or Addition.pack_rank(id)>0:return "装备追加材料，不可佩戴。"
	if id=="8003013" and growth.book.quality_source.gem.get("id")==id:return "品质材料：在品质改良窗口使用，不可佩戴。"
	if Vital.FACTS.has(id):return "临时丹药不可佩戴。请在战外右键使用。"
	if Permanent.PAUSED_PET.has(id):return "原幻兽永久丹暂停使用。保留实物，不消耗。"
	if Permanent.FACTS.has(id):return "永久自由点丹不可佩戴，战外确认使用。"
	if ExperienceDraught.FACTS.has(id):return "经验丹不可佩戴，战外选择真实身体确认。"
	if medicine_rows.has(id):return "战斗药不可佩戴。"
	if care_rows.has(id):return "幻兽忠诚丹不可佩戴。"
	if feed_row.get("id","")==id and id!="":return "圣兽魔晶不可佩戴。"
	if ball_row.get("id","")==id and id!="":return "经验值球不可佩戴。"
	if binding_rows.has(id):return "原绑定符不可佩戴；右键进入装备绑定。"
	if not growth.book.catalog.items.has(id):return "尚未接入使用规则。"
	if not current_owner():return "请切回本人。装备用于实际主角。"
	if not iron_save.is_valid() and not training_preview:return "当前不可写入本人装备档。"
	if not Addition.usable(profile,id,growth.book.catalog.items[id]):return "耐久为0或资料未核；请先特修。"
	if Gear.worn(profile,Gear.slot_for(id))==id:return "已佩戴"
	if int(profile.get("level",0))<int(growth.book.catalog.items[id].usRequiredLevel):return "需Lv.%d，当前Lv.%d"%[int(growth.book.catalog.items[id].usRequiredLevel),int(profile.get("level",1))]
	return ""
func iron_mode_check(id:String,op:String)->Dictionary:
	if School.eligible(profile):return iron.check_for(profile,id,op)
	var svc=iron.members.get(id)
	if svc==null:return {"ok":false,"message":"未核实原剑。"}
	return svc.check(profile,op,iron.equipped_state(profile).ok)
func _armor_owner()->bool:
	var role=Iron.Role.get_role(profile);return leader==int(role.get("leader",0))
func change_armor(remove:bool)->void:
	if not _armor_owner():return
	var result=growth.book.armor.change(profile,selected,remove,iron_save);state_note.text=result.message;refresh()
func open_egg_package()->void:
	if not iron_save.is_valid() or is_instance_valid(egg_popup) or not EggPacks.is_pack(selected) or not selected in _inventory():return
	var popup=preload("res://app/egg_package_window.gd").new();egg_popup=popup;add_child(popup)
	popup.opened.connect(func(msg,id):show_purchase(id);state_note.text=msg)
	popup.open(profile,source,growth.initials,selected,iron_save)
func open_pact():
	if not Pact.NAMES.has(selected) or not iron_save.is_valid() or is_instance_valid(pact_window) or growth.initials==null or not Pact.ledger(profile).get("held",{}).get(selected,0) or Pact.source_sig(source)=="":return
	var w=preload("res://app/pet_soul_pact_window.gd").new();pact_window=w;add_child(w)
	w.updated.connect(func(msg):receipt_item="";refresh();state_note.text=msg)
	w.open(profile,source,growth.initials,selected,iron_save)
func open_golden_purse()->void:
	if selected!=Purse.ID or not iron_save.is_valid() or is_instance_valid(purse_popup) or not selected in _inventory():return
	var svc=preload("res://game/local_spirit_shop.gd").new()
	if not svc.prepare(source,false):state_note.text=svc.why;return
	var q=Purse.redemption(profile,svc)
	if not q.ok:state_note.text=q.message;return
	var before=profile.duplicate(true);var id=q.uid;var amt=int(q.payout)
	var d=ConfirmationDialog.new();purse_popup=d;d.name="RedeemGoldenPurse";d.title=Purse.NAME
	d.dialog_text="打开后销毁这一个已签发的实物袋，增加 %d 普通银。\n原袋500万两；本机按购买时的折算，不产生灵石。"%amt
	d.get_ok_button().text="确认开启";d.get_cancel_button().text="保留"
	add_child(d);d.canceled.connect(d.queue_free);d.close_requested.connect(d.queue_free)
	d.confirmed.connect(func():
		var check=Purse.redemption(profile,svc)
		if profile!=before or not check.ok or check.get("uid")!=id or check.get("payout")!=amt:state_note.text="确认已失效，不开袋。";d.queue_free();return
		var result=iron_save.call(check.profile.duplicate(true))
		if not result is Dictionary or not result.get("ok",false):state_note.text="保存失败，实物与银两不变。";d.queue_free();return
		profile.clear();profile.merge(check.profile,true);receipt_item="";refresh();state_note.text="已打开实名黄金袋，普通银 +%d。"%amt;d.queue_free()
	);d.popup_centered()
func open_bag_pet_book():
	if not iron_save.is_valid() or not PetBook.S.REF.has(selected) or selected not in _inventory() or is_instance_valid(bag_pet_book_window):return
	bag_pet_book_window=preload("res://app/bag_pet_book_window.gd").new();add_child(bag_pet_book_window)
	bag_pet_book_window.changed.connect(func(msg):refresh();state_note.text=msg)
	bag_pet_book_window.open(profile,selected,source,growth.initials,growth.book.pet_core,iron_save)

func apply_wear()->void:
	if not view_active():return
	if selected==Addition.STONE or Addition.pack_rank(selected)>0 or selected in [Addition.REFINE_STONE,Addition.DRILL,Addition.DRILL2]:
		if material_open.is_valid() and selected in _inventory():material_open.call(selected)
		return
	if selected==Purse.ID:open_golden_purse();return
	if selected==EggPacks.Heart.HEART:
		state_note.text="实际携蛋宠之心至原仙隐城1000益悠(258,213)，按F兑换；不远程付费。";return
	if selected==EggPacks.Heart.PACK:
		if not iron_save.is_valid() or is_instance_valid(school_heart_popup):return
		var w=preload("res://app/school_heart_pack_window.gd").new();school_heart_popup=w;add_child(w)
		w.changed.connect(func(msg):receipt_item="";refresh();state_note.text=msg)
		w.open(profile,source,iron_save);return
	if Pact.NAMES.has(selected):open_pact();return
	if PetBook.S.REF.has(selected):open_bag_pet_book();return
	if ExperienceDraught.FACTS.has(selected):open_experience_draughts(selected);return
	if Permanent.FACTS.has(selected):open_permanent_draughts(selected);return
	if Permanent.PAUSED_PET.has(selected):return
	if EggPacks.is_pack(selected):open_egg_package();return
	if _held_egg_name(selected)!="":open_held_egg();return
	if selected==Immortal.COOK_BUN:
		if cook_bun_open.is_valid() and selected in _inventory():cook_bun_open.call("bun",2)
		return
	if selected==Immortal.BOTTLE:
		if vessel_open.is_valid() and selected in _inventory():vessel_open.call()
		return
	if Practice.FACTS.has(selected):
		if bless_open.is_valid() and selected in _inventory():bless_open.call(selected)
		return
	if selected in DoublePotion.IDS:
		if potion_open.is_valid() and selected in _inventory():potion_open.call(selected)
		return
	if selected==Incense.ID:
		if incense_open.is_valid() and selected in _inventory():incense_open.call()
		return
	if selected in Scroll.IDS:
		if return_scroll_open.is_valid() and selected in _inventory():return_scroll_open.call(selected)
		return
	if growth.book.armor.rows.has(selected):change_armor(false);return
	if Iron.recognized(profile,selected) and iron_counter!=null:
		if leader==int(Iron.Role.get_role(profile).get("leader",-1)) and Iron.hand(profile)!=selected and iron.members.has(selected):iron_counter.choose(selected);iron_counter.switch()
		return
	owned=_inventory()
	var reason:=_eligible(selected)
	if not reason.is_empty():state_note.text=reason;refresh();return
	change_accessory(false)
func change_accessory(remove:bool)->void:
	if Addition.inspect(profile).is_empty():state_note.text="装备独立凭据异常；不改变穿戴。";return
	if not current_owner():state_note.text="请切回本人；不替另一角色穿脱。";return
	if not iron_save.is_valid() and not training_preview:state_note.text="当前没有可写本人档，未改变装备。";return
	var c=profile.duplicate(true);var slot=Gear.slot_for(selected)
	var r:Dictionary=growth.unequip(c,slot) if remove else growth.equip(c,selected)
	if not r.ok:state_note.text=str(r.message);refresh();return
	if iron_save.is_valid():
		var saved=iron_save.call(c.duplicate(true))
		if not saved is Dictionary or not saved.get("ok",false):
			state_note.text="存档失败，原穿戴和背包均保留。";refresh();return
	# Same dictionary object, so the owning app uses exactly the committed row.
	profile.assign(c)
	if training_preview and not iron_save.is_valid():profile_changed.emit()
	state_note.text=str(r.message);refresh()
func unwear()->void:
	if not view_active() or not current_owner():return
	if growth.book.armor.rows.has(selected):change_armor(true);return
	if Iron.recognized(profile,selected) and iron_counter!=null:
		if leader==int(Iron.Role.get_role(profile).get("leader",-1)) and Iron.hand(profile)==selected and iron.members.has(selected):iron_counter.choose(selected);iron_counter.switch()
		return
	var slot:=Gear.slot_for(selected);var id:=Gear.worn(profile,slot)
	if id=="" or selected!=id or id not in _inventory():return
	change_accessory(true)
func own_addition_text(id:String)->String:
	var facts=growth.book.addition_source;var item=facts.row(id);var stat=str(item.get("stat",""));var mark=Addition.record(profile,id)
	if stat not in ["atk","def","spd"] or mark.is_empty() or int(mark.rank)==0:return ""
	var extra=facts.extra(profile,id,stat)
	if extra==[0,0]:return ""
	return "追加属性：%s +%d%%、固定 +%d（仅本件正常佩戴时生效）"%[{"atk":"攻击","def":"防御","spd":"敏捷"}[stat],extra[0],extra[1]]
func refresh()->void:
	bag_revision+=1;bag_addition_policy=preload("res://game/addition_smith.gd").config();owned=_inventory()
	# A successfully consumed last stack can remove the selected bag ID. Normalize
	# before painting quantities/details or accepting another click.
	if selected not in owned:
		selected="" if owned.is_empty() else str(owned[clampi(page*PER_PAGE,0,owned.size()-1)])
		receipt_item=""
	var pages:=maxi(1,ceili(owned.size()/float(PER_PAGE)));page=clampi(page,0,pages-1)
	var is_recent:=receipt_item!="" and selected==receipt_item and selected in owned
	page_info.text=(" %d / %d "%[page+1,pages]) if is_recent else (" %d / %d 页 · %d 种物品 "%[page+1,pages,owned.size()])
	prev.disabled=page==0;next.disabled=page+1>=pages;receipt_note.visible=is_recent
	if is_instance_valid(experience_status_button):experience_status_button.visible=not is_recent and (profile.has(ExperienceDraught.KEY) or owned.any(func(k):return ExperienceDraught.FACTS.has(k)))
	if is_recent:
		receipt_note.text="刚买到 · %s　共 %d"%[_name(selected),int(profile.inventory[selected])];receipt_note.tooltip_text=receipt_note.text

	for i in PER_PAGE:
		var idx:=page*PER_PAGE+i;var id:=str(owned[idx]) if idx<owned.size() else ""
		var cell:Button=cells[i];cell.disabled=id.is_empty();cell.set_meta("item_id",id);cell.icon=null if id.is_empty() else _icon(id)
		cell.text="" if cell.icon!=null or id.is_empty() else (_name(id).left(1) if preload("res://game/city_fish_source.gd").EXPECTED.has(id) or growth.book.catalog.items.has(id) or growth.book.armor.rows.has(id) or medicine_rows.has(id) or vital_rows.has(id) or ExperienceDraught.FACTS.has(id) or Practice.FACTS.has(id) or Permanent.FACTS.has(id) or Permanent.PAUSED_PET.has(id) or care_rows.has(id) or feed_row.get("id","")==id or ball_row.get("id","")==id or binding_rows.has(id) or Pact.NAMES.has(id) or iron.entries.has(id) else "?")
		if id.is_empty():cell.clear_slot()
		else:cell.bind_slot(Detail.tooltip(self,id,_name(id),cell.icon,int(profile.inventory[id])),bag_binding(id,i),quick_bag)
		quantities[i].text=str(int(profile.inventory[id])) if not id.is_empty() else ""
		flags[i].text="购" if is_recent and id==selected else ("佩" if not id.is_empty() and (Gear.worn(profile,Gear.slot_for(id))==id or (growth.book.armor.rows.has(id) and growth.book.armor.worn(profile,growth.book.armor.rows[id].slot)==id) or (Iron.recognized(profile,id) and Iron.mode(profile,growth.book.iron_weapon_facts)==id)) else "");_slot(cell,not id.is_empty() and id==selected,bag_native)
	var created=preload("res://game/role_creation.gd").get_role(profile)
	var main_hero=leader==(0 if created.is_empty() else int(created.leader))
	compare_button.visible=main_hero and not is_recent and (growth.book.catalog.items.has(selected) or growth.book.armor.rows.has(selected))
	for slot in slots:
		var id:=Gear.worn(profile,slot) if main_hero else "";var sb:Button=slots[slot]
		sb.icon=null if id.is_empty() else _icon(id);sb.text=Gear.SLOTS[slot].left(1) if sb.icon==null else ""
		sb.tooltip_text="%s槽 · %s"%( [Gear.SLOTS[slot],("未佩戴" if id=="" else _name(id))] )
		if id!="" and slot in ["ring","ear"]:
			var mark=preload("res://game/addition_state.gd").record(profile,id)
			if not mark.is_empty():sb.tooltip_text+="\n"+preload("res://game/paired_reserve.gd").details({"id":id,"uid":mark.uid,"wear":mark.get("wear",0),"mark":mark}).strip_edges()
		sb.disabled=id=="";_slot(sb,id!="" and id==selected,equip_native);bind_worn(sb,"accessory",slot,id,Gear.SLOTS[slot])
	silver.text=str(int(profile.get("gold",0)));silver.tooltip_text="本机战斗与委托所得银两"
	var a_spirit=preload("res://game/local_spirit_shop.gd").ledger(profile)
	spirit.text=str(a_spirit.get("balance","—"));spirit.tooltip_text="本机战斗获得的灵石；不使用真实货币或赠灵石。"
	for slot in armor_slots:
		var id=growth.book.armor.worn(profile,slot) if main_hero else "";var b:Button=armor_slots[slot];b.disabled=id=="";b.icon=_icon(id) if id!="" else null
		b.text=(growth.book.armor.LABEL[slot].left(1) if id!="" and b.icon==null else "");b.tooltip_text=growth.book.armor.LABEL[slot]+" · "+(_name(id) if id!="" else "未装备");_slot(b,id!="" and id==selected,equip_native);bind_worn(b,"armor",slot,id,growth.book.armor.LABEL[slot])
	var subledger=preload("res://game/paired_reserve.gd").inspect(profile)
	for key in secondary_sites:
		var kind=str(key).trim_suffix("_2");var uid=subledger.get("slots",{}).get(kind,"");var rec=subledger.get("pieces",{}).get(uid,{})
		var b:Button=secondary_sites[key];b.disabled=not main_hero or not iron_save.is_valid() or subledger.is_empty()
		b.icon=_icon(rec.id) if not rec.is_empty() and main_hero else null
		b.tooltip_text=("指环2" if kind=="ring" else "耳环2")+" · "+((_name(rec.id)+"\n"+preload("res://game/paired_reserve.gd").details(rec).strip_edges()) if not rec.is_empty() and main_hero else ("空 · 选择实际拥有的单件" if main_hero else "未给同伴配本人的装备"))
		if not main_hero:b.clear_slot();b.tooltip_text="未给同伴配本人的装备"
		elif rec.is_empty():b.bind_slot({"title":"指环2" if kind=="ring" else "耳环2","description":"空槽 · 选择独立实际物品","right_hint":"左/右键打开该副槽"},worn_binding("secondary",key,"",0),quick_worn)
		else:b.bind_slot(Detail.tooltip(self,rec.id,Detail.base_name(self,rec.id),b.icon,1,preload("res://game/paired_reserve.gd").mark_of(rec),true,true),worn_binding("secondary",key,rec.id,int(rec.uid)),quick_worn)

	# Keep actual worn icons/names and visual appearance explicitly separate.
	var hand=Iron.actor_visual(profile,growth.book.iron_weapon_facts,"player_0001" if leader==0 else "player_0003")
	appearance_note.text="示范造型（非实际穿戴）" if hand=="demo" else (("右手："+_name(Iron.hand(profile))+" · 原模型" if hand!="" else "右手：无已核实外观")+"\n衣、鞋、带、饰品目前仅属性")
	if is_instance_valid(breeder_button):breeder_button.visible=main_hero
	var equipped_names=[]
	var hand_record:=Iron.hand(profile)
	if main_hero and School.eligible(profile) and Iron.mode(profile,growth.book.iron_weapon_facts)!="" and hand=="":
		appearance_note.text="右手："+_name(hand_record)+" · 仅实战属性\n暂无原武器外观/动作，不借剑"
		equipped_names.append("缺原外形："+str(growth.book.iron_weapon_facts.get("visual_reason","")))
	elif main_hero and hand_record!="" and hand!="demo" and hand=="":equipped_names.append("右手记录未核实，未假挂")
	for slot in armor_slots:
		var worn_id=growth.book.armor.worn(profile,slot) if main_hero else ""
		if worn_id!="":equipped_names.append(growth.book.armor.LABEL[slot]+"："+_name(worn_id))
	for slot in slots:
		var worn_id=Gear.worn(profile,slot) if main_hero else ""
		if worn_id!="":equipped_names.append(Gear.SLOTS[slot]+"："+_name(worn_id))
	if main_hero:
		for t in subledger.get("slots",{}):
			var q=subledger.pieces[subledger.slots[t]];equipped_names.append(("指环2" if t=="ring" else "耳环2")+"："+Detail.base_name(self,q.id)+" #"+str(int(q.uid)))
	appearance_note.tooltip_text="；".join(equipped_names) if not equipped_names.is_empty() else "原皮肤与源动作保持。不能用相似装备模型代替。"
	appearance_note.mouse_filter=MOUSE_FILTER_STOP
	if is_instance_valid(iron_counter):iron_counter.visible=main_hero
	if is_instance_valid(weapon_slot):
		var armed=main_hero and Iron.mode(profile,growth.book.iron_weapon_facts) not in ["","demo"]
		weapon_slot.disabled=not armed;weapon_slot.icon=_icon(hand_record) if armed else null
		weapon_slot.text=_name(hand_record).left(1) if armed and weapon_slot.icon==null else ""
		weapon_slot.tooltip_text="右手 · "+_name(hand_record)+"（点击查看属性）" if armed else "右手 · 未佩戴已核实武器"
		_slot(weapon_slot,armed and selected==hand_record,equip_native);bind_worn(weapon_slot,"weapon","right_hand",hand_record if armed else "","主手")
	var who:="第一主角" if main_hero else "第二主角"
	if main_hero and not created.is_empty():who=created.name
	control_info.text="%s   Lv.%d\n经验  %d / %d"%[who,int(profile.get("level",1)),int(profile.get("xp",0)),preload("res://game/experience_progression.gd").threshold(profile,"hero",int(profile.get("level",1)),int(growth.book.values.level_xp))]
	var sim=Sim.new().setup(growth.book);sim.start(profile,1);var stats:Dictionary=sim.units["hero1" if main_hero else "hero2"]
	var power:Dictionary=stats.get("local_battle_power",{})
	power_info.text="本机战斗力："+str(power.total) if not power.is_empty() else "本机战斗力未核"
	power_info.tooltip_text=preload("res://game/local_battle_power.gd").text(power)
	var numbers=[stats.max_hp,stats.max_mp,stats.atk,stats.def,stats.spd,"—"]
	for i in 6:stat_values[i].text=str(numbers[i])
	stat_values[5].tooltip_text="单机战斗未实现幸运，不能从客户端界面推算。"
	wear.text="使用" if selected in Scroll.IDS or selected==Incense.ID or selected in DoublePotion.IDS or ExperienceDraught.FACTS.has(selected) or Permanent.FACTS.has(selected) or Practice.FACTS.has(selected) or selected in [Immortal.BOTTLE,Immortal.COOK_BUN] else "佩戴"
	var msg:=_eligible(selected);wear.disabled=not msg.is_empty();wear.tooltip_text=msg if not msg.is_empty() else "佩戴于第一主角；下场战斗使用。";clear_wear.disabled=not main_hero or Gear.worn(profile,Gear.slot_for(selected))!=selected or selected.is_empty()
	if selected==Purse.ID:
		wear.text="打开";wear.disabled=not iron_save.is_valid() or not Purse.config().get("allow_earned_spirit",false);clear_wear.disabled=true
		detail.text="右键打开购买时签发的实物；显示实际到账再确认。原袋500万两，不收取第二次灵石。"
	elif Pact.NAMES.has(selected):
		wear.text="使用";wear.disabled=not iron_save.is_valid() or not Pact.ledger(profile).get("held",{}).get(selected,0);wear.tooltip_text="右键或使用：选择真实出生个体，确认后只消费一份原物。";clear_wear.disabled=true;detail.text="%s · 不改变幻兽属性。待解约为5天，重新签订需再使用一份原血契。"%Pact.NAMES[selected]
	elif selected==Immortal.GRASS:
		wear.disabled=true;clear_wear.disabled=true;detail.text="幻化幸运草 ×%d · 只在真实确认额外幻化时消耗，不直接加经验或次数。"%int(profile.inventory.get(selected,0))
	elif ExperienceDraught.FACTS.has(selected):
		var mode=experience_model.cfg.get("mode","guide");wear.disabled=not iron_save.is_valid() or not experience_model.available_item(selected);wear.tooltip_text="战外选择该经验丹实际拥有的个体。";clear_wear.disabled=true
		detail.text="%s ×%d · 普通胜实际自身经验 +%d%%（%s）\n原两表均100%%、官网逐阶5/10/15/20%%。同身体同组不叠，非全队。"%[ExperienceDraught.FACTS[selected][0],int(profile.inventory.get(selected,0)),ExperienceDraught.percentage(selected,mode),"官网指南" if mode=="guide" else "客户端表"]
	elif Permanent.FACTS.has(selected):
		var fact=Permanent.FACTS[selected];wear.disabled=not iron_save.is_valid() or not permanent_model.available_item(selected);wear.tooltip_text="战外确认原一次性自由点丹。";clear_wear.disabled=true
		detail.text="%s ×%d · 永久自由属性点+1 · %s\n每种每身体一次；确认后到人物或元婴配点。%s"%[fact[0],int(profile.inventory.get(selected,0)),"限人物" if fact[2]=="hero" else "人物／元婴","" if permanent_model.available_item(selected) else "原表或规则不符，未开放。"]
	elif Permanent.PAUSED_PET.has(selected):
		wear.disabled=true;clear_wear.disabled=true;detail.text="%s ×%d · 原物品写暂停使用。保留实物，不改幻兽出生值或成长。"%[Permanent.PAUSED_PET[selected],int(profile.inventory.get(selected,0))]
	elif PetBook.S.REF.has(selected):
		var bs=PetBook.source(source);var mapped=bs!=null and bs.facts.has(selected)
		wear.text="选择幻兽";clear_wear.disabled=true;wear.disabled=not mapped or not iron_save.is_valid() or PetBook.wallet(profile).is_empty()
		detail.text=("%s ×%d · 原幻兽技能书。右键或「选择幻兽」，点自己的实际宠物头像后，再确认消耗一本。不会扣第二次灵石。"%[bs.facts[selected].name,int(profile.inventory.get(selected,0))]) if mapped else "原书、物品或技能外键缺失；保留物品，暂不可学。"
		wear.tooltip_text=detail.text
	elif selected in [EggPacks.Heart.PACK,EggPacks.Heart.HEART]:
		wear.text="使用" if selected==EggPacks.Heart.PACK else "兑换指引";wear.disabled=not iron_save.is_valid();clear_wear.disabled=true
		detail.text="真实原礼包×1，确认右键开启→5蛋宠之心；只可使用本人已得任务物。" if selected==EggPacks.Heart.PACK else "实际蛋心×%d；前往原仙隐1000益悠(258,213)，按F后明确本机价兑换。"%int(profile.inventory.get(selected,0))
	elif EggPacks.is_pack(selected):
		wear.text="开启";wear.disabled=not iron_save.is_valid();clear_wear.disabled=true;wear.tooltip_text="选择本包指定同一种蛋，确认开启。"
		detail.text="普通水晶儿礼包 · 右键取得一枚原蛋，不重复收取灵石。" if selected==EggPacks.Crystal.BOX else "%s ×%d · 右键打开，选择同种%s蛋×%d。"%[_name(selected),int(profile.inventory.get(selected,0)),"官职" if selected==EggPacks.OFFICE else "原生",EggPacks.pack_info(selected).qty]
		if EggPacks.City.ROUTES.has(selected):detail.text="%s ×%d · 真实已付金币，右键拆包取得%s蛋×1。"%[_name(selected),int(profile.inventory.get(selected,0)),EggPacks.City.ROUTES[selected][2]]
		if EggPacks.Heart.BOXES.has(selected):detail.text="%s · 真实已付蛋宠之心，右键拆包为该种原蛋1颗，不二次收费。"%_name(selected)
	elif _held_egg_name(selected)!="":
		wear.text="放入孵化所";wear.disabled=not iron_save.is_valid();clear_wear.disabled=true;wear.tooltip_text="右键默认将一枚已持有的蛋放入对应系，不收费。缺原类别或格满不消耗。";detail.text="%s ×%d · 右键：放一枚实物入对应系，不收费。也可在捕兽与出征→孵化所选择旧单枚位。"%[_name(selected),int(profile.inventory.get(selected,0))]
	elif selected==Immortal.COOK_BUN:
		wear.disabled=not cook_bun_open.is_valid();clear_wear.disabled=true;wear.tooltip_text="确认所选菜系，再使用实际包点。"
		detail.text="厨神包点 ×%d · 右键使用：指定一系 +10000 厨师经验。"%int(profile.inventory.get(selected,0))
	elif selected==Immortal.BOTTLE:
		wear.disabled=not vessel_open.is_valid();clear_wear.disabled=true;wear.tooltip_text="到地图确认使用原炼妖瓶；不自动消费。"
		detail.text="炼妖瓶 ×%d · 右键开启，普通实战收集妖晶；再确认炼化。"%int(profile.inventory.get(selected,0))
	elif selected==Immortal.CRYSTAL:
		wear.disabled=true;clear_wear.disabled=true;detail.text="妖晶 ×%d · 仅当前炼妖瓶收据使用。"%int(profile.inventory.get(selected,0))
	elif Practice.FACTS.has(selected):
		wear.disabled=not bless_open.is_valid();clear_wear.disabled=true;wear.tooltip_text="原祝福，只在地图确认实物消耗。"
		detail.text="%s ×%d · 原%d天期限，本机在线练功部分权益。"%[Practice.FACTS[selected][0],int(profile.inventory.get(selected,0)),int(Practice.FACTS[selected][1])]
	elif selected in DoublePotion.IDS:
		wear.disabled=not potion_open.is_valid();wear.tooltip_text="到实际地图确认使用原双倍药水。";clear_wear.disabled=true
		detail.text=("%s ×%d · 右键确认，原%s双倍野外经验；本机可配。"%["双倍经验药水" if selected==DoublePotion.LARGE_ID else "小瓶双倍经验药水",int(profile.inventory.get(selected,0)),"1小时" if selected==DoublePotion.LARGE_ID else "15分钟"])
	elif selected==Incense.ID:
		wear.disabled=not incense_open.is_valid();wear.tooltip_text="到地图确认使用原避魔香。";clear_wear.disabled=true
		detail.text="避魔香 ×%d · 右键使用。只保护自动遭遇，手动挑战不受影响。"%int(profile.inventory.get(selected,0))
	elif selected in Scroll.IDS:
		wear.disabled=not return_scroll_open.is_valid();wear.tooltip_text="在地图上核验并确认目的地，不提前扣卷。";clear_wear.disabled=true
		detail.text="回城卷（ID %s） ×%d\n使用后核验原仙隐城1000及本机落点，缺图不消耗。"%[selected,int(profile.inventory.get(selected,0))]
	elif Iron.recognized(profile,selected):
		var r=iron.facts_for(selected)
		clear_wear.disabled=not main_hero or Iron.hand(profile)!=selected or r.is_empty() or not iron_save.is_valid()
		if r.is_empty():detail.text="%s ×%d · 原武器资料尚未核实。已存记录及背包保留。"%[_name(selected),int(profile.inventory.get(selected,0))]
		else:detail.text="%s ×%d · 主角右手%s。原攻击 +%d%%、固定 +%d；单机：%s，%s。"%[_name(selected),int(profile.inventory.get(selected,0)),"已佩戴" if Iron.hand(profile)==selected else "未佩戴",r.pct,r.flat,"先固定后百分比" if r.local_rules.apply_order=="flat_then_percent" else "先百分比后固定",{"nearest":"最近整数","floor":"向下取整","ceil":"向上取整"}[r.local_rules.rounding]]
		if School.eligible(profile) and not r.is_empty():
			detail.text+="\n"+("仅实战属性："+str(r.visual_reason) if r.visual=="" else "原模型/本类动作已验证。")
		if not r.is_empty() and growth.book.wear_source.has(selected):
			var mark=Addition.record(profile,selected);detail.text+="\n"+Addition.durability_text(profile,selected,r)+Addition.display(profile,selected)
			var added=own_addition_text(selected)
			if added!="":detail.text+="\n"+added
			if mark.has("socket"):
				var ds=[]
				for stone in Addition.socket_gems(mark):
					ds.append(Addition.gem_name(stone)+"："+preload("res://game/socket_smith.gd").effect_text(growth.book.socket_source.gem_catalog.get(stone,{})))
				if not ds.is_empty():detail.text+="\n"+"；".join(ds)+" · 仅本件主手正常佩戴"
	elif growth.book.armor.rows.has(selected):
		var ar=growth.book.armor.rows[selected];var old_id=growth.book.armor.worn(profile,ar.slot)
		clear_wear.disabled=not main_hero or old_id!=selected or not iron_save.is_valid()
		detail.text="%s ×%d · %s · 需Lv.%d · %s\n%s。%s"%[_name(selected),int(profile.inventory.get(selected,0)),growth.book.armor.LABEL[ar.slot],ar.usRequiredLevel,growth.book.armor.display(selected),msg if msg!="" else ("可替换"+_name(old_id) if old_id!="" else "可佩戴"),(str(ar.school_name)+"门派衣接原防御及实际宝石；人物原造型不换。" if ar.slot=="robe" else "鞋带仅接战斗数值，无已核实穿戴外观。")]
		if growth.book.wear_source.has(selected):
			detail.text+="\n"+Addition.durability_text(profile,selected,ar)
			var added=own_addition_text(selected)
			if added!="":detail.text+="\n"+added
			var marked=Addition.record(profile,selected)
			if not marked.is_empty():detail.text+="\n同ID共%d件，只有标记件#%d追加/开孔/耐久独立。"%[int(profile.inventory[selected]),int(marked.uid)]
			var stones=[]
			for id in Addition.socket_gems(marked):
				var spec=growth.book.socket_source.gem_catalog.get(id,{})
				stones.append(Addition.gem_name(id)+"："+preload("res://game/socket_smith.gd").effect_text(spec))
			if not stones.is_empty():detail.text+="\n"+"；".join(stones)+"；仅本件正常佩戴时生效。"
	elif selected.is_empty():
		detail.text="背包是空的。赢得一场战斗后，可在这里查看战利品。"
	elif growth.book.catalog.items.has(selected):
		var t:Dictionary=growth.book.catalog.items[selected]
		detail.text="%s　×%d　%s\n%s · 需Lv.%d · %s\n%s"%[_name(selected),int(profile.inventory.get(selected,0)),msg,Gear.SLOTS[Gear.slot_for(selected)],int(t.usRequiredLevel),Gear.statline(t),Gear.compare(profile,growth.book.catalog.items,selected)]
		var projected:=Gear.preview_delta(profile,growth.book,selected).replace("穿后：","仅基础饰品：")
		if projected!="":detail.text+=" · "+projected
		if growth.book.wear_source.has(selected):detail.text+="\n"+Addition.durability_text(profile,selected,t)
		var marked=Addition.record(profile,selected)
		if not marked.is_empty():detail.text+="\n同ID共%d件，只有标记件#%d保留追加/开孔/耐久状态；佩戴选择标记件，其余普通。"%[int(profile.inventory.get(selected,0)),int(marked.uid)]
		if marked.has("socket"):
			var desc=[]
			for g in Addition.socket_gems(marked):
				var spec=growth.book.socket_source.gem_catalog.get(g,{})
				desc.append(Addition.gem_name(g)+"："+preload("res://game/socket_smith.gd").effect_text(spec))
			if not desc.is_empty():detail.text+="\n"+"；".join(desc)+"；仅该标记件正常佩戴时生效。"
	elif Addition.dragon_rank(selected)>0:
		var ds=preload("res://game/equipment_dragon_smith.gd");detail.text=_name(selected)+"；独立龙魂槽原物，不可作为普通宝石或出售。"+ds.protection_text(Addition.inspect(profile),Addition.dragon_rank(selected),ds.now())
	elif selected==Addition.SOUL_BASIC:detail.text=_name(selected)+"；真实原普通斑斓石，本机千锤百炼附灵可消费。不可直接佩戴。"
	elif selected==Addition.REFINE_STONE:
		wear.text="前往精炼";wear.disabled=not material_open.is_valid();detail.text=_name(selected)+"；千锤百炼精炼原材料，不能佩戴。"
	elif selected==Addition.GOLD_ORE:detail.text=_name(selected)+"；零耐久饰品或腰带特修材料（单机银两采购），不可佩戴。"
	elif selected in [Addition.DRILL,Addition.DRILL2,Addition.BLOOD,Addition.BLOOD3,Addition.BLOOD10] or Addition.gem_id(selected):
		if selected in [Addition.DRILL,Addition.DRILL2]:wear.text="前往开孔";wear.disabled=not material_open.is_valid()
		detail.text=_name(selected)+"；用于已核开孔或宝石镶嵌窗口，不能直接佩戴。"
	elif selected==Addition.STONE or Addition.pack_rank(selected)>0:
		wear.text="前往追加";wear.disabled=not material_open.is_valid()
		detail.text=_name(selected)+"；在装备追加窗口按真实级别购买、打开和使用。不能直接佩戴。"
		if selected==Addition.STONE:
			var tiers=[];var supply=Addition.inspect(profile)
			for rank in range(1,12):
				var count=Addition.material_quantity(supply,"stones",rank)
				if count>0:tiers.append("+%d石 ×%d"%[rank,count])
			detail.text+="\n实际独立凭据："+("；".join(tiers) if not tiers.is_empty() else "缺有效级别凭据")
	elif selected=="8003003":detail.text="强化斑斓石 ×%d · 高等装备等级锻造材料，100%%必成。"%int(profile.inventory[selected])
	elif selected=="8003013" and growth.book.quality_source.gem.get("id")==selected:
		detail.text="白碧石 ×%d · 品质改良材料\n打开品质改良窗口，选中已持有的饰品查看下一品。"%int(profile.inventory[selected])
	elif vital_rows.has(selected):
		var m=vital_rows[selected];detail.text="%s ×%d · %s +%s（临时）\n右键战外选择本人／元婴／自有宠；不永久增点。"%[m.name,int(profile.inventory[selected]),Vital.stat_title(m.stat),Vital.amount_text(m.stat,m.amount)]
	elif binding_rows.has(selected):detail.text=_name(selected)+"；原杂货商符，右键可选择实际装备签订或申请解除绑定。不可佩戴。"
	elif medicine_rows.has(selected):
		var m:Dictionary=medicine_rows[selected]
		detail.text="%s　×%d · 战斗药品\n本机人物自用：%s 最多 +%d，不超过上限。\n普通斗法 → 辅助 → 道具；不能佩戴。"%[m.name,int(profile.inventory[selected]),"生命" if m.stat=="hp" else "法力",int(m.amount)]
	elif ball_row.get("id","")==selected and selected!="":
		detail.text="%s ×%d · 原物品\n右键：人物/当前保育/元婴；幻兽在喂食页。各自日限；不可佩戴。"%[ball_row.name,int(profile.inventory[selected])]
	elif feed_row.get("id","")==selected and selected!="":
		detail.text="%s ×%d · 原能量1800\n捕兽与出征 → 选定本宠 → 喂食魔晶。主人Lv.20起；不可佩戴。"%[feed_row.name,int(profile.inventory[selected])]
	elif care_rows.has(selected):
		var pill:Dictionary=care_rows[selected]
		detail.text="%s　×%d · 幻兽忠诚 +%d（最多100）\n捕兽与出征 → 选定本宠 → 照料本宠。不可佩戴。"%[pill.name,int(profile.inventory[selected]),int(pill.amount)]
	elif raw_facts.has(selected):
		var tip="材质经本机采集加工；可在探索→地图→挖矿与伐木兑换建造令。"
		if selected.left(3) in ["811","812","840"]:
			var tool=raw_facts[selected]
			tip="原生产工具；探索→地图→挖矿与伐木，在本机加工点升级。不能作战斗装备佩戴。"
			if selected.left(3) in ["811","812"] and tool.has("req"):tip+="\n原使用需求：%s职业等级%d（非人物等级）。"%["矿工" if selected.begins_with("811") else "伐木",int(tool.req)]
			if tool.has("quality"):tip+="\nLv%d，%s，%s"%[int(tool.level),preload("res://game/production_tools.gd").QUALITY[int(tool.quality)],("载重%d"%int(tool.capacity)) if selected.begins_with("840") else ("采集效果%d"%int(tool.effect))]
		elif selected=="2013562":tip="原闲庭小居建造令；探索→地图→本机房屋管理可登记。原房屋实体尚未核验，不冒称已建房。"
		detail.text="%s　×%d\n%s"%[_name(selected),int(profile.inventory.get(selected,0)),tip]
	else:detail.text="%s　×%d\n此战利品仅显示数量；属性和使用规则未接入。"%[_name(selected),int(profile.inventory.get(selected,0))]

# A source tab on the actual equipment page. The new pane retains the same 399px old UI scale.
var yuan_open:Callable
# Original GUI [258-1391] 55x17 at 127,228, Equip_LookOriBtn.
func attach_appearance_tab(open:Callable)->void:
	if not open.is_valid() or not is_instance_valid(equip_view):return
	var b=preload("res://app/breeder_art.gd").control(source,"Equip_LookOriBtn","data/interface/equip/lookoribtn","形象设计")
	b.name="AppearanceDesign";b.pressed.connect(open);_place(b,equip_view,Vector2(127,228),Vector2(55,17))

func attach_yuanying_tab()->void:
	if not yuan_open.is_valid() or not is_instance_valid(equip_view) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	var b=Button.new();b.name="YuanYingTab";b.text="元婴";_place(b,equip_view,Vector2(3,94),Vector2(28,58))
	b.tooltip_text="元婴装备与独立等级/经验"
	var tx=_texture("data/interface/equip/newbornpagebtnnormal.dds",true)
	if tx!=null:
		var sb=StyleBoxTexture.new();sb.texture=tx;b.add_theme_stylebox_override("normal",sb);b.add_theme_color_override("font_color",Color.TRANSPARENT)
	b.pressed.connect(yuan_open)


# Original 2010 cooking guide shows the sub-profession tab on the bottom bar.
var profession_open:Callable
func attach_profession_tab()->void:
	if not profession_open.is_valid() or not is_instance_valid(equip_view) or preload("res://game/role_creation.gd").get_role(profile).is_empty():return
	# Keep both existing lines of appearance evidence above the original bottom tab.
	appearance_note.position=Vector2(48,439);appearance_note.size=Vector2(318,27);appearance_note.add_theme_font_size_override("font_size",11)
	var b=Button.new();b.name="ProfessionTab";b.text="副职业";b.tooltip_text="原作角色副职业入口 · 单机料理";b.add_theme_font_size_override("font_size",14);_place(b,equip_view,Vector2(248,468),Vector2(72,28))
	b.add_theme_stylebox_override("normal",_box(Color("#e5b477"),Color("#985436"),1));b.add_theme_color_override("font_color",Color("#762c20"));b.pressed.connect(profession_open)

# Bind the exact clicked stack by original egg identity. Does not equip the
# item, buy another one, fill another family or silently divert to classic.
func open_held_egg()->void:
	if not iron_save.is_valid() or growth==null or growth.initials==null or not selected in _inventory() or is_instance_valid(family_egg_popup):return
	var mode=preload("res://game/bag_egg_entry.gd").mode()
	if mode=="" or not preload("res://game/bag_egg_entry.gd").native(source):
		state_note.text="本机缺原背包入孵帮助或参数无效；实物还在，可从捕兽与出征选择旧单格。";return
	var picked=selected
	var w=preload("res://app/family_hatch_window.gd").new();family_egg_popup=w;add_child(w)
	w.changed.connect(func(msg):refresh();state_note.text=msg)
	w.open(profile,source,growth.initials,iron_save);w.use_one_held(picked,mode)
func show_wear_comparison():
	if is_instance_valid(compare_panel) or not is_instance_valid(compare_button) or not compare_button.visible:return
	last_comparison=preload("res://game/physical_wear_comparison.gd").primary(profile,growth.book,growth,selected)
	compare_panel=AcceptDialog.new();compare_panel.title="本机穿脱对比 · "+_name(selected);add_child(compare_panel)
	compare_panel.dialog_text=last_comparison.message;compare_panel.confirmed.connect(compare_panel.queue_free);compare_panel.canceled.connect(compare_panel.queue_free)
	compare_panel.popup_centered_clamped(Vector2i(640,340),.9)
