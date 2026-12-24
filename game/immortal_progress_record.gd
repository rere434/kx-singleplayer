extends RefCounted
## Completed advanced local ascensions. The current quest is stored separately;
## no pending material/defeat/preview may increase the effective rank.
const Role=preload("res://game/role_creation.gd")
const KEY="local_immortal_progress_v1"
const SCHEMA="kx.immortal-progress/1"
const MAX_RANK=16
const STONES={"green":"2012097","blue":"2012098"}
const BANNERS={12:"2012547",13:"2012548",14:"2012549",15:"2012550",16:"2012551"}
static func need_level(rank_:int)->int:return 130+5*(rank_-11)
static func stone_cost(rank_:int)->int:return 20 if rank_<=13 else 30
static func points_limit(rank_:int)->int:return 5 if rank_<=13 else 10
static func owner_matches(a,b)->bool:
	return a is Dictionary and b is Dictionary and a.size()==3 and a.get("name")==b.get("name") and Role._exact_int(a.get("leader"),int(b.get("leader",-1)),int(b.get("leader",-1))) and Role._exact_int(a.get("school"),int(b.get("school",-1)),int(b.get("school",-1)))
static func fail()->Dictionary:return {"ok":false,"message":"本机高级仙阶完成履历、来源或资格不符；原档不覆盖。"}
static func valid_day(v)->bool:
	if not v is String or v.length()!=10 or v[4]!="-" or v[7]!="-":return false
	var fields=v.split("-")
	if fields.size()!=3:return false
	for x in fields:
		if not x.is_valid_int():return false
	var y=int(fields[0]);var m=int(fields[1]);var d=int(fields[2])
	if y<1970 or y>9999 or m<1 or m>12 or d<1:return false
	var leap=y%4==0 and (y%100!=0 or y%400==0)
	var month=[31,29 if leap else 28,31,30,31,30,31,31,30,31,30,31]
	return d<=month[m-1] and "%04d-%02d-%02d"%[y,m,d]==v
static func battle(q,kind:String,used:Dictionary)->bool:
	if not q is Dictionary or q.size()!=6 or not valid_day(q.get("day")) or q.get("kind")!=kind or not q.get("ticket") is String or q.ticket.length()<7 or q.ticket.length()>128 or used.has(q.ticket) or not Role._exact_int(q.get("rounds"),1,10000) or not Role._exact_int(q.get("earned"),0,30) or not q.get("foes") is Array or q.foes.is_empty() or q.foes.size()>10:return false
	if (kind=="trial" and q.earned!=0) or (kind=="collect" and q.earned==0):return false
	for a in q.foes:
		if not a is Dictionary or a.size()!=4 or not a.get("type") is String or not a.type.is_valid_int() or not a.get("body") is String or not a.body.begins_with("monster_") or not a.body.trim_prefix("monster_").is_valid_int() or not Role._exact_int(a.get("start_hp"),1,1000000) or a.get("final_hp")!=0:return false
	used[q.ticket]=true;return true
static func status(p:Dictionary,first:Dictionary)->Dictionary:
	if not first.ok or first.phase!="ascended":return fail()
	if not p.has(KEY):return {"ok":true,"rank":11,"history":[]}
	var d=p[KEY];var owner=first.record.owner
	if not d is Dictionary or d.size()!=4 or d.get("schema")!=SCHEMA or not owner_matches(d.get("owner"),owner) or d.get("source_sha")!=first.record.source_sha or not d.get("history") is Array or d.history.is_empty() or d.history.size()>5:return fail()
	var used={};var last_time=0
	for i in d.history.size():
		var r=d.history[i];var to=12+i;var req=need_level(to)
		if not r is Dictionary or r.size()!=13 or r.get("prior_rank")!=to-1 or r.get("new_rank")!=to or not Role._exact_int(r.get("owner_level"),req,1000000) or not Role._exact_int(r.get("yuan_level"),req,160) or r.get("allocated")!=points_limit(to-1) or r.get("stone_cost")!=stone_cost(to) or r.get("faction") not in STONES or r.get("stone_id")!=STONES.get(r.get("faction")) or r.get("route") not in ["historical_banner","client_token"] or r.get("token_item")!=(BANNERS[to] if r.route=="historical_banner" else "2001443") or not Role._exact_int(r.get("time"),maxi(1,last_time),99999999999) or not r.get("collections") is Array or r.collections.is_empty() or r.collections.size()>30:return fail()
		var total=0
		for q in r.collections:
			if not battle(q,"collect",used):return fail()
			total+=int(q.earned)
		if total!=stone_cost(to) or not battle(r.get("trial"),"trial",used):return fail()
		last_time=int(r.time)
	var effective=11+d.history.size()
	if int(p.get("level",0))<need_level(effective) or not p.get("local_yuanying") is Dictionary or int(p.local_yuanying.get("level",0))<need_level(effective):return fail()
	return {"ok":true,"rank":effective,"history":d.history.duplicate(true)}
