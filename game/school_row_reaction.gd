extends RefCounted
const Lessons=preload("res://game/school_row_reaction_lessons.gd")
const Aid=preload("res://game/school_assistance.gd")
const Counter=preload("res://game/school_counter.gd")
const Grid=preload("res://game/trap_grid.gd")
const Formation=preload("res://game/local_battle_formation.gd")
const Role=preload("res://game/role_creation.gd")
const Identity=preload("res://game/school_control.gd")
const HURRICANE=Lessons.HURRICANE
const INITIATIVE=Lessons.INITIATIVE
const MARK="school_initiative"
const TURN="school_initiative_round"
static func limit(stars:int,base_:int)->int:
	if stars<0:return 0
	var n=base_
	for row in [[10,2],[20,3],[40,4],[60,5]]:
		if stars>=row[0]:n=row[1]
	return n
static func enemy_row(target:String,count_:int)->Array:
	var ids=["enemy1"] if count_==1 else Formation.ids(count_)
	if target not in ids:return []
	var sizes=Formation.row_sizes(count_)
	if sizes.is_empty():
		sizes=[]
		var n=count_
		while n>0:sizes.append(mini(2,n));n-=2
	var first=0
	for size in sizes:
		var row=ids.slice(first,first+int(size));first+=int(size)
		if target in row:return row
	return []
static func picks(sim,target:String,legal:Array,top:int)->Array:
	var count_=sim.units.values().filter(func(u):return u.get("side")=="enemy").size()
	var same=enemy_row(target,count_)
	if top<1 or target not in legal or target not in same:return []
	var out=[target]
	same.sort_custom(func(a,b):
		var ia=absi(int(a.trim_prefix("enemy"))-int(target.trim_prefix("enemy")));var ib=absi(int(b.trim_prefix("enemy"))-int(target.trim_prefix("enemy")))
		return ia<ib if ia!=ib else int(a.trim_prefix("enemy"))<int(b.trim_prefix("enemy")))
	for id in same:
		if id!=target and id in legal and out.size()<top:out.append(id)
	return out
static func variant(sim,r:Dictionary)->Dictionary:
	var out=r.duplicate(true);var pet=Aid.main_pet(sim)
	out.targets=limit(int(pet.get("assist_stars",-1)),int(r.under10_targets))
	out.description+=" 当前真实主将：%s，最多同排%d敌（不跨排补位）。"%[str(pet.get("name","无")),out.targets]
	return out
static func body_metadata(u:Dictionary,v:Dictionary,r:Dictionary)->Dictionary:
	return {"rank":int(r.rank),"source_body":str(u.get("source_appearance","")),"source_appearance":str(u.get("source_appearance","")),"source_id":str(u.id),"source_pet_key":str(u.get("source_pet_id","")),"source_pet_uid":str(u.get("assist_uid","")),"target_body":str(v.get("source_appearance",""))}
static func annotate(e:Array,first:int,u:Dictionary,v:Dictionary,id:String,r:Dictionary)->void:
	for i in range(first,e.size()):
		var z=e[i]
		if z.get("actor")==u.id and z.get("target")==v.id and (z.get("skill")==id or z.get("incoming_skill")==id):
			z.merge(body_metadata(u,v,r),true)
static func hurricane(sim,e:Array,u:Dictionary,target:String,legal:Array,r:Dictionary):
	var pet=Aid.main_pet(sim)
	if pet.is_empty():return
	var group=picks(sim,target,legal,int(r.targets))
	if group.is_empty():return
	e[-1].merge({"source_body":str(u.source_appearance),"main_pet_id":pet.id,"main_pet_key":str(pet.source_pet_id),"main_pet_uid":str(pet.get("assist_uid","")),"main_pet_appearance":str(pet.source_appearance),"main_pet_stars":int(pet.assist_stars),"target_count":group.size(),"row_targets":group.duplicate(),"assist_actor":pet.id},true)
	for id in group:
		var v=sim.units[id];var first=e.size()
		if int(v.hp)<=0 or int(pet.hp)<=0 or not is_same(pet,sim.units.get(pet.id,{})):break
		sim._apply(e,pet,v,HURRICANE,maxi(1,roundi(sim._damage(pet,v,1.)*.01*int(r.percent))))
		annotate(e,first,pet,v,HURRICANE,r)
static func setup(sim,p:Dictionary)->void:
	var identity=Role.get_role(p);var row=sim._school_rows.get(INITIATIVE,{})
	if identity.get("school_id")!=5 or row.is_empty() or not sim.units.has("hero1"):return
	sim.units.hero1[MARK]={"rank":int(row.rank),"chance_pct":int(row.chance_pct),"percent":int(row.percent),"per_round":int(row.per_round)}
static func strip_alternate(u:Dictionary)->void:
	u.erase(MARK);u.erase(TURN)
static func before_attack(sim,e:Array,u:Dictionary,v:Dictionary)->bool:
	var r=v.get(MARK,{})
	if not r is Dictionary or r.is_empty() or v.get("id")!="hero1" or v.get("source_type")=="yuan" or v.get("source_appearance") not in Role.AVATARS or v.get("side")==u.get("side") or u.get(Counter.MELEE)!=true or int(u.hp)<=0 or int(v.hp)<=0:return false
	if not is_same(u,sim.units.get(u.id,{})) or not is_same(v,sim.units.get(v.id,{})):return false
	var rank=int(r.get("rank",0));var data=Lessons.FACT[INITIATIVE]
	if rank not in range(1,13) or r.get("chance_pct")!=data.chance[rank-1] or r.get("percent")!=data.percent[rank-1] or not int(r.get("per_round",-1)) in range(0,11):return false
	for field in ["sleep","bind","shura_sleep","pet_stun"]:
		if int(v.get(field,0))>0:return false
	if not v.get("trap_frozen",{}).is_empty() or Identity.family_id(v,"stone")!="" or Identity.family_id(v,"confusion")!="":return false
	var occ=Grid.occupied(sim.units)
	if not occ.has(u.id) or not occ.has(v.id):return false
	var cells=Grid.path(sim.units,str(u.id),str(v.id))
	if cells.is_empty() and Grid.distance(occ[u.id],occ[v.id])!=1:return false
	var old=v.get(TURN,{})
	var used=int(old.get("count",0)) if old is Dictionary and int(old.get("round",-1))==sim.round_no else 0
	if int(r.per_round)>0 and used>=int(r.per_round):return false
	if sim.rng.randf()>=float(r.chance_pct)*.01:return false
	v[TURN]={"round":sim.round_no,"count":used+1}
	var first=e.size()
	sim._ev(e,"initiative_strike",v.id,u.id,INITIATIVE,0)
	e[-1].merge(body_metadata(v,u,r),true)
	e[-1].merge({"phase":"before_basic","chance_pct":int(r.chance_pct),"damage_pct":int(r.percent),"cells":cells.duplicate(),"round":sim.round_no},true)
	sim._apply(e,v,u,INITIATIVE,maxi(1,roundi(sim._damage(v,u,1.)*.01*int(r.percent))))
	annotate(e,first,v,u,INITIATIVE,r)
	for q in e.slice(first):
		if q.get("kind")=="defeat" and q.get("target")==u.id:return true
	return int(u.hp)<=0 or not is_same(u,sim.units.get(u.id,{}))
