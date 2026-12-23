extends "res://tests/trio_branch_logic.gd"
const Seal=preload("res://game/school_control.gd")
const Rec=preload("res://game/school_recovery.gd")
func finish():print("SCHOOL_CONTROL_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func seed_pattern(successes:Array)->int:
	var r=RandomNumberGenerator.new()
	for i in range(1,10000):
		r.seed=i
		var ok=true
		for yes in successes:
			if (r.randf()<.7)!=yes:ok=false;break
		if ok:return i
	return 1
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-control-logic-"),"isolated source rules"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual skill and monster table identity"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src);var m=b.combat_school_advanced[3]
	if not ck(Seal.CONTROL_IDS.all(func(x):return m.rows.has(x)),"two source status records "+m.control.error):finish();return
	var p=role.candidate(g,3,0,"封印真修","adventure").profile;p.gold=1000;p.level=55
	ck(not m.quote(p,Seal.STONE).ok and not m.quote(p,Seal.CONFUSE).ok,"original prerequisite locked")
	if not ck(learn(m,p,"300526") and learn(m,p,Seal.STONE),"actual first training chain"):finish();return
	var low=p.duplicate(true);low.level=47
	ck(not m.quote(low,Seal.CONFUSE).ok,"official true level48")
	var prev=p.duplicate(true);var q=m.quote(p,Seal.CONFUSE)
	if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==prev and learn(m,p,Seal.CONFUSE),"failed persistence atomic, actual subsequent learned once"):finish();return
	for id in Seal.CONTROL_IDS:
		var s=Sim.new().setup(b);s.start(p,17);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
		var u=s.units.hero1;var a=s.units.enemy1;var v=s.units.enemy2;var sk=s._school_rows[id];sk.escape_pct=0
		var mp=u.mp;var old=[a.hp,v.hp];var rng=s.rng.state
		ck(Seal.susceptible_pct(a,sk)==70 and Seal.susceptible_pct(v,sk)==70 and Seal.susceptible_pct(u,sk)==20 and Seal.susceptible_pct(s.units.pet1,sk)==20,"actual original wild versus owned pet/person, not model prefix")
		var fake=a.duplicate(true);fake.source_pet_id="owned";ck(Seal.susceptible_pct(fake,sk)==20,"actual owned-pet identity overrides appearance alone")
		ck(not s.act(id,"hero2").ok and s.rng.state==rng and u.mp==mp,"invalid command no cost/RNG")
		s.rng.seed=seed_pattern([true,true])
		var res=s.act(id,"enemy2");var kind="stone" if id==Seal.STONE else "confusion";var got=res.events.filter(func(x):return x.kind==kind)
		if not ck(res.ok and got.size()==2 and a.hp==old[0] and v.hp==old[1] and u.mp==mp-sk.cost and got.all(func(x):return x.amount==2 and x.chance_pct==70) and res.events[0].source_route==sk.route_proof,"true two native enemies status, no fabricated onset damage"):finish();return
		ck(Seal.state(a,id).turns==2 and Seal.state(v,id).turns==2,"per-individual state")
		if id==Seal.STONE:
			# Direct damage should not wake stone.
			s._apply([],u,v,"attack",10)
			ck(Seal.state(v,id).turns==2,"stone persists through nonlethal attack")
			var one=s.act("defend","hero2")
			ck(one.events.filter(func(z):return z.kind=="skip" and z.skill==id).size()==2 and s.actor=="pet1" and Seal.state(a,id).turns==1 and Seal.state(v,id).turns==1,"two distinct true initiative skips first")
			focus(s,"hero2");var two=s.act("defend","hero2")
			ck(two.events.filter(func(z):return z.kind=="skip" and z.skill==id).size()==2 and Seal.state(a,id).is_empty() and Seal.state(v,id).is_empty(),"second true skip then clear")
			focus(s,"hero2");var three=s.act("defend","hero2");ck(s.actor=="enemy1" and not three.events.any(func(z):return z.skill==id),"third turn free")
		else:
			# Own-side alternative, deterministic living candidates, no self by default.
			Seal.state(a,id).confusion_scope="own_side";Seal.state(v,id).confusion_scope="own_side"
			var src_hp=a.hp+v.hp;var prior_u=u.hp;var before_gold=p.gold
			var force=s.act("defend","hero2")
			var orders=force.events.filter(func(z):return z.kind=="confusion_attack")
			var damages=force.events.filter(func(z):return z.kind=="damage" and z.get("phase","")=="confusion")
			if not ck(orders.size()==2 and orders[0].target=="enemy2" and orders[1].target=="enemy1" and damages.size()==2 and src_hp-a.hp-v.hp==damages[0].amount+damages[1].amount and u.hp==prior_u and p.gold==before_gold,"actual auto misattack hits live same-side targets, no user item/escape or synthetic cast"):finish();return
			evidence.forced=damages
			ck(Seal.state(a,id).turns==1 and Seal.state(v,id).turns==1,"independent confused turn consumed once")
			focus(s,"hero2");s.act("defend","hero2")
			ck(Seal.state(a,id).is_empty() and Seal.state(v,id).is_empty(),"confusion ends after two personal attempts")
			var r={"include_self":false,"confusion_scope":"own_side"}
			v.hp=0;ck(Seal.confusion_targets(s,a,r).is_empty(),"never choose dead or unrelated side")
			var out=[];Seal.forced_attack(s,out,a,r);ck(out.size()==1 and out[0].kind=="skip","one living self/no allowed target skips")
			r.include_self=true;ck(Seal.confusion_targets(s,a,r)==["enemy1"],"explicit local opt-in self only")
			r.confusion_scope="all_sides";r.include_self=false;ck("hero1" in Seal.confusion_targets(s,a,r) and not "enemy1" in Seal.confusion_targets(s,a,r),"default random pool includes both sides, excludes self and dead")
		# Current source core resistance checks only after real success.
		s.start(p,17);s.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(s,"hero1")
		u=s.units.hero1;v=s.units.enemy2;a=s.units.enemy1;var core="core_stone_resist" if id==Seal.STONE else "core_confusion_resist"
		v[core]=100;a[core]=100;s.rng.seed=seed_pattern([true,true,true,true])
		var resisted=s.act(id,"enemy2")
		ck(resisted.ok and Seal.state(v,id).is_empty() and Seal.state(a,id).is_empty() and resisted.events.filter(func(x):return x.kind=="resist" and x.get("reason")=="内丹抵抗" and x.core_resist_pct==100).size()==2,"exact two post-hit core resists")
		focus(s,"hero1");s.rng.seed=seed_pattern([false,false]);var natural=s.act(id,"enemy2")
		ck(natural.events.filter(func(x):return x.kind=="resist" and x.get("reason")=="原中招判定未成功").size()==2,"failed spell does not consume extra core resistance draw")
		v.erase(core);a.erase(core);focus(s,"hero1");s.rng.seed=seed_pattern([true,true]);s.act(id,"enemy2")
		Seal.state(v,id).escape_pct=100;var release=[]
		ck(Seal.advance_control(s,release,v).is_empty() and Seal.state(v,id).is_empty() and release[0].reason=="挣脱","actual configurable escape before affected turn")
		ck(id in Rec.cleanse(a,false) and Seal.state(a,id).is_empty(),"cleanse removes hard/control independent of bleed setting")
		evidence[id]={"mp":sk.cost,"person":20,"wild":70,"turns":2}
	var mixed=Sim.new().setup(b);mixed.start(p,17);mixed.order=["hero1","hero2","enemy1","enemy2","pet1"]
	for id in Seal.CONTROL_IDS:
		mixed._school_rows[id].escape_pct=0;focus(mixed,"hero1");mixed.rng.seed=seed_pattern([true,true]);mixed.act(id,"enemy2")
	var e=mixed.act("defend","hero2").events
	ck(e.filter(func(z):return z.kind=="skip" and z.skill==Seal.STONE).size()==2 and not e.any(func(z):return z.kind=="confusion_attack") and Seal.state(mixed.units.enemy1,Seal.CONFUSE).turns==1,"coexisting controls age once; hard stone prevents confused attack")
	for patch in [{"enabled":1},{"escape_pct":101},{"include_self":1},{"confusion_scope":"bogus"},{"fees":{"300027":-1}}]:
		var f=FileAccess.open(Seal.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(patch));f.close()
		ck(Seal.settings().is_empty(),"invalid local parameters refused")
	var f=FileAccess.open(Seal.LOCAL,FileAccess.WRITE);f.store_string('{"escape_pct":0,"confusion_scope":"own_side","include_self":true,"refresh":false,"fees":{"300027":1}}');f.close()
	var cfg=Seal.settings();ck(cfg.escape_pct==0 and cfg.confusion_scope=="own_side" and cfg.include_self and not cfg.refresh and cfg.fees["300027"]==1,"valid independent parameter overlay")
	finish()
