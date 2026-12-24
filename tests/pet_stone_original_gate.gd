extends SceneTree
## Actual prior profile for source/matching. Adversarial high-rating and
## raw-star boundary cases are explicitly in-memory test fixtures, never
## manufacturing a high-star player save or performing an ascent.
const Stone=preload("res://game/pet_stone_workshop.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Disk=preload("res://app/persistence.gd")
var passed=0
var failures=[]
func _initialize():call_deferred("run")
func check(b:bool,s:String):
	print("STONE_GATE ",s," ",b)
	if b:passed+=1
	else:failures.append(s)
func run():
	var source="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):source=a.trim_prefix("--source=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	var raw=Disk.read_json(seed);var d=Disk.unpack_slot(raw.value)
	var model=Stone.new()
	if not d.ok or not model.prepare(source):quit(2);return
	var p=d.profile.duplicate(true);var id=""
	for k in p.pets:
		var q=model.pet_preview(p,k)
		if q.ok and q.ordinary_stars==0:id=k;break
	if id=="":quit(2);return
	check(not model.pet_preview(p,id).gate,"genuine prior original 0-star stays locked")
	var pet=p.pets[id];var b=pet.birth6
	# Only in-memory boundary fixture, not a migration or a legitimate
	# 150-star acquisition. Construct a separately valid high initial snapshot.
	for k in Star.KEYS:b.current[k]=b.source.used_bounds[k][1]
	var pol={"schema":Star.POLICY,"power":3,"weights":{"hp":30000,"mp":30000,"atk":30000,"def":30000,"agi":30000}}
	var score=Star.score(b.current,b.source.used_bounds,pol)
	pet[Star.RECORD]={"schema":Star.SCHEMA,"uid":b.uid,"type_id":b.type_id,"client":b.client,"row_sha256":b.row_sha256,
		"bounds":Star.five(b.source.used_bounds),"values":Star.five(b.current),"policy":pol,"score":score.score}
	var q=model.pet_preview(p,id)
	check(q.ok and q.local_assessed and q.local_score>=90000 and q.ordinary_stars==0 and not q.gate,"synthetic 150k local initial cannot unlock original90")
	pet.total_stars=89;check(not model.pet_preview(p,id).gate,"raw89 blocked even with local score")
	pet.total_stars=90;check(model.pet_preview(p,id).gate,"raw90 boundary preview only")
	pet.total_stars=-1;check(not model.pet_preview(p,id).ok,"invalid raw star refuses fallback")
	check(FileAccess.get_sha256(seed)==raw.sha256,"actual prior slot bytes unchanged")
	print("STONE_GATE_DONE ",passed,"/",passed+failures.size());quit(0 if failures.is_empty() else 1)
