extends RefCounted
const R=preload("res://game/pet_dao_reflect.gd")
const C=preload("res://fx/native_counter_presentation.gd")
static func label(s:Dictionary,looks:Dictionary,e:Dictionary)->String:
	if not R.NATIVE.has(str(e.get("skill",""))) or e.get("kind")!="dao_reflect_contact" or e.get("draw",0)<=0:return ""
	var a=C.unit(s,str(e.actor));var b=C.unit(s,str(e.target));var f=a.get(R.MARK,{})
	if a.is_empty() or b.is_empty() or not R.same(a,f) or e.get("uid")!=f.uid or e.get("key")!=f.key or a.source_appearance!=e.get("source_body") or b.source_appearance!=e.get("target_body") or looks.get(e.actor)!=e.get("source_body") or looks.get(e.target)!=e.get("target_body"):return ""
	var q=f.rows.get(e.get("range",""),{})
	if q.is_empty() or q.id!=e.skill or q.authority!=e.get("authority") or q.chance!=e.get("chance") or q.pct!=e.get("pct") or int(e.get("draw",0))>100 or e.get("triggered")!=(e.draw<=e.chance):return ""
	var label_=str(R.NATIVE[e.skill].name)+" · "+str(e.authority)
	if not e.triggered:return label_+"（本次未触发）"
	if q.range=="ranged":return label_+" · 免伤%d/返伤%d"%[int(e.prevented),int(e.returned)]
	return label_+" · 返伤%d"%int(e.returned)
