extends "res://tests/control_resist_draughts_guard.gd"
const Poison=preload("res://game/school_poison.gd")
func run():
	var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var model=A.new()
	if not model.load_local(src,"","").ok:printerr(model.reason);quit(1);return
	ck(model.recipes.size()==79 and model.verified_herbs.size()==199 and model.resist.items.size()==27,"complete real 79 prescriptions,199 original materials,27 actual battle resist medicines")
	var points=[3,6,9,12,15,20]
	for i in 6:
		var id=str(1100065+i);var rid=str(11401+i);var q=model.recipes.get(rid,{})
		ck(q.get("amount")==points[i] and q.get("stat")=="poison_resist" and q.get("grade")==i+2 and q.get("product")==id and model.resist.items[id].amount==points[i],"native full poison row "+rid)
	var u={"id":"pet1","name":"same owned pet guard fixture","side":"ally","source_pet_id":"own","assist_uid":"controlled-guard-fixture","hp":300,"school_support_status":{"300042":{"turns":1,"power":30}},"school_control_status":{"300027":{"turns":1}}}
	var pk=R.unit_key(R.POISON)
	u[pk]=mark("1100070",20,2);u[R.UNIT]=mark("1100064",9,1);u[R.unit_key(R.STONE)]=mark("1100059",9,3)
	var prior=u.duplicate(true);var who={"id":"enemy1"};var a=Probe.new();var b=Probe.new();var sum=0;var exact=true
	for seed_ in 1000:
		a.rng.seed=seed_;b.rng.seed=seed_;var roll=b.rng.randf();var ev=[]
		var blocked=R.resists_poison(a,ev,who,u,Poison.BLOOD)
		if blocked!=(roll<.20) or a.rng.state!=b.rng.state:exact=false
		if blocked:
			sum+=1
			if ev.size()!=1 or ev[0].get("poison_draught_pct")!=20:exact=false
	ck(exact and sum>0 and sum<1000 and prior==u,"one draw on new true poison, never mutates old status")
	result={"fixed_seed_20_of_1000":sum}
	a.rng.seed=99;var initial=a.rng.state
	ck(not R.resists_poison(a,[],who,u,Poison.GROUP) and a.rng.state==initial,"unrelated group injury never treated as toxin")
	var q=u.duplicate(true);q.erase(pk)
	ck(not R.resists_poison(a,[],who,q,Poison.BLOOD) and a.rng.state==initial,"unmedicated native behavior unchanged, not adding RNG")
	q=u.duplicate(true);q.assist_uid="new-birth"
	ck(R.bonus_pct(q,3,R.POISON)==0,"different real birth UID cannot inherit the marker (same roster key edge)")
	q=u.duplicate(true);q.source_pet_id="other"
	ck(R.bonus_pct(q,3,R.POISON)==0,"different roster key cannot inherit marker")
	q=u.duplicate(true);q[pk].item="1100055"
	ck(R.bonus_pct(q,3,R.POISON)==0,"bad cross-group marker refused")
	q=u.duplicate(true);q[pk]=mark("1100069",15,2);q[pk].pct=100
	a.rng.seed=27;b.rng.seed=27;b.rng.randf()
	ck(R.bonus_pct(q,3,R.POISON)==100 and R.resists_poison(a,[],who,q,Poison.BLOOD) and a.rng.state==b.rng.state,"saturated points15*7 ->100 valid even nonmultiple, one draw retained")
	q[pk].pct=99
	ck(R.bonus_pct(q,3,R.POISON)==0,"impossible conversion not accepted")
	R.expire(u,12)
	ck(not u.has(R.UNIT) and R.bonus_pct(u,12,R.POISON)==20 and R.bonus_pct(u,12,R.STONE)==9,"earliest sleep expiry leaves others")
	R.expire(u,13)
	ck(not u.has(pk) and R.bonus_pct(u,13,R.STONE)==9 and u.school_support_status==prior.school_support_status,"poison exact own expiry does not cleanse actual harm or other states")
	var p={"inventory":{},"wins":8,"claimed":["a","b","c","d","e","f","g","h"],"gold":800}
	var quote=model.quote(p,"11401","collect",true);var unchanged=p.duplicate(true)
	put(R.POISON_LOCAL,'{"enabled":false}')
	ck(quote.ok and not model.commit(p,quote.token,true,func(_x):return {"ok":true}).ok and unchanged==p,"disable after quote rejects stale spend")
	ck(model.load_local(src,"","").ok and model.recipes.size()==73 and model.recipes.has("11305") and model.recipes.has("11205") and not model.recipes.has("11401"),"disable only six, never touches other groups")
	put(R.POISON_LOCAL,'{"full_rounds":4,"resist_pct_per_point":7}')
	ck(R.for_group(R.POISON).full_rounds==4 and R.for_group(R.POISON).resist_pct_per_point==7 and R.for_group(R.STONE).full_rounds==10,"independent poison rules")
	put(R.POISON_LOCAL,'{"full_rounds":0}')
	ck(R.for_group(R.POISON).is_empty() and R.for_group(R.CONFUSION).enabled,"bad local policy fails just this group")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.POISON_LOCAL))
	var d=DirAccess.create_temp("kx-poison-resist-source-");d.make_dir_recursive("ini/sdb_tsv");var root_=d.get_current_dir();DirAccess.copy_absolute(src.path_join("ini/PrescriptionType.ini"),root_.path_join("ini/PrescriptionType.ini"))
	DirAccess.copy_absolute(src.path_join("version.dat"),root_.path_join("version.dat"))
	var raw=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"));var lines=[]
	for line in raw.split("\n"):lines.append(line.replace("增加3点对毒素的抗性","增加4点对毒素的抗性") if line.begins_with("1100065\t") else line)
	put(root_.path_join("ini/sdb_tsv/ItemType.tsv"),"\n".join(lines))
	ck(model.load_local(root_,"","").ok and model.recipes.size()==73 and not model.recipes.has("11406") and model.recipes.has("11205"),"wrong foundational source item refuses entire dependency chain only")
	print("POISON_DRAUGHTS_GUARD ",JSON.stringify({"checks":checks,"failures":fail,"controlled":result}));quit(0 if fail.is_empty() else 1)
