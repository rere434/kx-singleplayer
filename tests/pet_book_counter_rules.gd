extends "res://tests/pet_book_source_rules.gd"
const C=preload("res://game/pet_book_counter.gd")
class Rolls:
	var next=20;var n=0
	func randi_range(a,b):
		assert(a==1 and b==100);n+=1;return next
class MiniBattle:
	var units={};var round_no=1;var pet_counter_record={};var actor="enemy1";var rng=Rolls.new();var count=0
	func _ev(e,kind,a,t,id,n=0):e.append({"kind":kind,"actor":a,"target":t,"skill":id,"amount":n})
	func _damage(_v,_u,_r):return 130
	func _apply(e,v,u,id,n):
		count+=1;var got=mini(int(u.hp),n);u.hp-=got;_ev(e,"damage",v.id,u.id,id,got);return true
func hit(s,v,u,w=15,spell="attack"):
	return [{"kind":"damage","actor":u.id,"target":v.id,"skill":spell,"amount":w}]
func done():
	print("PET_COUNTER_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	var raw=FileAccess.get_file_as_bytes(seed);if not ck(not raw.is_empty(),"illegal seed"):done();return
	var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var b=Birth.new();b.open(path);var st=B.new();var cat=Mall.new();var src=B.source(path);var k="starter";var uid=p.pets[k].birth6.uid
	if not ck(src!=null and src.facts.size()==7 and src.facts.get(C.SKU,{}).get("skill")==C.ID and src.facts[C.SKU].percent==20 and src.facts[C.SKU].price==270 and src.facts[C.SKU].desc.contains("最多"),"paid 270 source, multiple native tables: second incoming, 20%, one"):done();return
	var good=C.settings();ck(good.enabled and good.window=="round" and good.melee_only and good.damage_pct==50,"baseline explicit local damage, scope, window")
	var bas=JSON.parse_string(FileAccess.get_file_as_string(C.BASE))
	for patch in [{"damage_pct":0},{"window":"infinite"},{"melee_only":1},{"chance":100}]:ck(C.config(bas,patch).is_empty(),"invalid local rule refuses "+str(patch))
	ck(C.config(bas,{"enabled":false}).enabled==false and C.config(bas,{"window":"battle"}).window=="battle","optional off/scoped")
	for v in [["200300",19,""],["200300",20,"21540"],["200300",60,""],["401100",40,"24220"],["412100",20,"24420"],["00000",50,""]]:
		ck(C.innate(path,v[0],v[1])==v[2],"enrollment by actual character block+star+linked skill "+str(v))
	var qty=int(Mall.ledger(p).balance)
	if not ck(qty>=270 and cat.prepare(path,true) and cat.goods[C.SKU].route=="pet_book" and not st.quote(p,k,C.SKU,path,b).ok,"real eligible shop and only stocked books learn"):done();return
	var yes=func(_x):return {"ok":true}
	var q=cat.quote(p,C.SKU);if not ck(q.ok and cat.commit(p,q.token,yes).ok and p.inventory[C.SKU]==1,"controlled purchase valid 270"):done();return
	q=st.quote(p,k,C.SKU,path,b);if not ck(q.ok and st.commit(p,q.token,b,yes).ok and not p.inventory.has(C.SKU) and Mall.ledger(p).balance==qty-270,"only actual owned book can be learned and consumed"):done();return
	var coupon=p.pets[k][B.MARK][C.SKU];var pet=p.pets[k];var v={"id":"pet1","side":"ally","source_type":pet.type_id,"source_pet_id":k,"birth_source_uid":uid,"hp":500,"max_hp":500,"mp":45,"max_mp":90,"atk":45,"def":32,"spd":47}
	B.apply_entry(v,p,k,pet,b,path)
	if not ck(v.has(C.FLAG) and v[C.FLAG].book_proof==coupon and v[C.FLAG].uid==uid,"signed recipient entry"):done();return
	var u={"id":"enemy1","side":"enemy","hp":500,"source_appearance":"monster_480",C.Legacy.MELEE:true}
	var sim=MiniBattle.new();sim.units={u.id:u,v.id:v};var e=hit(sim,v,u)
	ck(not C.after_basic(sim,e,u,v,0) and e[-1].contact==1 and sim.rng.n==0,"first positive normal hit remains available to legacy counter")
	var e0=e.duplicate(true);ck(not C.after_basic(sim,e,u,v,0) and e==e0 and sim.pet_counter_record[uid].contacts==1,"rechecking identical first action is idempotent")
	e=hit(sim,v,u);ck(C.after_basic(sim,e,u,v,0) and sim.rng.n==1 and sim.count==1 and u.hp==435 and e[-1].skill==C.ID and e[-1].source_pet_uid==uid,"on 20/100 second eligible contact one source counter, return true suppressing duplicate 900003")
	e0=e.duplicate(true);ck(C.after_basic(sim,e,u,v,0) and e==e0 and sim.count==1,"same already answered input may not double apply")
	e=hit(sim,v,u);ck(not C.after_basic(sim,e,u,v,0) and sim.count==1 and sim.rng.n==1,"no third opportunity")
	sim.round_no=2;sim.rng.next=21;e=hit(sim,v,u);C.after_basic(sim,e,u,v,0);e=hit(sim,v,u)
	ck(not C.after_basic(sim,e,u,v,0) and sim.rng.n==2 and sim.count==1 and e[-1].draw==21,"20-percent boundary failure, no suppression of independent ordinary rules")
	var before=sim.pet_counter_record.duplicate(true)
	for sid in [C.ID,"900003","6100011","thorns","100003"]:
		e=hit(sim,v,u,15,sid);ck(not C.after_basic(sim,e,u,v,0) and sim.pet_counter_record==before,"secondary response/cast cannot recursively advance "+sid)
	for h in [0,-2]:
		e=hit(sim,v,u,h);ck(not C.after_basic(sim,e,u,v,0) and sim.pet_counter_record==before,"loss must actually be positive")
	u[C.Legacy.MELEE]=false;e=hit(sim,v,u);ck(not C.after_basic(sim,e,u,v,0) and sim.pet_counter_record==before,"ranged excluded by explicit local setting");u[C.Legacy.MELEE]=true
	v.sleep=1;e=hit(sim,v,u);ck(not C.after_basic(sim,e,u,v,0) and sim.pet_counter_record==before,"controlled body never counters");v.erase("sleep")
	e=hit(sim,v,u);e.append({"kind":"defeat","target":v.id});ck(not C.after_basic(sim,e,u,v,0) and sim.pet_counter_record==before,"death/revival no stale hit")
	var other=v.duplicate(true);other.birth_source_uid="different";sim.units[v.id]=other;e=hit(sim,other,u);ck(not C.after_basic(sim,e,u,other,0) and sim.pet_counter_record==before,"replacement cannot inherit prior pet's skill/counter")
	# One physical seat can change bodies without changing pending ownership.
	sim.units[v.id]=v;sim.round_no=3;e=hit(sim,v,u);C.after_basic(sim,e,u,v,0)
	C.leave(sim,v);ck(sim.pet_counter_record[uid].contacts==0,"leave or death clears half of an individual sequence")
	e=hit(sim,v,u);C.after_basic(sim,e,u,v,0);e=hit(sim,v,u);C.after_basic(sim,e,u,v,0)
	C.leave(sim,v);ck(sim.pet_counter_record[uid].contacts==2 and sim.rng.n==3,"unsummon after a real missed draw cannot refund that attempt")
	var identical=v.duplicate(true);sim.units[v.id]=identical;e=hit(sim,v,u)
	ck(not C.after_basic(sim,e,u,v,0),"old body is not allowed to spend current seat")
	var nat=pet.duplicate(true);nat.type_id="200300";var own=v.duplicate(true);own.source_type=nat.type_id;own.erase(C.FLAG);C.attach(own,nat,src.facts[C.SKU],"","21540");C.attach(own,nat,src.facts[C.SKU],coupon)
	ck(own[C.FLAG].book_proof==coupon and own[C.FLAG]["trait"]=="21540" and own[C.FLAG].skill==C.ID,"same resolved innate link and paid lesson coalesce in one action flag")
	ck(FileAccess.get_file_as_bytes(seed)==raw,"original private save not changed")
	done()
