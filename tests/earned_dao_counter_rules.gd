extends "res://tests/pet_book_counter_rules.gd"
const P=preload("res://game/pet_core_counter_proof.gd")
const D=preload("res://game/pet_core_counter.gd")
const Caption=preload("res://fx/earned_dao_counter_labels.gd")
const Core=preload("res://game/pet_core.gd")
const Book=preload("res://rules/rule_book.gd")
class Mini extends MiniBattle:
	var core_counter_contacts={};var counter_rules={"per_round":2,"damage_pct":50}
func done():
	print("EARNED_DAO_COUNTER_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):path=x.trim_prefix("--asset-root=")
		elif x.begins_with("--seed="):seed=x.trim_prefix("--seed=")
	if not ck(path.is_absolute_path() and FileAccess.file_exists(seed),"original roots and certified paid counter slot"):done();return
	var raw=FileAccess.get_file_as_bytes(seed);var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var pet=p.pets.starter;var uid=pet.birth6.uid;var coupon=pet[B.MARK][C.SKU]
	var book=Book.new();book.setup();var native=book.load_native_traits(path);var births=Birth.new();births.open(path);book.attach_egg_source(path,births);var core=book.pet_core
	if not ck(native.ok and core.record(pet).uid==uid and core.journal_record(p,"starter",pet).wins==27,"genuine participant, own 27 victories not player count alone"):done();return
	ck(Core.rank_for(99499)==3 and Core.rank_for(99500)==4 and Core.rank_for(169499)==4 and Core.rank_for(169500)==5,"inclusive source thresholds")
	for typ in ["402700","301800","201700"]:
		var f=core.source_plan(typ,4);var g=core.source_plan(typ,5)
		ck(f.any(func(x):return x.id==P.IMMUNE and x.get("effect")=="earned_counter") and not f.any(func(x):return x.id==P.RESPONSE) and g.any(func(x):return x.id==P.RESPONSE and x.get("effect")=="earned_counter"),"both Dao mirrors and native passives verified at own grade "+typ)
	ck(not core.source_plan("200110",5).any(func(x):return x.id in [P.IMMUNE,P.RESPONSE]),"same nominal rank on firecloud does not grant unlisted skills")
	var normal=core.quote(p,"starter");ck(normal.get("gain")==135000 and normal.get("after_rank")==4 and normal.get("use")==27,"default 5000 independently yields only immunity")
	var profile=p.duplicate(true);var seedpet=profile.pets.starter;var d=core.record(seedpet);d.claimed_wins=27;d.points=175500;seedpet[Core.KEY]=d # controlled threshold comparator only; never written to disk
	var e=core.effects(profile,"starter",seedpet);if not ck(e.rank==5 and e.counter_passives.has(P.IMMUNE) and e.counter_passives.has(P.RESPONSE),"derived from checked individual research record, not the book"):done();return
	var v={"id":"pet1","side":"ally","source_type":"402700","source_pet_id":"starter","source_appearance":"monster_537","birth_source_uid":uid,"hp":1000,"max_hp":1000,"mp":80,"max_mp":80,"atk":45,"def":32,"spd":47}
	P.install(v,seedpet,e);B.apply_entry(v,profile,"starter",seedpet,births,path);ck(P.has_skill(v,P.IMMUNE) and P.has_skill(v,P.RESPONSE) and v[C.FLAG].book_proof==coupon,"actual skillbook recipient and two exact separate Dao rows coexist")
	var u={"id":"enemy1","side":"enemy","hp":3000,"source_appearance":"monster_480",C.Legacy.MELEE:true};var sim=Mini.new();sim.units={"enemy1":u,"pet1":v}
	var a=hit(sim,v,u);ck(D.answer(sim,a,u,v,0) and sim.rng.n==0 and a[-1].skill==P.RESPONSE and sim.count==1 and u.hp==2935,"first real eligible contact in window guaranteed, exactly one configured hit")
	var snap={"units":[v.duplicate(true),u.duplicate(true)],"round":sim.round_no};var looks={"enemy1":"monster_480","pet1":"monster_537"};var cue=a.duplicate(true);cue.push_front({"kind":"cast","actor":"enemy1","target":"pet1","skill":"attack"})
	ck(Caption.label(snap,looks,cue,2)=="内丹 · 首次必反","exact genuine contact plus bound individual produces readable source, not cast art")
	var fake=cue.duplicate(true);fake[2].uid="different";ck(Caption.label(snap,looks,fake,2).is_empty(),"a swapped sibling is not attributed combat feedback")
	fake=cue.duplicate(true);fake[0].skill="100003";ck(Caption.label(snap,looks,fake,2).is_empty(),"ordinary-looking damage without real attack receipt never displays source")
	var o=a.duplicate(true);ck(D.answer(sim,a,u,v,0) and a==o and sim.count==1,"one incoming action cannot double-retaliate on replay")
	sim.rng.next=30;a=hit(sim,v,u);ck(D.answer(sim,a,u,v,0) and sim.rng.n==1 and a[-1].phase=="dao_counter" and sim.count==2,"second original threshold draw30 hits once")
	sim.rng.next=31;a=hit(sim,v,u);ck(D.answer(sim,a,u,v,0) and sim.rng.n==2 and sim.count==2 and a[-1].sequence==3 and not a[-1].triggered,"31 misses but reaction owned; prevents free extra legacy/book roll")
	ck(sim.pet_counter_record.is_empty() and not v.has(C.Legacy.TURN),"unselected skill never advances hidden book/legacy counter")
	for token_ in ["6100035","900003","6198400","6100011","thorns","100003"]:
		a=hit(sim,v,u,15,token_);ck(not D.answer(sim,a,u,v,0) and sim.core_counter_contacts[uid].count==3,"no recursive or magic contact "+token_)
	for amt in [0,-4]:
		a=hit(sim,v,u,amt);ck(not D.answer(sim,a,u,v,0),"requires real positive HP loss")
	a=hit(sim,v,u);a.append({"kind":"defeat","target":"pet1"});ck(not D.answer(sim,a,u,v,0),"even revived same body cannot respond to lethal action")
	v.sleep=1;ck(not D.answer(sim,hit(sim,v,u),u,v,0),"control disables counter");v.erase("sleep")
	u[C.Legacy.MELEE]=false;ck(not D.answer(sim,hit(sim,v,u),u,v,0),"not permitted from ranged attacks");u[C.Legacy.MELEE]=true
	var badpeer=v.duplicate(true);badpeer.birth_source_uid="different";sim.units.pet1=badpeer;ck(not P.has_skill(badpeer,P.IMMUNE) and not D.answer(sim,hit(sim,badpeer,u),u,badpeer,0),"same species or seat does not inherit UID skills");sim.units.pet1=v
	sim.round_no=2;a=hit(sim,v,u);ck(D.answer(sim,a,u,v,0) and sim.rng.n==2 and sim.count==3 and sim.core_counter_contacts[uid].count==1,"actual new round grants new first; late summon same UID same round does not reset")
	v[C.Legacy.MELEE]=true;sim.actor="pet1";a=hit(sim,u,v);var hp=v.hp;var n=sim.count;C.Legacy.after_basic(sim,a,v,u,0);ck(sim.count==n and v.hp==hp and a[-1].kind=="counter_immune" and a[-1].actor=="pet1" and a[-1].skill==P.IMMUNE and a[-1].uid==uid,"pet attacking an eligible generic-countering enemy is protected by own exact native immunity, not confusing defender")
	var icue=a.duplicate(true);icue.push_front({"kind":"cast","actor":"pet1","target":"enemy1","skill":"attack"});snap={"units":[v.duplicate(true),u.duplicate(true)],"round":sim.round_no}
	ck(Caption.label(snap,looks,icue,2)=="内丹 · 反击免疫","incoming response is blocked, caption belongs only to actual attacker")
	var old=p.duplicate(true);var wrong=old.pets.starter;wrong[Core.KEY]=d.duplicate();wrong[Core.KEY].uid="switched";ck(core.effects(old,"starter",wrong).is_empty(),"invalid independent UID record cannot add counter")
	var cfg=P.settings();ck(cfg.enabled and cfg.first_window=="round" and cfg.damage_pct==50,"clearly named tunable defaults, not 5670 damage")
	var base=JSON.parse_string(FileAccess.get_file_as_string(P.BASE))
	for overlay in [{"damage_pct":0},{"damage_pct":201},{"first_window":"cooldown"},{"enabled":1},{"set_original_rate":100}]:
		ck(P.config(base,overlay).is_empty(),"reject malformed/unrecognized runtime config")
	ck(P.config(base,{"first_window":"battle","damage_pct":80}).damage_pct==80,"alternative local window and power")
	ck(FileAccess.get_file_as_bytes(seed)==raw,"original data, mastery and earned signed save untouched by all controlled fixtures");done()
