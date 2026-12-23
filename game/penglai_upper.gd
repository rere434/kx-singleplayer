extends RefCounted
## Strictly read the named local skill family. No offline extraction/decryption and no bundled retail tables.
const MAX_RANK=12
const FILE="user://penglai_upper.local.json"
const RULE="res://rules/penglai_upper_policy.json"
const IDS=["200022","200005"]
var levels:Dictionary={}
var limit:Dictionary={}
var problems:Dictionary={}
var config:Dictionary={}
func fee(id:String,tier:int)->int:
	if config.is_empty() or not config.enabled:return -1
	var f=config.pricing.get(id,[])
	return int(f[0])+(tier-3)*int(f[1]) if tier>=3 and tier<=MAX_RANK and f.size()==2 else -1
func init_policy()->void:
	config={};var c=JSON.parse_string(FileAccess.get_file_as_string(RULE))
	if not c is Dictionary or c.get("schema")!="kx.penglai-upper/1":return
	if FileAccess.file_exists(FILE):
		var f=FileAccess.open(FILE,FileAccess.READ)
		if not f or f.get_length()>4096:return
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return
		for k in o:
			if k not in ["enabled","pricing"]:return
			c[k]=o[k]
	if not c.get("enabled") is bool or not c.get("pricing") is Dictionary or c.pricing.size()!=2:return
	for id in IDS:
		var a=c.pricing.get(id,[])
		if not a is Array or a.size()!=2:return
		for n in a:
			if (not n is int and not n is float) or not is_finite(float(n)) or float(n)!=floor(float(n)) or n<0 or n>100000:return
	config=c
static func re_effect(id:String)->RegEx:
	var re=RegEx.new()
	var pattern="^消耗([0-9]+)点法力，范围治疗术，恢复范围内([0-9]+)名队[友员]([0-9]+)%的生命。$" if id=="200022" else "^消耗([0-9]+)点法力，召唤天兵暗中相助，使范围内([0-9]+)名队[友员]的伤害增加([0-9]+)%，持续([0-9]+)回合。$"
	re.compile(pattern);return re
## A duplicate or malformed high node blocks its own rank chain, never the other spell or lower ranks.
static func tracked_sections(raw:String,keys:Array)->Dictionary:
	var wanted={};for k in keys:wanted[k]=true
	var out={};var key=""
	for item in raw.split("\n",false):
		var ln=item.strip_edges()
		if ln.begins_with("["):
			key=ln.substr(1,ln.length()-2) if ln.ends_with("]") else ""
			if wanted.has(key):
				if out.has(key):out[key]=null
				else:out[key]={}
		elif wanted.has(key) and out.get(key) is Dictionary and ln.contains("="):
			var k=ln.get_slice("=",0)
			if out[key].has(k):out[key]=null
			else:out[key][k]=ln.substr(k.length()+1)
	var valid={}
	for k in out:
		if out[k] is Dictionary:valid[k]=out[k]
	return valid
func parse(store,explain:Dictionary,tree:Dictionary,pairs:Dictionary,header:PackedStringArray)->void:
	levels={};limit={};problems={};init_policy()
	var phase={"strAtkEffect":"caster","strGScreenEffect":"screen","strHitEffect":"target"}
	for k in ["dwCostMp","uLevel","strAtkEffect","strGScreenEffect","strHitEffect","uAtkAction","strAtkSound","strUsrOrPet"]:
		if header.count(k)!=1:return
	var mp_i=header.find("dwCostMp");var rank_i=header.find("uLevel")
	for id in IDS:
		levels[id]={};limit[id]=2 if store.second.has(id) else 1;problems[id]=""
		if limit[id]!=2:problems[id]="二阶前置资料未核实";continue
		var baseline=pairs.get(id+"/1",[]);var pattern=re_effect(id)
		for rk in range(3,MAX_RANK+1):
			var key=id+("%02d"%rk);var prev=id+("%02d"%(rk-1));var t=tree.get(key,{})
			var high=pairs.get(id+"/"+str(rk),[]);var level=(2 if id=="200022" else 5)+(rk-1)*10
			var ok=t.get("Level")==str(level) and t.get("ClanType")=="2" and t.get("Pos")==str(store.FACT[id][4]) and t.get("Page")==str(store.rows[id].page) and t.get("Precondition0")==prev
			for k in ["Precondition1","Precondition2","Precondition3","Precondition4","Precondition5","Crystal1","Crystal2","Crystal3","EMoneyLearn","ClanProffer","NeedGod","GetType"]:
				if t.get(k)!="0":ok=false
			for k in ["Money","EMoney","NeedExp"]:
				if not str(t.get(k,"")).is_valid_int() or int(t.get(k,-1))<0:ok=false
			if not ok or baseline.size()!=header.size() or high.size()!=header.size():problems[id]="缺独立树节点、前置、完整施放行，或出现其他未适配门槛";break
			var desc=str(explain.get(id,{}).get("Explain"+str(rk),""));var m=pattern.search(desc)
			if m==null:problems[id]="原等级效果说明不可证";break
			var mana=m.get_string(1).to_int();var count=m.get_string(2).to_int();var percent=m.get_string(3).to_int();var turns=m.get_string(4).to_int() if id=="200005" else 0
			if high[mp_i]!=str(mana) or mana<=0 or mana>1000 or count<1 or count>8 or percent<1 or percent>100 or (id=="200005" and (turns<1 or turns>10)):
				problems[id]="耗蓝或原效果数值不一致";break
			var suffix="_"+str(mini(5,ceili(rk/2.0)));var groups={}
			for i in header.size():
				var k=header[i]
				if i==mp_i or i==rank_i:continue
				if phase.has(k):
					if high[i]!=str(baseline[i])+suffix:ok=false
					groups[phase[k]]=high[i]
				elif high[i]!=baseline[i]:ok=false
			if not ok:problems[id]="该阶演出字段与已审版本不匹配，拒绝套低阶效果";break
			var r=store.rows[id].duplicate(true);r.rank=rk;r.presentation_rank=rk;r.level=level;r.cost=mana;r.targets=count;r.percent=percent;r.turns=turns;r.description=desc;r.source_costs=[int(t.Money),int(t.EMoney),int(t.NeedExp)];r.prerequisite=prev;r.source_fx=[groups.caster,groups.target];r.source_groups=groups;r.source_actions={};r.source_sounds={}
			for field in ["bHasIntone","uIntoneAction","uIntoneDelay","bHasAtk","uAtkAction","uAtkDelay","bHasFly","uFlyIndex","bHasHit","uHitAction","uHitCount","uHitInterval","bHasBack","uBackAction","uTimeDelayBeforeStart","uNextDelay"]:
				if header.count(field)!=1:ok=false;break
				r.source_actions[field]=high[header.find(field)]
			for step in ["Intone","Atk","Hit","Back"]:
				var field="str"+step+"Sound";var phase_name="attack" if step=="Atk" else step.to_lower()
				if header.count(field)!=1:ok=false;break
				var f=high[header.find(field)]
				if f not in ["","NULL","0"]:r.source_sounds[phase_name]=f.to_lower().replace("\\","/")
			if not ok:problems[id]="缺该阶独立的动作或声音资料";break
			levels[id][rk]=r;limit[id]=rk

## Reject a stale/wrong-rank cache even if its numeric key claims to match.
static func cache_matches(cast:Dictionary,route:Dictionary)->bool:
	if route.is_empty() or not route.get("groups") is Array or not route.get("actions") is Dictionary or not route.get("sounds") is Dictionary:return false
	var orig=cast.get("source_groups",{});var facts=cast.get("source_actions",{});var sound=cast.get("source_sounds",{})
	if not orig is Dictionary or orig.size()!=3 or not facts is Dictionary or facts.size()!=16 or not sound is Dictionary:return false
	for k in facts:
		if str(route.actions.get(k,""))!=str(facts[k]):return false
	if route.actions.size()!=facts.size() or route.sounds!=sound:return false
	var expected={"strAtkEffect":["attack","caster",str(orig.get("caster","")).to_lower()],"strGScreenEffect":["hit","screen",str(orig.get("screen","")).to_lower()],"strHitEffect":["hit","target",str(orig.get("target","")).to_lower()]}
	if route.groups.size()!=3:return false
	for group in route.groups:
		if not group is Dictionary or not expected.has(group.get("field","")):return false
		var key=group.field;var a=expected[key]
		if group.get("phase")!=a[0] or group.get("anchor")!=a[1] or str(group.get("name","")).to_lower()!=a[2]:return false
		expected.erase(key)
	return expected.is_empty()
