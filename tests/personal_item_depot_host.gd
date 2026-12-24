extends SceneTree
const Dep=preload("res://game/personal_item_depot.gd")
const DepotWindow=preload("res://app/personal_item_depot.gd")
const W=preload("res://world/kx_world.gd")
const Disk=preload("res://app/persistence.gd")
const Inter=preload("res://app/interaction_policy.gd")
const Add=preload("res://game/addition_state.gd")
const S="user://slot-01.json"
var checks=0;var errors=[];var saves=0;var rejected=false;var rev="";var p={};var w=W.new();var pop;var seen=[];var base=""
func ck(a,msg)->bool:
	checks+=1;print("DEPOT_CHECK ",checks," ",msg)
	if not a:errors.append(msg);printerr("DEPOT_FAIL ",msg)
	return a
func done():
	if is_instance_valid(w):w.free()
	print("NATIVE_PERSONAL_ITEM_DEPOT ",JSON.stringify({"checks":checks,"failures":errors,"writes":saves,"money":p.get("gold"),"wins":p.get("wins"),"terrain":"authored QA, original 5670 NPC coordinates and source data"}));quit(0 if errors.is_empty() else 1)
func persist(c):
	if rejected:return {"ok":false}
	var r=Disk.write_json_if_sha(S,Disk.pack_slot(c,w.save_state(),"5670"),rev)
	if r.ok:rev=r.sha256;saves+=1
	return r
func entered(d,id,cell):
	if d!="1000" or id!="914" or cell!=Vector2i(301,266):return
	seen.append([d,id,cell]);pop=DepotWindow.new();pop.visible=false;w.add_child(pop)
	if not pop.setup(p,base,w,persist):print("OPEN ERROR ",pop.system.last_error);pop.queue_free();pop=null
func _initialize():call_deferred("run")
func bag_button(id:String):
	for b in pop.item_list.get_children():
		if b.item_id==id:return b
	return null
func opt_confirmation(on:bool):
	if on:
		var f=FileAccess.open(Inter.LOCAL_FILE,FileAccess.WRITE);f.store_string('{"confirm_ordinary":true}');f.close()
	else:DirAccess.remove_absolute(ProjectSettings.globalize_path(Inter.LOCAL_FILE))
func right_once(b):
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true
	var ok=b.dispatch_right(e)
	# Simulate repeat from current GUI on the same press, not a second click.
	b.dispatch_right(e)
	var release=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_RIGHT;release.pressed=false
	b.dispatch_right(release)
	return ok
func run():
	base=OS.get_cmdline_user_args()[0]
	if not OS.get_environment("HOME").get_file().begins_with("kx-personal-item-depot-"):quit(3);return
	var disk=Disk.read_json(S);p=Disk.unpack_slot(disk.value).profile;rev=FileAccess.get_sha256(S);var old=p.duplicate(true)
	root.add_child(w);w.size=Vector2(1000,700);w.set_avatar_enabled(false);await process_frame
	if not ck(p.wins==28 and p.gold==725 and Add.record(p,"111010").uid==7 and w.setup(base,"centercity03"),"earned 28 wins; authentic paid piece UID7; authored city terrain, original tables"):done();return
	if not ck(not Dep.onsite(w.state(),true),"no reading shared physical map as actual logical arrival"):done();return
	if not ck(w._install_map("centercity03",Vector2i(298,265),"1000") and w.navigate_source_quest("1000","914",Vector2i(301,266)),"native NPC and target; install explicit logical domain on QA grid then start real walking"):done();return
	w.source_quest_requested.connect(entered)
	if not ck(not Dep.onsite(w.state(),true),"not at counter while walking"):done();return
	for _i in 60:w._process(.1)
	if not ck(w.request_source_quest() and is_instance_valid(pop),"standing/press F opens personal depot, independent of Lv1–50 tutorial"):done();return
	for i in 40:
		if pop.terrain.phase!="checking":break
		pop._process(.01)
	var sys=pop.system;var site=pop.live;var facts=w.state()
	if not ck(pop.live() and seen.size()==1 and sys.art.gui and sys.names.size()==57 and sys.wear_sources.size()==2 and not sys.art.bg_present and not pop.bg_loaded,"5670 guide, native location, named graphic control and original resolution; missing real depot art disclosed"):done();return
	for k in ["9000",""]:
		var wrong=facts.duplicate(true);wrong.known_travel_domain=k;ck(not Dep.onsite(wrong,true),"wrong or unknown logical domain refuses")
	ck(not sys.prepare(p,"deposit","121072",1).ok and not sys.prepare(p,"deposit","431124",1).ok and not sys.prepare(p,"withdraw","111010",1).ok,"worn bound socket gear and missing stock refused")
	opt_confirmation(true);pop.choose("111010");pop.shelf[0].pressed.emit();var stale=pop.ticket;pop.abort.pressed.emit();opt_confirmation(false)
	ck(stale>0 and saves==0 and not sys.commit(p,stale,site,persist).ok and p==old,"cancel, no charge or duplicated commit")
	pop.choose("111010");rejected=true;pop.shelf[0].pressed.emit();rejected=false
	ck(p==old and saves==0 and FileAccess.get_sha256(S)==rev,"failed writer no bag, marker, silver or slot change")
	var b=bag_button("111010");var detail=b.detail_snapshot();var old_uid=b.binding_snapshot();ck(detail.rows.any(func(x):return x.label=="个体UID" and int(x.value)==7) and p==old and saves==0,"hover uses real UID7 and cached readonly facts, no quote/write")
	b.pressed.emit();pop.shelf[0].pressed.emit();pop.approve.pressed.emit()
	if not ck(saves==1 and pop.ticket==0 and not pop.approve.visible and not p.inventory.has("111010") and Add.record(p,"111010").is_empty() and p[Dep.KEY].slots["1"].mark==Add.record(old,"111010") and p.gold==old.gold and p.get("beginner_depot_3807")==old.get("beginner_depot_3807"),"old #7 moves not copies; cold original silver tutorial not created"):done();return
	var cold=Disk.unpack_slot(Disk.read_json(S).value).profile;var same=Dep.state(cold)
	if same.is_empty():print("COLD_TRACE ",JSON.stringify({"persist":cold.get(Dep.KEY,{}),"owner_expected":Dep.owner(cold),"same_owner":cold.get(Dep.KEY,{}).get("owner")==Dep.owner(cold),"add":not Add.inspect(cold).is_empty(),"pair":not Dep.Pair.inspect(cold).is_empty(),"plain":Dep.plain_mark(cold.get(Dep.KEY,{}).get("slots",{}).get("1",{}).get("mark",{}))}))
	if not ck(not same.is_empty() and same.slots["1"].id=="111010" and int(same.slots["1"].mark.uid)==7,"cold persisted UID7 still in slot1, missing from bag"):done();return
	# Exercise a previously unmarked ordinary twin; number allocation cannot reuse deposited UID7.
	pop.flip(1);var count=int(p.inventory["110010"]);var drag={"item":"110010","window":pop.get_instance_id(),"binding":bag_button("110010").binding_snapshot()}
	if not ck(pop.shelf[19]._can_drop_data(Vector2.ZERO,drag) and not pop.shelf[19]._can_drop_data(Vector2.ZERO,{"item":"110010","window":-1}),"native two-page layout, only own bag drag accepted"):done();return
	pop.shelf[19]._drop_data(Vector2.ZERO,drag);pop.shelf[19]._drop_data(Vector2.ZERO,drag);var other=int(p[Dep.KEY].slots.get("40",{}).get("mark",{}).get("uid",0))
	if not ck(saves==2 and p.inventory["110010"]==count-1 and other==int(old[Add.KEY].next) and other!=7 and not sys.prepare(p,"deposit","110010",40).ok and not sys.prepare(p,"deposit","110010",41).ok,"slot40 holds one of 22 real duplicates, independent UID, no extra or occupied warehouse slot"):done();return
	var conflict=p.duplicate(true);conflict.inventory["111010"]=1;conflict[Add.KEY].pieces["111010"]={"uid":int(conflict[Add.KEY].next),"rank":0,"points":0,"wear":0};conflict[Add.KEY].next+=1
	ck(not sys.prepare(conflict,"withdraw","111010",1).ok,"distinct body with same model ID prevents overwriting its independent UID")
	var bad=p.duplicate(true);bad[Dep.KEY].slots["1"].mark.uid=other;ck(Dep.state(bad).is_empty(),"duplicated housed UID quarantined")
	bad=p.duplicate(true);bad.created_role.name="别的玩家";ck(Dep.state(bad).is_empty(),"wrong profile cannot use another role's custody marker")
	bad=p.duplicate(true);bad.locked_items={"111010":true};ck(not sys.prepare(bad,"withdraw","111010",1).ok,"unknown item locking record fails closed")
	var quoted=sys.quote(p,"withdraw","111010",1,site)
	var change=FileAccess.open(Dep.LOCAL,FileAccess.WRITE);change.store_string('{"admission_limit":1,"allow_deposit":false}');change.close()
	ck(quoted.ok and not sys.commit(p,quoted.token,site,persist).ok and saves==2 and not sys.prepare(p,"deposit","110010",4).ok and sys.prepare(p,"withdraw","110010",40).ok,"stale rules reject pending commit; lower cap/stop deposits still lets original slot40 back")
	var op=sys.quote(p,"withdraw","111010",1,site);ck(op.ok and not sys.commit(p,op.token,func():return false,persist).ok and saves==2,"departure between quote and write invalidates transfer")
	pop.flip(0);var former=pop.shelf[0].binding_snapshot();ck(right_once(pop.shelf[0]) and saves==3,"one real right press/repeat/release takes the exact UID once");pop.right_take(former);pop.flip(1);pop.shelf[19].pressed.emit()
	var endp=Disk.unpack_slot(Disk.read_json(S).value).profile
	if not ck(saves==4 and endp[Dep.KEY].slots.is_empty() and endp[Dep.KEY].rev==4 and endp.inventory==old.inventory and Add.record(endp,"111010")==Add.record(old,"111010") and Add.record(endp,"110010").uid==other and endp.gold==725 and endp.wins==28 and endp.xp==old.xp,"cold both back with original quantities and UIDs, four writes only; neither money nor battle changed"):done();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dep.LOCAL))
	pop.flip(1);var fast=bag_button("111010");var obsolete=fast.binding_snapshot()
	pop.flip(0);pop.right_store(obsolete)
	ck(saves==4 and p.inventory.has("111010"),"an old visible bag binding after page refresh cannot move a replacement")
	fast=bag_button("111010");var press=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_RIGHT;press.pressed=true
	# The original button is removed synchronously by refresh but the
	# viewport-owned press gate survives. Use current warehouse cell for repeat/release.
	var landed=fast.dispatch_right(press);pop.shelf[0].dispatch_right(press);var release=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_RIGHT;release.pressed=false;pop.shelf[0].dispatch_right(release)
	if not ck(landed and saves==5 and p[Dep.KEY].slots["1"].mark.uid==7 and not p.inventory.has("111010"),"right-click exact genuine bag item selects first eligible empty and writes once despite rebuild/repeat"):done();return
	if not ck(right_once(pop.shelf[0]) and saves==6 and Add.record(p,"111010").uid==7 and preload("res://quests/bamboo_trial/trial.gd").same_data(p.inventory,endp.inventory),"right-click exact warehouse item returns same UID, no fee and no duplicate"):done();return

	# Transfer the original level-60 robe the character purchased before M95, not a hand-made grant.
	var robe_id="133030";var number=int(p[Add.KEY].next);var before=p.duplicate(true)
	if not ck(Dep.wearable_id(robe_id) and sys.names.has(robe_id) and p.inventory.get(robe_id)==1 and not Add.inspect(p).pieces.has(robe_id) and p.armor_worn_v1.robe=="133082" and not sys.prepare(p,"deposit","133082",8).ok and not sys.prepare(p,"deposit","161004",8).ok,"actual unenhanced robe, unrelated upgraded equipped robe and belt protected"):done();return
	var cat=Dep.Robe.new();var grades=preload("res://game/armor_grade_source.gd").new()
	if not ck(cat.load_local(base) and grades.load_local(base),"actual robe loadout and original quality source verify previously worn upgraded robe"):done();return
	cat.attach_grades(grades);var attempt=cat.change(p,robe_id,false,persist)
	if not ck(attempt.ok and p.armor_worn_v1.robe==robe_id and not sys.prepare(p,"deposit",robe_id,8).ok,"equip the actual held same ID, then deposit is prohibited without implicit unequip"):done();return
	var undo=cat.change(p,robe_id,true,persist)
	if not ck(undo.ok and not p.armor_worn_v1.has("robe"),"explicitly unequip this UID with original robe catalog"):done();return
	pop.flip(0);pop.choose(robe_id);pop.shelf[7].pressed.emit()
	var mid=Disk.unpack_slot(Disk.read_json(S).value).profile;var check_mid=Dep.state(mid)
	if not ck(not check_mid.is_empty() and check_mid.slots["8"].mark.uid==number and not mid.inventory.has(robe_id) and not Add.inspect(mid).pieces.has(robe_id) and not cat.held(mid,robe_id),"cold warehouse has the real robe, absent from bag, no longer equippable"):done();return
	pop.shelf[7].pressed.emit()
	var fin=Disk.unpack_slot(Disk.read_json(S).value).profile
	print("ROBE_COLD ",JSON.stringify({"uid":Add.record(fin,robe_id).get("uid"),"expected":number,"same":fin.inventory==endp.inventory,"wear":cat.can_wear(fin,robe_id)}))
	if not ck(Dep.state(fin).slots.is_empty() and fin.inventory==endp.inventory and fin.gold==before.gold and fin.wins==before.wins and Add.record(fin,robe_id).uid==number and cat.can_wear(fin,robe_id)=="","withdraw authentic robe same UID; can wear again, returns no gold/xp or free part"):done();return
	var expected_writes=saves
	var badsrc=FileAccess.open(base.path_join("ini/Helptxt.ini"),FileAccess.READ_WRITE);var q=sys.quote(p,"deposit","111010",1,site);badsrc.seek_end();badsrc.store_string("\n; test stale reference\n");badsrc.close()
	ck(q.ok and not sys.commit(p,q.token,site,persist).ok and saves==expected_writes and FileAccess.get_sha256(S)==rev,"changed original help on private QA copy rejects pending transfer")
	done()
