extends "res://tests/main_hand_gems_guard.gd"
const Grade=preload("res://game/weapon_grade_source.gd")
const Quality=preload("res://game/quality_smith.gd")
const Proof=preload("res://game/quality_source.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const AddSource=preload("res://game/addition_source.gd")
const SchoolSrc=preload("res://game/school_weapon_source.gd")
func mend(s,p,id:String,w:Callable)->bool:
	var q=s.quote(p,"mend",id);return q.ok and s.commit(p,q.token,w).ok
func stone(s,p,w:Callable)->bool:return repair(s,p,"buy","",w)
func put(path:String,bytes:PackedByteArray)->void:
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_buffer(bytes);f.close()
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-main-hand-quality-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var src=ProjectSettings.globalize_path("user://grade_fixture");var rels={}
	for rel in Grade.FILES+SchoolSrc.BASE_FILES:rels[rel]=true
	for rel in Proof.FILES:rels["/".join(rel)]=true
	for rel in rels:
		var dest=src.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),dest)==OK,"isolated source "+rel)
	var raw=Grade.new()
	if not raw.load_local(src):printerr(raw.error);quit(3);return
	ck(raw.rows.size()==280 and raw.edges.size()==224,"all original five-quality weapon variants")
	var count=0
	for id in raw.rows:
		if not id.ends_with("0"):continue
		count+=1;var prev=raw.rows[id];var good=true
		for rank in range(1,5):
			var dest=str(int(id)+rank);var row=raw.rows.get(dest,{})
			if row.is_empty() or row.class!=prev.class or row.name!=prev.name or row.school!=prev.school or row.level!=prev.level or row.required_skill!=prev.required_skill or row.pct<prev.pct or row.fixed<prev.fixed or (row.pct==prev.pct and row.fixed==prev.fixed) or row.quality_rank!=rank or raw.edges.get(str(int(dest)-1))!=dest or row.ucGem1!="0" or row.ucGem2!="0":good=false;break
			prev=row
		ck(good,"original five-rank family "+id)
	ck(count==56 and raw.rows["431001"].pct==12 and raw.rows["431002"].fixed==17 and raw.rows["431004"].uAmountLimit=="1200","exact native Shura example and family count")
	var s=Socket.new();var r=Repair.new();var f=Forge.new()
	if not s.setup(external) or not r.setup(external) or not f.load_local(external).ok:printerr(s.facts.error,r.facts.error,f.error);quit(4);return
	ck(s.facts.weapon_items.size()==56 and s.facts.weapon_graded_items.size()==224 and r.facts.weapon_graded_items.size()==224 and f.weapon_routes.size()==48 and f.weapon_graded_routes.size()==192,"old ordinary and new graded equipment graphs remain separate")
	var b=Book.new();b.setup();b.load_accessories(external);b.load_quality(external);b.load_sockets(external);b.load_durability(external);b.armor.load_local(external)
	var role=Role.new();role.load_local(external);var growth=Growth.new().setup(b);var p=role.candidate(growth,3,1,"验轮","adventure").profile
	p.level=30;p.gold=10000;p.wins=10
	var w=func(_p):return {"ok":true}
	var failed=func(_p):return {"ok":false}
	var first="431000";var one="431001";var two="431002";var target="431012"
	var svc=School.new();var q=Quality.new().setup(b.quality_source)
	ck(svc.load_catalog(external,p,raw) and svc.select_item(first) and act(svc,p,"buy",w) and stone(q,p,w) and not q.preview(p,"mend",first).ok,"owned but unworn cannot improve")
	ck(act(svc,p,"wear",w) and transact(s,p,"buy_blood3","",w) and transact(s,p,"open_blood3","",w) and transact(s,p,"open_weapon",first,w) and transact(s,p,"buy_gem","",w,"8001004") and transact(s,p,"inlay",first,w,"8001004"),"real original first blood hole")
	ck(transact(s,p,"buy_blood10","",w) and transact(s,p,"open_blood10","",w) and transact(s,p,"open_weapon2",first,w) and transact(s,p,"buy_gem","",w,"8001020") and transact(s,p,"inlay",first,w,"8001020",2),"real second blood hole and distinct mana")
	if not errors.is_empty():finish(raw,f);return
	p[State.KEY].pieces[first].wear=20
	ck(q.preview(p,"mend",first).code=="wear" and repair(r,p,"normal",first,w),"repair exact main hand before guaranteed quality")
	var old=State.record(p,first).duplicate(true);var uid=int(old.uid);var white=model(b,p,svc)
	var a=q.quote(p,"mend",first);var before=p.duplicate(true)
	ck(a.ok and not q.commit(p,a.token,failed).ok and p==before,"failed save retains exact actual source, stone and mark")
	var socket_cache=q.transfer_cache.get("res://game/socket_source.gd")
	a=q.quote(p,"mend",first)
	ck(a.ok and socket_cache!=null and is_same(socket_cache,q.transfer_cache.get("res://game/socket_source.gd")),"same source snapshot reused only in transaction window")
	p[State.KEY].pieces[first].uid=p[State.KEY].next;p[State.KEY].next+=1;var changed=p.duplicate(true)
	ck(not q.commit(p,a.token,w).ok and p==changed,"changed physically marked UID aborts no debit")
	p.clear();p.merge(before,true)
	var conflict=p.duplicate(true);conflict.inventory[one]=1;conflict[School.RECEIPTS][one]=1
	ck(not q.preview(conflict,"mend",first).ok,"never combine two same-target receipt-backed weapons")
	ck(mend(q,p,first,w) and State.record(p,one)==old and State.record(p,first).is_empty() and not p.inventory.has(first) and not p[School.RECEIPTS].has(first) and p[School.RECEIPTS].get(one)==1 and School.hand(p)==one,"first grade exact unique identity and state")
	var graded=model(b,p,svc)
	ck(graded.units.hero1.atk>white.units.hero1.atk and graded.units.hero1.max_mp==white.units.hero1.max_mp and hit(graded,100)==350 and graded.units.hero2.max_mp==white.units.hero2.max_mp,"actual stronger native attack with isolated two unchanged gems")
	ck(svc.select_item(one) and not svc.quote(p,"buy").ok and stone(q,p,w) and mend(q,p,one,w) and School.hand(p)==two and State.record(p,two)==old,"grade not ordinary stock, exact second grade")
	ck(not f.preview(p,two).ok and act(svc,p,"train",w) and School.skill(p,"431",svc.policy)==2 and School.skill(p,"440",svc.policy)==1,"same required class progression, not entire school")
	a=f.quote(p,two);before=p.duplicate(true)
	ck(a.ok and not f.commit(p,a.token,failed).ok and p==before,"grade level fail atomic")
	a=f.quote(p,two)
	ck(a.ok and f.commit(p,a.token,w).ok and School.hand(p)==target and State.record(p,target)==old and not p[School.RECEIPTS].has(two) and p[School.RECEIPTS].get(target)==1,"preserve grade2 at next original level and exact UID")
	var upgraded=model(b,p,svc);var worn=p.duplicate(true)
	ck(upgraded.units.hero1.atk>graded.units.hero1.atk and upgraded.units.hero1.max_mp==white.units.hero1.max_mp and hit(upgraded,100)==350,"current real next level attack and two original stone effects")
	ck(svc.select_item(first) and act(svc,p,"buy",w) and act(svc,p,"wear",w) and State.record(p,first).is_empty() and State.record(p,target).uid==uid and model(b,p,svc).units.hero1.socket_weapon_damage==0,"new purchased white grade is independent")
	ck(svc.select_item(target) and act(svc,p,"wear",w) and model(b,p,svc).units.hero1.socket_weapon_damage==250,"rewear own graded identity")
	before=p.duplicate(true)
	ck(Repair.settled(p,b,{"result":"win","yuanying":{"active":"yuan"},"units":[{"id":"hero1","side":"ally","source_type":"yuan","source_appearance":"yuanying_face_92","name":"元婴"}]})=="" and p==before,"independent Yuan settlement cannot wear owner item")
	p[State.KEY].pieces[target].wear=State.wear_cap(raw.rows[target])
	var broken=model(b,p,svc);var naked=p.duplicate(true);naked[School.KEY]="";var base=model(b,naked,svc)
	ck(broken.units.hero1.atk==base.units.hero1.atk and broken.units.hero1.max_mp==base.units.hero1.max_mp and broken.units.hero1.socket_weapon_damage==0 and stone(q,p,w) and not q.preview(p,"mend",target).ok and not f.preview(p,target).ok,"zero disables actual original stats and both socket effects")
	ck(act(svc,p,"remove",w) and not svc.quote(p,"wear").ok and repair(r,p,"buy","",w) and repair(r,p,"special",target,w) and act(svc,p,"wear",w) and State.record(p,target).uid==uid and model(b,p,svc).units.hero1.socket_weapon_damage==250,"true repaired same UID retains existing sockets")
	var sh=role.candidate(growth,1,0,"验剑","adventure").profile;sh.gold=10000;sh.wins=5;sh.level=30
	var iron=Iron.new();ck(iron.load_catalog(external,1,b.quality_source.weapon_grade,sh) and iron.select_item(Iron.ID) and act(iron,sh,"buy",w) and act(iron,sh,"wear",w),"original mapped first sword still available")
	if iron.facts_for("420001").is_empty():
		ck(stone(q,sh,w) and not q.preview(sh,"mend",Iron.ID).ok and Iron.hand(sh)==Iron.ID and sh.inventory[Proof.STONE]==1,"missing source grade1 Shushan look refuses to consume or borrow base mesh")
	else:
		ck(stone(q,sh,w) and mend(q,sh,Iron.ID,w) and Iron.hand(sh)=="420001","full local assets: exact next original sword look")
	var cat=Gear.read_external(src);var proof=Proof.new()
	if not cat.ok or not proof.load_local(src,cat.items):printerr("fixture grade source unavailable");finish(raw,f);return
	var tmp=Quality.new().setup(proof);var saved=worn.duplicate(true)
	ck(stone(tmp,saved,w),"real fixture only copied source files, no original writes")
	a=tmp.quote(saved,"mend",target);before=saved.duplicate(true)
	ck(a.ok and not tmp.transfer_cache.is_empty(),"full source snapshot before confirmation")
	var path=src.path_join("ini/EquipImprove.dat");var original=FileAccess.get_file_as_bytes(path);var line=""
	for ln in original.get_string_from_ascii().split("\n",false):
		if ln.begins_with(target+" ") or ln.begins_with(target+"\t"):line=ln.strip_edges();break
	if line.is_empty():ck(false,"isolated source row missing");finish(raw,f);return
	put(path,original+("\n"+line+"\n").to_ascii_buffer())
	ck(not tmp.commit(saved,a.token,w).ok and saved==before and AddSource.check_transfer(saved,target,"431013",src,tmp.transfer_cache)!="","cached source depth rejects new duplicate without consumption")
	var corrupt=Grade.new();ck(corrupt.load_local(src) and corrupt.rows.size()==275 and corrupt.edges.size()==220 and not corrupt.rows.has(target),"fresh scan excludes duplicate family only")
	put(path,original);var restored=Grade.new();ck(restored.load_local(src) and restored.rows.size()==280 and restored.edges.size()==224,"restore isolated source bytes revalidates")
	finish(raw,f)
func finish(raw,f):
	print("MAIN_HAND_QUALITY_GUARD ",JSON.stringify({"checks":n,"errors":errors,"families":raw.rows.size()/5,"grade_edges":raw.edges.size(),"keep_grade_edges":f.weapon_graded_routes.size()}));quit(0 if errors.is_empty() else 1)
