extends "res://tests/vital_draughts_host.gd"
const XpDose=preload("res://game/experience_draughts.gd")
const ExpCurve=preload("res://game/experience_progression.gd")
var trace={}
func finish():
	if failures.is_empty() and not trace.has("final"):ck(false,"complete timed cold route required")
	if is_instance_valid(ui):ui.free()
	print("EXPERIENCE_DRAUGHT_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":trace,"crafts":crafts}));quit(0 if failures.is_empty() else 1)
func consume(w,key:String,id:String,blocked:bool=false)->bool:
	if not ck(pick(w.target_picker,key) and pick(w.item_picker,id),"actual owned item and body "+key+" "+id):return false
	var before=ui.profile.duplicate(true);var raw=FileAccess.get_file_as_bytes(SLOT)
	if blocked:return ck(w.request.disabled and not press(w.request) and ui.profile==before and FileAccess.get_file_as_bytes(SLOT)==raw,"equal or weaker dose refused "+key)
	var risky=bool(w.shown_risk.get("confirm",false))
	if risky:
		if not ck(press(w.request) and w.approve.visible and press(w.cancel_btn) and ui.profile==before and raw==FileAccess.get_file_as_bytes(SLOT),"actual high chained dose cancel no payment"):return false
	else:
		if not ck(w.shown_quote.ok and not w.approve.visible and ui.profile==before and raw==FileAccess.get_file_as_bytes(SLOT),"ordinary visible dose quote is read-only"):return false
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"actual isolated save failure"):return false
	var confirmed=press(w.request)
	if risky:confirmed=confirmed and press(w.approve)
	DirAccess.remove_absolute(lock)
	if not ck(confirmed and w.status.text.contains("保存失败") and ui.profile==before and raw==FileAccess.get_file_as_bytes(SLOT),"failed payment preserves inventory and timed effects"):return false
	var who=w.model.target(ui.profile,key);var mode=w.model.cfg.mode;var duration=w.model.cfg.duration_seconds
	var paid_once=press(w.request)
	if risky:paid_once=paid_once and press(w.approve)
	if not ck(paid_once and not w.approve.visible and w.token==0,"actual one ordinary action or one explicit high-tier confirmation"):return false
	var expected=before.duplicate(true);var left=int(expected.inventory[id])-1
	if left==0:expected.inventory.erase(id)
	else:expected.inventory[id]=left
	expected[XpDose.KEY]=ui.profile[XpDose.KEY].duplicate(true)
	var rec=ui.profile[XpDose.KEY].targets[who.key]
	if not ck(rec.item==id and rec.mode==mode and int(rec.pct)==XpDose.percentage(id,mode) and int(rec.until)-int(rec.at)==duration and Compare.same_data(expected,ui.profile) and Compare.same_data(expected,disk().profile),"one pill on the exact real UID, no immediate XP/stat or money change"):return false
	trace[key]=rec.duplicate(true);return true
func gain_between(a:Dictionary,b:Dictionary,body:String,legacy:int,p:Dictionary)->int:
	var n=int(b.xp)-int(a.xp)
	if body=="yuan":return n+(int(b.level)-int(a.level))*int(a.basis)
	for lv in range(int(a.level),int(b.level)):
		n+=ExpCurve.threshold(p,body,lv,legacy)
	return n
func verify_win(label:String,rates:Dictionary)->bool:
	var before=ui.profile.duplicate(true)
	if not ck(click("进入斗法") and ui.sim.units.pet2.source_pet_id=="hatched_1" and ui.stage.loaded.pet2 and await auto_win(),"actual source-backed ordinary victory "+label):return false
	var snap=ui.sim.snapshot();var got=ui.profile
	var plain=before.duplicate(true);plain.erase(XpDose.KEY)
	var base_rewards=ui.growth.claim_reward(plain,snap,true)
	if not ck(base_rewards.ok and base_rewards.get("yuan_xp",0)>0 and base_rewards.pet_xp_awarded.has("hatched_1"),"same actual receipt in detached no-dose comparator only"):return false
	var base=Yuan.split(before,snap,int(ui.book.values.reward_xp));var hero_expected=XpDose.extra(base.hero,int(rates.get("hero",0)));var yuan_expected=XpDose.extra(base.yuan,int(rates.get("yuan",0)))
	var hero_actual=gain_between(plain,got,"hero",int(ui.book.values.level_xp),before);var yuan_actual=gain_between(plain[Yuan.KEY],got[Yuan.KEY],"yuan",0,before)
	var rs={}
	for key in ["starter","hatched_1"]:
		var delta=gain_between(plain.pets[key],got.pets[key],"pet",int(ui.book.values.pet_level_xp),before)
		var extra=XpDose.extra(int(base_rewards.pet_xp_awarded.get(key,0)),int(rates.get(key,0)))
		rs[key]=[delta,extra]
		if not ck(delta==extra,"exact own pet award "+key+" "+str(rs[key])):return false
	if not ck(hero_actual==hero_expected and yuan_actual==yuan_expected and got.wins==before.wins+1 and got.gold==plain.gold and got.inventory==plain.inventory,"separate hero/Yuan XP only; ordinary gold and drops unchanged "+str([hero_actual,hero_expected,yuan_actual,yuan_expected])):return false
	var proof=snap.get(XpDose.RECEIPT,{})
	if not ck(proof.get("battle_id")==snap.battle_id and proof.get("pets",{}).size()==2 and proof.pets.hatched_1.uid==before.pets.hatched_1.birth6.uid and proof.pets.starter.uid==before.pets.starter.birth6.uid,"sim records both actual owned bodies, not an arbitrary pet"):return false
	var repeated=got.duplicate(true)
	if not ck(not ui.growth.claim_reward(repeated,snap,true).ok and repeated==got,"no duplicate award"):return false
	trace[label]={"hero":[hero_actual,hero_expected],"yuan":[yuan_actual,yuan_expected],"pets":rs,"gold":got.gold,"wins":got.wins}
	print("XP_DRAUGHT_REAL_WIN ",label," ",JSON.stringify(trace[label]))
	return click("返回地图")
func panel():
	if not click("幻兽与装备") or not click("装备与战利品"):return null
	var ep=equip_page_widget()
	if ep==null:return null
	var idx=ep.owned.find("1100077")
	if idx>=0:
		ep.page=floori(idx/float(ep.PER_PAGE));ep._tap(idx%ep.PER_PAGE)
		if ep.wear.text!="使用" or not press(ep.wear):return null
	elif not press(ep.experience_status_button):return null
	return ep.experience_popup
func run():
	root.size=Vector2i(1000,600);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-experience-draught-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT),"fresh isolated formal account"):finish();return
	put(Yuan.OVERRIDE,{"unlock_level":13});put(Hatch.OVER,{"seconds":1})
	if not ck(await new_adventure() and ui.profile.gold==0 and ui.profile.wins==0 and not ui.profile.has(XpDose.KEY),"genuine new formal account without gifts or active experience effect"):finish();return
	for i in range(1,10):
		var won=false
		for attempt in 3:
			if not click("进入斗法"):break
			won=await auto_win()
			if not click("返回地图"):break
			if won:break
		if not ck(won and ui.profile.gold==72*i and ui.profile.wins==i,"real ordinary victory "+str(i)):finish();return
	var pg=alchemy_page()
	if not ck(pg!=null and pg.model.recipes.size()==81 and pg.model.verified_herbs.size()==202,"actual 81 recipes and 202 herbs"):finish();return
	var bill=0
	for id in ["11601","11602","11603","11604","11601","11601","11601","11601","11602"]:
		bill+=pg.model.fee(id)
		if not await one_recipe(pg,id,false):finish();return
	if not ck(pg.model.remaining(ui.profile)==0 and ui.profile.inventory.get("1100077",0)==3 and ui.profile.inventory.get("1100078",0)==1 and ui.profile.inventory.get("1100080",0)==1 and ui.profile.gold==648-bill,"actual all four ranks and additional pills; no gifted medicine"):finish();return
	trace.fees=bill;trace.earned=ui.profile.gold
	if not ck(click("返回背包") and click("元婴") and click("凝结元婴"),"formed Yuan through actual explicit isolated lower gate"):finish();return
	var yp=null
	for n in ui.body.get_children():
		if "confirm" in n and "awaken" in n:yp=n;break
	if not ck(yp!=null and yp.confirm.visible,"actual formation confirmation"):finish();return
	yp.confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(Yuan.status(ui.profile).exists and click("返回人物") and click("返回探索") and click("捕兽与出征") and click("孵化所"),"earned Yuan and actual hatch UI"):finish();return
	var cp=page();var hp=cp.hatch_panel
	if not ck(await wait_until(func():return not hp.service.panel_loading and hp.service.quote().ok),"source hatch verified"):finish();return
	for i in hp.species_picker.item_count:
		if hp.species_picker.get_item_metadata(i).type_id=="100110":hp.species_picker.select(i);hp.species_picker.item_selected.emit(i);break
	if not ck(hp.service.quote().price==40 and hp.service.quote().seconds==1 and press(hp.buy_btn) and press(hp.confirm_btn) and await wait_until(func():return hp.service.remaining()==0,6000),"actual paid source sea lion and isolated short hatch"):finish();return
	hp.refresh()
	if not ck(press(hp.claim_btn) and cp.picked_pet=="hatched_1" and press(cp.btn_deploy) and ui.profile.pets.hatched_1.deployed and click("返回探索"),"real second independent individual deployed"):finish();return
	var w=panel()
	if not ck(w!=null and w.visible and w.target_picker.item_count==4,"actual bag use offers only four bodies"):finish();return
	if not consume(w,"hero","1100077") or not consume(w,"hero","1100077",true) or not consume(w,"yuan","1100078") or not consume(w,"pet/hatched_1","1100080") or not consume(w,"pet/hatched_1","1100077",true):finish();return
	w.close();await process_frame
	if not ck(click("返回探索") and await verify_win("guide",{"hero":5,"yuan":10,"hatched_1":20}),"first real guide-value settlement"):finish();return
	var exact=ui.profile.duplicate(true)
	put(XpDose.LOCAL,{"mode":"client_table","duration_seconds":25})
	if not ck(await reload_host() and Compare.same_data(exact,ui.profile),"actual cold restart keeps all paid rates and times"):finish();return
	w=panel()
	if not ck(w!=null and model_old(w),"old paid rates visible while future table mode changed"):finish();return
	if not consume(w,"pet/starter","1100077"):finish();return
	var due=int(trace["pet/starter"].until)
	w.close();await process_frame
	if not ck(click("返回探索") and await verify_win("client_table",{"hero":5,"yuan":10,"hatched_1":20,"starter":100}),"new table mode actual independent pet award"):finish();return
	if not ck(await wait_until(func():return Time.get_unix_time_from_system()>due,35000),"actual second paid potion naturally timed out"):finish();return
	if not ck(await verify_win("expired",{"hero":5,"yuan":10,"hatched_1":20}),"expired pet stops receiving its own XP bonus"):finish();return
	if not ck(ui.profile[XpDose.KEY].targets.size()==3 and ui.profile.inventory.get("1100077",0)==1 and ui.profile.gold==864-bill-40 and ui.profile.wins==12,"actual final wallet, no duplicate consumption and three old timed effects retained"):finish();return
	trace.final={"wins":ui.profile.wins,"gold":ui.profile.gold,"active":ui.profile[XpDose.KEY].targets.size()};finish()
func model_old(w)->bool:
	return w.model.cfg.mode=="client_table" and int(w.model.active_record(ui.profile,"hero",w.model.now()).get("pct",0))==5 and int(w.model.active_record(ui.profile,"yuan",w.model.now()).get("pct",0))==10 and int(w.model.active_record(ui.profile,"pet/hatched_1",w.model.now()).get("pct",0))==20
