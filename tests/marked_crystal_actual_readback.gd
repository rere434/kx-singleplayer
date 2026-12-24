extends SceneTree
## Read-only genuine 35-win before/after isolated crystal-refinement proof.
const Batch=preload("res://game/distilled_crystal.gd")
const Mark=preload("res://game/addition_state.gd")
const Feed=preload("res://game/pet_feed.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	if ok:passed+=1
	else:errors.append(label)
func run():
	var a={}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):a[arg.get_slice("=",0)]=arg.substr(arg.find("=")+1)
	for k in ["--source","--before","--after"]:
		if not a.has(k):quit(2);return
	var b=Batch.new()
	if not b.setup(a["--source"]):quit(2);return
	var rows=[];var shas={}
	for k in ["--before","--after"]:
		var f=a[k];shas[f]=FileAccess.get_sha256(f)
		var z=JSON.parse_string(FileAccess.get_file_as_string(f))
		if not z is Dictionary or not z.get("profile") is Dictionary:quit(2);return
		rows.append(z.profile)
	var old=rows[0];var p=rows[1]
	var z0=Mark.inspect(old);var z1=Mark.inspect(p)
	var l=Batch.inspect(p)
	ck(old.wins==35 and p.wins==35 and old.gold==9026 and p.gold==8418,"same real earned battles; actual costs 608")
	ck(not z0.is_empty() and not z1.is_empty() and z1.pieces==z0.pieces and z1.next==z0.next+1 and p.local_paired_jewelry_v1==old.local_paired_jewelry_v1,"all original marks/twin UID preserved, destroyed one unique new mark")
	ck(not l.is_empty() and l.pieces.is_empty() and l.next==2 and not p.inventory.has(Batch.ITEM) and not p.inventory.has("110013"),"one earned crystal consumed once, selected enhanced equipment gone")
	ck(Batch.yield_for(3,3,1)==3300 and Batch.yield_for(3,3,2)==14100,"original 3300 still valid; two holes total 12000, not two times 1200")
	var pet=p.pets.starter;var prior=old.pets.starter
	ck(pet.birth6.uid==prior.birth6.uid and prior.level==18 and prior.xp==40 and pet.level==21 and pet.xp==20 and pet[Feed.KEY].crystals==1 and pet[Feed.KEY].total==1,"genuine same UID feeding and real earned progression")
	for f in shas:ck(FileAccess.get_sha256(f)==shas[f],"read-only genuine input unchanged")
	print("MARKED_CRYSTAL_ACTUAL_READBACK ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
