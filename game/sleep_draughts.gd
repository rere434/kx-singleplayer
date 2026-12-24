extends "res://game/battle_medicine.gd"
## Source 11101–11506. Five independent battle-only pet statuses, not the wall-clock
## pre-battle draught ledger. Payment survives exit/restart, the buff does not.
const Care=preload("res://game/pet_care.gd")
const ROLE=preload("res://game/role_creation.gd")
const SLEEP_CONFIG="res://rules/sleep_draughts.json"
const SLEEP_LOCAL="user://sleep_draughts.local.json"
const UNIT="sleep_draught"
const CONTROL_CONFIG="res://rules/control_resist_draughts.json"
const CONTROL_LOCAL="user://control_resist_draughts.local.json"
const POISON_CONFIG="res://rules/poison_draughts.json"
const POISON_LOCAL="user://poison_draughts.local.json"
const ICE_CONFIG="res://rules/ice_draughts.json"
const ICE_LOCAL="user://ice_draughts.local.json"
const ICE="ice"
const POISON="poison"
const STONE="stone"
const CONFUSION="confusion"
const SLEEP="sleep"
const GROUPS=[SLEEP,STONE,CONFUSION,POISON,ICE]
const ICE_FACTS={"1100071":["绵水丸",3],"1100072":["活心丸",6],"1100073":["正阳丹",9],"1100074":["烈阳丹",12],"1100075":["玉泉眼",15],"1100076":["太阳粉",20]}
const POISON_FACTS={"1100065":["金液丹",3],"1100066":["百消丹",6],"1100067":["新雪丹",9],"1100068":["祥云丹",12],"1100069":["如意丹",15],"1100070":["梅花点舌丹",20]}
const STONE_FACTS={
	"1100055":["南阳之丹",3],"1100056":["七返火丹",5],"1100057":["轮回金丹",7],"1100058":["玉华神丹",8],"1100059":["天命真丹",9]
}
const CONFUSION_FACTS={
	"1100050":["清风丹",3],"1100051":["玲珑丹",5],"1100052":["无忌丹",7],"1100053":["金睛丹",8],"1100054":["八宝回魂丹",9]
}

const SLEEP_FACTS={
	"1100060":["召魂丹",3],
	"1100061":["返神丹",5],
	"1100062":["归元丹",5],
	"1100063":["聚灵丹",8],
	"1100064":["龙魂如意丹",9]
}
static func ids()->Array:return SLEEP_FACTS.keys()+STONE_FACTS.keys()+CONFUSION_FACTS.keys()+POISON_FACTS.keys()+ICE_FACTS.keys()
static func family(id:String)->String:
	if SLEEP_FACTS.has(id):return SLEEP
	if STONE_FACTS.has(id):return STONE
	if CONFUSION_FACTS.has(id):return CONFUSION
	if POISON_FACTS.has(id):return POISON
	if ICE_FACTS.has(id):return ICE
	return ""
static func fact(id:String)->Array:
	return SLEEP_FACTS.get(id,STONE_FACTS.get(id,CONFUSION_FACTS.get(id,POISON_FACTS.get(id,ICE_FACTS.get(id,[])))))
static func title(group:String)->String:return {SLEEP:"抗眠",STONE:"抗石化",CONFUSION:"抗混乱",POISON:"抗毒",ICE:"抗冰冻"}.get(group,"抗性")
static func unit_key(group:String)->String:return UNIT if group==SLEEP else group+"_draught"
static func control_rules()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(CONTROL_CONFIG))
	if not d is Dictionary or d.get("schema")!="kx.control-resist-draughts/1":return {}
	var allowed=[]
	for g in [STONE,CONFUSION]:
		for key in ["enabled","full_rounds","resist_pct_per_point"]:allowed.append(g+"_"+key)
	if d.size()!=allowed.size()+1:return {}
	if FileAccess.file_exists(CONTROL_LOCAL):
		var f=FileAccess.open(CONTROL_LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for key in q:
			if key not in allowed:return {}
			d[key]=q[key]
	for g in [STONE,CONFUSION]:
		if not d.get(g+"_enabled") is bool or not ROLE._exact_int(d.get(g+"_full_rounds"),1,10) or not ROLE._exact_int(d.get(g+"_resist_pct_per_point"),1,10):return {}
	return d
static func for_group(group:String,sleep_path:String=SLEEP_LOCAL)->Dictionary:
	if group==SLEEP:return rules(sleep_path)
	if group==POISON:return _single_rules(POISON_CONFIG,POISON_LOCAL,"kx.poison-draughts/1")
	if group==ICE:return _single_rules(ICE_CONFIG,ICE_LOCAL,"kx.ice-draughts/1")
	if group not in [STONE,CONFUSION]:return {}
	var cfg=control_rules()
	if cfg.is_empty():return {}
	return {"enabled":cfg[group+"_enabled"],"full_rounds":int(cfg[group+"_full_rounds"]),"resist_pct_per_point":int(cfg[group+"_resist_pct_per_point"])}
static func enabled(group:String,sleep_path:String=SLEEP_LOCAL)->bool:
	var r=for_group(group,sleep_path);return not r.is_empty() and r.enabled
static func rules(override_path:String=SLEEP_LOCAL)->Dictionary:
	return _single_rules(SLEEP_CONFIG,override_path,"kx.sleep-draughts/1")
static func _single_rules(path_:String,override_path:String,schema:String)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(path_))
	if not d is Dictionary or d.get("schema")!=schema:return {}
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","full_rounds","resist_pct_per_point"]:return {}
			d[k]=patch[k]
	if not d.get("enabled") is bool or not ROLE._exact_int(d.get("full_rounds"),1,10) or not ROLE._exact_int(d.get("resist_pct_per_point"),1,10):return {}
	return d
static func tail(id:String)->String:return "战斗内使用可增加%d点对%s的抗性，持续10回合。"%[int(fact(id)[1]),{SLEEP:"睡眠",STONE:"石化",CONFUSION:"混乱",POISON:"毒素",ICE:"冰"}[family(id)]]
# This medicines group is useless without the actual source-backed ground
# trap mechanic. Keep recipes/consumption closed in any earlier build without it.
static func ice_source_ok(base:String)->bool:
	if not ResourceLoader.exists("res://game/school_traps.gd"):return false
	var db=Codec.new();db.root_path=base;var v=db._safe_file(["version.dat"])
	return v!="" and FileAccess.get_size(v)<=256 and FileAccess.get_file_as_string(v).strip_edges()=="5670"
func load_source(base:String,override_path:String=SLEEP_LOCAL)->bool:
	items={};unavailable={};source_sha="";asset_root=base;path="";why="";config=rules(override_path)
	var all_ids=ids()
	var flags={}
	for g in GROUPS:flags[g]=enabled(g,override_path) and (g!=ICE or ice_source_ok(base))
	if not flags.values().any(func(x):return x):return _fault("幻兽抗性丹各组关闭或配置不合法。")
	var db=Codec.new();db.root_path=base;path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>64*1024*1024:return _fault("缺原物品明文。")
	length=f.get_length();stamp=FileAccess.get_modified_time(path)
	var raw=f.get_buffer(length)
	if raw.size()!=length or raw.has(0):return _fault("原物品不完整或不是明文。")
	var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(raw);source_sha=hash.finish().hex_encode()
	var lines=raw.get_string_from_utf8().trim_prefix("\uFEFF").split("\n")
	var h=lines[0].trim_suffix("\r").split("\t");var cols={}
	var zero=["ucUseRule","uIDAction","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","unAttrValueAdd_0","unAttrValueAdd_1"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit"]+zero:
		if h.count(k)!=1:return _fault("抗性丹原物品表头不匹配。")
		cols[k]=h.find(k)
	var seen={};var bad={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r")
		if cols.uID==0 and not line.get_slice("\t",0) in all_ids:continue
		if line.length()>32000:return _fault("表行超过限制。")
		var row=line.split("\t")
		if row.size()<=cols.uID or not row[cols.uID] in all_ids:continue
		var id=row[cols.uID];var spec=fact(id)
		var good=row.size()==h.size() and not seen.has(id) and row[cols.szName]==spec[0] and row[cols.strTypeDesc]=="丹药" and row[cols.uAmountLimit]=="1" and row[cols.strDesc].ends_with(tail(id))
		for k in zero:good=good and row[cols[k]]=="0"
		if not good:bad[id]=true;continue
		seen[id]={"name":spec[0],"stat":family(id)+"_resist","group":family(id),"amount":spec[1],"description":row[cols.strDesc]}
	for id in all_ids:
		if not flags[family(id)]:unavailable[id]="该独立抗性丹组关闭";continue
		if seen.has(id) and not bad.has(id):items[id]=seen[id]
		else:unavailable[id]="原抗性点数/回合说明未核"
	return not items.is_empty() or _fault("未核任何原幻兽抗性丹。")
func available(root:String,ordinary:bool)->bool:
	if not super.available(root,ordinary):return false
	for g in GROUPS:
		if enabled(g) and items.values().any(func(item):return item.group==g):return true
	return false
func available_item(id:String,root:String,ordinary:bool)->bool:
	return items.has(id) and enabled(family(id)) and (family(id)!=ICE or ice_source_ok(root)) and super.available(root,ordinary)
func _valid(p:Dictionary)->bool:
	if not super._valid(p):return false
	for id in ids():
		if not n(p.inventory.get(id,0),0,999999):return false
	return true
func eligible(_p:Dictionary)->bool:return false
func owned_target(p:Dictionary,sim,target:String)->Dictionary:
	if ROLE.get_role(p).is_empty() or sim==null or not sim.units.has(target) or target not in ["pet1","pet2"]:return {}
	var u=sim.units[target];var roster=str(u.get("source_pet_id",""))
	if roster=="" or u.get("side")!="ally" or int(u.get("hp",0))<=0:return {}
	var who=Care.new().subject(p,roster)
	if who.is_empty() or who.uid=="" or who.pet.type_id!=str(u.get("source_type","")):return {}
	var births=sim.book.vital_effects.births
	if births==null or not births.inspect(who.pet).ok:return {}
	return {"slot":target,"roster":roster,"uid":who.uid,"name":who.name}
func target_slots(p:Dictionary,sim)->Array:
	var valid=[]
	for seat in ["pet1","pet2"]:
		var t=owned_target(p,sim,seat)
		if not t.is_empty():valid.append(t)
	return valid
static func record(u:Dictionary,round_:int,group:String=SLEEP)->Dictionary:
	if group not in GROUPS:return {}
	var m=u.get(unit_key(group),{})
	if u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or int(u.get("hp",0))<=0 or not m is Dictionary or m.size()!=7:return {}
	var id=m.get("item")
	if not id is String or family(id)!=group or m.get("roster")!=u.get("source_pet_id") or not m.get("uid") is String or m.uid.is_empty() or m.uid.length()>160:return {}
	if not ROLE._exact_int(m.get("points"),1,100) or int(m.points)!=int(fact(id)[1]) or not ROLE._exact_int(m.get("pct"),1,100) or not ROLE._exact_int(m.get("started"),1,10000) or not ROLE._exact_int(m.get("expires"),2,10011):return {}
	if str(u.get("assist_uid",""))!="" and m.uid!=u.assist_uid:return {}
	if group==ICE and u.get("ice_draught_owner_uid")!=m.uid:return {}
	var pts=int(m.points);var pct=int(m.pct)
	var valid_pct=(pct==100 and pts*10>=100) or (pct%pts==0 and pct<=pts*10)
	if not valid_pct or int(m.expires)<=round_ or int(m.started)>round_ or int(m.expires)-int(m.started) not in range(2,12):return {}
	return m
static func bonus_pct(u:Dictionary,round_:int,group:String=SLEEP)->int:return int(record(u,round_,group).get("pct",0))
static func expire(u:Dictionary,round_:int)->void:
	for group in GROUPS:
		var key=unit_key(group)
		if u.has(key) and record(u,round_,group).is_empty():
			u.erase(key)
			if group==ICE:u.erase("ice_draught_owner_uid")
# ONLY call after the existing spell has succeeded at its native sleep chance.
# Keep the original core-only draw and RNG order. One combined draw if nonzero.
# Never alter damage, existing sleep/escape, other controls, or the spell chance.
static func resists_sleep(sim,e:Array,attacker:Dictionary,target:Dictionary,spell:String,core_pct:int=0)->bool:
	var extra=bonus_pct(target,sim.round_no);var total=clampi(core_pct+extra,0,100)
	if total<=0 or sim.rng.randf()>=total*.01:return false
	sim._ev(e,"resist",attacker.id,target.id,spell,0)
	e[-1].reason="内丹抗昏睡" if extra==0 else ("内丹与抗眠丹" if core_pct>0 else "抗眠丹抵抗")
	if extra>0:
		e[-1].sleep_draught_pct=extra;e[-1].sleep_resist_pct=total
	return true
# SchoolControl keeps the native initial hit check. This is its single
# resistance draw, exactly the old core-only contract (including 100%).
static func resists_school(sim,e:Array,attacker:Dictionary,target:Dictionary,spell:String,group:String,core_pct:int)->bool:
	if group not in [STONE,CONFUSION]:return false
	var extra=bonus_pct(target,sim.round_no,group);var total=clampi(core_pct+extra,0,100)
	if total<=0:return false
	var roll=sim.rng.randf()
	if total<100 and roll>=total*.01:return false
	sim._ev(e,"resist",attacker.id,target.id,spell,0)
	e[-1].reason="内丹抵抗" if extra==0 else ("内丹与"+title(group)+"丹" if core_pct>0 else title(group)+"丹抵抗")
	if core_pct>0:e[-1].core_resist_pct=core_pct
	if extra>0:
		e[-1][group+"_draught_pct"]=extra;e[-1][group+"_resist_pct"]=total
	return true
# Only source-backed actual poison admission may call this, after successful
# initial HP loss for the two school poisons, or successful original
# application chance for 6101362, before a true poison state.
# Group injury (300072), ongoing ticks and ordinary direct hits never use it.
static func resists_poison(sim,e:Array,attacker:Dictionary,target:Dictionary,spell:String,other_pct:int=0)->bool:
	if spell not in ["300042","300043","6101362"]:return false
	var extra=bonus_pct(target,sim.round_no,POISON);var total=clampi(extra+clampi(other_pct,0,100),0,100)
	if total<=0:return false
	var roll=sim.rng.randf()
	if total<100 and roll>=total*.01:return false
	sim._ev(e,"resist",attacker.id,target.id,spell,0)
	e[-1].reason="抗毒丹抵抗新毒状态" if other_pct<=0 else "联合抵抗新毒状态"
	if extra>0:e[-1].poison_draught_pct=extra
	e[-1].poison_resist_pct=total
	return true
# M48 verified ice trap already tested its original step/contact and hit
# chance. This hook is the ONLY post-hit resistance draw, replacing the
# original school-only check. No ice-core rule is inferred; never touch a
# real pre-existing freeze, fire damage, other controls or the original hit.
static func resists_ice(sim,e:Array,attacker:Dictionary,target:Dictionary,spell:String,school_pct:int=0)->bool:
	if spell!="501224" or attacker.get("side")==target.get("side") or int(target.get("hp",0))<=0:return false
	var med=bonus_pct(target,sim.round_no,ICE);var school=clampi(school_pct,0,100);var total=clampi(med+school,0,100)
	if total<=0:return false
	var roll=sim.rng.randf()
	if total<100 and roll>=total*.01:return false
	sim._ev(e,"resist",attacker.id,target.id,spell,0)
	e[-1].reason="金刚护体与其他抗性" if school>0 and total>school else ("金刚护体抵抗" if school>0 else "抗冰冻丹抵抗")
	if med>0:
		e[-1].ice_draught_pct=med;e[-1].ice_resist_pct=total
	if school>0:
		e[-1].school_resist_pct=school;e[-1].school_resist_skill="400033";e[-1].combined_resist_pct=total
	return true
func preview(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool)->Dictionary:
	if not available_item(id,root,ordinary) or not _valid(p):return err("幻兽抗性丹原表、配置或实际背包未核。")
	if sim==null or token=="" or token!=turn_key(sim) or token==_ledger(p).last_turn:return err("需当前人物的手动回合，不能重复结算。")
	var a=sim.units[sim.actor]
	if a.get("side")!="ally" or int(a.get("hp",0))<=0 or int(a.get("sleep",0))>0 or int(a.get("bind",0))>0 or int(a.get("shura_sleep",0))>0:return err("当前行动者已阵亡或受控。")
	var controls=a.get("school_control_status",{})
	if not controls is Dictionary or controls.values().any(func(q):return not q is Dictionary or int(q.get("turns",0))>0):return err("当前行动者受石化或混乱，不能使用道具。")
	var who=owned_target(p,sim,target)
	if who.is_empty():return err("只可给本人已核身份、在场、存活的幻兽服用。")
	if int(p.inventory.get(id,0))<1:return err("实际背包没有该抗性丹。")
	var group=family(id);var live=for_group(group)
	if live.is_empty() or not live.enabled:return err("该抗性丹组配置未核。")
	var points=int(items[id].amount);var pct=mini(100,points*int(live.resist_pct_per_point));var end=sim.round_no+int(live.full_rounds)+1
	var prior=record(sim.units[target],sim.round_no,group)
	if not prior.is_empty() and (int(prior.pct)>pct or (int(prior.pct)==pct and int(prior.expires)>=end)):return err("已有更强或不更短的同组"+title(group)+"状态，不浪费丹药。")
	return {"ok":true,"name":items[id].name,"stat":group+"_resist","group":group,"label":title(group),"amount":points,"pct":pct,"expires":end,"rounds":int(live.full_rounds),"who":who,"actor":sim.actor,"target":target}
func use(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool,write:Callable)->Dictionary:
	var q=preview(p,sim,id,target,token,root,ordinary)
	if not q.ok:return q
	if FileAccess.get_sha256(path)!=source_sha:return err("原物品表内容改变，未用药。")
	var next=p.duplicate(true);var left=int(next.inventory[id])-1
	if left>0:next.inventory[id]=left
	else:next.inventory.erase(id)
	var stamp_=_ledger(p);stamp_.last_turn=token;next[KEY]=stamp_
	if not _save(p,next,write):return err("保存失败，未用药或消耗行动。")
	var u=sim.units[target]
	if q.group==ICE:u.ice_draught_owner_uid=q.who.uid
	u[unit_key(q.group)]={"item":id,"points":q.amount,"pct":q.pct,"started":sim.round_no,"expires":q.expires,"roster":q.who.roster,"uid":q.who.uid}
	var events=[]
	sim._ev(events,"sleep_resist_buff" if q.group==SLEEP else "control_resist_buff",q.actor,target,"medicine:"+id,q.amount)
	events[-1].group=q.group
	sim._age(sim.units[q.actor]);sim._check_end()
	if sim.result=="":sim._advance(events)
	if sim.result!="":sim._ev(events,"end","","","",0)
	sim.last_message="%s 用%s，%s %s +%d点（本机抵抗+%d%%，本场至第%d轮开始前）"%[sim.units[q.actor].name,q.name,u.name,q.label,q.amount,q.pct,q.expires]
	return {"ok":true,"message":sim.last_message,"events":events,"result":sim.result,"actual":q.amount}
