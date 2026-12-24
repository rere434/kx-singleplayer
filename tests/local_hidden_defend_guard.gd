extends SceneTree
const Hidden=preload("res://game/local_hidden_defend.gd")
const School=preload("res://game/martial_school.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("HIDDEN_DEFEND_FAIL ",t)
	return v
func finish():print("HIDDEN_DEFEND_SOURCE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(d:Dictionary):var f=FileAccess.open(Hidden.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func run():
	var src="";var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):path=arg.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(path);var actual=JSON.parse_string(bytes.get_string_from_utf8()).profile
	var m=School.new();m.setup_school(4)
	if not ck(m.load_source(src).ok and m.rows.has(Hidden.ID) and actual.created_role.school_id==4,"genuine earlier real Zen player and original hidden source row"):print("HIDDEN_SOURCE_GAP ",m.hidden_guard.gap);finish();return
	var source=m.rows[Hidden.ID]
	ck(source.page==0 and source.pos==0 and source.source_costs==[2000000,0,0] and source.level==70 and source.source_recipe_class=="uSort1001_nUsingType1_unresolved" and source.source_original_mode=="unresolved","precise original source fields, hidden rather than known passive behavior")
	ck(Hidden.settings().mode=="strict" and not m.check(actual,Hidden.ID).ok and m.rank_row(Hidden.ID,1).is_empty() and not m.supports_rank(Hidden.ID),"default strict hidden unavailable; never invent additional ranks")
	put({"mode":"local_basic_defend","local_learning_fee":500})
	if not ck(m.rank_row(Hidden.ID,1).is_empty(),"changed mode rejects stale model until source reload"):finish();return
	if not ck(m.load_source(src).ok and Hidden.row_ok(m.rank_row(Hidden.ID,1)) and m.cfg.fees[Hidden.ID]==500,"explicit local one rank and configured local fee, not authentic original mechanism"):finish();return
	var controlled=actual.duplicate(true);controlled.level=69
	ck(not m.check(controlled,Hidden.ID).ok,"original level70 not relaxed")
	controlled=actual.duplicate(true);controlled.gold=499
	ck(not m.check(controlled,Hidden.ID).ok,"no money no learning")
	var p=actual.duplicate(true);var before=p.duplicate(true)
	var stamp=m.hidden_guard.payment_hashes.duplicate(true);m.hidden_guard.payment_hashes[m.files[0]]="0".repeat(64)
	ck(not m.quote(p,Hidden.ID).ok and p==before,"controlled source content mismatch blocks quote without mutating source")
	m.hidden_guard.payment_hashes=stamp
	var q=m.quote(p,Hidden.ID)
	if not ck(q.ok and not m.commit(p,q.token,func(_c):return {"ok":false}).ok and p==before,"failed detached writer no silver or learning"):finish();return
	q=m.quote(p,Hidden.ID)
	var accepted=[]
	if not ck(q.ok and m.commit(p,q.token,func(c):accepted.append(c.duplicate(true));return {"ok":true}).ok and accepted.size()==1 and p.gold==before.gold-500 and p.martial_lessons.known[Hidden.ID]==1 and not m.check(p,Hidden.ID).ok,"controlled candidate one paid item proof, no repeated learning; not real player file"):finish();return
	var b=Book.new();b.setup();b.combat_school_advanced={4:m}
	var s=Sim.new().setup(b);s.start(p,712)
	var u=s.units.hero1;var v=s.units.enemy1
	s.actor=u.id;s.pos=s.order.find(u.id)
	if not ck(u.has(Hidden.KEY) and u[Hidden.KEY].source_body==u.source_appearance and Hidden.ID not in u.skills and s._skill(Hidden.ID).is_empty() and s.targets(Hidden.ID).is_empty() and not s.act(Hidden.ID,v.id).ok,"controlled paid owner marked, no active/target/source cast"):finish();return
	v.hp=100000;v.max_hp=100000;v.guard=true
	u.atk=900;v.def=200
	var proof=Hidden.attempt(u,v)
	if not ck(not proof.is_empty() and proof.target_body==v.source_appearance,"actual source-owner and guarded enemy identity"):finish();return
	s.rng.seed=411;var baseline=s._damage(u,v,1.)
	s.rng.seed=411;var moved=s._damage(u,v,1.,proof)
	ck(proof.with_original_basic_guard==baseline and proof.with_local_basic_guard==moved and proof.original_basic_guard_factor==s._v.guard_factor and proof.local_basic_guard_factor==1. and moved>=baseline,"same RNG, only basic guard factor changed; defense remains subtracted first")
	var highdef=v.duplicate(true);highdef.def=500;s.rng.seed=411;var highproof=Hidden.attempt(u,highdef)
	ck(s._damage(u,highdef,1.,highproof)<moved,"real target defense stat still matters")
	var bad_u=u.duplicate(true);bad_u.source_type="yuan"
	ck(Hidden.attempt(bad_u,v).is_empty(),"alternate Yuan never inherits real actor policy")
	bad_u=u.duplicate(true);bad_u.id="hero2"
	ck(Hidden.attempt(bad_u,v).is_empty(),"companion cannot borrow")
	var ally=v.duplicate(true);ally.side="ally"
	ck(Hidden.attempt(u,ally).is_empty(),"only deliberate opposing target")
	v.guard=false
	ck(Hidden.attempt(u,v).is_empty(),"unguarded opponent unchanged")
	v.guard=true;v.core_evade=100;v.core_evade_id="controlled_no_hidden_source";v.core_evade_scope="all_direct"
	var old_hp=int(v.hp);var ev=s.act("attack",v.id)
	ck(ev.ok and v.hp==old_hp and ev.events.any(func(e):return e.kind=="evade") and not ev.events.any(func(e):return e.has("local_guard_break")),"real existing evasion not bypassed; no fake landed receipt")
	s.actor=u.id;s.pos=s.order.find(u.id);v.guard=true;v.core_evade=0;v.core_reduce=50
	var dealt=s.act("attack",v.id)
	var tagged=dealt.events.filter(func(e):return e.has("local_guard_break"))
	if not ck(dealt.ok and tagged.size()==1 and tagged[0].kind=="damage" and tagged[0].skill=="attack" and tagged[0].local_guard_break.id==Hidden.ID and tagged[0].local_guard_break.target_body==v.source_appearance and tagged[0].amount<tagged[0].local_guard_break.with_local_basic_guard,"real ordinary damage receipt preserves native reduction; no separate hidden cast"):print("HIDDEN_CONTROLLED_EVENTS ",JSON.stringify(dealt));finish();return
	ck(not dealt.events.any(func(e):return e.kind=="cast" and e.skill==Hidden.ID),"no original passive art/audio trigger invented")
	put({"mode":"local_basic_defend","local_learning_fee":500,"guard_bypass_pct":50})
	ck(m.current_row(p,Hidden.ID).is_empty(),"changed policy cannot borrow a stale proof outside current battle")
	if not ck(m.load_source(src).ok and m.current_row(p,Hidden.ID).local_guard_bypass_pct==50,"explicit partial guard bypass configurable"):finish();return
	var local_proof={"pct":50}
	ck(is_equal_approx(Hidden.basic_factor(local_proof,100,.5),.75) and local_proof.with_original_basic_guard==50 and local_proof.with_local_basic_guard==75,"known arithmetic partial bypass")
	put({})
	if not ck(m.load_source(src).ok and m.read(p).known[Hidden.ID]==1 and m.current_row(p,Hidden.ID).is_empty() and not m.check(p,Hidden.ID).ok,"strict mode preserves paid detached known record but inert"):finish();return
	ck(FileAccess.get_file_as_bytes(path)==bytes,"true previous real player file byte-identical")
	finish()
