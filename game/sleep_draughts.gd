extends "res://game/battle_medicine.gd"
## Source 11301–11305. This is one battle-only pet status, not the wall-clock
## pre-battle draught ledger. Payment survives exit/restart, the buff does not.
const Care=preload("res://game/pet_care.gd")
const ROLE=preload("res://game/role_creation.gd")
const SLEEP_CONFIG="res://rules/sleep_draughts.json"
const SLEEP_LOCAL="user://sleep_draughts.local.json"
const UNIT="sleep_draught"
const SLEEP_FACTS={
	"1100060":["召魂丹",3],
	"1100061":["返神丹",5],
	"1100062":["归元丹",5],
	"1100063":["聚灵丹",8],
	"1100064":["龙魂如意丹",9]
}
static func rules(override_path:String=SLEEP_LOCAL)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(SLEEP_CONFIG))
	if not d is Dictionary or d.get("schema")!="kx.sleep-draughts/1":return {}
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
static func tail(id:String)->String:return "战斗内使用可增加%d点对睡眠的抗性，持续10回合。"%int(SLEEP_FACTS[id][1])
func load_source(base:String,override_path:String=SLEEP_LOCAL)->bool:
	items={};unavailable={};source_sha="";asset_root=base;path="";why="";config=rules(override_path)
	if config.is_empty() or not config.enabled:return _fault("抗眠丹已关闭或配置不合法。")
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
		if h.count(k)!=1:return _fault("抗眠原物品表头不匹配。")
		cols[k]=h.find(k)
	var seen={};var bad={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r")
		if cols.uID==0 and not SLEEP_FACTS.has(line.get_slice("\t",0)):continue
		if line.length()>32000:return _fault("表行超过限制。")
		var row=line.split("\t")
		if row.size()<=cols.uID or not SLEEP_FACTS.has(row[cols.uID]):continue
		var id=row[cols.uID];var fact=SLEEP_FACTS[id]
		var good=row.size()==h.size() and not seen.has(id) and row[cols.szName]==fact[0] and row[cols.strTypeDesc]=="丹药" and row[cols.uAmountLimit]=="1" and row[cols.strDesc].ends_with(tail(id))
		for k in zero:good=good and row[cols[k]]=="0"
		if not good:bad[id]=true;continue
		seen[id]={"name":fact[0],"stat":"sleep_resist","amount":fact[1],"description":row[cols.strDesc]}
	for id in SLEEP_FACTS:
		if seen.has(id) and not bad.has(id):items[id]=seen[id]
		else:unavailable[id]="原抗眠点数/回合说明未核"
	return not items.is_empty() or _fault("未核任何原抗眠丹。")
func available(root:String,ordinary:bool)->bool:
	var live=rules()
	return not live.is_empty() and live.enabled and super.available(root,ordinary)
func _valid(p:Dictionary)->bool:
	if not super._valid(p):return false
	for id in SLEEP_FACTS:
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
static func record(u:Dictionary,round_:int)->Dictionary:
	var m=u.get(UNIT,{})
	if u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or int(u.get("hp",0))<=0 or not m is Dictionary or m.size()!=7:return {}
	var id=m.get("item")
	if not SLEEP_FACTS.has(id) or m.get("roster")!=u.get("source_pet_id") or not m.get("uid") is String or m.uid.is_empty() or m.uid.length()>160:return {}
	if not ROLE._exact_int(m.get("points"),1,100) or int(m.points)!=int(SLEEP_FACTS[id][1]) or not ROLE._exact_int(m.get("pct"),1,100) or not ROLE._exact_int(m.get("started"),1,10000) or not ROLE._exact_int(m.get("expires"),2,10011):return {}
	if int(m.pct)%int(m.points)!=0 or int(m.pct)>int(m.points)*10 or int(m.expires)<=round_ or int(m.started)>round_ or int(m.expires)-int(m.started) not in range(2,12):return {}
	return m
static func bonus_pct(u:Dictionary,round_:int)->int:return int(record(u,round_).get("pct",0))
static func expire(u:Dictionary,round_:int)->void:
	if u.has(UNIT) and record(u,round_).is_empty():u.erase(UNIT)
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
func preview(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool)->Dictionary:
	if not available(root,ordinary) or not items.has(id) or not _valid(p):return err("抗眠丹原表、配置或实际背包未核。")
	if sim==null or token=="" or token!=turn_key(sim) or token==_ledger(p).last_turn:return err("需当前人物的手动回合，不能重复结算。")
	var a=sim.units[sim.actor]
	if a.get("side")!="ally" or int(a.get("hp",0))<=0 or int(a.get("sleep",0))>0 or int(a.get("bind",0))>0:return err("当前行动者已阵亡或受控。")
	var who=owned_target(p,sim,target)
	if who.is_empty():return err("只可给本人已核身份、在场、存活的幻兽服用。")
	if int(p.inventory.get(id,0))<1:return err("实际背包没有该抗眠丹。")
	var live=rules()
	if live.is_empty() or not live.enabled:return err("抗眠丹配置未核。")
	var points=int(items[id].amount);var pct=mini(100,points*int(live.resist_pct_per_point));var end=sim.round_no+int(live.full_rounds)+1
	var prior=record(sim.units[target],sim.round_no)
	if not prior.is_empty() and (int(prior.pct)>pct or (int(prior.pct)==pct and int(prior.expires)>=end)):return err("已有更强或不更短的抗眠状态，不浪费丹药。")
	return {"ok":true,"name":items[id].name,"stat":"sleep_resist","amount":points,"pct":pct,"expires":end,"rounds":int(live.full_rounds),"who":who,"actor":sim.actor,"target":target}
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
	u[UNIT]={"item":id,"points":q.amount,"pct":q.pct,"started":sim.round_no,"expires":q.expires,"roster":q.who.roster,"uid":q.who.uid}
	var events=[]
	sim._ev(events,"sleep_resist_buff",q.actor,target,"medicine:"+id,q.amount)
	sim._age(sim.units[q.actor]);sim._check_end()
	if sim.result=="":sim._advance(events)
	if sim.result!="":sim._ev(events,"end","","","",0)
	sim.last_message="%s 用%s，%s 抗眠 +%d点（本机抵抗+%d%%，本场至第%d轮开始前）"%[sim.units[q.actor].name,q.name,u.name,q.amount,q.pct,q.expires]
	return {"ok":true,"message":sim.last_message,"events":events,"result":sim.result,"actual":q.amount}
