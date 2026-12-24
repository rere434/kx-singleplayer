extends "res://tests/control_resist_draughts_guard.gd"
func run():
	var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	var model=A.new()
	if not model.load_local(src,"","").ok:printerr(model.reason);quit(1);return
	if "--without-trap" in OS.get_cmdline_user_args():
		ck(not R.ice_source_ok(src) and model.recipes.size()==73+int(model.recipes.has("10201"))+int(model.recipes.has("10202")) and not model.recipes.has("11501") and model.resist.items.size()==21,"earlier engine without actual ground trap stays closed")
		print("ICE_DRAUGHT_DISABLED_WITHOUT_TRAP ",JSON.stringify({"checks":checks,"failures":fail}));quit(0 if fail.is_empty() else 1);return
	ck(R.ice_source_ok(src) and model.recipes.size()==81 and model.verified_herbs.size()==202 and model.resist.items.size()==27,"integrated verified trap and 81 actual raw prescriptions,202 herbs,27 resist drugs")
	var points=[3,6,9,12,15,20]
	for i in 6:
		var id=str(1100071+i);var rid=str(11501+i);var q=model.recipes.get(rid,{})
		ck(q.get("amount")==points[i] and q.get("stat")=="ice_resist" and q.get("grade")==i+2 and q.get("product")==id and model.resist.items.get(id,{}).get("amount")==points[i],"actual ice raw row "+rid)
	var u={"id":"pet1","name":"same owned pet guard fixture","side":"ally","source_pet_id":"own","assist_uid":"controlled-guard-fixture","ice_draught_owner_uid":"controlled-guard-fixture","hp":300,"trap_frozen":{"turns":1},"trap_burning":{"turns":2,"power":30}}
	var ik=R.unit_key(R.ICE)
	u[ik]=mark("1100076",20,2);u[R.unit_key(R.POISON)]=mark("1100070",20,3);u[R.UNIT]=mark("1100064",9,1)
	var before=u.duplicate(true);var who={"id":"enemy1","side":"enemy"};var a=Probe.new();var b=Probe.new();var sum=0;var exact=true
	for seed_ in 1000:
		a.rng.seed=seed_;b.rng.seed=seed_;var roll=b.rng.randf();var ev=[]
		var blocked=R.resists_ice(a,ev,who,u,"501224",30)
		if blocked!=(roll<.50) or a.rng.state!=b.rng.state:exact=false
		if blocked:
			sum+=1
			if ev.size()!=1 or ev[0].get("ice_draught_pct")!=20 or ev[0].get("combined_resist_pct")!=50 or ev[0].get("school_resist_pct")!=30:exact=false
	ck(exact and sum>0 and sum<1000 and before==u,"one combined post-hit 50% draw; no mutation of existing freeze or burning (controlled combinatorial probe, actual medicated pets do not learn school passive)")
	result={"fixed_seed_50_of_1000":sum}
	a.rng.seed=99;var initial=a.rng.state
	ck(not R.resists_ice(a,[],who,u,"501225",30) and a.rng.state==initial,"fire not ice; no damage resist or extra draw")
	var ally={"id":"hero1","side":"ally"}
	ck(not R.resists_ice(a,[],ally,u,"501224",30) and a.rng.state==initial,"same-side trap never accepted")
	var q=u.duplicate(true);q.erase(ik)
	ck(not R.resists_ice(a,[],who,q,"501224",0) and a.rng.state==initial,"unmedicated native no-resistance path unchanged")
	q=u.duplicate(true);q.ice_draught_owner_uid="different"
	ck(R.bonus_pct(q,3,R.ICE)==0,"different actual battle UID refuses medicine state")
	q=u.duplicate(true);q.source_pet_id="other"
	ck(R.bonus_pct(q,3,R.ICE)==0,"different roster cannot inherit marker")
	q=u.duplicate(true);q.assist_uid="another-birth"
	ck(R.bonus_pct(q,3,R.ICE)==0,"verified birth identity mismatch rejects")
	q=u.duplicate(true);q[ik].item="1100070"
	ck(R.bonus_pct(q,3,R.ICE)==0,"poison pill cannot masquerade as ice")
	q=u.duplicate(true);q[ik].pct=100
	a.rng.seed=27;b.rng.seed=27;b.rng.randf()
	ck(R.bonus_pct(q,3,R.ICE)==100 and R.resists_ice(a,[],who,q,"501224",0) and a.rng.state==b.rng.state,"saturated 100% one post-hit draw only")
	R.expire(u,12)
	ck(not u.has(R.UNIT) and R.bonus_pct(u,12,R.ICE)==20 and R.bonus_pct(u,12,R.POISON)==20,"sleep expires independently")
	R.expire(u,13)
	ck(not u.has(ik) and not u.has("ice_draught_owner_uid") and R.bonus_pct(u,13,R.POISON)==20 and u.trap_frozen==before.trap_frozen and u.trap_burning==before.trap_burning,"ice expiry only its marker; no status removal")
	var p={"inventory":{},"wins":8,"claimed":["a","b","c","d","e","f","g","h"],"gold":800}
	var quote=model.quote(p,"11501","collect",true);var unchanged=p.duplicate(true)
	put(R.ICE_LOCAL,'{"enabled":false}')
	ck(quote.ok and not model.commit(p,quote.token,true,func(_x):return {"ok":true}).ok and unchanged==p,"disable after preview rejects stale spend")
	ck(model.load_local(src,"","").ok and model.recipes.size()==75 and model.recipes.has("11406") and not model.recipes.has("11501"),"disable only six ice recipes")
	put(R.ICE_LOCAL,'{"full_rounds":4,"resist_pct_per_point":7}')
	ck(R.for_group(R.ICE).full_rounds==4 and R.for_group(R.ICE).resist_pct_per_point==7 and R.for_group(R.POISON).full_rounds==10,"independent local points/rounds")
	put(R.ICE_LOCAL,'{"full_rounds":0}')
	ck(R.for_group(R.ICE).is_empty() and R.for_group(R.CONFUSION).enabled,"invalid local ice config isolated")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(R.ICE_LOCAL))
	var d=DirAccess.create_temp("kx-ice-resist-source-");d.make_dir_recursive("ini/sdb_tsv");var root_=d.get_current_dir()
	DirAccess.copy_absolute(src.path_join("ini/PrescriptionType.ini"),root_.path_join("ini/PrescriptionType.ini"));DirAccess.copy_absolute(src.path_join("version.dat"),root_.path_join("version.dat"))
	var raw=FileAccess.get_file_as_string(src.path_join("ini/sdb_tsv/ItemType.tsv"));var lines=[]
	for line in raw.split("\n"):lines.append(line.replace("增加3点对冰的抗性","增加4点对冰的抗性") if line.begins_with("1100071\t") else line)
	put(root_.path_join("ini/sdb_tsv/ItemType.tsv"),"\n".join(lines))
	ck(model.load_local(root_,"","").ok and model.recipes.size()==73 and not model.recipes.has("11506") and model.recipes.has("11406"),"wrong native ice base rejects all six dependents only")
	put(root_.path_join("ini/sdb_tsv/ItemType.tsv"),raw);put(root_.path_join("version.dat"),"5671")
	ck(not R.ice_source_ok(root_) and model.load_local(root_,"","").ok and model.recipes.size()==60,"unverified version locks ice, XP and permanent groups; other previous 60 remain")
	print("ICE_DRAUGHT_GUARD ",JSON.stringify({"checks":checks,"failures":fail,"controlled":result}));quit(0 if fail.is_empty() else 1)
