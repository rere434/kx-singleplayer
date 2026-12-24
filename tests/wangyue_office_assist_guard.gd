extends "res://tests/trio_branch_logic.gd"
const O=preload("res://game/pet_offices.gd")
const W=preload("res://game/wangyue_office_assist.gd")
const Aid=preload("res://game/school_assistance.gd")
func finish():
	print("WANGYUE_OFFICE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":failures,"evidence":evidence,"scope":"controlled source/rank and battle fixtures, not naturally earned stars"}))
	quit(0 if failures.is_empty() else 1)
func config(x):
	var f=FileAccess.open(W.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(x));f.close()
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-m57-shadow-guard-"),"isolated guard only"):finish();return
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	var b=Book.new();b.setup();var g=Growth.new().setup(b)
	g.load_birth_source(src,"");b.attach_egg_source(src,g.initials)
	if not ck(b.pet_offices.fresh() and b.pet_offices.admitted.get(W.ID,{})=={W.SPECIES:true} and b.load_school_training(src).ok,"raw exact 5670 species, three files, all prior source training"):finish();return
	var m=b.pet_offices;var cfg=O.cfg();var ranks=m.rows[W.ID][W.SPECIES]
	ck(ranks.size()==101 and W.table_valid(ranks) and ranks[20]==[130,800,100,1,50,900],"six separate raw columns")
	var bad=ranks.duplicate(true);bad[20][4]=130
	ck(not W.table_valid(bad),"not first column, actual fifth")
	ck(not W.valid_typeinfo("[115]\nName=御战将军\n[116]\n协攻伤害+5%"),"names alone cannot admit source")
	for pair in [[0,0],[19,0],[20,500],[21,550],[30,1000],[40,1500],[50,2000],[60,2200],[70,2400],[100,2400]]:
		var e=m.effect(W.ID,{"type":W.SPECIES,"stars":pair[0]},cfg)
		ck(e.get("assist_out_bp")==pair[1] and e.damage_out_bp==0 and e.damage_in_bp==0 and e.opposite_bp==0 and e.def==0 and e.atk==0,"fifth-field only "+str(pair[0]))
	var c=cfg.duplicate();c.general_extended_source=true
	ck(m.effect(W.ID,{"type":W.SPECIES,"stars":100},c).assist_out_bp==3000,"explicit raw extension")
	var role=Role.new();role.load_local(src)
	var p=role.candidate(g,5,0,"御战验证","adventure").profile
	p.level=50;p.gold=1000;p.pets.starter.level=25;p.pets.starter.total_stars=20 # deliberately controlled for positive boundary
	var school=b.combat_school_advanced[5]
	for id in ["501001","500011","500052"]:
		if not ck(learn(school,p,id),"controlled actual transaction "+id):finish();return
	var req=m.plan(p,W.ID,"starter")
	if not ck(not req.is_empty() and m.commit(p,req,func(_v):return {"ok":true}).ok,"controlled valid own original appointment"):finish();return
	var uid=p.pets.starter.birth6.uid
	var before=p.duplicate(true);before.erase(O.KEY)
	var state0=Sim.new().setup(b);state0.start(before,55);focus(state0,"hero1")
	for mode in ["relative","additive","off"]:
		config({"damage_mode":mode})
		var s=Sim.new().setup(b);s.start(p,55);focus(s,"hero1")
		var u=s.units.hero1;var pet=s.units.pet1;var sk=s._skill(W.SKILL);var part=W.verified_part(u,pet,W.SKILL)
		if not ck(not part.is_empty() and part.uid==uid and W.verified_part(u,pet,"100007").is_empty() and W.verified_part(u,pet,"600007").is_empty() and W.verified_part(u,pet,"attack").is_empty(),"scoped owner only and actual UID"):finish();return
		var other=u.duplicate(true);other.source_type="yuan";ck(W.verified_part(other,pet,W.SKILL).is_empty(),"Yuan refused")
		other=u.duplicate(true);other.id="hero2";ck(W.verified_part(other,pet,W.SKILL).is_empty(),"companion refused")
		var alternate=pet.duplicate(true);alternate.assist_uid="different-verified-fighter";ck(W.verified_part(u,alternate,W.SKILL).uid==uid,"office and current deployed attacker are independent")
		alternate.assist_uid="";ck(W.verified_part(u,alternate,W.SKILL).is_empty(),"unidentified main UID refused")
		alternate.assist_uid=uid;alternate.hp=0;ck(W.verified_part(u,alternate,W.SKILL).is_empty(),"dead primary refused")
		var pp=pet.mp;var up=u.mp
		var res=s.act(W.SKILL,s.targets(W.SKILL)[0])
		if not ck(res.ok and u.mp==up-int(sk.cost) and pet.mp==pp,"real simulation one mana payment"):finish();return
		var cast=res.events.filter(func(e):return e.kind=="cast" and e.skill==W.SKILL)[0]
		var proof=cast.get("shadow_office",{})
		var hits=res.events.filter(func(e):return e.kind=="damage" and e.skill==W.SKILL)
		if not ck(proof.get("uid")==uid and proof.mode==mode and proof.bp==(0 if mode=="off" else 500) and hits.size()==proof.hits.size() and not hits.is_empty(),"one scale receipt per actual target"):finish();return
		for row in proof.hits:
			var wanted=maxi(1,roundi(row.raw_attack*.30*(1.05 if mode=="relative" else 1.0)+(row.raw_attack*.05 if mode=="additive" else 0.)))
			ck(wanted==row.boosted and hits.any(func(e):return e.target==row.target and e.actor=="pet1" and e.amount<=wanted),"one total after source ratio, actual HP applied")
		evidence[mode]=proof.hits
	var unassigned=state0.units.hero1
	ck(W.verified_part(unassigned,state0.units.pet1,W.SKILL).is_empty(),"no saved assignment no buff")
	for bad_rule in [{"damage_mode":"guessed"},{"extra":50},{"damage_mode":true}]:
		config(bad_rule)
		ck(W.cfg().is_empty() and m.effect(W.ID,{"type":W.SPECIES,"stars":70},cfg).assist_out_bp==0,"invalid local configuration no new buff")
	ck(W.damage(1000,30,{"assist_mode":"relative","assist_out_bp":500})==315 and W.damage(1000,30,{"assist_mode":"additive","assist_out_bp":500})==350 and W.damage(1000,30,{})==300,"explicit 1000*30 percent examples")
	finish()
