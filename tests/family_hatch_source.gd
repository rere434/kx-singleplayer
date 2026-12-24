extends SceneTree
const H=preload("res://game/family_incubator.gd")
const B=preload("res://game/pet_birth_stats.gd")
const P=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
var checked=0;var bad=[];var tick=0;var audit={}
func _initialize():call_deferred("run")
func ck(x,k):
	checked+=1
	if not x:bad.append(k);printerr("FAMILY_FAIL ",k)
	return x
func finish():print("FAMILY_HATCH_SOURCE ",JSON.stringify({"passed":checked-bad.size(),"errors":bad,"details":audit}));quit(0 if bad.is_empty() else 1)
func run():
	var src="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var births=B.new();if not ck(births.open(src,"").ok and FileAccess.file_exists(seed),"requires real sources/paid slot"):finish();return
	var original=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var m=P.source(src,births,true);var svc=H.new();tick=P.Rest.now()
	if not ck(svc.open(m,func():return tick) and W.ledger(p).balance==34 and p.inventory.get("10100800")==1 and p.pets.size()==20,"actual M59 one red-knife egg and earned 34"):finish();return
	audit["family_proofs"]=svc.families.by_egg.size()
	for a in [["10100800","海洋系"],["10200600","人形系"],["10300200","野鬼系"],["10402900","灵兽系"]]:
		if not ck(svc.eligible_family(a[0])==a[1] and svc.empty_slots(p,a[1]).size()==10,"four documented families and ten original initial places: "+a[1]):finish();return
	if not ck(not svc.eligible_family("10100700")=="海洋系" and svc.eligible_family("99999999")=="" and not svc.quote(p,"人形系","10100800",1,"held").ok,"no undocumented identity/family or wrong-family admission"):finish();return
	var q=svc.quote(p,"海洋系","10100800",1,"held")
	if not ck(q.ok and q.seconds==10800 and q.total==0,"three actual hours policy, owned egg free of new charge"):finish();return
	var t=svc.place(p,q)
	if not ck(t.ok,"actual stock into first bay: "+str(t.get("message",""))):finish();return
	var a=t.profile;var j=a[H.KEY].slots["海洋系:0"];var uid=j.pet.birth6.uid
	ck(j.due-j.started==10800 and W.ledger(a).balance==34 and not a.inventory.has("10100800"),"180-minute deadline captured, same earned cash")
	ck(not svc.place(a,q).ok and not svc.collect(a,"海洋系:0",j.id,uid).ok,"already used quote and early collect refused")
	q=svc.quote(a,"海洋系","10100300",9,"exchange")
	if not ck(q.ok and q.total==18 and q.slots.size()==9,"nine real Bubu at 2 into the other nine water slots"):finish();return
	t=svc.place(a,q);if not ck(t.ok,"nine paid and simultaneously placed: "+t.message):finish();return
	a=t.profile
	ck(W.ledger(a).balance==16 and a[H.KEY].slots.size()==10 and not a.inventory.has("10100300"),"real debit for nine and no held duplication")
	ck(not svc.quote(a,"海洋系","10100300",1,"exchange").ok and svc.empty_slots(a,"野鬼系").size()==10,"no cross-family spill when water full, independent remaining families")
	var current_uids={};for job in a[H.KEY].slots.values():current_uids[job.pet.birth6.uid]=1
	ck(current_uids.size()==10 and a[H.KEY].slots["海洋系:1"].pet.type_id=="100300" and j.pet.type_id=="100800","ten distinct individuals across two species in the same family")
	for detail in [["10200600","人形系"],["10300200","野鬼系"],["10402900","灵兽系"]]:
		q=svc.quote(a,detail[1],detail[0],1,"exchange")
		if not ck(q.ok,"other actual family original buy row; "+detail[1]):finish();return
		t=svc.place(a,q);if not ck(t.ok,"other family can incubate concurrently: "+detail[1]):finish();return
		a=t.profile
	var cold=JSON.parse_string(JSON.stringify(a))
	ck(svc.state(cold).slots.size()==13 and cold[H.KEY].slots["海洋系:0"].pet.birth6.uid==uid and P.Rest.owner(cold)==svc.state(cold).owner,"13 parallel stored individuals survive JSON cold read")
	var copied=cold.duplicate(true);copied[H.KEY].slots["海洋系:0"]=copied[H.KEY].slots["海洋系:1"];ck(svc.state(copied).is_empty(),"duplicated slot identity refused")
	var prior_spent=W.ledger(cold).spent;tick=int(j.due)-1;ck(not svc.collect(cold,"海洋系:0",j.id,uid).ok,"one second early refused, per absolute deadline")
	tick+=1;t=svc.collect(cold,"海洋系:0",j.id,uid)
	if not ck(t.ok and W.ledger(t.profile).spent==prior_spent and t.profile.pets[j.id].birth6.uid==uid and t.profile[H.KEY].slots.size()==12,"at 10800 seconds actual source-born pet and no new charge"):finish();return
	ck(not svc.collect(t.profile,"海洋系:0",j.id,uid).ok and H.H.next_serial(t.profile)>int(a[H.KEY].top),"double claim denied; next classic/family birth shares a collision-free serial")
	ck(FileAccess.get_sha256(seed)==original,"all candidates read-only; no changes to original ordinary played slot")
	audit["paid_bay_count"]=13;audit["wallet_after_crossfamily"]=W.ledger(t.profile).balance;finish()
