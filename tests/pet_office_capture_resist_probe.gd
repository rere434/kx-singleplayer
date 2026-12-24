extends SceneTree
const Office=preload("res://game/pet_offices.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Capture=preload("res://game/ordinary_capture.gd")
const Bridge=preload("res://game/control_resistance_bridge.gd")
const Trap=preload("res://game/school_traps.gd")
class Probe:
	extends RefCounted
	var rng=RandomNumberGenerator.new()
	var units={}
	var round_no=3
	func _ev(e:Array,kind:String,a:String,t:String,id:String,amount:int=0):e.append({"kind":kind,"actor":a,"target":t,"skill":id,"amount":amount})
var n=0
var fail=[]
func ck(ok:bool,why:String):
	n+=1
	if not ok:fail.append(why)
func _initialize():
	var src=OS.get_cmdline_user_args()[0];var ledger=Birth.new();ledger.open(src)
	var m=Office.new()
	if not m.load_original(src,ledger) or not m.admitted.has("100") or not m.admitted.has("102"):
		ck(false,"actual original admitted rows "+str(m.admitted));finish();return
	var cfg=Office.cfg();var raw=cfg.duplicate();raw.general_extended_source=true
	for species in m.admitted["100"]:
		ck(m.effect("100",{"type":species,"stars":0},cfg).capture_bp==0 and m.effect("100",{"type":species,"stars":1},cfg).capture_bp==100 and m.effect("100",{"type":species,"stars":100},cfg).capture_bp==7000,"official one-star floor/cap "+species)
		ck(m.effect("100",{"type":species,"stars":1},raw).capture_bp==200 and m.effect("100",{"type":species,"stars":100},raw).capture_bp==5000,"explicit alternative raw column "+species)
	for species in m.admitted["102"]:
		ck(m.effect("102",{"type":species,"stars":0,"school":1},cfg).raw_resist_bp==300 and m.effect("102",{"type":species,"stars":0,"school":4},cfg).raw_resist_bp==500 and m.effect("102",{"type":species,"stars":70,"school":4},cfg).resist_pct==40,"school columns "+species)
		var ceilcfg=cfg.duplicate();ceilcfg.resist_rounding="ceil"
		ck(m.effect("102",{"type":species,"stars":1,"school":1},cfg).resist_pct==3 and m.effect("102",{"type":species,"stars":1,"school":1},ceilcfg).resist_pct==4,"only local loss of fractional percent configurable")
	var a=RandomNumberGenerator.new();var b=RandomNumberGenerator.new()
	for args in [[10000,10000,1,true,false],[0,0,1,false,false],[0,10000,2,true,true]]:
		a.seed=31;b.seed=31
		for i in args[2]:b.randi_range(0,9999)
		var o=Capture.roll_capture(a,args[0],args[1])
		ck(a.state==b.state and o.success==args[3] and o.assist_attempted==args[4] and o.assisted==args[4],"actual capture conditional draws "+str(args))
	var counts={"primary":0,"assist":0,"miss":0};var exact=true
	for seed_ in range(1000):
		a.seed=seed_;b.seed=seed_;var first=b.randi_range(0,9999)<3200;var second=not first and b.randi_range(0,9999)<2700
		var q=Capture.roll_capture(a,3200,2700)
		if q.success!=(first or second) or q.primary_success!=first or q.assist_attempted!=(not first) or q.assisted!=second or a.state!=b.state:exact=false
		counts["primary" if first else ("assist" if second else "miss")]+=1
	ck(exact and counts.primary>0 and counts.assist>0 and counts.miss>0,"random sequence exact, no two draws on genuine first success")
	var sim=Probe.new();var capture=Capture.new();capture.sim=sim
	var u={"id":"hero1","side":"ally","source_appearance":"player_0001","hp":1000,"local_pet_office":{"capture_bp":700,"resist_pct":5,"parts":[{"role":"100","stars":7,"capture_bp":700},{"role":"102","resist_pct":5}]}}
	var enemy={"id":"enemy1","side":"enemy","hp":1000}
	sim.units={"hero1":u}
	ck(capture.assist_bp()==700 and Bridge.office_pct(u)==5,"configured battle owner-only earned projection controlled fixture")
	var q=u.duplicate(true);q.local_pet_office.parts[0].stars=0;sim.units.hero1=q;ck(capture.assist_bp()==0,"zero star cannot assist")
	q=u.duplicate(true);q.source_appearance="251";sim.units.hero1=q;ck(capture.assist_bp()==0 and Bridge.office_pct(q)==0,"real pet body cannot use officer")
	q=u.duplicate(true);q.source_type="yuan";sim.units.hero1=q;ck(capture.assist_bp()==0 and Bridge.office_pct(q)==0,"alternate body cannot use officer")
	q=u.duplicate(true);q.local_pet_office.parts.clear();sim.units.hero1=q;ck(capture.assist_bp()==0 and Bridge.office_pct(q)==0,"missing appointment receipt cannot use aggregate")
	q=u.duplicate(true);q.id="hero2";sim.units.hero1=q;ck(capture.assist_bp()==0 and Bridge.office_pct(q)==0,"companion cannot use officer")
	sim.units.hero1=u
	var hits={};u.school_bad_resist_rank=12;u.school_bad_resist_pct=95
	for group in ["sleep","stone","confusion","poison","ice","other"]:
		var e=[];sim.rng.seed=78;b.seed=78;b.randf();var passed=false
		if group=="poison":passed=Bridge.resists_poison(sim,e,enemy,u,"300043")
		elif group=="ice":passed=Trap.ice_resists(sim,e,{"owner_body":enemy},u)
		elif group=="other":passed=Bridge.school_negative(sim,e,enemy,u,"300067")
		else:passed=Bridge.resists(sim,e,enemy,u,"300076",group)
		ck(passed and e.size()==1 and e[0].get("office_resist_pct")==5 and e[0].get("school_resist_pct")==95 and e[0].get("combined_resist_pct")==100 and sim.rng.state==b.state,"one actual shared post-hit roll "+group)
		hits[group]=passed
	u.erase("school_bad_resist_rank");u.erase("school_bad_resist_pct")
	exact=true;var resist_count=0
	for seed_ in range(1000):
		sim.rng.seed=seed_;b.seed=seed_;var need=b.randf()<.05;var e=[]
		var stop=Bridge.school_negative(sim,e,enemy,u,"300067")
		if stop:resist_count+=1
		if stop!=need or sim.rng.state!=b.state or (stop and (e.size()!=1 or e[0].has("school_resist_pct") or e[0].get("office_role")!="102")):exact=false
	ck(exact and resist_count>0 and resist_count<1000,"officer alone one precise roll, never mislabeled school passive")
	print("controlled capture: ",counts," resist:",resist_count,"/1000; combined:",hits)
	finish()
func finish():
	print("PET_OFFICE_CAPTURE_RESIST_PROBE ",JSON.stringify({"checks":n,"errors":fail,"scope":"original table and controlled actual engine calls, not naturally obtained officers"}))
	quit(0 if fail.is_empty() else 1)
