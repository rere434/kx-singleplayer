extends SceneTree
const R=preload("res://game/sleep_draughts.gd")
const A=preload("res://game/alchemy.gd")
class RollProbe:
	extends RefCounted
	var rng=RandomNumberGenerator.new()
	var round_no=3
	func _ev(e:Array,kind:String,a:String,t:String,id:String,amount:int=0):e.append({"kind":kind,"actor":a,"target":t,"skill":id,"amount":amount})
var checks=0
var fail=[]
var tally={}
func ck(v:bool,why:String):
	checks+=1
	if not v:printerr("SLEEP_GUARD_FAIL ",why);fail.append(why)
func _initialize():call_deferred("run")
func put(path:String,s:String):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(s);f.close()
func run():
	var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var medicines=R.new()
	ck(medicines.load_source(src) and medicines.items.size()==27,"all 27 raw original resistance items; five sleep separately checked")
	var model=A.new()
	if not model.load_local(src,"","").ok:printerr(model.reason);quit(2);return
	ck(model.recipes.size()==79 and model.verified_herbs.size()==199,"all 79 original recipes + 199 exact raw herbs")
	var all_points=[3,5,5,8,9]
	for i in 5:
		var id=str(1100060+i);var rid=str(11301+i);var result=model.recipes.get(rid,{})
		ck(medicines.items.get(id,{}).get("amount",0)==all_points[i] and result.get("amount",0)==all_points[i] and result.get("grade",0)==i+2 and result.get("stat","")=="sleep_resist","exact source points/boiler/recipe "+id)
	var p=RollProbe.new();var q=RollProbe.new();var attacker={"id":"enemy1"}
	# Controlled status/RNG arithmetic fixture only; real item use has separate true host test.
	var u={"id":"pet1","side":"ally","source_pet_id":"own","hp":100,"atk":100,"def":100,"spd":100,"sleep":2,"bind":1,R.UNIT:{"item":"1100064","points":9,"pct":9,"started":2,"expires":13,"roster":"own","uid":"private-guard-fixture"}}
	var old=u.duplicate(true)
	var draws_exact=true;var outcomes=true;var native_core=0;var combined=0
	for i in 1000:
		p.rng.seed=i;q.rng.seed=i
		var expected=q.rng.randf()<.39
		var e=[];var actual=R.resists_sleep(p,e,attacker,u,"6101173",30)
		if p.rng.state!=q.rng.state:draws_exact=false
		if actual!=expected:outcomes=false
		if actual:
			combined+=1
			if e.size()!=1 or e[0].get("sleep_resist_pct",0)!=39:outcomes=false
		q.rng.seed=i
		if q.rng.randf()<.30:native_core+=1
	ck(draws_exact and outcomes and combined>=native_core and u==old,"one native core+9pct draw, no stat changes or cure of existing controls")
	tally={"native_30_of_1000":native_core,"combined_39_of_1000":combined,"note":"equal seeds; controlled arithmetic not empirical server rate"}
	var none=u.duplicate(true);none.erase(R.UNIT);p.rng.seed=11;var rng=p.rng.state
	ck(not R.resists_sleep(p,[],attacker,none,"6101173") and p.rng.state==rng,"no buff/core: preserves old RNG sequence")
	p.rng.seed=11;q.rng.seed=11;var expected=q.rng.randf()<.3;var e=[]
	ck(R.resists_sleep(p,e,attacker,none,"6101173",30)==expected and p.rng.state==q.rng.state,"core-only same old RNG path")
	p.rng.seed=55;q.rng.seed=55;q.rng.randf()
	ck(R.resists_sleep(p,[],attacker,u,"6101173",95) and p.rng.state==q.rng.state,"combined maximum100 still one draw")
	ck(R.bonus_pct(u,2)==9 and R.bonus_pct(u,12)==9 and R.bonus_pct(u,13)==0,"partial current + ten complete rounds, inactive boundary")
	var other=u.duplicate(true);other.source_pet_id="next-pet"
	ck(R.bonus_pct(other,3)==0,"old marker not transferable to different seat occupant")
	other=u.duplicate(true);other.side="enemy"
	ck(R.bonus_pct(other,3)==0,"enemy not eligible")
	other=u.duplicate(true);other[R.UNIT].pct=99
	ck(R.bonus_pct(other,3)==0,"malformed conversion not admitted")
	other=u.duplicate(true);other.hp=0
	ck(R.bonus_pct(other,3)==0,"defeated target no active resistance")
	R.expire(u,13);old.erase(R.UNIT)
	ck(u==old,"expiry only marker, no other control or stats reset")
	put(R.SLEEP_LOCAL,'{"full_rounds":7,"resist_pct_per_point":2}')
	ck(R.rules().full_rounds==7 and R.rules().resist_pct_per_point==2,"config valid independent points/time")
	var pv={"inventory":{},"wins":1,"claimed":["guard-fixture"],"gold":999}
	var bad_p=pv.duplicate(true);bad_p.inventory["1100060"]=-1
	ck(not model.valid(bad_p),"invalid new product count")
	var quote=model.quote(pv,"11301","collect",true);var prior=pv.duplicate(true)
	put(R.SLEEP_LOCAL,'{"enabled":false}')
	ck(quote.ok and not model.commit(pv,quote.token,true,func(_x):return {"ok":true}).ok and pv==prior,"config disabled after preview prevents stale craft acquisition")
	ck(medicines.load_source(src) and not medicines.items.has("1100060") and medicines.items.has("1100050") and model.load_local(src,"","").ok and not model.recipes.has("11301") and model.recipes.has("10905") and model.recipes.size()==74,"disabled family doesn't disable previous HP/MP/direct chains")
	put(R.SLEEP_LOCAL,'{"full_rounds":11}')
	ck(R.rules().is_empty(),"forbid invalid >10 raw rounds")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.SLEEP_LOCAL))
	var tmp=DirAccess.create_temp("kx-resistance-source-");tmp.make_dir_recursive("ini/sdb_tsv");var base=tmp.get_current_dir()
	DirAccess.copy_absolute(src.path_join("ini/PrescriptionType.ini"),base.path_join("ini/PrescriptionType.ini"))
	DirAccess.copy_absolute(src.path_join("version.dat"),base.path_join("version.dat"))
	var raw=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"));var rows=raw.split("\n");var modified=[]
	for line in rows:
		modified.append(line.replace("增加5点对睡眠的抗性","增加7点对睡眠的抗性") if line.begins_with("1100062\t") else line)
	var tab=base.path_join("ini/sdb_tsv/ItemType.tsv")
	put(tab,"\n".join(modified))
	ck(model.load_local(base,"","").ok and model.recipes.has("11302") and not model.recipes.has("11303") and not model.recipes.has("11305") and model.recipes.has("10905") and model.recipes.size()==76,"raw vs website conflict refuses substituted row and dependent recipes only")
	print("SLEEP_DRAUGHTS_GUARD ",JSON.stringify({"checks":checks,"failures":fail,"controlled":tally}))
	quit(0 if fail.is_empty() else 1)
