extends SceneTree
## Source samples are intentionally synthetic; no claims about authentic character appearance.
const Iron=preload("res://game/iron_weapon.gd")
const Role=preload("res://game/role_creation.gd")
const World=preload("res://world/kx_world.gd")
const Avatar=preload("res://units/unit_avatar.gd")
const Book=preload("res://rules/rule_book.gd")
const Battle=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
const Bag=preload("res://app/equipment_page.gd")
var fail=[]
var passed=0
func ck(c,why):
	if c:passed+=1
	else:fail.append(why);printerr(why)
func _initialize():call_deferred("run")
func meshes(av)->Array:
	if av==null:return ["missing model"]
	var out=[]
	for part in av.info().parts:
		if part.path.begins_with("c3/weapon/"):out.append(part.path)
	return out
func make(p,look:int,school:int)->Dictionary:
	var q=p.duplicate(true);q.level=13;q.gold=72
	q.created_role={"version":Role.VERSION,"name":"测试","leader":look,"avatar":Role.AVATARS[look],"school_id":school,"starter_type":Role.TYPE_BY_SCHOOL[school]}
	return q
func world(p,base:String)->Node:
	var check=Iron.new().checked_appearance(base,p)
	var w=World.new();root.add_child(w);w.size=Vector2(800,520);w.set_actor_hands(base,check.modes)
	w.setup(base)
	var saved=w.save_state();saved.leader=p.created_role.leader
	ck(w.restore_state(saved),"world leader restores")
	return w
func run():
	var base=OS.get_environment("KX_WEAR_FIXTURE")
	ck(base.begins_with(OS.get_environment("HOME")+"/"),"fixture in isolated home")
	var book=Book.new();ck(book.setup().ok,"base rules")
	var growth=Growth.new().setup(book)
	for look in [0,1]:
		var p=make(growth.new_profile(),look,1);var ctl=Iron.new()
		ck(ctl.load_source(base,3 if look==1 else 1),"strict synthetic link resolves "+str(look)+" "+ctl.why)
		var w=world(p,base)
		ck(meshes(w._actor).is_empty(),"named new slot no weapon "+str(look));w.free()
		ck(ctl.quote(p,"buy").ok and ctl.commit(p,func(_x):return {"ok":true}).ok and p.gold==41,"buy without equipping")
		ck(Iron.new().checked_appearance(base,p).modes[Role.AVATARS[look]]=="","buy does not alter world appearance")
		ck(ctl.quote(p,"wear").ok and ctl.commit(p,func(_x):return {"ok":true}).ok,"wear transaction")
		var expected=["c3/weapon/"+str(ctl.record.get("visual_id"))]
		var cold=JSON.parse_string(JSON.stringify(p))
		w=world(cold,base)
		ck(meshes(w._actor)==expected,"cold world exact mesh "+str(look))
		ck(w._actor!=null and w._actor.set_action("walk") and meshes(w._actor)==expected,"walking motion preserves exact attachment")
		w.leader_next();ck(meshes(w._actor).is_empty(),"companion cannot inherit weapon")
		w.leader_next();ck(meshes(w._actor)==expected,"switch back exact attachment")
		ck(w.switch_map("fixture") and meshes(w._actor)==expected,"scene rebuild still wears")
		w.free()
		book.iron_weapon_facts=ctl.record.duplicate(true)
		var sim=Battle.new().setup(book);sim.start(cold,1)
		var v=Avatar.new();root.add_child(v)
		for uid in ["hero1","hero2"]:
			var row=sim.units[uid]
			ck(v.configure(base,row.source_appearance,"idle",row.right_hand),"battle mesh configure")
			ck(meshes(v)==(expected if uid=="hero1" else []),"battle owner only")
		v.free()
		# Real paper doll component, using the tiny fixture instead of a source screenshot.
		var panel=Bag.new();root.add_child(panel);panel.iron_save=func(_x):return {"ok":true}
		panel.setup(cold,growth,base,look)
		ck(meshes(panel.avatar)==expected and panel.appearance_note.text.contains("铁剑"),"paper doll exact attachment + disclosed label")
		panel._switch_model();ck(meshes(panel.avatar).is_empty(),"paper doll companion empty")
		panel._switch_model();ck(meshes(panel.avatar)==expected,"paper doll reselect owner")
		panel.free()
		var bad=cold.duplicate(true);bad.inventory.erase(Iron.ID);var orig=bad.duplicate(true)
		var unavailable=Iron.new().checked_appearance(base,bad)
		ck(not unavailable.ok and unavailable.modes[Role.AVATARS[look]]=="" and bad==orig,"orphaned worn slot visible as missing, not cleared")
		var wrong=make(cold,look,2);ck(Iron.actor_visual(wrong,ctl.record,Role.AVATARS[look])=="","wrong school never borrows demo sword")
		ck(ctl.quote(cold,"remove").ok and ctl.commit(cold,func(_x):return {"ok":true}).ok and cold.inventory[Iron.ID]==1,"remove preserves actual owned item")
		w=world(cold,base);ck(meshes(w._actor).is_empty(),"removed world mesh");w.free()
		sim.start(cold,1);ck(sim.units.hero1.right_hand=="","removed battle mesh")
	# Malformed identities and missing source don't produce a demo right hand.
	var named=make(growth.new_profile(),0,1);named[Iron.KEY]=Iron.ID;named.inventory[Iron.ID]=1
	var missing=Iron.new().checked_appearance(base+"/absent",named)
	ck(not missing.ok and missing.modes.values()==["",""] and named[Iron.KEY]==Iron.ID,"missing source preserves save and no invented sword")
	named.created_role.leader=7
	ck(Iron.actor_visual(named,{},Role.AVATARS[0])=="","malformed role cannot inherit demo sword")
	ck(Iron.actor_visual(growth.new_profile(),{},Role.AVATARS[0])=="demo","old demo team keeps source preview")
	# Invalid override for daughter: renderer also checks the explicit source row.
	var m=FileAccess.open(base+"/ini/weaponadjustbylook.ini",FileAccess.WRITE);m.store_string("420000.1=420000\n420000.1=420010\n");m.close()
	var avatar=Avatar.new();root.add_child(avatar)
	ck(not avatar.configure(base,Role.AVATARS[0],"idle","420000"),"last-mile render rejects duplicate explicit link")
	avatar.free()
	await process_frame
	print("WEAR_SYNTHETIC "+JSON.stringify({"passed":passed,"failed":fail,"original_assets":false}))
	quit(0 if fail.is_empty() else 1)
