extends SceneTree
## Source proven + prior real purchased material. All operations within
## detached memory candidates; a true "here" callback exercises the same
## quote/commit, but this is not a native city-map traversal test.
const D=preload("res://game/personal_item_depot.gd")
const A=D.Add
const Disk=preload("res://app/persistence.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
const School=preload("res://game/school_weapon.gd")
const Forge=preload("res://game/equipment_forge.gd")
const Armor=preload("res://game/local_loadout.gd")
const Gear=D.Gear
const Scope=preload("res://game/native_equipment_growth_bounds.gd")
const Titles=preload("res://game/premium_weapon_title.gd")
var n=0;var errs=[];var writes=0;var declines=0;var evidence={}
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	n+=1
	if not v:errs.append(s);printerr("HIGH_DEPOT_FAIL ",s)
	return v
func save(_candidate:Dictionary)->Dictionary:writes+=1;return {"ok":true}
func deny(_candidate:Dictionary)->Dictionary:declines+=1;return {"ok":false}
func here()->bool:return true
func away()->bool:return false
func same(a,b)->bool:return Same.same_data(a,b)
func done():print("HIGH_DEPOT_GUARD ",JSON.stringify({"checks":n,"errors":errs,"memory_accepts":writes,"memory_denials":declines,"real_slots_written":0,"evidence":evidence}));quit(0 if errs.is_empty() else 1)
func move(d,p,op:String,id:String,slot:int)->bool:
	var q=d.quote(p,op,id,slot,here)
	if not q.get("ok",false):printerr("HIGH_DEPOT_QUOTE ",op," ",id," ",q);return false
	var v=d.commit(p,int(q.token),here,save)
	if not v.get("ok",false):printerr("HIGH_DEPOT_COMMIT ",op," ",id," ",v);return false
	return v.ok
func run():
	var args=OS.get_cmdline_user_args();var home=OS.get_environment("HOME")
	if args.size()!=3 or not home.get_file().begins_with("kx-high-native-depot-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or FileAccess.file_exists(Scope.REVIEW_LOCAL):quit(3);return
	var src=args[0];var hash1=FileAccess.get_sha256(args[1]);var hash2=FileAccess.get_sha256(args[2])
	var original=Disk.unpack_slot(Disk.read_json(args[1]).value).profile;var original_premium=Disk.unpack_slot(Disk.read_json(args[2]).value).profile
	if not ck(original.level==136 and original.wins==13 and original.gold==18927 and original_premium.level==193 and original_premium.wins==3 and original_premium.gold==162 and Titles.issued(original_premium,"570004"),"two existing prior true transaction seeds, original ordinary 13-win marked objects and premium independent title"):done();return
	var p=original.duplicate(true);var d=D.new()
	if not ck(d.open(src) and d.names.size()==113 and d.native==null,"old normal depot shelf remains fast source-only baseline; no full-grade read at open"):done();return
	# One genuine M105 newly exposed edge, using the real preceding equip
	# title, actually available old silver/win, and its existing complete
	# UID. This is the isolated production candidate, not a persisted payment.
	var f=Forge.new();var old_mark=A.record(p,"431121").duplicate(true)
	if not ck(f.load_local(src).ok,"actual original post-121 weapon growth source"):done();return
	var trainer=f.weapon_source.actual_service(p)
	if not ck(trainer!=null and trainer.quote(p,"train").ok and trainer.commit(p,save).ok and School.skill(p,"431",trainer.policy)==14,"already available ordinary win funds one controlled new source rank14 candidate"):done();return
	var st0=f.quote(p,Forge.STONE)
	if not ck(st0.ok and f.commit(p,st0.token,save).ok,"controlled previous owner buys one actual original strengthened stone"):done();return
	var st1=f.quote(p,"431121")
	if not ck(st1.ok and f.commit(p,st1.token,save).ok and same(A.record(p,"431131"),old_mark) and p.gold==18547 and p.wins==original.wins,"actual M105 new Lv131 wheel same UID and holes before any storage"):done();return
	var after_growth=p.duplicate(true)
	var ids=["431131","133081","121071"];var marks={}
	for id in ids:marks[id]=A.record(p,id).duplicate(true)
	var all=d.options(p)
	if not ck(d.native!=null and d.native.rows.size()==2314 and ids.all(func(id):return id in all) and marks["431131"].uid==3 and marks["133081"].uid==1 and marks["121071"].uid==2,"exact already-held source gear enabled on demand, real +1 and two original holes each"):done();return
	var before=p.duplicate(true)
	for i in ids.size():ck(not d.quote(p,"deposit",ids[i],i+1,here).ok and same(p,before),"actual worn object cannot be placed in storage "+ids[i])
	var svc=School.new();var ar=Armor.new()
	if not ck(svc.load_catalog(src,p,d.native.proof.weapon_grade) and svc.select_item(ids[0]) and ar.load_local(src,d.native.proof.armor_grade) and svc.quote(p,"remove").ok and svc.commit(p,save).ok and ar.change(p,ids[1],true,save).ok and Gear.change(p,"wrist",""),"actual existing production unload operations, no fabricated extra item"):done();return
	before=p.duplicate(true)
	ck(not d.quote(p,"deposit",ids[0],1,away).ok and same(p,before),"real counter callback is mandatory")
	var q=d.quote(p,"deposit",ids[0],1,here)
	ck(q.ok and not d.commit(p,q.token,here,deny).ok and same(p,before),"rejected write leaves all marks/receipt, no warehouse duplicate")
	var b=p.duplicate(true);b["singleplayer_second_weapon_slot_v1"]={"item":ids[0]}
	ck(not d.quote(b,"deposit",ids[0],1,here).ok,"an exact reserved high weapon, even if newer slot schema is not admitted, cannot be moved")
	var bound=p.duplicate(true);bound[A.KEY].pieces[ids[1]].binding={"schema":1,"bound_at":100000,"request_at":0,"release_at":0}
	ck(not d.quote(bound,"deposit",ids[1],2,here).ok and bound.inventory.has(ids[1]),"bound physical mark cannot pass storage")
	var q2=d.quote(p,"deposit",ids[1],2,here)
	var fo=FileAccess.open(Scope.REVIEW_LOCAL,FileAccess.WRITE)
	if not ck(q2.ok and fo!=null,"actual marked robe quote before isolated review toggle"):done();return
	fo.store_string('{"exact_131130_description":false}');fo.close()
	ck(not d.commit(p,q2.token,here,save).ok and same(p,before),"review change invalidates old source quote without consuming item")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Scope.REVIEW_LOCAL))
	for i in ids.size():
		var id=ids[i]
		if not ck(move(d,p,"deposit",id,i+1) and not p.inventory.has(id) and A.record(p,id).is_empty() and same(D.state(p).slots[str(i+1)].mark,marks[id]),"actual source-backed store preserving full prior physical mark "+id):done();return
	ck(same(p[School.RECEIPTS],before[School.RECEIPTS]) and p.gold==after_growth.gold and p.wins==original.wins and D.state(p).slots.size()==3,"no new/wallet payment, no duplicate original receipt; three distinct UIDs")
	var bad=p.duplicate(true);bad.inventory[ids[0]]=1
	ck(D.state(bad).is_empty(),"same unique weapon cannot exist in bank and inventory")
	bad=p.duplicate(true);bad[D.KEY].slots["2"].mark.uid=marks[ids[0]].uid
	ck(D.state(bad).is_empty(),"cross-slot UID duplicate rejected")
	var cold=JSON.parse_string(JSON.stringify(p));var reopened=D.new()
	if not ck(reopened.open(src) and D.state(cold).slots.size()==3,"cold read of stored marked items, old profile schema intact"):done();return
	reopened.options(cold)
	if not ck(reopened.native!=null and reopened.native!=d.native and reopened.native.proof==d.native.proof and not is_same(reopened.native.rows,d.native.rows) and reopened.names.has(ids[0]),"reuses only immutable verified high-source catalogue, new window owns new proof consumers"):done();return
	for i in ids.size():
		var id=ids[i]
		if not ck(move(reopened,cold,"withdraw",id,i+1) and cold.inventory.get(id)==1 and same(A.record(cold,id),marks[id]),"restores same physical mark and no extra equipment "+id):done();return
	ck(D.state(cold).slots.is_empty() and cold.gold==after_growth.gold and cold.wins==original.wins and same(cold[School.RECEIPTS],after_growth[School.RECEIPTS]),"complete exact three mark round-trip, unchanged original receipt and economy")
	var pm=original_premium.duplicate(true);var id="570004";var premium_mark=A.record(pm,id).duplicate(true)
	var ps=School.new();var pd=D.new()
	if not ck(pd.open(src) and ps.load_catalog(src,pm,d.native.proof.weapon_grade) and ps.select_item(id) and ps.quote(pm,"remove").ok and ps.commit(pm,save).ok and Titles.issued(pm,id),"real premium 98 purchase and real quality upgrade exact own existing title; unload current weapon"):done();return
	var original_title=pm[Titles.KEY].duplicate(true);var original_order=pm[Titles.ORIGIN].duplicate(true)
	if not ck(move(pd,pm,"deposit",id,1) and not pm.inventory.has(id) and not Titles.issued(pm,id) and D.state(pm).slots["1"].mark.uid==premium_mark.uid and D.Wpn.custody_issued(pm,id,int(premium_mark.uid)),"premium title valid in custody only, not falsely wearable or duplicated"):done();return
	bad=pm.duplicate(true);bad[Titles.KEY].titles[str(int(premium_mark.uid))].item="570003"
	ck(D.state(bad).is_empty(),"wrong current item with real paid title not a valid bank receipt")
	var pc=JSON.parse_string(JSON.stringify(pm));var pd2=D.new()
	if not ck(pd2.open(src) and move(pd2,pc,"withdraw",id,1) and Titles.issued(pc,id) and same(A.record(pc,id),premium_mark) and same(pc[Titles.KEY],original_title) and same(pc[Titles.ORIGIN],original_order) and pc.gold==original_premium.gold and pc.wins==original_premium.wins,"actual paid independent premium UID and orders unchanged through cold bank round-trip"):done();return
	ck(FileAccess.get_sha256(args[1])==hash1 and FileAccess.get_sha256(args[2])==hash2,"both actual historical source slots byte-identical")
	evidence={"ordinary_uids":[3,1,2],"premium_uid":premium_mark.uid,"ordinary_high_ids":ids,"premium_id":id,"ordinary_wallet":cold.gold,"premium_wallet":pc.gold}
	done()
