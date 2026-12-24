extends SceneTree
# Real source and transaction integration with an explicitly high-level fixture.
# No player-level or silver changes to normal progression; fixture lives only in isolated user://.
const Grade=preload("res://game/armor_grade_source.gd")
const Forge=preload("res://game/equipment_forge.gd")
const State=preload("res://game/addition_state.gd")
const Book=preload("res://rules/rule_book.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Disk=preload("res://app/persistence.gd")
const Qual=preload("res://game/quality_smith.gd")
const Add=preload("res://game/addition_smith.gd")
const Socket=preload("res://game/socket_smith.gd")
const Repair=preload("res://game/durability_smith.gd")
const Vendor=preload("res://game/robe_shop.gd")
const Sell=preload("res://game/ordinary_resale.gd")
var errors=[];var n=0
func ck(ok:bool,msg:String)->bool:
	n+=1
	if not ok:errors.append(msg);printerr("M43_FAIL ",msg)
	return ok
func _initialize():call_deferred("run")
func finish():
	print("HIGH_ARMOR_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
func saved(p:Dictionary)->Dictionary:return Disk.write_json("user://high-armor-fixture.json",p)
func action(s,p,op:String,id:String="",gem:String="",hole:int=1)->bool:
	var q=s.quote(p,op,id,gem,hole);return q.ok and s.commit(p,q.token,saved).ok
func forge(f,p,id:String)->bool:
	var q=f.quote(p,id);return q.ok and f.commit(p,q.token,saved).ok
func smith(s,p,op:String,id:String="")->bool:
	var q=s.quote(p,op,id);return q.ok and s.commit(p,q.token,saved).ok
func run():
	var home=OS.get_environment("HOME");var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	if not ck(home.get_file().begins_with("kx-high-armor-guard-") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and not FileAccess.file_exists("user://high-armor-fixture.json") and src.is_absolute_path(),"isolated high-level fixture"):finish();return
	var grade=Grade.new()
	if not ck(grade.load_local(src),"real original source read"):finish();return
	print("HIGH_ARMOR_COUNTS ", grade.items.size(), "/",grade.advanced_items.size(),"/",grade.advanced_edges.size(),"/",grade.advanced_levels.size()," stone ",grade.stone)
	if not ck(grade.items.size()==200 and grade.advanced_items.size()==600 and grade.advanced_edges.size()==480 and grade.advanced_levels.size()==600 and grade.stone.id=="8003003","120 high families, 600 five-grade level and 480 quality edges, actual stone"):finish();return
	for id in grade.advanced_levels:
		var dest=grade.advanced_levels[id];var a=grade.row(id);var b=grade.row(dest)
		ck(int(dest)==int(id)+10 and a.slot==b.slot and a.stat==b.stat and a.quality_rank==b.quality_rank and int(b.usRequiredLevel)>=70 and int(b.usRequiredLevel)<=200 and int(a.usRequiredLevel)<int(b.usRequiredLevel),"verified exact edge "+id)
	var f=Forge.new();var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.load_additions(src);b.armor.load_local(src)
	if not ck(f.load_local(src).ok and f.advanced_routes.size()==1720 and f.armor_graded_routes.size()==120 and f.graded_routes.size()==44 and b.armor.rows.size()==800,"old routes retained and high endpoints attach to actual stats"):finish();return
	var s=Socket.new();var r=Repair.new();var q=Qual.new().setup(b.quality_source)
	if not ck(s.setup(src) and r.setup(src) and b.addition_source.armor_rows.size()==800 and s.facts.armor_graded_items.size()==760 and r.facts.armor_graded_items.size()==760,"high independent addition, socket and durability catalogs effective"):finish();return
	var grow=Growth.new().setup(b);var create=Role.new();create.load_local(src);var p=create.candidate(grow,1,0,"高阶隔离验证","adventure").profile
	p.level=130;p.gold=20000;p.inventory={"131031":2,"160030":1,"181030":1,"132031":1}
	var robe="131031";var next="131041";var boot="181030";var belt="160030";var marker=State.initial()
	marker.next=2;marker.pieces[robe]={"uid":1,"rank":2,"points":0,"wear":40,"socket":{"holes":2,"spirit":24000,"gem":"8001013","gem2":"8001021"}}
	p[State.KEY]=marker
	if not ck(State.inspect(p)==marker and b.armor.change(p,robe,false,saved).ok and b.armor.change(p,boot,false,saved).ok and b.armor.change(p,belt,false,saved).ok,"fixture three actual worn source items; one marked physical grade1 plus ordinary twin"):finish();return
	var old=p.duplicate(true);ck(f.preview(p,robe).code=="stone" and not f.preview(p,"132031").ok and not f.preview(p,"131080").ok and p==old,"refuse missing stone, other school and no future route")
	var forged=p.duplicate(true);forged.inventory[Forge.STONE]=1;ck(not f.preview(forged,robe).ok and not f.preview_stone(forged).ok,"unreceipted stone cannot forge or launder")
	var buy=f.quote(p,Forge.STONE);ck(buy.ok and not f.commit(p,buy.token,func(_p):return {"ok":false}).ok and p==old,"failed stone write atomic")
	ck(forge(f,p,Forge.STONE) and p.gold==old.gold-120 and f.stone_stock(p)==1,"paid actual strengthened stone receipt")
	var restricted=p.duplicate(true);restricted.level=79;ck(f.preview(restricted,robe).code=="level","exact level gate, no early forge")
	var occupied=p.duplicate(true);occupied.inventory[next]=1;occupied[State.KEY].pieces[next]={"uid":2,"rank":0,"points":0,"wear":1};occupied[State.KEY].next=3
	ck(not f.preview(occupied,robe).ok,"two independent marked same target never merge")
	var q1=f.quote(p,robe);old=p.duplicate(true);var m=State.record(p,robe).duplicate(true)
	ck(q1.ok and not f.commit(p,q1.token,func(_p):return {"ok":false}).ok and p==old,"failed level write retains paid stone, exact UID, inventory and slots")
	var sim=Sim.new().setup(b);sim.start(p,177);var initial=sim.units.hero1.duplicate(true)
	if not ck(forge(f,p,robe) and p.gold==old.gold and not p.inventory.has(Forge.STONE) and f.stone_stock(p)==0 and p.inventory[robe]==1 and b.armor.worn(p,"robe")==next and State.record(p,next)==m and State.record(p,robe).is_empty(),"Lv60→80 consumes one stone, no money, exact UID/hole/rank/wear and spare preserved"):finish();return
	sim=Sim.new().setup(b);sim.start(p,177);var up=sim.units.hero1
	ck(up.def>initial.def and up.max_hp==initial.max_hp and up.max_mp==initial.max_mp,"true combat defense increases, life/mana gemstones retained")
	if not ck(q.preview(p,"mend",next).code=="wear" and smith(r,p,"normal",next),"real normal repair to full before either quality material"):finish();return
	m=State.record(p,next).duplicate(true)
	ck(smith(q,p,"buy") and smith(q,p,"mend",next) and b.armor.worn(p,"robe")=="131042" and State.record(p,"131042")==m,"higher grade still actual quality transaction with marked gear")
	next="131042"
	for i in range(4):
		var dest=str(int(next)+10)
		if not ck(forge(f,p,Forge.STONE) and forge(f,p,next) and b.armor.worn(p,"robe")==dest and State.record(p,dest)==m,"actual keep-grade original high progression "+dest):finish();return
		next=dest
	ck(next=="131082" and f.target(next)=="131092" and not f.preview(p,next).ok,"old Lv130 checkpoint, next still gated by material and character Lv140")
	ck(forge(f,p,Forge.STONE) and forge(f,p,boot) and b.armor.worn(p,"boots")=="181040" and forge(f,p,Forge.STONE) and forge(f,p,belt) and b.armor.worn(p,"belt")=="160040","actual separate boots/belt first high edges")
	var vendor=Vendor.new();var sell=Sell.new()
	ck(vendor.load_local(src).ok and vendor.ids.size()==24 and not vendor.items.has(next) and sell.setup(src,vendor).ok and not sell.preview(p,next,1).ok,"no high-grade or high-level fake resale shelf")
	var cold=Disk.read_json("user://high-armor-fixture.json").value
	ck(cold.armor_worn_v1==p.armor_worn_v1 and JSON.parse_string(JSON.stringify(State.record(cold,next)))==JSON.parse_string(JSON.stringify(m)) and f.stone_stock(cold)==0,"actual atomic JSON reload fields retained")
	sim=Sim.new().setup(b);sim.start(cold,177);var after=sim.units.hero1;var bare=cold.duplicate(true);bare[State.KEY].pieces[next].erase("socket");var sim2=Sim.new().setup(b);sim2.start(bare,177)
	ck(after.def>up.def and after.max_hp==sim2.units.hero1.max_hp+500 and after.max_mp==sim2.units.hero1.max_mp+500 and sim.units.hero2.max_mp==sim2.units.hero2.max_mp,"actual Lv130 battle snapshot preserves +500 life/+500 mana independently")
	print("HIGH_ARMOR_RESULT ",JSON.stringify({"fixture_level":130,"initial_def":initial.def,"first_high_def":up.def,"final_def":after.def,"uid":State.record(cold,next).uid,"worn":cold.armor_worn_v1,"silver":cold.gold,"grade_edges":grade.advanced_edges.size(),"level_edges":grade.advanced_levels.size()}))
	finish()
