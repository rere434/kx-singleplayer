extends "res://tests/main_hand_quality_guard.gd"
const XP=preload("res://game/xp_gem_reward.gd")
func run():
	var h=OS.get_environment("HOME").simplify_path();var external=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	if not h.get_file().begins_with("kx-xp-gem-guard-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/") or not external.is_absolute_path():quit(2);return
	var book=Book.new();book.setup();book.load_accessories(external);book.load_quality(external);book.load_sockets(external);book.load_durability(external);book.armor.load_local(external)
	var s=Socket.new()
	if not s.setup(external,book.socket_source):printerr(s.facts.error);quit(3);return
	var low="8001010";var mid="8001011";var high="8001012"
	ck(s.facts.gem_catalog[low].value==5 and s.facts.gem_catalog[mid].value==8 and s.facts.gem_catalog[high].value==10,"native original 5/8/10 descriptions")
	ck(s.facts.materials.size()==26 and s.facts.fusion_recipe(low).quantity==10 and s.facts.fusion_recipe(mid).quantity==30 and s.facts.gem_catalog["8001001"].live,"21 active, original XP fusion, power sourced without damage conversion")
	for id in ["121000","110010","133000","161000","181000","431000","431001"]:
		ck(s.facts.compatible(id,low) and s.facts.compatible(id,mid) and s.facts.compatible(id,high),"source all originally permitted gear "+id)
	ck(XP.compute(45,5,160,"floor").bonus==2 and XP.compute(45,8,160,"floor").bonus==3 and XP.compute(45,10,160,"floor").bonus==4,"whole percent calculation once, native single values")
	ck(XP.compute(45,23,160,"floor").bonus==10 and XP.compute(45,23,20,"floor").bonus==9 and XP.compute(45,8,160,"ceil").bonus==4 and XP.compute(45,10,160,"nearest").bonus==5 and XP.compute(45,200,160,"floor").bonus==72 and not XP.compute(45,201,160,"floor").ok,"configurable integer rounding/cap and physical maximum")
	var role=Role.new();role.load_local(external);var g=Growth.new().setup(book);var p=role.candidate(g,3,1,"经验", "adventure").profile
	p.level=30;p.gold=10000;p.wins=10;var w=func(_p):return {"ok":true}
	var svc=School.new();var hand="431000";var robe="133000";var wrist="121000"
	ck(svc.load_catalog(external,p,book.quality_source.weapon_grade) and svc.select_item(hand) and act(svc,p,"buy",w) and act(svc,p,"wear",w),"actual own original main-hand purchase/wear")
	# Fixtures use original armor/accessory items; host continuation performs genuine purchases/replacement.
	p.inventory[robe]=1;p.inventory[wrist]=1;p.equipment_slots={"wrist":wrist}
	ck(book.armor.change(p,robe,false,w).ok and transact(s,p,"buy_blood3","",w) and transact(s,p,"open_blood3","",w) and transact(s,p,"open_weapon",hand,w) and transact(s,p,"buy_gem","",w,low) and transact(s,p,"inlay",hand,w,low),"actual main-hand XP5 via native opening")
	ck(transact(s,p,"buy_drill","",w) and transact(s,p,"open",robe,w) and transact(s,p,"buy_gem","",w,mid) and transact(s,p,"inlay",robe,w,mid),"actual robe XP8 via native opening")
	ck(transact(s,p,"buy_drill","",w) and transact(s,p,"open",wrist,w) and transact(s,p,"buy_gem","",w,high) and transact(s,p,"inlay",wrist,w,high) and transact(s,p,"buy_gem","",w,high),"actual wrist XP10 plus one loose high has no effect")
	if not errors.is_empty():finish_xp();return
	var sim=model(book,p,svc);var proof=sim.units.hero1.get(XP.KEY,{})
	ck(proof.get("ok",false) and proof.get("raw_percent")==23 and proof.get("items",[]).size()==3 and not sim.units.hero2.has(XP.KEY),"actual three distinct physical equipped stones captured only owner")
	var masked=p.duplicate(true);masked.equipment_slots={}
	var without=model(book,masked,svc);ck(without.units.hero1[XP.KEY].raw_percent==13,"unworn wrist bonus not active; loose stone ignored")
	sim=model(book,p,svc);sim.result="win";var snap=sim.snapshot();var before=p.duplicate(true)
	var res=XP.reward(p,book,snap,45,true,false);ck(res.ok and res.bonus==10 and p==before,"pure checked actual hero share, no mutations")
	ck(XP.reward(p,book,snap,45,false,false).bonus==0 and XP.reward(p,book,snap,45,true,true).bonus==0,"quest/training and breeder diversion no bonus")
	var yuan=snap.duplicate(true);yuan.yuanying={"active":"yuan"};ck(XP.reward(p,book,yuan,80,true,false).bonus==0,"actual Yuan route marker excludes owner gem")
	yuan.yuanying.active="hero";ck(XP.reward(p,book,yuan,80,true,false).bonus==18,"actual hero routed given share80, not 100 base or Yuan share")
	ck(XP.reward(p,book,snap,0,true,false).bonus==0,"zero hero share never grows")
	var fake=snap.duplicate(true)
	for u in fake.units:
		if u.id=="hero1":u[XP.KEY].raw_percent=99
	ck(not XP.reward(p,book,fake,45,true,false).ok,"tampered percent snapshot fails")
	var stale=p.duplicate(true);stale[State.KEY].pieces[wrist].uid=stale[State.KEY].next;stale[State.KEY].next+=1
	ck(not XP.reward(stale,book,snap,45,true,false).ok,"changed physical UID after action cannot be claimed")
	ck(not XP.reward(masked,book,snap,45,true,false).ok,"changed wearing at settlement cannot silently lose/gain")
	var broken=p.duplicate(true);broken[State.KEY].pieces[hand].wear=State.wear_cap(s.facts.row(hand))
	var bs=model(book,broken,svc);bs.result="win";ck(bs.units.hero1[XP.KEY].raw_percent==18 and XP.reward(broken,book,bs.snapshot(),45,true,false).bonus==8,"zero durability excludes weapon XP while own other gems remain")
	# Compare actual old legacy branch normal transaction with explicit ordinary provenance.
	sim=model(book,p,svc);sim.result="win";snap=sim.snapshot()
	var ordinary=p.duplicate(true);var nonordinary=p.duplicate(true)
	var a=g.claim_reward(ordinary,snap,true);var baseline=g.claim_reward(nonordinary,snap,false)
	ck(a.ok and baseline.ok and a.xp==baseline.xp+10 and a.socket_xp_bonus==10 and baseline.socket_xp_bonus==0 and a.gold==baseline.gold and a.pet_xp_awarded==baseline.pet_xp_awarded and ordinary.pets==nonordinary.pets,"actual ordinary reward increases only owner's XP; pets/gold unchanged")
	before=ordinary.duplicate(true);ck(not g.claim_reward(ordinary,snap,true).ok and ordinary==before,"ordinary receipt prevents duplicate new XP")
	var refused=p.duplicate(true);before=refused.duplicate(true);ck(not g.claim_reward(refused,fake,true).ok and refused==before,"tampered experience snapshot rejects before any base reward mutation")
	# Same two holes are separate, no per-stone rounding. Use the original source opening rule.
	ck(transact(s,p,"buy_blood10","",w) and transact(s,p,"open_blood10","",w) and transact(s,p,"open_weapon2",hand,w) and transact(s,p,"buy_gem","",w,low) and transact(s,p,"inlay",hand,w,low,2),"two physically distinct original XP gems in same weapon")
	sim=model(book,p,svc);sim.result="win"
	ck(sim.units.hero1[XP.KEY].raw_percent==28 and XP.reward(p,book,sim.snapshot(),45,true,false).bonus==12,"sum independent two holes, one overall floor (45*28%=12)")
	var q=Quality.new().setup(book.quality_source);var marker=State.record(p,hand).duplicate(true)
	ck(stone(q,p,w) and mend(q,p,hand,w) and State.record(p,"431001")==marker and svc.facts_for("431001").get("quality_rank")==1,"original grade migration keeps both XP gems exactly")
	sim=model(book,p,svc);sim.result="win"
	ck(sim.units.hero1[XP.KEY].raw_percent==28 and XP.reward(p,book,sim.snapshot(),45,true,false).bonus==12,"actual graded new weapon source retains same XP effect")
	# Policy change is a stale combat snapshot; no extra from unverified config.
	put(Socket.LOCAL,'{"experience_cap":20,"experience_rounding":"ceil"}'.to_utf8_buffer())
	ck(not XP.reward(p,book,sim.snapshot(),45,true,false).ok,"changed XP policy after battle invalidates old snapshot")
	sim=model(book,p,svc);sim.result="win"
	ck(XP.reward(p,book,sim.snapshot(),45,true,false).bonus==9,"new actual configured cap uses owned source value")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Socket.LOCAL))
	finish_xp()
func finish_xp():
	print("XP_GEM_REWARD_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
