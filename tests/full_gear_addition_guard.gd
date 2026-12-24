extends "res://tests/main_hand_quality_guard.gd"
const Add=preload("res://game/addition_smith.gd")
func has_normal_ranks(row:Dictionary)->bool:
	var bonus=row.get("bonus",{})
	for rank in range(1,13):
		if not bonus.has(str(rank)):return false
	return true
func add(s,p,id:String,w:Callable)->bool:
	return repair(s,p,"buy","",w) and repair(s,p,"open","",w) and repair(s,p,"add",id,w)
func run():
	var home=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not home.get_file().begins_with("kx-full-gear-addition-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/") or not external.is_absolute_path():quit(2);return
	var a=Add.new();var b=Book.new();b.setup();b.load_accessories(external);b.load_quality(external);b.load_sockets(external);b.load_durability(external);b.armor.load_local(external)
	if not b.load_additions(external) or not a.setup(external,b.addition_source):printerr("source",b.addition_source.error);quit(3);return
	var source=a.facts
	ck(source.rows.size()==85 and source.armor_rows.size()==800 and source.weapon_rows.size()==1040,"85 low accessory + 160x5 armor +208x5 weapon proven addition variants")
	var supports=0;var reviewed=0
	for id in source.weapons.rows:
		if id.begins_with("570"):
			reviewed+=1;ck(source.has(id) and source.row(id).bonus.size()==12 and not source.row(id).bonus.has("13"),"reviewed native dagger ordinary cap only "+id)
		supports+=1
		var good=true
		for k in 5:
			var row=source.row(str(int(id)+k))
			if row.get("stat")!="atk" or row.get("kind")!="weapon" or not has_normal_ranks(row) or row.quality_rank!=k:good=false;break
		ck(good,"original weapon all verified low-rank shapes "+id)
	ck(reviewed==7 and supports==56,"seven original low dagger families explicitly ordinary-only")
	for id in source.armor.rows:
		if not id.ends_with("0"):continue
		var stat=source.armor.rows[id].stat;var good=true
		for k in 5:
			var row=source.row(str(int(id)+k))
			if row.get("stat")!=stat or row.get("kind")!="armor" or not has_normal_ranks(row) or row.quality_rank!=k:good=false;break
		ck(good,"original one actual defense or agility per armor family "+id)
	var shura="431000";var grade="431001";var dst="431011";var robe="133000";var belt="161000";var shoes="181000"
	ck(source.row(shura).bonus["1"]==[4,4] and source.row(shura).bonus["2"]==[9,8] and source.row(shura).bonus["3"]==[14,12] and source.row("131000").bonus["1"]==[5,3] and source.row("131000").bonus["2"]==[12,7] and source.row("131000").bonus["3"]==[18,10],"actual original low addition attack and defense numbers")
	ck(source.row(belt).stat=="spd" and source.row(belt).bonus["1"].size()==2 and source.row(belt).bonus["1"][1]>0,"real agility uses final original flat column")
	if not errors.is_empty():finish_add(source);return
	var role=Role.new();role.load_local(external);var p=role.candidate(Growth.new().setup(b),3,1,"低阶","adventure").profile
	p.level=30;p.gold=20000;p.wins=10
	var w=func(_p):return {"ok":true}
	var fail=func(_p):return {"ok":false}
	var svc=School.new();var q=Quality.new().setup(b.quality_source);var f=Forge.new();var socket=Socket.new();var r=Repair.new()
	if not svc.load_catalog(external,p,b.quality_source.weapon_grade) or not f.load_local(external).ok or not socket.setup(external) or not r.setup(external):quit(4);return
	ck(svc.select_item(shura) and act(svc,p,"buy",w) and repair(a,p,"buy","",w) and repair(a,p,"open","",w) and not a.preview(p,"add",shura).ok,"weapon not active: no actual stone consumption")
	ck(act(svc,p,"wear",w) and transact(socket,p,"buy_blood3","",w) and transact(socket,p,"open_blood3","",w) and transact(socket,p,"open_weapon",shura,w) and transact(socket,p,"buy_gem","",w,"8001004") and transact(socket,p,"inlay",shura,w,"8001004"),"true weapon stone first hole plus addition material independent")
	ck(transact(socket,p,"buy_blood10","",w) and transact(socket,p,"open_blood10","",w) and transact(socket,p,"open_weapon2",shura,w) and transact(socket,p,"buy_gem","",w,"8001020") and transact(socket,p,"inlay",shura,w,"8001020",2),"genuine second socket")
	# Fixture-only ordinary armor ownership; actual host test purchases all pieces from merchants.
	for id in [robe,belt,shoes,"131000"]:p.inventory[id]=1
	for id in [robe,belt,shoes]:ck(b.armor.change(p,id,false,w).ok,"own actual armor slot "+id)
	ck(not a.preview(p,"add","131000").ok,"foreign school robe rejected")
	var before=p.duplicate(true);var op=a.quote(p,"add",shura)
	ck(op.ok and not a.commit(p,op.token,fail).ok and p==before,"save failure preserves the actual stone, weapon and dual sockets")
	var base=model(b,p,svc).units.hero1
	ck(repair(a,p,"add",shura,w) and add(a,p,robe,w) and add(a,p,belt,w) and add(a,p,shoes,w),"one existing stone and three earned-fixture materials apply actual low rank")
	var after=model(b,p,svc).units.hero1
	ck(after.atk>base.atk and after.def>base.def and after.spd>base.spd and after.max_mp==base.max_mp and after.socket_weapon_damage==250 and int(after.socket_recorded_power)==2,"actual separate attack defense agility, two gems retained")
	var nake=p.duplicate(true);forbid_extra(nake,shura)
	var u=model(b,nake,svc).units.hero1
	ck(u.atk<after.atk and u.def==after.def and u.spd==after.spd and u.socket_weapon_damage==250 and u.max_mp==after.max_mp,"weapon addition not a gem or armor effect")
	# Prove the percent plus flat formulas exactly without changing the game's ordinary config.
	var bare_attack=svc.facts_for(shura);var bare=p.duplicate(true);bare[School.KEY]="";var raw=model(b,bare,svc).units.hero1.atk
	var policy=preload("res://game/iron_weapon_policy.gd")
	ck(after.atk==policy.attack(raw,bare_attack.pct+4,bare_attack.flat+4,bare_attack.local_rules),"native addition is combined before same configured weapon rounding")
	var stripped=p.duplicate(true)
	for id in [robe,belt,shoes]:forbid_extra(stripped,id)
	var undef=model(b,stripped,svc).units.hero1
	var whole=p.duplicate(true);whole.armor_worn_v1={}
	var naked=model(b,whole,svc).units.hero1
	var bp=int(source.row(robe).bonus["1"][0])+int(source.row(shoes).bonus["1"][0]);var bf=int(source.row(robe).bonus["1"][1])+int(source.row(shoes).bonus["1"][1])
	var sp=source.row(belt).bonus["1"]
	var armor_base= b.armor.stats(whole,naked.def,naked.spd)
	ck(after.def==b.armor.stats(p,naked.def,naked.spd,source)[0] and after.def>undef.def and after.spd>undef.spd and b.armor.stats(p,naked.def,naked.spd,source)[1]>b.armor.stats(p,naked.def,naked.spd)[1] and bp>0 and bf>0 and sp[1]>0 and armor_base[0]==naked.def,"actual pooled defense percent and fixed agility source")
	ck(add(a,p,shura,w) and add(a,p,shura,w) and State.record(p,shura).rank==2 and State.record(p,shura).socket.holes==2,"actual +1→+2 retains other equipment state")
	p[State.KEY].pieces[shura].wear=20;ck(q.preview(p,"mend",shura).code=="wear" and repair(r,p,"normal",shura,w),"same physical +2 weapon requires normal repair before change of grade");var mark=State.record(p,shura).duplicate(true)
	ck(stone(q,p,w) and mend(q,p,shura,w) and State.record(p,grade)==mark and School.hand(p)==grade,"grade migration of same +2/two holes/wear")
	ck(act(svc,p,"train",w) and f.quote(p,grade).ok,"actual same class training required at next level")
	var offer=f.quote(p,grade);before=p.duplicate(true)
	ck(offer.ok and not f.commit(p,offer.token,fail).ok and p==before,"grade-level transaction save failure safe")
	offer=f.quote(p,grade)
	ck(offer.ok and f.commit(p,offer.token,w).ok and School.hand(p)==dst and State.record(p,dst)==mark and source.extra(p,dst,"atk")==source.row(dst).bonus["2"],"actual same grade level moves rank +2 and reads target original bonus, not former raw row")
	var moved=model(b,p,svc).units.hero1
	p[State.KEY].pieces[dst].wear=State.wear_cap(source.row(dst))
	var broken=model(b,p,svc).units.hero1
	ck(broken.atk<moved.atk and broken.socket_weapon_damage==0 and not a.preview(p,"add",dst).ok,"broken original disables all weapon stats, addition and sockets")
	ck(svc.select_item(dst) and act(svc,p,"remove",w) and repair(r,p,"buy","",w) and repair(r,p,"special",dst,w) and act(svc,p,"wear",w) and State.record(p,dst).uid==mark.uid and State.record(p,dst).rank==2 and model(b,p,svc).units.hero1.atk==moved.atk,"special repair restores same physical +2 and gems")
	# Source integrity: exact old source row cannot be silently replaced at commit.
	var fixture=ProjectSettings.globalize_path("user://add_copy");var rels={}
	for item in Grade.FILES+SchoolSrc.BASE_FILES:rels[item]=true
	for item in Proof.FILES+AddSource.Paths:rels["/".join(item)]=true
	for rel in rels:
		var dest=fixture.path_join(rel);DirAccess.make_dir_recursive_absolute(dest.get_base_dir());ck(DirAccess.copy_absolute(external.path_join(rel),dest)==OK,"isolated source "+rel)
	var tmp=Add.new()
	if not tmp.setup(fixture):ck(false,tmp.facts.error);finish_add(source);return
	ck(repair(tmp,p,"buy","",w) and repair(tmp,p,"open","",w),"actual low stone for stale quote")
	offer=tmp.quote(p,"add",dst);before=p.duplicate(true)
	var path=fixture.path_join("ini/ItemAdd.ini");var bytes=FileAccess.get_file_as_bytes(path)
	var native=""
	for line in bytes.get_string_from_ascii().split("\n",false):
		if line.begins_with("431010 1 "):native=line.strip_edges();break
	if native=="":ck(false,"isolated row unavailable");finish_add(source);return
	put(path,bytes+("\n"+native+"\n").to_ascii_buffer())
	ck(offer.ok and not tmp.commit(p,offer.token,w).ok and p==before,"actual duplicate source row after quote aborts without debit")
	ck(tmp.setup(fixture) and not tmp.facts.has(dst) and tmp.facts.has(shura) and tmp.facts.has(robe),"duplicate row excludes only that actual family")
	put(path,bytes)
	finish_add(source)
func forbid_extra(p:Dictionary,id:String):
	p[State.KEY].pieces[id].rank=0
	p[State.KEY].pieces[id].points=0
	if not p[State.KEY].pieces[id].has("socket") and not p[State.KEY].pieces[id].has("wear"):p[State.KEY].pieces.erase(id)
func finish_add(s):
	print("FULL_GEAR_ADDITION_GUARD ",JSON.stringify({"checks":n,"errors":errors,"accessories":s.rows.size(),"armor":s.armor_rows.size(),"weapon":s.weapon_rows.size()}));quit(0 if errors.is_empty() else 1)
