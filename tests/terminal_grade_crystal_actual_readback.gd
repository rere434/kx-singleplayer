extends SceneTree
## Compare genuine owned 35-win input and actual top-grade refinement/feeding output.
const Batch=preload("res://game/distilled_crystal.gd")
const Mark=preload("res://game/addition_state.gd")
const Top=preload("res://game/refinery_top_grade.gd")
const Feed=preload("res://game/pet_feed.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	if ok:passed+=1
	else:errors.append(label)
func run():
	var a={}
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--") and v.contains("="):a[v.get_slice("=",0)]=v.substr(v.find("=")+1)
	for k in ["--source","--before","--after"]:
		if not a.has(k):quit(2);return
	var top=Top.new()
	ck(top.load_local(a["--source"]) and top.stamp(a["--source"],"110014",true).length()==64 and top.stamp(a["--source"],"110013")=="" and Batch.yield_for(4)==18000,"actual original three label sets and verified terminal family")
	var shas={};var rows=[]
	for k in ["--before","--after"]:
		var f=a[k];shas[f]=FileAccess.get_sha256(f)
		var z=JSON.parse_string(FileAccess.get_file_as_string(f))
		if not z is Dictionary or not z.get("profile") is Dictionary:quit(2);return
		rows.append(z.profile)
	var old=rows[0];var p=rows[1]
	var z0=Mark.inspect(old);var z1=Mark.inspect(p);var l=Batch.inspect(p)
	ck(old.gold==9026 and p.gold==8810 and old.wins==35 and p.wins==35,"four actual material purchases; no fabricated victory")
	ck(not z0.is_empty() and not z1.is_empty() and z1.pieces==z0.pieces and z1.next==z0.next+1 and p.local_paired_jewelry_v1==old.local_paired_jewelry_v1,"exact original other UID and twin slots preserved")
	ck(not l.is_empty() and l.pieces.is_empty() and l.next==2 and not p.inventory.has(Batch.ITEM) and not p.inventory.has("110014"),"one new original terminal item and one crystal consumed")
	var pet=p.pets.starter;var prior=old.pets.starter
	ck(pet.birth6.uid==prior.birth6.uid and prior.level==18 and prior.xp==40 and pet.level==33 and pet.xp==40 and pet[Feed.KEY].crystals==1 and pet[Feed.KEY].total==1,"same genuine owned pet +1200 local experience")
	for f in shas:ck(FileAccess.get_sha256(f)==shas[f],"read-only actual source")
	print("TERMINAL_CRYSTAL_ACTUAL_READBACK ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
