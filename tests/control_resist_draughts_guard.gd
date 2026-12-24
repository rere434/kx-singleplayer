extends SceneTree
const R=preload("res://game/sleep_draughts.gd")
const A=preload("res://game/alchemy.gd")
const School=preload("res://game/school_control.gd")
class Probe:
	extends RefCounted
	var rng=RandomNumberGenerator.new()
	var round_no=3
	func _ev(e:Array,kind:String,a:String,t:String,id:String,amount:int=0):e.append({"kind":kind,"actor":a,"target":t,"skill":id,"amount":amount})
var checks=0;var fail=[];var result={}
func ck(v:bool,why:String):
	checks+=1
	if not v:fail.append(why);printerr("CONTROL_RESIST_GUARD_FAIL ",why)
func put(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func _initialize():call_deferred("run")
func mark(id:String,points:int,start:int)->Dictionary:return {"item":id,"points":points,"pct":points,"started":start,"expires":start+11,"roster":"own","uid":"controlled-guard-fixture"}
func run():
	var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var model=A.new()
	if not model.load_local(src,"","").ok:printerr(model.reason);quit(1);return
	ck(model.recipes.size()==81 and model.verified_herbs.size()==202 and model.resist.items.size()==27,"complete real 81 recipes,202 original material variants,27 native resistance medicines")
	var points=[3,5,7,8,9]
	for g in [R.STONE,R.CONFUSION]:
		for i in 5:
			var id=str((1100055 if g==R.STONE else 1100050)+i);var rid=str((11201 if g==R.STONE else 11101)+i)
			var q=model.recipes.get(rid,{})
			ck(q.get("amount")==points[i] and q.get("stat")==g+"_resist" and q.get("grade")==i+2 and q.get("product")==id and model.resist.items[id].amount==points[i],"source raw match "+rid)
	var u={"id":"pet1","name":"真实机制夹具","side":"ally","source_pet_id":"own","hp":100,"sleep":1,"bind":2,"school_control_status":{"300027":{"turns":1},"300028":{"turns":2}}}
	u[R.UNIT]=mark("1100064",9,1);u[R.unit_key(R.STONE)]=mark("1100059",9,2);u[R.unit_key(R.CONFUSION)]=mark("1100054",9,3)
	var unchanged=u.duplicate(true)
	var who={"id":"enemy1"}
	var a=Probe.new();var b=Probe.new()
	for g in [R.STONE,R.CONFUSION]:
		var spell=School.STONE if g==R.STONE else School.CONFUSE
		var exact=true;var orig=0;var treated=0
		for seed in range(1000):
			a.rng.seed=seed;b.rng.seed=seed
			var roll=b.rng.randf();var events=[]
			var hit=R.resists_school(a,events,who,u,spell,g,30)
			if a.rng.state!=b.rng.state or hit!=(roll<.39):exact=false
			if roll<.30:orig+=1
			if hit:
				treated+=1
				if events.size()!=1 or events[0].get("core_resist_pct",0)!=30 or events[0].get(g+"_resist_pct",0)!=39:exact=false
		ck(exact and treated>=orig and unchanged==u,"same native core roll, extra9, no existing status cure or stat edits "+g)
		result[g]={"core30":orig,"with39":treated}
		var none=u.duplicate(true);none.erase(R.unit_key(g));a.rng.seed=88;var state=a.rng.state
		ck(not R.resists_school(a,[],who,none,spell,g,0) and a.rng.state==state,"other family not misused, no extra RNG "+g)
		a.rng.seed=88;b.rng.seed=88;var core_roll=b.rng.randf();var e=[]
		ck(R.resists_school(a,e,who,none,spell,g,50)==(core_roll<.5) and a.rng.state==b.rng.state,"core-only original random behavior "+g)
		a.rng.seed=17;b.rng.seed=17;b.rng.randf()
		ck(R.resists_school(a,[],who,u,spell,g,95) and a.rng.state==b.rng.state,"cap100 but existing single roll retained "+g)
	ck(R.bonus_pct(u,11)==9 and R.bonus_pct(u,11,R.STONE)==9 and R.bonus_pct(u,11,R.CONFUSION)==9,"all three independent same real seat metadata")
	R.expire(u,12)
	ck(not u.has(R.UNIT) and R.bonus_pct(u,12,R.STONE)==9 and R.bonus_pct(u,12,R.CONFUSION)==9,"only first expires on its own boundary")
	R.expire(u,13)
	ck(not u.has(R.unit_key(R.STONE)) and R.bonus_pct(u,13,R.CONFUSION)==9,"second expiry leaves third")
	R.expire(u,14)
	ck(not u.has(R.unit_key(R.CONFUSION)) and u.school_control_status==unchanged.school_control_status and u.sleep==unchanged.sleep and u.bind==unchanged.bind,"all expire without clearing harmful states")
	var wrong=unchanged.duplicate(true);wrong.source_pet_id="new-pet"
	ck(R.bonus_pct(wrong,3,R.STONE)==0 and R.bonus_pct(wrong,3,R.CONFUSION)==0,"old markers can't transfer to other active individual")
	var bad=unchanged.duplicate(true);bad[R.unit_key(R.STONE)].item="1100054"
	ck(R.bonus_pct(bad,3,R.STONE)==0 and R.bonus_pct(bad,3,R.CONFUSION)==9,"cross-family malformed marker refused")
	# Independent local policy change, including old M44 compatibility.
	var p={"inventory":{},"wins":2,"claimed":["private-a","private-b"],"gold":300}
	var quote=model.quote(p,"11201","collect",true);var prior=p.duplicate(true)
	put(R.CONTROL_LOCAL,'{"stone_enabled":false}')
	ck(quote.ok and not model.commit(p,quote.token,true,func(_x):return {"ok":true}).ok and prior==p,"one-group disable after preview blocks only that stale action")
	ck(model.load_local(src,"","").ok and model.recipes.size()==76 and model.recipes.has("11105") and model.recipes.has("11305") and not model.recipes.has("11201"),"only disabled stone chain removed; sleep and confusion preserved")
	put(R.CONTROL_LOCAL,'{"stone_full_rounds":6,"confusion_resist_pct_per_point":2}')
	ck(R.for_group(R.STONE).full_rounds==6 and R.for_group(R.CONFUSION).resist_pct_per_point==2 and R.for_group(R.SLEEP).full_rounds==10,"separate locally tunable durations and point conversion")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.CONTROL_LOCAL))
	var fixture=DirAccess.create_temp("kx-control-resistance-source-");fixture.make_dir_recursive("ini/sdb_tsv");var dst=fixture.get_current_dir()
	DirAccess.copy_absolute(src.path_join("ini/PrescriptionType.ini"),dst.path_join("ini/PrescriptionType.ini"))
	DirAccess.copy_absolute(src.path_join("version.dat"),dst.path_join("version.dat"))
	var text=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"));var rows=[]
	for row in text.split("\n"):
		rows.append(row.replace("增加3点对石化的抗性","增加4点对石化的抗性") if row.begins_with("1100055\t") else row)
	put(dst.path_join("ini/sdb_tsv/ItemType.tsv"),"\n".join(rows))
	ck(model.load_local(dst,"","").ok and model.recipes.size()==74 and not model.recipes.has("11205") and model.recipes.has("11105") and model.recipes.has("11305"),"source stone root mismatch blocks dependents only")
	print("CONTROL_RESIST_GUARD ",JSON.stringify({"checks":checks,"failures":fail,"controlled":result}));quit(0 if fail.is_empty() else 1)
