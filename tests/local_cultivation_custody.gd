extends SceneTree
## Actual already-committed next receipt; only adversarial resurrection is a
## copy in memory. Check ownership in both roster and hidden home warehouse.
const M=preload("res://game/local_cultivation_rating.gd")
const Disk=preload("res://app/persistence.gd")
var n=0
var failed=[]
func _initialize():call_deferred("run")
func check(ok:bool,s:String):
	print("CULTIVATION_CUSTODY ",s," ",ok)
	if ok:n+=1
	else:failed.append(s)
func run():
	var source="";var before="";var after=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		elif a.begins_with("--before="):before=a.trim_prefix("--before=")
		elif a.begins_with("--after="):after=a.trim_prefix("--after=")
	var a=Disk.read_json(before);var b=Disk.read_json(after)
	if not a.ok or not b.ok:quit(2);return
	var old=Disk.unpack_slot(a.value);var next=Disk.unpack_slot(b.value)
	if not old.ok or not next.ok:quit(2);return
	var p=next.profile;var key="hatched_10";var u=p.pets[key].birth6.uid
	var model=M.new();model.setup(source,null)
	var facts=M.ledger(p);var recorded=facts.data.records[u].receipts
	check(recorded.size()==1 and model.view(p,key).ok and model.view(p,key).fusion_score==200,"real latest committed UID one receipt valid")
	var donor_uid=recorded[0].aux[0].uid;var donor={}
	for k in old.profile.pets:
		var x=old.profile.pets[k]
		if x.birth6.uid==donor_uid:donor=x;break
	if donor.is_empty():quit(2);return
	var bad=p.duplicate(true);bad.pets["resurrected-test"]=donor.duplicate(true)
	check(not model.view(bad,key).ok,"in-memory repeated donor UID in roster rejected")
	check(M.live_consumed(bad,facts.consumed),"actual consumed UID conflict not just key")
	bad=p.duplicate(true);bad["singleplayer_home"]={"pets":{"old-name-independent":donor.duplicate(true)}}
	check(M.live_consumed(bad,facts.consumed),"in-memory hidden warehouse same UID rejected, different key")
	check(FileAccess.get_sha256(before)==a.sha256 and FileAccess.get_sha256(after)==b.sha256,"both genuine disk files not modified")
	print("CULTIVATION_CUSTODY_DONE ",n,"/",n+failed.size());quit(0 if failed.is_empty() else 1)
