extends "res://game/battle_sim.gd"
## Only the two original individuals this local contract actually spawned may earn credit.
var _enrolled:Dictionary={}
var _defeated:Dictionary={}
var _template:=""
func enroll(template_id:String)->void:
	_template=template_id;_enrolled.clear();_defeated.clear()
	for uid in ["enemy1","enemy2"]:
		var u=units.get(uid)
		if u is Dictionary and u.side=="enemy" and int(u.hp)>0:
			u["patrol_template"]=template_id;_enrolled[uid]=u
func _ev(e:Array,kind:String,a:String,t:String,id:String,amount:int=0):
	super._ev(e,kind,a,t,id,amount)
	if kind!="defeat" or not _enrolled.has(t) or not units.has(t):return
	var u:Dictionary=units[t]
	if is_same(_enrolled[t],u) and int(u.hp)==0 and u.side=="enemy" and not bool(u.get("summoned",false)) and not bool(u.get("is_summon",false)) and u.get("patrol_template")==_template:_defeated[t]=true
func eligible_defeats(source:Dictionary)->int:
	var n=0
	for uid in _defeated:
		var u=units.get(uid)
		if u is Dictionary and is_same(_enrolled[uid],u) and u.get("patrol_template")==source.template and u.source_type==source.type and u.name==source.enemy and u.side=="enemy" and not bool(u.get("summoned",false)) and not bool(u.get("is_summon",false)) and int(u.hp)==0:n+=1
	return n
