extends "res://tests/pet_book_source_rules.gd"
const Award=preload("res://game/pet_skill_achievements.gd")
const NEW=["2000079","2000071","2000072"]
const ATTR=["max_mp","atk","def"]
const MAGIC=["6101084","6100085","6100086"]
const COST=[25,70,70]
func done():
	print("PET_COMBAT_MANUALS_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
		elif a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	var raw=FileAccess.get_file_as_bytes(seed)
	if not ck(not raw.is_empty(),"genuine seed required"):done();return
	var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var before=p.duplicate(true);var k="starter";var uid=p.pets[k].birth6.uid;var src=B.source(path);var b=B.new()
	if not ck(src!=null and src.facts.size()==8,"eight original join chains including three new manuals"):print(src.facts if src!=null else {});done();return
	var award=Award.new();var m=Mall.new();var l=Birth.new();l.open(path)
	if not ck(m.prepare(path,true) and award.prepare(path) and award.rows.size()==4 and B.N.subject(p,k,l).ok and Mall.ledger(p).balance==1544,"M76 true earned clone / exact pet / originals 66–69"):done();return
	var balance=1544
	for idx in 3:
		var id=NEW[idx];var sid=MAGIC[idx];var cost=COST[idx];var r=src.facts[id]
		if not ck(r.skill==sid and r.attr==ATTR[idx] and r.price==cost and m.goods[id].route=="pet_book","original sku, target, price "+id):done();return
		ck(not b.quote(p,k,id,path,l).ok,"cannot learn unowned "+id)
		var q=m.quote(p,id);if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok,"in-memory original purchased goods with legal wallet"):done();return
		balance-=cost;ck(Mall.ledger(p).balance==balance and p.inventory.get(id)==1,"one item and exact debit")
		var st=b.quote(p,k,id,path,l);if not ck(st.ok and b.commit(p,st.token,l,func(_x):return {"ok":true}).ok,"one legal learned book"):done();return
		ck(not b.quote(p,k,id,path,l).ok and not p.inventory.has(id),"spent book cannot be spent twice")
	var u={"id":"pet1","side":"ally","source_type":p.pets[k].type_id,"max_mp":130,"mp":67,"atk":117,"def":53};B.apply_entry(u,p,k,p.pets[k],l,path)
	ck(u.max_mp==137 and u.mp==67 and u.atk==129 and u.def==58 and u.book_passives.size()==3,"entry percentage, explicit rounding, wounded mana never restored")
	ck(u.book_passives["6101084"].current_mp==67 and u.book_passives["6101084"].policy=="keep_current","default policy explicit, not similarly named 6100084")
	var keep=u.duplicate(true);B.apply_entry(u,p,k,p.pets[k],l,path);ck(u==keep,"enter only once")
	for i in 3:
		var a=NEW[i];var sid=MAGIC[i];var blocked={"id":"pet1","side":"ally","source_type":p.pets[k].type_id,"max_mp":130,"mp":0,"atk":117,"def":53,"native_shared_passives":{sid:{"origin":"controlled"}}}
		B.apply_entry(blocked,p,k,p.pets[k],l,path);ck(not blocked.book_passives.has(sid) and blocked.mp==0 and blocked[ATTR[i]]==[130,117,53][i],"same native ID not counted twice and depleted mana stays 0 "+a)
	var ids=award.rows.values().map(func(v):return v.skill)
	ck(not ids.has("6101084") and not ids.has("6100084") and not src.facts.values().any(func(v):return v.skill=="6100084"),"MP has no reward row or similarly named wrong spell")
	for id in ["68","69"]:
		var v=award.inspect(p,k,id,l);ck(v.ok and v.learned and not v.ready and v.pet_level==12,"real level is short, no low-level award")
	var f=p.duplicate(true);f.pets[k].level=100 # Explicitly isolated rule fixture; NOT game evidence.
	for id in ["68","69"]:
		var v=award.preview(f,k,id,l);if not ck(v.ok and award.submit(f,v.token,l,func(_x):return {"ok":true}).ok,"controlled 100-level earned skill is eligible: "+id):print(v);done();return
		ck(not award.preview(f,k,id,l).ok,"one claim")
	ck(award.reserve(f.pets[k]).points==2 and f.pets[k].birth6==before.pets[k].birth6 and uid==f.pets[k].birth6.uid and p.pets[k].level==12 and not p.pets[k].has(Award.FIELD),"earned points separate, no effect on real low pet")
	ck(FileAccess.get_file_as_bytes(seed)==raw and p.local_spirit_shop.balance==1379 and p.wins==before.wins,"real source bytes untouched, simulated purchases total 165")
	done()
