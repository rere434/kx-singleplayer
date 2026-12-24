extends SceneTree
## Actual private original data and read-only earned save, with non-persistent
## operations. No actual shop payment or battle is performed by this guard.
const P=preload("res://game/egg_package.gd")
const B=preload("res://game/pet_birth_stats.gd")
const R=preload("res://game/reviewed_dedicated_egg_links.gd")
const F=preload("res://game/family_incubator.gd")
const W=preload("res://game/local_spirit_shop.gd")
const A=preload("res://game/pet_arts.gd")
const Cat=preload("res://game/egg_catalog.gd")
const C=preload("res://game/capture_system.gd")
const Monkey=preload("res://game/ascension_monkey_reward.gd")
var issues=[];var count=0;var ticks=0;var details={}
func _initialize():call_deferred("run")
func ck(ok:bool,s:String)->bool:
	count+=1
	if not ok:issues.append(s);printerr("REVIEW_FAIL ",s)
	return ok
func finish():
	print("REVIEWED_DEDICATED_EGGS ",JSON.stringify({"passed":count-issues.size(),"errors":issues,"details":details}));quit(0 if issues.is_empty() else 1)
func run():
	var src="";var seed="";var old_seed="";var official="";var explicit_fixture=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		elif arg.begins_with("--seed="):seed=arg.trim_prefix("--seed=")
		elif arg.begins_with("--old-receipt="):old_seed=arg.trim_prefix("--old-receipt=")
		elif arg.begins_with("--official="):official=arg.trim_prefix("--official=")
		elif arg.begins_with("--explicit-fixture="):explicit_fixture=arg.trim_prefix("--explicit-fixture=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-reviewed-egg-") and FileAccess.file_exists(seed),"isolated and existing earned seed"):finish();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	var births=B.new();if not ck(births.open(src,"").ok,"real 5670 parsed"):finish();return
	var model=P.source(src,births,true)
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(R.MANIFEST));var frozen=manifest.rows
	var wallet=W.ledger(p)
	if not ck(frozen.size()==16 and wallet.balance==1544 and wallet.earned==2524 and wallet.spent==980 and model.direct_rows.size()==48 and not model.ledger(p).is_empty(),"16 new identities & 22-win genuinely earned wallet (independent accelerated test rewards), original purchase ledger valid"):finish();return
	var service=F.new();ticks=P.Rest.now()
	if not ck(service.open(model,func():return ticks),"four-family actual proof"):finish();return
	var expected={};var prices={};var classifiers={}
	for e in frozen:
		var rev=frozen[e];var fact=model.facts.get(e,{});var quote=model.quote_direct(p,e)
		ck(model.reviewed_links.get(e)==rev and fact.get("type_id")==rev.type and fact.get("name")==rev.name and fact.get("look")==rev.look and model.egg_for_type(rev.type)==e and model.portrait(e)!=null and quote.ok and quote.price==int(fact.raw_emoney) and service.eligible_family(e)==rev.family,"actual two-price/item/name/bounds/portrait and family "+rev.name)
		expected[rev.name]=rev.type;prices[rev.name]=quote.get("price",-1);classifiers[rev.family]=int(classifiers.get(rev.family,0))+1
	details={"new":expected,"price":prices,"families":classifiers,"representatives":[]}
	ck(not model.direct_rows.has("10109900") and model.facts.has("10109900") and model.crystal_binding!="","water crystal not a second dedicated purchase")
	var locked=["10101800","10102000","10102100","10102200","10102400","10102500","10102600","10102700","10102800","10102900","10211700","10211800","10212000","10212100","10212200","10212300","10212400","10212500","10212600","10212700","10212800","10311800","10312100","10312200","10312300","10312400","10404100","10413000","10413300","10413400","10413600","10413700","10413900","10414000","10414300","10414600","10414700","10414800","10414900"]
	ck(locked.size()==39 and locked.all(func(e):return not model.direct_rows.has(e) and not model.quote_direct(p,e).ok),"all 39 otherwise reviewed flag1 remain locked")
	ck(P.DIRECT_CHOICES.all(func(e):return model.direct_rows.has(e)),"all existing manually verified direct routes still present")
	var db=P.DB.new();db.root_path=src;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var txt=func(rel:String):
		var raw=P.Role._read(db,rel,2<<20);return db._decode(raw,db._utf8_probe(raw))
	var syn=txt.call("ini/SynPetEgg.ini");var buy=txt.call("ini/BuyEggType.ini");var trade=txt.call("ini/PetBuyPriceInfo.dat")
	var r=R.new();var monkey="10211300";var review=frozen[monkey]
	ck(r.prepare(births,syn,buy,trade).size()==16,"fresh independent review check")
	ck(r.prepare(births,"",buy,trade).is_empty() and r.prepare(births,"junk",buy,trade).is_empty(),"absent or unrecognizable workshop file cannot imply absence of link")
	ck(not r.prepare(births,syn,buy+"\n孙悟空 10999999 2",trade).has(monkey),"ambiguous duplicate purchase name denied")
	ck(not r.prepare(births,syn,buy,trade+"\n211300 孙悟空 1 1 1").has(monkey),"duplicate independent species trade denied")
	ck(not r.prepare(births,syn+"\n211300\t1\t150\t10999999",buy,trade).has(monkey),"contradictory real species bridge denied")
	ck(r.prepare(births,syn+"\n211300\t1\t150\t10211300",buy,trade).has(monkey),"later identical real workshop link can retain reviewed proof")
	ck(r.prepare(births,syn+"\n211300\tbroken\t150\t10211300",buy,trade).is_empty(),"malformed workshop cannot bypass")
	var broken=manifest.duplicate(true);broken.rows[monkey].bounds_proof="0".repeat(64)
	ck(not r.prepare(births,syn,buy,trade,broken).has(monkey),"incorrect endpoint digest cannot admit same-name pet")
	broken=manifest.duplicate(true);broken.rows[monkey].pid=frozen["10202100"].pid
	ck(r.prepare(births,syn,buy,trade,broken).is_empty(),"duplicate official PID rejected")
	if official!="":
		var current=B.new()
		ck(current.open(src,official).ok and r.prepare(current,syn,buy,trade).size()==16 and r.catalog.valid,"actual locally imported official index corroborates all 16 semantics")
		var imported_hash=FileAccess.get_sha256(official);var j=JSON.parse_string(FileAccess.get_file_as_string(official))
		var local="user://changed-review.json";var out=FileAccess.open(local,FileAccess.WRITE);out.store_string(JSON.stringify(j));out.close()
		var bb=B.new();bb.open(src,local);var prev=R.new()
		ck(prev.prepare(bb,syn,buy,trade).size()==16 and prev.current(true),"valid private local catalogue copy checked")
		for q0 in j.pets:
			if q0.name=="孙悟空":q0.initial.hp.max=int(q0.initial.hp.max)+1
		out=FileAccess.open(local,FileAccess.WRITE);out.store_string(JSON.stringify(j));out.close()
		ck(not prev.current(true) and not prev.prepare(bb,syn,buy,trade).has(monkey) and FileAccess.get_sha256(official)==imported_hash,"live official endpoint change invalidates review with original index untouched")
	if old_seed!="":
		var old_hash=FileAccess.get_sha256(old_seed);var old=JSON.parse_string(FileAccess.get_file_as_string(old_seed)).profile
		ck(not model.ledger(old).is_empty() and not model.direct_ledger(old).is_empty() and old.has(P.DIRECT_KEY) and FileAccess.get_sha256(old_seed)==old_hash,"cold genuine older purchase receipts remain valid unchanged")
	# One representative from each original family, independent clones of same
	# legitimate wallet; only monkey has actual complete sample body.
	var cat=Cat.new();cat.root_path=src;cat.ledger=births;var arts=A.new();arts.load_local(src)
	for e in ["10111300",monkey,"10300900","10401100"]:
		var row=frozen[e];var q=model.quote_direct(p,e);var paid=model.purchase_direct(p,q)
		if not ck(paid.ok,"controlled original item debit "+row.name):continue
		var a=paid.profile
		ck(W.ledger(a).balance==wallet.balance-q.price and a.inventory.get(e)==1 and a.gold==p.gold and a.pets==p.pets and not model.purchase_direct(a,q).ok,"one receipt, exact original price, no gifted pet, stale quote refused "+row.name)
		var h=service.quote(a,row.family,e,1,"held")
		var placed=service.place(a,h)
		if not ck(h.ok and h.total==0 and placed.ok,"actual family incubation, no second payment "+row.name+": "+str(placed.get("message",""))):continue
		var before=placed.profile;var slot=placed.slots[0];var job=before[F.KEY].slots[slot];var uid=job.pet.birth6.uid
		ck(not before.inventory.has(e) and job.pet.type_id==row.type and job.pet.birth6.source.used_bounds==births.rows[row.type].local_bounds and job.due-job.started==10800 and W.ledger(before).balance==wallet.balance-q.price,"true native egg receipt and individual 12 endpoints, 3h, no extra debit "+row.name)
		ticks=job.due-1;ck(not service.collect(before,slot,job.id,uid).ok,"one second early blocked "+row.name)
		ticks+=1;var result=service.collect(before,slot,job.id,uid)
		if not ck(result.ok,"mature actual source-born "+row.name+": "+str(result.get("message",""))):continue
		var cold=JSON.parse_string(JSON.stringify(result.profile));var pet=cold.pets[job.id]
		ck(pet.birth6.uid==uid and pet.type_id==row.type and service.state(cold).slots.is_empty() and not service.collect(cold,slot,job.id,uid).ok and not model.ledger(cold).is_empty() and W.ledger(cold).balance==wallet.balance-q.price,"cold candidate conserves stock/receipt/UID, double claim denied "+row.name)
		var capture=C.new();capture.egg_catalog=cat;capture.attach_profile(cold)
		for id in cold.pets:
			if cold.pets[id].deployed:capture.recall(cold,id)
		var combat=cat.combat_pet(pet,job.id)
		if e==monkey:
			if explicit_fixture!="":
				var b2=B.new()
				var other=P.new()
				var source_ok=b2.open(explicit_fixture,"").ok and other.prepare(explicit_fixture,b2)
				var same=other.direct_rows.get(e,{})
				ck(source_ok and same.get("binding")==JSON.stringify([["孙悟空",e,str(q.price)],model.facts[e].fingerprint,["211300","1","150","10211300"]]).sha256_text() and same.get("aliases",[]).has(q.binding) and not other.direct_ledger(a).is_empty(),"actual copied original source with exact added workshop pair keeps pre-existing reviewed receipt")
			ck(not combat.is_empty() and combat.source_type==row.type and combat.source_appearance=="monster_443" and combat.skills.is_empty() and pet.total_stars==0 and not Monkey.record_matches(cold,pet,src) and not arts.offer(cold,job.id,births).ok and capture.deploy(cold,job.id).ok,"real original 443 C3/DDS/actions, same paid UID, no god art or ascension reward")
		else:
			ck(combat.is_empty() and capture.deploy_preview(cold,job.id).get("code")=="source" and not pet.deployed,"no substitute body, reserve only while missing real art "+row.name)
		details.representatives.append({"name":row.name,"price":q.price,"incubation_seconds":job.due-job.started,"body_verified":not combat.is_empty(),"separate_uid":uid.begins_with("egg-")})
		ticks=P.Rest.now()
	ck(FileAccess.get_sha256(seed)==sha,"original earned slot byte identical, no real payment or progress")
	finish()
