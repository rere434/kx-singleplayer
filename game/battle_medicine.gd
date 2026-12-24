extends RefCounted
## Source-backed medicine plus local rules: only the acting human, never pets/opponents.
## The original starter grant stays four; additional verified pills must already be owned.
const Codec=preload("res://runtime/content_db.gd")
const BASE="res://rules/battle_medicine.json"
const LOCAL="user://battle_medicine.local.json"
const KEY="singleplayer_medicine"
const KIT_IDS=["1100000","1100001","1100006","1100007"]
const CRAFTED_IDS=["1100002","1100003","1100004","1100005","1100008","1100009","1100010"]
const FACTS={
	"1100000":["小还丹","hp",3000],"1100001":["大还丹","hp",4000],
	"1100002":["九鼎丹","hp",5000],"1100003":["九鼎还丹","hp",7000],
	"1100004":["黄帝九鼎丹","hp",7500],"1100005":["黄帝九鼎大还丹","hp",8000],
	"1100006":["太一小还丹","mp",1500],"1100007":["太一大还丹","mp",1600],
	"1100008":["太一金膏丹","mp",1700],"1100009":["太一金玉丹","mp",1800],
	"1100010":["太一金英神丹","mp",2000]}
var items={}
var config={}
var asset_root=""
var path=""
var stamp=0
var length=0
var why=""
var unavailable={}
var source_sha=""
func n(v,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and v==floor(v) and v>=lo and v<=hi
func err(msg:String)->Dictionary:return {"ok":false,"message":msg,"events":[]}
func _fault(msg:String)->bool:why=msg;items.clear();return false
func load_source(base:String,override_path:String=LOCAL)->bool:
	items.clear();config={};unavailable={};source_sha="";asset_root=base;path="";why=""
	var b=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not b is Dictionary or b.get("schema")!="kx.singleplayer.medicine/1":return _fault("本机用药配置无效。")
	if override_path!="" and FileAccess.file_exists(override_path):
		var f=FileAccess.open(override_path,FileAccess.READ)
		if not f or f.get_length()>16384:return _fault("用药覆盖文件过大或不可读。")
		var j=JSON.new()
		if j.parse(f.get_as_text())!=OK or not j.data is Dictionary:return _fault("用药覆盖不是合法对象。")
		for k in j.data:
			if k not in ["enabled","bundle_each","source_ids","crafted_ids"]:return _fault("不支持的用药配置字段："+str(k))
			b[k]=j.data[k]
		# Preserve legacy explicitly restricted source_ids overrides.
		if j.data.has("source_ids") and not j.data.has("crafted_ids"):b.crafted_ids=[]
	if not b.get("enabled") is bool or not b.enabled or not n(b.get("bundle_each"),1,9) or not b.get("source_ids") is Array or b.source_ids.is_empty() or b.source_ids.size()>4 or b.get("actor_target")!="active_hero_self" or b.get("action_cost")!="one_action" or b.get("acquisition")!="ordinary_first_victory_claim_once":return _fault("战斗用药已停用或配置不符。")
	var seen={}
	for id in b.source_ids:
		if not id in KIT_IDS or seen.has(id):return _fault("未知或重复的基础战斗药。")
		seen[id]=true
	if not b.get("crafted_ids") is Array or b.crafted_ids.size()>CRAFTED_IDS.size():return _fault("进阶丹药配置不合法。")
	for id in b.crafted_ids:
		if not id in CRAFTED_IDS or seen.has(id):return _fault("进阶丹药未知或重复。")
		seen[id]=true
	config=b;var cd=Codec.new();cd.root_path=base;path=cd._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>64*1024*1024:return _fault("没有可校验的本机明文物品表。")
	length=f.get_length();stamp=FileAccess.get_modified_time(path)
	var h=f.get_line().strip_edges().trim_prefix("\uFEFF").split("\t");var col={}
	for k in ["uID","szName","ucUseRule","uIDAction","strTypeDesc","strDesc","unAttrValueAdd_0","unAttrValueAdd_1","uAmountLimit","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus"]:
		if h.count(k)!=1:return _fault("战斗药表头不匹配："+k)
		col[k]=h.find(k)
	# A damaged optional advanced record is unavailable, but cannot erase the old valid four.
	var found={};var rejected={}
	var raw=f.get_buffer(length-f.get_position())
	if raw.has(0):return _fault("原表不是明文。")
	for line in raw.get_string_from_utf8().split("\n"):
		line=line.trim_suffix("\r")
		if col.uID==0 and not seen.has(line.get_slice("\t",0)):continue
		if line.length()>32000:return _fault("物品表行超长。")
		var a=line.split("\t")
		if a.size()<=col.uID or not seen.has(a[col.uID]):continue
		var id=a[col.uID];var facts=FACTS[id]
		var valid=a.size()==h.size() and not found.has(id) and a[col.szName]==facts[0] and a[col.strTypeDesc]=="丹药" and a[col.strDesc].contains("战斗内") and a[col.ucUseRule]=="2" and a[col.uIDAction]=="0" and a[col.uAmountLimit]=="1"
		for k in ["ucRequiredSex","ucRequiredProfession","usRequiredLevel","unReqStatus"]:
			valid=valid and a[col[k]]=="0"
		valid=valid and a[col.unAttrValueAdd_0]==str(facts[2] if facts[1]=="hp" else 0) and a[col.unAttrValueAdd_1]==str(facts[2] if facts[1]=="mp" else 0)
		if not valid:rejected[id]=true;continue
		found[id]={"id":id,"name":a[col.szName],"stat":facts[1],"amount":int(facts[2])}
	for id in seen:
		if not found.has(id) or rejected.has(id):
			if id in b.source_ids:return _fault("原表缺少或不符的基础丹药："+id)
			unavailable[id]="原进阶丹药记录未核";continue
		items[id]=found[id]
	source_sha=FileAccess.get_sha256(path)
	return true
func available(current_root:String,ordinary:bool)->bool:
	if not ordinary or why!="" or items.is_empty() or current_root=="" or current_root!=asset_root:return false
	var cd=Codec.new();cd.root_path=current_root
	var authentic=cd._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	if authentic=="" or authentic!=path or FileAccess.get_modified_time(authentic)!=stamp:return false
	var f=FileAccess.open(authentic,FileAccess.READ)
	return f!=null and f.get_length()==length
func _valid(p:Dictionary)->bool:
	if not p.get("inventory") is Dictionary or not p.get("claimed") is Array or not n(p.get("wins"),0,100000000):return false
	for id in FACTS:
		if p.inventory.has(id) and not n(p.inventory[id],0,999999):return false
	if not p.has(KEY):return true
	var s=p[KEY]
	return s is Dictionary and s.get("version")==1 and s.get("kit") is bool and s.get("last_turn") is String and s.last_turn.length()<240
func eligible(p:Dictionary)->bool:
	if not _valid(p) or int(p.wins)<1 or p.claimed.is_empty() or p.get(KEY,{}).get("kit",false):return false
	for id in config.get("source_ids",[]):
		if int(p.inventory.get(id,0))+int(config.bundle_each)>999999:return false
	for rec in p.claimed:
		if rec is String and not rec.is_empty():return true
	return false
func _ledger(p:Dictionary)->Dictionary:return p.get(KEY,{"version":1,"kit":false,"last_turn":""}).duplicate(true)
func turn_key(sim)->String:
	if sim==null or sim.battle_id.is_empty() or sim.result!="" or not sim.actor in ["hero1","hero2"] or not sim.units.has(sim.actor):return ""
	return "%s/%d/%d/%s"%[sim.battle_id,sim.round_no,sim.pos,sim.actor]
func _save(p:Dictionary,next:Dictionary,write:Callable)->bool:
	if not write.is_valid():return false
	var r=write.call(next)
	if not r is Dictionary or r.get("ok")!=true:return false
	p.inventory=next.inventory;p[KEY]=next[KEY];return true
func claim(p:Dictionary,root:String,ordinary:bool,write:Callable)->Dictionary:
	if not available(root,ordinary) or not eligible(p):return err("仅有真实普通胜场记录的角色可领取一次；原料未就绪、库存已满或已领则不发。")
	if FileAccess.get_sha256(path)!=source_sha:return err("原物品表内容已改变；未领取药囊。")
	var next=p.duplicate(true);var state=_ledger(p);state.kit=true;next[KEY]=state
	for id in config.source_ids:next.inventory[id]=int(next.inventory.get(id,0))+int(config.bundle_each)
	if not _save(p,next,write):return err("保存失败，未领取药囊。")
	return {"ok":true,"message":"已领取单机首胜药囊，每种 ×%d。"%int(config.bundle_each)}
func preview(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool)->Dictionary:
	if not available(root,ordinary):return err(why if why!="" else "原料已变更或不是可用药的普通实战。")
	if not items.has(id) or not _valid(p):return err("药品或真实背包状态无效。")
	if token.is_empty() or token!=turn_key(sim) or token==_ledger(p).last_turn:return err("不是当前人物的手动回合，或该行动已经结算。")
	if sim.has_method("expire_vitals"):sim.expire_vitals()
	if target!=sim.actor:return err("单机保守规则：只允许当前人物自用，不给幻兽、队友或敌人代用。")
	var u:Dictionary=sim.units[target];var item:Dictionary=items[id];var key:String=item.stat
	if u.get("side")!="ally" or int(u.get("hp",0))<=0 or int(u.get("sleep",0))>0 or int(u.get("bind",0))>0:return err("阵亡/受控、非己方或无行动权限，不能用药。")
	if int(p.inventory.get(id,0))<1:return err("实际背包没有这件药。")
	var with_=int(u[key]);var highest=int(u["max_"+key])
	if with_<0 or highest<=0 or with_>=highest:return err("当前数值已满或无效，不浪费药，也不消耗行动。")
	var nominal=int(item.amount)
	if key=="hp":nominal=load("res://game/pet_batch_art_effects.gd").heal(u,nominal,"medicine")
	var delta=mini(highest-with_,nominal)
	return {"ok":true,"name":item.name,"stat":key,"from":with_,"to":with_+delta,"gain":delta,"nominal":item.amount,"actor":target}
func use(p:Dictionary,sim,id:String,target:String,token:String,root:String,ordinary:bool,write:Callable)->Dictionary:
	var plan=preview(p,sim,id,target,token,root,ordinary)
	if not plan.ok:return plan
	if not source_sha.is_empty() and FileAccess.get_sha256(path)!=source_sha:return err("原物品表内容已改变。")
	var candidate=p.duplicate(true);var count=int(candidate.inventory[id])-1
	if count>0:candidate.inventory[id]=count
	else:candidate.inventory.erase(id)
	var stamp_=_ledger(p);stamp_.last_turn=token;candidate[KEY]=stamp_
	if not _save(p,candidate,write):return err("保存失败：物品、HP/MP及战斗回合均未改变。")
	# Everything below is synchronous combat arithmetic after a successful atomic slot write.
	var u:Dictionary=sim.units[target];u[plan.stat]=plan.to
	var events=[{"kind":"heal" if plan.stat=="hp" else "mana_recover","actor":target,"target":target,"skill":"medicine:"+id,"amount":plan.gain}]
	sim._age(u);sim._check_end()
	if sim.result=="":sim._advance(events)
	if sim.result!="":sim._ev(events,"end","","","",0)
	sim.last_message="%s 自用%s，%s +%d（%d→%d）"%[u.name,plan.name,str(plan.stat).to_upper(),plan.gain,plan.from,plan.to]
	return {"ok":true,"message":sim.last_message,"events":events,"result":sim.result,"actual":plan.gain}
