extends RefCounted
## Original 100027 ordinary-grade source; independent special 81/92
## cannot donate their shhill/skill297/skill176 graphics to true immortal.
const ID="100027"
const NAME="破仙斩"
const NAMES={ID:NAME}
const MP=121
const GP=500
const REQUIRED_GOD_RANK=21
const PCT=[30,35,40,45,50,55,60,65,70,70,70,70]
const CAP=[40000,40000,40000,40000,40000,40000,40000,45000,50000,55000,60000,70000]
const Local=preload("res://runtime/local_path.gd")
static func original(g:int,r:Dictionary)->bool:
	if g<1 or g>12 or not r.get("actions") is Dictionary:return false
	var a=r.actions
	return [a.get("bHasIntone"),a.get("uIntoneAction"),a.get("uIntoneDelay"),a.get("bHasAtk"),a.get("uAtkAction"),a.get("uAtkDelay"),a.get("bHasFly"),a.get("uFlyIndex"),a.get("bHasHit"),a.get("uHitAction"),a.get("uHitCount"),a.get("uHitInterval"),a.get("bHasBack"),a.get("uBackAction"),a.get("uTimeDelayBeforeStart"),a.get("uNextDelay")]==["1","902","0","1","0","0","0","0","1","320","1","0","0","0","0","1000"] and r.get("groups")==[] and r.get("sounds")=={}
static func actual_absent_status(source_root:String)->bool:
	var path=Local.file(source_root,"ini/sdb_tsv/SkillStatus.tsv")
	if path.is_empty():return false
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>8388608:return false
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	if cols.count("dwSkillID")!=1:return false
	var index=cols.find("dwSkillID")
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return false
		if line.get_slice("\t",index).begins_with(ID):return false
	return true

const Native=preload("res://fx/native_pet_presentation.gd")
const Thunder=preload("res://fx/immortal_thunder_presentation.gd")
const MODES=["literal_current_hp","direct_pipeline"]
static func requested(hp:int,g:int,rounding:String)->int:
	if hp<1 or g<1 or g>12 or rounding not in ["truncate","nearest"]:return -1
	var raw=float(hp)*float(PCT[g-1])*.01
	return clampi(roundi(raw) if rounding=="nearest" else floori(raw),0,mini(hp,CAP[g-1]))
static func enemy(snap:Dictionary,looks:Dictionary,key:String,body:String)->Dictionary:
	for v in snap.get("units",[]):
		if v.get("id")==key and v.get("side")=="enemy" and int(v.get("hp",0))>0 and not body.is_empty() and v.get("source_appearance")==body and looks.get(key)==body:return v
	return {}
static func cast_valid(snap:Dictionary,looks:Dictionary,c:Dictionary)->bool:
	var u=Thunder.owner(snap,looks);var g=Native.rank(c);var who=str(c.get("target",""));var v=enemy(snap,looks,who,str(c.get("target_body","")))
	if u.is_empty() or v.is_empty() or int(u.get("hp",0))<=0 or int(u.god_rank)<REQUIRED_GOD_RANK or not Thunder.integer(c.get("rank"),1,12) or c.get("kind")!="cast" or c.get("skill")!=ID or c.get("source_mode")!="source_agree" or c.get("learned_immortal")!=true or c.get("source_needgod")!=10 or c.get("required_god_rank")!=REQUIRED_GOD_RANK or c.get("source_visual_beats")!=1:return false
	if c.get("actor")!="hero1" or c.get("source_id")!="hero1" or c.get("source_body")!=u.source_appearance or c.get("source_appearance")!=u.source_appearance or c.get("source_pet_key")!=str(u.get("source_pet_id","")) or c.get("source_pet_uid")!=str(u.get("assist_uid","")) or c.get("target_id")!=who or c.get("target_seat")!=who or c.get("heaven_cut_targets")!=[who] or c.get("target_count")!=1:return false
	if c.get("phase")!="current_hp_cut" or c.get("damage_mode") not in MODES or c.get("rounding") not in ["truncate","nearest"] or not c.get("respect_native_evade") is bool or not c.get("source_route") is Dictionary or not original(g,c.source_route):return false
	if not Thunder.integer(c.get("current_hp_basis"),1,1000000000) or int(c.current_hp_basis)!=int(v.hp) or c.get("hp_before")!=c.current_hp_basis or c.get("hp_cut_pct")!=PCT[g-1] or c.get("hp_cut_cap")!=CAP[g-1] or c.get("requested_hp_cut")!=requested(int(v.hp),g,str(c.rounding)):return false
	if c.get("amount")!=MP or c.get("mp_cost")!=MP or not Thunder.integer(c.get("mp_before"),MP,1000000000) or not Thunder.integer(c.get("mp_after"),0,1000000000) or c.mp_before!=u.get("mp") or int(c.mp_before)-int(c.mp_after)!=MP:return false
	return c.get("gp_cost")==GP and Thunder.integer(c.get("gp_before"),GP,int(u.max_god_power)) and Thunder.integer(c.get("gp_after"),0,int(u.max_god_power)) and c.gp_before==u.god_power and int(c.gp_before)-int(c.gp_after)==GP
static func same_proof(c:Dictionary,e:Dictionary)->bool:
	return e.get("actor")==c.actor and ["rank","source_mode","source_needgod","required_god_rank","learned_immortal","source_visual_beats","source_id","source_body","source_appearance","source_pet_key","source_pet_uid","target_count","heaven_cut_targets","current_hp_basis","hp_cut_pct","hp_cut_cap","requested_hp_cut","rounding","damage_mode","respect_native_evade"].all(func(k):return c.has(k) and e.has(k) and e.get(k)==c.get(k))
static func primary_bound(c:Dictionary,e:Dictionary)->bool:
	if not same_proof(c,e) or e.get("phase")!="current_hp_cut" or not ["target","target_id","target_seat","target_body","hp_before"].all(func(k):return e.has(k) and e.get(k)==c.get(k)):return false
	var wanted=int(c.requested_hp_cut);var before=int(c.current_hp_basis);var kind=str(e.get("kind",""))
	if kind=="evade":return e.get("incoming_skill")==ID and e.get("skill")!=ID and typeof(e.get("chance")) in [TYPE_FLOAT,TYPE_INT] and is_finite(float(e.chance)) and float(e.chance)>0. and float(e.chance)<=100. and e.get("amount")==0 and e.get("hp_after")==before and wanted>0 and c.respect_native_evade==true
	if e.get("skill")!=ID:return false
	if kind=="cut_zero":return (wanted==0 or c.damage_mode=="direct_pipeline") and e.get("amount")==0 and e.get("hp_after")==before
	if kind=="defeat":return wanted>0 and e.get("amount")==0 and e.get("hp_after")==0
	if kind!="damage" or wanted<=0 or not Thunder.integer(e.get("amount"),0,mini(before,wanted)) or e.get("hp_after")!=before-int(e.amount):return false
	return c.damage_mode=="direct_pipeline" or int(e.amount)==wanted
static func plan(snap:Dictionary,looks:Dictionary,events:Array,i:int)->Dictionary:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return {}
	var c:Dictionary=events[i]
	if not cast_valid(snap,looks,c):return {}
	var primary=-1;var defeated=false;var diversion={};var diversion_defeats={};var lost_total=0;var labels={}
	for j in range(i+1,events.size()):
		var e=events[j]
		if not e is Dictionary:return {}
		if e.get("kind")=="cast":break
		if e.get("skill")!=ID and e.get("incoming_skill")!=ID:continue
		var who=str(e.get("target",""));var kind=str(e.get("kind",""))
		if e.get("phase")=="cut_diversion":
			var v=enemy(snap,looks,who,str(e.get("target_body","")))
			if c.damage_mode!="direct_pipeline" or e.get("cut_primary_target")!=c.target or who==c.target or v.is_empty() or e.get("skill")!=ID or e.get("target_id")!=who or e.get("target_seat")!=who or not same_proof(c,e):return {}
			if kind=="damage":
				if diversion.has(who) or not Thunder.integer(e.get("amount"),0,mini(int(v.hp),int(c.hp_cut_cap))):return {}
				diversion[who]=int(e.amount);lost_total+=int(e.amount)
				labels[j]="分担 −%d"%int(e.amount) if int(e.amount)>0 else "分担 0"
			elif kind=="defeat":
				if not diversion.has(who) or diversion[who]!=int(v.hp) or diversion_defeats.has(who) or e.get("amount")!=0:return {}
				diversion_defeats[who]=true
			else:return {}
			continue
		if not primary_bound(c,e):return {}
		if kind=="defeat":
			if defeated or primary<0 or events[primary].get("kind")!="damage" or events[primary].get("hp_after")!=0:return {}
			defeated=true;continue
		if primary>=0:return {}
		primary=j
		if kind=="damage":
			lost_total+=int(e.amount);labels[j]="−%d"%int(e.amount) if int(e.amount)>0 else "削减 0 · 本机防护"
		elif kind=="evade":labels[j]="闪避"
		elif kind=="cut_zero":labels[j]="削减 0 · 原值取整" if int(c.requested_hp_cut)==0 else "削减 0 · 本机防护"
	if primary<0 or lost_total>int(c.requested_hp_cut):return {}
	var event=events[primary];var contact=event.kind=="damage" and int(event.amount)>0
	if not diversion.is_empty() and event.kind!="damage":return {}
	if contact and (int(event.hp_after)==0)!=defeated:return {}
	return {"motions":[{"code":902,"at":0.}],"contact":contact,"primary_index":primary,"labels":labels,"cast_target":c.target,"actual_loss":int(event.amount) if event.kind=="damage" else 0,"actual_diversion":diversion}
static func gain_label(snap:Dictionary,looks:Dictionary,events:Array,i:int)->String:
	if i<0 or i>=events.size() or not events[i] is Dictionary:return ""
	var prior={}
	for j in i:
		var c=events[j]
		if not c is Dictionary or c.get("kind")=="god_power_gain":return ""
		if c.get("kind")=="cast" and c.get("skill")==ID:
			if not prior.is_empty() or not cast_valid(snap,looks,c):return ""
			prior=c
	if prior.is_empty():return ""
	var u=Thunder.owner(snap,looks);var e=events[i]
	if u.is_empty() or e.get("kind")!="god_power_gain" or e.get("skill")!="" or e.get("actor")!="hero1" or e.get("target")!="hero1" or e.get("source_body")!=u.source_appearance or e.get("god_rank")!=u.god_rank or e.get("max_god_power")!=u.max_god_power or e.get("gp_before")!=prior.gp_after:return ""
	if not Thunder.integer(e.get("amount"),1,int(u.max_god_power)) or not Thunder.integer(e.get("gp_after"),1,int(u.max_god_power)) or int(e.gp_after)-int(e.gp_before)!=int(e.amount):return ""
	return "神力 +%d"%int(e.amount)
