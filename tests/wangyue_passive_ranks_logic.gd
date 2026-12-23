extends "res://tests/wangyue_ranks_logic.gd"
const Passive=preload("res://game/wangyue_opening.gd")
const Pr=preload("res://game/wangyue_passive_ranks.gd")
func finish():print("WANGYUE_PASSIVE_RANKS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-wangyue-passive-ranks-logic-"),"isolated tests"):finish();return
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var b=Book.new();b.setup();if not ck(b.load_school_training(src).ok,"actual original source"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var m=b.combat_school_advanced[5];var id=Passive.ID
	if not ck(m.rank_for(id).limit.get(id,-1)==9 and m.rank_for(id).gap[id].contains("官网X–XII"),"source contiguous I–IX, explicit grade X conflict "+str(m.rank_for(id).gap)):finish();return
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	if not ck(fx is Dictionary and fx.get("routes") is Dictionary,"real source cache route index"):finish();return
	var p=role.candidate(g,5,0,"含沙高阶").profile;p.level=130;p.gold=100000;p.pets.starter.total_stars=40
	ck(not m.quote(p,id).ok,"actual 六合箭I prerequisites")
	if not ck(learn(m,p,"501001"),"normal initial prerequisite"):finish();return
	var c=Book.new();b.snapshot_for_battle(c);Formation.extend(c.encounter,10)
	# Controlled high attack fixture proves each stated cap; not a claim
	# this are the actual starter's combat attributes.
	c.encounter.units[0].atk=6000
	for i in range(4,c.encounter.units.size()):c.encounter.units[i].hp=6000
	var samples=[]
	for tier in range(1,10):
		var row=m.rank_row(id,tier)
		if not ck(row.cost==0 and row.rank==tier and row.level==30+10*(tier-1) and row.opening_cap==Pr.CAPS[tier-1] and not row.has("route_proof"),"source level, MP and cap each grade without false cast route"):finish();return
		var a=fx.routes.get(id+":"+str(tier),{})
		ck(not a.is_empty() and a.groups.is_empty() and a.sounds.is_empty() and a.actions.uAtkAction=="0" and a.actions.bHasHit=="0","exact own passive route has no actor/action/effect to fake")
		var low=p.duplicate(true);low.level=row.level-1;ck(not m.quote(low,id).ok,"original level gate")
		var old=p.duplicate(true);var q=m.quote(p,id);var fee=m.cfg.fees[id] if tier==1 else m.rank_for(id).fee(id,tier)
		if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"failed transaction no debit nor level"):finish();return
		q=m.quote(p,id)
		if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok and int(p.gold)==int(old.gold)-int(fee) and int(p.martial_lessons.known[id])==tier,"real learning and exactly one fee"):finish();return
		p=JSON.parse_string(JSON.stringify(p));var backup=p.duplicate(true)
		var sim=Sim.new().setup(c);sim.start(p,71);var hits=sim.opening_events.filter(func(x):return x.kind=="damage")
		if not ck(sim.opening_summary.rank==tier and sim.opening_events[0].rank==tier and hits.size()==5 and not sim.opening_events.any(func(x):return x.kind=="cast"),"real earned passive opening once on five expected local 40-star targets"):finish();return
		for z in hits:ck(z.amount==row.opening_cap and sim.units[z.target].max_hp-sim.units[z.target].hp==row.opening_cap,"actual committed cap on each enemy")
		var before=sim.units.enemy1.hp;var mana=sim.units.hero1.mp;var state=sim.rng.state
		sim.take_opening_events();sim._apply_opening(p);focus(sim,"hero1")
		ck(sim.opening_events.is_empty() and sim.units.enemy1.hp==before and sim.rng.state==state and p==backup and not id in sim.units.hero1.skills and not sim.act(id,"enemy1").ok and sim.units.hero1.mp==mana,"no recast and no profile/MP writes")
		samples.append({"grade":tier,"hp_loss":[hits[0].amount,hits[-1].amount],"enemy_count":hits.size()})
	ck(m.rank_row(id,10).is_empty() and m.rank_row(id,11).is_empty() and m.rank_row(id,12).is_empty() and not m.quote(p,id).ok,"actual conflicting grades not purchasable")
	var foreign=p.duplicate(true);foreign.martial_lessons.known[id]=10;var old=foreign.duplicate(true)
	var s=Sim.new().setup(c);s.start(foreign,1)
	ck(s.opening_events.is_empty() and m.granted(foreign)==["501001"] and foreign==old,"older unsupported high-grade record preserved, no silent lower rank")
	var f=FileAccess.open(Pr.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":[1,2]}');f.close()
	var conf=Pr.new();conf.load_policy();ck(conf.fee(id,4)==5,"separate independent pricing")
	f=FileAccess.open(Pr.LOCAL_RANK,FileAccess.WRITE);f.store_string('{"pricing":[1,-2]}');f.close()
	conf.load_policy();ck(conf.fee(id,4)<0,"invalid price refuses upgrade")
	evidence={"five_targets_each":samples,"max_supported":9,"blocked":[10,11,12],"fixture_native_stars":40}
	finish()
