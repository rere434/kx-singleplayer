extends "res://tests/golden_purse_guard.gd"
const UI=preload("res://app/equipment_page.gd")
const Bk=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const A=Mall.State
var writes=0;var reject=false;var saved={};var material_requests=[]
func store(v):
	writes+=1
	if reject:return {"ok":false}
	saved=v.duplicate(true);return {"ok":true}
func route(id):material_requests.append(id)
func done():print("FAST_BACKPACK_GUARD ",JSON.stringify({"checks":count,"errors":errors,"controlled_writes":writes,"real_slot_writes":0}));quit(0 if errors.is_empty() else 1)
func right(b,repeat:=false):
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true;b.gui_input.emit(e)
	if repeat:b.gui_input.emit(e)
	var up=InputEventMouseButton.new();up.button_index=MOUSE_BUTTON_RIGHT;up.pressed=false
	var gate=root.get_meta(&"kx_bound_slot_right_press") if root.has_meta(&"kx_bound_slot_right_press") else null
	if is_instance_valid(gate):gate._input(up)
func cell(page,id):
	var i=page._inventory().find(id)
	if i<0:return null
	page.page=int(i/40);page.refresh();return page.cells[i%40]
func text_fact(payload,k):
	for v in payload.get("rows",[]):
		if v.get("label")==k:return str(v.get("value"))
	return ""
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-fast-backpack-guard-"):quit(3);return
	var src=args[0];var sha=FileAccess.get_sha256(args[1]);var orig=Disk.unpack_slot(Disk.read_json(args[1]).value).profile
	var p=orig.duplicate(true);var b=Bk.new();b.setup();b.load_accessories(src);b.load_quality(src);b.armor.load_local(src,b.quality_source.armor_grade);b.load_sockets(src);b.load_durability(src);b.load_additions(src)
	var growth=Growth.new().setup(b);growth.initials.open(src)
	root.size=Vector2i(1280,800);var u=UI.new();root.add_child(u);u.iron_save=store;u.material_open=route;u.setup(p,growth,src,int(A.Role.get_role(p).get("leader",0)));await process_frame
	var t="120000";var old="110010";var c=cell(u,t);var last=p.duplicate(true)
	if not ck(c!=null and u.equip_native and u.bag_native and u.cells.size()==40,"actual original UI frames and earned wrist in bag"):done();return
	var fact=c.detail_snapshot();var render=c._make_custom_tooltip(c.tooltip_text);ck(fact.title.contains("紫棠护腕") and text_fact(fact,"原属性")==b.quality_source.statline(t) and text_fact(fact,"耐久")!="" and p==last and writes==0,"actual native title, %/fixed stat and durability, hover no writes");render.free()
	u.show_purchase(old);c=cell(u,t);var bind=c.binding_snapshot();reject=true;right(c,true);reject=false
	ck(p==last and writes==1 and Gear.worn(p,"wrist")=="" and Gear.worn(p,"charm")==Gear.worn(last,"charm"),"failed store from real B slot while A selected leaves prior complete profile")
	c=cell(u,t);right(c,true)
	if not ck(writes==2 and Gear.worn(p,"wrist")==t and p.inventory==last.inventory and p.gold==last.gold and Gear.worn(p,"charm")==Gear.worn(last,"charm") and saved==p,"one current B equip candidate accepted; no funds/inventory consumed"):done();return
	u.quick_bag(bind);ck(writes==2,"old bag generation cannot equip again")
	var worn=u.slots.wrist;var worn_fields=worn.detail_snapshot();ck(text_fact(worn_fields,"原属性")==text_fact(fact,"原属性") and worn_fields.right_hint.contains("卸下"),"same true item on actual worn slot")
	reject=true;var wearing=p.duplicate(true);right(worn,true);reject=false
	ck(writes==3 and p==wearing and Gear.worn(p,"wrist")==t,"rejected unequip preserves actual item and slot")
	right(u.slots.wrist,true)
	ck(writes==4 and Gear.worn(p,"wrist")=="" and p.inventory==last.inventory and p.gold==last.gold,"right actual worn wrist unloads once; item never deleted")
	# A binding is also stale if quantity/mark changes without a redraw.
	c=cell(u,t);var stale=c.binding_snapshot();p.inventory[t]=2;u.quick_bag(stale);ck(writes==4 and Gear.worn(p,"wrist")=="","quantity mismatch invalidates an otherwise live grid cell");p.inventory[t]=1
	c=cell(u,t);stale=c.binding_snapshot();var m=A.inspect(p);m.pieces[t]={"uid":m.next,"rank":0,"points":0,"wear":0};m.next=int(m.next)+1;p[A.KEY]=m
	u.quick_bag(stale);ck(writes==4 and Gear.worn(p,"wrist")=="","changed physical UID before click cannot equip a different marked item")
	p.assign(last.duplicate(true));c=cell(u,t)
	u._switch_model();u.quick_bag(c.binding_snapshot());ck(writes==4 and Gear.worn(p,"wrist")=="","viewing other actor cannot assign本人 item")
	u._switch_model()
	# Actual existing original +1 material opens its existing route; pure
	# +8 addition case uses a controlled known rank-specific receipt candidate.
	c=cell(u,"2010030");if not ck(c!=null and text_fact(c.detail_snapshot(),"材料等级")=="+1","existing independent +1 actual bag detail"):done();return
	right(c,true);ck(material_requests==["2010030"] and p==last and writes==4,"one right-click sends exact rank-specific shortcut without opening/consuming it")
	var m2=A.inspect(p);A.material_set(m2,"packs",8,1);p[A.KEY]=m2;p.inventory["2010037"]=1;var Ctrl=p.duplicate(true)
	c=cell(u,"2010037")
	if not ck(c!=null and text_fact(c.detail_snapshot(),"材料等级")=="+8" and text_fact(c.detail_snapshot(),"单机每石进度")=="9000","distinct +8 tooltip from explicit protected rank stock; controlled candidate only"):done();return
	right(c,true);ck(material_requests==["2010030","2010037"] and p==Ctrl and writes==4,"right +8 only routes to exact grade; no paid claim, no stone consumed")
	p.assign(last.duplicate(true));p.inventory["999990"]=1;c=cell(u,"999990");var unknown=p.duplicate(true);right(c,true);ck(p==unknown and writes==4,"unknown original item is inert")
	p.assign(last.duplicate(true));c=cell(u,t);u.hide();right(c);ck(writes==4 and p==last,"closed hidden equipment page cannot change save")
	u.free();ck(FileAccess.get_sha256(args[1])==sha,"actual source character untouched");done()
