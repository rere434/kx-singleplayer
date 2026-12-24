extends SceneTree
## Actual source and existing earned save; all purchases/eggs are controlled
## non-persistent candidates. No real payment, play or modification of seed.
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const L=preload("res://game/reviewed_amount1_egg.gd")
const F=preload("res://game/family_incubator.gd")
const W=preload("res://game/local_spirit_shop.gd")
const Cat=preload("res://game/egg_catalog.gd")
const Capt=preload("res://game/capture_system.gd")
const Audit=preload("res://game/egg_offer_audit.gd")
var checks=0;var errors=[];var tick=0;var details={}
func _initialize():call_deferred("run")
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:errors.append(label);printerr("AMOUNT1_FAIL ",label)
	return ok
func write_cfg(value:Dictionary)->void:
	var f=FileAccess.open(L.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(value));f.close()
func finish():
	print("REVIEWED_AMOUNT1_GUARD ",JSON.stringify({"passed":checks-errors.size(),"errors":errors,"details":details}));quit(0 if errors.is_empty() else 1)
func run():
	var src="";var seed="";var old_seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
		elif a.begins_with("--old-receipt="):old_seed=a.trim_prefix("--old-receipt=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-amount1-guard-") and FileAccess.file_exists(seed) and not FileAccess.file_exists(L.OVER),"private isolated testing and genuinely earned game slot"):finish();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	var wallet=W.ledger(p);var b=B.new()
	if not ck(b.open(src,"").ok and wallet.balance==1544 and wallet.earned==2524 and wallet.spent==980,"genuine 5670 + old 22 wins accelerated test reward archive"):finish();return
	var model=P.source(src,b,true);var family=F.new();tick=P.Rest.now()
	var cfg=L.cfg()
	if not ck(cfg.get("allow_ordinary")==false and cfg.get("allow_riding_reserve")==false and model.direct_rows.size()==48 and model.direct_ids().size()==48 and model.limited_reviewed.size()==39 and model.limited_rows.size()==34 and family.open(model,func():return tick),"default ordinary 48 unchanged; 39 source-only identities, 34 source-eligible opt-in, 5 held"):finish();return
	var hist={};var group={};var locked=[]
	for e in model.limited_reviewed:
		var row=model.limited_reviewed[e];var f=model.facts.get(e,{})
		hist[row.kind]=int(hist.get(row.kind,0))+1
		if model.limited_rows.has(e):group[row.kind]=int(group.get(row.kind,0))+1
		else:locked.append(row.name)
		ck(f.get("type_id")==row.type and f.get("name")==row.name and f.get("look")==row.look and model.portrait(e)!=null and family.eligible_family(e)==row.family and not model.quote_direct(p,e).ok,"current actual identity/price/face/family and default no spending: "+row.name)
	ck(hist=={"ordinary":21,"riding":15,"premium_hold":3} and group=={"ordinary":21,"riding":13} and locked.size()==5 and ["飞毯","幻翼","幻彩麒麟","嘟嘟鱼","蒸汽鸡"].all(func(n):return n in locked),"ordinary21 / riding13 of 15 / premium3 & missing mount2 held")
	details={"identities":hist,"available_when_opted_in":group,"held_out":locked}
	ck(P.DIRECT_CHOICES.all(func(e):return model.direct_rows.has(e)) and not model.offer_for("10109900").size() and model.crystal_binding!="","old native/packs and water Crystal route unchanged")
	var audit=Audit.new()
	ck(audit.init(model) and audit.counts.get("admitted")==48 and audit.counts.get("optional_source")==34 and audit.counts.get("optional_hold")==5 and not audit.rows["10101800"].buy and audit.rows["10101800"].optional.reason.contains("默认关闭"),"read-only source audit distinguishes known candidate from enabled purchase")
	if old_seed!="":
		var before=FileAccess.get_sha256(old_seed);var a=JSON.parse_string(FileAccess.get_file_as_string(old_seed)).profile
		ck(not model.ledger(a).is_empty() and model.direct_ledger(a).counts.size()==6 and FileAccess.get_sha256(old_seed)==before,"six actual prior direct receipts retained")
	var normal="10101800";var rider="10312100"
	write_cfg({"allow_ordinary":true})
	if not ck(model.direct_ids().size()==69 and model.quote_direct(p,normal).ok and not model.quote_direct(p,rider).ok,"ordinary toggle independently admits only 21"):finish();return
	ck(not model.quote_direct_batch(p,normal,2).ok and model.available_direct_batch(p,normal)==1,"default one per person and exact species; no initial quantity-two bypass")
	var stale=model.quote_direct(p,normal);write_cfg({"allow_ordinary":true,"ordinary_lifetime_cap":2})
	ck(not model.purchase_direct(p,stale).ok,"changing local lifetime policy invalidates a pending quote")
	var q2=model.quote_direct_batch(p,normal,2)
	if not ck(q2.ok and q2.total==6 and q2.optional_guard.left==2,"explicit local limit2, exact same original price 3 each"):finish();return
	var t2=model.purchase_direct_batch(p,q2)
	if not ck(t2.ok,"controlled batch candidate"):finish();return
	var pair=t2.profile;var receipt=pair[P.DIRECT_KEY].receipts
	var d=model.direct_ledger(pair)
	ck(d.counts.get(normal)==2 and receipt[str(int(wallet.count)+1)].uid!=receipt[str(int(wallet.count)+2)].uid and pair.inventory.get(normal)==2 and W.ledger(pair).balance==wallet.balance-6 and not model.quote_direct(pair,normal).ok,"two exact historical receipts, cap applies to total, wallet retained")
	write_cfg({"allow_ordinary":true,"ordinary_lifetime_cap":1})
	ck(not model.ledger(pair).is_empty() and not model.quote_direct(pair,normal).ok,"shrinking cap does not invalidate or remove already purchased eggs")
	write_cfg({"allow_riding_reserve":true})
	ck(model.direct_ids().size()==61 and model.quote_direct(p,rider).ok and not model.quote_direct(p,normal).ok,"riding reserve toggle independent, no ordinary leakage")
	write_cfg({"allow_ordinary":true,"allow_riding_reserve":true})
	if not ck(model.direct_ids().size()==82 and model.limited_rows.keys().all(func(e):return model.quote_direct(p,e).ok) and ["10312200","10414700","10414900","10102100","10312300"].all(func(e):return not model.quote_direct(p,e).ok),"34 exact original offers when both explicit switches on; five remain locked, including expensive and missing mount source"):finish();return
	var cat=Cat.new();cat.root_path=src;cat.ledger=b
	for e in [normal,"10211700",rider]:
		write_cfg({"allow_ordinary":true,"allow_riding_reserve":true})
		var source=model.limited_reviewed[e];var q=model.quote_direct(p,e);var paid=model.purchase_direct(p,q)
		if not ck(paid.ok,"one controlled genuine original price/receipt "+source.name):continue
		var a=paid.profile
		ck(a.inventory.get(e)==1 and W.ledger(a).balance==wallet.balance-3 and not model.purchase_direct(a,q).ok and not model.quote_direct(a,e).ok,"no duplicate purchase, lifetime quota tied to receipt not stock "+source.name)
		# Disable both after payment; held egg may still be incubated and collected.
		write_cfg({})
		ck(not model.ledger(a).is_empty() and not model.quote_direct(a,e).ok,"disable preserves already-paid real stock "+source.name)
		var assign=family.quote(a,source.family,e,1,"held");var placed=family.place(a,assign)
		if not ck(assign.ok and assign.total==0 and placed.ok,"hold and ordinary family timing "+source.name+" "+str(placed.get("message",""))):continue
		var profile=placed.profile;var slot=placed.slots[0];var job=profile[F.KEY].slots[slot]
		tick=int(job.due)-1
		ck(not profile.inventory.has(e) and job.due-job.started==10800 and not family.collect(profile,slot,job.id,job.pet.birth6.uid).ok,"3h per actual UID, one second early refused "+source.name)
		tick+=1;var collect=family.collect(profile,slot,job.id,job.pet.birth6.uid)
		if not ck(collect.ok,"cold candidate mature "+source.name+" "+str(collect.get("message",""))):continue
		var cold=JSON.parse_string(JSON.stringify(collect.profile));var pet=cold.pets[job.id]
		ck(pet.type_id==source.type and pet.birth6.uid==job.pet.birth6.uid and pet.total_stars==0 and W.ledger(cold).balance==wallet.balance-3 and not family.collect(cold,slot,job.id,pet.birth6.uid).ok and not model.ledger(cold).is_empty(),"original UID, no free stars, no rebill, no duplicate collection "+source.name)
		write_cfg({"allow_ordinary":true,"allow_riding_reserve":true})
		ck(not model.quote_direct(cold,e).ok,"hatched stock no longer held, old receipt still reserves lifetime quota "+source.name)
		var c=Capt.new();c.egg_catalog=cat;c.attach_profile(cold)
		ck(cat.combat_pet(pet,job.id).is_empty() and c.deploy_preview(cold,job.id).get("code")==("riding_reserve" if source.kind=="riding" else "source"),"missing actual body or explicit unimplemented riding gate; no borrowed combat actor "+source.name)
		tick=P.Rest.now()
	write_cfg({"allow_ordinary":true,"ordinary_lifetime_cap":0})
	ck(L.cfg().is_empty() and not model.quote_direct(p,normal).ok and model.quote_direct(p,"10202100").ok and not model.ledger(pair).is_empty(),"malformed optional config freezes only optional new sale, prior 48 and holdings unaffected")
	ck(FileAccess.get_sha256(seed)==sha,"genuine seed byte-identical; all flows are memory candidates")
	finish()
