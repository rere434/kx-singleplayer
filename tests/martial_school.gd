extends SceneTree
const B=preload("res://rules/rule_book.gd")
const Ex=preload("res://game/martial_school.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
const Birth=preload("res://game/role_creation.gd")
const P=preload("res://app/martial_training_page.gd")
var n=0;var errors=[];var src="";var last={};var evidence={}
func ck(value:bool,s:String)->bool:
	if value:n+=1
	else:errors.append(s);printerr("MARTIAL FAIL ",s)
	return value
func write(p:Dictionary)->Dictionary:last=p.duplicate(true);return {"ok":true}
func finish():print("MARTIAL ",JSON.stringify({"passed":n,"failed":errors,"evidence":evidence}));quit(0 if errors.is_empty() else 1)
func getevents(r,k)->Array:return r.events.filter(func(e):return e.kind==k)
func focus(sim,unit="hero1"):
	sim.actor=unit;sim.pos=sim.order.find(unit)
func _initialize():call_deferred("go")
func go():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-martial-test-"),"new temporary root"):finish();return
	var b=B.new();b.setup();var old=b.load_school_training(src)
	if not ck(old.ok and b.combat_school_advanced.size()==5 and b.combat_school_advanced[1].ready() and b.combat_school_advanced[6].ready(),"actual source records across schools"):finish();return
	var growth=Growth.new().setup(b);var make=Birth.new();make.load_local(src)
	var sample=growth.new_profile();sample.gold=80;var sim=Sim.new().setup(b);sim.start(sample,1)
	ck("100003" in sim.units.hero1.skills and not "600008" in sim.units.hero1.skills,"old sample unchanged")
	for sid in [1,6]:
		var m=b.combat_school_advanced[sid];var ids=m.BASE_COURSES[sid];var p=make.candidate(growth,sid,1,"测试仙").profile;p.gold=72
		var wrong=make.candidate(growth,2,1,"其他门派").profile;wrong.gold=72
		ck(m.identity(wrong)=="other" and not m.check(wrong,ids[0]).ok and not m.check(sample,ids[0]).ok,"no foreign school or legacy auditing "+str(sid))
		var broken=p.duplicate(true);broken.created_role.starter_type="bad"
		ck(not m.check(broken,ids[0]).ok,"bad role guard")
		var gifted=p.duplicate(true);gifted[m.store_key()]={"v":1,"kind":m.identity(gifted),"known":{ids[1]:1}}
		ck(not m.read(gifted).ok and m.granted(gifted).is_empty(),"orphaned prerequisite is not a grant")
		var u=P.new();root.add_child(u);u.persist_profile=write;var render=u.setup(p,src)
		if not ck(render.ok and u.board.texture!=null and u.tabs[ids[0]].icon!=null and u.tabs[ids[1]].icon!=null,"real native board and each icon "+str(sid)):u.free();finish();return
		u.lesson(ids[1]);ck(u.btn.disabled and "先学" in u.status.text,"locked in native board")
		u.free()
		var low=p.duplicate(true);low.level=1;ck(not m.check(low,ids[0]).ok,"learning level")
		for id in ids:
			var b4=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_p):return {"ok":false}).ok and b4==p,"I/O failure leaves intact"):finish();return
			var q1=m.quote(p,id);m.cancel();ck(not m.commit(p,q1.token,write).ok and p==b4,"cancel cannot stale-write")
			q=m.quote(p,id);ck(q.ok and m.commit(p,q.token,write).ok and not m.commit(p,q.token,write).ok and int(m.read(p).known[id])==1,"first receipt cannot replay "+id)
		p=JSON.parse_string(JSON.stringify(last));var expected=38 if sid==1 else 34
		ck(int(p.gold)==expected and m.granted(p)==ids,"actual paid amount and cold JSON grant "+str(sid))
		sim=Sim.new().setup(b);sim.start(p,51);focus(sim);var caster:Dictionary=sim.units.hero1;var foe:Dictionary=sim.units.enemy1
		ck(caster.skills==ids and caster.name=="测试仙" and not "200022" in caster.skills,"learned only in named hero")
		if sid==1:
			ck(not sim.act("100701","enemy1").ok and sim.last_message=="" and sim.actions().filter(func(z):return z.id=="100701")[0].enabled==false,"no formation means no sword/MP/turn")
			var mana=caster.mp;var r=sim.act("100001","hero1");var buffs=getevents(r,"buff")
			ck(r.ok and buffs.size()==4 and caster.mp==mana-1 and caster.formation>0,"four living allies actually receive formation at 1MP")
			focus(sim);sim.rng.seed=411;var rng_state=sim.rng.state;var want=[]
			for k in ["enemy2","enemy1"]:want.append(maxi(1,roundi(.5*sim._damage(caster,sim.units[k],1.))))
			sim.rng.state=rng_state;var x=sim.act("100701","enemy2");var dmg=getevents(x,"damage")
			ck(x.ok and dmg.size()==2 and dmg[0].target=="enemy2" and dmg[0].amount==want[0] and dmg[1].amount==want[1] and caster.mp==mana-2,"real 50% per target, not multiplied by visuals")
			evidence.sword={"hits":dmg.size(),"damages":want}
		else:
			foe.hp=foe.max_hp;var h=int(caster.hp);var mana=int(caster.mp);sim.rng.seed=107;var state=sim.rng.state;var plan=[]
			for i in 3:plan.append(maxi(1,floori(.67*sim._damage(caster,foe,1.))))
			sim.rng.state=state;var r=sim.act("600008","enemy1");var values=getevents(r,"damage");var got=[]
			for hit in values:got.append(hit.amount)
			ck(values.size()==3 and got==plan and caster.mp==mana-10 and h-caster.hp==roundi(h*.10),"true 3 distinct independently capped hits, HP and MP charged once")
			ck(getevents(r,"self_cost").size()==1 and getevents(r,"fatigue").size()==1 and caster.fatigue_phase==2,"unique actual cost and pending skip")
			var payload=sim._damage(foe,caster,1.);var hits=[];var remain=caster.hp;sim._apply(hits,foe,caster,"attack",payload);var withpen=hits[0].amount;caster.hp=remain;hits.clear();var savedpen=caster.fatigue_pct;caster.fatigue_pct=0;sim._apply(hits,foe,caster,"attack",payload);var clean=hits[0].amount;caster.hp=remain;caster.fatigue_pct=savedpen
			ck(absi(withpen-roundi(clean*1.20))<=1 and withpen>clean,"local 20% exposure on actual enemy attack")
			var seen=0;var cap=0
			while cap<30 and sim.actor!="hero1" and sim.result=="":
				cap+=1;var wait=sim.act("defend",sim.actor)
				seen+=getevents(wait,"skip").filter(func(ev):return ev.skill=="600008" and ev.actor=="hero1").size()
			ck(cap>0 and seen==1 and sim.actor=="hero1" and caster.fatigue_phase==0 and caster.fatigue_pct==0,"exactly one real turn skipped and exposure ends")
			caster.hp=1;var safe=caster.mp;ck(not sim.act("600008","enemy1").ok and sim.actor=="hero1" and caster.hp==1 and caster.mp==safe,"no suicide/MP debit at one HP");caster.hp=h
			var x=sim.act("600005","enemy2");var lightning=getevents(x,"damage")
			ck(x.ok and lightning.size()==2 and lightning[0].target=="enemy2" and lightning[1].target=="enemy1" and caster.mp==safe-15,"real two-target lightning 15MP")
			var s=Sim.new().setup(b);s.start(p,1);focus(s);s.units.enemy1.hp=1
			ck(getevents(s.act("600008","enemy1"),"damage").size()==1,"no gratuitous second/third hit on defeat")
			evidence.blades={"damages":got,"self_cost":h-roundi(h*.9),"skips":seen,"exposed":withpen,"ordinary":clean}
	var wrongfile="user://bad-martial.json"
	for vals in [{"fees":{"100001":-1}},{"life_basis":"server-stat"},{"fatigue_extra_pct":1.5},{"enabled":false},{"rogue":true}]:
		var f=FileAccess.open(wrongfile,FileAccess.WRITE);f.store_string(JSON.stringify(vals));f.flush();f.close()
		var reader=Ex.new().setup_school(6);ck(not reader.load_source(src,wrongfile).ok and not reader.ready(),"invalid override refuses")
	var f=FileAccess.open(wrongfile,FileAccess.WRITE);f.store_string('{"life_basis":"maximum","fatigue_extra_pct":35}');f.flush();f.close()
	var choice=Ex.new().setup_school(6);ck(choice.load_source(src,wrongfile).ok and choice.rows["600008"].life_basis=="maximum" and choice.rows["600008"].fatigue_extra_pct==35,"actual effective configurable policy")
	var fd=Ex.new().setup_school(1);ck(not fd.load_source(src.path_join("missing"),"").ok and not fd.ready(),"never substitute absent source")
	finish()
