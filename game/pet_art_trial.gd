extends RefCounted
## A closed trial: two verified visitors replace the two friendly pet slots in a simulation copy.
## No acquired pet, pet training record, encounter rewards, quest, inventory or save writes.
const A=preload("res://game/pet_arts.gd")
static func make(pool,base,profile:Dictionary,ids:Array,seed_:int)->Dictionary:
	var fail={"ok":false,"message":"原种、两份法术或原模型动作未核实；不借用相貌相同的代用品。"}
	if ids.size()!=2 or pool==null or pool.root_path!=base.pet_arts.path or base.pet_arts.rows.size()!=2:return fail
	for id in A.DEFINITIONS:
		var d=A.DEFINITIONS[id];var src:Dictionary=pool.rows.get(d[0],{})
		if src.get("associated_field")!=id or src.get("look")!=d[2] or src.get("second_look")!=d[2] or src.get("name")!=d[1] or src.get("actions",{}).size()!=7:return fail
	var borrowed=profile.duplicate(true);borrowed.pets={}
	var pack=pool.make_battle(base,borrowed,ids,seed_)
	if not pack.ok:return pack
	var sim=pack.sim;var idx=2
	for id in ["6101374","6101342"]:
		var d=A.DEFINITIONS[id];var body=sim.book.encounter.units[idx]
		body.name=d[1];body.source_type=d[0];body.source_appearance="monster_"+str(d[2]);body.skills=[];body.mp=340;body.spd=145-idx
		sim.book.encounter.player_auto[body.id]=["attack"]
		var loan={"name":d[1],"type_id":d[0],"avatar":body.source_appearance,"deployed":true,"field_slot":body.id}
		loan[A.KEY]={"schema":"kx.pet-art/local1","type_id":d[0],"skill_id":id,"level":1};borrowed.pets[body.id]=loan
		idx+=1
	sim.start(borrowed,seed_);sim.battle_id=""
	for uid in sim.units:pack.avatars[uid]=sim.units[uid].source_appearance
	pack.label="单机借宠试招 · 火云老道／孙悟空 · 一级原神技；不改变飞升、队伍或存档"
	return pack
