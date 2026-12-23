extends SceneTree
const Rules=preload("res://rules/rule_book.gd")
const Progression=preload("res://game/progression.gd")
var failures:Array=[]
var checks:=0
func expect(actual:bool, label:String)->void:
	checks+=1
	if not actual: failures.append(label); push_error(label)
func _initialize()->void:
	var rb=Rules.new();expect(rb.setup().ok,"rules")
	var pg=Progression.new().setup(rb)
	var p=pg.new_profile();var policy=pg.fusion_policy
	for pair in [[-1,0],[0,1],[4,1],[5,1],[14,1],[15,2],[29,2],[30,4],[64,4]]:
		expect(policy.slots_for(pair[0])==pair[1],"slots "+str(pair[0]))
	var hist=p.duplicate(true);hist.pets.pet1.attrs.hp=238;hist.pets.feed1.attrs.hp=258
	var hist_preview=pg.fusion_preview(hist,"pet1","feed1","2030-05-06")
	expect(hist_preview.ok and hist_preview.gains.hp==15 and hist_preview.after.hp==253 and hist.pets.pet1.attrs.hp==238,"2008 single-source numeric example only; simulation uses panel attributes")
	var before=p.duplicate(true)
	var preview=pg.fusion_preview(p,"pet1","feed1","2030-05-06")
	expect(preview.ok and preview.gains.atk==15 and preview.after.hp==1050 and preview.mode=="guide","guide + user estimate")
	expect(p==before,"preview did not write")
	p.pets.pet1.level=29;expect(pg.fuse(p).code=="main_level","main 29 refused")
	p.pets.pet1.level=30;p.pets.feed1.level=19;p.pets.feed1.total_stars=50
	expect(pg.fuse(p).code=="aux_level","main 5 controls, aux level 19 rejected independent of own stars")
	p.pets.feed1.level=20;p.pets.feed1.type_id="wrong";expect(pg.fuse(p).code=="species","reject non-matching type even same name")
	p.pets.feed1.type_id="200110";p.pets.pet1.erase("total_stars");p.pets.pet1.core_stars=40
	var saved=p.duplicate(true);expect(pg.fuse(p).code=="unknown_stars" and p==saved,"legacy no overwrite or inferred total stars")
	p.pets.pet1.total_stars=15;p.pets.feed2=p.pets.feed1.duplicate(true);p.pets.feed2.attrs.atk=236
	expect(pg.fuse(p,"pet1",["feed1","feed1"]).code=="duplicate","reject duplicate")
	expect(pg.fuse(p,"pet1",["pet1"]).code=="duplicate","main cannot be sacrificed")
	expect(pg.fuse(p,"pet1",["pet2"]).code=="deployed","protect deployed")
	expect(pg.fusion_preview(p,"pet1",["feed1"]).ok,"partial slots valid")
	expect(pg.fusion_preview(p,"pet1",["feed1","feed2","bad"]).code=="capacity","enforce two")
	var two=pg.fusion_preview(p,"pet1",["feed1","feed2"])
	expect(two.ok and two.gains.atk==30 and two.practice_gain==10,"two-aux per-confirmation practice")
	expect(two.after==pg.fusion_preview(p,"pet1",["feed2","feed1"]).after,"order-independent local attr approximation")
	p.pets.pet1.fusion_daily={"day":"2030-05-06","used":4}
	p.fusion_grass=0
	var base=p.duplicate(true)
	var fifth=pg.fuse(p,"pet1",["feed1","feed2"],"2030-05-06")
	expect(fifth.ok and fifth.grass_cost==0 and p.pets.pet1.fusion_daily.used==5,"5th free, one use for batch")
	expect(not p.pets.has("feed1") and not p.pets.has("feed2") and p.pets.pet1.level==30 and p.pets.pet1.fusion_practice==10,"transaction preserves main and spends both")
	expect(not pg.fuse(p,"pet1",["feed1","feed2"],"2030-05-06").ok,"cannot double-spend")
	p.pets.feed1=base.pets.feed1.duplicate(true)
	saved=p.duplicate(true);expect(pg.fuse(p,"pet1","feed1","2030-05-06").code=="grass" and p==saved,"6th insufficient atomically refused")
	expect(pg.fusion_preview(p,"pet1","feed1","2030-05-07").grass_cost==0 and p==saved,"next day preview not mutation")
	p.fusion_grass=1
	var sixth=pg.fuse(p,"pet1","feed1","2030-05-06")
	expect(sixth.ok and sixth.grass_cost==1 and p.fusion_grass==0 and p.pets.pet1.fusion_practice==20,"6th spends one grass")
	p=base.duplicate(true);p.pets.pet1.total_stars=30
	p.pets.feed3=p.pets.feed1.duplicate(true);p.pets.feed4=p.pets.feed2.duplicate(true)
	expect(pg.fusion_preview(p,"pet1",["feed1","feed2","feed3","feed4"]).ok,"four-slot batch")
	var quick=pg.new_profile("quick");quick.pets.feed1.type_id="other"
	expect(pg.fusion_preview(quick).ok and pg.fusion_preview(quick).practice_gain==0 and quick.pets.pet1.level==1,"explicit quick trial bypasses guide")
	var old=pg.new_profile("quick");old.erase("fusion_mode");old.pets.pet1.erase("total_stars")
	saved=old.duplicate(true);expect(pg.fusion_preview(old).code=="main_level" and old==saved,"old Lv1 profile never raised automatically")
	p=pg.new_profile();p.fusion_mode="other";expect(pg.fusion_preview(p).code=="mode","unknown mode rejects")
	var original:Dictionary=policy.cfg.duplicate(true)
	var blocked=pg.new_profile();var untouched:Dictionary=blocked.duplicate(true)
	for bad in [{"other":{}},{"local":{"starter_grass":-1}},{"guide":{"free_per_day":NAN}},{"guide":{"slots":[{"min_stars":0,"capacity":2},{"min_stars":14,"capacity":1}]}},{"local":{"starter_aux_level":1}}]:
		expect(not policy.configure(original,bad).ok and pg.fuse(blocked).code=="config" and blocked==untouched,"malformed rules fail closed")
	var scratch="user://fusion-fixture-%d.json"%Time.get_ticks_usec()
	var file=FileAccess.open(scratch,FileAccess.WRITE);file.store_string("{");file.close()
	expect(not policy.load_files(policy.PATH,scratch).ok and pg.fuse(blocked).code=="config","bad json override blocks")
	file=FileAccess.open(scratch,FileAccess.WRITE);file.store_string('{"local":{"starter_grass":9},"guide":{"free_per_day":3}}');file.close()
	expect(policy.load_files(policy.PATH,scratch).ok and policy.customized and pg.new_profile().fusion_grass==9,"valid nested file applied")
	blocked.pets.pet1.fusion_daily={"day":"2030-05-06","used":3}
	expect(pg.fusion_preview(blocked,"pet1","feed1","2030-05-06").grass_cost==1,"partial nested override applied")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	expect(policy.load_files(policy.PATH,scratch).ok and not policy.customized and pg.fusion_preview(blocked,"pet1","feed1","2030-05-06").grass_cost==0,"removed override restores baseline")
	print(JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
