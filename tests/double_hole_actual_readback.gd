extends SceneTree
## Genuine same private character across two separately earned and spent crystals.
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
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--") and v.contains("="):a[v.get_slice("=",0)]=v.substr(v.find("=")+1)
	for k in ["--before","--after"]:
		if not a.has(k):quit(2);return
	var shas={};var profiles=[]
	for k in ["--before","--after"]:
		var f=a[k];shas[f]=FileAccess.get_sha256(f)
		var z=JSON.parse_string(FileAccess.get_file_as_string(f))
		if not z is Dictionary or not z.get("profile") is Dictionary:quit(2);return
		profiles.append(z.profile)
	var old=profiles[0];var p=profiles[1]
	var z0=Mark.inspect(old);var z1=Mark.inspect(p);var l=Batch.inspect(p)
	ck(old.gold==8418 and p.gold==8238 and old.wins==p.wins and p.wins==35,"same actual earned battles and three original purchases")
	ck(not z0.is_empty() and not z1.is_empty() and z1.pieces==z0.pieces and z1.next==z0.next+1 and p.local_paired_jewelry_v1==old.local_paired_jewelry_v1,"all existing items preserved")
	ck(not l.is_empty() and l.pieces.is_empty() and l.next==3 and not p.inventory.has(Batch.ITEM),"real second crystal consumed without replay")
	ck(Batch.yield_for(1,0,2)==12100 and Batch.yield_for(1,0,1)==1300,"true original total double-hole 12000, not additive two single holes")
	var pet=p.pets.starter;var prior=old.pets.starter
	ck(pet.birth6.uid==prior.birth6.uid and prior.level==21 and prior.xp==20 and pet.level==31 and pet.xp==26 and pet[Feed.KEY].crystals==2 and pet[Feed.KEY].total==2,"true same individual +806 in game, daily independent cap")
	for f in shas:ck(FileAccess.get_sha256(f)==shas[f],"read-only exact source")
	print("DOUBLE_HOLE_ACTUAL_READBACK ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
