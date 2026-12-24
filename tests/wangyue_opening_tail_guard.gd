extends SceneTree
const Opening=preload("res://game/wangyue_opening.gd")
const Pr=preload("res://game/wangyue_passive_ranks.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Formation=preload("res://game/local_battle_formation.gd")
var passed=0;var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:passed+=1
	else:errors.append(s);printerr("OPENING_TAIL_FAIL ",s)
	return v
func finish():
	print("OPENING_TAIL_GUARD ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(q:Dictionary):
	var f=FileAccess.open(Pr.LOCAL_RANK,FileAccess.WRITE);f.store_string(JSON.stringify(q));f.close()
func run():
	var root_="";var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
	var old=FileAccess.get_file_as_bytes(path);var data=JSON.parse_string(old.get_string_from_utf8())
	if not ck(data is Dictionary and data.profile is Dictionary,"actual earlier paid Wangyue IX archive"):finish();return
	var p=data.profile;var b=Book.new();b.setup()
	if not ck(b.load_school_training(root_).ok and p.created_role.school_id==5 and p.martial_lessons.known.get("500011")==9,"actual source and old paid IX"):finish();return
	var m=b.combat_school_advanced[5];var id=Opening.ID
	ck(m.rank_for(id).limit[id]==9 and m.rank_row(id,10).is_empty() and not m.check(p,id).ok,"default strict preserves old upper lock")
	for mode in ["client_star","historical_base3"]:
		put({"target_mode":mode})
		ck(m.rank_row(id,9).is_empty(),"changed mode invalidates stale rank")
		m.load_source(root_)
		if not ck(m.rank_for(id).limit.get(id)==12,"all original grades under explicit mode "+mode):print("GAP ",m.passive_ranks.gap);finish();return
		for tier in range(10,13):
			var r=m.rank_row(id,tier)
			ck(r.get("rank")==tier and r.level==30+10*(tier-1) and r.opening_cap==Pr.CAPS[tier-1] and r.opening_mode==mode and r.passive and r.cost==0 and not r.has("route_proof"),"real original tier/cap/zero active recipe")
			var candidate=p.duplicate(true);candidate.martial_lessons.known[id]=tier;candidate.pets.starter.total_stars=40 # detached controlled fixture only
			var c=Book.new();b.snapshot_for_battle(c);Formation.extend(c.encounter,10)
			c.encounter.units[0].atk=6000
			for n in range(4,c.encounter.units.size()):c.encounter.units[n].hp=6000
			var s=Sim.new().setup(c);s.start(candidate,71)
			var hits=s.opening_events.filter(func(e):return e.kind=="damage" and e.skill==id);var expected=6 if mode=="historical_base3" else 5
			if not ck(s.opening_summary.get("rank")==tier and s.opening_summary.targets==expected and s.opening_summary.mode==mode and hits.size()==expected and not s.opening_events.any(func(e):return e.kind=="cast"),"controlled exact version star-scaling and no cast"):finish();return
			ck(hits.all(func(e):return e.amount==r.opening_cap and e.rank==tier and e.opening_mode==mode and e.target_body==s.units[e.target].source_appearance),"actual per-target source cap/identity")
			var hp=s.units.enemy1.hp;var mana=s.units.hero1.mp;var rng=s.rng.state
			s.take_opening_events();s._apply_opening(candidate)
			ck(s.opening_events.is_empty() and s.units.enemy1.hp==hp and s.units.hero1.mp==mana and s.rng.state==rng and not id in s.units.hero1.skills,"once only; no mana or menu, no second RNG")
		var t=Opening.settings().targets
		ck(Opening.target_count(t,0,mode)==(3 if mode=="historical_base3" else 2) and Opening.target_count(t,-1,mode)==0 and Opening.target_count(t,80,mode)==(8 if mode=="historical_base3" else 7),"origin star-count interpretation disclosed; invalid star refused")
		ck(m.rank_row(id,13).is_empty(),"no unlearnable extra rank")
		# Actual prior save remains unchanged through non-writing candidate
		# purchase refusal. Full payment uses the separate actual host.
		var prior=p.duplicate(true);var q=m.quote(prior,id)
		ck(q.ok and not m.commit(prior,q.token,func(_x):return {"ok":false}).ok and prior==p,"source opt-in quote, failed save no debit")
	put({});m.load_source(root_)
	var foreign=p.duplicate(true);foreign.martial_lessons.known[id]=12
	var s=Sim.new().setup(b);s.start(foreign,71)
	ck(m.read(foreign).ok and m.current_row(foreign,id).is_empty() and s.opening_events.is_empty() and foreign.martial_lessons.known[id]==12,"strict disables prior version high skill without deleting or downgrading")
	ck(FileAccess.get_file_as_bytes(path)==old,"real earlier earned archive unchanged")
	finish()
