extends RefCounted
## Original grade contract plus explicitly local duration/HP policy.
const ID="6101363"
const NAME="刚毅之躯"
const KEY="local_pet_fortitude_v1"
const V="kx.pet-fortitude/1"
const SPEC={"401600":["蒙玛","409","10401600"],"413500":["蒙玛公主","589","10413500"]}
const MP=[900,1000,1100,1200,1300,1400,1500,1600,1700]
const PCT=[25,28,31,34,37,40,45,50,60]
const GUIDE=[2,2,2,2,3,3,3,3,3]
const RAW=[2,2,2,2,2,3,3,3,3]
const STATUS="magic600_2"
const Role=preload("res://game/role_creation.gd")
const J=preload("res://game/pet_journal.gd")
const ACTIONS={"bHasIntone":"0","uIntoneAction":"401","uIntoneDelay":"0","bHasAtk":"1","uAtkAction":"950","uAtkDelay":"0","bHasFly":"0","uFlyIndex":"0","bHasHit":"1","uHitAction":"0","uHitCount":"1","uHitInterval":"0","bHasBack":"0","uBackAction":"0","uTimeDelayBeforeStart":"0","uNextDelay":"1000"}
const GROUPS={"strAtkEffect":["attack","caster","be_reduceestate"],"strHitEffect":["hit","target","eccboppofft_4"]}
static func policy_ok(c)->bool:
	return c is Dictionary and c.get("schema")==V and c.size()==4 and c.get("duration_mode") in ["guide_explain","client_status","strict"] and c.get("current_hp") in ["keep","proportional"] and c.get("refresh") in ["replace","keep_existing"]
static func duration(rank_:int,mode:String)->int:
	if rank_<1 or rank_>9 or mode not in ["guide_explain","client_status","strict"] or mode=="strict" and rank_>=5:return 0
	return RAW[rank_-1] if mode=="client_status" else GUIDE[rank_-1]
static func route_ok(r:Dictionary)->bool:
	if r.get("actions")!=ACTIONS or r.get("sounds")!={} or not r.get("groups") is Array or r.groups.size()!=GROUPS.size():return false
	var seen={}
	for g in r.groups:
		if not g is Dictionary or not GROUPS.has(g.get("field")) or seen.has(g.field) or [g.get("phase"),g.get("anchor"),g.get("name")]!=GROUPS[g.field]:return false
		seen[g.field]=true
	return true
static func owner(u:Dictionary,r:Dictionary)->bool:
	return u.get("id") in ["pet1","pet2"] and u.get("side")=="ally" and u.get("auto_template")=="hatched_catalog" and SPEC.has(u.get("source_type")) and u.get("source_appearance")=="monster_"+SPEC[u.source_type][1] and J.text_ok(u.get("birth_source_uid")) and J.text_ok(u.get("source_pet_id")) and r.get("source_id")==u.id and r.get("source_seat")==u.id and r.get("target_seat")==u.id and r.get("source_body")==u.source_appearance and r.get("target_body")==u.source_appearance and r.get("source_type")==u.source_type and r.get("target_type")==u.source_type and r.get("source_pet_key")==u.source_pet_id and r.get("target_pet_key")==u.source_pet_id and r.get("source_pet_uid")==u.birth_source_uid and r.get("target_pet_uid")==u.birth_source_uid
static func state_ok(u:Dictionary,r:Dictionary)->bool:
	if not owner(u,r) or not Role._exact_int(r.get("rank"),1,9) or r.get("skill")!=ID or r.get("scope")!="max_hp" or r.get("status_group")!=STATUS or r.get("tick_group")!="NULL" or r.get("source_status_good")!=0 or r.get("source_status_show")!=0 or r.get("hp_relation") not in ["keep","proportional"]:return false
	var n=int(r.rank)-1;var d=duration(n+1,str(r.get("source_mode","")))
	return d>0 and r.get("percent")==PCT[n] and r.get("source_duration")==RAW[n] and r.get("guide_duration")==GUIDE[n] and Role._exact_int(r.get("turns"),1,d)
