extends "res://tests/pet_book_source_rules.gd"
const D=preload("res://game/pet_book_double_strike.gd")
class Rolls:
	var next=10;var calls=0
	func randi_range(a,b):
		assert(a==1 and b==100);calls+=1;return next
class Sim:
	var actor="pet1";var units={};var rng=Rolls.new();var round_no=3;var applications=0
	func _ev(e,kind,a,t,id,amount=0):e.append({"kind":kind,"actor":a,"target":t,"skill":id,"amount":amount})
	func _damage(_u,_v,ratio):return roundi(65*ratio)
	func _apply(e,u,v,id,damage):
		applications+=1;var real=mini(damage,int(v.hp));v.hp-=real;_ev(e,"damage",u.id,v.id,id,real)
		if v.hp==0:_ev(e,"defeat",u.id,v.id,id)
		return true
func done():
	print("PET_BOOK_DOUBLE_GUARDS ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--seed="):seed=arg.trim_prefix("--seed=")
	var bytes=FileAccess.get_file_as_bytes(seed);if not ck(not bytes.is_empty(),"real source save required"):done();return
	var p=JSON.parse_string(bytes.get_string_from_utf8()).profile;var name="starter";var b=Birth.new();b.open(path);var s=B.source(path);var opt=s.facts.get(D.SKU,{}) if s!=null else {}
	if not ck(opt.get("price")==270 and opt.skill==D.ID and opt.percent==10 and opt.attr=="double_basic" and opt.desc.contains("普通攻击"),"independent active-on-normal signature, native 270/10% ordinary two hits"):done();return
	var m=Mall.new();var st=B.new();var write=func(_c):return {"ok":true}
	var money=Mall.ledger(p);var pet=p.pets[name];var uid=pet.birth6.uid
	if not ck(m.prepare(path,true) and m.goods[D.SKU].route=="pet_book" and money.balance>=270 and not st.quote(p,name,D.SKU,path,b).ok,"native catalog; cannot learn an unowned manual"):done();return
	var q=m.quote(p,D.SKU);if not ck(q.ok and m.commit(p,q.token,write).ok,"in-memory real ordinary currency and actual SKU"):done();return
	var orig=Mall.ledger(p);if not ck(orig.spent==money.spent+270 and p.inventory[D.SKU]==1,"only real 270 debit"):done();return
	q=st.quote(p,name,D.SKU,path,b);if not ck(q.ok and st.commit(p,q.token,b,write).ok and not p.inventory.has(D.SKU),"paid manual spent one time, no second debit"):done();return
	var learn=p.pets[name][B.MARK][D.SKU];var rec=B.wallet(p).tickets[learn];ck(rec.recipient==uid and rec.book==D.SKU and not st.quote(p,name,D.SKU,path,b).ok,"immutable learning UID, duplicate study denied")
	pet=p.pets[name];var fighter={"id":"pet1","side":"ally","source_type":pet.type_id,"source_pet_id":name,"birth_source_uid":uid,"hp":540,"max_hp":800,"mp":75,"max_mp":300,"atk":110,"def":55,"spd":50}
	B.apply_entry(fighter,p,name,pet,b,path)
	if not ck(fighter.has(D.FLAG) and fighter[D.FLAG].uid==uid and fighter[D.FLAG].learning_coupon==learn and not fighter.get("book_passives",{}).has(D.ID),"tag signed actual birth, not percentage added to a stat"):done();return
	var other=fighter.duplicate(true);other.erase(D.FLAG);other.erase("book_passives");other.birth_source_uid="other";B.apply_entry(other,p,name,pet,b,path);ck(not other.has(D.FLAG),"same-looking wrong combat UID is never tagged")
	var sim=Sim.new();var foe={"id":"enemy1","side":"enemy","hp":240};sim.units={"pet1":fighter,"enemy1":foe};var base=[{"kind":"damage","actor":"pet1","target":"enemy1","skill":"attack","amount":30}]
	ck(D.eligible(sim,base,fighter,foe,0),"real ordinary landed damage + same living actors")
	for id in ["6100003","6100320","100003","6100035","damage_reflect",D.ID]:
		var not_basic=base.duplicate(true);not_basic[0].skill=id;ck(not D.eligible(sim,not_basic,fighter,foe,0),"no spell/counter/reflected/follow-up recursion: "+id)
	var miss=base.duplicate(true);miss[0].amount=0;ck(not D.eligible(sim,miss,fighter,foe,0),"no zero damage/evasion attempt")
	var dead=base.duplicate(true);dead.append({"kind":"defeat","actor":"pet1","target":"enemy1","skill":"attack"});ck(not D.eligible(sim,dead,fighter,foe,0),"killed or revived recipients not hit as a new instance")
	foe.hp=0;ck(not D.eligible(sim,base,fighter,foe,0),"no corpse");foe.hp=240
	var shadow=foe.duplicate(true);ck(not D.eligible(sim,base,fighter,shadow,0),"not a different target at the same seat")
	var wrong=fighter.duplicate(true);wrong.birth_source_uid="stale";sim.units.pet1=wrong;ck(not D.eligible(sim,base,wrong,foe,0),"no prior summon/replacement tag");sim.units.pet1=fighter
	sim.rng.next=11;var e=base.duplicate(true);D.after_basic(sim,e,fighter,foe,0)
	ck(sim.rng.calls==1 and not e[-1].triggered and e.size()==2 and foe.hp==240,"11 of 100 does not proc; no additional HP/MP expenditure")
	sim.rng.next=10;e=base.duplicate(true);var mp=fighter.mp;D.after_basic(sim,e,fighter,foe,0)
	ck(sim.rng.calls==2 and sim.applications==1 and foe.hp==175 and fighter.mp==mp and e[1].triggered and e[2].amount==65 and e[2].phase=="pet_book_second_hit" and e[2].source_pet_uid==uid,"10 of 100 counts; exactly one additional pipeline contact")
	var snap=e.duplicate(true);D.after_basic(sim,e,fighter,foe,0)
	ck(e==snap and sim.applications==1 and sim.rng.calls==2,"no repeat if same action is inspected again")
	q=m.quote(p,D.SKU);ck(Mall.ledger(p).spent==money.spent+270 and FileAccess.get_file_as_bytes(seed)==bytes,"guard run never writes the actual source slot")
	done()
