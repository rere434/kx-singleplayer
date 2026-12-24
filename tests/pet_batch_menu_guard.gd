extends SceneTree
## Verify a genuinely acquired prior UID through actual in-memory payment and
## the real battle's menu builder. The absent model gets no visual credit.
const C=preload("res://game/pet_batch_art_contract.gd")
const A=preload("res://game/pet_arts.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const DB=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var n=0;var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	n+=1
	if not ok:failures.append(msg)
	return ok
func writer(_p:Dictionary)->Dictionary:return {"ok":true} # isolated memory candidate, never persists
func done():
	print("BATCH_MENU_SOURCE_GUARD ",JSON.stringify({"checks":n,"failed":failures,"true_account_writes":0,"visual_body_verified":false}))
	quit(0 if failures.is_empty() else 1)
func find(s,id:String)->Dictionary:
	for r in s.actions():
		if r.id==id:return r
	return {}
func run():
	var args={}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):var i=a.find("=");args[a.substr(2,i-2)]=a.substr(i+1)
	var source=str(args.get("asset-root",""));var path=str(args.get("archive-profile",""))
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-batch-menu-") and source.is_absolute_path() and path.is_absolute_path(),"isolated real old source/archive"):done();return
	var sha=FileAccess.get_sha256(path);var data=JSON.parse_string(FileAccess.get_file_as_string(path));var p=data.profile.duplicate(true)
	var art=A.new();art.load_local(source);var ledger=Birth.new()
	if not ck(ledger.open(source,"").ok,"actual original birth source"):done();return
	var key="hatched_31";var q=art.offer(p,key,ledger)
	if not ck(q.ok and q.skill==C.BITE and q.batch_rank==1 and art.learn(p,q,writer,ledger).ok,"actual previous original crop acquired UID/paid I only detached in memory"):done();return
	var old=art.batch.owned(p,key,ledger)
	var rb=DB.new();rb.setup();var s=Sim.new().setup(rb);s.start({},21)
	var u=s.units.pet1
	u.merge({"source_pet_id":key,"source_type":old.type,"source_appearance":old.body,"auto_template":"hatched_catalog","birth_source_uid":old.uid,"mp":3000,"max_mp":3000,"hp":1000,"max_hp":1000},true)
	var row=art.batch.combat_row(u,p,key,p.pets[key],ledger)
	if not ck(not row.is_empty(),"real same UID/learned-rank/actual source builds strict combat row on controlled body"):done();return
	u.skills=[row.id];s._pet_rows[key]={row.id:row};s.actor="pet1";s.pos=s.order.find("pet1")
	var menu=find(s,row.id)
	ck(menu.get("enabled")==true and "enemy1" in s.targets(row.id) and s._pet_rows[key][row.id]==row,"real menu enables same unmodified source stamp; no display data written to skill")
	u.birth_source_uid="false-body";menu=find(s,row.id)
	ck(menu.get("enabled")==false and s.targets(row.id).is_empty() and not s.act(row.id,"enemy1").ok and u.mp==3000,"wrong UID rejected in menu and actual action before cost")
	u.birth_source_uid=old.uid;u.mp=899;menu=find(s,row.id)
	ck(menu.get("enabled")==false and not s.act(row.id,"enemy1").ok and u.mp==899,"insufficient MP still disables and rejects")
	s._pet_rows.clear();u.erase(C.KEY);u.source_type="100100";u.skills=[C.BITE];u.mp=3000;u.atk=50;s.units.enemy1.hp=5000;s.units.enemy1.max_hp=5000
	menu=find(s,C.BITE);var z=s.act(C.BITE,"enemy1")
	ck(menu.get("enabled")==true and z.ok and z.events[0].get("art_scope","")!="owned_divine_batch" and z.events.any(func(e):return e.get("kind")=="bleed_apply"),"old ordinary catalogue bite visible and remains legacy bleed")
	ck(FileAccess.get_sha256(path)==sha,"genuine previous archive bytes unchanged")
	done()
