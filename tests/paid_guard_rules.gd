extends "res://tests/pet_book_source_rules.gd"
const H=preload("res://game/paid_pet_guard.gd")
class Fight:
	var units={};var result="";var actor="pet1";var yuan_active="hero";var round_no=1;var rng=RandomNumberGenerator.new();var last_message="";var consumed=0
	func _ev(e,h,a,t,k,n=0):e.append({"kind":h,"actor":a,"target":t,"skill":k,"amount":n})
	func _defeat(e,a,v,k,_m):H.leave(v);_ev(e,"defeat",a,v.id,k)
	func finish_ground_action(e,_u,msg):consumed+=1;last_message=msg;return {"ok":true,"events":e}
	func _err(msg):return {"ok":false,"message":msg}
func done():
	print("PAID_GUARD_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--seed="):seed=arg.trim_prefix("--seed=")
	var raw=FileAccess.get_file_as_bytes(seed);if not ck(not raw.is_empty(),"genuine old paid four-skill field save"):done();return
	var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var s=B.source(path);var h=H.settings()
	if not ck(s!=null and s.facts.size()==8 and s.facts[H.SKU].skill==H.ID and s.facts[H.SKU].price==270 and not s.facts.has("2000002"),"actual native 270, original accepted 0MP100% row, no invented advanced link"):print(s.facts.keys() if s else []);done();return
	for patch in [{"cost":"free_spam"},{"scope":"all_damage"},{"enabled":1},{"percentage":55}]:ck(H.parse(JSON.parse_string(FileAccess.get_file_as_string(H.BASE)),patch).is_empty(),"bad rules rejected")
	var b=Birth.new();b.open(path);var k="starter";var pet=p.pets[k];var uid=pet.birth6.uid;var study=B.new();var shop=Mall.new();var yes=func(_x):return {"ok":true}
	if not ck(shop.prepare(path,true) and pet[B.MARK].size()<6 and not study.quote(p,k,H.SKU,path,b).ok,"no book before purchase"):done();return
	var q=shop.quote(p,H.SKU);if not ck(q.ok and shop.commit(p,q.token,yes).ok,"legitimate in-memory candidate for original shelf purchase"):done();return
	q=study.quote(p,k,H.SKU,path,b);if not ck(q.ok and study.commit(p,q.token,b,yes).ok and not p.inventory.has(H.SKU),"learning consumes signed original coupon"):done();return
	pet=p.pets[k];var t=pet[B.MARK][H.SKU];var sim=Fight.new();var u={"id":"pet1","side":"ally","name":"真雪猿","source_pet_id":k,"source_type":pet.type_id,"birth_source_uid":uid,"skills":[],"hp":70,"max_hp":70,"mp":12};var owner={"id":"hero1","side":"ally","hp":110};var ally={"id":"hero2","side":"ally","hp":110};var foe={"id":"enemy1","side":"enemy","hp":500}
	sim.units={u.id:u,owner.id:owner,ally.id:ally,foe.id:foe};var fake=u.duplicate(true);fake.birth_source_uid="other";H.load_paid(fake,pet,s.facts[H.SKU],t)
	ck(not fake.has(H.FLAG),"no source UID, no skill")
	B.apply_entry(u,p,k,pet,b,path)
	if not ck(u.get(H.FLAG,{}).get("uid")==uid and u[H.FLAG].coupon==t and H.ID in u.skills and not u[H.FLAG].active,"exact active body attached once; inactive on entry"):done();return
	u.hp=70 # controlled wound independent of the existing real +12% HP book; no disk write
	ck(H.row(sim).cost==0 and H.targets(sim)==["pet1"],"active zero mana, no enemy/alternate owner to select")
	ck(not H.command(sim,"hero2").ok and sim.consumed==0,"foreign recipient rejected")
	var active=H.command(sim,"pet1");if not ck(active.ok and sim.consumed==1 and u[H.FLAG].active and u.mp==12 and not H.command(sim,"pet1").ok,"actual mode consumes one action, no GP/MP, one toggle per round"):done();return
	ck(H.plan(sim,foe,ally,"attack",{}).is_empty() and H.plan(sim,foe,owner,"poison_tick",{}).is_empty() and H.plan(sim,foe,owner,"sleep",{}).is_empty(),"other owner and status excluded")
	var e=[];var chosen=H.plan(sim,foe,owner,"attack",{});var held=H.transfer(sim,e,foe,owner,chosen,"attack",35,{})
	ck(held==35 and u.hp==35 and owner.hp==110 and e[0].original_share==100 and e[0].original_reduction==0 and e[0].owner_overflow==0 and e[0].uid==uid,"35 direct all paid by pet, no invented reduction")
	var ar=H.area(sim,foe,["hero1","pet1","hero2"]);ck(not ar.is_empty() and not H.protected_area_instance(sim,u,ar),"only actual simultaneous targets qualify; not before damage")
	e=[];held=H.transfer(sim,e,foe,owner,H.plan(sim,foe,owner,H.GROUP,ar),H.GROUP,20,ar)
	ck(held==20 and u.hp==15 and H.protected_area_instance(sim,u,ar) and not H.protected_area_instance(sim,ally,ar),"one original group, own share only not a second loss")
	e=[];held=H.transfer(sim,e,foe,owner,H.plan(sim,foe,owner,"6101360",{}),"6101360",60,{})
	ck(held==15 and u.hp==0 and e[0].owner_overflow==45 and not u[H.FLAG].active and e[-1].kind=="defeat","overflow retained by owner, genuine death clears stance")
	u.hp=1;ck(H.plan(sim,foe,owner,"attack",{}).is_empty(),"revive will not re-arm")
	sim.round_no+=1;u[H.FLAG].cost="one_toggle_free";ck(H.command(sim,"pet1").ok and sim.consumed==1 and not H.command(sim,"pet1").ok,"local free toggle once doesn't grant an extra attack")
	sim.yuan_active="yuan";ck(H.targets(sim).is_empty() and H.plan(sim,foe,owner,"attack",{}).is_empty(),"yuan replacement not own body")
	sim.yuan_active="hero";H.clear_owner(sim);ck(not u[H.FLAG].active,"both recalled original owner and revived owner need reactivation")
	sim.round_no+=1;H.command(sim,"pet1");sim.units.pet1=fake;ck(not H.known(sim,u) and H.plan(sim,foe,owner,"attack",{}).is_empty(),"stale active body no longer owns live seat")
	ck(FileAccess.get_file_as_bytes(seed)==raw,"genuine historical source remained byte-identical")
	done()
