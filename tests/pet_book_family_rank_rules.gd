extends "res://tests/pet_book_source_rules.gd"
const G=preload("res://game/pet_book_ranks.gd")
const Up=preload("res://game/pet_book_upgrade.gd")
func done():
	print("PET_FAMILY_RANK_GUARDS ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	var raw=FileAccess.get_file_as_bytes(seed);if not ck(not raw.is_empty(),"prior genuine paid health II save required"):done();return
	var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var k="starter";var pet=p.pets[k];var uid=pet.birth6.uid;var s=B.source(path)
	var e=G.Family.sources(s);var l=Birth.new();l.open(path);var m=Mall.new();var up=Up.new();var study=B.new()
	if not ck(e.size()==4 and G.source(s).stages.size()==9 and m.prepare(path) and int(Mall.ledger(p).balance)>=1200,"real raw four families, existing five original study routes and genuine earned wallet"):done();return
	var write=func(_x):return {"ok":true}
	var ids=["2000071","2000072","2000079","2000019"];var original=p.duplicate(true);var old_uses=p[G.KEY].used.duplicate(true);var known=G.wallet(p,s)
	ck(G.progress(known,uid,G.SKU).rank==2 and known.families.is_empty() and old_uses.size()>=1 and not old_uses.back().has("book"),"older paid health format accepted as-is without rewriting")
	var nm=G.Family.settings();ck(nm.size()==9 and nm.attack_base==200 and nm.defense_increment==200,"independent local defaults; no automatic raw 500 = 50%")
	var total=0
	for sku in ids:
		var meta=e[sku];var ref=G.Family.VALUES[sku];var base=str(s.facts[sku].skill)
		if not ck(meta.size()==9 and meta[2].value==ref[1] and meta[9].value==ref[8] and meta[2].id=="62"+base.substr(2),"independent original 9-rank source bindings "+sku):done();return
		ck(meta[1].raw_rate==(500 if sku=="2000072" else 200),"actual untranslated raw first rank, NOT a verified denominator")
		if sku=="2000019":
			var qc=m.quote(p,sku);var ok=qc.ok and m.commit(p,qc.token,write).ok
			if not ck(ok,"in-memory genuine funds buy fourth previously unlearned book"):done();return
			qc=study.quote(p,k,sku,path,l);if not ck(qc.ok and study.commit(p,qc.token,l,write).ok,"separate agility L1 receipt"):done();return
		var v=up.inspect(p,k,sku,path,l);var initial=v.rank;var paid=0
		ck(v.rank==1 and v.fails==0 and v.chance==200 and v.pct==ref[0],"each new type starts independently of prior real health failures "+sku)
		while v.rank==1 and paid<5:
			var q=m.quote(p,G.MAT[0]);if not ck(q.ok and m.commit(p,q.token,write).ok,"valid ordinary material purchase"):done();return
			var material=Mall.ledger(p).purchase.uid;var before=p.duplicate(true)
			q=up.quote(p,k,sku,path,l);if not ck(q.ok and p==before,"unpaid preview names selected known spell"):done();return
			var r=up.commit(p,q.token,l,write)
			if not ck(r.ok and r.attempt.book==sku and r.attempt.coupon==material and r.attempt.learn==p.pets[k][B.MARK][sku] and r.attempt.uid==uid and r.attempt.failures==paid and not p.inventory.has(G.MAT[0]),"one physical item, exact family, same previously paid study UID"):done();return
			paid+=1;v=up.inspect(p,k,sku,path,l)
		if not ck(v.rank==2 and not v.available and not v.enabled_tier and G.rank_effect(p,uid,s,sku).id==meta[2].id,"rank II; no paid III even if health config opens later"):done();return
		total+=paid
	var c=JSON.parse_string(JSON.stringify(p));var state=G.wallet(c,s);if not ck(not state.is_empty() and state.families.size()==4 and state.used.size()==old_uses.size()+total,"all four families restore while older v1 health entries remain valid"):done();return
	var f={"id":"pet1","side":"ally","source_type":p.pets[k].type_id,"max_hp":1000,"hp":630,"max_mp":1000,"mp":0,"atk":500,"def":400,"spd":100}
	B.apply_entry(f,c,k,c.pets[k],l,path);ck(f.max_hp==1120 and f.hp==750 and f.max_mp==1070 and f.mp==0 and f.atk==560 and f.def==448 and f.spd==107 and f.book_passives.size()==5,"actual consumer receives five distinct rank II percentages, no free MP")
	var frozen=f.duplicate(true);B.apply_entry(f,c,k,c.pets[k],l,path);ck(f==frozen,"no second application or second native spell")
	ck(not f.book_passives.has("6100084") and f.book_passives["6101084"].uid==uid,"unrelated same-name native MP ID excluded")
	var corrupt=c.duplicate(true);corrupt[G.KEY].used.back().book="2000072";ck(G.wallet(corrupt,s).is_empty() or corrupt==c,"old coupon cannot be moved between skills")
	corrupt=c.duplicate(true);corrupt[G.KEY].used.back().erase("book");ck(G.wallet(corrupt,s).is_empty(),"new record cannot masquerade as old paid health")
	ck(c[G.KEY].used.slice(0,old_uses.size())==old_uses and c.pets[k].birth6==original.pets[k].birth6 and Mall.ledger(c).spent==Mall.ledger(original).spent+25+48*total and FileAccess.get_file_as_bytes(seed)==raw,"old receipts byte-equivalent in structure, total cost, no source-slot mutation")
	done()
