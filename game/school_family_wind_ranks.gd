extends "res://game/martial_ranks.gd"
# Original two permanent school family passives and direct group wind.
const Table=preload("res://game/school_accuracy_ranks.gd")
const Family=preload("res://game/school_family_passives.gd")
const Follow=preload("res://game/trio_followup_lessons.gd")
const T=preload("res://game/school_training.gd")
const PATH="res://rules/school_family_wind_ranks.json"
const OVER="user://school_family_wind_ranks.local.json"
const WIND="300054"
const IDS=[Family.SEA,Family.GHOST,WIND]
const SCHOOLS={2:[Family.SEA],3:[Family.GHOST,WIND]}
const COST=[1,8,15,23,29,37,43,62,69,80,90,100]
const PCT=[45,46,47,48,49,50,51,52,55,56,57,58]
const TEXT={
	Family.SEA:"被动技能，施展海之仙法，使海洋系幻兽或婴儿受到的伤害减少%d%%。",
	Family.GHOST:"被动技能，擅长操控阴寒之风，用以驱使野鬼系幻兽或婴儿，使其伤害增加%d%%。",
	WIND:"消耗%d点法力，召唤狂烈之风腐蚀%d个对手，但伤害只有原来的%d%%。"
}
var frozen={}
var gap={}
var status_path=""
var status_stamp=[]
var family_config={}
var follow_config={}
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not p is Dictionary or p.size()!=3 or p.get("schema")!="kx.school-family-wind-ranks/1" or not p.get("pricing") is Dictionary:return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var x=JSON.parse_string(f.get_as_text())
		if not x is Dictionary:return {}
		for k in x:
			if k=="enabled":p.enabled=x[k]
			elif k=="pricing" and x.pricing is Dictionary:
				for id in x.pricing:
					if id not in IDS:return {}
					p.pricing[id]=x.pricing[id]
			else:return {}
	if not p.get("enabled") is bool or not p.enabled or p.pricing.size()!=3:return {}
	for id in IDS:
		var a=p.pricing.get(id)
		if not a is Array or a.size()!=2 or not a.all(func(x):return T.uint(x,50000)):return {}
	return p
func unchanged(m,id:String)->bool:
	var status=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	if frozen.is_empty() or frozen!=cfg() or status!=status_path or m.stamp(status)!=status_stamp:return false
	if id==WIND:return m.followup.unchanged(m) and Follow.settings()==follow_config
	return m.family.unchanged(m) and Family.settings()==family_config
func parse_ranks(m)->void:
	frozen=cfg();family_config=Family.settings();follow_config=Follow.settings();gap={};levels={};limit={};price={}
	var ids=SCHOOLS.get(m.sid,[])
	if frozen.is_empty() or ids.is_empty():return
	status_path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"]);status_stamp=m.stamp(status_path)
	var reader=Table.new()
	var mag=reader.table(m.files[2],ids,false);var sts=reader.table(status_path,ids,true)
	if mag.is_empty() or sts.is_empty():return
	var keys=[]
	for id in ids:
		for n in range(1,13):keys.append(id+"%02d"%n)
	var tree=m.sections(m.text(m.files[1]),keys);var desc=m.sections(m.text(m.files[0]),ids)
	for id in ids:
		if not m.rows.has(id):continue
		var orig=m.rows[id];var passive=id!=WIND;var raw=mag.get(id+"01",{});var first_status=sts.get(id+"01",{})
		levels[id]={};limit[id]=1;price[id]=frozen.pricing[id].duplicate();gap[id]="源阶缺资料"
		if raw.is_empty() or first_status.is_empty() or desc.get(id,{}).get("Name")!=orig.name:continue
		if passive:
			if not orig.get("passive",false) or raw.raw.dwCostMp!="0" or raw.raw.dwCostGp!="0" or first_status.raw.dwTurnAmount!="0" or first_status.raw.strStatusEffect!="noconfirm074" or first_status.raw.strEventEffect!="NULL":continue
		elif raw.route!=orig.route_proof or first_status.raw.dwTurnAmount!="0" or first_status.raw.strStatusEffect!="NULL" or first_status.raw.strEventEffect!="NULL":continue
		for n in range(2,13):
			var i=n-1;var key=id+"%02d"%n;var rec=mag.get(key,{});var status=sts.get(key,{});var node=tree.get(key,{})
			gap[id]="原第%d阶树/说明/法术/状态不符。"%n
			if rec.is_empty():break
			var lv=(15 if passive else 3)+i*10;var mp=0 if passive else COST[i];var pct=n+1 if passive else PCT[i];var targets=0 if passive else 2 if n<=3 else 3
			var exact=TEXT[id]%pct if passive else TEXT[id]%[mp,targets,pct]
			if desc[id].get("Explain"+str(n))!=exact:break
			var wanted={"Level":str(lv),"ClanType":str(m.sid),"Page":str(orig.page),"NeedGod":"0","ClanProffer":"0"}
			for j in 6:wanted["Precondition"+str(j)]=orig.prerequisite+"01" if j==0 else id+"%02d"%i if j==1 else "0"
			for k in ["Crystal1","Crystal2","Crystal3","EMoneyLearn","GetType"]:wanted[k]="0"
			if not wanted.keys().all(func(k):return node.get(k)==wanted[k]) or not str(node.get("Pos","")).is_valid_int() or int(node.Pos)!=orig.pos:break
			var fees=[];var ok=true
			for k in ["Money","EMoney","NeedExp"]:
				if not str(node.get(k,"")).is_valid_int() or int(node[k])<0:ok=false;break
				fees.append(int(node[k]))
			var stage=mini(5,ceili(n/2.));var suf="" if stage==1 else "_"+str(stage)
			for k in raw.raw:
				var val=raw.raw[k]
				if k=="uLevel":val=str(n)
				elif k=="strIntoneEffect" and id==Family.GHOST:val+=suf
				elif id==WIND:
					match k:
						"strAtkEffect":val+=suf
						"strGroundEffect":val+=str(stage) if stage>1 else ""
						"dwCostMp":val=str(mp)
						"uAtkDelay":val="1000" if stage==1 else "3000"
						"uHitInterval":val="500" if stage==1 else "4000"
				if rec.raw.get(k)!=val:ok=false
			# Direct wind has only nine actual status metadata rows and no
			# lasting status. Absence of X–XII does not imply a missing tick.
			if status.is_empty():
				if passive or n<=9:ok=false
			else:
				for k in first_status.raw:
					if status.raw.get(k)!=(key if k=="dwSkillID" else first_status.raw[k]):ok=false
			if not ok or rec.route.is_empty():break
			var row=orig.duplicate(true)
			row.merge({"rank":n,"level":lv,"cost":mp,"percent":pct,"targets":targets,"source_costs":fees,"description":exact},true)
			if passive:
				row.passive_source_proof=rec.route;row.erase("route_proof")
				row.description+=" 本机严格核现有出征个体种族和外观。"
				if id==Family.SEA:row.description+=" 原状态称防御加成；本机可选实际减伤或防御百分比，不叠用。"
			else:
				row.route_proof=rec.route;row.presentation_rank=n
				row.source_fx=[rec.raw.strAtkEffect,rec.raw.strGroundEffect,rec.raw.strHitEffect]
				row.source_audio=[rec.raw.strIntoneSound,rec.raw.strAtkSound]
				row.description+=" 单次直接数值结算；原本阶媒体缺则不借旧阶。"
			levels[id][n]=row;limit[id]=n
		if limit[id]==12:gap[id]=""
