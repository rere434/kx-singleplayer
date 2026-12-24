extends SceneTree
# Replays actual historical receipts in memory, never alters profiles or asserts a new host victory.
const H=preload("res://game/pet_hygiene.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Journal=preload("res://game/pet_journal.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1;if not ok:errors.append(msg);printerr("HYGIENE_STAGE_FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	var paths={}
	for arg in OS.get_cmdline_user_args():paths[arg.get_slice("=",0)]=arg.get_slice("=",1)
	if not paths.has("--source") or not paths.has("--before") or not paths.has("--after"):quit(2);return
	var source=paths["--source"];var old=JSON.parse_string(FileAccess.get_file_as_string(paths["--before"])).profile;var fresh=JSON.parse_string(FileAccess.get_file_as_string(paths["--after"])).profile
	var birth=Birth.new();var ready=birth.open(source,"")
	var uid=old.pets.starter.birth6.uid;var key="starter";var battle=str(fresh.claimed.back())
	ck(ready.ok and old.pets.starter.birth6.uid==fresh.pets.starter.birth6.uid and int(fresh[Journal.KEY].individuals[uid].wins)==int(old[Journal.KEY].individuals[uid].wins)+1 and not battle in old.claimed,"historical actual new reward receipt from a separate previous real host")
	var snap={"result":"win","battle_id":battle,"units":[{"id":"pet1","side":"ally","source_pet_id":key,"source_type":fresh.pets[key].type_id}]}
	var after=fresh.duplicate(true)
	ck(H.stage(old,after,snap,source,birth,true)==1 and H.observe(after.pets[key]).value==400 and after.pets[key][H.FIELD].events==1 and int(after.pets[key][H.FIELD].last_journal)==2,"candidate probe actual journal+UID: production default400, only new event")
	ck(not old.pets[key].has(H.FIELD) and not fresh.pets[key].has(H.FIELD),"original past saved profiles untouched")
	var again=after.duplicate(true)
	ck(H.stage(after,again,snap,source,birth,true)==0 and again==after,"same actual claim cannot increment twice")
	again=fresh.duplicate(true)
	ck(H.stage(old,again,snap,source,birth,false)==0 and again==fresh,"practice/bound/excluded route no activity")
	again=fresh.duplicate(true);again[Journal.KEY].individuals[uid].wins=old[Journal.KEY].individuals[uid].wins
	var b=again.duplicate(true);ck(H.stage(old,again,snap,source,birth,true)==0 and again==b,"no actual new individual journal means no activity")
	again=fresh.duplicate(true);again.pets[key].birth6.uid="corrupt-other-uid";b=again.duplicate(true)
	ck(H.stage(old,again,snap,source,birth,true)==0 and again==b,"identity mismatch does not create dirt")
	var corrupt=after.pets[key].duplicate(true);corrupt[H.FIELD].dirty=999
	ck(not H.observe(corrupt).ok,"inconsistent local dirty balance fails closed")
	corrupt=after.pets[key].duplicate(true);corrupt[H.FIELD].uid="other"
	ck(not H.observe(corrupt).ok,"wrong UID fails closed")
	var service=H.new();ck(service.load_source(source,birth),"actual item source verified")
	ck(not service.check(after,key,"1100011").ok,"no held item: reject actual cleaning")
	# Isolated negative/transaction probe only; no claim this item was earned here.
	var fixture=after.duplicate(true);fixture.inventory["1100011"]=1
	var q=service.quote(fixture,key,"1100011")
	var before=fixture.duplicate(true);ck(q.ok and not service.commit(fixture,q.token,func(_p):return {"ok":false}).ok and fixture==before,"writer rejection preserves ingredient and dirt")
	q=service.quote(fixture,key,"1100011");ck(q.ok and service.commit(fixture,q.token,func(_p):return {"ok":true}).ok and H.observe(fixture.pets[key]).value==0 and not fixture.inventory.has("1100011"),"isolated candidate consume clamps to zero, never adds dirt")
	fixture.inventory["1100011"]=1
	ck(not service.quote(fixture,key,"1100011").ok and fixture.inventory["1100011"]==1,"zero dirty with real-shaped held item refuses waste")
	ck(H.observe(fixture.pets[key]).known and fixture.pets[key].birth6==after.pets[key].birth6,"birth identity unchanged")
	print("PET_HYGIENE_STAGE_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
