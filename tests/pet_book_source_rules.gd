extends SceneTree
const B=preload("res://game/pet_book_study.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var checks=0;var bad=[]
func ck(x:bool,s:String)->bool:
	if x:checks+=1
	else:bad.append(s);push_error(s)
	return x
func done():
	print("PET_BOOK_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
		elif a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	if not ck(FileAccess.file_exists(seed) and path.is_absolute_path(),"actual source+genuine seed required"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile;var start=p.duplicate(true);var src=B.source(path)
	if not ck(src!=null and src.facts.size()==8,"eight source joins: exact shelf/item/book/rank/status/percent"):done();return
	var l=Birth.new();l.open(path);var key="starter";var u=B.N.subject(p,key,l);var gold=int(p.gold)
	if not ck(u.ok and Mall.ledger(p).get("balance",-1)>=50,"real native individual + earned wallet"):print(u);done();return
	var traits=preload("res://game/native_pet_traits.gd").new();traits.root_path=path;traits.c.root_path=path;traits.c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	var core=preload("res://game/pet_core.gd").new();core.births=l;var co=core.load_local(path,traits)
	if not ck(co.ok and core.plans.get("311900",{}).get(1,[]).has("610008701") and core.plans["311900"].get(2,[]).has("610008701"),"actual 5670 Dao table + independent mirror give Thunder Beast the exact book spell in ranks 1 and 2"):done();return
	ck(core.skills["610008701"].get("effect")=="same_book_percent" and core.skills["619708701"].get("effect")=="spd","same native ID coalesces, different fixed +200 passive is not the book")
	var count=int(p.local_spirit_shop.balance);var model=Mall.new()
	if not ck(model.prepare(path,true),"native 5670 paid mall ready"):done();return
	var b=B.new()
	for bid in ["2000017","2000019"]:
		ck(model.goods[bid].route=="pet_book" and src.facts[bid].price==25,"actual 25 debit enabled for "+bid)
		ck(not b.quote(p,key,bid,path,l).ok,"no paid book must be denied")
		var buy=model.quote(p,bid)
		if not ck(buy.ok and model.commit(p,buy.token,func(_x):return {"ok":true}).ok,"controlled real wallet+catalogue purchase in memory"):done();return
		count-=25;ck(int(Mall.ledger(p).balance)==count and int(p.inventory.get(bid,0))==1 and not B.wallet(p).is_empty(),"one signed item and exactly 25")
		var q=b.quote(p,key,bid,path,l);if not ck(q.ok,"preview actual purchased item to stable UID"):done();return
		ck(not b.commit(p,q.token,l,func(_x):return {"ok":false}).ok and p.inventory[bid]==1,"failed disk writer retains item")
		q=b.quote(p,key,bid,path,l)
		if not ck(q.ok and b.commit(p,q.token,l,func(_x):return {"ok":true}).ok,"one verified book learned"):done();return
		ck(not b.commit(p,q.token,l,func(_x):return {"ok":true}).ok and not p.inventory.has(bid) and not b.quote(p,key,bid,path,l).ok,"no duplicate skill or item and no replay")
	var c=JSON.parse_string(JSON.stringify(p));var source_pet=c.pets[key];var learned=B.learned(c,source_pet,src)
	ck(learned.ok and learned.rows.size()==2 and source_pet.birth6==start.pets[key].birth6 and p.gold==gold,"both real joins, original individual untouched")
	var v={"id":"pet1","side":"ally","source_type":source_pet.type_id,"max_hp":1001,"hp":930,"spd":103}
	B.apply_entry(v,c,key,source_pet,l,path)
	if not ck(v.get("book_passives",{}).size()==2 and v.max_hp==1101 and v.hp==1030 and v.spd==108,"actual learned HP/AGI on this native UID at battle entry; deficit preserved"):print(v);done();return
	var same={"id":"pet1","side":"ally","source_type":source_pet.type_id,"max_hp":1001,"hp":930,"spd":108,"native_shared_passives":{"6100087":{"origin":"controlled_already_applied","before":103,"after":108,"percent":5}}}
	B.apply_entry(same,c,key,source_pet,l,path);ck(same.spd==108 and same.max_hp==1101 and not same.book_passives.has("6100087"),"controlled entry with same native ID already applied does not add another 5%; distinct HP still applies")
	var snapshot=v.duplicate(true);B.apply_entry(v,c,key,source_pet,l,path);ck(v==snapshot,"no alias reuse or repeated stacking")
	var tamper=c.duplicate(true);tamper.inventory["2000017"]=1
	ck(B.wallet(tamper).is_empty(),"unsupported phantom book denied")
	var other=c.pets[key].duplicate(true);other.birth6.uid="different-individual"
	ck(not B.learned(c,other,src).ok,"same-species different born UID cannot borrow purchased learn receipt")
	ck(p.wins==start.wins and p.claimed==start.claimed and p.gold==gold and int(p.local_spirit_shop.balance)==int(start.local_spirit_shop.balance)-50,"only 50 earned spirit in controlled in-memory copy")
	done()
