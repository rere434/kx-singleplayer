extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Demon=preload("res://game/school_immortal_demon.gd")
const GP=preload("res://game/god_power.gd")
const Sim=preload("res://game/battle_sim.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var passed=0;var errors=[]
func _initialize():run.call_deferred()
func ck(ok:bool,what:String)->bool:
	if ok:passed+=1
	else:errors.append(what);printerr("IMMORTAL_DEMON_FAIL ",what)
	return ok
func finish():
	print("IMMORTAL_DEMON_GUARD ",JSON.stringify({"passed":passed,"errors":errors,"scope":"actual original source and read-only old earned rank11; detached controlled status/mechanic only"}));quit(0 if errors.is_empty() else 1)
func put(v:Dictionary):
	var f=FileAccess.open(Demon.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func run():
	var src="";var fn="";var home=OS.get_environment("HOME")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):fn=a.trim_prefix("--profile=")
	if not ck(home.get_file().begins_with("kx-demon-guard-") and not FileAccess.file_exists(Demon.OVER),"isolated guard"):finish();return
	var bytes=FileAccess.get_file_as_bytes(fn);var p=JSON.parse_string(bytes.get_string_from_utf8()).profile
	var book=Book.new();book.setup()
	var auth=GP.authority(p,src);var earned=GP.ledger(p,auth)
	if not ck(book.load_school_training(src).ok and auth.get("rank",0)==11 and int(earned.get("gp",0))>=500,"real old school6 rank11 with at least 500 previously genuinely earned GP (not a fresh GP-zero ascension)"):finish();return
	var school=book.combat_school_advanced[6]
	if not ck(school.immortal_demon.limit.get(Demon.ID)==0 and school.immortal_demon.gap.get(Demon.ID,"").contains("strict") and school.rank_row(Demon.ID,1).is_empty(),"strict original conflict locks every rank"):print("DEMON_GAP ",school.immortal_demon.gap);finish();return
	for mode in ["actual_5670","current_explain","historical_guide"]:
		put({"source_mode":mode})
		ck(school.rank_row(Demon.ID,1).is_empty(),"old mode not silently reused")
		school.load_source(src)
		if not ck(school.immortal_demon.limit.get(Demon.ID)==12,"all 12 exact source rows in explicit "+mode):print("DEMON_GAP ",school.immortal_demon.gap);finish();return
		for n in range(1,13):
			var row=school.rank_row(Demon.ID,n)
			var stat=Demon.stats_for(n)
			if not ck(row.rank==n and row.level==Demon.LEVELS[n-1] and row.required_god_rank==(11 if mode=="historical_guide" else 18) and row.source_needgod==8 and row.prerequisite=="600007" and row.cost==200 and row.gp_cost==500 and row.source_contribution==(180 if n==1 else 0) and row.compound_stats==stat and row.turns==Demon.duration(mode,n) and row.status_group=="demon_continue2" and row.tick_group=="NULL" and row.route_proof.groups.size()==1 and row.route_proof.sounds.attack=="sound/skill-tmft.wav" and row.route_proof.actions.bHasIntone=="0" and row.route_proof.actions.uAtkAction=="401" and row.route_proof.actions.uHitAction=="320" and GP.binds(Demon.ID,row),"exact original level/fee/action/compound source "+mode+" "+str(n)):finish();return
			ck(Demon.eligible(p,src,row).is_empty() if mode!="historical_guide" or p.level<row.level else not Demon.eligible(p,src,row).is_empty(),"strict original gate and actual old owner level "+mode+" "+str(n))
		ck(school.rank_row(Demon.ID,89).is_empty() and school.rank_row(Demon.ID,13).is_empty(),"raw 89 excluded")
	var sk=school.rank_row(Demon.ID,1)
	var sim=Sim.new().setup(book);sim.start(p,731)
	# Detached controlled admission to exercise the new mechanic on old actual GP.
	# This is not the actual player's paid list or a promoted/saved character.
	sim._school_rows[Demon.ID]=sk.duplicate(true)
	if not ck(sim.enable_god_power(p,src),"actual old GP ledger in detached fixture"):finish();return
	var u=sim.units.hero1;sim.actor="hero1";sim.order.erase("hero1");sim.order.push_front("hero1");sim.pos=0;u.mp=2000;u.max_mp=2000
	var a=int(u.atk);var d=int(u.def);var speed=int(u.spd);var g=int(u.god_power)
	ck(sim.targets(Demon.ID)==["hero1"] and not sim.act(Demon.ID,"enemy1").ok and u.god_power==g and u.mp==2000,"self only, invalid targets consume nothing")
	var z=sim.act(Demon.ID,"hero1")
	var cs=z.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==Demon.ID);var bs=z.get("events",[]).filter(func(e):return e.kind=="buff" and e.skill==Demon.ID)
	if not ck(z.ok and cs.size()==1 and bs.size()==1 and cs[0].mp_before-cs[0].mp_after==200 and cs[0].gp_before-cs[0].gp_after==500 and cs[0].source_body==u.source_appearance and bs[0].rank==1 and bs[0].target_body==u.source_appearance and bs[0].source_status_group=="demon_continue2" and bs[0].source_event_group=="NULL" and not z.events.any(func(e):return e.kind=="damage" and e.skill==Demon.ID),"detached actual battle cast once, exact costs, source own body and no fake damage"):finish();return
	if not ck(Demon.state(u).turns==2 and u.atk==a+roundi(a*.05) and u.spd==speed+roundi(speed*.05) and u.def==d,"I own attack/agility, fresh cast not immediately aged, no dodge or defense effect"):finish();return
	var alt=Yuan.hero_body(u,Yuan.combat_record(p,src))
	ck(not Demon.ID in alt.skills and Demon.state(alt).is_empty() and not alt.has(Dual.UNIT) and not alt.has(Accuracy.UNIT),"the separate real alternate body borrows neither status nor skill")
	# These are controlled recipient aging and composition, not a new claim.
	Accuracy.age(u);Dual.age(u);ck(Demon.state(u).turns==2,"shared component aging never double-ages Demon")
	Demon.age(u);ck(Demon.state(u).turns==1,"one own action ages the single shared status")
	Demon.age(u);ck(Demon.state(u).is_empty() and u.atk==a and u.def==d and u.spd==speed,"expiry restores both exact bases once")
	var existing_a=Dual.set_status(u,{"scope":"attack_defense_pct","turns":3,"percent":10,"rank":1,"rounding":"nearest"},true,Dual.POS)
	var existing_s=Accuracy.set_status(u,"200009",{"scope":"spd_pct","turns":3,"percent":10,"rank":1,"rounding":"nearest"},true)
	ck(existing_a.ok and existing_s.ok,"detached existing attack/defence and speed layers")
	var high=school.rank_row(Demon.ID,12);var ev=[{"kind":"cast","skill":Demon.ID}]
	ck(Demon.obstacle(u,high)=="" and Demon.cast(sim,ev,u,high) and Demon.state(u).turns==5 and u.atk==a+roundi(a*.1)+roundi(a*.27) and u.def==d+roundi(d*.1) and u.spd==speed+roundi(speed*.1)+roundi(speed*.16),"XII dual composes additive same-base with unrelated existing effects")
	var low=sk.duplicate(true);low.refresh=false;ev=[{"kind":"cast","skill":Demon.ID}]
	ck(not Demon.cast(sim,ev,u,low) and ev[-1].kind=="buff" and ev[-1].rank==12 and ev[-1].attempt_rank==1 and not ev[-1].refreshed and Demon.state(u).rank==12,"controlled no-refresh records old true rank/mode and never duplicates effect")
	Demon.clear(u);ck(u.atk==a+roundi(a*.1) and u.def==d+roundi(d*.1) and u.spd==speed+roundi(speed*.1),"removing only Demon leaves other actual layers")
	Dual.remove(u,Dual.POS);Accuracy.remove(u,"200009");ck(u.atk==a and u.def==d and u.spd==speed,"all independent layers restore exact bases")
	var bad=high.duplicate(true);bad.compound_stats.spd_pct=99;ck(Demon.obstacle(u,bad)!="","bad actual compound row refused before spending")
	ck(GP.reconcile({Demon.ID:1},500,1) and not GP.reconcile({Demon.ID:2},500,2),"exact own original GP receipt")
	put({"source_mode":"strict"});school.load_source(src)
	var cp=p.duplicate(true);cp.martial_lessons.known[Demon.ID]=12
	ck(school.read(cp).ok and school.read(cp).known[Demon.ID]==12 and school.rank_row(Demon.ID,12).is_empty() and school.current_row(cp,Demon.ID).is_empty() and not school.check(cp,Demon.ID).ok,"default strict retains controlled old paid grade but never grants it")
	ck(FileAccess.get_file_as_bytes(fn)==bytes,"actual previous rank11 seed bytes unchanged")
	finish()
