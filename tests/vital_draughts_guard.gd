extends SceneTree
## Explicit copy/controlled stat fixtures, not claims of new live acquired inventory.
const V=preload("res://game/vital_draughts.gd")
const Births=preload("res://game/pet_birth_stats.gd")
var n=0
var failures=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:failures.append(msg);printerr("VITAL_GUARD_FAIL ",msg)
func put(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func _initialize():call_deferred("run")
func run():
	var src="";var old=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		elif a.begins_with("--profile="):old=a.trim_prefix("--profile=")
	if src=="" or old=="" or not FileAccess.file_exists(old):quit(2);return
	var hash=FileAccess.get_sha256(old);var raw=JSON.parse_string(FileAccess.get_file_as_string(old));var p=raw.profile
	ck(not p.has(V.KEY),"actual pre-M41 saved profile has no new optional ledger")
	var b=Births.new();b.open(src)
	var model=V.new()
	if not model.load_source(src,b):printerr(model.why);quit(2);return
	var times=[1798060800];model.clock=func():return times[0]
	var t=int(times[0]);var emit=func(_x):return {"ok":true}
	ck(model.items.size()==25 and model.current() and model.cfg.duration_seconds==1800 and not model.target(p,"pet/starter").is_empty(),"source ten and old actual own native UID; default1800")
	ck(model.target(p,"yuan").is_empty() and model.target(p,"pet/alien").is_empty(),"no forged Yuan/person/pet")
	for id in V.FACTS:
		if V.FACTS[id][1] not in V.CAPACITY_STATS:continue
		var copy=p.duplicate(true);copy.inventory[id]=1
		var q=model.quote(copy,"hero",id)
		var stable=copy.duplicate(true);ck(q.ok and not model.commit(copy,q.token,func(_c):return {"ok":false}).ok and copy==stable,"failure no count/record "+id)
		q=model.quote(copy,"hero",id)
		if not q.ok:ck(false,"quote "+id);continue
		ck(model.commit(copy,q.token,emit).ok and not copy.inventory.has(id) and not model.commit(copy,q.token,emit).ok,"actual one-use model guard "+id)
		var fixture={"side":"ally","max_hp":1000,"hp":1000,"max_mp":600,"mp":600};var start=fixture.duplicate(true)
		var records=model.active_records(copy,"hero",t)
		var fact=V.FACTS[id];var stat=fact[1];var cur=stat.trim_prefix("max_")
		V.apply_unit(fixture,records,t);V.apply_unit(fixture,records,t)
		ck(fixture[stat]==start[stat]+fact[2] and fixture[cur]==start[cur]+fact[2],"exact amount, never stacks repeated constructor "+id)
		fixture[cur]=maxi(0,int(start[cur])-17);var before=fixture[cur]
		V.expire_unit(fixture,t+1799);ck(fixture.has(V.UNIT),"still valid just before deadline")
		V.expire_unit(fixture,t+1800);V.expire_unit(fixture,t+1800)
		ck(fixture[stat]==start[stat] and fixture[cur]==before and not fixture.has(V.UNIT),"expiry exactly once, no heal to base "+id)
		var dead={"side":"ally","hp":0,"max_hp":1000,"mp":0,"max_mp":600}
		V.apply_unit(dead,records,t);V.expire_unit(dead,t+1800);ck(dead.hp==0 and dead.mp==0,"no resurrection/refill "+id)
	var adult=p.duplicate(true);adult.inventory["1100025"]=1;adult.inventory["1100029"]=1
	var q=model.quote(adult,"hero","1100025");ck(q.ok and model.commit(adult,q.token,emit).ok,"first lower controlled")
	times[0]+=10;q=model.quote(adult,"hero","1100029")
	ck(q.ok and model.commit(adult,q.token,emit).ok and adult[V.KEY].targets.hero.max_hp.item=="1100029" and adult[V.KEY].targets.hero.max_hp.until==t+1810,"higher replaces lower exactly once")
	adult.inventory["1100025"]=1;var frozen=adult.duplicate(true)
	ck(not model.quote(adult,"hero","1100025").ok and adult==frozen,"active higher blocks lower without consuming")
	adult.inventory["1100030"]=1;q=model.quote(adult,"pet/starter","1100030")
	ck(q.ok and model.commit(adult,q.token,emit).ok and model.active_records(adult,"hero",times[0]).size()==1 and model.active_records(adult,"pet/starter",times[0]).get("max_mp",{}).get("amount")==150,"permanent birth UID separate HP and MP owners")
	var duplicate=adult.duplicate(true);duplicate.pets.copy=duplicate.pets.starter.duplicate(true)
	ck(model.target(duplicate,"pet/starter").is_empty(),"same birth UID in another pet cannot be selected")
	var different=adult.duplicate(true);different[V.KEY].owner.name="different"
	ck(model.ledger(different,times[0]).is_empty() and model.battle_snapshot(different).is_empty(),"other owner record rejected")
	var invalid=adult.duplicate(true);invalid[V.KEY].targets.hero.max_hp.until+=1800
	ck(model.ledger(invalid,times[0]).is_empty(),"tampered stored duration cannot apply")
	times[0]=t-1;ck(model.battle_snapshot(adult).is_empty() and not model.quote(adult,"hero","1100025").ok,"backward local clock fails closed")
	times[0]=t+11
	put(V.LOCAL,'{"duration_seconds":2}')
	var shorter=V.new();shorter.load_source(src,b);shorter.clock=model.clock
	ck(shorter.active_records(adult,"hero",times[0]).max_hp.until==t+1810,"future duration edits do not restart or truncate consumed record")
	adult.inventory["1100031"]=1;q=shorter.quote(adult,"hero","1100031")
	ck(q.ok and shorter.commit(adult,q.token,emit).ok and adult[V.KEY].targets.hero.max_mp.until==t+13,"later actual guard quote uses new chosen duration only")
	var guard_root=DirAccess.create_temp("kx-vitals-source-");guard_root.make_dir_recursive("ini/sdb_tsv")
	var text=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"));var file=guard_root.get_current_dir().path_join("ini/sdb_tsv/ItemType.tsv")
	put(file,text)
	var other=V.new();other.load_source(guard_root.get_current_dir(),b);other.clock=model.clock
	var src_case=p.duplicate(true);src_case.inventory["1100025"]=1;q=other.quote(src_case,"hero","1100025");var untouched=src_case.duplicate(true)
	var changed=[]
	for line in text.split("\n"):changed.append(line.replace("增加300点的hp上限","增加301点的hp上限") if line.begins_with("1100025\t") else line)
	put(file,"\n".join(changed))
	ck(q.ok and not other.commit(src_case,q.token,emit).ok and src_case==untouched,"source changed after confirmation cannot consume")
	ck(other.load_source(guard_root.get_current_dir(),b) and other.items.size()==24 and not other.items.has("1100025"),"incompatible source effect disabled independently")
	put(V.LOCAL,'{"duration_seconds":1801}')
	ck(not model.load_source(src,b),"unsafe duration override rejected")
	ck(FileAccess.get_sha256(old)==hash,"actual old QA file read-only")
	print("VITAL_DRAUGHTS_GUARD ",JSON.stringify({"checks":n,"failures":failures,"old_profile_sha256":hash}));quit(0 if failures.is_empty() else 1)
