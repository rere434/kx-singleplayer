extends "res://tests/fusion_grass_host.gd"
## Real owner → buy two further original sea lions → pay for training → register two reserves.
## The individually-held reference save is only cloned. No registration, money, levels or success is injected.
const Relief=preload("res://game/pet_relief.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Pol=preload("res://game/fusion_policy.gd")
func done():
	if evidence.is_empty() and failures.is_empty():failures.append("did not finish the required cold end-to-end steps")
	if is_instance_valid(ui):ui.free();ui=null
	print("FUSION_RESERVE_GUARD_HOST ",JSON.stringify({"passed":passed,"errors":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func ck(ok:bool,detail:String)->bool:
	var g=super.ck(ok,detail);if g:print("RESERVE_STEP ",detail)
	return g
func panel_for():
	var pg=feed_page();return null if pg==null else pg.hatch_panel
func buy_lion()->String:
	if not click("捕兽与出征") or not click("孵化所"):return ""
	var w=panel_for();if w==null:return ""
	var limit=Time.get_ticks_msec()+55000;var found=false
	while Time.get_ticks_msec()<limit and not found:
		await process_frame
		if w.service.panel_loading:continue
		for i in w.species_picker.item_count:
			var x=w.species_picker.get_item_metadata(i)
			if x is Dictionary and x.get("type_id")=="100110" and not w.species_picker.is_item_disabled(i):
				w.species_picker.select(i);w.species_picker.item_selected.emit(i);found=true;break
	if not found:return ""
	limit=Time.get_ticks_msec()+45000
	while w.buy_btn.disabled and Time.get_ticks_msec()<limit:await process_frame
	var silver=ui.profile.gold
	if not btn(w.buy_btn) or not btn(w.confirm_btn):return ""
	var j=ui.profile.egg_hatch.job.duplicate(true)
	if not ck(j.get("pet",{}).get("type_id")=="100110" and j.get("paid")==40 and disk().profile.gold==silver-40,"actually bought another original sea lion from earned silver"):return ""
	limit=Time.get_ticks_msec()+10000
	while w.service.remaining()>0 and Time.get_ticks_msec()<limit:await process_frame
	w.refresh()
	if not btn(w.claim_btn):return ""
	var pet=ui.profile.pets.get(j.id,{})
	if not ck(pet.get("birth6",{}).get("uid")==j.pet.birth6.uid and pet.avatar=="monster_400" and not pet.deployed,"paid exact new sea-lion UID returned to own roster") or not click("返回探索"):return ""
	return j.id
# Compare both birth records from their respective on-disk JSON: transient generated
# integer Variants differ from persisted JSON numbers, without changing the creature.
func grow_paid(key:String,min_level:int)->bool:
	var pg=feed_page();if pg==null:return ck(false,"real feed page")
	pg._select_individual(key)
	if pg.picked_pet!=key or not btn(pg.feed_button):return ck(false,"select real individual "+key)
	var w=pg.feed_popup;var pre=disk().profile;var old=pre.pets[key];var n=0
	while int(ui.profile.pets[key].level)<min_level and n<5:
		if not btn(w.ball_tab) or not btn(w.ball_purchase) or not btn(w.confirm) or not btn(w.ball_feed) or not btn(w.confirm):return ck(false,"real ball purchase and feed "+key)
		n+=1;await process_frame
	w.close();await process_frame
	var post=disk().profile;var v=post.pets[key]
	return ck(n>0 and v.birth6==old.birth6 and v.level>=min_level and v.deployed==false and post.gold==pre.gold-18*n and int(v.pet_feed_daily.total)==int(old.get("pet_feed_daily",{}).get("total",0))+n,"same birth record cold after true paid feeding "+key+" level="+str(v.level))
func row(a,key:String):
	for b in a.find_children("*","Button",true,false):
		if b.get_meta("pet_id","")==key and b.text.begins_with("选择 "):return b
	return null
func list_pet(key:String):
	if not click("捕兽与出征") or not click("出征"):return null
	var pg=feed_page();if pg==null:return null
	pg._select_individual(key)
	return pg if pg.picked_pet==key else null
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME");var seed="";var checkpoint="";var formed=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
		if a.begins_with("--resume-training-slot="):checkpoint=a.trim_prefix("--resume-training-slot=")
		if a.begins_with("--resume-registered-slot="):checkpoint=a.trim_prefix("--resume-registered-slot=");formed=true
	if not ck(home.get_file().begins_with("kx-fusion-reserve-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"isolated real source"):done();return
	var original=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var sha=FileAccess.get_sha256(seed)
	var main="";for k in original.pets:
		if original.pets[k].type_id=="100110" and original.pets[k].get("origin")=="local_egg_hatch" and not original.pets[k].deployed:main=k
	if not ck(main!="" and original.wins>=10 and original.gold>=134 and original.pets.size()<=22,"real ten wins, reserve already legitimately purchased and three training/egg payments affordable"):done();return
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	write_opt(Hatch.OVER,{"seconds":1})
	var one="";var two="";var begin=seed
	if checkpoint!="":
		if not ck(FileAccess.file_exists(checkpoint),"previous actual feeding checkpoint exists"):done();return
		var cp=JSON.parse_string(FileAccess.get_file_as_string(checkpoint)).profile;var extra=[]
		for k in cp.pets:
			if not original.pets.has(k) and cp.pets[k].type_id=="100110" and cp.pets[k].birth6.acquired.egg_item_id=="10100110" and not cp.pets[k].deployed:extra.append(k)
		extra.sort()
		if not ck(extra.size()==2 and cp.wins==original.wins and cp.pets[main].birth6.uid==original.pets[main].birth6.uid,"valid same-adventure paid checkpoint"):done();return
		if formed:
			if not ck(cp.gold==original.gold-80-54 and cp.pets[extra[0]].get(Relief.KEY)==1 and cp.pets[extra[1]].get(Relief.FIRST)==9 and cp.pets[extra[0]].level==51 and cp.pets[extra[1]].level==51,"previous real three feeds + deputy/first echelon committed before this process"):done();return
		elif not ck(cp.gold==original.gold-80-36 and cp.pets[main].level==51 and cp.pets[extra[0]].level==51 and cp.pets[extra[1]].level==1,"genuine two paid eggs and two feeds; no new minting"):done();return
		begin=checkpoint;one=extra[0];two=extra[1]
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(begin));f.close()
	if not ck(await start_seed(),"real full game cold start"):done();return
	if checkpoint=="":
		one=await buy_lion();two=await buy_lion()
	if not ck(one!="" and two!="" and one!=two and ui.profile.pets[one].birth6.uid!=ui.profile.pets[two].birth6.uid,"two paid distinct same-species reserve individuals"):done();return
	if not formed and not click("捕兽与出征"):done();return
	for k in [main,one,two]:
		var floor_=30 if k==main else 20
		if int(ui.profile.pets[k].level)<floor_ and not await grow_paid(k,floor_):done();return
	if not formed and not click("返回探索"):done();return
	var before=ui.profile.duplicate(true);var one_uid=before.pets[one].birth6.uid;var two_uid=before.pets[two].birth6.uid;var main_uid=before.pets[main].birth6.uid
	var pg;var a;var disk_hash=FileAccess.get_sha256(SLOT)
	if not formed:
		pg=list_pet(one)
		if not ck(pg!=null and btn(pg.deputy_button) and disk().profile.pets[one].get(Relief.KEY)==1 and click("返回探索"),"actual deployment panel registered first deputy; not actively fielded"):done();return
		a=select_pair(main,two)
		if not ck(a!=null and row(a,one).disabled and row(a,one).tooltip_text.contains("副将") and not row(a,two).disabled and click("幻化") and a.armed,"deputy disabled; independent same-kind donor can arm real confirmation"):done();return
		# Emulate another valid command reaching the normal authoritative writer between
		# the two confirmation clicks. Real registration service + writer, no direct state mutation.
		var res=Relief.register_first(ui.profile,two,func(c):return ui._commit_mode_candidate(c,"pets",str(ui.source)),9)
		if not ck(res.ok and disk().profile.pets[two].get(Relief.FIRST)==9,"normal legitimate first-echelon register reached storage before stale confirm"):done();return
		disk_hash=FileAccess.get_sha256(SLOT)
		if not ck(click("确认消耗副宠并幻化") and FileAccess.get_sha256(SLOT)==disk_hash and ui.profile.pets[two].birth6.uid==two_uid,"previously armed confirmation rechecks first-echelon occupancy, no write"):done();return
		if not ck(click("返回探索") and preload("res://app/persistence.gd").unpack_slot(disk()).ok,"new disk read retained both actual formation slots"):done();return
	a=altar_main(main)
	if not ck(a!=null and row(a,one).disabled and row(a,two).disabled and row(a,two).tooltip_text.contains("第一梯队") and not choose_donor(a,one) and not choose_donor(a,two),"both real reserve kinds still visible but non-consumable after storage check"):done();return
	for k in [one,two]:
		var q=ui.growth.fusion_preview(ui.profile,main,k)
		var t=ui.profile.duplicate(true);t.fusion_mode="quick";var quick=ui.growth.fusion_policy.qualify(t,main,k)
		if not ck(q.code=="reserve" and quick.code=="reserve" and FileAccess.get_sha256(SLOT)==disk_hash,"guide and quick both block reserve; quick is isolated read-only mode probe"):done();return
	if not ck(click("返回探索"),"return to main map"):done();return
	pg=list_pet(one)
	if not ck(pg!=null and btn(pg.deputy_button) and not disk().profile.pets[one].has(Relief.KEY) and disk().profile.pets[two].get(Relief.FIRST)==9 and click("返回探索"),"owner explicitly withdrew only one deputy, preserving same-species ninth-grid reserve"):done();return
	a=select_pair(main,one)
	if not ck(a!=null and not row(a,one).disabled and row(a,two).disabled and click("幻化") and a.armed,"true same UID now eligible while other same-kind still protected"):done();return
	var sig=a.armed_individuals.duplicate(true)
	var probe=ui.profile.duplicate(true);probe.pets[one]=probe.pets[two].duplicate(true)
	if not ck(sig.get(one)==one_uid and sig.get(main)==main_uid and sig!=Pol.confirmation_ids(probe,main,[one]),"stale same key/different UID detectable without touching a save"):done();return
	if not ck(click("确认消耗副宠并幻化"),"real explicit second confirmation for withdrawn exact UID"):done();return
	var after=disk().profile
	if not ck(after.pets[main].birth6.uid==main_uid and not after.pets.has(one) and after.pets[two].birth6.uid==two_uid and after.pets[two].get(Relief.FIRST)==9 and after.gold==before.gold and after.wins==before.wins and after.pets.size()==before.pets.size()-1,"only explicitly withdrawn real individual consumed; wallet/formation/main preserved") or not ck(preload("res://app/persistence.gd").unpack_slot(disk()).ok and disk().profile.pets[two].get(Relief.FIRST)==9 and not disk().profile.pets.has(one) and FileAccess.get_sha256(seed)==sha,"fresh disk decoder and original input unchanged"):done();return
	evidence={"main_uid":main_uid,"withdrawn_deputy_uid":one_uid,"protected_first_echelon_uid":two_uid,"seat":9,"roster_before_fusion":before.pets.size(),"roster_after_fusion":after.pets.size(),"silver_start":original.gold,"silver_after_buys_feeds_and_fusion":after.gold,"scope":"genuine earned wallet (1s purchased-egg QA timer and established accelerated XP); no direct creature/level/seat edits; quick and identity drift are read-only case probes"}
	done()
