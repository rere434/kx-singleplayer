extends SceneTree
## Real host post-pay receipt, read-only. No fixture injection or live transaction replay.
const H=preload("res://game/pet_hygiene.gd")
const Bath=preload("res://game/roster_bath.gd")
func _initialize():call_deferred("run")
func run():
	var pths={}
	for a in OS.get_cmdline_user_args():pths[a.get_slice("=",0)]=a.get_slice("=",1)
	if not pths.has("--slot") or not pths.has("--seed"):quit(2);return
	var slot=pths["--slot"];var seed=pths["--seed"];var a=FileAccess.get_file_as_string(seed);var b=FileAccess.get_file_as_string(slot)
	var old=JSON.parse_string(a).profile;var p=JSON.parse_string(b).profile;var ret=Bath.last(p)
	var r=p.pets.starter[H.FIELD];var uid=old.pets.starter.birth6.uid
	var checks=[Bath.last(old).ok and Bath.last(old).n==1,ret.ok and ret.n==2 and ret.history[0]==Bath.last(old).history[0],int(ret.history[1][1])==10000 and int(ret.history[1][2])==100 and int(ret.history[1][3])==100,int(p.wins)==int(old.wins)+3,r.uid==uid and p.pets.starter.birth6.uid==uid,H.observe(p.pets.starter).ok and H.observe(p.pets.starter).value==0 and H.observe(p.pets.captured_1).value==0,int(r.events)==3 and int(r.added)==4500 and int(r.cleansed)==4500 and int(r.wash_batch)==2,int(r.pills.get("1100011",0))==1 and int(r.pills.get("1100012",0))==1,int(p.get("singleplayer_alchemy",{}).get("commissions",0))==3 and not p.inventory.has("1100011") and not p.inventory.has("1100012"),a==FileAccess.get_file_as_string(seed) and b==FileAccess.get_file_as_string(slot)]
	print("PET_HYGIENE_COLD ",JSON.stringify({"checks":checks,"uid":uid,"paid":ret.history if ret.ok else [],"slot_sha":FileAccess.get_sha256(slot)}));quit(1 if checks.has(false) else 0)
