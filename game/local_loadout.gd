extends RefCounted
## Independent source catalogs; missing clothing must not switch off original boots or vice versa.
const Mark=preload("res://game/addition_state.gd")
const LABEL={"boots":"鞋子","belt":"腰带","robe":"门派衣服"}
var armor=preload("res://game/local_armor.gd").new()
var robe=preload("res://game/local_robe.gd").new()
var rows={}
func load_local(base:String,grades=null)->bool:
	rows={};var a=armor.load_local(base);var b=robe.load_local(base)
	if grades==null:
		grades=preload("res://game/armor_grade_source.gd").new();grades.load_local(base)
	if a:armor.attach_grades(grades);rows.merge(armor.rows)
	if b:robe.attach_grades(grades);rows.merge(robe.rows)
	return a or b
func worn(p:Dictionary,slot:String)->String:return robe.worn(p,slot) if slot=="robe" else armor.worn(p,slot)
func catalog(id:String):return robe if robe.rows.has(id) else armor
func can_wear(p:Dictionary,id:String)->String:return catalog(id).can_wear(p,id)
func change(p:Dictionary,id:String,remove:bool,store:Callable)->Dictionary:return catalog(id).change(p,id,remove,store)
func display(id:String)->String:return catalog(id).display(id)
func stats(p:Dictionary,defense:int,speed:int,addition=null,accessory_speed:Array=[])->Array:
	var pc={"def":0,"spd":0};var flat={"def":0,"spd":0}
	if accessory_speed.size()==2:pc.spd=int(accessory_speed[0]);flat.spd=int(accessory_speed[1])
	for slot in LABEL:
		var id=worn(p,slot)
		if not id.is_empty() and Mark.usable(p,id,rows[id]):
			var i=rows[id];var extra=addition.extra(p,id,i.stat) if addition!=null else [0,0]
			pc[i.stat]+=i.pct+int(extra[0]);flat[i.stat]+=i.fixed+int(extra[1])
	return [defense+roundi(defense*pc.def*.01)+flat.def,speed+roundi(speed*pc.spd*.01)+flat.spd]

## Independent physical pieces, only the actually equipped original slot. Shoes cannot add life.
func socket_effects(p:Dictionary,source)->Dictionary:
	var out=Mark.gem_effects({}, {})
	for slot in LABEL:
		var id=worn(p,slot)
		if id=="" or not source.has(id) or not Mark.usable(p,id,rows[id]):continue
		var proof=source.row(id)
		if proof.get("armor_slot","")!=slot or source.role_issue(p,id)!="":continue
		var marked=Mark.record(p,id)
		if not source.piece_ok(id,marked):continue
		var fx=Mark.gem_effects(marked,{"socket_gems":proof.gems})
		for k in ["mana","speed","life","power","experience"]:out[k]+=int(fx[k])
	return out
