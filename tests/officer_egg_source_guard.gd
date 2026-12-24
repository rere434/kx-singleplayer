extends SceneTree
const Packs=preload("res://game/egg_package.gd")
const Births=preload("res://game/pet_birth_stats.gd")
const Catalog=preload("res://game/egg_catalog.gd")
const Hatch=preload("res://game/egg_hatch.gd")
const Cap=preload("res://game/capture_system.gd")
var checks=0;var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String):
	checks+=1
	if not ok:failures.append(msg)
func run():
	var src="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var b=Births.new();var source_ok=b.open(src,"")
	ck(source_ok.ok,"real original birth table")
	var m=Packs.source(src,b,true)
	ck(m.pack_rows.size()==3 and (Packs.OFFICE_CHOICES+Packs.NATIVE_CHOICES).all(func(e):return m.facts.has(e)) and Packs.OFFICE_CHOICES.size()==15 and Packs.NATIVE_CHOICES.size()==6,"three paid package definitions and 21 original egg relations")
	ck(Packs.OFFICE_CHOICES.all(func(e):return e not in Packs.NATIVE_CHOICES and m.facts.has(e) and m.portrait(e)!=null),"all fifteen real source DDS and disjoint package choices")
	ck(not Packs.PACKS.has("2007986") and not Packs.PACKS.has("2007999") and not Packs.PACKS.has("2007994"),"original fixed zero-coin packs not sale-admitted")
	var c=Catalog.new();c.configure(src,b)
	var bodies=[]
	for e in Packs.OFFICE_CHOICES:
		var row=m.facts.get(e,{})
		var body=c.held_body(str(row.get("type_id","")))
		if not body.is_empty():bodies.append(row.type_id)
	ck(bodies.size()==2 and "200110" in bodies and "401800" in bodies,"exact two original nine-file body/actions groups; thirteen absent not invented")
	if FileAccess.file_exists(seed):
		var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
		ck(not m.ledger(p).is_empty(),"real prior native receipts and third actual purchase still conserved")
		ck(p.pets.hatched_1.birth6.acquired.egg_binding==m.facts["10201600"].fingerprint,"old actual native binding not migrated")
		ck(not m.quote(p,Packs.OFFICE,"10201600").ok,"actual original store pack cannot exchange wrong native species")
		# Alternative candidate copies of the one genuinely paid test pack, not
		# extra player purchases. Controlled clock/writer isolates body admission.
		for egg in ["10401800","10200110"]:
			var choice=m.opened(p,m.quote(p,Packs.OFFICE,egg))
			ck(choice.ok,"actual paid source can select known original model candidate "+egg)
			if not choice.ok:continue
			var alternate=choice.profile;var time={"now":int(Time.get_unix_time_from_system())}
			var h=Hatch.new()
			var sid=m.facts[egg].type_id
			if not h.setup(src,alternate,b,func(_next):return {"ok":true},func():return time.now,c) or not h.select_species(sid):
				ck(false,"held source candidate setup "+egg);continue
			var q=h.quote()
			if not q.ok or not h.buy(0,q.seconds,q.species,q.binding,"held_egg",q.count,q.serial).ok:
				ck(false,"isolated still-real paid held start "+egg);continue
			var job=h.job();time.now+=q.seconds
			if not h.claim().ok:
				ck(false,"isolated real held claim "+egg);continue
			var pet=alternate.pets[job.id];var actual=c.combat_pet(pet,"pet2")
			var cap=Cap.new();cap.egg_catalog=c;var attached=cap.attach_profile(alternate)
			ck(attached.ok and not actual.is_empty() and actual.source_appearance==m.facts[egg].avatar and actual.source_type==sid and ("6101360" in actual.skills if sid=="401800" else actual.skills.is_empty()) and cap.deploy(alternate,job.id).ok,"held source real original body and allowed innate/learned boundary "+egg)
		ck(p.inventory[Packs.OFFICE]==1 and p.pets.size()==16,"alternate in-memory candidate checks did not alter actual paid seed")
	print("OFFICER_EGG_SOURCE_GUARD ",JSON.stringify({"passed":checks-failures.size(),"failed":failures,"actual_bodies":bodies}));quit(0 if failures.is_empty() else 1)
