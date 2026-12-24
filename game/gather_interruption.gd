extends RefCounted
## A pending work ticket is session-only. This bridges the documented random
## interruption to an existing genuine local ordinary encounter. It never awards
## anything itself, persists a partial work order, or claims the original chance.
const Raw=preload("res://game/raw_collection.gd")
const Drop=preload("res://game/cargo_loss.gd")
const Rest=preload("res://game/local_rest.gd")
const Role=preload("res://game/role_creation.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
const CFG="res://rules/gather_interruption.json"
const LOCAL="user://gather_interruption.local.json"
static func config()->Dictionary:
	var d=DirAccess.open("user://")
	if d==null or d.is_link(LOCAL.get_file()) or d.dir_exists(LOCAL.get_file()):return {}
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.size()!=4 or c.get("schema")!="kx.gather-interruption/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if f==null or f.get_length()>1024:return {}
		var text=f.get_as_text();var over=JSON.parse_string(text)
		if not over is Dictionary or over.is_empty():return {}
		for k in over:
			if k=="schema" or not c.has(k) or text.count('"'+str(k)+'"')!=1:return {}
			c[k]=over[k]
	if not c.get("enabled") is bool or not Role._exact_int(c.get("chance_percent"),0,100) or not Role._exact_int(c.get("trigger_progress_percent"),10,90):return {}
	return c
static func tool_snapshot(raw,p:Dictionary,k:String)->Dictionary:
	var id=raw.tool_for(k,p)
	return {"id":id,"capacity":raw.capacity(p),"receipt":p.get(Raw.Production.KEY,{}).duplicate(true),"profession":raw.profession_snapshot(p)}
static func prepare(p:Dictionary,w,raw,root:String,extra:String,slot:String,k:String,site:String,total_ms:int,roll:int)->Dictionary:
	var c=config()
	if c.is_empty() or not c.enabled or not Role._exact_int(roll,0,99) or roll>=int(c.chance_percent) or not Role._exact_int(total_ms,2,3600000):return {}
	if slot=="" or root=="" or raw==null or raw.source!=root or not raw.raw.has(k) or not is_instance_valid(w) or not w.has_local_encounter() or Rest.owner(p)=="" or not raw.fresh():return {}
	var proof=Drop.world_proof(w,root,extra)
	if proof.is_empty() or site!=str(proof.map)+"/%d,%d/"%[int(proof.cell[0]),int(proof.cell[1])]+k:return {}
	var ledger=raw.ledger(p)
	if ledger.is_empty() or not raw.eligibility(p,k,site,Rest.now()).ok or (p.has(Raw.Production.KEY) and (not raw.production_ready or not raw.production.fresh())):return {}
	var trigger=clampi(ceili(float(total_ms)*int(c.trigger_progress_percent)/100.),1,total_ms-1)
	return {"v":1,"state":"work","token":str(Time.get_ticks_usec())+":"+Rest.owner(p),"battle_id":"","owner":Rest.owner(p),"root":root,"extra":extra,"slot":slot,"where":proof,"material":k,"site":site,"raw_source":raw.signature,"raw_policy":raw.settings.duplicate(true),"before":ledger,"tools":tool_snapshot(raw,p,k),"total_ms":total_ms,"elapsed_ms":0,"trigger_ms":trigger,"config":c}
static func match_(t:Dictionary,p:Dictionary,w,raw,root:String,extra:String,slot:String,site:String,k:String)->bool:
	if t.is_empty() or t.get("state") not in ["work","pending","ready"] or config()!=t.get("config") or t.get("owner")!=Rest.owner(p) or t.get("root")!=root or t.get("extra")!=extra or t.get("slot")!=slot or t.get("site")!=site or t.get("material")!=k:return false
	if raw==null or raw.source!=root or raw.signature!=t.get("raw_source") or not Compare.same_data(raw.settings,t.get("raw_policy")) or not raw.fresh() or not Compare.same_data(raw.ledger(p),t.get("before")) or not Compare.same_data(tool_snapshot(raw,p,k),t.get("tools")) or not raw.eligibility(p,k,site,Rest.now()).ok:return false
	if p.has(Raw.Production.KEY) and (not raw.production_ready or not raw.production.fresh()):return false
	var proof=Drop.world_proof(w,root,extra)
	return Drop.matching(t.get("where",{}),proof,true) and is_instance_valid(w) and w.has_local_encounter()
static func freeze(t:Dictionary,elapsed_ms:int)->bool:
	if t.get("state")!="work" or elapsed_ms<int(t.trigger_ms):return false
	t.elapsed_ms=t.trigger_ms;t.state="pending";return true
static func bind(t:Dictionary,snap:Dictionary)->bool:
	if t.get("state")!="pending" or not Drop.battle_ok(snap.get("battle_id")):return false
	t.battle_id=snap.battle_id;t.state="battle";return true
static func won(t:Dictionary,p:Dictionary,snap:Dictionary,field:Dictionary)->bool:
	if t.get("state") not in ["battle","ready"] or t.get("owner")!=Rest.owner(p) or t.get("token")!=field.get("gather_token") or field.get("custom",false) or field.get("drill",false) or field.has("herb_plan") or snap.get("result")!="win" or not Drop.battle_ok(snap.get("battle_id")) or t.get("battle_id")!=snap.battle_id or snap.battle_id not in p.get("claimed",[]):return false
	t.state="ready";return true
static func remaining(t:Dictionary)->int:
	if t.get("state")!="ready" or not Role._exact_int(t.get("total_ms"),2,3600000) or not Role._exact_int(t.get("elapsed_ms"),1,int(t.total_ms)-1):return 0
	return int(t.total_ms)-int(t.elapsed_ms)
static func ready_at(t:Dictionary,p:Dictionary,w,root:String,extra:String,slot:String)->bool:
	if remaining(t)<=0 or t.get("owner")!=Rest.owner(p) or t.get("root")!=root or t.get("extra")!=extra or t.get("slot")!=slot or t.get("battle_id") not in p.get("claimed",[]) or not is_instance_valid(w):return false
	var s=w.state();var a=t.get("where",{})
	return s.get("map") == a.get("map") and Compare.same_data(s.get("cell"),a.get("cell")) and s.get("external",false) and not s.get("tour",false) and not s.get("jumping",false) and not s.get("sword_flying",false) and s.get("steps_left",1)==0 and not s.get("engaged",true) and (str(s.get("known_travel_domain","")) in ["",str(a.get("domain",""))])
