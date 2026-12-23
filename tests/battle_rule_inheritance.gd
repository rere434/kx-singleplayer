extends SceneTree
## A player should not forget a learned skill or a native pet passive when entering a special battle.
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const R=preload("res://game/role_creation.gd")
const G=preload("res://game/progression.gd")
const Fields=preload("res://game/field_encounters.gd")
const Q=preload("res://quests/hunt3557/quest.gd")
const W=preload("res://world/kx_world.gd")
var n=0
var errors=[]
var view
var modes={}
func ok(p:bool,label:String)->bool:
	n+=1
	if not p:errors.append(label);printerr("INHERIT: ",label)
	return p
func writer(_p)->Dictionary:return {"ok":true}
func done()->void:
	if is_instance_valid(view):view.free()
	print("BATTLE_RULE_INHERITANCE ",JSON.stringify({"checks":n,"errors":errors,"modes":modes}))
	quit(0 if errors.is_empty() else 1)
func _initialize()->void:run.call_deferred()
func walk()->void:
	for step in 2200:
		if view.state().steps_left==0:break
		view._process(.04)
func use_spell(sim,tag)->bool:
	var actor=sim.units.hero1 if "200005" in sim.units.hero1.skills else sim.units.hero2
	var passive=sim.units.pet1.get("native_splash_id","");var before=sim.units[actor.id].mp
	if not ok("200005" in actor.skills and passive=="6103024",str(tag)+" keeps trained Penglai spell and real native pet passive"):return false
	for step in 24:
		if sim.actor==actor.id:break
		if not ok(sim.act("defend",sim.actor).ok,str(tag)+" lawful turns before cast"):return false
	var cast=sim.act("200005",actor.id)
	modes[tag]=[actor.id,passive,sim.units[actor.id].mp,int(sim.units[actor.id].get("penglai_guardians",0))]
	return ok(cast.ok and sim.units[actor.id].mp==before-3 and sim.units[actor.id].get("penglai_guardians",0)==2,str(tag)+" real selected spell consumes 3 MP and applies two-turn effect")
func run()->void:
	var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
	var b=B.new()
	if not ok(b.setup().ok and b.load_school_training(path).ok and b.load_native_traits(path).ok,"verified rule sources"):done();return
	var g=G.new().setup(b);var create=R.new();create.load_local(path)
	var made=create.candidate(g,2,0,"灵光")
	if not ok(made.ok,"real character + 402600 native companion"):done();return
	var p:Dictionary=made.profile;var fields=Fields.new()
	if not ok(fields.load_local(path).ok,"real encounters ready"):done();return
	var earned=fields.make_battle(b,p,"bamboo",7)
	if not ok(earned.ok,"start ordinary practice-free victory"):done();return
	for i in 350:
		if earned.sim.result!="":break
		earned.sim.auto_step()
	if not ok(earned.sim.result=="win" and g.claim_reward(p,earned.sim.snapshot()).ok and p.gold==72,"learn from real ordinary battle funds"):done();return
	var quote=b.school_training.quote(p,"200005")
	if not ok(quote.ok and b.school_training.commit(p,quote.token,writer).ok,"pay for eligible Penglai lesson"):done();return
	var old_collection=JSON.stringify(b.encounter)
	var f=fields.make_battle(b,p,"southgate",9);var sp=fields.registry.make_battle(b,p,["300800","412600"],9)
	if not ok(f.ok and sp.ok,"separate real normal and no-reward rules"):done();return
	if not use_spell(f.sim,"ordinary") or not use_spell(sp.sim,"sparring"):done();return
	ok(sp.sim.battle_id=="" and f.sim.battle_id!="","normal and sparring payout identities not shared")
	view=W.new();root.add_child(view);view.size=Vector2(1280,760)
	if not ok(view.setup(path,"5topure05-01"),"real cave"):done();return
	view.resume_world()
	for id in ["3557","3556"]:
		var q=Q.new(id);var source_xp=p.xp;var source_gold=p.gold;var wins=p.wins
		if not ok(q.load_local(path,100,"") and q.route(view,p),"load and walk for "+id):done();return
		walk()
		if not ok(q.talk(p,view.state(),"offer",writer).ok and q.route(view,p),"in-person receipt for "+id):done();return
		walk();var hunt=q.begin(b,p,view.state(),9)
		if not ok(hunt.ok and hunt.sim.battle_id=="","private fight "+id):done();return
		if not use_spell(hunt.sim,id):done();return
		for i in 350:
			if hunt.sim.result!="":break
			hunt.sim.auto_step()
		ok(hunt.sim.result=="win" and not g.claim_reward(p,hunt.sim.snapshot()).ok and q.settle(p,hunt.sim,writer).ok and q.status(p).scales==1 and [p.xp,p.gold,p.wins]==[source_xp,source_gold,wins],"dedicated victory +1 material only "+id)
	var sub=B.new();b.snapshot_for_battle(sub);sub.encounter.units[0].name="本场专用";sub.values.clear();sub.combat_school_advanced.clear();sub.iron_weapon_facts["separate"]=true;sub.catalog.skills.clear()
	ok(JSON.stringify(b.encounter)==old_collection and not b.values.is_empty() and b.combat_school_advanced.size()==5 and not b.iron_weapon_facts.has("separate") and not b.catalog.skills.is_empty(),"mutating a private variant cannot change host catalog, learned services list, encounter or weapon facts")
	done()
