extends "res://tests/ordinary_capture_host.gd"
## Real default-adventure slot. No fabricated levels, battle receipts, capture RNG, inventory, or pet vectors.
const NativeRole=preload("res://game/role_creation.gd")
const FieldEvent=preload("res://game/field_taming.gd")
const Disk=preload("res://app/persistence.gd")
const Party=preload("res://game/capture_system.gd")
const BirthLedger=preload("res://game/pet_birth_stats.gd")
var route=[]
var started=0
var blocked_battles=0
var stop_receipts=0
var turns_total=0
var training_start=0
var subject_ids:Array=[]
func finish():
	if is_instance_valid(ui):ui.free();ui=null
	print("NATURAL_FUSION_HOST "+JSON.stringify({"passed":passed,"failed":failures,"elapsed_ms":Time.get_ticks_msec()-started,"training_ms":Time.get_ticks_msec()-training_start if training_start>0 else 0,"blocked_battles":blocked_battles,"turns_total":turns_total,"stopped_individual_receipts":stop_receipts,"route":route,"observed":measures}));quit(0 if failures.is_empty() else 1)
func launch_adventure()->bool:
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var due=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<due:await process_frame
	if not ui.scan_result.get("ok",false) or not click("创建人物 · 选择原生幻兽"):return false
	var f=view(ui.body,"created")
	if f==null or f.opening!="adventure":return false
	f.name_input.text="修行同伴";f.name_input.text_changed.emit("修行同伴")
	return click("核对创建信息") and not Disk.slot_artifacts(SLOT) and click("确认新建并保存") and ui.screen=="world"
func cap_page():
	return view(ui.body,"taming_requested")
func released(id:String,deploy:bool,recall_starter:bool=false)->bool:
	if not click("捕兽与出征") or not click("牢笼"):return false
	var page=cap_page()
	if page==null or not page.system.ledger(ui.profile).cages.has(id):return false
	var chosen=false
	for b in page.cage_grid.find_children("*","Button",true,false):
		if str(b.get_meta("cage_id",""))==id and not b.disabled:b.pressed.emit();chosen=true;break
	if not chosen:page.pick_cage_card(id) # same actual item selection callback
	if not click_access("放出") or not ui.profile.pets.has(id):return false
	if not click("查看储备 / 出征  →"):return false
	if recall_starter:
		if not pick_pet(page,"starter") or not click("召回到储备") or ui.profile.pets.starter.deployed:return false
	if deploy:
		if not pick_pet(page,id) or not click("让它出征") or not ui.profile.pets[id].deployed:return false
	return click("返回探索") and ui.screen=="world"
func field_capture()->String:
	await process_frame;await process_frame
	var w=ui.world_view;var mark=w.get_node_or_null("FieldTamingMarker")
	if mark==null or not mark.logic.source_ready or not click("火云老道 · 前往驯宠"):return ""
	for tick in 250:
		if w.state().steps_left==0:break
		w._process(.1)
	await process_frame
	if w.state().cell!=[25,22] or not click("与火云老道相遇") or not click("安抚火云老道") or not click("安抚火云老道"):return ""
	var tries=0
	while mark.latest.get("code","")!="caught" and tries<20:
		if not click("捕捉火云老道"):return ""
		tries+=1;await process_frame
	if mark.latest.get("code","")!="caught":return ""
	var id=str(mark.latest.pet_id)
	route.append({"origin":"bamboo_field_contract","attempts":tries,"cage":id,"location":w.state().cell})
	if mark.box.visible:click("离开委托")
	return id
func capture_second()->String:
	if not choose_map("hou-pk01"):return ""
	var tries=0
	for fight in 4:
		if not click("进入斗法"):return ""
		while await wait_for_owner():
			var hud=ui.stage.get_node("BattleHUD");var capture=hud.wild_capture
			if capture==null or not capture.available() or not "enemy2" in capture.sys.choices() or ui.sim.units.enemy2.source_type!="200110":return ""
			if not click("捕捉"):return ""
			step_target("enemy2");tries+=1;await process_frame
			if capture.response.get("code","")=="caught":
				var id=str(capture.response.pet_id)
				var oldwin=int(ui.profile.wins)
				# Remaining enemy actually defeated; never claim a fabricated victory.
				if not await learn_win("捕获后的余敌",false):return ""
				if int(ui.profile.wins)!=oldwin+1:return ""
				route.append({"origin":"ordinary_local","attempts":tries,"cage":id,"wins":int(ui.profile.wins)})
				return id
			if tries>=30:return ""
		if not click("返回地图"):return ""
	return ""
func retired_and_back()->bool:
	var audio=ui.stage.sk_fx.audio;audio.watch_retirement();var refs=audio.retirement_probes();refs.append_array(audio._streams.values().map(func(x):return weakref(x)))
	if not click("返回地图") or ui.screen!="world":return false
	var t=Time.get_ticks_msec()
	while refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()-t<3000:await process_frame
	return not refs.any(func(w):return w.get_ref()!=null)
func learn_win(where:String,dual:bool)->bool:
	var owner0=int(ui.profile.level);var before=ui.profile.pets.duplicate(true);var w0=int(ui.profile.wins)
	if not ck(click("自动 / 手动"),"normal auto switch "+where):return false
	for id in subject_ids:
		for slot in ["pet1","pet2"]:
			var u=ui.sim.units.get(slot,{})
			if u.get("source_pet_id")==id and not ck(u.get("skills",[]).is_empty(),"source acquired fire without unlearned example skills "+id):return false
	var count=0
	while ui.sim.result=="" and count<500:
		ui.auto_t.timeout.emit();count+=1;await process_frame
	turns_total+=count
	if not ck(ui.sim.result=="win" and int(ui.profile.wins)==w0+1 and int(disk().profile.wins)==w0+1,"actual ordinary victory "+where):return false
	var blocked=0
	for id in subject_ids:
		if not before.has(id) or not before[id].deployed:continue
		var pet=before[id];var after=disk().profile.pets[id];var diff=int(pet.level)-owner0
		var grant=0 if diff>=5 else 40
		var total=int(pet.xp)+grant
		var levels=int(total/80)
		if not ck(int(after.level)==int(pet.level)+levels and int(after.xp)==total%80 and after.birth6.uid==pet.birth6.uid and same_six(after.birth6.born,pet.birth6.born),"legit same individual XP "+id+" diff "+str(diff)):return false
		if grant==0:blocked+=1;stop_receipts+=1
	if dual and blocked>0:blocked_battles+=1
	if blocked>0 and dual:ck(ui.log_text.contains("经验+0"),"owner sees level-gap pause message")
	if not ck(not ui.profile.pets.has("feed1") and ui.profile.fusion_grass==0,"adventure victory gives no teaching pet/grass"):return false
	if not await retired_and_back():return false
	print("M24_WIN "+JSON.stringify({"wins":int(ui.profile.wins),"owner":int(ui.profile.level),"legs":subject_ids.map(func(id):return [int(ui.profile.pets.get(id,{}).get("level",0)),int(ui.profile.pets.get(id,{}).get("xp",0))]),"turns":count,"blocked":blocked,"elapsed_ms":Time.get_ticks_msec()-started}))
	return true
func run():
	started=Time.get_ticks_msec();root.size=Vector2i(1280,800)
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-natural-fusion-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not Disk.slot_artifacts(SLOT),"fresh independent slot"):finish();return
	if not ck(await launch_adventure() and NativeRole.opening_mode(ui.profile)=="adventure" and ui.profile.pets.size()==1 and ui.profile.gold==0 and ui.profile.fusion_grass==0,"actual default adventure only native pet, no initial materials"):finish();return
	var first=await field_capture()
	if not ck(first!="" and disk().profile.capture.cages[first].pet.type_id=="200110" and disk().profile.capture.cages[first].pet.birth6.acquired.route=="bamboo_field_contract","authentic source-backed first field capture with real random attempt"):finish();return
	subject_ids.append(first)
	var uid1=disk().profile.capture.cages[first].pet.birth6.uid
	if not ck(released(first,true) and disk().profile.pets[first].birth6.uid==uid1 and disk().profile.pets[first].level==20 and Party.formation(ui.profile).size()==2,"actual Lv20 release/deploy, never levels edited"):finish();return
	var second=await capture_second()
	if not ck(second!="" and disk().profile.capture.cages[second].pet.type_id=="200110" and disk().profile.capture.cages[second].pet.birth6.acquired.route=="ordinary_local","second fire captured as independent normal enemy; cleared true remaining foe"):finish();return
	subject_ids.append(second)
	var uid2=disk().profile.capture.cages[second].pet.birth6.uid
	if not ck(uid1!=uid2 and released(second,true,true) and disk().profile.pets[second].birth6.uid==uid2 and ui.profile.pets.size()==3 and not ui.profile.pets.starter.deployed and Party.formation(ui.profile).size()==2,"both captured pets in real two seats; starter still owned reserve"):finish();return
	var initial=disk().profile.pets.duplicate(true)
	measures["births"]={first:initial[first].birth6.born,second:initial[second].birth6.born}
	# Choose the weaker in at least one real known initial attribute. Never reroll or edit.
	var main=first;var donor=second;var gains=0
	for k in ["hp","mp","atk","def","agi"]:gains+=floori(maxi(0,int(initial[donor].birth6.current[k])-int(initial[main].birth6.current[k]))*.75)
	if gains==0:main=second;donor=first
	if not ck(choose_map("bamboo"),"real original forest ordinary fights after acquisition"):finish();return
	training_start=Time.get_ticks_msec()
	var n=0
	while int(ui.profile.pets[main].level)<30 and n<36:
		if not ck(click("进入斗法") and ui.sim.units.pet1.source_pet_id in subject_ids and ui.sim.units.pet2.source_pet_id in subject_ids and ui.sim.units.pet1.source_pet_id!=ui.sim.units.pet2.source_pet_id and ui.stage.loaded.pet1 and ui.stage.loaded.pet2 and ui.stage.actors.pet1.unit_id=="monster_101" and ui.stage.actors.pet2.unit_id=="monster_101","real two different captured original source actors "+str(n+1)):finish();return
		if not await learn_win("同养 "+str(n+1),true):finish();return
		n+=1
	if not ck(int(ui.profile.pets[main].level)>=30 and int(ui.profile.pets[donor].level)>=20 and blocked_battles>0,"ordinary real wins reach main30 + donor20 after level-gap pauses"):finish();return
	measures["training_wins"]=n;measures["owner_level"]=int(ui.profile.level);measures["pre_fuse_levels"]=[int(ui.profile.pets[main].level),int(ui.profile.pets[donor].level)]
	if not ck(click("捕兽与出征") and click("出征"),"open actual team composition after training"):finish();return
	var cp=cap_page()
	if not ck(pick_pet(cp,donor) and click("召回到储备") and not ui.profile.pets[donor].deployed and ui.profile.pets[main].deployed and click("返回探索"),"return exactly one companion to reserve as eligible auxiliary"):finish();return
	if not ck(click("进入斗法"),"real baseline battle before fusion"):finish();return
	var seat="pet1" if ui.sim.units.get("pet1",{}).get("source_pet_id")==main else "pet2"
	var old=ui.sim.units[seat].duplicate(true)
	if not ck(old.source_pet_id==main and await retired_and_back(),"baseline actual chosen individual, retreat without extra rewards"):finish();return
	var before=disk().profile;var original=before.pets[main];var input=before.pets[donor];var bytes=FileAccess.get_file_as_bytes(SLOT)
	if not ck(click("幻兽与装备"),"enter actual existing altar"):finish();return
	var altar=ui.body.get_child(0)
	if not ck(altar.focus==main and altar.auxiliaries.has(donor) and click("选择 火云老道") and altar.chosen==[donor],"select exact same-kind trained reserve on altar"):finish();return
	var preview=ui.growth.fusion_preview(ui.profile,main,donor)
	var expected={};var bumps={}
	for k in BirthLedger.Keys:
		var current=int(original.birth6.current[k]);var delta=maxi(0,int(input.birth6.current[k])-current)
		bumps[k]=0 if k=="luck" else floori(delta*.75)
		expected[k]=current+int(bumps[k])
	measures["gains"]=bumps;measures["before"]=original.birth6.current;measures["after"]=expected
	if not ck(preview.ok and preview.basis=="individual6" and same_six(preview.after,expected) and same_six(preview.gains,bumps) and preview.total>0 and preview.grass_cost==0 and FileAccess.get_file_as_bytes(SLOT)==bytes,"actual preview positive per-field floor(75%) / luck0, no grass use or write"):finish();return
	if not ck(click("幻化") and click("取消") and FileAccess.get_file_as_bytes(SLOT)==bytes and ui.profile.pets.has(donor),"cancel leaves both trained individuals untouched"):finish();return
	if not ck(click("幻化") and click("确认消耗副宠并幻化") and not disk().profile.pets.has(donor) and disk().profile.pets.has("starter"),"confirm consumes named contributor only"):finish();return
	var after=disk().profile.pets[main]
	if not ck(after.birth6.uid==original.birth6.uid and same_six(after.birth6.born,original.birth6.born) and same_six(after.birth6.current,expected) and int(after.level)==int(original.level) and after.xp==original.xp and after.total_stars==original.total_stars and disk().profile.fusion_grass==0 and after.fusion_daily.used==1 and after.fusion_practice==10,"actual persisted individualized increments; original level, birth, stars, grass invariant"):finish();return
	if not ck(click("返回探索") and await reload_host() and not ui.profile.pets.has(donor) and same_six(ui.profile.pets[main].birth6.current,expected) and ui.profile.pets[main].birth6.uid==original.birth6.uid and click("进入斗法"),"cold read exact same fused individual and no resurrected donor"):finish();return
	var new=ui.sim.units.get(seat,{});var cm=preview.combat_gains
	if not ck(new.get("source_pet_id")==main and new.max_hp==old.max_hp+int(cm.hp) and new.max_mp==old.max_mp+int(cm.mp) and new.atk==old.atk+int(cm.atk) and new.def==old.def+int(cm.def) and new.spd==old.spd+int(cm.agi),"actual next battle uses only newly absorbed increments, not 75% combat panel"):finish();return
	measures["combat_before"]={"hp":old.max_hp,"mp":old.max_mp,"atk":old.atk,"def":old.def,"spd":old.spd}
	measures["combat_after"]={"hp":new.max_hp,"mp":new.max_mp,"atk":new.atk,"def":new.def,"spd":new.spd}
	subject_ids=[main]
	if not await learn_win("幻化后真战",false):finish();return
	ck(not disk().profile.pets.has(donor) and ui.profile.pets.size()==2 and ui.profile.fusion_grass==0,"post-fusion ordinary win never reissues consumed donor")
	measures["final_wins"]=int(ui.profile.wins);finish()
