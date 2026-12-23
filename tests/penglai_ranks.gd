extends SceneTree
const C=preload("res://game/penglai_ranks.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var n=0;var bad=[];var proof={}
func ck(v:bool,s:String)->bool:
	if not v:bad.append(s);printerr("RANK_FAIL ",s)
	else:n+=1
	return v
func _initialize():call_deferred("run")
func end():print("PENGLAI_RANKS ",JSON.stringify({"passed":n,"failed":bad,"sample":proof}));quit(0 if bad.is_empty() else 1)
func save(_d):return {"ok":true}
func force(sim,who):
	sim.actor=who;sim.pos=sim.order.find(who)
func run():
	var src=""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--asset-root="):src=s.trim_prefix("--asset-root=")
	var b=B.new();var m=C.new();ck(b.setup().ok,"regular rule book");b.school_training=m
	var r=m.load_source(src)
	if not ck(r.ok and m.second.size()==2,"two actual independently verified rank-two source rows"):end();return
	var main={"level":11,"gold":200,"created_role":{"version":1,"school_id":2,"name":"清露","avatar":"player_0003","leader":1,"starter_type":"402600"}}
	for id in C.IDS:
		var q=m.quote(main,id);if not ck(q.ok and m.commit(main,q.token,save).ok,"paid original first tier "+id):end();return
		ck(not m.check(main,id).ok,"level eleven cannot upgrade")
	var first=main.duplicate(true);main.level=12
	var q=m.quote(main,"200022");ck(q.ok and m.second["200022"].source_costs==[0,87,1161],"raw fields not added to local tuition")
	m.cancel();ck(not m.commit(main,q.token,save).ok and main.gold==168,"cancel preserves money")
	q=m.quote(main,"200022");main.gold+=1;ck(not m.commit(main,q.token,save).ok,"stale quote");main.gold-=1
	q=m.quote(main,"200022");ck(not m.commit(main,q.token,func(_d):return {"ok":false}).ok and main.gold==168 and main[C.KEY].known["200022"]==1,"failed on-disk commit does not consume rank/fee")
	q=m.quote(main,"200022");ck(m.commit(main,q.token,save).ok and not m.commit(main,q.token,save).ok and main.gold==144,"24-silver upgrade once")
	ck(not m.check(main,"200005").ok,"auxiliary still requires level15");main.level=15
	q=m.quote(main,"200005");ck(q.ok and m.commit(main,q.token,save).ok and main.gold==108,"36-silver upgrade")
	var ron=JSON.parse_string(JSON.stringify(main));ck(m.granted(ron)==C.IDS and m.current_row(ron,"200005").cost==10,"cold serialized second ranks validated")
	ck(not m.quote(main,"200022").ok and not m.quote(main,"200005").ok,"level15 cannot learn third tiers")
	for val in [0,1.5,13,"2",true,-1]:
		var corrupt=main.duplicate(true);corrupt[C.KEY].known["200022"]=val
		ck(not m.read(corrupt).ok and m.granted(corrupt).is_empty(),"bad saved rank refused "+str(val))
	var auditor=main.duplicate(true);auditor.erase("created_role");auditor[C.KEY].kind="auditor";ck(not m.read(auditor).ok,"no old-auditor rank2")
	var shy=main.duplicate(true);shy.level=11;ck(m.granted(shy).is_empty(),"cannot use forged rank2 before level gate")
	var bad_gold=first.duplicate(true);bad_gold.level=15;bad_gold.gold=0;ck(not m.check(bad_gold,"200022").ok,"underfunded rank2")
	for rank in [1,2]:
		var profile=first if rank==1 else ron;var fresh=B.new();b.snapshot_for_battle(fresh)
		var sim=Sim.new().setup(fresh);sim.start(profile,77);force(sim,"hero1");var mp=sim.units.hero1.mp
		for uid in ["hero1","hero2","pet1","pet2"]:
			if sim.units.has(uid):sim.units[uid].hp=10
		var h=sim.act("200022","hero2");var hs=h.events.filter(func(x):return x.kind=="heal")
		ck(h.ok and h.events[0].rank==rank and h.events[0].presentation_rank==1 and hs.size()==3 and sim.units.hero1.mp==mp-(2 if rank==1 else 14),"three true heals in rank-aware snapshot "+str(rank))
		for ev in hs:ck(ev.amount==roundi(sim.units[ev.target].max_hp*(.14 if rank==1 else .15)),"exact actual hp not UI only")
		force(sim,"hero1");var bf=sim.act("200005","hero1")
		var bs=bf.events.filter(func(x):return x.kind=="buff")
		ck(bf.ok and bs.size()==2 and bf.events[0].rank==rank and bf.events[0].amount==(3 if rank==1 else 10) and sim.units.hero1.penglai_guardians==2,"two targets, two post-cast actions")
		var impacts=[];sim._apply(impacts,sim.units.hero1,sim.units.enemy1,"attack",100)
		ck(impacts[0].amount==(110 if rank==1 else 111),"direct HP loss affected by actual rank")
		sim._age(sim.units.hero1);sim._age(sim.units.hero1);var expired=[];sim._apply(expired,sim.units.hero1,sim.units.enemy1,"attack",100)
		ck(expired[0].amount==100,"expires after two actions");proof[str(rank)]={"mp_heal":h.events[0].amount,"heal":hs[0].amount,"max":sim.units[hs[0].target].max_hp,"mp_buff":bf.events[0].amount,"damage":impacts[0].amount}
	if not ck(ProjectSettings.globalize_path("user://").begins_with(OS.get_environment("HOME")+"/") and OS.get_environment("HOME").get_file().begins_with("kx-penglai-"),"isolated policy fixture"):end();return
	var f=FileAccess.open(C.UPGRADE_OVERRIDE,FileAccess.WRITE);f.store_string('{"fees":{"200022":7,"200005":9}}');f.close();m.load_source(src);ck(m.fees2.get("200022")==7 and m.fees2.get("200005")==9,"valid custom fees")
	f=FileAccess.open(C.UPGRADE_OVERRIDE,FileAccess.WRITE);f.store_string('{"fees":{"200022":-5,"200005":9}}');f.close();m.load_source(src);var e=first.duplicate(true);e.level=15;ck(m.fees2.is_empty() and not m.check(e,"200022").ok and m.granted(main)==C.IDS,"invalid upgrade fee never grants free tuition or erases learned skills")
	ck(not m.load_source(src+"/missing").ok and m.granted(main)==[],"lost source never replaces high ranks with lower ranks")
	end()
