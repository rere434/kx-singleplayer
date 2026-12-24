extends RefCounted
## A read-only view of three different things: a base-table entry, locally verified art,
## and a physical pet in the current roster. None implies either of the other two.
const Scan=preload("res://game/native_roster_discovery.gd")
const Source=preload("res://game/equipment_seal_source.gd")
const Smith=preload("res://game/equipment_seal_smith.gd")
const Star=preload("res://game/local_star_assessment.gd")
const SLOTS={"weapon":"武器","wrist":"手镯","boots":"鞋","robe":"衣","belt":"腰带","ear":"耳环"}
var scan
var facts
var scheduled:=false
var done:=false
var issue:=""
var source_valid:=false
func begin(f)->void:
	facts=f;scheduled=false;done=false;issue="";scan=null;source_valid=false
	if facts==null or not facts.current(true):
		issue="本机封印原表缺失或已经变更。";done=true;return
	source_valid=true;scan=Scan.new()
	var result=scan.begin(facts.root,false,false) # discard all state on close; never write file caches
	if not result.ok:issue=str(result.message);done=true
func step(budget:=4)->void:
	if done or scan==null:return
	scan.step(budget)
	if scan.phase=="error":issue=scan.error;done=true;return
	if scan.phase!="ready":return
	if scheduled:done=true;return
	scheduled=true
	var count:=0
	for item in facts.species.values():
		if scan.enqueue(str(item.look)):count+=1
	if count==0:done=true
func model_state(id:String,look:String)->String:
	if issue!="" or scan==null:return "unverified"
	if not scheduled:return "pending"
	if scan.ambiguous_dirs.has(look):return "ambiguous"
	if not scan.local_groups.has(look):return "missing"
	if not scan.checked.has(look):return "pending"
	if scan.rows.has(id):return "verified"
	return "partial" if scan.local_groups[look].get("renderable",false) else "unusable"
func inspect(p:Dictionary,births,id:="",requested:=30)->Dictionary:
	var out={"rows":[],"owned":0,"verified":0,"missing":0,"waiting":0,"source_count":0,"held_count":0,"done":done,"issue":issue}
	if not source_valid or requested<30 or requested>150:return out
	var ids=facts.species.keys();ids.sort()
	out.source_count=ids.size()
	for sid in ids:
		var sp=facts.species[sid];var level=facts.rows[sid].get(requested,{})
		if level.is_empty() or (id!="" and not facts.allowed(id,sp.stat)):continue
		var m=model_state(sid,sp.look)
		if m=="verified":out.verified+=1
		elif m=="missing":out.missing+=1
		elif m=="pending":out.waiting+=1
		var places=PackedStringArray()
		for slot in Source.SLOTS.get(sp.stat,[]):places.append(SLOTS[slot])
		var held=[]
		for k in p.get("pets",{}):
			var v=p.pets[k]
			if not v is Dictionary or str(v.get("type_id",""))!=sid:continue
			var b=Smith.known_individual(births,v);var star=Star.effective(v)
			var busy=not (v.get("deployed")==false and v.get("field_slot","")=="" and not v.has("relief_deputy") and not v.has("relief_first_echelon"))
			held.append({"key":str(k),"verified_birth":b,"stars":star,"busy":busy,"last":p.pets.size()<=1,"in_star_range":star>=30 and star<=150})
		if not held.is_empty():out.owned+=1;out.held_count+=held.size()
		out.rows.append({"id":sid,"name":sp.name,"look":sp.look,"places":"／".join(places),"stat":sp.stat,"stars":requested,"amount":level.value,"model":m,"held":held})
	return out
