extends "res://game/martial_ranks.gd"
## Explicit admission for the two cap curses and the Penglai immortal root.
## Original data is read at run time, never redistributed. No fabricated animation.
const GP=preload("res://game/god_power.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const SPRING="200115"
const CURSES=["300000","300001"]
const ALL=[SPRING,"300000","300001"]
const TITLES=["春风回阳术","血煞咒","化魔咒"]
const PC=[[10,11,12,13,14,15,16,18,20,21,22,23],[6,8,10,12,14,16,18,18,20,22,24,25]]
const GUIDE_SPRING=[10,11,12,13,14,15,16,18,20,22,24,25]
const CAP=[2,2,2,3,3,4,4,5,5,5,5,5]
const MP=[[72,140,140,140,140,140,140,140,140,140,140,140],[140,69,81,92,101,110,120,130,139,150,165,180],[65,70,82,93,102,111,121,131,140,150,160,170]]
const LV=[[130,130,130,130,130,130,130,130,130,130,130,130],[94,104,114,124,134,144,154,164,174,176,178,180],[95,105,115,125,135,145,155,165,175,177,179,180]]
const RAW_EM=[29,58,116,203,319,465,639,871,871,871,871,0]
const RAW_XP=[[483,967,1935,3386,5322,7741,10645,14515,14515,14515,14515,0],[387,774,1548,2709,4258,6193,8516,11612,11612,11612,11612,0]]
const BASE="res://rules/original_vital_ranks.json"
const OVER="user://original_vital_ranks.local.json"
const Util=preload("res://game/school_training.gd")
var frozen={}
var gp_cfg={}
var stamps=[]
var gap={}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not c is Dictionary or c.size()!=5 or c.get("schema")!="kx.original-vital-ranks/1":return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","spring_first_mp","spring_percent_mode","upgrade"]:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.get("enabled") or c.get("spring_first_mp") not in ["actual_5670","historical_guide"] or c.get("spring_percent_mode") not in ["actual_5670","historical_guide"] or not c.get("upgrade") is Array or c.upgrade.size()!=2 or not c.upgrade.all(func(n):return Util.uint(n,50000)):return {}
	return c
func checked_file(m,path:String,mode:String,ids:Array)->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>8*1024*1024:return {}
	var c=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t")
	var required=["idType","uLevel","dwCostMp","dwCostGp","dwCostHp","uTarget","uArea","strUsrOrPet","nUsingType","uBatTypeLimit","bHasHit","uHitCount"] if mode=="magic" else ["dwSkillID","dwTurnAmount","strStatusName","strStatusEffect","strNameEffect","strEventEffect","eIsGoodStatus","dwCard"]
	for k in required:
		if c.count(k)!=1:return {}
	var out={}
	while f.get_position()<f.get_length():
		var line=f.get_line()
		if line.length()>32768:return {}
		var first=line.get_slice("\t",0);var ident=first if mode=="magic" else first.left(6)
		if ident not in ids:continue
		var a=line.split("\t")
		if a.size()!=c.size():return {}
		var key=ident+("%02d"%int(a[c.find("uLevel")])) if mode=="magic" else first
		if mode=="magic" and (not a[c.find("uLevel")].is_valid_int() or int(a[c.find("uLevel")])<1 or int(a[c.find("uLevel")])>12):return {}
		if out.has(key):return {}
		var data={}
		for k in required:data[k]=a[c.find(k)]
		if mode=="magic":data.route=provenance(c,a)
		out[key]=data
	return out
func unchanged(m)->bool:
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	return not frozen.is_empty() and frozen==config() and GP.settings()==gp_cfg and not stamps.is_empty() and path==stamps[0] and m.stamp(path)==stamps[1]
func parse_all(m)->Array:
	frozen=config();gp_cfg=GP.settings();stamps=[];levels={};limit={};gap={};price={}
	if frozen.is_empty():return []
	var ids=[SPRING] if m.sid==2 else CURSES if m.sid==3 else []
	if ids.is_empty():return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var mag=checked_file(m,m.files[2],"magic",ids);var states=checked_file(m,path,"status",ids)
	if mag.is_empty() or states.is_empty():return []
	var keys=[]
	for id in ids:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var desc=m.sections(m.text(m.files[0]),ids)
	var first=[]
	for id in ids:
		var index=ALL.find(id);var spring=index==0;var a=desc.get(id,{})
		if a.get("Name")!=TITLES[index] or (spring and (gp_cfg.is_empty() or not gp_cfg.enabled)) or (not spring and not m.rows.has(id)):continue
		levels[id]={};price[id]=frozen.upgrade.duplicate();limit[id]=0;gap[id]="本阶有原资料缺口；不沿用低阶。"
		for i in 12:
			var tier=i+1;var key=id+"%02d"%tier;var r=mag.get(key,{});var st=states.get(key,{});var t=tree.get(key,{})
			var mp=MP[index][i];var gp=500 if spring or (index==1 and i==0) else 0
			var pct=PC[0 if spring else 1][i];var n=(3 if i<6 else 5) if spring else CAP[i];var turns=3 if spring else CAP[i]
			var ex=str(a.get("Explain"+str(tier),""))
			var txt_mp=140 if spring else (64 if index==1 and i==0 else mp)
			if not ex.begins_with("消耗%d点法力"%txt_mp) or not ex.contains("增加%d%%"%pct if spring else "降低%d%%"%pct) or not ex.contains("持续%d回合"%turns) or not ex.contains("%d名队友"%n if spring else "%d个目标"%n):break
			if spring and (not ex.contains("500点神力") or not ex.contains("生命和法力上限")):break
			if not spring and not ex.contains("生命总值" if index==1 else "法力总值"):break
			var prereq="" if spring else ("300067" if index==1 else "300000")
			var req=[]
			if prereq!="":req.append(prereq+"01")
			if i>0:req.append(id+"%02d"%i)
			var wants={"Level":str(LV[index][i]),"ClanType":str(m.sid),"Page":"1" if spring else "2","Pos":"12" if spring else ("13" if index==1 else "23"),"NeedGod":"1" if spring else "0","ClanProffer":"180" if spring and i==0 else "0","Money":"500" if i==0 else "0","EMoney":str(RAW_EM[i]),"NeedExp":str(RAW_XP[0 if spring else 1][i])}
			for j in 6:wants["Precondition"+str(j)]=req[j] if j<req.size() else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:wants[k]="0"
			if not wants.keys().all(func(k):return t.get(k)==wants[k]):break
			var fields={"dwCostMp":str(mp),"dwCostGp":str(gp),"dwCostHp":"0","uTarget":"5" if spring else "4","uArea":("10501" if i<6 else "10901") if spring else "0","strUsrOrPet":"U","nUsingType":"2","uBatTypeLimit":"1","bHasHit":"1","uHitCount":"1"}
			if not fields.keys().all(func(k):return r.get(k)==fields[k]) or r.get("route",{}).is_empty():break
			var sf={"strStatusName":TITLES[index],"dwTurnAmount":str(turns),"strEventEffect":"NULL","eIsGoodStatus":"1" if spring else "0","strStatusEffect":"NULL" if spring else ("magic500_2" if index==1 else "magic501_2"),"strNameEffect":"NULL" if spring else ("bufftip_500" if index==1 else "bufftip_501"),"dwCard":"0" if spring else ("10026" if index==1 else "10028")}
			if not sf.keys().all(func(k):return st.get(k)==sf[k]):break
			if spring and (not r.route.groups.is_empty() or r.route.sounds!={"attack":"sound/tskill-magic.wav"} or r.route.actions.get("uIntoneAction")!="902" or r.route.actions.get("uAtkAction")!="612"):break
			var historic=not spring and i==0 and index==1 and m.rows[id].get("mp_mode")=="guide_ordinary"
			var cost=txt_mp if (spring and frozen.spring_first_mp=="historical_guide") or historic else mp
			var source_percent=pct
			if spring and frozen.spring_percent_mode=="historical_guide":pct=GUIDE_SPRING[i]
			var row={"id":id,"name":TITLES[index],"level":LV[index][i],"rank":tier,"cost":cost,"source_mp":mp,"guide_mp":txt_mp,"gp_cost":0 if historic else gp,"source_gp":gp,"page":int(t.Page),"pos":int(t.Pos),"prerequisite":prereq,"targets":n,"turns":turns,"percent":pct if spring else -pct,"target_kind":"allies" if spring else "enemy","hits":1,"refresh":true if spring else m.rows[id].refresh,"source_costs":[int(t.Money),int(t.EMoney),int(t.NeedExp)],"source_contribution":int(t.ClanProffer),"source_needgod":int(t.NeedGod),"required_god_rank":11 if gp>0 else 0,"learned_immortal":gp>0 and not historic,"source_audio":r.route.sounds,"source_fx":r.route.groups,"route_proof":r.route,"source_percent":source_percent if spring else -source_percent,"guide_percent":GUIDE_SPRING[i] if spring else -source_percent,"scope":"both" if spring else ("max_hp" if index==1 else "max_mp"),"status_group":sf.strStatusEffect,"tick_group":"NULL","description":"%d法力／%d神力；最多%d个目标，%s上限%s%d%%，按各目标行动计%d回合。不直接回复或造成伤害。"%[cost,0 if historic else gp,n,("生命及法力" if spring else "生命" if index==1 else "法力"),"增加" if spring else "降低",pct,turns],"branch_fee":int(gp_cfg.get("first_fee",65)) if spring else m.rows[id].branch_fee}
			if not spring:
				row.local_gp=row.gp_cost;row.mp_mode=m.rows[id].get("mp_mode","strict_table")
			if tier==1:first.append(row)
			levels[id][tier]=row;limit[id]=tier
		if limit[id]==12:gap[id]=""
	stamps=[path,m.stamp(path)]
	return first
