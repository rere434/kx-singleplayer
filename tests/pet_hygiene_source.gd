extends SceneTree
const H=preload("res://game/pet_hygiene.gd")
const A=preload("res://game/alchemy.gd")
const B=preload("res://game/roster_bath.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1;if not ok:errors.append(msg);printerr("HYGIENE FAIL: ",msg)
func _initialize():call_deferred("run")
func run():
	var source="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="):source=arg.trim_prefix("--source=")
		if arg.begins_with("--seed="):seed=arg.trim_prefix("--seed=")
	if source=="" or seed=="":quit(2);return
	var h=H.new()
	ck(H.grade_source(source),"exact 11 original Grade rows and version")
	ck(h.load_source(source) and h.items.size()==3,"three exact original item IDs")
	var counts=[]
	for id in H.IDS:counts.append(h.items.get(id,{}).get("amount"))
	ck(counts==[1000,2000,3000],"native current dose")
	var a=A.new();ck(a.load_local(source,"","").ok,"existing alchemy source remains usable")
	print("ALCHEMY_HYGIENE_COUNTS ",a.recipes.size()," ",a.verified_herbs.size()," ",a.HERBS.size()," ",a.unavailable.get("10203")," first=",a.recipes.get("10201")," second=",a.recipes.get("10202"))
	ck(a.recipes.has("10201") and a.recipes.has("10202") and not a.recipes.has("10203") and a.unavailable.get("10203","").contains("Num4=0"),"two original prescriptions only; anomaly locked")
	var orig=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	ck(B.last(orig).ok and orig.pets.values().all(func(pet):return H.observe(pet).ok and H.observe(pet).known and H.observe(pet).value==0 and not pet.has(H.FIELD)),"old actual paid bath preserved, no fake activity")
	ck(H.stage(orig,orig.duplicate(true),{"result":"win","battle_id":str(orig.claimed.back())},source,null,true)==0,"old settled record never backfilled")
	var f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string('{"historical_guide_dose":true}');f.close()
	ck(h.load_source(source) and h.items.values().all(func(x):return int(x.amount)==1000),"explicit historical guide mode")
	f=FileAccess.open(H.OVER,FileAccess.WRITE);f.store_string('{"dirty_per_ordinary_win":5001}');f.close()
	ck(H.config().is_empty() and not h.load_source(source),"unknown/invalid config no optional drug")
	DirAccess.remove_absolute(H.OVER)
	print("PET_HYGIENE_SOURCE ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
