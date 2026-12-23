extends SceneTree
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Role=preload("res://game/role_creation.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Trial=preload("res://quests/bamboo_trial/trial.gd")
var checks=0;var errors=[]
func ck(ok:bool,s:String):
	checks+=1
	if not ok:errors.append(s);printerr("YUAN_GROWTH: ",s)
func _initialize():call_deferred("run")
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var b=B.new();b.setup()
	var role=Role.new();role.load_local(source)
	var growth=preload("res://game/progression.gd").new().setup(b);var made=role.candidate(growth,6,0,"元婴测试")
	if not made.ok:quit(2);return
	var p=made.profile;p.created_role.opening_mode="adventure";p.level=70
	var q=Yuan.quote(p,source)
	if not q.ok or not Yuan.commit(p,source,q,func(_d):return {"ok":true}).ok:quit(3);return
	var rec=p[Yuan.KEY];var c=Yuan.policy();var start=rec.level
	ck(Dev.view(Yuan.status(p).data).remaining==0,"no free points before own level gain")
	rec.level+=2
	var all={}
	for k in Dev.FIELDS:all[k]=1
	var status=Yuan.status(p);var old=Yuan.stats(status.data,c);var proof=Yuan.development_request(p,source,"points",all)
	ck(proof.ok and proof.after.points==all,"five actual own levels-derived points")
	var before=p.duplicate(true)
	ck(not Yuan.development_commit(p,source,proof,func(_c):return {"ok":false}).ok and Trial.same_data(p,before),"atomic decline no points or money")
	ck(Yuan.development_commit(p,source,proof,func(_c):return {"ok":true}).ok,"allocate once")
	ck(not Yuan.development_commit(p,source,proof,func(_c):return {"ok":true}).ok and Dev.view(Yuan.status(p).data).remaining==1,"duplicate stale assign refused")
	for k in Dev.FIELDS:
		var now=Yuan.stats(Yuan.status(p).data,c)[k];ck(now==old[k]+Dev.settings().per_point[k],"real "+k+" formula")
	var bad=all.duplicate();bad.hp=-1
	ck(not Yuan.development_request(p,source,"points",bad).ok and not Yuan.development_request(p,source,"points",all).ok,"negative wash or excess allocation not allowed")
	var facts=Dev.source_facts(source)
	ck(facts.size()==17,"original 17 rows verified")
	p.inventory["110010"]=1
	ck(not Yuan.development_request(p,source,"gear",{"slot":"charm","id":"110010"}).ok,"own lv requirement blocks below13")
	# Isolated fixture moves to lvl13, not an observed normal level13 journey.
	p[Yuan.KEY].level=13
	Gear.change(p,"charm","110010")
	ck(not Yuan.development_request(p,source,"gear",{"slot":"charm","id":"110010"}).ok,"one physical item cannot supply both")
	p.inventory["110010"]=2
	var r=Yuan.development_request(p,source,"gear",{"slot":"charm","id":"110010"})
	ck(r.ok,"two physical same IDs, one may transfer")
	before=p.duplicate(true)
	ck(not Yuan.development_commit(p,source,r,func(_c):return {"ok":false}).ok and Trial.same_data(p,before),"no transfer on writer failure")
	ck(Yuan.development_commit(p,source,r,func(_c):return {"ok":true}).ok and int(p.inventory["110010"])==1 and Gear.worn(p,"charm")=="110010" and p[Yuan.KEY].development.slots.charm=="110010","one physical copy left in each body")
	var row=p[Yuan.KEY];var reloaded=JSON.parse_string(JSON.stringify(p));ck(Yuan.status(reloaded).ok and Yuan.status(reloaded).data==Yuan.status(p).data,"roundtrip independent gear and allocation")
	p[Dev.MARKS]={"schema":1,"next":2,"pieces":{"110010":{"uid":1,"rank":1,"points":0}},"packs":0,"stones":0}
	var zero={"slot":"charm","id":""}
	ck(not Yuan.development_request(p,source,"gear",zero).ok,"ordinary return with marked same-ID ambiguous, not erased")
	p[Dev.MARKS]={"pieces":[]}
	ck(not Yuan.development_request(p,source,"gear",zero).ok,"broken instance data fails closed")
	p.erase(Dev.MARKS)
	r=Yuan.development_request(p,source,"gear",zero);ck(r.ok and Yuan.development_commit(p,source,r,func(_d):return {"ok":true}).ok and int(p.inventory["110010"])==2 and p[Yuan.KEY].development.slots.is_empty(),"unequip returns one, owner stays equipped")
	# Test stale receipt when bag count changes.
	r=Yuan.development_request(p,source,"gear",{"slot":"charm","id":"110010"});p.inventory["110010"]=3
	ck(not Yuan.development_commit(p,source,r,func(_d):return {"ok":true}).ok and int(p.inventory["110010"])==3,"stale inventory receipt refusal")
	# Corrupt overdrawn saved points do not silently become another grant.
	var malformed=p.duplicate(true);malformed[Yuan.KEY].development.points.hp=2580
	ck(not Yuan.status(malformed).ok,"overdrawn persistent points rejected")
	# Legacy record has no exact birth level witness, attach at next real award's starting level.
	var legacy=p.duplicate(true);legacy[Yuan.KEY].erase(Dev.KEY)
	var prior=int(legacy[Yuan.KEY].level);Yuan.apply(legacy,{"bound":true,"hero":0,"yuan":int(legacy[Yuan.KEY].basis)},100)
	ck(legacy[Yuan.KEY].development.start==prior and Dev.view(Yuan.status(legacy).data).remaining==Dev.settings().per_level,"existing M30 records start ledger without retroactive grants")
	print("YUANYING_GROWTH_POLICY ",JSON.stringify({"checks":checks,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
