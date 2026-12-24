extends SceneTree
const R=preload("res://game/pet_star_bite.gd")
const M=preload("res://game/pet_star_melee.gd")
const P=preload("res://fx/pet_star_bite_presentation.gd")
const Helper=preload("res://game/native_pet_traits.gd")
const B=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Rec=preload("res://game/school_recovery.gd")
var n=0
var errors=[]
func _initialize():call_deferred("main")
func ck(ok:bool,msg:String):
	n+=1
	if not ok:errors.append(msg)
func done():
	print("PET_STAR_REND_GUARD ",JSON.stringify({"passed":n-errors.size(),"errors":errors}));quit(0 if errors.is_empty() else 1)
func focus(s):
	s.actor="pet1";s.pos=s.order.find("pet1")
func fixture(h,stars:int):
	var b=B.new();b.setup();var s=Sim.new().setup(b);s.start({},42)
	var u=s.units.pet1
	u.merge({"side":"ally","source_type":R.SID,"source_appearance":R.BODY,"auto_template":"hatched_catalog","source_pet_id":"fixture-chief","birth_source_uid":"owned-chief-fixture","hp":3000,"max_hp":3000,"atk":260,"def":100,"mp":3000,"max_mp":3000,"skills":[]},true)
	u[M.KEY]=h.star_melee.at_star(R.SID,stars)
	u[M.KEY].merge({"schema":M.V,"source_type":R.SID,"source_body":R.BODY,"source_key":"fixture-chief","source_uid":"owned-chief-fixture","source_seat":"pet1","stars":stars,"original_star":stars,"policy":h.star_melee.config.duplicate(true)})
	var r=h.star_bite.row_for(u)
	if not r.is_empty():
		u.skills.append(r.id);s._pet_rows["fixture-chief"]={r.id:r}
	s.units.enemy1.hp=3000;s.units.enemy1.max_hp=3000;s.units.enemy1.core_evade=0
	s.order=["pet1","hero1","hero2","pet2","enemy1","enemy2"]
	focus(s);return s
func looks(s):
	var out={}
	for id in s.units:out[id]=s.units[id].source_appearance
	return out
func set_config(h,p:Dictionary):
	var f=FileAccess.open(R.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(p));f.close()
	h.star_bite.index(h,h.star_melee)
func main():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not OS.get_environment("HOME").get_file().begins_with("kx-rend-guard-"):done();return
	var root=args[0];var h=Helper.new()
	var old=h.load_local(root);var model=h.star_bite
	ck(old.ok and model.source_rows.size()==2 and model.admitted.size()==2 and model.trait_nodes.size()==12,"two unique original roots + each original star node "+str(model.source_rows.keys()))
	if model.admitted.size()!=2:done();return
	for id in R.IDS:
		var r=model.admitted[id]
		ck(r.rank==1 and r.source_mp==800 and r.guide_mp==R.DATA[id].guide_mp and r.cost==r.guide_mp and r.damage_pct==R.DATA[id].damage and r.bleed_pct==R.DATA[id].bleed and r.source_status_group=="NULL" and r.source_event_group=="NULL" and r.route_proof==R.ROUTE,"known exact original route and MP conflict "+id)
	for stars in [0,4,5,9,10,20,40,92]:
		var s=fixture(h,stars);var u=s.units.pet1;var id=R.root_for(stars)
		ck(u.skills==([] if stars<5 else [id]),"not automatically awarded before real gate/no older or fictive higher roots "+str(stars))
		if stars<5:continue
		var before=s.snapshot();var a=looks(s);var v=s.units.enemy1;var hp=int(v.hp)
		var z=s.act(id,"enemy1");var cast=z.events[0];var e=z.events.filter(func(q):return q.kind=="damage" and q.get("phase")=="rend_initial")
		ck(z.ok and cast.source_uid=="owned-chief-fixture" and cast.trait_tier==R.DATA[id].rank and cast.rank==1 and u.mp==3000-R.DATA[id].guide_mp and e.size()==1 and e[0].amount==cast.requested_damage and v.hp==hp-int(e[0].amount) and cast.requested_damage==roundi(float(cast.normal_hit_baseline)*R.DATA[id].damage/100.),"actual source star MP/ordinary ratio one HP settlement "+str(stars))
		var dot=R.state(v)
		ck(not dot.is_empty() and dot.turns==3 and dot.bleed_pct==R.DATA[id].bleed and dot.skill==id and dot.source_uid==u.birth_source_uid and R.state(s.units.enemy2).is_empty(),"one attached 3-turn exact active root")
		var plan=P.plan(before,a,z.events,0,R.ROUTE)
		ck(plan.get("motion")==901 and plan.get("delay")==1.8 and plan.contact.amount==e[0].amount,"original 901 1.8s no fake hit animation/audio")
		var tampered=z.events.duplicate(true);tampered[1].source_uid="not-this"
		ck(P.plan(before,a,tampered,0,R.ROUTE).is_empty(),"wrong source receipt not drawn")
		for i in 3:
			var pre=s.snapshot();var ticks=[];R.tick(s,ticks,v)
			ck(ticks.size()==1 and ticks[0].skill==id and ticks[0].phase=="rend_tick" and ticks[0].amount==30*R.DATA[id].bleed and ticks[0].remaining_after==2-i and P.tick_ok(pre,a,ticks,0),"one exact maxHP personal tick")
		ck(R.state(v).is_empty() and v.hp==hp-int(e[0].amount)-90*R.DATA[id].bleed,"expiry after exactly3 ticks")
	var s=fixture(h,5);var u=s.units.pet1;var v=s.units.enemy1;var other=s.units.enemy2
	u.birth_source_uid="wrong";ck(s.targets(R.I).is_empty() and not s.act(R.I,"enemy1").ok,"wrong UID cannot use ordinary star skill")
	s=fixture(h,10);u=s.units.pet1;u.mp=999;var before=s.snapshot()
	ck(not s.act(R.II,"enemy1").ok and s.snapshot()==before,"official default cost insufficient declines atomically")
	s=fixture(h,5);u=s.units.pet1;v=s.units.enemy1
	s.act(R.I,"enemy1");var e=[];v.max_hp=4000;R.tick(s,e,v)
	ck(e[0].amount==200,"explicit default current max basis, actual current cap")
	focus(s);v.bleed=2;v.bleed_power=80
	s.act(R.I,"enemy1")
	ck(v.bleed==0 and R.state(v).turns==3,"new same-family latest removes old sample bleed only, one state")
	R.clear_if_legacy(v);ck(R.state(v).is_empty(),"later real legacy bleed can replace this one (explicit safe default)")
	s=fixture(h,10);v=s.units.enemy1;s.act(R.II,"enemy1")
	ck(R.II in Rec.removable(v,true) and R.II in Rec.cleanse(v,true) and R.state(v).is_empty(),"exact active bleeding state cleansed, not borrowed ID")
	s=fixture(h,10);v=s.units.enemy1;s.act(R.II,"enemy1");v.hp=40;e=[];ck(R.tick(s,e,v) and v.hp==0 and not v.has(R.DOT) and e[0].amount==40 and e[1].kind=="defeat","real lethal tick stops actual remaining life, no state transfer")
	s=fixture(h,10);v=s.units.enemy1;s.act(R.II,"enemy1");var hp=v.hp;v.birth_source_uid="changed";e=[]
	ck(not R.tick(s,e,v) and v.hp==hp and e.is_empty() and not v.has(R.DOT),"same-looking replacement no inherited blood")
	set_config(h,{"cost_mode":"client_5670","hp_basis":"cast_maximum","tick_timing":"immediate_then_next","legacy_overlap":"independent","mitigation":"raw"})
	s=fixture(h,10);v=s.units.enemy1;v.bleed=2;v.bleed_power=80
	var pre=s.snapshot();var a=looks(s);var z=s.act(R.II,"enemy1");var hits=z.events.filter(func(q):return q.kind=="damage" and q.get("phase")=="rend_tick")
	ck(s.units.pet1.mp==2200 and R.state(v).turns==2 and v.bleed==2 and hits.size()==1 and hits[0].amount==300,"explicit client800, immediate consumed tick of3 and independent legacy")
	ck(P.tick_ok(pre,a,z.events,z.events.find(hits[0])),"same-action verified actual immediate tick receipt")
	v.max_hp=4500;e=[];R.tick(s,e,v);ck(e[0].amount==300 and R.state(v).turns==1,"explicit original cast-time maximum snapshot")
	R.tick(s,[],v);ck(R.state(v).is_empty(),"exactly3 ticks including immediate")
	set_config(h,{"cost_mode":"strict"})
	ck(h.star_bite.source_rows.size()==2 and h.star_bite.admitted.is_empty() and fixture(h,10).units.pet1.skills.is_empty(),"strict source cost mismatch locks both independent roots without losing original source")
	done()
