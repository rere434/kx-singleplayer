extends RefCounted
const XPProgress=preload("res://game/experience_progression.gd")
## Authored two-stage chapter. No original boss quest, spawn, AI or drop claims.
const Registry=preload("res://game/source_encounters.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Role=preload("res://game/role_creation.gd")
const Gear=preload("res://game/accessory_catalog.gd")
const Codec=preload("res://runtime/content_db.gd")
const KEY="bamboo_trial_v1"
const PREFIX="local-bamboo-trial/"
const MAP="bamboo"
const REWARD_ITEM="121010"
const PHASES=[
	{"key":"outpost","title":"前阵 · 探路","cell":[19,24],"foes":[
		{"type":"100110","record":"10033","name":"海狮","look":"400","skill":"6101360"},
		{"type":"300800","record":"10052","name":"骨将军","look":"469","skill":""}]},
	{"key":"grove","title":"关底 · 树妖","cell":[23,25],"foes":[
		{"type":"311700","record":"10055","name":"BOSS树妖","look":"146","skill":""},
		{"type":"401800","record":"10007","name":"酋长","look":"480","skill":"6101360"}]}
]
var root_path=""
var pool
var items={}
var why=""
var policy:Dictionary={}
var owner:Dictionary={}
var owner_role:Dictionary={}
var active
var ticket=""
var phase_index:=-1
var xp_step:=0
var source_sig:Dictionary={}
static func fail(reason:String,code:String="blocked")->Dictionary:return {"ok":false,"message":reason,"code":code}
## Only a JSON numeric int/float representation may differ after disk round trip.
static func same_data(a,b)->bool:
	if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:return is_finite(float(a)) and is_finite(float(b)) and a==b
	if typeof(a)!=typeof(b):return false
	if a is Dictionary:
		if a.size()!=b.size():return false
		for k in a:
			if not b.has(k) or not same_data(a[k],b[k]):return false
		return true
	if a is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not same_data(a[i],b[i]):return false
		return true
	return a==b

static func _overlay(dest:Dictionary,patch:Dictionary)->bool:
	for key in patch:
		if not dest.has(key):return false
		if dest[key] is Dictionary:
			if not patch[key] is Dictionary or patch[key].is_empty() or not _overlay(dest[key],patch[key]):return false
		else:dest[key]=patch[key]
	return true
static func valid_policy(base,patch=null)->Dictionary:
	if not base is Dictionary or base.size()!=4 or base.get("schema")!="kx.local-bamboo-trial/1" or not base.get("stages") is Dictionary or base.stages.size()!=2 or not base.get("rewards") is Dictionary or base.rewards.size()!=2:return fail("试炼配置结构有误。")
	var v=base.duplicate(true)
	if patch!=null:
		if not patch is Dictionary or patch.is_empty() or patch.has("schema") or not _overlay(v,patch):return fail("仅可调整本地门槛、奖励、两阵强度与五维。")
	if not Role._exact_int(v.get("min_wins"),1,100):return fail("本机开启门槛须为1～100场常规有奖胜利。")
	for name_ in ["outpost","grove"]:
		var row=v.stages.get(name_)
		if not row is Dictionary or row.size()!=(4 if name_=="grove" else 3) or not Role._exact_int(row.get("percent"),75,150):return fail("前阵／关底强度须为75～150整数百分比。")
		if name_=="grove" and not Role._exact_int(row.get("wood_guard_percent"),0,80):return fail("单机木甲比例须为0～80的整数。")
		for side in ["enemy1","enemy2"]:
			var unit=row.get(side)
			if not unit is Dictionary or unit.size()!=5:return fail("缺少两阵敌方五维对象。")
			for key in Registry.BOUNDS:
				if not Role._exact_int(unit.get(key),1,50000 if key in ["hp","mp"] else (2000 if key=="spd" else 5000)):return fail("试炼敌方数值非合法正整数："+name_+"."+side+"."+key)
	if not Role._exact_int(v.rewards.get("first_silver"),1,10000) or not Role._exact_int(v.rewards.get("first_xp"),1,2000):return fail("首次奖励银两须1～10000，人物经验须1～2000。")
	return {"ok":true,"values":v}
static func read_policy()->Dictionary:
	var patch=null
	if FileAccess.file_exists("user://bamboo_trial.local.json"):
		var f=FileAccess.open("user://bamboo_trial.local.json",FileAccess.READ)
		if not f or f.get_length()>4096:return fail("试炼配置无法读取或过大。")
		patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return fail("试炼配置必须为JSON对象。")
	return valid_policy(JSON.parse_string(FileAccess.get_file_as_string("res://rules/bamboo_trial.json")),patch)
func prepare(root:String)->Dictionary:
	root_path=root;pool=null;items={};why="";policy={};source_sig={};cancel()
	var rules=read_policy()
	if not rules.ok:why=rules.message;return rules
	policy=rules.values
	var db=Codec.new();db.root_path=root
	if not root.is_absolute_path() or db._safe_file(["map","map",MAP+".dmap"])=="":why="缺少竹林原格网。";return fail(why)
	var reg=Registry.new();var r=reg.load_local(root)
	if not r.ok:why=r.message;return fail(why)
	var creature_rows={};var want={}
	for stage in PHASES:
		for d in stage.foes:want[d.record]=d
	for line in reg._read("ini/monstertype.ini",4*1024*1024).split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()<3 or not want.has(a[0]):continue
		var expected=want[a[0]]
		if creature_rows.has(a[0]) or a[1]!=expected.name or a[2]!=expected.type:
			why="原怪物记录 "+str(a[0])+" 有重复或身份不符。";return fail(why)
		creature_rows[a[0]]=true
	if creature_rows.size()!=want.size():why="原怪物记录不完整。";return fail(why)
	for p in PHASES:
		for defn in p.foes:
			var native:Dictionary=reg.rows.get(defn.type,{})
			if native.get("name")!=defn.name or native.get("look")!=defn.look or native.get("second_look")!=defn.look or not defn.record in native.get("monster_ids",[]) or native.get("practice_skill","")!=defn.skill:
				why="缺失或不吻合的原怪记录 %s / %s。不会用替身。"%[defn.record,defn.type];return fail(why)
	var verified=Gear.read_external(root)
	if not verified.ok or not verified.items.has(REWARD_ITEM):why="关底奖品的原装备表未验证。";return fail(why)
	items=verified.items;pool=reg
	for rel in ["ini/monstertype.ini","ini/EudemonType.ini","ini/EquipmentName.ini","ini/sdb_tsv/ItemType.tsv","map/map/bamboo.dmap"]:
		var src=db._safe_file(Array(rel.split("/")));var digest=FileAccess.get_sha256(src) if src!="" else ""
		if digest=="":why="无法核对来源版本："+rel;pool=null;return fail(why)
		source_sig[rel]=digest
	return {"ok":true,"message":"原物种、模型、格网及奖励装备已核对。"}
static func ledger(p:Dictionary)->Dictionary:
	if not p.has(KEY):return {"ok":true,"stage":0,"receipts":[]}
	if not p.get("claimed") is Array:return fail("普通奖励战票异常。","ledger")
	var row=p[KEY]
	if not row is Dictionary or row.size()!=2 or not Role._exact_int(row.get("version"),1,1) or not row.get("receipts") is Array or row.receipts.size()>2:return fail("试炼收据无效，保留原档。","ledger")
	var seen={}
	for i in row.receipts.size():
		var s=row.receipts[i]
		if not s is String or not s.begins_with(PREFIX+str(i+1)+"/") or s.length()<=PREFIX.length()+2 or s.length()>128 or seen.has(s) or s in p.claimed:return fail("试炼战票异常，保留原档。","ledger")
		# Godot RefCounted instance IDs may be signed negative (double hyphen in the original ticket).
		var serial=s.trim_prefix(PREFIX+str(i+1)+"/");var first=serial.find("-");var second=serial.find("-",first+1)
		if first<=0 or second<=first+1:return fail("试炼战票格式异常。","ledger")
		var bits=[serial.substr(0,first),serial.substr(first+1,second-first-1),serial.substr(second+1)]
		for j in 3:
			var part=bits[j]
			if not part.is_valid_int() or str(int(part))!=part or (j<2 and int(part)<=0) or (j==2 and int(part)==0):return fail("试炼战票格式异常。","ledger")
		seen[s]=true
	return {"ok":true,"stage":row.receipts.size(),"receipts":row.receipts.duplicate()}
static func guide_state(p:Dictionary,vals:Dictionary={})->Dictionary:
	if Role.get_role(p).is_empty():return fail("只开放给已正式创建的人物。")
	if not p.get("claimed") is Array or not Role._exact_int(p.get("wins"),0,10000000):return fail("普通胜场记录异常。")
	var r=ledger(p)
	if not r.ok:return r
	if vals.is_empty():
		var local=read_policy()
		if not local.ok:return local
		vals=local.values
	r.complete=r.stage==PHASES.size();r.wins=int(p.wins);r.min_wins=int(vals.min_wins)
	r.eligible=r.stage>0 or (r.wins>=r.min_wins and p.claimed.size()>=r.min_wins)
	r.message="两阵已通关。同一人物不再开放领赏。" if r.complete else ("需先完成%d场常规有奖胜利（现%d）。"%[r.min_wins,r.wins] if not r.eligible else "可回竹林挑战；前阵胜利后可暂停整备。")
	return r
func status(p:Dictionary)->Dictionary:
	if policy.is_empty():return fail(why if why!="" else "试炼配置未就绪。")
	var r=guide_state(p,policy)
	if not r.ok:return r
	r.ready=pool!=null and why.is_empty()
	if not r.ready and not r.complete:r.message=why
	return r
func location_ok(w:Dictionary,idx:int,exact:bool=true)->bool:
	return idx>=0 and idx<PHASES.size() and w.get("external")==true and w.get("source")==root_path and w.get("map")==MAP and w.get("tour")==false and w.get("engaged")==false and (not exact or (w.get("steps_left")==0 and w.get("cell")==PHASES[idx].cell))
func begin(base,p:Dictionary,w:Dictionary,seed_value:int=1)->Dictionary:
	if active!=null:return fail("先结束当前试炼战。")
	var st=status(p)
	if not st.ok:return st
	if st.complete or not st.eligible or not st.ready:return fail(st.message)
	if not location_ok(w,int(st.stage)):return fail("请本人停在竹林本段指定格，再点挑战。","place")
	var current_cfg=read_policy()
	if not current_cfg.ok or current_cfg.values!=policy:return fail("本机试炼配置已改变，请重新打开任务。","policy")
	var db=Codec.new();db.root_path=root_path
	for rel in source_sig:
		var src=db._safe_file(Array(rel.split("/")))
		if src=="" or FileAccess.get_sha256(src)!=source_sig[rel]:return fail("试炼原资料已改变，请重新打开任务。","source")
	if base==null or not p.get("pets") is Dictionary or not p.get("inventory") is Dictionary or not base.catalog.items.has(REWARD_ITEM):return fail("当前人物种类、规则或装备表未就绪。")
	for key in ["szName","usRequiredLevel","unAttrPercentAdd_2","unAttrValueAdd_2"]:
		if str(base.catalog.items[REWARD_ITEM].get(key,""))!=str(items[REWARD_ITEM].get(key,"")):return fail("当前装备规则与已核原奖品不同。")
	var idx=int(st.stage);var row=PHASES[idx];var params=policy.stages[row.key];var copy=Book.new();base.snapshot_for_battle(copy)
	for i in 2:
		var f:Dictionary=row.foes[i];var native:Dictionary=pool.rows[f.type]
		var art=pool._check_model(f.look)
		if not art.ok:return fail("原模型不可用："+str(f.name)+"；"+str(art.message))
		var unit:Dictionary=copy.encounter.units[4+i]
		unit.name=native.name;unit.source_type=f.type;unit.source_appearance=native.avatar
		for field in Registry.BOUNDS:unit[field]=maxi(1,roundi(int(params[unit.id][field])*int(params.percent)*.01))
		unit.skills=[] if f.skill=="" else [f.skill]
		copy.encounter.enemy_auto[unit.id]=unit.skills+["attack"]
	var issues:Array=copy._validate_encounter(copy.encounter,copy.catalog)
	if not issues.is_empty():return fail("试炼敌方参数校验失败："+str(issues))
	var battle=Sim.new().setup(copy);battle.start(p.duplicate(true),seed_value,int(params.wood_guard_percent) if idx==1 else 0)
	battle.battle_id=PREFIX+str(idx+1)+"/"+battle.battle_id
	owner=p;owner_role=Role.get_role(p).duplicate(true);active=battle;phase_index=idx;ticket=battle.battle_id;xp_step=int(copy.values.level_xp)
	var avatars={};for id in battle.units:avatars[id]=battle.units[id].source_appearance
	return {"ok":true,"sim":battle,"avatars":avatars,"label":"单机·竹境试炼　"+row.title,"phase":idx}
func cancel()->void:
	owner={};owner_role={};active=null;ticket="";phase_index=-1;xp_step=0
func settle(p:Dictionary,current,writer:Callable)->Dictionary:
	if active==null or active!=current or not is_same(owner,p) or owner_role!=Role.get_role(p) or ticket!=current.battle_id or phase_index<0 or phase_index>=PHASES.size():return fail("试炼场次／人物不匹配；不发放。")
	var st=status(p)
	if not st.ok:return st
	if ticket in st.receipts:return {"ok":true,"code":"already","message":"该试炼战已保存，不能重复领取。"}
	if int(st.stage)!=phase_index or not st.eligible or not writer.is_valid():return fail("试炼进度已变，不发放。")
	if current.result=="lose":return {"ok":true,"code":"lose","message":"挑战失败。此前已保存阶段保留；本场未发奖，可整备后再试。"}
	if current.result!="win" or not current.actor.is_empty():return fail("未真正结束获胜。")
	for i in 2:
		var u:Dictionary=current.units.get("enemy"+str(i+1),{});var defn=PHASES[phase_index].foes[i]
		if u.get("side")!="enemy" or u.get("source_type")!=defn.type or u.get("source_appearance")!="monster_"+defn.look or not Role._exact_int(u.get("hp"),0,0) or u.get("source_pet_id","")!="":return fail("实际关敌与胜利收据不吻合；不发放。")
	var candidate=p.duplicate(true);var receipts:Array=st.receipts.duplicate();receipts.append(ticket)
	candidate[KEY]={"version":1,"receipts":receipts}
	var final=phase_index==PHASES.size()-1
	var silver=int(policy.rewards.first_silver);var xp=int(policy.rewards.first_xp)
	if final:
		if not Role._exact_int(p.get("gold"),0,1000000000-silver) or not Role._exact_int(p.get("level"),1,100000) or xp_step<=0 or not Role._exact_int(p.get("xp"),0,XPProgress.threshold(p,"hero",int(p.level),xp_step)-1) or not p.get("inventory") is Dictionary or not Role._exact_int(p.inventory.get(REWARD_ITEM,0),0,999998):return fail("人物余额、经验或背包异常，奖励未写。")
		var fresh=Gear.read_external(root_path)
		if not fresh.ok or fresh.items.get(REWARD_ITEM)!=items[REWARD_ITEM]:return fail("源关底奖品在挑战途中改变，未发奖。")
		candidate.gold=int(p.gold)+silver
		if candidate.has(XPProgress.KEY):
			var acc=XPProgress.apply_hero(candidate,xp,xp_step,250)
			if not acc.ok:return fail(acc.message)
			xp=acc.accepted
		else:
			candidate.xp=int(p.xp)+xp
			while candidate.xp>=xp_step:candidate.xp-=xp_step;candidate.level=int(candidate.level)+1
		candidate.inventory[REWARD_ITEM]=int(p.inventory.get(REWARD_ITEM,0))+1
	var result=writer.call(candidate)
	if not result is Dictionary or not result.get("ok",false):return fail("试炼胜利尚未写入；保持本场结果，修复后可重试保存。","disk")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"code":"complete" if final else "advance","message":("两阵通关！已保存唯一奖励：%d银两、人物经验%d、天雷护腕×1。"%[silver,xp]) if final else "前阵胜利已保存。请回图整备，前往(23,25)挑战关底。"}
