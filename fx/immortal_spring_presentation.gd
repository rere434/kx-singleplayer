extends RefCounted
## Read-only 5670 original spring cap-buff, never heals a unit in this layer.
const ID="200115"
const CURSE="300000"
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
const Native=preload("res://fx/native_pet_presentation.gd")

static func native_route(r:Dictionary)->bool:
	var a=r.get("actions",{})
	return a is Dictionary and [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uTimeDelayBeforeStart")]==["1","902","0","1","612","1800","0","1","320","1","0"] and r.get("groups")==[] and r.get("sounds")=={"attack":"sound/tskill-magic.wav"}

static func paid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var u=Thunder.owner(snap,looks)
	if u.is_empty() or u.get("hp",0)<=0 or c.get("actor")!="hero1" or c.get("kind")!="cast" or c.get("learned_immortal")!=true or c.get("source_body")!=u.get("source_appearance"):return false
	var rank_=Native.rank(c)
	if not c.has("rank") or rank_<1 or rank_>12 or c.get("skill") not in [ID,CURSE] or not c.get("source_route") is Dictionary:return false
	if c.skill==CURSE and (rank_!=1 or c.get("amount")!=140):return false
	if c.skill==ID and (not native_route(c.source_route) or (c.get("amount") not in [72,140] if rank_==1 else c.get("amount")!=140)):return false
	return c.get("gp_cost")==500 and Thunder.integer(c.get("gp_before"),500,int(u.max_god_power)) and c.gp_before==u.god_power and Thunder.integer(c.get("gp_after"),0,int(u.max_god_power)) and int(c.gp_before)-int(c.gp_after)==500

static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,i:int)->String:
	# The original thunder guard checks only its own skill. Verify these
	# separate 500-GP debits before recognizing any post-cast recovery.
	if i<0 or i>=events.size():return ""
	var found={};var u=Thunder.owner(snap,looks)
	for j in i:
		var c=events[j]
		if c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and c.get("skill") in [ID,CURSE] and c.has("gp_cost"):
			if not found.is_empty() or not paid(snap,looks,c):return ""
			found=c
	if found.is_empty() or u.is_empty():return Thunder.gain_label(snap,looks,events,i)
	var e:Dictionary=events[i]
	if e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("skill")!="" or e.get("kind")!="god_power_gain" or e.get("source_body")!=u.get("source_appearance") or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power or e.get("gp_before")!=found.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(u.max_god_power)) or not Thunder.integer(e.get("gp_after"),0,int(u.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)

static func plan(snap:Dictionary,looks:Dictionary,events:Array,i:int)->Dictionary:
	if i<0 or i>=events.size():return {}
	var c:Dictionary=events[i]
	if not paid(snap,looks,c) or c.get("skill")!=ID:return {}
	var grade=Native.rank(c);var cap=3 if grade<=6 else 5
	var eligible={}
	for v in snap.get("units",[]):
		if v.get("side")=="ally" and int(v.get("hp",0))>0 and not str(v.get("source_appearance","")).is_empty() and looks.has(v.get("id")) and v.source_appearance==looks[v.id]:eligible[v.id]=v
	if not eligible.has(c.get("target")) or not Thunder.integer(c.get("target_count"),1,cap) or int(c.target_count)>eligible.size():return {}
	var labels={};var seen={}
	for j in range(i+1,events.size()):
		var e:Dictionary=events[j]
		if e.get("kind")=="cast":break
		if e.get("skill")!=ID:continue
		var dst=e.get("target","")
		if e.get("kind")!="buff" or e.get("actor")!="hero1" or e.get("stat")!="both" or not eligible.has(dst) or seen.has(dst) or seen.size()>=c.target_count or e.get("rank")!=grade or e.get("learned_immortal")!=true or e.get("source_body")!=c.source_body or e.get("target_body")!=looks[dst]:return {}
		if not Thunder.integer(e.get("amount"),1,3) or not Thunder.integer(e.get("percent"),1,100) or not e.get("refreshed") is bool:return {}
		for k in ["hp","mp"]:
			var pre=e.get(k+"_cap_before");var post=e.get(k+"_cap_after")
			if not Thunder.integer(pre,1,1000000000) or not Thunder.integer(post,1,1000000000) or pre!=eligible[dst].get("max_"+k):return {}
		labels[j]="生命上限 %d→%d · 法力上限 %d→%d · %d回合"%[e.hp_cap_before,e.hp_cap_after,e.mp_cap_before,e.mp_cap_after,e.amount];seen[dst]=true
	if seen.size()!=int(c.target_count) or not seen.has(c.target):return {}
	return {"labels":labels,"motions":[{"at":0.,"code":902},{"at":0.,"code":612}]}
