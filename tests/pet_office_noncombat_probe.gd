extends SceneTree
const Office=preload("res://game/pet_offices.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Bonus=preload("res://game/office_transaction_bonus.gd")
const Body=preload("res://game/body_expball.gd")
const Feed=preload("res://game/pet_feed.gd")
const Alchemy=preload("res://game/alchemy.gd")
# Only a controlled source-value injection; does not create a real pet, assign
# an office, edit an existing save or pretend that these rare bodies hatched.
class Controlled:
	extends "res://game/office_transaction_bonus.gd"
	var permitted=true
	var source_table
	var stars=20
	func proof(_root:String,_p:Dictionary,id:String,_ledger=null)->Dictionary:
		if not permitted:return {}
		var species="200300" if id=="101" else "403000"
		var e=source_table.effect(id,{"type":species,"stars":stars},Office.cfg())
		e.uid="controlled-source-fixture";return e
var n=0
var fails=[]
func ck(ok:bool,why:String):
	n+=1
	if not ok:fails.append(why)
func put(path:String,d:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func _initialize():
	var src=OS.get_cmdline_user_args()[0];var b=Birth.new();b.open(src)
	var service=Office.new()
	if not service.load_original(src,b) or not service.admitted.has("101") or not service.admitted.has("105"):ck(false,"exact source admission "+str(service.admitted));finish();return
	var cfg=Office.cfg();var raw=cfg.duplicate();raw.general_extended_source=true
	for sid in ["200300","200800"]:
		for pair in [[0,0],[1,50],[20,1000],[60,3500],[70,4500],[100,4500]]:
			ck(service.effect("101",{"type":sid,"stars":pair[0]},cfg).ball_return_bp==pair[1],"default real return percent "+sid+"/"+str(pair[0]))
		ck(service.effect("101",{"type":sid,"stars":100},raw).ball_return_bp==6000,"explicit raw extension")
	for pair in [[0,1],[1,1],[10,2],[20,3],[80,9],[90,9]]:
		ck(service.effect("105",{"type":"403000","stars":pair[0]},cfg).herb_quality==pair[1],"original herb band "+str(pair))
	ck(service.effect("105",{"type":"403000","stars":90},raw).herb_quality==10,"explicit raw 10 tail")
	var controlled=Controlled.new();controlled.source_table=service
	var p={"gold":500,"level":30,"xp":0,"inventory":{Feed.BALL:3},"wins":20,"claimed":[],"created_role":{"version":1,"name":"校验人","leader":0,"avatar":"player_0001","school_id":1,"starter_type":"402700","opening_mode":"adventure"},"pets":{}}
	ck(Bonus.new().sphere(src,p,"hero",80).is_empty() and Bonus.new().proof(src,p,"105").is_empty(),"no real appointment gives no return")
	ck(controlled.sphere(src,p,"hero",80).extra==8 and controlled.sphere(src,p,"breeder",80).extra==8 and controlled.sphere(src,p,"yuan",80).is_empty() and controlled.sphere(src,p,"pet",80).is_empty(),"one target default local scope")
	var body=Body.new();ck(body.setup(src,{"level_xp":40},func():return "2026-12-24"),"real sphere source and local cap")
	body.office=controlled
	var q=body.check(p,"person","use")
	ck(q.ok and q.added==88 and q.office_return.basis==80 and q.office_return.extra==8 and q.after.inventory[Feed.BALL]==2 and q.after[Body.KEY].human==1 and q.after.gold==p.gold,"ordinary sphere same actual recipient calculation, no extra sphere or fee")
	var quote=body.quote(p,"person","use");var before=p.duplicate(true)
	controlled.permitted=false
	ck(not body.commit(p,quote.token,func(_x):return {"ok":true}).ok and p==before,"remove accepted proof after confirmation refuses use")
	controlled.permitted=true;quote=body.quote(p,"person","use")
	ck(not body.commit(p,quote.token,func(_x):return {"ok":false}).ok and p==before,"failed atomic sphere write changes nothing")
	quote=body.quote(p,"person","use")
	ck(body.commit(p,quote.token,func(_x):return {"ok":true}).ok and p.inventory[Feed.BALL]==2 and p.level==32 and p.xp==8 and p[Body.KEY].human==1,"one real growth path, one ordinary ball")
	p.level=129;p.xp=30
	q=body.check(p,"person","use")
	ck(q.ok and q.added==10 and q.office_return.extra==0 and q.after.level==130,"base only can fill cap; no wasted extra XP or item")
	put(Office.LOCAL,{"ball_return_scope":"selected"})
	ck(controlled.sphere(src,p,"yuan",80).extra==8 and controlled.sphere(src,p,"pet",80).extra==8,"explicit selected target scope, not transferred to other bodies")
	var feed=Feed.new();feed.setup(src,{"pet_level_xp":80,"pet_growth_hp":18,"pet_growth_atk":3},null,func():return "2026-12-24");feed.office=controlled
	p.level=30;p.pets={"fixture":{"name":"独立校验宠","type_id":"fixture_only","deployed":false,"level":1,"xp":0,"attrs":{"hp":100,"atk":10,"def":2,"spd":3}}};p.inventory[Feed.ITEM]=1
	q=feed.check(p,"fixture","feed",Feed.BALL)
	ck(q.ok and q.growth.earned==88 and q.office_return.extra==8 and feed.check(p,"fixture","feed",Feed.ITEM).get("office_return",{}).is_empty(),"explicit pet sphere only; ordinary crystal never covered")
	quote=feed.quote(p,"fixture","feed",Feed.BALL);before=p.duplicate(true)
	ck(not feed.commit(p,quote.token,func(_x):return {"ok":false}).ok and p==before,"pet one sphere transaction rollback")
	quote=feed.quote(p,"fixture","feed",Feed.BALL)
	ck(feed.commit(p,quote.token,func(_x):return {"ok":true}).ok and p.inventory[Feed.BALL]==1 and p.pets.fixture.level==2 and p.pets.fixture.xp==8 and p.pets.fixture[Feed.KEY].total==1 and p.level==30,"one ordinary pet growth, shared pet food cap")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Office.LOCAL))
	ck(Bonus.quality_id("4133600",3,"zero_based")=="4133602" and Bonus.quality_id("4133600",3,"one_based")=="4133603" and Bonus.quality_id("4133608",3,"zero_based")=="4133608" and Bonus.quality_id("4133602",10,"one_based")=="","explicit candidate index and no downgrade")
	var alchemy=Alchemy.new();ck(alchemy.load_local(src,"","").ok,"real recipe material admission")
	var selected="";var desired=""
	# Use only a same-name real variant which is in a currently playable recipe,
	# never construct a new real item from a suffix alone.
	for id in Alchemy.HERBS:
		var x=Bonus.quality_id(id,3,"zero_based")
		if x!=id and Alchemy.HERBS.get(x)!=null and Alchemy.HERBS[x]==Alchemy.HERBS[id] and alchemy.verified_herbs.has(x) and alchemy.herb_gate(p,x,false).ok:
			selected=id;desired=x;break
	ck(not selected.is_empty() and controlled.forage(src,p,selected,alchemy).id==desired,"one genuine same-herb variant, exact local recipe gate")
	var blocked=controlled.forage(src,p,"4139990",alchemy)
	ck(blocked.id=="4139990" and not blocked.get("note","").is_empty(),"no guessed variant when source absent")
	put(Office.LOCAL,{"herb_quality_mode":"off"})
	ck(controlled.forage(src,p,selected,alchemy).id==selected,"explicit off preserves prior material")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Office.LOCAL))
	finish()
func finish():
	print("PET_OFFICE_NONCOMBAT_PROBE ",JSON.stringify({"checks":n,"errors":fails,"scope":"authentic source tables and controlled transactions only; no actual new officer acquisition"}))
	quit(0 if fails.is_empty() else 1)
