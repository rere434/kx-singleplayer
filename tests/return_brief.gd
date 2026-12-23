extends SceneTree
const B=preload("res://app/return_brief.gd")
const D=preload("res://app/persistence.gd")
var yes=0
var errors=[]
func ck(b:bool,t:String):
	if b:yes+=1
	else:errors.append(t)
func _initialize():
	var legacy={"version":1,"pets":{},"claimed":[],"inventory":{},"wins":0}
	var r={"version":1,"leader":1,"name":"竹溪","school_id":2,"school_name":"蓬莱","avatar":"player_0003","starter_type":"402600"}
	var path="map/map/bamboo.dmap";var w={"map":"bamboo","cell":[22.0,22.0]};var idx={"ok":true,"paths":{path:"map/map/bamboo.DMap"},"collisions":{}}
	ck(B.school(legacy).id==0 and B.school(legacy).kind=="旁听","no original role remains a demo-compatible auditor")
	var p=legacy.duplicate(true);p.created_role=r
	var before=JSON.stringify([p,w,idx])
	var b=B.summary(p,w,idx);ck(b.hero=="竹溪 · 蓬莱" and b.map=="竹林" and b.position==" (22,22)" and b.can_resume,"named save, original map and coordinates")
	ck(b.hint.contains("普通斗法") and not b.hint.contains("已打赢"),"first win not faked")
	ck(before==JSON.stringify([p,w,idx]),"preview never mutates save or file index")
	p.wins=1;b=B.summary(p,w,idx);ck(b.hint.contains("蓬莱法术"),"only the real school's next known entry is recommended")
	p.penglai_lessons={"v":1};ck(not B.summary(p,w,idx).hint.contains("学费"),"no invented next spell")
	ck(not B.summary(p,w,{}).can_resume,"scan not ready")
	var none={"ok":true,"paths":{},"collisions":{}};ck(not B.summary(p,w,none).can_resume and B.summary(p,w,none).hint.contains(path),"missing saved map, no silent alternate")
	var collision=idx.duplicate(true);collision.collisions[path]=["a","b"];ck(not B.summary(p,w,collision).can_resume and B.summary(p,w,collision).hint.contains("冲突"),"case ambiguity")
	ck(not B.summary(p,{"map":"../else","cell":[0,0]},idx).can_resume,"invalid stored map id")
	ck(B.summary(p,{"fresh_spawn":true},idx).can_resume,"unspawned role can start on available original map")
	var i=1
	for pet in ["402700","402600","301800","402500","201600","312000"]:
		var q=p.duplicate(true);q.created_role.school_id=i;q.created_role.starter_type=pet
		var deck=B.school(q);ck(deck.id==i and ((deck.path!="")==(i in [1,2,3,4,5,6])),"school routing "+str(i));i+=1
	var broken=p.duplicate(true);broken.created_role.school_id=1.5
	ck(B.school(broken).id==-1 and not B.summary(broken,w,idx).can_resume,"malformed identity never becomes an auditor")
	ck(not D.unpack_slot(D.pack_slot(broken,w)).ok and D.unpack_slot(D.pack_slot(p,w)).ok and D.unpack_slot(D.pack_slot(legacy,w)).ok,"invalid identity locks reads; both valid save formats accepted")
	print("RETURN_BRIEF ",JSON.stringify({"passed":yes,"errors":errors}));quit(0 if errors.is_empty() else 1)
