extends SceneTree
const Quest=preload("res://quests/cave_patrol/quest.gd")
const Policy=preload("res://quests/cave_patrol/policy.gd")
const World=preload("res://world/kx_world.gd")
const Book=preload("res://rules/rule_book.gd")
const Progress=preload("res://game/progression.gd")
var failed:Array=[]
var passes:=0
func ck(v:bool,msg:String)->bool:
	if v:passes+=1
	else:failed.append(msg);push_error(msg)
	return v
func done()->void:print("CAVE_PATROL_GUARD ",JSON.stringify({"passed":passes,"failures":failed}));quit(0 if failed.is_empty() else 1)
func ok(_p)->Dictionary:return {"ok":true}
func no(_p)->Dictionary:return {"ok":false}
func walk(w):
	for i in 2500:
		if w.state().steps_left==0:break
		w._process(.05)
func win(s):
	for i in 300:
		if s.result!="":break
		s.auto_step()
func _initialize():run.call_deferred()
func run():
	var root_dir=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_dir=a.trim_prefix("--asset-root=")
	var q=Quest.new("3606");var q2=Quest.new("3607")
	ck(not q.load_local("",100,""),"missing data not simulated")
	if not ck(q.load_local(root_dir,100,"") and q2.load_local(root_dir,100,""),"actual source loads both: "+q.src.error+q2.src.error):done();return
	var d=q.src.data;ck(d.monster_ids==["23847"] and q2.src.data.monster_ids==["23848"] and d.target==Vector2i(51,60) and d.npc.cell==[52,46] and d.row.prequest=="3605" and q2.src.data.row.prequest=="3606","original joins")
	ck(q.src.face.get_width()==64 and q2.src.face.get_height()==64 and d.presentation=="portrait","two source faces no animation proxy")
	var b=Book.new();b.setup();var p=Progress.new().setup(b).new_profile()
	var w=World.new();root.add_child(w);w.set_avatar_enabled(false);w.setup(root_dir,d.physical)
	if not ck(q.route(w,p),"source path to NPC"):w.free();done();return
	walk(w);var wn=w.state()
	ck(q.at_npc(wn),"actually at 4176")
	var wrong=wn.duplicate(true);wrong.known_travel_domain="10429";ck(not q.at_npc(wrong),"logical sibling cannot use same cave")
	ck(not q.talk(p,wn,"offer",no).ok and not p.has(q.KEY),"failed accept no in-memory receipt")
	q.rules.entry_policy="strict";p.level=94;ck(not q.talk(p,wn,"offer",ok).ok,"strict denies missing 3605 even at legal level")
	var wrong_prior=p.duplicate(true);wrong_prior.native_handoff_v1={"3600":{"phase":2}}
	ck(not q._strict_previous(wrong_prior,true) and not q.talk(wrong_prior,wn,"offer",ok).ok,"3600 or a different paid task cannot replace 3605")
	wrong_prior.native_handoff_v1={"3605":{"phase":2}}
	ck(not q._strict_previous(wrong_prior,true) and not q.talk(wrong_prior,wn,"offer",ok).ok,"raw phase or missing desert source is not a verified 3605 predecessor")
	q.rules.entry_policy="local_demo";p.level=1
	ck(not q2.talk(p,wn,"offer",ok).ok,"second cannot skip first")
	ck(q.talk(p,wn,"offer",ok).ok and not q.talk(p,wn,"offer",ok).ok,"accept once")
	ck(q.route(w,p),"source path to objective");walk(w);var loc=w.state()
	q.rules.entry_policy="strict";ck(not q.begin(b,p,loc,501).ok,"switching from trial to strict fails closed without known 3605");q.rules.entry_policy="local_demo"
	var req=q.begin(b,p,loc,501);if not ck(req.ok and q.at_target(loc),"physical objective battle"):w.free();done();return
	var sim=req.sim
	ck(not q.settle(p,sim,ok).ok and not q2.settle(p,sim,ok).ok,"unfinished and cross-stage refused")
	for i in 300:
		if sim.eligible_defeats(q.src.data)>0:break
		sim.auto_step()
	ck(sim.eligible_defeats(q.src.data)>0,"first unit has actual defeat event")
	q.cancel();ck(not q.settle(p,sim,ok).ok and p[q.KEY].kills==0,"early exit discards even previously downed enemy")
	req=q.begin(b,p,loc,502);sim=req.sim;sim.result="lose"
	ck(q.settle(p,sim,ok).get("kills")==0 and p[q.KEY].receipts.is_empty(),"loss no receipt")
	req=q.begin(b,p,loc,503);sim=req.sim
	sim.units.enemy1.hp=0;sim.units.enemy2.hp=0;sim.result="win"
	ck(q.settle(p,sim,ok).get("kills")==0 and p[q.KEY].receipts.is_empty(),"win flag and dead HP cannot replace real defeat events")
	req=q.begin(b,p,loc,504);sim=req.sim;sim.units.enemy2.summoned=true;win(sim)
	ck(sim.result=="win" and sim.eligible_defeats(d)==1,"summoned target is explicitly excluded")
	var another_slot=p.duplicate(true);ck(not q.settle(another_slot,sim,ok).ok and another_slot[q.KEY].kills==0,"identical independent slot cannot reuse old battle")
	ck(not q.settle(p,sim,no).ok and p[q.KEY].kills==0 and p[q.KEY].receipts.is_empty(),"write failure commits no kills or tickets")
	ck(q.settle(p,sim,ok).get("kills")==1 and p[q.KEY].kills==1 and p[q.KEY].receipts.size()==1 and not q.settle(p,sim,ok).ok,"exactly one real non-summon; retry transacts once")
	req=q.begin(b,p,loc,505);sim=req.sim;sim.units.enemy2=sim.units.enemy2.duplicate(true);sim.units.enemy1.patrol_template="23848";win(sim)
	ck(q.settle(p,sim,ok).get("kills")==0 and p[q.KEY].kills==1,"new same-slot body and wrong actual monster template do not count")
	var broken=p.duplicate(true);broken[q.KEY].phase="complete";broken[q.KEY].accepted=false
	ck(not q.status(broken).ok and q2.status(broken).blocked!="","forged partial predecessor phase cannot unlock next stage")
	broken=p.duplicate(true);broken[q.KEY].kills=24;ck(not q.status(broken).ok,"counter must equal individual validated receipt sums")
	broken=p.duplicate(true);broken[q.KEY].source_stamp="other";ck(not q.status(broken).ok,"changed source registration fails closed")
	ck(not q.talk(p,wn,"turnin",ok).ok and not q2.talk(p,wn,"offer",ok).ok,"neither early hand-in nor premature stage 2")
	var temp=FileAccess.create_temp(FileAccess.READ_WRITE,"kx-patrol-config","json")
	if temp:
		temp.store_string('{"kills_per_win":24}');temp.flush();ck(Policy.load_rules(temp.get_path_absolute()).is_empty(),"local rules cannot overwrite real count")
		temp.seek(0);temp.resize(0);temp.store_string('{"entry_policy":"strict","hero_xp_divisor":500,"enemy_stats":{"atk":21}}');temp.flush()
		var cfg=Policy.load_rules(temp.get_path_absolute());ck(cfg.entry_policy=="strict" and cfg.hero_xp_divisor==500 and cfg.enemy_stats.atk==21 and cfg.enemy_stats.hp==390,"rule controls only local adapter")
	q.cancel();q2.cancel();w.free();done()
