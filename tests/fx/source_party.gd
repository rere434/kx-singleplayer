extends SceneTree
## Real actors, actual source tables, original prepared atlas and committed simulation events.
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Stage=preload("res://app/arena.gd")
const Plan=preload("res://fx/source_party_cast.gd")
var checks={};var facts={}
func ck(n:String,b:bool):checks[n]=b;if not b:printerr("FAIL ",n)
func count(f,g,p=Vector2.INF)->int:return f.active.filter(func(l):return g==l.source_group and (p==Vector2.INF or l.pos.is_equal_approx(p))).size()
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2:quit(2);return
	var b=Book.new();ck("rules",b.setup().ok)
	var profile=Progress.new().setup(b).new_profile()
	for row in [["hero1","760023",903],["hero2","300077",901],["pet2","6101364",950]]:
		var who=row[0];var id=row[1];var code=row[2];var sim=Sim.new().setup(b);sim.start(profile,59)
		# Put two allies in the actual positive-heal branch. This is an expressly isolated
		# combat fixture: there is no save data, artificially granted acquisition or claim.
		if id=="6101364":
			for uid in ["hero1","hero2"]:sim.units[uid].hp-=700
		for i in 40:
			if sim.actor==who:break
			sim.act("defend",sim.actor)
		var dst="hero1" if id=="6101364" else "enemy2"
		ck(id+" selectable",sim.actor==who and dst in sim.targets(id))
		if not dst in sim.targets(id):continue
		var prior=sim.snapshot();var e=sim.act(id,dst)
		ck(id+" real action",e.ok)
		if not e.ok:continue
		var after=sim.snapshot();var a=Stage.new();root.add_child(a);a.size=Vector2(1120,620);a.set_meta("prepared_fx_cache",args[1]);a.setup(args[0],{},prior)
		var f=a.sk_fx;var av=a.actors[who];var r=f.describe(id,1)
		ck(id+" original mesh loaded",a.loaded[who])
		var has_actual=av.has_source_action(code)
		a.play_events(e.events)
		if has_actual:
			var base=av._parts[0].posed.duplicate();var change=false
			for frac in [.23,.50,.82]:
				av.inspect_frame(floori(frac*float(av.info().frames-1)));change=change or base!=av._parts[0].posed
			ck(id+" own source mesh actually animated",av.action=="source:"+str(code) and change)
		else:ck(id+" no generic pose or other species substituted",not av.action in ["cast","attack","source:"+str(code)] and a.toast.contains("缺动作"+str(code)))
		facts[id]={"actor":av.unit_id,"action":av.action,"frames":av.info().frames,"code_available":has_actual,"receipt":e.events}
		if id=="760023":
			ck("one lightning caster layer, one on real clicked target",count(f,"100knife1_conjure",a._chest(who))==1 and count(f,"100knife1_atk",a._chest(dst))==1 and count(f,"100knife1_atk")==1)
			ck("one source lightning sound",f.issued_sounds==1 and f.audio.last_ref.to_lower()=="sound/skill-ltzr.wav")
		elif id=="300077":
			ck("one real ritual body and no early impact",count(f,"magic_300081_role",a._chest(who))==1 and count(f,"magic_300081_ground")==0)
			f._process(1.79);ck("held to 1800 ms",count(f,"magic_300081_ground")==0)
			f._process(.011)
			ck("one real floor at victim feet not chest",count(f,"magic_300081_ground",a._foot(dst))==1 and count(f,"magic_300081_ground",a._chest(dst))==0)
			ck("screen phase kept singular; silent skill",count(f,"magic_300081_screen")==1 and f.issued_sounds==0)
		else:
			var outcomes=e.events.filter(func(x):return x.kind=="heal" and x.amount>0)
			ck("both allies actually gain HP",outcomes.size()==2 and outcomes[0].target!=outcomes[1].target)
			ck("heal art covers both independent recipients",count(f,"cuttr_goddis",a._chest("hero1"))==1 and count(f,"cuttr_goddis",a._chest("hero2"))==1 and count(f,"cuttr_goddis")==2)
			ck("heal screen and body not duplicated; NULL sound",count(f,"cuttr_godtr",a._chest(who))==1 and count(f,"qingm_zh")==1 and f.issued_sounds==0)
			var fall=e.events.duplicate(true);fall.append(e.events[0]);fall.append({"kind":"heal","actor":who,"target":"pet1","skill":id,"amount":5})
			var pp=Plan.contacts(fall,0,r.actions,a._chest,a._foot)
			ck("other action does not leak a third target",pp.pulses.size()==1 and pp.pulses[0].contacts.size()==2)
			var full=e.events.duplicate(true)
			for h in full:
				if h.get("kind","")=="heal":h.amount=0
			var hp=Plan.contacts(full,0,r.actions,a._chest,a._foot)
			ck("resolved full-HP heal remains a zero-gain target",hp.pulses[0].contacts.size()==2)
			f.retire_seat("hero2",a._chest("hero2"),a._foot("hero2"))
			ck("retiring one seat preserves others FX",count(f,"cuttr_goddis",a._chest("hero1"))==1 and count(f,"cuttr_goddis",a._chest("hero2"))==0)
		ck(id+" no side effects to simulation",sim.snapshot()==after)
		var unknown=e.events.duplicate(true);unknown[0].rank=8
		f.clear_fx();var before=f.issued_fx;av.set_action("idle");a.play_events(unknown)
		ck(id+" unknown rank cannot use I",f.issued_fx==before and av.action=="idle" and a.toast.contains("不匹配"))
		var save_count=r.actions.uHitCount;r.actions.uHitCount=4
		f.clear_fx();av.set_action("idle");a.play_events(e.events)
		ck(id+" unverified phase-count cannot use default aim",f.issued_fx==before and av.action=="idle" and a.toast.contains("不匹配"))
		r.actions.uHitCount=save_count
		f.routes.erase(id+":1");f.clear_fx();var old=f.issued_fx;av.set_action("idle");a.play_events(e.events)
		ck(id+" missing exact source no substitute",av.action=="idle" and f.issued_fx==old and a.toast.contains("无本机技能缓存"))
		a.free()
	print("PARTY_FX ",JSON.stringify({"passed":checks.values().count(true),"total":checks.size(),"facts":facts}))
	quit(1 if false in checks.values() else 0)
