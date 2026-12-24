extends "res://tests/equipment_dragon_high_host.gd"
const Attach=preload("res://game/equipment_attach_smith.gd")
const AttachSource=preload("res://game/equipment_attach_source.gd")
const AddSource=preload("res://game/addition_source.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("EQUIPMENT_ATTACH_HOST ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func attach_open():
	if not click("千锤百炼 · 附灵"):return null
	return ui.body.find_child("EquipmentAttach",true,false)
func pick_attach(pg,id:String,mat:String)->bool:
	var i=pg.ids.find(id);var j=pg.material_ids.find(mat)
	if i<1 or j<0:return false
	pg.gear_pick.select(i);pg.gear_pick.item_selected.emit(i);pg.material_pick.select(j);pg.material_pick.item_selected.emit(j);return pg.chosen==id and pg.chosen_material==mat
func seed_count(s,mat:String,n:int)->int:
	var t=Attach.new();t.cfg=s.cfg;t.source=s.source
	for i in 1000:
		t.rng.seed=i
		if t.random_result(mat,t.chance(mat)).attrs.size()==n:return i
	return -1
func soul_vector(r:Dictionary)->Array:
	var v=[0,0,0,0,0]
	for x in r.get("attrs",[]):
		var i=AttachSource.STATS.find(x.stat)
		if i>=0:v[i]+=int(x.value)
	return v
func clean_soul(p:Dictionary,id:String)->Dictionary:
	var r=p.duplicate(true);r[State.KEY].pieces[id].erase("soul");r[State.KEY].pieces[id].erase("soul_offer");return r
func add_vec(a:Array,b:Array)->Array:
	var out=[]
	for i in a.size():out.append(a[i]+b[i])
	return out
func shared_buy(pg,b:Button)->bool:
	if b.disabled:return false
	b.pressed.emit()
	if not pg.confirm.visible:return false
	pg.confirm.pressed.emit();return true
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-attach-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual M51 23-win verified copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var old=disk().profile;var id="121071";var dest="121072";var charm="110023";var weapon="431123"
	if not ck(int(old.wins)==23 and int(old.gold)==1902 and State.record(old,id).uid==2 and State.record(old,id).dragon.rank==14 and State.record(old,id).has("binding") and not State.record(old,id).has("soul") and not old.inventory.has(State.SOUL_BASIC),"actual earned predecessor, original high soul and two gems intact, no attach material seeded"):finish();return
	if not ck(await start_host() and open_bag(),"cold native source host"):finish();return
	var pg=attach_open()
	if not ck(pg!=null and pg.system.source.current(true) and pg.system.source.rows.size()==6 and pg.system.source.layout.size()==10 and pick_attach(pg,id,State.SOUL_BASIC),"actual six native materials and ten original control positions"):finish();return
	ck(pg.system.chance(State.SOUL_BASIC)==2500 and pg.system.chance(Attach.ADVANCED)==2500 and pg.system.chance(State.BLOOD)==5000 and pg.system.chance(Attach.WHITE)==10000 and pg.system.chance(State.DRILL)==10000 and pg.system.chance(State.DRILL2)==10000,"native relative double-attribute categories, explicit local uncertain odds")
	var coin=int(ui.profile.gold);var baseline=model(ui.profile).units.hero1;var mark=State.record(ui.profile,id).duplicate(true)
	if not ck(action(pg,pg.buy_btn) and ui.profile.inventory[State.SOUL_BASIC]==1 and int(ui.profile.gold)==coin-12,"actual local purchase of native basic stone, exact own earned silver"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	pg.roll_btn.pressed.emit();ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"first attach quote no consumption")
	pg.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT),"cancel unchanged")
	pg.roll_btn.pressed.emit();var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit();pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and not pg.system.commit(ui.profile,stale,writer).ok,"write failure and stale quote cannot consume or expose result")
	pg.system.rng.seed=seed_count(pg.system,State.SOUL_BASIC,1)
	if not ck(action(pg,pg.roll_btn) and not ui.profile.inventory.has(State.SOUL_BASIC) and State.record(ui.profile,id).soul.attrs.size()==1 and not State.record(ui.profile,id).has("soul_offer"),"actual first local single roll from original material directly applies, no selection needed"):finish();return
	var first=State.record(disk().profile,id).soul.duplicate(true);var same=State.record(ui.profile,id).duplicate(true);same.erase("soul")
	ck(same_native(same,mark) and pg.system.source.piece_ok(first) and delta(model(ui.profile).units.hero1,baseline)==soul_vector(first),"actual source paid first result changes exact local stats on prior physical UID2 and high 14 remains")
	await continue_first(pg,id,dest,charm,weapon,first,baseline)
func continue_first(pg,id:String,dest:String,charm:String,weapon:String,first:Dictionary,baseline:Dictionary):
	var coin:int=0;var raw:PackedByteArray
	# Buy a real existing quality service stone; the attach page consumes
	# from the same inventory, never creates a separate white-stone store.
	if not ck(click("返回人物背包"),"return to existing quality shop"):finish();return
	var q=open_smith()
	if not ck(q!=null and shared_buy(q,q.buy_btn) and ui.profile.inventory[Attach.WHITE]==1 and click("返回人物背包"),"actual existing white stone purchase"):finish();return
	pg=attach_open()
	if not ck(pg!=null and pick_attach(pg,id,Attach.WHITE),"select actual already-purchased white stone"):finish();return
	raw=FileAccess.get_file_as_bytes(SLOT);pg.roll_btn.pressed.emit()
	var writer=pg.persist_profile;var stale=pg.token
	pg.persist_profile=func(_p):return {"ok":false}
	pg.confirm.pressed.emit()
	pg.persist_profile=writer
	ck(raw==FileAccess.get_file_as_bytes(SLOT) and ui.profile.inventory[Attach.WHITE]==1 and not State.record(ui.profile,id).has("soul_offer") and not pg.system.commit(ui.profile,stale,writer).ok,"real failed write and stale replay do not consume, persist or disclose a paid candidate")
	if not ck(action(pg,pg.roll_btn) and not ui.profile.inventory.has(Attach.WHITE),"actual shared white stone consumed for guaranteed double candidate"):finish();return
	var offered=State.record(disk().profile,id).soul_offer.duplicate(true)
	if not ck(offered.attrs.size()==2 and same_native(State.record(ui.profile,id).soul,first) and pg.system.preview(ui.profile,"roll",id,Attach.WHITE).code=="pending" and delta(model(ui.profile).units.hero1,baseline)==soul_vector(first) and not AddSource.check_transfer(ui.profile,id,dest,external).is_empty(),"paid double candidate saved; prior attribute still applies; reroll and transfer blocked"):finish();return
	var p=ui.profile.duplicate(true);p[State.KEY].pieces[id].soul_offer.attrs[0].value+=1
	ck(not Attach.battle_issue(p,ui.book).is_empty(),"tampered stored paid candidate detected")
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and open_bag(),"actual cold reload while paid offer unresolved"):finish();return
	var f=FileAccess.open(Attach.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"enabled":false}));f.close()
	pg=attach_open()
	if not ck(pg!=null and pick_attach(pg,id,Attach.WHITE) and same_native(State.record(ui.profile,id).soul_offer,offered) and same_native(State.record(ui.profile,id).soul,first) and pg.roll_btn.disabled and not pg.keep_btn.disabled,"cold persisted exact same paid candidate; disabling new operations does not strand the prior purchase"):finish();return
	coin=int(ui.profile.gold);raw=FileAccess.get_file_as_bytes(SLOT)
	pg.keep_btn.pressed.emit();ck(pg.confirm.visible and raw==FileAccess.get_file_as_bytes(SLOT),"choosing old also explicit confirmation")
	pg.cancel.pressed.emit();ck(raw==FileAccess.get_file_as_bytes(SLOT) and same_native(State.record(ui.profile,id).soul_offer,offered),"cancel leaves already paid candidate")
	if not ck(action(pg,pg.keep_btn) and not State.record(ui.profile,id).has("soul_offer") and same_native(State.record(ui.profile,id).soul,first) and int(ui.profile.gold)==coin,"filed keep-old paid choice without refund or second charge"):finish();return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Attach.OVER))
	if not ck(click("返回人物背包"),"return to actual existing socket service"):finish();return
	var sp=open_socket()
	if not ck(sp!=null and choose(sp,id) and perform(sp,sp.drill_button) and State.socket_quantity(State.socket_supply(State.inspect(ui.profile)),State.DRILL)==1 and ui.profile.inventory[State.DRILL]==1 and click("返回人物背包"),"actual original drill shared socket purchase, receipt stock matches"):finish();return
	pg=attach_open()
	if not ck(pg!=null and pick_attach(pg,id,State.DRILL) and action(pg,pg.roll_btn) and not ui.profile.inventory.has(State.DRILL) and State.socket_quantity(State.socket_supply(State.inspect(ui.profile)),State.DRILL)==0,"actual original drill consumed once from existing socket receipt; no parallel same-ID inventory"):finish();return
	var new_value=State.record(disk().profile,id).soul_offer.duplicate(true)
	if not ck(new_value.attrs.size()==2 and same_native(State.record(ui.profile,id).soul,first) and action(pg,pg.new_btn) and same_native(State.record(disk().profile,id).soul,new_value) and not State.record(ui.profile,id).has("soul_offer"),"actual paid guaranteed double candidate selected, original replaced only now"):finish();return
	ck(delta(model(ui.profile).units.hero1,model(clean_soul(ui.profile,id)).units.hero1)==soul_vector(new_value),"actual selected five-stat local model effect, not both old and new")
	if not ck(click("返回人物背包"),"return to actual existing advanced forge"):finish();return
	var forge=open_forge()
	if not ck(forge!=null and shared_buy(forge,forge.buy_stone) and int(ui.profile.inventory.get(Attach.ADVANCED,0))==1 and int(ui.profile.get(Attach.ADVANCED_STOCK,0))==1 and click("返回人物背包"),"actual advanced forge source material and same independent receipt bought"):finish();return
	pg=attach_open()
	if not ck(pg!=null and pick_attach(pg,charm,Attach.ADVANCED),"select separate second existing UID4"):finish();return
	pg.system.rng.seed=seed_count(pg.system,Attach.ADVANCED,2)
	if not ck(action(pg,pg.roll_btn) and not ui.profile.inventory.has(Attach.ADVANCED) and int(ui.profile.get(Attach.ADVANCED_STOCK,-1))==0 and State.record(ui.profile,charm).soul.attrs.size()==2 and State.record(ui.profile,charm).uid==4,"real shared advanced stone used in place of upgrading; first controlled double, separate actual UID"):finish();return
	var secondary=State.record(ui.profile,charm).soul.duplicate(true);var main_mark=State.record(ui.profile,id).duplicate(true)
	# M52 source calculation is local; preserve exact recorded rolls even if
	# ranges change, not recalculating earlier purchases.
	f=FileAccess.open(Attach.OVER,FileAccess.WRITE);f.store_string(JSON.stringify({"min_values":{"hp":700},"max_values":{"hp":900}}));f.close()
	ck(Attach.config().min_values.hp==700 and pg.system.source.piece_ok(main_mark.soul) and pg.system.source.piece_ok(secondary),"configuration changes do not reroll previously saved ranges or values")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Attach.OVER))
	if not ck(click("返回人物背包"),"return to actual quality enhancement"):finish();return
	q=open_smith()
	if not ck(q!=null and mend(q,id,dest) and same_native(State.record(disk().profile,dest),main_mark) and click("返回人物背包"),"actual 121071→121072 same UID2, all earlier original gems, high14 soul, binding and local attach result together"):finish();return
	if not ck(click("返回探索") and await reload_host() and click("进入斗法"),"cold actual battle with two applied attached spirits"):finish();return
	var live=ui.sim.units.hero1;var expected=add_vec(soul_vector(new_value),soul_vector(secondary))
	if not ck(delta(live,model(clean_soul(clean_soul(ui.profile,dest),charm)).units.hero1)==expected and live.socket_weapon_damage==250 and State.record(ui.profile,dest).uid==2 and State.record(ui.profile,dest).dragon.rank==14 and State.record(ui.profile,charm).dragon.rank==2 and State.record(ui.profile,weapon).dragon.rank==3,"cold actual battle applies only two saved current attach results and preserves earlier dragon/gems"):finish();return
	if not ck(await auto_win() and click("返回地图") and int(ui.profile.wins)==24,"actual ordinary 24th victory saved"):finish();return
	var after=disk().profile
	ck(after.wins==24 and same_native(State.record(after,dest).soul,new_value) and same_native(State.record(after,charm).soul,secondary),"actual finished battle preserves exact separate records")
	measures={"actual_basic_first":first.attrs,"actual_paid_white_kept_old":offered.attrs,"actual_shared_drill_selected_new":new_value.attrs,"actual_shared_advanced_second":secondary.attrs,"local_combined_stats":expected,"cold_paid_candidate_preserved":true,"main_uid":2,"second_uid":4,"wins":after.wins}
	finish()
