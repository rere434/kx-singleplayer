extends SceneTree
const Core=preload("res://game/pet_core.gd")
const Book=preload("res://rules/rule_book.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const J=preload("res://game/pet_journal.gd")
const Sim=preload("res://game/battle_sim.gd")
var n=0;var errors=[]
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg);printerr("PET_CORE_FAIL ",msg)
func _initialize():call_deferred("go")
func go():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();var native=b.load_native_traits(src)
	var birth=Birth.new();var actual=birth.open(src,"");b.attach_egg_source(src,birth)
	var c=b.pet_core
	ck(native.ok and actual.ok and c.thresholds.size()==15 and c.plans.size()>40,"actual source tables full domain")
	if c.plans.is_empty():printerr(c.source_error);quit(2);return
	for i in Core.THRESHOLDS.size():
		var p=Core.THRESHOLDS[i];ck(Core.rank_for(p)==i+1 and Core.rank_for(p-1)==i,"all actual inclusive threshold "+str(i+1))
	for type in ["100110","401800","200110"]:
		ck(c.plans.has(type) and c.plans[type].size()==15,"actual complete species plan "+type)
	var raw=c.source_plan("200110",1);var chief=c.source_plan("401800",1)
	ck(raw.map(func(r):return r.id)==["6297083","6198039"] and raw[0].amount==3000 and raw[1].amount==30,"actual original firecloud HP3000 sleep30")
	ck(chief[0].id=="6197087" and chief[0].amount==200,"actual chief speed200")
	var role=Role.new();role.load_local(src)
	var g=Growth.new().setup(b);g.initials=birth;var p=role.candidate(g,5,0,"内丹验").profile
	# The following is a controlled comparator using an actual existing raw
	# starter row and synthetic journal counts; separate from the host run.
	var pet=p.pets.starter;var uid=pet.birth6.uid
	var journal=J.fresh();var entry=J.put(journal,pet,"starter",birth,true)
	if entry.is_empty():printerr("missing birth");quit(3);return
	entry.entered=true;entry.wins=6;entry.earned=120;p[J.KEY]=journal
	var q=c.quote(p,"starter");ck(q.ok and q.gain==30000 and q.after_rank==1,"local wins credit first threshold")
	if not q.ok:quit(4);return
	var before=p.duplicate(true)
	ck(not c.commit(p,q,func(_x):return {"ok":false}).ok and p==before,"failed save never consumes")
	ck(c.commit(p,q,func(_x):return {"ok":true}).ok and p.pets.starter[Core.KEY].points==30000 and p.pets.starter[Core.KEY].claimed_wins==6,"commit one actual receipt")
	ck(not c.commit(p,q,func(_x):return {"ok":true}).ok and p.pets.starter.birth6==before.pets.starter.birth6 and p.pets.starter.total_stars==before.pets.starter.total_stars,"no duplicate or source mutation")
	var some=c.effects(p,"starter",p.pets.starter)
	var sim=Sim.new().setup(b);sim.start(p,13)
	var base=Sim.new().setup(b);base.start(before,13)
	ck(some.spd==200 and sim.units.pet1.spd-base.units.pet1.spd==200 and sim.units.pet1.core_rank==1,"actual starter source speed affects initiative unit")
	var read=JSON.parse_string(JSON.stringify(p))
	ck(c.view(read,"starter").rank==1 and c.view(read,"starter").available==0,"cold numeric JSON preserves individual")
	read.pets.starter[Core.KEY].uid+="bad"
	ck(c.effects(read,"starter",read.pets.starter).is_empty(),"forged other UID no effect")
	print("PET_CORE_GUARD ",JSON.stringify({"checks":n,"fails":errors,"species":c.plans.size(),"codes":c.skills.size(),"thresholds":c.thresholds.size()}));quit(0 if errors.is_empty() else 1)
