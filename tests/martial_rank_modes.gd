extends "res://tests/penglai_rank_modes.gd"
## Same source-backed four doors; change only the school/learned formation used inside them.
func use_spell(sim,tag)->bool:
	if not ok("100001" in sim.units.hero1.skills and sim._skill("100001").get("rank")==2,tag+" keeps named swordsman origin and grade"):return false
	for i in 24:
		if sim.actor=="hero1":break
		if not ok(sim.act("defend",sim.actor).ok,tag+" legal pass"):return false
	var mp=int(sim.units.hero1.mp);var e=sim.act("100001","hero1")
	if not ok(e.ok and e.events[0].get("rank")==2 and sim.units.hero1.mp==mp-6 and is_equal_approx(float(sim.units.hero1.formation_rate),.03),tag+" real second formation"):return false
	modes[tag]=[e.events[0].rank,e.events[0].amount,sim._skill("100001").percent];return true
func run()->void:
	var path=""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--asset-root="):path=s.trim_prefix("--asset-root=")
	var b=B.new()
	if not ok(b.setup().ok and b.load_school_training(path).ok and b.load_native_traits(path).ok,"verified tables"):done();return
	var g=G.new().setup(b);var create=R.new();create.load_local(path);var p=create.candidate(g,1,0,"灵光").profile
	var fields=Fields.new();if not ok(fields.load_local(path).ok,"map loader"):done();return
	var earned=fields.make_battle(b,p,"bamboo",7)
	if not ok(earned.ok,"start ordinary fight"):done();return
	for i in 350:
		if earned.sim.result!="":break
		earned.sim.auto_step()
	if not ok(earned.sim.result=="win" and g.claim_reward(p,earned.sim.snapshot()).ok,"earn tuition in battle"):done();return
	for r in 2:
		var quote=b.combat_school_advanced[1].quote(p,"100001")
		if not ok(quote.ok and b.combat_school_advanced[1].commit(p,quote.token,writer).ok,"pay tier "+str(r+1)):done();return
	var f=fields.make_battle(b,p,"southgate",9);var sp=fields.registry.make_battle(b,p,["300800","412600"],9)
	if not ok(f.ok and sp.ok and f.sim.battle_id!="" and sp.sim.battle_id=="","normal/sparring economic split"):done();return
	if not use_spell(f.sim,"ordinary") or not use_spell(sp.sim,"sparring"):done();return
	view=W.new();root.add_child(view);view.size=Vector2(1280,760)
	if not ok(view.setup(path,"5topure05-01"),"actual cave map"):done();return
	view.resume_world()
	for id in ["3557","3556"]:
		var q=Q.new(id)
		if not ok(q.load_local(path,100,"") and q.route(view,p),"walk for "+id):done();return
		walk()
		if not ok(q.talk(p,view.state(),"offer",writer).ok and q.route(view,p),"receive "+id):done();return
		walk();var h=q.begin(b,p,view.state(),9)
		if not ok(h.ok and h.sim.battle_id=="","hunt "+id):done();return
		if not use_spell(h.sim,id):done();return
		for i in 350:
			if h.sim.result!="":break
			h.sim.auto_step()
		if not ok(h.sim.result=="win" and q.settle(p,h.sim,writer).ok,"ordinary economic reciept remains separate "+id):done();return
	done()
