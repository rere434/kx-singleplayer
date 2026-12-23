extends RefCounted
## Independent source catalogs; missing clothing must not switch off original boots or vice versa.
const Mark=preload("res://game/addition_state.gd")
const LABEL={"boots":"鞋子","belt":"腰带","robe":"门派衣服"}
var armor=preload("res://game/local_armor.gd").new()
var robe=preload("res://game/local_robe.gd").new()
var rows={}
func load_local(base:String)->bool:
	rows={};var a=armor.load_local(base);var b=robe.load_local(base)
	if a:rows.merge(armor.rows)
	if b:rows.merge(robe.rows)
	return a or b
func worn(p:Dictionary,slot:String)->String:return robe.worn(p,slot) if slot=="robe" else armor.worn(p,slot)
func catalog(id:String):return robe if robe.rows.has(id) else armor
func can_wear(p:Dictionary,id:String)->String:return catalog(id).can_wear(p,id)
func change(p:Dictionary,id:String,remove:bool,store:Callable)->Dictionary:return catalog(id).change(p,id,remove,store)
func display(id:String)->String:return catalog(id).display(id)
func stats(p:Dictionary,defense:int,speed:int)->Array:
	var pc={"def":0,"spd":0};var flat={"def":0,"spd":0}
	for slot in LABEL:
		var id=worn(p,slot)
		if not id.is_empty() and Mark.usable(p,id,rows[id]):
			var i=rows[id];pc[i.stat]+=i.pct;flat[i.stat]+=i.fixed
	return [defense+roundi(defense*pc.def*.01)+flat.def,speed+roundi(speed*pc.spd*.01)+flat.spd]

## Only the actually equipped, independently verified belt may use this family's sockets.
func socket_effects(p:Dictionary,source)->Dictionary:
	var id=worn(p,"belt")
	if id=="" or not source.has(id) or not Mark.usable(p,id,rows[id]):return Mark.gem_effects({}, {})
	var proof=source.row(id)
	if not proof.get("belt",false):return Mark.gem_effects({}, {})
	return Mark.gem_effects(Mark.record(p,id),{"socket_gems":proof.gems})
