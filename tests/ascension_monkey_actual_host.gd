extends "res://tests/immortal_arrays_actual_host.gd"
## Read an existing genuinely earned heaven archive, then use actual
## production controls only to claim/pay. Every new pet win is played and
## actually settled (no edited rank, XP, HP, RNG, title or fabricated receipt).
const Monkey=preload("res://game/ascension_monkey_reward.gd")
const Art=preload("res://game/pet_arts.gd")
const MR=preload("res://game/pet_art_ranks.gd")
const J=preload("res://game/pet_journal.gd")
const MPres=preload("res://fx/monkey_ranked_presentation.gd")
var monkey_key=""
var monkey_uid=""
var receipts=[]
var history=[]
func finish():
	if is_instance_valid(ui):ui.free()
	print("ASCENSION_MONKEY_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"history":history,"proof":result_log,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func save_monkey_receipts():
	var f=FileAccess.open("user://monkey-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipts,"",true));f.close()
func roster():
	if not click("捕兽与出征"):return null
	var pg=ui.body.find_children("*","Control",true,false).filter(func(v):return v.has_signal("taming_requested"))
	if pg.is_empty():return null
	var cap=pg[0];cap.select_tab(2)
	for i in cap.pet_picker.item_count:
		if str(cap.pet_picker.get_item_metadata(i))==monkey_key:
			cap.pet_picker.select(i);cap.pet_picker.item_selected.emit(i);return cap
	return null
func save_mark(name_:String):
	var f=FileAccess.open("user://"+name_+".json",FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close()
	print("MONKEY_CHECKPOINT ",name_," ",FileAccess.get_sha256("user://"+name_+".json"))
func wait_monkey()->bool:
	var until=Time.get_ticks_msec()+90000
	while ui.sim.result=="" and Time.get_ticks_msec()<until:
		ui.auto_t.stop();ui.automated=false
		if ui.battle_presentation_blocked():await process_frame;continue
		var s=ui.sim
		if s.actor=="pet2" and s.units.pet2.source_pet_id==monkey_key:return true
		var z=s.auto_step() if s.units[s.actor].side=="enemy" else s.act("defend",s.actor)
		if not z.ok:return false
		ui.handle_turn(z);ui.auto_t.stop();ui.automated=false;await process_frame
	return false
func actual_grade(n:int)->bool:
	var prior=disk().profile;var count=int(prior[J.KEY].individuals[monkey_uid].wins)
	if not ck(click("进入斗法") and ui.sim.battle_id!="" and await wait_monkey(),"real ordinary encounter and actual pet's natural turn "+str(n)):return false
	var s=ui.sim;var body=s.units.pet2;var row=s._skill(Monkey.ART);var ref=MR.MONKEY_EXPECTED[n-1]
	var actions=s.actions()
	if not ck(body.source_pet_id==monkey_key and body.assist_uid==monkey_uid and body.source_appearance=="monster_443" and ui.stage.loaded.pet2 and ui.stage.actors.pet2.has_source_action(975) and body.mp>=ref[0] and row.get("rank")==n and actions.any(func(v):return v.id==Monkey.ART and v.enabled),"true paid grade/self body/actual original 975 and sufficient MP "+str(n)):return false
	var legal=s.targets(Monkey.ART)
	if not ck(not legal.is_empty() and click("法术") and click("力斩千钧　·　%d 法力"%ref[0]),"actual magic choice with rank-specific MP "+str(n)):return false
	var target=legal[0];var v=s.units[target];var pre=s.snapshot();var hp=int(v.hp);var mana=int(body.mp);var old_clip=int(ui.stage.clips.pet2)
	var z=await actual_cmd(Monkey.ART,target);ui.auto_t.stop();ui.automated=false
	if not ck(z.get("ok",false),"actual legal chosen target "+str(n)):return false
	receipts.append({"snapshot":pre,"events":z.events.duplicate(true),"after":s.snapshot()});save_monkey_receipts()
	var c=z.events.filter(func(v):return v.kind=="cast" and v.skill==Monkey.ART);var hit=z.events.filter(func(v):return v.kind=="damage" and v.skill==Monkey.ART)
	var status=z.events.filter(func(v):return v.kind in ["stun","resist"] and v.skill==Monkey.ART)
	if not ck(c.size()==1 and c[0].rank==n and c[0].source_pet_uid==monkey_uid and c[0].mp_before==mana and c[0].mp_after==mana-ref[0] and int(body.mp)==mana-ref[0] and c[0].target_body==v.source_appearance and c[0].damage_pct==ref[1] and c[0].chance_pct==ref[3 if v.get("original_monster_target",false) else 2] and hit.size()==1 and hit[0].amount>0 and int(v.hp)==hp-int(hit[0].amount),"actual one native hit/real MP and exact original monster/player chance "+str(n)):return false
	if not ck(MPres.verified(pre,ui.stage.actor_sources,z.events,z.events.find(c[0]),ui.stage.sk_fx.describe(Monkey.ART,n)) and not ui.stage.toast.contains("未核，不播放") and ui.stage.clips.pet2==old_clip+1,"same actual stage body and single original 975 action "+str(n)):return false
	var st=status[0].kind if not status.is_empty() else ""
	history.append({"rank":n,"personal_wins_before":count,"mp":ref[0],"damage_pct":ref[1],"chance_pct":c[0].chance_pct,"actual_damage":hit[0].amount,"actual_state":st,"body":v.source_appearance,"source_motion":"443/975","target_motion":ui.stage.actors[target].has_source_action(320)})
	if not await finish_normal():return ck(false,"actual ordinary victory and atomic settlement after real pet action")
	var p=disk().profile
	if not ck(p.wins==prior.wins+1 and p[J.KEY].individuals[monkey_uid].wins==count+1 and p[J.KEY].individuals[monkey_uid].entered and p.pets[monkey_key].birth6.uid==monkey_uid and p.pets[monkey_key].total_stars==0,"each true ordinary victory records same pet once, no fake star/XP "+str(n)):return false
	return ck(click("返回地图"),"return actual map after paid grade "+str(n))
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-monkey-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated genuine earlier rank21 archive"):finish();return
	var expected="";var source_file=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prior-sha="):expected=a.trim_prefix("--prior-sha=")
		if a.begins_with("--prior-file="):source_file=a.trim_prefix("--prior-file=")
	if not ck(expected.length()==64 and FileAccess.get_sha256(SLOT)==expected and FileAccess.get_sha256(source_file)==expected,"actual initial archive byte-for-byte untouched source"):finish();return
	result_log.initial_sha=expected
	if not ck(await start_host() and Authority.effective_status(disk().profile,ui.source).rank==21,"cold real latest source heaven21 rights"):finish();return
	if not ck(await enter_higher(),"real advanced-earth reward page from same heaven21"):finish();return
	var initial=disk().profile;var original=FileAccess.get_sha256(SLOT);var g=view_().find_child("AscensionMonkeyReward",true,false)
	if not ck(g!=null and g.disabled and not initial.has(Monkey.KEY),"strict default disabled before intentional configuration"):finish();return
	# Explicit private test developer-parameter choice; exactly normal
	# user-visible local opt-in, not a mutation to the original save.
	put(Monkey.OVER,{"enabled":true})
	ui.advanced_immortal_page();await process_frame;await process_frame
	g=view_().find_child("AscensionMonkeyReward",true,false)
	if not ck(g!=null and not g.disabled and click("我要领取孙悟空（本机0星）") and view_().confirm.visible,"actual opt-in reward button and independent confirmation: "+str(g.tooltip_text if g!=null else "missing")):finish();return
	view_().confirm.get_cancel_button().pressed.emit();await process_frame
	if not ck(FileAccess.get_sha256(SLOT)==original and click("我要领取孙悟空（本机0星）"),"cancel claim no save; confirmed again"):finish();return
	var page0=view_();page0.confirm.hide();page0.confirm.confirmed.emit();await process_frame;await process_frame
	var p=disk().profile
	if not ck(p.has(Monkey.KEY) and p.pets.size()==initial.pets.size()+1 and p.gold==initial.gold and p.wins==initial.wins and p.local_immortal_progress_v1==initial.local_immortal_progress_v1 and p.local_immortal_attributes_v1==initial.local_immortal_attributes_v1 and not click("我要领取孙悟空（本机0星）"),"actual once-only persisted ordinary new pet, no currency, progress or old points"):finish();return
	monkey_key=p[Monkey.KEY].key;monkey_uid=p[Monkey.KEY].uid;var own=p.pets[monkey_key]
	if not ck(own.total_stars==0 and own.birth6.uid==monkey_uid and not own.has(Art.KEY) and not own.deployed and p[J.KEY].individuals[monkey_uid].wins==0,"actual independent newborn UID, zero stars and unlearned reserve"):finish();return
	save_mark("monkey-claimed")
	if not ck(await return_world(),"actual game world after claim"):finish();return
	var pg=roster()
	if not ck(pg!=null and click("让它出征") and disk().profile.pets[monkey_key].deployed and disk().profile.pets[monkey_key].field_slot=="pet2","actual successful deployment to remaining slot; original starter retained"):finish();return
	# One prior-owner win can permit I lesson but earns the pet no personal rank.
	var old=disk().profile
	if not ck(click("研习本宠神技") and pg.art_confirm.visible and pg.art_quote.skill==Monkey.ART,"actual original I fee confirmation"):finish();return
	var fee=pg.art_quote.fee;pg.art_confirm.get_ok_button().pressed.emit();await process_frame
	if not ck(disk().profile.gold==old.gold-fee and disk().profile.pets[monkey_key][Art.KEY].skill_id==Monkey.ART and not disk().profile.pets[monkey_key].has(MR.KEY),"first actual payment only to owned pet's I"):finish();return
	if not ck(click("返回探索"),"back for 9 played original grades"):finish();return
	for n in range(1,10):
		if n>1:
			pg=roster()
			if not ck(pg!=null and click("进修力斩千钧") and pg.art_confirm.visible and pg.art_quote.rank==n,"actual grade "+str(n)+" quote after prior personal win"):finish();return
			var before=disk().profile;var q=pg.art_quote.duplicate(true)
			pg.art_confirm.get_ok_button().pressed.emit();await process_frame
			p=disk().profile
			if not ck(p.pets[monkey_key][MR.KEY].rank==n and p.pets[monkey_key][MR.KEY].uid==monkey_uid and p.gold==before.gold-q.fee and p[J.KEY].individuals[monkey_uid].wins>=n-1,"actual next rank paid with exact real win ledger "+str(n)):finish();return
			save_mark("monkey-paid-"+str(n))
			if not ck(click("返回探索"),"return after next grade"):finish();return
			if n==9 and not ck(await reload_host(),"cold reload exact paid ninth rank and source"):finish();return
		if not await actual_grade(n):finish();return
	save_mark("monkey-final")
	p=disk().profile
	ck(p.wins==initial.wins+9 and p[J.KEY].individuals[monkey_uid].wins==9 and p.pets[monkey_key][MR.KEY].rank==9 and Authority.effective_status(p,ui.source).rank==21 and p.local_immortal_progress_v1==initial.local_immortal_progress_v1 and p.local_immortal_attributes_v1==initial.local_immortal_attributes_v1,"nine settled real wins, ninth rank, unchanged actual Heaven/Earth qualifications")
	var final_sha=FileAccess.get_sha256(SLOT)
	put(Monkey.OVER,{"enabled":false})
	if not ck(await reload_host() and FileAccess.get_sha256(SLOT)==final_sha and ui.book.pet_arts.pet_row(ui.profile.pets[monkey_key]).rank==9,"turning off new grants preserves actual own paid IX cold archive"):finish();return
	ck(FileAccess.get_sha256(source_file)==expected,"prior actual rank21 archive unchanged")
	result_log.final={"uid":monkey_uid,"receipt_sha":FileAccess.get_sha256("user://monkey-action-receipts.json"),"profile_sha":final_sha,"personal_wins":9}
	finish()
