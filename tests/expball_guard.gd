extends SceneTree
## Source/UID/limit/cross-item fixtures, not real player progression.
const Feed=preload("res://game/pet_feed.gd")
var passes=0
var failed=[]
var day="2026-12-24"
var writes=0
func ck(a:bool,s:String)->bool:
	if a:passes+=1
	else:failed.append(s);printerr("EXPBALL_FAIL ",s)
	return a
func store(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func persist(_p:Dictionary)->Dictionary:
	writes+=1;return {"ok":true}
func _initialize():call_deferred("run")
func run():
	var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-ball-guard-") and ProjectSettings.globalize_path("user://").begins_with(h+"/"),"isolation"):finish();return
	var src=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):src=x.trim_prefix("--asset-root=")
	var v={"pet_level_xp":80,"pet_growth_atk":3,"pet_growth_hp":18}
	var m=Feed.new()
	if not ck(m.setup(src,v,null,func():return day) and m.row.id==Feed.ITEM and m.ball_row.id==Feed.BALL and m.ball_row.source_emoney==29 and m.xp_per(Feed.BALL)==80 and m.price(Feed.BALL)==18,"actual exact two original source rows; local ball parameters explicit"):finish();return
	var lines=FileAccess.get_file_as_string(m.path).trim_prefix("\uFEFF").split("\n");var head=lines[0];var crystal="";var ball=""
	for l in lines:
		if l.get_slice("\t",0)==Feed.ITEM:crystal=l
		elif l.get_slice("\t",0)==Feed.BALL:ball=l
	var fixture=ProjectSettings.globalize_path("user://fixture");var path=fixture.path_join("ini/sdb_tsv/ItemType.tsv")
	if not ck(crystal!="" and ball!="" and DirAccess.make_dir_recursive_absolute(path.get_base_dir())==OK,"temporary exact source lines only"):finish();return
	var prefix=head+"\n";var both=prefix+crystal+"\n"+ball+"\n"
	store(path,prefix+ball+"\n")
	ck(m.setup(fixture,v,null,func():return day) and m.row.is_empty() and m.ball_row.id==Feed.BALL and m.icon(Feed.BALL).texture==null,"ball-only real source valid without invented crystal or icon")
	store(path,prefix+crystal+"\n")
	ck(m.setup(fixture,v,null,func():return day) and m.ball_row.is_empty() and m.row.id==Feed.ITEM,"absent ball does not disable existing crystal")
	store(path,both+ball+"\n")
	ck(m.setup(fixture,v) and m.ball_row.is_empty() and m.row.id==Feed.ITEM,"duplicate ball independently refused")
	for id in ["8003031","2012536","2011781","2012094","2014345"]:
		store(path,prefix+crystal+"\n"+ball.replace(Feed.BALL,id)+"\n")
		ck(m.setup(fixture,v) and m.ball_row.is_empty(),"different real ID not substituted "+id)
	store(path,both)
	if not ck(m.setup(fixture,v,null,func():return day),"both exact source rows restored"):finish();return
	var pet={"name":"独立校验宠","type_id":"fixture_only","deployed":false,"level":1,"xp":0,"attrs":{"hp":100,"atk":10,"def":2,"spd":3}}
	var p={"gold":300,"level":13,"inventory":{Feed.ITEM:3,Feed.BALL:8},"pets":{"a":pet.duplicate(true),"b":pet.duplicate(true)}}
	var q=m.quote(p,"a","feed",Feed.BALL)
	ck(q.ok and not m.check(p,"a","feed",Feed.ITEM).ok,"ordinary ball before owner20; original crystal20 independently enforced")
	var frozen=p.duplicate(true)
	store(path,both.replace("8000941","8000942"))
	ck(not m.commit(p,q.token,persist).ok and p==frozen and writes==0 and m.setup(fixture,v) and m.ball_row.is_empty(),"changed source action invalidates pending ball without disabling core crystal")
	store(path,both)
	if not ck(m.setup(fixture,v,null,func():return day),"restore certified originals"):finish();return
	p.level=20
	q=m.quote(p,"a","buy",Feed.ITEM);var q2=m.quote(p,"a","buy",Feed.BALL)
	ck(q.ok and q2.ok and not m.commit(p,q.token,persist).ok and writes==0,"switch item invalidates previous token")
	m.cancel()
	for i in range(5):
		q=m.quote(p,"a","feed",Feed.BALL)
		ck(q.ok and m.commit(p,q.token,persist).ok,"five ball-first successful scoped fixture "+str(i))
	ck(p.pets.a[Feed.KEY].crystals==0 and p.pets.a[Feed.KEY].total==5 and not m.check(p,"a","feed",Feed.BALL).ok and not m.check(p,"a","feed",Feed.ITEM).ok,"five balls exhaust same UID's universal5; both refuse")
	ck(m.check(p,"b","feed",Feed.ITEM).ok and m.check(p,"b","feed",Feed.BALL).ok,"other own roster key has independent allowance")
	day="2026-12-23";ck(not m.check(p,"a","feed",Feed.BALL).ok,"backdated calendar refuses")
	day="2026-12-25";ck(m.check(p,"a","feed",Feed.BALL).ok and m.check(p,"a","feed",Feed.ITEM).ok,"next real day boundary permits again")
	var altered=p.duplicate(true);altered.pets.b.level=24
	ck(not m.check(altered,"b","feed",Feed.BALL).ok,"local +3 lead cap applies only as labeled local ball rule")
	store(Feed.LOCAL,'{"ball_enabled":false}')
	ck(m.setup(fixture,v) and not m.check(p,"b","feed",Feed.BALL).ok and m.check(p,"b","feed",Feed.ITEM).ok,"independent ordinary ball switch leaves crystal")
	store(Feed.LOCAL,'{"ball_xp":60,"ball_silver":12,"ball_min_owner":30,"ball_max_lead":4}')
	ck(m.setup(fixture,v) and m.xp_per(Feed.BALL)==60 and m.price(Feed.BALL)==12 and not m.check(p,"b","feed",Feed.BALL).ok,"local tunable price/XP/level bounds")
	store(Feed.LOCAL,'{"ball_xp":0}')
	ck(not m.setup(fixture,v),"bad local zero XP refused")
	finish()
func finish():
	print("EXPBALL_GUARD ",JSON.stringify({"passed":passes,"failures":failed,"guard_writes":writes,"scope":"temporary source and fabricated negative states, not actual play"}));quit(0 if failed.is_empty() else 1)
