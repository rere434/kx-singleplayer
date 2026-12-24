extends SceneTree
## Source+isolated rule probes. Host exercise proves the actual ordinary UI.
const Y=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var checks=0;var errors=[]
func ck(ok:bool,s:String):
	checks+=1
	if not ok:errors.append(s);printerr("Yuan: ",s)
func _initialize():call_deferred("run")
func run():
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var b=B.new();b.setup()
	var role=Role.new();role.load_local(source)
	var growth=preload("res://game/progression.gd").new().setup(b)
	var got=role.candidate(growth,6,0,"元婴试验")
	if not got.ok:quit(2);return
	var p=got.profile
	p.created_role.opening_mode="adventure";p.level=70
	var default=Y.policy()
	ck(default.unlock_level==70 and Y.source_ok(source) and not Y.source_ok(""),"default70 and real source required")
	var q=Y.quote(p,source)
	ck(q.ok and Y.commit(p,source,q,func(_d):return {"ok":true}).ok and Y.status(p).ok,"tested at simulated exact threshold, not natural leveling")
	var rec=p[Y.KEY]
	for data in [[70,1,"hero",80,30],[70,1,"yuan",10,100],[70,70,"hero",100,10],[70,70,"yuan",10,100],[1,70,"yuan",30,80],[130,1,"hero",80,30],[70,130,"yuan",100,0],[130,130,"hero",100,0],[200,130,"hero",100,0],[250,1,"hero",0,100],[250,130,"hero",0,0]]:
		p.level=data[0];rec.level=data[1]
		var receipt={"record":Y.status(p).data,"hero_level":p.level,"active":data[2],"battle_id":"fixture","exclusive_breeder":false}
		var snap={"yuanying":receipt,"battle_id":"fixture"}
		var r=Y.split(p,snap,100)
		ck(r.ok and r.hero==data[3] and r.yuan==data[4],"source XP cases "+str(data))
		var mutated=snap.duplicate(true);mutated.yuanying.battle_id="different"
		ck(not Y.split(p,mutated,100).ok,"different battle ID refused")
	p.level=70;rec.level=1
	var roundtrip=JSON.parse_string(JSON.stringify(p));ck(Y.status(roundtrip).ok,"JSON numeric roundtrip")
	var bad=roundtrip.duplicate(true);bad[Y.KEY].owner.name="别的";ck(not Y.status(bad).ok,"cross owner mismatch")
	var legacy=p.duplicate(true);legacy.erase(Y.KEY);ck(Y.split(legacy,{},45)=={"ok":true,"hero":45,"yuan":0,"bound":false},"legacy unchanged")
	var s=Sim.new().setup(b);s.start(p,9)
	ck(s.enable_yuanying(p,source),"enable verified ordinary scope")
	s.actor="hero1";s.pos=s.order.find("hero1");s.units.hero1.hp=112;s.units.hero1.mp=90;s.units.hero1.sleep=1
	var pos=s.pos;var ord=s.order.duplicate();var rng=s.rng.state
	ck(s.switch_yuanying() and s.yuan_active=="yuan" and s.units.hero1.sleep==0 and s.units.hero1.max_hp==default.hp and s.units.hero1.right_hand=="","separate state/no weapon")
	s.units.hero1.hp=111;s.units.hero1.mp=45;s.units.hero1.weak=1
	ck(s.switch_yuanying() and s.units.hero1.hp==112 and s.units.hero1.mp==90 and s.units.hero1.sleep==1,"recalled state unchanged")
	ck(s.pos==pos and s.order==ord and s.rng.state==rng,"no free turn/RNG advancement")
	s.units.hero1.hp=0;s._check_end();ck(s.yuan_active=="yuan" and s.units.hero1.hp==111 and s.units.hero1.mp==45 and s.units.hero1.weak==1 and not s.switch_yuanying(),"death takes living reserve exactly once")
	s.units.hero1.hp=0;s._check_end();ck(s.units.hero1.hp==0 and s.yuan_active=="yuan","does not revive both dead")
	s.start(p,9);var breeder=p.duplicate(true);breeder.nursery_training_v1={"version":1,"active":true,"level":0,"xp":0}
	ck(not s.enable_yuanying(breeder,source) and not s.snapshot().has("yuanying"),"breeder exclusive")
	print("YUANYING_POLICY ",JSON.stringify({"checks":checks,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
