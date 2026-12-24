extends "res://game/original_vital_ranks.gd"
## These two are ordinary, not immortal. Reuse the checked TSV reader but
## do not read GP config, assume ascension, or silently render lower ranks.
const POSITIVE=["200000","200001"]
const NAMES=["易筋洗髓","六识神通"]
const COSTS=[[94,102,121,137,150,164,179,193,207,220,240,265],[96,104,122,139,152,166,180,195,209,225,245,270]]
const LEVELS=[[93,103,113,123,133,143,153,163,173,175,177,180],[94,104,114,124,134,144,154,164,174,176,178,180]]
const PBASE="res://rules/penglai_positive_caps.json"
const POVER="user://penglai_positive_caps.local.json"
static func positive_config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(PBASE))
	if not c is Dictionary or c.size()!=3 or c.get("schema")!="kx.penglai-positive-caps/1":return {}
	if FileAccess.file_exists(POVER):
		var f=FileAccess.open(POVER,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["enabled","upgrade"]:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.enabled or not c.get("upgrade") is Array or c.upgrade.size()!=2 or not c.upgrade.all(func(n):return Util.uint(n,50000)):return {}
	return c
func unchanged(m)->bool:
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	return not frozen.is_empty() and frozen==positive_config() and stamps.size()==2 and path==stamps[0] and m.stamp(path)==stamps[1] and m.limits.unchanged(m)
func parse_all(m)->Array:
	frozen=positive_config();stamps=[];levels={};limit={};price={};gap={}
	if frozen.is_empty() or m.sid!=2:return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var mag=checked_file(m,m.files[2],"magic",POSITIVE);var states=checked_file(m,path,"status",POSITIVE)
	if states.is_empty() or mag.is_empty():return []
	var keys=[]
	for id in POSITIVE:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var desc=m.sections(m.text(m.files[0]),POSITIVE)
	var first=[]
	for j in 2:
		var id=POSITIVE[j];var a=desc.get(id,{})
		if not m.rows.has(id) or a.get("Name")!=NAMES[j]:continue
		var orig=m.rows[id];var prior="200007" if j==0 else "200000"
		levels[id]={};limit[id]=0;price[id]=frozen.upgrade.duplicate();gap[id]="更高阶原资料不全。"
		for i in 12:
			var grade=i+1;var key=id+"%02d"%grade;var t=tree.get(key,{});var r=mag.get(key,{});var s=states.get(key,{})
			var n=CAP[i];var pct=PC[1][i];var mp=COSTS[j][i];var txt=str(a.get("Explain"+str(grade),""))
			if not txt.begins_with("消耗%d点法力"%mp) or not txt.contains("%d名队友总%s值增加%d%%"%[n,"生命" if j==0 else "法力",pct]) or not txt.contains("持续%d回合"%n):break
			var wt={"Level":str(LEVELS[j][i]),"ClanType":"2","Page":"1","Pos":"13" if j==0 else "23","NeedGod":"0","ClanProffer":"0","Money":"500" if i==0 else "0","EMoney":str(RAW_EM[i]),"NeedExp":str(RAW_XP[1][i])}
			for k in 6:wt["Precondition"+str(k)]=prior+"01" if k==0 else id+"%02d"%i if k==1 and i>0 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:wt[k]="0"
			if not wt.keys().all(func(k):return t.get(k)==wt[k]):break
			var wm={"dwCostMp":str(mp),"dwCostGp":"0","dwCostHp":"0","uTarget":"2","uArea":"0","strUsrOrPet":"U","nUsingType":"2","uBatTypeLimit":"1","bHasHit":"1","uHitCount":"1"}
			if not wm.keys().all(func(k):return r.get(k)==wm[k]) or r.get("route",{}).is_empty() or r.route.groups.is_empty():break
			var ws={"strStatusName":NAMES[j],"dwTurnAmount":str(n),"strEventEffect":"NULL","eIsGoodStatus":"1","strStatusEffect":"magic600_2" if j==0 else "magic601_2","strNameEffect":"bufftip_600" if j==0 else "bufftip_601","dwCard":"10027" if j==0 else "10029"}
			if not ws.keys().all(func(k):return s.get(k)==ws[k]):break
			var row=orig.duplicate(true)
			row.merge({"rank":grade,"level":LEVELS[j][i],"cost":mp,"source_mp":mp,"gp_cost":0,"source_gp":0,"required_god_rank":0,"learned_immortal":false,"targets":n,"turns":n,"percent":pct,"prerequisite":prior,"source_needgod":0,"source_costs":[int(t.Money),int(t.EMoney),int(t.NeedExp)],"source_audio":r.route.sounds,"source_fx":r.route.groups,"route_proof":r.route,"status_group":ws.strStatusEffect,"tick_group":"NULL","description":"%d点法力；最多%d名活友的%s上限增加%d%%，各持续%d个个人回合；不会立即回复。"%[mp,n,"生命" if j==0 else "法力",pct,n]},true)
			levels[id][grade]=row;limit[id]=grade
			if grade==1:first.append(row)
		if limit[id]==12:gap[id]=""
	stamps=[path,m.stamp(path)]
	return first
