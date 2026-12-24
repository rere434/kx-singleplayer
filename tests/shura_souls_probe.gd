extends SceneTree
const Soul=preload("res://game/shura_souls.gd")
const Office=preload("res://game/pet_offices.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Role=preload("res://game/role_creation.gd")
var passed=0
var fails=[]
func ck(ok:bool,msg:String)->bool:
	if ok:passed+=1
	else:fails.append(msg)
	return ok
func finish():
	print("SHURA_SOULS_PROBE ",JSON.stringify({"passed":passed,"failed":fails,"scope":"actual source/cap and controlled transactions; actual earned host separate"}));quit(0 if fails.is_empty() else 1)
func _initialize():
	var src=OS.get_cmdline_user_args()[0];var s=Soul.source(src);var b=Birth.new();b.open(src);var offices=Office.new();var cfg=Office.cfg()
	if not ck(not s.is_empty() and s.npc=="4790" and s.domain=="3020" and s.cell==[96,89],"actual original NPC and text anchors"):finish();return
	if not ck(offices.load_original(src,b) and offices.admitted.has("113"),"actual exact native species, school and source rows"):finish();return
	for tuple in [[0,0,300],[1,200,360],[10,2000,900],[20,4000,1800],[50,10000,7800],[70,16000,28800],[90,16000,28800]]:
		var e=offices.effect("113",{"type":"301800","stars":tuple[0]},cfg)
		ck(e.soul_bp==tuple[1] and e.soul_cap==tuple[2],"real source anchor "+str(tuple))
	ck(Soul.gain_for(0,300,2,10,0)==20 and Soul.gain_for(290,300,2,10,2000)==10 and Soul.gain_for(300,200,2,10,16000)==0,"actual cap and percentage cannot destroy excess")
	var res={"units":[{"id":"enemy1","side":"enemy","hp":0,"source_type":"301800","source_appearance":"monster_534","source_pet_id":"","original_monster_target":true},{"id":"enemy2","side":"enemy","hp":100,"source_type":"301800","source_appearance":"monster_534","source_pet_id":"","original_monster_target":true},{"id":"enemy3","side":"enemy","hp":0,"source_type":"301800","source_appearance":"monster_534","source_pet_id":"","original_monster_target":false},{"id":"enemy1","side":"enemy","hp":0,"source_type":"301800","source_appearance":"monster_534","source_pet_id":"","original_monster_target":true},{"id":"hero1","side":"ally","hp":99,"source_type":"owner","source_appearance":"player_0001"}]}
	ck(Soul.killed_count(res)==1 and Soul.voluntary_owner_present(res),"only true dead distinct original enemies, owner body present")
	res.units[-1].source_type="yuan";ck(not Soul.voluntary_owner_present(res),"alternate body cannot acquire owner souls")
	var p={"level":33,"xp":0,"gold":72,"inventory":{},"pets":{},"wins":1,"claimed":["fixture"],"created_role":{"version":1,"name":"修罗源探","leader":0,"avatar":"player_0001","school_id":3,"starter_type":"301800","opening_mode":"adventure"}}
	var v={"level_xp":40};var world={"logical_arrival":"3020","cell":[96,89]}
	ck(Soul.ledger(p).balance==0 and not Soul.exchange(p,world,src,v).ok,"no generated starting balance")
	# Negative/transaction-only isolated ledger fixture, not a real save.
	var l=Soul.ledger(p);l.balance=20;l.earned=20;l.last_battle="fixture-only";p[Soul.KEY]=l
	var q=Soul.exchange(p,world,src,v);var before=p.duplicate(true)
	ck(q.ok and q.near and q.after[Soul.KEY].balance==0 and q.after[Soul.KEY].redeemed==20 and q.after.level==34 and q.after.gold==72,"all accepted balance into owner XP")
	ck(not Soul.commit_exchange(p,world,src,v,q,func(_x):return {"ok":false}).ok and p==before,"write failure leaves exact ledger and XP")
	ck(Soul.commit_exchange(p,world,src,v,q,func(_x):return {"ok":true}).ok and not Soul.commit_exchange(p,world,src,v,q,func(_x):return {"ok":true}).ok,"valid one-shot real transaction API, no repeat")
	var old=before.duplicate(true);old[Soul.KEY].balance+=1;ck(Soul.ledger(old).is_empty(),"balance cannot diverge from earned and redeemed")
	old=before.duplicate(true);old.level=250;ck(not Soul.exchange(old,world,src,v).ok,"owner level cap")
	var f=FileAccess.open(Soul.LOCAL,FileAccess.WRITE);f.store_string('{"local_exchange_fallback":false}');f.close()
	ck(not Soul.exchange(before,{"logical_arrival":"1000","cell":[96,89]},src,v).ok and Soul.exchange(before,world,src,v).ok,"strict original-area alternative")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Soul.LOCAL))
	finish()
