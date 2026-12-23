extends SceneTree
## Deliberately synthetic roster *cardinality* fixture. No claims that twelve pets were naturally acquired.
const Relief=preload("res://game/pet_relief.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Registry=preload("res://game/source_encounters.gd")
var good=0;var bad=[]
func ck(ok:bool,msg:String)->bool:
	if ok:good+=1
	else:bad.append(msg);printerr("FIRST_LIMIT_FAIL ",msg)
	return ok
func finish():
	print("FIRST_LIMITS ",JSON.stringify({"passed":good,"errors":bad,"scope":"synthetic individual ids for array limits and deterministic casualty probes, real verified source art"}));quit(0 if bad.is_empty() else 1)
func _initialize():run.call_deferred()
func writer(_x):return {"ok":true}
func run():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-first-limits-"),"isolated disposable test location"):finish();return
	var src=OS.get_cmdline_user_args()[0]
	var b=Book.new();var reg=Registry.new()
	if not ck(b.setup().ok and reg.load_local(src).ok,"source art and unchanged rules"):finish();return
	var p=Growth.new().setup(b).new_profile();p.level=80
	var template=p.pets.pet1.duplicate(true);template.deployed=false;template.erase("field_slot");template.loyalty=75
	var first_ids=[];var deputy_ids=[]
	for i in 2:
		var key="vice_fixture_%d"%i;p.pets[key]=template.duplicate(true);deputy_ids.append(key)
		ck(Relief.register(p,key,writer).ok,"register vice "+key)
	for i in 10:
		var key="first_fixture_%d"%i;p.pets[key]=template.duplicate(true)
		var r=Relief.register_first(p,key,writer,i+1)
		if i<9:
			first_ids.append(key);ck(r.ok and p.pets[key][Relief.FIRST]==i+1,"register exact independent slot %d"%(i+1))
		else:ck(not r.ok and not p.pets[key].has(Relief.FIRST),"out of range rejected")
	var extra="first_fixture_9";var old=p.duplicate(true)
	ck(not Relief.register_first(p,extra,writer).ok and p==old,"nine occupied, cannot silently replace")
	ck(not Relief.register_first(p,first_ids[0],writer,3).ok and p==old,"moving cannot overwrite a different individual")
	ck(not Relief.register(p,first_ids[0],writer).ok and not Relief.register_first(p,deputy_ids[0],writer,1).ok and p==old,"mutually exclusive vice/first")
	ck(not Relief.register_first(p,"pet1",writer,1).ok,"resident cannot be first echelon")
	var tamper=p.duplicate(true);tamper.pets[first_ids[1]][Relief.FIRST]=1
	ck(Relief.first(tamper).is_empty() and not Relief.register_first(tamper,extra,writer).ok,"duplicate slot refuses all assignment")
	tamper=p.duplicate(true);tamper.pets[first_ids[1]][Relief.KEY]=1
	ck(Relief.first(tamper).is_empty(),"conflicting two groups invalid")
	ck(not Relief.register_first(p,first_ids[0],func(_x):return {"ok":false}).ok and p==old,"failed writer keeps nine-slot ledger")
	ck(Relief.register_first(p,first_ids[8],writer).ok and Relief.first(p)[8]=="" and Relief.register_first(p,first_ids[8],writer,9).ok,"remove and re-register exact last cell")
	var all=["pet1"]+deputy_ids+first_ids;var xp=Relief.experience(p,all,40);var sum=0
	for n in xp.values():sum+=int(n)
	ck(xp.size()==12 and sum==40 and not xp.has("pet2") and not xp.has(extra),"twelve unique participants share one pool only")
	ck(Relief.experience(p,all+[first_ids[0]],40).is_empty() and Relief.experience(p,["pet1",extra],40).is_empty() and Relief.experience(p,["pet1","pet2"],40).is_empty(),"forged extra, duplicate, independent pet rejected")
	var s=Sim.new().setup(b);s.start(p,17);var rot=Relief.new()
	if not ck(rot.prepare(s,p,reg) and rot.keys.size()==11 and rot.options(s).size()==11 and rot.auto_keys==deputy_ids,"11 verified available reserve body instances; only deputy auto"):finish();return
	s.relief=rot;var ev=[]
	for i in 2:
		# Synthetic casualty, only for precise ordering; separate from real paid-host route.
		s.units.pet1.hp=0;rot.promote(s,ev)
		ck(s.units.pet1.source_pet_id==deputy_ids[i] and ev.size()==i+1,"automatic deputy order "+str(i+1))
	s.units.pet1.hp=0;rot.promote(s,ev)
	ck(s.units.pet1.source_pet_id==deputy_ids[1] and ev.size()==2 and rot.options(s).size()==9,"all deputies dead: nine first echelon stay reserve, no auto resurrect")
	s.actor="hero1";s.pos=s.order.find("hero1");var receipt=rot.ticket(s);var r=rot.manual(s,first_ids[8],receipt)
	ck(r.ok and s.units.pet1.source_pet_id==first_ids[8] and s.units.pet1.hp>0 and s.units.pet2.source_pet_id=="pet2" and not rot.manual(s,first_ids[0],receipt).ok,"manual ninth slot after all deputies died, no extra swap by stale token")
	# Deploying a first-echelon member removes its slot assignment in the real party operation.
	var copy=p.duplicate(true);var cap=preload("res://game/capture_system.gd").new()
	cap.attach_profile(copy);cap.recall(copy,"pet2")
	ck(cap.deploy(copy,first_ids[0]).ok and not copy.pets[first_ids[0]].has(Relief.FIRST) and Relief.first(copy)[0]=="","promotion to resident clears first-ech marker")
	var f=FileAccess.open(Relief.OVERRIDE,FileAccess.WRITE);f.store_string('{"first_echelon_manual":false}');f.close()
	var disabled=Relief.new();s=Sim.new().setup(b);s.start(p,9)
	ck(disabled.prepare(s,p,reg) and disabled.keys==deputy_ids and Relief.first(p)==first_ids,"local toggle keeps all registration but disables only first echelon summons")
	finish()
