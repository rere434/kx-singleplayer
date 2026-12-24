extends SceneTree
const P=preload("res://game/active_protect.gd")
const S=preload("res://game/battle_sim.gd")
var n=0;var bad=[]
func ck(v:bool,msg:String):
	if v:n+=1
	else:bad.append(msg)
func unit(id:String,side:String)->Dictionary:return {"id":id,"side":side,"hp":120,"max_hp":120,"guard":false,"formation":0,"def":8,"weak":0,"atk":32,"mp":10,"max_mp":10}
func _initialize():
	var b=JSON.parse_string(FileAccess.get_file_as_string(P.BASE));var s=S.new()
	var cfg=P.parse(b,{});ck(cfg.size()==4,"defaults")
	for wrong in [{"enabled":1},{"consume":"any"},{"precedence":"double"},{"lifetime":"forever"},{"secret":0},null]:
		ck(P.parse(b,wrong).is_empty(),"bad "+str(wrong))
	ck(P.parse(b,{"enabled":false}).enabled==false and P.parse(b,{"precedence":"native_owner_first","consume":"landed"}).consume=="landed","alternate policy")
	ck(P.source_key("[OTHER]\nKey=ALT,T\n[PROTECT]\nKey=alt, t\r\n")=="ALT,T" and P.source_key("[PROTECT]\nKey=ALT,T\n[PROTECT]\nKey=ALT,T").is_empty(),"one exact source block")
	s.protect_config=cfg.duplicate();s.round_no=1;s.actor="hero1"
	var h=unit("hero1","ally");var p=unit("pet1","ally");var q=unit("pet2","ally");var x=unit("enemy1","enemy");s.units={"hero1":h,"pet1":p,"pet2":q,"enemy1":x}
	s.book={"native_traits":{"guardian":{"values":{"share_percent":50}}}};var es=[]
	ck(P.targets(s)==["pet1","pet2"],"alive ally only")
	P.offer(s);ck(not P.stale_offer(s,"enemy1") and not P.stale_offer(s,"typo") and not P.stale_offer(s,"pet1"),"unoffered IDs never auto attack")
	var swap=p.duplicate();s.units.pet1=swap;ck(P.stale_offer(s,"pet1"),"same slot/name replacement is not original");s.units.pet1=p
	p.hp=0;ck(P.stale_offer(s,"pet1"),"original offered ally now down");p.hp=120
	P.install(s,es,h,p);P.install(s,es,q,p)
	var r=P.intercept(s,es,x,p);ck(is_same(r.by,h) and es[-1].intended_target=="pet1" and es[-1].actual_target=="hero1","first valid guard, one intercept only")
	P.finish(s,r,false);ck(not s.protect_orders.has("hero1") and s.protect_orders.has("pet2"),"attempt uses one order, never two")
	s.protect_config.consume="landed";r=P.intercept(s,es,x,p);P.finish(s,r,false);ck(s.protect_orders.has("pet2"),"optional miss keeps order");P.finish(s,r,true);ck(s.protect_orders.is_empty(),"successful hit spends order")
	P.install(s,es,h,p);s.units.pet1=swap;ck(P.intercept(s,es,x,swap).is_empty() and s.protect_orders.is_empty(),"reserve twin/relief never inherits protection");s.units.pet1=p
	P.install(s,es,h,p);P.enter(s,q);ck(s.protect_orders.has("hero1"),"teammate turn doesn't expire")
	P.enter(s,h);ck(s.protect_orders.is_empty(),"protector next turn expires unused")
	s.protect_config.lifetime="round_end";P.install(s,es,h,p);P.enter(s,h);ck(s.protect_orders.has("hero1"),"alternate until round end");s.round_no+=1;P.enter(s,q);ck(s.protect_orders.is_empty(),"round change expires")
	P.install(s,es,p,h);q.native_guard_id="6199150";s.protect_config.precedence="native_owner_first";ck(P.intercept(s,es,x,h).is_empty() and s.protect_orders.has("pet1"),"optional genuine native pet owner guard priority");s.protect_config.precedence="active_first";ck(is_same(P.intercept(s,es,x,h).by,p),"active priority overrides native on same hit")
	P.death(s,h);ck(s.protect_orders.is_empty(),"defeat clears link; no revival inheritance")
	# Exercise the actual damage hook too: protector is the owner of a separate native guard.
	var guardian=preload("res://game/native_pet_guard.gd").new();guardian.values={"share_percent":50,"scope":"basic_only","pet_guard":"owner_only"}
	s.book={"native_traits":{"guardian":guardian}};s._v={"guard_factor":0.6}
	s.protect_config=P.parse(b,{});s.protect_orders={};es=[];h.hp=120;p.hp=120;q.hp=120
	P.install(s,es,h,p);r=P.intercept(s,es,x,p)
	var landed=s._apply(es,x,r.by,"attack",20,1,r);P.finish(s,r,landed)
	ck(landed and h.hp==100 and p.hp==120 and q.hp==120 and not es.any(func(v):return v.kind=="native_cover"),"real direct hit charged only actual protector, even though owner normally has guard pet")
	ck(es.filter(func(v):return v.kind=="damage" and v.target=="hero1" and v.get("intended_target")=="pet1" and v.amount==20).size()==1,"one original intent/actual damage record")
	es=[];s._apply(es,x,h,"attack",20);ck(h.hp==90 and q.hp==110 and es.any(func(v):return v.kind=="native_cover"),"unrelated next ordinary owner hit restores original passive-only resolution")
	es=[];P.install(s,es,h,p);s._apply(es,x,p,"6101360",20);ck(p.hp==100 and h.hp==90 and s.protect_orders.has("hero1"),"direct spell bypasses active order without consuming it")
	print("ACTIVE_PROTECT_RULES ",n,"/",n+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
