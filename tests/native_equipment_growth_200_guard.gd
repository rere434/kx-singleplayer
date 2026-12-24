extends SceneTree
## All admitted source edges; one previously real owner used read-only. After
## the initial real-candidate checks, level/wins are explicit memory-only test
## inputs. No durable player or source writes, no new victory or claimed loot.
const Book=preload("res://rules/rule_book.gd")
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Forge=preload("res://game/equipment_forge.gd")
const State=preload("res://game/addition_state.gd")
const School=preload("res://game/school_weapon.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Disk=preload("res://app/persistence.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Armor=preload("res://game/local_loadout.gd")
const Premium=preload("res://game/premium_equipment.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
var checks=0;var errors=[];var writes=0;var refusals=0;var evidence={}
func _initialize():call_deferred("run")
func ck(v:bool,why:String)->bool:
	checks+=1
	if not v:errors.append(why);printerr("NATIVE_GROWTH_200_FAIL ",why)
	return v
func save(_candidate:Dictionary)->Dictionary:writes+=1;return {"ok":true}
func deny(_candidate:Dictionary)->Dictionary:refusals+=1;return {"ok":false}
func same(x,y)->bool:return Same.same_data(x,y)
func done():print("NATIVE_GROWTH_200 ",JSON.stringify({"checks":checks,"errors":errors,"memory_accepts":writes,"memory_denials":refusals,"evidence":evidence,"source_slot_writes":0}));quit(0 if errors.is_empty() else 1)
func get_stone(f,p)->bool:
	var prev=int(p.gold);var old=f.stone_stock(p);var q=f.quote(p,Forge.STONE)
	return q.ok and f.commit(p,q.token,save).ok and int(p.gold)==prev-int(f.policy.advanced_stone_silver) and f.stone_stock(p)==old+1
func forge_one(f,p,id:String,mark:Dictionary)->bool:
	var q=f.quote(p,id);var cash=int(p.gold);var n=f.stone_stock(p)
	if not q.get("ok",false):
		printerr("REAL_SOURCE_CANDIDATE ",id," ",q)
		return false
	var target=f.target(id);var slot=f.goods[id].slot
	var r=f.commit(p,q.token,save)
	if not r.ok:printerr("REAL_SOURCE_COMMIT ",id," ",r)
	return r.ok and f.stone_stock(p)==n-1 and int(p.gold)==cash and p.inventory.get(target)==1 and not p.inventory.has(id) and same(State.record(p,target),mark) and f.worn(p,target)==target and slot==f.goods[target].slot
func train(svc,p,rank:int)->bool:
	var price=int(svc.policy.silver_per_current_rank)*(rank-1);var gold=int(p.gold)
	var used=int(p[School.RANK].wins_used);var tx=svc.quote(p,"train")
	return tx.ok and svc.commit(p,save).ok and School.skill(p,"431",svc.policy)==rank and int(p.gold)==gold-price and int(p[School.RANK].wins_used)==used+int(svc.policy.wins_per_rank)
func run():
	var a=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if a.size()!=2 or not home.get_file().begins_with("kx-native-growth-200-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or FileAccess.file_exists(Scope.REVIEW_LOCAL):quit(3);return
	var src=a[0];var raw_hash=FileAccess.get_sha256(a[1]);var actual=Disk.unpack_slot(Disk.read_json(a[1]).value).profile
	if not ck(actual.level==136 and actual.wins==13 and actual.gold==18927 and Iron.hand(actual)=="431121" and State.record(actual,"431121").uid==3 and actual[School.RANK].wins_used==12,"genuine earlier material, UID 3, two holes, 13 wins / 12 used; exact historical seed"):done();return
	var b=Book.new();b.setup()
	if not ck(b.load_accessories(src).ok and b.load_quality(src).ok and b.load_sockets(src) and b.load_durability(src) and b.load_additions(src),"actual full source catalogue/provisioning readers"):done();return
	b.armor.load_local(src,b.quality_source.armor_grade)
	var q=b.quality_source;var ag=q.armor_grade;var wg=q.weapon_grade
	var f=Forge.new()
	if not ck(ag.all_items().size()==800 and wg.all_rows().size()==1040 and q.all_accessories().size()==474 and q.advanced_items.size()==360 and ag.reviewed_exceptions.size()==2 and ag.reviewed_exceptions["131130"].count==4 and ag.reviewed_exceptions["136154"].count==2,"2314 original equip entries, exactly two audited exceptions"):done();return
	var fr=f.load_local(src,b)
	print("NATIVE_GROWTH_CATALOG ",JSON.stringify({"ok":fr.ok,"goods":f.goods.size(),"high":f.advanced_routes.size(),"paired":f.paired_levels.size(),"reviewed":f.grades.armor_grade.reviewed_exceptions}))
	if not ck(fr.ok and f.goods.size()==2312 and f.advanced_routes.size()==1720 and f.paired_levels.size()==25 and f.policy.advanced_stone_silver==120 and f.grades.entry_current("131154",true),"full original level graph and same existing optional local stone fee"):done();return
	ck(wg.proficiency.size()==26 and wg.proficiency["20"].raw_xp==687309561 and wg.proficiency["21"].raw_xp==2515640096 and wg.proficiency["26"].raw_xp==117923981175 and typeof(wg.proficiency["26"].raw_xp)==TYPE_INT and not wg.proficiency.has("27"),"32-bit boundary crossed without loss; last original equipment rank 26")
	ck(Scope.proficiency_rows("0 26 117923981175 16000\n0 26 117923981175 16000").is_empty() and Scope.proficiency_rows("0 26 1000000000001 16000").is_empty(),"repeated or out of bounded source 64-bit proficiency row rejected")
	ck(b.socket_source.advanced_accessory_items.size()==360 and b.socket_source.armor_graded_items.size()==760 and b.socket_source.weapon_advanced_items.size()==760 and b.wear_source.advanced_accessory_items.size()==360 and b.wear_source.armor_graded_items.size()==760 and b.wear_source.weapon_advanced_items.size()==760,"actual high socket and durability all present with expanded source")
	ck(b.addition_source.advanced_rows.size()==360 and b.addition_source.armor_rows.size()==800 and b.addition_source.weapon_rows.size()==1040 and b.addition_source.has("570254") and b.addition_source.row("570254").bonus.size()==12 and b.addition_source.has("431254"),"actual additional stat tables retain own source gate; 570 reviewed ordinary only")
	var groups={};var terminal_equal=0
	for id in f.advanced_routes:
		var dst=f.advanced_routes[id];var x=f.goods[id];var y=f.goods[dst]
		var valid=int(dst)==int(id)+10 and x.slot==y.slot and x.kind==y.kind and x.stat==y.stat and int(x.get("quality_rank",0))==int(y.get("quality_rank",0)) and int(y.level)>int(x.level) and int(y.level)<=200 and Scope.increasing_price(int(x.price),int(y.price),int(y.level)) and f.needs_stone(id)
		if y.kind=="weapon":valid=valid and x.class==y.class and y.required_skill==x.required_skill+1 and y.required_skill<=Scope.MAX_WEAPON_RANK
		if y.kind=="robe":valid=valid and x.school==y.school and x.sex==y.sex
		if y.kind=="accessory":valid=valid and Gear.slot_for(dst)==y.slot
		if int(y.price)==int(x.price):terminal_equal+=1;valid=valid and y.level==200
		if not ck(valid,"actual five-grade same physical level edge "+id+"→"+dst):done();return
		groups[y.kind]=int(groups.get(y.kind,0))+1
	ck(terminal_equal==80 and not Scope.increasing_price(100,100,199) and not Scope.increasing_price(100,99,200),"equal price admitted only on observed lv200 terminal edges; falling prices blocked")
	ck(f.target("420254")=="" and f.target("133154")=="" and f.target("121154")=="" and not q.weapon_id("564003") and q.accessory_has("141084") and q.accessory_has("151084") and not q.accessory_has("141083") and not q.accessory_has("151083"),"no beyond-terminal edge and only independently unresolved class and unsupported alternate grades stay blocked")
	var mall=Mall.new()
	if not ck(mall.prepare(src,true,b) and mall.goods["564003"].route=="" and mall.goods["431003"].route=="premium_gear" and mall.goods["141033"].route=="premium_gear","existing premium shelf permissions, no new high retail"):done();return
	# First step is a genuine prior owner's already eligible candidate, with
	# real paid receipts and unspent win. Only an isolated writer is invoked.
	var p=actual.duplicate(true);var mark=State.record(p,"431121").duplicate(true);var robe=State.record(p,"133081").duplicate(true);var wrist=State.record(p,"121071").duplicate(true)
	var svc=f.weapon_source.actual_service(p)
	if not ck(svc!=null and svc.equipped_state(p,true).ok and get_stone(f,p) and not f.preview(p,"431121").ok,"one exact high stone and rank13 cannot bypass rank14"):done();return
	var old=p.duplicate(true);var offer=svc.quote(p,"train")
	ck(offer.ok and not svc.commit(p,deny).ok and same(p,old),"training rejected write leaves source skill, money, stone, and exact owner intact")
	if not ck(train(svc,p,14) and int(p[School.RANK].wins_used)==13 and p.wins==actual.wins,"one actual old unused victory and existing silver applied to rank14 candidate"):done();return
	old=p.duplicate(true);var tx=f.quote(p,"431121")
	ck(tx.ok and not f.commit(p,tx.token,deny).ok and same(p,old),"denied high forging does not consume the already available stone or UID")
	if not ck(forge_one(f,p,"431121",mark) and Iron.hand(p)=="431131" and p[School.RECEIPTS].get("431131")==1 and not p[School.RECEIPTS].has("431121"),"actual historical UID/rank/holes/weapons source remains through first newly admitted edge, no new win"):done();return
	evidence.first_eligible={"id":"431131","uid":mark.uid,"rank":School.skill(p,"431",svc.policy),"wins":int(p.wins),"gold":int(p.gold)}
	# Explicit controlled input for further range tests only. Never persisted.
	p.level=200;p.wins=26
	if not ck(get_stone(f,p) and forge_one(f,p,"133081",robe) and get_stone(f,p) and forge_one(f,p,"121071",wrist),"one representative newly admitted armor and accessory edge with independent old UID, same marker and real stone accounting"):done();return
	var id="431131"
	for rank in range(15,27):
		if not ck(train(svc,p,rank) and get_stone(f,p) and forge_one(f,p,id,mark),"controlled original same-mark high weapon advancement, required rank "+str(rank)):done();return
		id=str(int(id)+10)
		print("NATIVE_GROWTH_PROGRESS ",id)
	if not ck(id=="431251" and Iron.hand(p)==id and School.skill(p,"431",svc.policy)==26 and School.skill(p,"440",svc.policy)==1 and int(p[School.RANK].wins_used)==25 and f.target(id)=="" and not svc.training_offer(p).ok and f.stone_stock(p)==0,"true production callbacks reach original rank26 / level200; no extra stage or secondary class effect"):done();return
	var cold=JSON.parse_string(JSON.stringify(p));var new_svc=School.new()
	ck(new_svc.load_catalog(src,cold,wg) and new_svc.equipped_state(cold,true).ok and Iron.hand(cold)==id and same(State.record(cold,id),mark) and same(State.record(cold,"133091"),robe) and same(State.record(cold,"121081"),wrist),"JSON cold reconstruction keeps three physical UIDs and rank26 without writing any slot")
	evidence.finish={"controlled_level":p.level,"controlled_wins":p.wins,"hand":id,"weapon_uid":mark.uid,"robe":"133091","wrist":"121081","gold":int(p.gold),"edges":groups,"equal_terminal_edges":terminal_equal}
	var out=FileAccess.open(Scope.REVIEW_LOCAL,FileAccess.WRITE)
	if not ck(out!=null,"only isolated review config can be toggled"):done();return
	out.store_string('{"exact_136154_duplicate":false,"exact_131130_description":false}');out.close()
	var off=ag.get_script().new()
	ck(not ag.current(true) and not f.grades.armor_grade.current(true) and off.load_local(src) and off.all_items().size()==780 and off.reviewed_exceptions.is_empty() and not off.has("131130") and not off.has("136154"),"explicit conservative policy disables only those reviewed affected chains; old deep proof invalid")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Scope.REVIEW_LOCAL))
	ck(FileAccess.get_sha256(a[1])==raw_hash,"actual prior slot byte-identical after all controlled checks")
	done()
