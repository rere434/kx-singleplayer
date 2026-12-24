extends "res://tests/active_protect_rules.gd"
const L=preload("res://game/paid_pet_guard.gd")
func _initialize():
	var s=S.new();var def=preload("res://game/native_pet_guard.gd").new();def.values={"share_percent":50,"scope":"basic_only","pet_guard":"owner_only"}
	s._v={"guard_factor":0.6};s.book={"native_traits":{"guardian":def}};s.protect_config=P.parse(JSON.parse_string(FileAccess.get_file_as_string(P.BASE)),{})
	var h=unit("hero1","ally");var b=unit("pet1","ally");var nat=unit("pet2","ally");var x=unit("enemy1","enemy");var friend=unit("hero2","ally")
	s.units={"hero1":h,"pet1":b,"pet2":nat,"hero2":friend,"enemy1":x};s.actor=x.id;nat.native_guard_id="6199150"
	b.skills=[L.ID];b.birth_source_uid="test-birth";b.source_pet_id="starter";b[L.FLAG]={"uid":b.birth_source_uid,"pet":"starter","scope":"reviewed_direct","active":true,"coupon":"test-proof"}
	var es=[];var g=L.area(s,x,["hero1","pet1","pet2"]);s._apply(es,x,h,"100008",20,1,{},g);s._apply(es,x,b,"100008",20,1,{},g);s._apply(es,x,nat,"100008",20,1,{},g)
	ck(b.hp==100 and h.hp==120 and nat.hp==100 and g.covered,"original group owner/both pets in reach; only chosen pet's normal incoming suppressed, unselected pet takes its own 20")
	ck(es.filter(func(z):return z.kind=="book_guard_area_immunity").size()==1 and es.filter(func(z):return z.kind=="book_guard_transfer").size()==1 and not es.any(func(z):return z.kind=="native_cover"),"one transfer + one own-hit cancellation, never stacks with innate")
	es=[];s._apply(es,x,h,"attack",20,2)
	ck(b.hp==80 and h.hp==120 and nat.hp==100 and es.filter(func(z):return z.kind=="book_guard_transfer").size()==2,"two segments one selected pet; no hidden second source")
	es=[];P.install(s,es,friend,h);var sub=P.intercept(s,es,x,h);s._apply(es,x,sub.by,"attack",15,1,sub)
	ck(friend.hp==105 and b.hp==80 and h.hp==120 and nat.hp==100 and not es.any(func(z):return z.kind in ["book_guard_transfer","native_cover"]),"prior actual AltT interception wins, no book or native second redirect")
	es=[];s._apply(es,x,h,"unknown_group",12)
	ck(h.hp==108 and b.hp==80 and not es.any(func(z):return z.kind=="book_guard_transfer"),"unreviewed group/indirect IDs not silently redirected")
	es=[];s._apply(es,x,h,"attack",91)
	ck(h.hp==97 and b.hp==0 and nat.hp==100 and not b[L.FLAG].active and es.filter(func(z):return z.kind=="defeat").size()==1,"genuine death+overflow once, no passive takes remainder of same strike")
	es=[];s._apply(es,x,h,"attack",20)
	ck(nat.hp==90 and h.hp==87 and es.any(func(z):return z.kind=="native_cover") and not es.any(func(z):return z.kind=="book_guard_transfer"),"next unrelated strike regains old innate path")
	print("PAID_GUARD_DAMAGE_PIPELINE ",n,"/",n+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
