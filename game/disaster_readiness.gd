extends RefCounted
## Independent local practice record. Does NOT stand in for any original quest flag,
## attempt, victory, pending ascension, or immortal rank. No additional rewards.
const Yuan=preload("res://game/yuan_ying.gd")
const Role=preload("res://game/role_creation.gd")
const Breeder=preload("res://game/breeder_policy.gd")
const KEY="local_disaster_preparation"
const SCHEMA="kx.disaster-readiness/1"
const DEFAULT="res://rules/disaster_readiness.json"
const OVERRIDE="user://disaster_readiness.local.json"
const RANGE={"hero_level":[1,130],"yuan_level":[1,130],"practice_wins":[0,100]}
const CAP=100

static func policy()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(DEFAULT))
	if not p is Dictionary or p.get("schema")!=SCHEMA or p.size()!=RANGE.size()+2:return {}
	if FileAccess.file_exists(OVERRIDE):
		var f=FileAccess.open(OVERRIDE,FileAccess.READ)
		if not f or f.get_length()>16384:return {}
		var v=JSON.parse_string(f.get_as_text())
		if not v is Dictionary:return {}
		for k in v:
			if not RANGE.has(k) and k!="enabled":return {}
		p.merge(v,true)
	if not p.get("enabled") is bool:return {}
	for k in RANGE:
		if not Role._exact_int(p.get(k),RANGE[k][0],RANGE[k][1]):return {}
		p[k]=int(p[k])
	return p

static func state(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"receipts":[]}
	var rec=p[KEY];var identity=Yuan.owner(p)
	if not rec is Dictionary or rec.size()!=3 or rec.get("schema")!=SCHEMA or identity.is_empty() or not Yuan.owner_matches(rec.get("owner"),identity) or not rec.get("receipts") is Array or rec.receipts.size()>CAP or not p.get("claimed") is Array:
		return {"ok":false,"message":"预修凭据账本异常；不覆盖。"}
	var seen={}
	for tick in rec.receipts:
		if not tick is String or tick.is_empty() or tick.length()>256 or seen.has(tick) or not tick in p.claimed:
			return {"ok":false,"message":"预修凭据重复或不属于已结算战斗；不覆盖。"}
		seen[tick]=true
	return {"ok":true,"receipts":rec.receipts.duplicate()}

static func status(p:Dictionary)->Dictionary:
	var cfg=policy();var st=state(p);var y=Yuan.status(p)
	var lv=0;var yl=0
	if not Role.opening_mode(p)=="adventure" or not Role._exact_int(p.get("level"),1,1000000) or Yuan.owner(p).is_empty():return {"ok":false,"message":"仅正式单机人物可查看渡劫预修。"}
	lv=int(p.level)
	if not st.ok or not y.ok or cfg.is_empty():return {"ok":false,"message":"等级、元婴、凭据或预修参数不能核验；保留原档。"}
	if y.exists:yl=int(y.data.level)
	var local=cfg.enabled and y.exists and lv>=cfg.hero_level and yl>=cfg.yuan_level
	var official=y.exists and lv>=130 and yl>=130
	var training=st.receipts.size()>=cfg.practice_wins
	return {"ok":true,"enabled":cfg.enabled,"has_yuan":y.exists,"hero_level":lv,"yuan_level":yl,"local_levels_met":local,"official_levels_met":official,
		"local_ready":local and training,"practice_count":st.receipts.size(),"practice_goal":cfg.practice_wins,"practice_met":training,
		"local_level_targets":[cfg.hero_level,cfg.yuan_level],"adjusted_levels":cfg.hero_level!=130 or cfg.yuan_level!=130,
		"cultivation_verified":false,"challenge_implemented":false,"can_begin":false,"original_attempt_cap":1}

# Host calls this on the *same* reward candidate being committed to disk. Do not
# mutate the previous profile, fabricate a ticket, or independently save a reward.
# Only the actual surviving active Yuan on an ordinary/native-drill win counts.
static func stage_win(before:Dictionary,candidate:Dictionary,snap:Dictionary,ordinary:bool,base_xp:int)->bool:
	var cfg=policy()
	if not ordinary or cfg.is_empty() or not cfg.enabled or Role.opening_mode(before)!="adventure" or Breeder.active(before):return false
	var rec=state(before)
	if not rec.ok or rec.receipts.size()>=CAP or candidate.get(KEY)!=before.get(KEY):return false
	if snap.get("result")!="win" or not snap.get("battle_id") is String or snap.battle_id.is_empty() or snap.battle_id.length()>256 or not before.get("claimed") is Array or not candidate.get("claimed") is Array:return false
	var id=snap.battle_id
	if id in before.claimed or candidate.claimed.count(id)!=1 or candidate.claimed.size()!=before.claimed.size()+1 or int(candidate.get("wins",0))!=int(before.get("wins",0))+1 or Yuan.owner(candidate)!=Yuan.owner(before):return false
	var route=Yuan.split(before,snap,base_xp)
	if not route.ok or not route.bound or snap.yuanying.active!="yuan":return false
	if not snap.get("units") is Array or not snap.units.any(func(u):return u is Dictionary and u.get("id")=="hero1" and u.get("side")=="ally" and u.get("source_appearance")==Yuan.FACE and u.get("source_type")=="yuan" and Role._exact_int(u.get("hp"),1,1000000000)):return false
	var new_y=Yuan.status(candidate)
	if not new_y.ok or not new_y.exists:return false
	var ticks=rec.receipts.duplicate();ticks.append(id)
	candidate[KEY]={"schema":SCHEMA,"owner":Yuan.owner(before),"receipts":ticks}
	return true
