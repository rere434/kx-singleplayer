extends "res://tests/equipment_inherit_host.gd"
const Dragon=preload("res://game/equipment_dragon_smith.gd")
const DragonSource=preload("res://game/equipment_dragon_source.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_DRAGON_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func dragon_open():
	if not click("装备龙魂 · 镶嵌融合"):return null
	return ui.body.find_child("EquipmentDragon",true,false)
func pick_g(pg,id:String)->bool:
	var i=pg.ids.find(id)
	if i<1:return false
	pg.gear_pick.select(i);pg.gear_pick.item_selected.emit(i);return pg.chosen==id
func pick_n(pg,n:int):
	pg.rank_pick.select(n-1);pg.rank_pick.item_selected.emit(n-1)
func action(pg,b:Button)->bool:
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return pg.status.text.begins_with("已保存")
func stock(p:Dictionary,n:int)->int:return Dragon.count(State.inspect(p),n)
func seed_result(cfg:Dictionary,n:int,success:bool,out:int)->int:
	var s=Dragon.new();s.cfg=cfg
	for i in 1000:
		s.rng.seed=i;var r=s.outcome(n)
		if r.success==success and (int(r.rank)==out if success else int(r.lost)==out):return i
	return -1
func actual_fuse(pg,n:int,success:bool,out:int)->bool:
	pg.tabs.current_tab=1;pick_n(pg,n);var seed=seed_result(pg.system.cfg,n,success,out)
	if seed<0:return false
	pg.system.rng.seed=seed
	return action(pg,pg.fuse)
func without_soul(main:String,w:String):
	var p=ui.profile.duplicate(true);p[State.KEY].pieces[main].erase("dragon");p[State.KEY].pieces[w].erase("dragon")
	return model(p).units.hero1
func delta(a:Dictionary,b:Dictionary)->Array:return [a.max_hp-b.max_hp,a.max_mp-b.max_mp,a.atk-b.atk,a.def-b.def,a.spd-b.spd]
func clone_order(s,p:Dictionary,op:String,n:int,id:="")->Dictionary:
	var q=s.quote(p,op,n,id)
	return s.commit(p,q.token,func(_p):return {"ok":true}) if q.ok else q
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-dragon-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated exact M49 21-win verified copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var main="110022";var dest="110023";var weapon="431123"
	if not ck(int(old.wins)==21 and int(old.gold)==2222 and State.record(old,main).uid==4 and State.record(old,main).refine.rank==2 and State.record(old,weapon).uid==3 and State.record(old,weapon).has("binding") and not old.inventory.has("5000001"),"real predecessor only, no Dragon Soul seeded into stock"):finish();return
	if not ck(await start_host() and open_bag(),"cold native source host"):finish();return
	var pg=dragon_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.rows.size()==18 and pg.system.source.edges.size()==17 and pg.system.source.layout.size()==12 and pick_g(pg,main),"verified 18 original rank rows, 17 edges and 12 actual GUI controls"):finish();return
	ck(pg.system.source.record(6).stats==[320,64,80,48,38] and DragonSource.protection_seconds(12)==259200 and DragonSource.protection_seconds(14)==432000 and DragonSource.protection_seconds(16)==604800 and DragonSource.success_bp(13)==10000 and DragonSource.POOLS[1]==[9,7,3,2],"official original tooltip and candidate, chance, protection definitions")
	var money=int(ui.profile.gold);var start=State.record(ui.profile,main).duplicate(true);var w=State.record(ui.profile,weapon).duplicate(true)
	pick_n(pg,1)
	if not ck(action(pg,pg.buy) and action(pg,pg.buy) and stock(ui.profile,1)==2 and int(ui.profile.gold)==money-24,"actual 2×12 silver from earned funds; exact IDs and loose counts"):finish();return
	var initial=model(ui.profile).units.hero1
	var raw=FileAccess.get_file_as_bytes(SLOT);pg.inlay.pressed.emit()
	ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"actual confirmation before any consumption")
	pg.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel atomic")
	pg.inlay.pressed.emit();var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"failed writer and stale confirmation atomic")
	if not ck(action(pg,pg.inlay) and stock(ui.profile,1)==1 and State.record(ui.profile,main).dragon.rank==1 and pg.inlay.disabled,"actual first native socket; no second independent Dragon Soul position"):finish();return
	var one=State.record(ui.profile,main).duplicate(true);one.erase("dragon")
	ck(same_native(one,start) and delta(model(ui.profile).units.hero1,initial)==[50,10,12,7,5],"actual five native increments on selected physical UID; other attributes identical")
	if not ck(action(pg,pg.extract) and stock(ui.profile,1)==2 and same_native(State.record(ui.profile,main),start) and delta(model(ui.profile).units.hero1,initial)==[0,0,0,0,0],"actual free extraction restores same original item and removes exactly stats without touching gems"):finish();return
	if not ck(actual_fuse(pg,1,true,2) and stock(ui.profile,1)==0 and stock(ui.profile,2)==1 and not ui.profile.inventory.has("5000001"),"actual official candidate 2 from two paid rank1 souls, seeded test path only"):finish();return
	# Actual failure outcomes: original range 1–2, distinct seeded tests.
	pick_n(pg,1)
	if not ck(action(pg,pg.buy) and action(pg,pg.buy) and actual_fuse(pg,1,false,1) and stock(ui.profile,1)==1,"actual seeded failure loses one of two"):finish();return
	if not ck(action(pg,pg.buy) and actual_fuse(pg,1,false,2) and stock(ui.profile,1)==0,"actual seeded failure loses two, no duplicate result"):finish();return
	# Controlled detached test of a real possible high result; no high rank
	# is fabricated or injected into gameplay. The same source-supported
	# purchase and fusion methods create actual rank12 on the clone.
	var f=FileAccess.open(Dragon.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"max_purchase_rank":4}));f.close()
	var alt=Dragon.new();var c=ui.profile.duplicate(true);var ok=alt.setup(external,ui.book)
	var ok_buys=ok and clone_order(alt,c,"buy",4).ok and clone_order(alt,c,"buy",4).ok
	var seed=seed_result(alt.cfg,4,true,12);alt.rng.seed=seed
	var res=clone_order(alt,c,"fuse",4) if ok_buys else {}
	ck(res.get("ok",false) and stock(c,12)==1 and stock(c,4)==0 and State.protected_id(c,"5000012") and alt.preview(c,"inlay",12,main).code=="high" and alt.preview(c,"fuse",12).code=="high" and stock(ui.profile,12)==0,"detached original high candidate retained but no unsupported protection path; actual real profile not altered")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dragon.OVER))
	pg.tabs.current_tab=0;pick_n(pg,2)
	if not ck(action(pg,pg.inlay) and State.record(ui.profile,main).dragon.rank==2 and stock(ui.profile,2)==0,"actual produced rank2 inlaid on original refined nimbus UID4"):finish();return
	pick_n(pg,3)
	if not ck(pick_g(pg,weapon) and action(pg,pg.buy) and action(pg,pg.inlay) and State.record(ui.profile,weapon).dragon.rank==3 and stock(ui.profile,3)==0,"actual purchased rank3 inlaid into distinct bound weapon UID3"):finish();return
	var a=State.record(ui.profile,main).duplicate(true);var b=State.record(ui.profile,weapon).duplicate(true);one=a.duplicate(true);one.erase("dragon");var two=b.duplicate(true);two.erase("dragon")
	ck(same_native(one,start) and same_native(two,w) and delta(model(ui.profile).units.hero1,without_soul(main,weapon))==[185,37,45,26,20] and model(ui.profile).units.hero1.dragon_recorded_battle_power==3,"actual two separate UID five-dimensional sums and raw battle-power metadata only")
	var bad=ui.profile.duplicate(true);bad[State.KEY].pieces[main].dragon.stats[0]=99999
	ck(not Dragon.battle_issue(bad,ui.book).is_empty(),"modified original source attribute rejected rather than silently ignored")
	var duplicate=ui.profile.duplicate(true);duplicate.inventory["5000001"]=1
	ck(State.inspect(duplicate).is_empty(),"untracked duplicate loose item rejected")
	if not ck(click("返回人物背包"),"return to ordinary quality"):finish();return
	var forge=open_smith()
	if not ck(forge!=null and mend(forge,main,dest) and same_native(State.record(disk().profile,dest),a) and click("返回人物背包"),"true quality improvement transfers original independent Dragon Soul unchanged with UID"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold real battle after new grade"):finish();return
	var live=ui.sim.units.hero1
	if not ck(delta(live,without_soul(dest,weapon))==[185,37,45,26,20] and live.socket_weapon_damage==250 and live.dragon_recorded_battle_power==3 and State.record(ui.profile,dest).uid==4 and State.record(ui.profile,weapon).uid==3,"cold real battle both source effects, old direct damage retained and true UIDs"):finish();return
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==22,"actual ordinary 22nd victory persists independent Dragon Souls"):finish();return
	var end=disk().profile
	ck(end.wins==22 and State.record(end,dest).dragon.rank==2 and State.record(end,weapon).dragon.rank==3 and State.record(end,dest).refine.rank==2 and State.record(end,weapon).rank==12,"written actual final save two souls and earlier refine/addition survive")
	measures={"actual_rank_1_extracted":true,"actual_fusion_rank_2":true,"actual_rank_3_purchase":true,"two_seeded_failure_outcomes":true,"detached_rank_12_retained":true,"combined_source_stats":[185,37,45,26,20],"raw_power_metadata":3,"accessory_uid":4,"weapon_uid":3,"wins":end.wins}
	finish()
