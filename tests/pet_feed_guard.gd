extends SceneTree
## Source and calendar negative fixtures; not actual player progression.
const Feed=preload("res://game/pet_feed.gd")
const Leveling=preload("res://game/pet_leveling.gd")
var checks=0
var failed=[]
var writes=0
var day="2026-12-24"
func ck(a:bool,s:String)->bool:
	checks+=1
	if not a:failed.append(s);printerr("PET_FEED_GUARD_FAIL ",s)
	return a
func persist(_p:Dictionary)->Dictionary:writes+=1;return {"ok":true}
func store(path:String,s:String):
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(s);file.close()
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-feed-guard-") and ProjectSettings.globalize_path("user://").begins_with(home+"/"),"isolation"):finish();return
	var root_=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):root_=a.trim_prefix("--asset-root=")
	var v={"pet_level_xp":80,"pet_growth_atk":3,"pet_growth_hp":18}
	var model=Feed.new()
	if not ck(model.setup(root_,v,null,func():return day) and model.row.id==Feed.ITEM and model.xp_per()==120,"actual original fixed item and explicit local XP conversion"):finish();return
	var lines=FileAccess.get_file_as_string(model.path).trim_prefix("\uFEFF").split("\n");var header=lines[0];var row=""
	for l in lines:
		if l.get_slice("\t",0)==Feed.ITEM:row=l;break
	if not ck(row!="","exact source row"):finish();return
	var fixture=ProjectSettings.globalize_path("user://source-fixture");var tab=fixture.path_join("ini/sdb_tsv/ItemType.tsv")
	if not ck(DirAccess.make_dir_recursive_absolute(tab.get_base_dir())==OK,"private fixture"):finish();return
	var source=header+"\n"+row+"\n"
	store(tab,source)
	if not ck(model.setup(fixture,v,null,func():return day) and model.icon().texture==null,"read only original selected row; no fabricated icon"):finish();return
	var p={"gold":200,"level":19,"inventory":{Feed.ITEM:3},"pets":{"legacy":{"name":"校验宠","type_id":"fixture_only","deployed":false,"level":1,"xp":0,"attrs":{"hp":630,"atk":80,"def":50,"spd":65}}}}
	var before=p.duplicate(true)
	ck(not model.quote(p,"legacy","feed").ok and p==before and writes==0,"original owner19 refuses")
	p.level=20;p.pets.legacy.level=24
	ck(not model.quote(p,"legacy","feed").ok,"owner+4 refuses")
	p.pets.legacy.level=23
	var q=model.quote(p,"legacy","feed")
	if not ck(q.ok and q.growth.level==24,"exact owner+3 allows feeding BEFORE check"):finish();return
	var quote_snapshot=p.duplicate(true)
	v.pet_growth_atk=4
	ck(not model.commit(p,q.token,persist).ok and p==quote_snapshot and writes==0,"live rule change invalidates stale growth preview");v.pet_growth_atk=3
	p.pets.legacy.level=1
	q=model.quote(p,"legacy","feed")
	store(tab,source.replace("1800点的能量值","1801点的能量值"))
	ck(not model.commit(p,q.token,persist).ok and writes==0 and not model.setup(fixture,v,null,func():return day),"same-length changed original source refuses old/new operation")
	store(tab,source+row+"\n")
	ck(not model.setup(fixture,v,null,func():return day),"duplicate source ID refused")
	store(tab,source.replace("2020283","8003033"))
	ck(not model.setup(fixture,v,null,func():return day),"generic undefined energy ID not substituted")
	store(tab,source.replace("2020283","2012645"))
	ck(not model.setup(fixture,v,null,func():return day),"task item not substituted")
	store(tab,source)
	if not ck(model.setup(fixture,v,null,func():return day),"correct original restored"):finish();return
	q=model.quote(p,"legacy","feed");model.cancel()
	ck(not model.commit(p,q.token,persist).ok and writes==0,"cancelled token refused")
	for i in [1,2]:
		q=model.quote(p,"legacy","feed")
		ck(q.ok and model.commit(p,q.token,persist).ok and not model.commit(p,q.token,persist).ok,"valid guard-only same pet feeding "+str(i))
	ck(p.pets.legacy.level==4 and p.pets.legacy.xp==0 and p.pets.legacy.attrs.hp==684 and p.pets.legacy.attrs.atk==89 and p.pets.legacy[Feed.KEY].crystals==2 and p.inventory[Feed.ITEM]==1,"shared ordinary progression exact 240XP and three levels")
	ck(not model.quote(p,"legacy","feed").ok,"third same-day refused")
	var stable=p.duplicate(true)
	day="2026-12-23"
	ck(not model.quote(p,"legacy","feed").ok and p==stable,"clock rollback not a reset")
	day="2026-12-25"
	q=model.quote(p,"legacy","feed")
	ck(q.ok and q.daily.total==0 and p==stable,"new valid day allows new allowance without read-write")
	p.pets.legacy[Feed.KEY]={"version":1,"uid":"legacy:legacy","day":day,"crystals":0,"total":5}
	ck(not model.quote(p,"legacy","feed").ok,"future shared experience-food ledger total5 refuses, no exp-ball gameplay claimed")
	p.pets.legacy[Feed.KEY].uid="not-my-record"
	ck(not model.quote(p,"legacy","feed").ok,"wrong individual daily receipt refused")
	ck(not Feed.valid_day("2026-02-30") and Feed.valid_day("2024-02-29") and not Feed.valid_day("2026-2-09"),"valid calendar precision")
	store(Feed.LOCAL,'{"energy_divisor":0}')
	ck(not model.setup(fixture,v),"zero local divisor refused")
	store(Feed.LOCAL,'{"energy_divisor":30,"silver":12}')
	ck(model.setup(fixture,v) and model.xp_per()==60 and model.cfg.silver==12,"valid configurable local rate and fee")
	store(Feed.LOCAL,'{"enabled":false}')
	ck(not model.setup(fixture,v),"explicit local disable")
	finish()
func finish():
	print("PET_FEED_GUARD ",JSON.stringify({"checks":checks,"passed":checks-failed.size(),"failures":failed,"fixture_writes":writes}));quit(0 if failed.is_empty() else 1)
