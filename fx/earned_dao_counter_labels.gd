extends RefCounted
## A passive has no cast recipe. Present only an actual contact/immunity from
## the same earned individual, without a made-up generic retaliatory animation.
const P=preload("res://game/pet_core_counter_proof.gd")
const C=preload("res://fx/native_counter_presentation.gd")
static func label(s:Dictionary,looks:Dictionary,events:Array,i:int)->String:
	if i<0 or i>=events.size():return ""
	var e=events[i];var id=str(e.get("skill",""));var who=str(e.get("actor",""));var other=str(e.get("target",""))
	var owner=C.unit(s,who);var peer=C.unit(s,other)
	if owner.is_empty() or peer.is_empty() or peer.get("side")!="enemy" or not P.has_skill(owner,id) or e.get("uid","")!=owner.get("birth_source_uid","") or int(e.get("round",-1))!=int(s.get("round",-2)):return ""
	if looks.get(who,"")!=owner.get("source_appearance","?") or looks.get(other,"")!=peer.get("source_appearance","?") or e.get("dao_rank",-1)!=owner[P.FLAG].rank:return ""
	if id==P.IMMUNE and e.get("kind")=="counter_immune" and e.get("counter_skill","") in ["900003","6100035",P.RESPONSE] and C.initiating_attack(events,i,who,other):return "内丹 · 反击免疫"
	if id!=P.RESPONSE or e.get("kind")!="dao_counter_contact" or e.get("pet_key","")!=owner.get("source_pet_id","?") or not C.initiating_attack(events,i,other,who):return ""
	var first=e.get("sequence",0)==1
	if not C.integer(e.get("sequence"),1,1000000) or e.get("chance",0)!=(100 if first else 30):return ""
	if e.has("blocked"):return "内丹反击 · 对方免反"
	if first and e.get("draw")==0 and e.get("triggered")==true:return "内丹 · 首次必反"
	if not first and C.integer(e.get("draw"),1,100) and e.get("triggered")== (e.draw<=30):return "内丹 · 反击触发" if e.triggered else "内丹 · 本次未反击"
	return ""
