extends SceneTree
## Synthetic negative and clock fixtures using authentic source item / Yuan data.
const Body=preload("res://game/body_expball.gd")
const Feed=preload("res://game/pet_feed.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const B=preload("res://game/breeder_policy.gd")
const Same=preload("res://quests/bamboo_trial/trial.gd")
var passed=0
var failures=[]
var writes=0
var day="2026-12-24"
func ck(a:bool,s:String)->bool:
	if a:passed+=1
	else:failures.append(s);printerr("BODY_BALL_GUARD_FAIL ",s)
	return a
func save(_p)->Dictionary:writes+=1;return {"ok":true}
func store(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func _initialize():call_deferred("run")
func run():
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-body-ball-guard-") and ProjectSettings.globalize_path("user://").begins_with(h+"/"),"isolated fixtures"):finish();return
	var src=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):src=x.trim_prefix("--asset-root=")
	var v={"level_xp":40};var m=Body.new()
	if not ck(m.setup(src,v,func():return day) and m.source_model.ball_row.get("id")==Feed.BALL and m.price()==18,"exact source ID and same local physical price"):finish();return
	var p={"gold":500,"level":20,"xp":0,"inventory":{Feed.BALL:30},"created_role":{"version":1,"name":"校验人","leader":0,"avatar":"player_0001","school_id":1,"starter_type":"402700","opening_mode":"adventure"},"pets":{"fixture":{"pet_feed_daily":{"version":1,"uid":"fixture","day":day,"crystals":2,"total":5}}}}
	var old=p.duplicate(true)
	ck(m.check(p,"person","use").ok and not m.check(p,"yuan","use").ok and not m.check(p,"child","use").ok,"hero allowed, unformed Yuan and infant refused")
	var q=m.quote(p,"person","use")
	p[B.KEY]=B.empty();p[B.KEY].active=true
	var changed=p.duplicate(true)
	ck(not m.commit(p,q.token,save).ok and p==changed and writes==0,"stale confirmation cannot redirect person into suddenly active breeder")
	p=old.duplicate(true)
	store(Yuan.OVERRIDE,'{"unlock_level":13,"level_xp":40}')
	var offer=Yuan.quote(p,src)
	if not ck(offer.ok and Yuan.commit(p,src,offer,save).ok and Yuan.status(p).exists,"genuine source-derived Yuan record in guard-only fixture"):finish();return
	p[Body.KEY]={"version":1,"owner":Yuan.owner(p),"day":day,"human":10,"breeder":4,"yuan":0}
	ck(not m.check(p,"person","use").ok and m.check(p,"yuan","use").ok,"person shared cap does not stop independent Yuan")
	p[B.KEY]={"version":1,"active":true,"level":0,"xp":0}
	ck(not m.check(p,"person","use").ok and m.target(p,"person").body=="breeder","entering breeder cannot reset human10")
	p[Body.KEY].yuan=10
	ck(not m.check(p,"person","use").ok and not m.check(p,"yuan","use").ok and int(p.inventory[Feed.BALL])==30,"both limits deny with actual stock")
	var before=p.duplicate(true);day="2026-12-23"
	ck(not m.check(p,"person","use").ok and not m.check(p,"yuan","use").ok and p==before,"calendar backwards refuses both instead of reset")
	day="2026-12-25"
	ck(m.check(p,"person","use").ok and m.check(p,"yuan","use").ok and p==before,"following valid day opens both without read-write")
	q=m.quote(p,"person","use")
	if not ck(q.ok and m.commit(p,q.token,save).ok and not m.commit(p,q.token,save).ok and p[Body.KEY].human==1 and p[Body.KEY].breeder==1 and p[Body.KEY].yuan==0 and p[B.KEY].level==2 and p.level==before.level and p[Yuan.KEY]==before[Yuan.KEY] and p.pets==before.pets,"actual guard-only calculation one breeder ball, body and pet quota isolated"):finish();return
	var bad=p.duplicate(true);bad[Body.KEY].owner.name="另一人"
	ck(not m.check(bad,"person","use").ok and not m.check(bad,"yuan","use").ok,"wrong saved owner ledger refused")
	bad=p.duplicate(true);bad[B.KEY].active=false;bad.level=250;bad.xp=0;bad[Yuan.KEY].level=130;bad[Yuan.KEY].xp=0
	ck(not m.check(bad,"person","use").ok and not m.check(bad,"yuan","use").ok,"each independent full body cap does not waste physical balls")
	bad=p.duplicate(true);bad[B.KEY].active=false;bad.level=249;bad.xp=30
	var g=m.check(bad,"person","use")
	ck(g.ok and g.added==10 and g.after.level==250 and g.after.xp==0,"near250 preview actual capped usable amount, not nominal80")
	store(Body.LOCAL,'{"human_limit":3,"breeder_limit":1}')
	ck(m.setup(src,v,func():return day) and not m.check(p,"person","use").ok and m.check(p,"yuan","use").ok,"local stricter breeder limit still shares human")
	store(Body.LOCAL,'{"human_limit":11}')
	ck(not m.setup(src,v),"local rule cannot raise original ten")
	store(Body.LOCAL,'{"hero_xp":70,"breeder_xp":60,"yuan_xp":90}')
	store(Feed.LOCAL,'{"ball_silver":21,"enabled":false}')
	ck(m.setup(src,v,func():return day) and m.price()==21 and not Feed.new().setup(src,v) and not m.source_model.check(p,"fixture","feed",Feed.BALL).ok,"same purchased price, independent explicit body route even if pet feeding disabled")
	q=m.quote(p,"yuan","use");store(Body.LOCAL,'{"yuan_xp":91}')
	var keep=p.duplicate(true);ck(q.ok and not m.commit(p,q.token,save).ok and p==keep,"changed body configuration cannot honor stale estimate")
	store(Body.LOCAL,'{"enabled":false}')
	ck(not m.setup(src,v),"explicit body disable")
	finish()
func finish():
	print("BODY_EXPBALL_GUARD ",JSON.stringify({"passed":passed,"failures":failures,"fixture_writes":writes,"scope":"isolated source-authenticated synthetic fixtures; not actual player progression"}));quit(0 if failures.is_empty() else 1)
