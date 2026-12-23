extends RefCounted
## Native permanent free point medicines; the blocked pet group is not usable.
const Role=preload("res://game/role_creation.gd")
const KEY="permanent_draughts"
const SCHEMA="kx.permanent-point-draught/1"
const FACTS={"1100102":["顺气丹",2,"hero","此丹服后可顺气提神，作用于人，服用可增加1点属性点，为2级丹药。"],"1100103":["行气丹",3,"hero","相传此丹可益气补血，疏通经脉，作用于人，服用可增加1点属性点，为3级丹药。"],"1100104":["益气丹",4,"hero","此丹能益气补血，提神醒脑，让人灵力倍增，作用于人，服用可增加1点属性点，为4级丹药。"],"1100105":["妙手神丹",5,"hero","此神丹犹如一双妙手，有回春还童之功效，作用于人，服用可增加1点属性点，为5级丹药。"],"1100087":["潜金丹",6,"human_or_yuan","据称此丹服后万邪众精不敢前，又辟盗贼虎狼也，作用于人和元婴，可增加1点属性点，为6级丹药。"],"1100088":["风云丹",7,"human_or_yuan","据称此丹曾一度为风云之物，人皆想得之，作用于人和元婴，服用可增加1点属性点，为7级丹药。"],"1100089":["扶正丹",8,"human_or_yuan","相传服此丹则飞行轻举，不用羽翼。作用于人和元婴，服用可增加1点属性点，为8级丹药。"],"1100090":["神风丹",9,"human_or_yuan","据称此丹百日服之不死，作用于人和元婴，服用可增加1点属性点，为9级丹药。"],"1100091":["九天碧心丹",10,"human_or_yuan","此丹相传只有天上才有，作用于人和元婴，服用可增加1点属性点，为10级丹药。"]}
const PAUSED_PET={"1100106":"甘霖丹","1100107":"培元丹","1100108":"日月丹","1100109":"九转神丹","1100097":"延命散","1100098":"续命散","1100099":"展命散","1100100":"长命散","1100101":"凝神长命散"}
static func owner(p:Dictionary)->Dictionary:
	var r=Role.get_role(p)
	return {} if r.is_empty() else {"name":r.name,"leader":int(r.leader),"school":int(r.school_id)}
static func allowed(id:String,body:String)->bool:
	return FACTS.has(id) and (body=="hero" or (body=="yuan" and FACTS[id][2]=="human_or_yuan"))
static func read(record:Dictionary,body_owner,body:String)->Dictionary:
	if not record.has(KEY):return {"ok":true,"used":[]}
	var d=record[KEY]
	if body not in ["hero","yuan"] or not body_owner is Dictionary or body_owner.is_empty() or not d is Dictionary or d.size()!=4 or d.get("schema")!=SCHEMA or d.get("body")!=body or not d.get("owner") is Dictionary or d.owner.size()!=3 or d.owner.get("name")!=body_owner.get("name") or not Role._exact_int(d.owner.get("leader"),int(body_owner.get("leader",-1)),int(body_owner.get("leader",-1))) or not Role._exact_int(d.owner.get("school"),int(body_owner.get("school",-1)),int(body_owner.get("school",-1))) or not d.get("used") is Array or d.used.size()>9:return {"ok":false,"message":"永久属性丹一次性身体收据不符；保留原档。"}
	var seen={}
	for id in d.used:
		if not id is String or not allowed(id,body) or seen.has(id):return {"ok":false,"message":"永久属性丹ID、对象或每种限一次不符；保留原档。"}
		seen[id]=true
	return {"ok":true,"used":d.used.duplicate()}
static func grant(record:Dictionary,body_owner,body:String,id:String)->Dictionary:
	var q=read(record,body_owner,body)
	if not q.ok:return q
	if not body_owner is Dictionary or body_owner.is_empty() or not allowed(id,body) or id in q.used:return {"ok":false,"message":"该丹不可用于此身体或此身体已经用过一次。"}
	q.used.append(id);var next=record.duplicate(true);next[KEY]={"schema":SCHEMA,"owner":body_owner.duplicate(),"body":body,"used":q.used}
	return {"ok":true,"record":next}
