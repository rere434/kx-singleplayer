extends "res://tests/shura_curse_poison_ranks_host.gd"
const Curse=preload("res://game/shura_ghost_curse.gd")
var receipts={}
func finish():
	if is_instance_valid(ui):ui.free()
	print("SHURA_GHOST_CURSE_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func real_curse(tier:int)->bool:
	if not ck(click("进入斗法") and await yuan_turn(),"ordinary actual native encounter and owner turn"):return false
	var s=ui.sim;ui.auto_t.stop();var u=s.units.hero1;var row=s._skill(Curse.ID);var legal=s.targets(Curse.ID);var i=tier-1;var target=legal.back()
	var hp=s.units[target].hp;var mp=u.mp
	if not ck(row.rank==tier and row.cost==Curse.MP[i] and row.targets==Curse.TARGETS[i] and not s.act(Curse.ID,"hero2").ok and u.mp==mp and s.units.values().all(func(x):return Curse.actual_ghost(x).is_empty()),"actual source rank and no verified naturally owned ghost present / wrong side refuses"):return false
	var before=s.snapshot().duplicate(true);var r=await actual_cmd(Curse.ID,target);ui.auto_t.stop();var cast=r.events.filter(func(x):return x.kind=="cast" and x.skill==Curse.ID);var got=r.events.filter(func(x):return x.kind=="debuff" and x.skill==Curse.ID)
	if not ck(r.ok and cast.size()==1 and cast[0].rank==tier and cast[0].ghost_curse_targets.size()==mini(row.targets,legal.size()) and got.size()==cast[0].target_count and got.all(func(x):return x.rank==tier and x.stat=="ghost_incoming_damage" and x.amount==Curse.GUIDE_TURNS[i] and x.percent==Curse.BONUS[i] and x.target_body==s.units[x.target].source_appearance and x.source_status_group=="magic512_2") and mp-u.mp==Curse.MP[i] and s.units[target].hp==hp,"actual scoped curse and debit, no direct damage"):return false
	receipts[str(tier)]={"snapshot":before,"events":r.events.duplicate(true)}
	var f=FileAccess.open("user://m65-action-receipts.json",FileAccess.WRITE);f.store_string(JSON.stringify(receipts));f.close()
	print("M65_ACTION ",tier," ",ProjectSettings.globalize_path("user://m65-action-receipts.json")," ",FileAccess.get_sha256("user://m65-action-receipts.json"))
	# Genuine local starter type is unreviewed. It must not gain a ghost
	# curse bonus, even when the enemy is still cursed.
	if not ck(await actual_enemy_turn("pet1"),"actual owned starter's turn"):return false
	var pet=s.units.pet1;var base=mirror_damage(s,pet,s.units[target]);var prior=s.units[target].hp
	r=await actual_cmd("attack",target);ui.auto_t.stop()
	var hits=r.events.filter(func(x):return x.kind=="damage" and x.actor=="pet1" and x.target==target)
	if not ck(r.ok and hits.size()==1 and not hits[0].has("ghost_curse_rank") and hits[0].amount==prior-s.units[target].hp,"no unreviewed pet false ghost bonus in actual user's original-source test"):return false
	result_log[str(tier)]={"rank":tier,"mp":row.cost,"target_count":got.size(),"duration":row.turns,"pct":row.percent,"unreviewed_type":pet.source_type,"native_body":pet.source_appearance,"base_before_pipeline":base,"actual_no_claimed_bonus":hits[0].amount,"positive_verified_ghost":"blocked_no_owned_reviewed_ghost"}
	return ck(await real_finish() and click("返回地图"),"actual ordinary win/claim after curse")
func run():
	root.size=Vector2i(1280,800);sid_=3;var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-m65-ghost-curse-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual earned same-school test"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":1})
	if not ck(await start_host(),"genuine source cold"):finish();return
	var p=disk().profile;result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==3 and p.wins>=22 and p.level>=180 and p.martial_lessons.known.has("300067") and not p.martial_lessons.known.has(Curse.ID) and click("本门修习"),"actual prior prerequisite and victories"):finish();return
	var pg=panel_()
	if not ck(pg.tabs.has(Curse.ID) and pg.tabs[Curse.ID].icon!=null and enroll(pg,Curse.ID,1),"new actual original icon and paid I"):finish();return
	grade_save("m65-paid-I")
	if not ck(click("返回探索"),"return actual world after training"):finish();return
	if not await real_curse(1):finish();return
	if not ck(click("本门修习"),"actual course return"):finish();return
	pg=panel_();var fee=disk().profile.gold
	for n in range(2,13):
		if not ck(enroll(pg,Curse.ID,n),"real paid source grade "+str(n)):finish();return
	if not ck(pg.btn.disabled and click("返回探索") and await reload_host() and disk().profile.martial_lessons.known[Curse.ID]==12,"actual cold XII after payment"):finish();return
	result_log.spent=fee-disk().profile.gold;grade_save("m65-paid-XII")
	if not await real_curse(12):finish();return
	result_log.final={"wins":ui.profile.wins,"level":ui.profile.level,"silver":ui.profile.gold};finish()
