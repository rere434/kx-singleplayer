extends SceneTree
## Independent read-only verification: real new game's three wins, plus a real paid-hatch
## profile for arithmetic/identity guard probes. No write to either input, no invented win.
const M=preload("res://game/pet_master.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var passed=0;var errors=[]
func ck(z:bool,x:String):
	if z:passed+=1
	else:errors.append(x)
func _initialize():
	var o={};for x in OS.get_cmdline_user_args():
		if x.begins_with("--") and x.contains("="):o[x.get_slice("=",0)]=x.substr(x.find("=")+1)
	for k in ["--slot","--paid-slot","--asset-root"]:
		if not o.has(k):printerr("Need --slot, --paid-slot, --asset-root");quit(2);return
	var h=OS.get_environment("HOME")
	if not h.get_file().begins_with("kx-master-cold-") or not ProjectSettings.globalize_path("user://").begins_with(h+"/"):quit(2);return
	var slot=str(o["--slot"]);var src=str(o["--paid-slot"]);var hs=FileAccess.get_sha256(slot);var hp=FileAccess.get_sha256(src)
	if hs.length()!=64 or hp.length()!=64 or hs==hp:quit(2);return
	var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile;var paid=JSON.parse_string(FileAccess.get_file_as_string(src)).profile
	var m=M.state(p);var pet=p.pets.starter;var b=Birth.new();var path=str(o["--asset-root"]);b.open(path)
	ck(m.has("level") and m.level==1 and m.xp==45 and not m.active and not p.has("nursery_training_v1"),"source original job and no accidental nursery")
	ck(p.wins==3 and p.gold==216 and p.xp==86 and pet.xp==44 and pet.level==2 and b.inspect(pet).ok,"three actual wins and same born starter")
	var cfg=FileAccess.open(M.OVER,FileAccess.WRITE);cfg.store_string('{"use_offline_rates":true,"initial_pct":10,"max_pct":10,"allow_local_enrollment":true}');cfg.close()
	var fresh=paid.duplicate(true)
	var joined=M.change(fresh,path,"join",func(_n):return {"ok":true})
	ck(joined.ok and not paid.has(M.KEY),"explicitly enroll disposable snapshot for guard probes; no fake victory or currency")
	var ids=["hatched_10","hatched_11"];var proofs={};var amount={};for id in ids:
		var q=paid.pets[id];proofs[id]={"uid":q.birth6.uid,"type":q.type_id,"avatar":q.avatar};amount[id]=40
	ck(proofs.hatched_10.uid!=proofs.hatched_11.uid and proofs.hatched_10.type==proofs.hatched_11.type,"distinct real paid-born same species UIDs")
	var book=JSON.parse_string(FileAccess.get_file_as_string("res://rules/defaults.json"));var quote=M.share(fresh,path,110,ids,amount,b,book,proofs)
	ck(quote.ok and quote.sum==11 and quote.portions=={"hatched_10":6,"hatched_11":5} and quote.uids.hatched_10==proofs.hatched_10.uid,"11 distributes 6/5 across real compatible identities, never 11 each")
	ck(M.share(fresh,path,110,[],amount,b,book,proofs).sum==0,"no real participating seats no deduction")
	ck(M.share(fresh,path,110,ids,amount,b,book,{}).sum==0,"missing battle identity witness not paid")
	var swap=proofs.duplicate(true);swap.hatched_10.uid=proofs.hatched_11.uid;swap.hatched_11.uid=proofs.hatched_10.uid
	ck(M.share(fresh,path,110,ids,amount,b,book,swap).sum==0,"same type and body cannot substitute a different individual")
	for kind in ["home","city","class","camp"]:
		var blocked=fresh.duplicate(true)
		match kind:
			"home":blocked.singleplayer_home={"pets":{"other":paid.pets.hatched_10}}
			"city":blocked.local_city_pet_keeper_v1={"v":1,"pets":{"other":paid.pets.hatched_10}}
			"class":blocked.local_pet_classroom_v1={"active":{"other":{"pet":paid.pets.hatched_10}}}
			"camp":blocked.local_pet_barracks_v1={"stationed":{"other":{"pet":paid.pets.hatched_10}}}
		var q=M.share(blocked,path,110,ids,amount,b,book,proofs)
		ck(q.sum==11 and q.portions=={"hatched_11":11},kind+" receives nothing; other real eligible pet gets one shared pool")
	ck(M.verified_participants({"result":"win","battle_id":"one",M.RECEIPT:{"battle_id":"two","pets":proofs}}).is_empty(),"stale battle ID")
	for text in ['{"enabled":1}','{"initial_pct":3,"initial_pct":3}','{"enable":true}','{"max_pct":3.0}', '[]']:
		ck(not M.parse_flat(text).ok,"reject invalid parameter "+text)
	var denied=M.change(p.duplicate(true),path,"enter",func(_n):return {"ok":false});ck(not denied.ok and not M.active(p),"write rejection preserves original job")
	ck(FileAccess.get_sha256(slot)==hs and FileAccess.get_sha256(src)==hp,"real fresh profile and real paid-hatch source remain byte identical")
	print("PET_MASTER_COLD ",JSON.stringify({"passed":passed,"errors":errors,"wins":p.wins,"master_xp":m.xp,"hero_xp":p.xp,"pet_xp":pet.xp,"two_proven_same_species":ids.size()}));quit(0 if errors.is_empty() else 1)
