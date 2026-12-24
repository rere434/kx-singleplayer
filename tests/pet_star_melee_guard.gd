extends SceneTree
const T=preload("res://game/pet_star_melee.gd")
const A=preload("res://game/school_accuracy.gd")
const C=preload("res://game/school_counter.gd")
const Media=preload("res://fx/native_counter_presentation.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var errors=[]
var total=0
func _initialize():call_deferred("main")
func ck(ok:bool,n:String):
	total+=1
	if not ok:errors.append(n)
func done():
	print("PET_STAR_MELEE_GUARD ",JSON.stringify({"passed":total-errors.size(),"errors":errors}))
	quit(0 if errors.is_empty() else 1)
func focus(s,who:String):
	s.actor=who;s.pos=s.order.find(who)
func make(model,sid:String,n:int):
	var b=B.new();b.setup();var s=Sim.new().setup(b);s.start({},77)
	var p=s.units.pet1;var body=T.SPEC[sid][1]
	p.merge({"side":"ally","source_type":sid,"source_appearance":body,"auto_template":"ascension_monkey" if sid=="211300" else "hatched_catalog","source_pet_id":"fixture-star","birth_source_uid":"fixture-"+sid,"hp":3000,"max_hp":3000,"atk":145,"def":100,"mp":2000,"max_mp":2000,C.MELEE:true},true)
	p[T.KEY]=model.at_star(sid,n)
	p[T.KEY].merge({"schema":T.V,"source_type":sid,"source_body":body,"source_key":"fixture-star","source_uid":"fixture-"+sid,"source_seat":"pet1","stars":n,"original_star":n,"policy":model.config.duplicate(true)})
	var enemy=s.units.enemy1
	enemy.merge({"hp":3000,"max_hp":3000,"atk":160,"def":75,C.MELEE:true},true)
	s.counter_rules={"per_round":1,"damage_pct":100}
	focus(s,"enemy1")
	return s
func looks(s):
	var out={}
	for id in s.units:out[id]=s.units[id].source_appearance
	return out
func find_seed(success:bool,pct:int)->int:
	var r=RandomNumberGenerator.new()
	for i in range(1,10000):
		r.seed=i
		if (r.randi_range(1,100)<=pct)==success:return i
	return 0
func initial(s,actual:int=100)->Array:
	var e=[]
	s._ev(e,"cast","enemy1","pet1","attack",0)
	if actual>=0:s._ev(e,"damage","enemy1","pet1","attack",actual)
	return e
func follow(s,e):
	C.after_basic(s,e,s.units.enemy1,s.units.pet1,1)
func main():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:done();return
	var source=args[0];var h=Helper.new();var loaded=h.load_local(source);var model=h.star_melee
	ck(loaded.ok and model.species.size()==2 and model.source_traits.size()==8 and model.source_spells.size()==4 and model.nodes.size()==2,"exact two species/eight trait links/four original roots "+str(model.source_traits.keys())+" "+str(model.source_spells.keys()))
	if model.nodes.size()!=2:done();return
	for sid in T.SPEC:
		for n in T.NODE_GATES:
			var r=model.at_star(sid,n)
			var aim=5 if n==0 else 10
			var expected=5 if sid=="401800" and n==0 or sid=="211300" and n in [5,10] else 10 if sid=="401800" or n>=20 else 0
			ck(not r.is_empty() and r.accuracy==aim and r.counter==expected,"actual source star "+sid+"/"+str(n))
	var s=make(model,"401800",0);var p=s.units.pet1;var v=s.units.enemy1
	v.core_evade=30
	var chance=A.chance_terms(p,v,"attack")
	ck(chance.core==30 and chance.accuracy==5 and chance.chance==25 and chance.star_accuracy.uid=="fixture-401800","shared one actual hit chance (30-5)")
	var r=RandomNumberGenerator.new();var seed=77
	r.seed=seed;s.rng.seed=seed
	var dodge=r.randf()<.25
	var e=[];var hit=A.evades(s,e,p,v,"attack")
	ck(hit==dodge and s.rng.state==r.state and (not hit or e[0].pet_star_hit.proof.uid=="fixture-401800"),"one RNG draw exactly, no separate +5% accuracy roll")
	v.core_evade=0;s.rng.seed=seed;r.seed=seed;e=[]
	ck(not A.evades(s,e,p,v,"attack") and s.rng.state==r.state,"no base dodge or extra RNG invented")
	p[T.KEY].policy.accuracy_scope="basic_only"
	ck(A.chance_terms(p,v,"6101360").star_accuracy.is_empty() and A.chance_terms(p,v,"attack").accuracy==5,"optional explicit basic-only")
	p.birth_source_uid="wrong"
	ck(T.state(p).is_empty() and A.chance_terms(p,v,"attack").accuracy==0,"no borrowed UID accuracy")
	for sid in T.SPEC:
		var stars=0 if sid=="401800" else 5
		s=make(model,sid,stars);p=s.units.pet1;v=s.units.enemy1
		s.rng.seed=find_seed(false,5);e=initial(s);follow(s,e)
		ck(e.size()==2 and not p.has(C.TURN),"failed native 5% never falls through to legacy automatic counter "+sid)
		s.rng.seed=find_seed(true,5);e=initial(s);var before=s.snapshot();var a=looks(s)
		follow(s,e)
		var result=Media.result_index(before,a,e,2)
		ck(e.size()==4 and e[2].skill==T.C1 and e[2].pet_star_counter==true and e[2].proc_roll<=5 and e[3].kind=="damage" and e[3].skill==T.C1 and e[3].source_pet_uid=="fixture-"+sid and result==3,"legitimate positive hit triggers once, exact source/result receipt "+sid+" "+str(e))
		if e.size()==4:
			var wrong=e.duplicate(true);wrong[3].source_pet_uid="different"
			ck(Media.result_index(before,a,wrong,2)<0,"wrong source contact hidden")
		var hp=v.hp;var rng_state=s.rng.state;e=initial(s);follow(s,e)
		ck(e.size()==2 and v.hp==hp and s.rng.state==rng_state,"one counter per round cap, no recursion/extra draw")
		s=make(model,sid,stars);s.rng.seed=find_seed(true,5);e=initial(s,0);rng_state=s.rng.state;follow(s,e)
		ck(e.size()==2 and s.rng.state==rng_state,"zero loss no probability draw")
		s=make(model,sid,stars);s.units.pet1.sleep=1;s.rng.seed=find_seed(true,5);e=initial(s);follow(s,e)
		ck(e.size()==2,"controlled sleep prevents response")
		s=make(model,sid,stars);s.units.enemy1.erase(C.MELEE);s.rng.seed=find_seed(true,5);e=initial(s);follow(s,e)
		ck(e.size()==2,"unverified melee/ranged attack no response")
	s=make(model,"401800",10);s.rng.seed=find_seed(true,10);e=initial(s);follow(s,e)
	ck(e.size()==4 and e[2].skill==T.C2 and e[2].chance_pct==10,"two traits at 10star strongest 10, not 5+10")
	s=make(model,"211300",0)
	ck(T.counter(s.units.pet1).is_empty() and T.accuracy(s.units.pet1,"attack").percent==5,"0star monkey owns accuracy only")
	s=make(model,"401800",0);s.units.pet1[T.KEY].policy.enabled=false
	ck(T.state(s.units.pet1).is_empty(),"policy disabled no new passive")
	done()
