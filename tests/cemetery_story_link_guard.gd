extends SceneTree
## Actual unmodified 5670 tables + deliberately authored checker floor only.
## Controlled memory CAS; old real role file is read-only throughout.
const P=preload("res://quests/local_routes/cemetery_story_link.gd")
const W=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const K=preload("res://quests/bulk_native/contract.gd")
const Cat=preload("res://quests/bulk_native/catalog.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var count=0
var errors=[]
var w
var calls=0
var allow=false
var landing={}
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	count+=1;print("CEMETERY_LINK_",("OK " if ok else "FAIL "),msg)
	if not ok:errors.append(msg)
	return ok
func writer(d:Dictionary)->Dictionary:
	calls+=1
	if allow:landing=d.duplicate()
	return {"ok":allow}
func walk()->bool:
	for i in 16000:
		if w.state().steps_left==0:return true
		w._process(.085)
	return false
func done():
	if is_instance_valid(w):w.free()
	print("CEMETERY_STORY_LINK_GUARD ",JSON.stringify({"checks":count,"errors":errors,"candidate_write_calls":calls,"source_floors":"AUTHOR checker, not original","real_player_writes":0}))
	quit(0 if errors.is_empty() else 1)
func run():
	var x=OS.get_cmdline_user_args()
	if x.size()!=3 or not OS.get_environment("HOME").get_file().begins_with("kx-bulk-proof-"):quit(3);return
	var sha=FileAccess.get_sha256(x[2]);var p=Disk.unpack_slot(Disk.read_json(x[2]).value).profile;var old=p.duplicate(true)
	var actual=P.new()
	ck(not P.config().enabled and not actual.prepare(x[0]),"default off; no automatic route")
	if not ck(not actual.prepare(x[0],"",true) and actual.missing.size()==2 and P.sources_match(actual.native),"actual 5670 direction evidence and exact two absent original DMAPs; no cloud route"):done();return
	ck(Disk.write_json(P.LOCAL,{"enabled":true}).ok,"isolated explicit local configuration")
	var model=P.new()
	if not ck(model.prepare(x[1]) and model.ready and model.fresh(),"actual original tables; AUTHOR checker two floors and safe stations"):print(model.why);done();return
	ck(model.proof.size()==2 and model.maps[P.C].goals==[Vector2i(73,111),Vector2i(32,106)],"root precise two source NPC feet required")
	w=W.new();w.size=Vector2(900,570);w.set_avatar_enabled(false);root.add_child(w)
	if not ck(w.setup(x[1],"upgrade01"),"actual world on unique AUTHOR 2110 checker"):done();return
	w.set_travel_persist(writer);w.set_travel_gate(func(_id):return true)
	ck(P.domain(w.state())==P.U and model.actor_ok(p,w),"true old high-level player; safe unique-domain evidence")
	ck(not model.quote(w,p,x[2]).ok,"remote quote denied without original position witness")
	if not ck(model.walk(w,p).ok and walk() and model.world_ok(w,P.U,true),"actual player walked to checked unique source station"):done();return
	var t=model.quote(w,p,x[2])
	if not ck(t.ok and t.from=="2110" and t.to=="2120","explicit exact shared destination quote; no fake R door"):done();return
	var lost=t.duplicate(true);lost.sha="0".repeat(64)
	ck(not model.transfer(w,p,x[2],lost).ok and calls==0,"stale slot SHA denies")
	ck(not model.transfer(w,p,x[2],t).ok and calls==1 and w.state().map=="upgrade01","controlled CAS failure retains previous world")
	allow=true
	if not ck(model.transfer(w,p,x[2],t).ok and calls==2 and P.domain(w.state())=="2120" and landing.logical_arrival=="2120","one controlled actual transfer authenticates 2120 only"):done();return
	ck(Compare.same_data(p,old) and FileAccess.get_sha256(x[2])==sha,"no profile mutation or real old file writes")
	ck(not model.transfer(w,p,x[2],t).ok and calls==2,"old outbound ticket cannot repeat")
	var lc=w.state().cell
	ck(w._install_map("cemetery",Vector2i(lc[0],lc[1]),"6120") and P.domain(w.state())=="" and not model.walk(w,p).ok,"wrong shared logical instance cannot use this route")
	w._install_map("cemetery",Vector2i(lc[0],lc[1]),"2120")
	# Explicit ordinary M105 root metadata and both source cells now ready
	# on controlled 2120. No old reward chain is rerun.
	ck(Disk.write_json(Cat.LOCAL,{"allow_auto16_manual":true,"allow_closed_root_manual":true,"local_task_satchel":true}).ok,"explicit existing task config")
	var cat=Cat.new();cat.prepare(x[1]);var k=K.new();k.setup(cat,100)
	ck(k.prepare_row("6597").ok and k.status(p,"6597").blocked=="" and k.actual(w,k.status(p,"6597").target),"first root engine actually reachable from authenticated 2120; no payout replay")
	ck(k.status(p,"6598",false).blocked.contains("6597"),"no bypass of actual root predecessor")
	# Rebuild plan because explicit task policy changed; then genuine reverse
	# route. No previous task/pay is changed.
	if not ck(model.prepare(x[1]) and model.walk(w,p).ok and walk(),"return station can be reached through actual AUTHOR surface"):done();return
	var reverse=model.quote(w,p,x[2])
	ck(reverse.ok and reverse.to=="2110","explicit reverse direction")
	ck(model.transfer(w,p,x[2],reverse).ok and P.domain(w.state())=="2110" and calls==3,"actual reverse controlled commit, correct unique domain")
	ck(Compare.same_data(p,old) and FileAccess.get_sha256(x[2])==sha,"both direction candidates preserve all player data and real file")
	ck(Disk.write_json(P.LOCAL,{"enabled":false}).ok and not model.fresh() and not model.walk(w,p).ok,"disable invalidates old source ticket; no stale travel")
	done()
